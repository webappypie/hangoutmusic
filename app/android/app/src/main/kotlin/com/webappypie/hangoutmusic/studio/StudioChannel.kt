package com.webappypie.hangoutmusic.studio

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaMetadataRetriever
import android.media.MediaPlayer
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File

/**
 * Bridges Audio Studio to Flutter: source analysis, rendering edits, a
 * preview player, and exporting results (Music folder, "Save as" through the
 * system file picker, or the share sheet). Everything runs on the device.
 */
class StudioChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
    private val scope: CoroutineScope,
) {
    companion object {
        const val CHANNEL = "com.webappypie.hangoutmusic/studio"
        const val REQUEST_PICK_AUDIO = 4201
        const val REQUEST_SAVE_AS = 4202
        private const val MUSIC_SUBDIR = "Hangout Studio"
    }

    private val channel = MethodChannel(messenger, CHANNEL)
    private val handler = Handler(Looper.getMainLooper())
    private var engine: StudioEngine? = null
    private var renderJob: Job? = null
    private var pendingPick: MethodChannel.Result? = null
    private var pendingSaveAs: Pair<MethodChannel.Result, File>? = null
    private var preview: MediaPlayer? = null
    private var previewEndMs: Long = -1
    private val previewWatcher = object : Runnable {
        override fun run() {
            val p = preview ?: return
            try {
                if (previewEndMs >= 0 && p.currentPosition >= previewEndMs) {
                    stopPreview()
                    return
                }
            } catch (_: IllegalStateException) {
                return
            }
            handler.postDelayed(this, 50)
        }
    }

    private val exportsDir: File get() = File(activity.filesDir, "studio").apply { mkdirs() }
    private val workDir: File get() = File(activity.cacheDir, "studio_work").apply { mkdirs() }

    init {
        channel.setMethodCallHandler(::onCall)
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "analyze" -> analyze(call, result)
            "render" -> render(call, result)
            "cancel" -> {
                engine?.cancelled = true
                result.success(true)
            }
            "listExports" -> scope.launch {
                result.success(withContext(Dispatchers.IO) { listExports() })
            }
            "deleteExport" -> {
                val file = exportFile(call.argument<String>("path"))
                result.success(file?.delete() ?: false)
            }
            "renameExport" -> {
                val file = exportFile(call.argument<String>("path"))
                val name = sanitize(call.argument<String>("name") ?: "")
                if (file == null || name.isEmpty()) {
                    result.success(null)
                } else {
                    val target = uniqueFile(name, file.extension)
                    result.success(if (file.renameTo(target)) describe(target) else null)
                }
            }
            "saveToMusic" -> saveToMusic(call, result)
            "saveAs" -> saveAs(call, result)
            "share" -> share(call, result)
            "pickAudio" -> pickAudio(result)
            "previewPlay" -> previewPlay(call, result)
            "previewStop" -> {
                stopPreview()
                result.success(true)
            }
            "previewPosition" -> {
                val p = preview
                result.success(
                    mapOf(
                        "playing" to (p?.isPlaying ?: false),
                        "positionMs" to (try { p?.currentPosition?.toLong() } catch (_: IllegalStateException) { null }),
                    ),
                )
            }
            else -> result.notImplemented()
        }
    }

    // ------------------------------------------------------------------

    private fun analyze(call: MethodCall, result: MethodChannel.Result) {
        val uri = call.argument<String>("uri")?.let(Uri::parse)
        if (uri == null) {
            result.error("BAD_ARGS", "Missing source", null)
            return
        }
        val buckets = (call.argument<Int>("buckets") ?: 400).coerceIn(16, 4000)
        scope.launch {
            try {
                val info = withContext(Dispatchers.Default) {
                    StudioEngine(activity).analyze(uri, buckets) { p ->
                        handler.post { channel.invokeMethod("progress", mapOf("jobId" to "analyze", "value" to p)) }
                    }
                }
                result.success(
                    mapOf(
                        "durationMs" to info.durationMs,
                        "sampleRate" to info.sampleRate,
                        "channels" to info.channels,
                        "mime" to info.mime,
                        "peaks" to info.peaks.map { it.toDouble() },
                    ),
                )
            } catch (t: Throwable) {
                result.error("ANALYZE_FAILED", friendly(t), null)
            }
        }
    }

    private fun segmentFrom(map: Map<*, *>): StudioEngine.Segment = StudioEngine.Segment(
        uri = Uri.parse(map["uri"] as String),
        startMs = (map["startMs"] as? Number)?.toLong() ?: 0L,
        endMs = (map["endMs"] as? Number)?.toLong() ?: -1L,
        gainDb = (map["gainDb"] as? Number)?.toDouble() ?: 0.0,
        fadeInMs = (map["fadeInMs"] as? Number)?.toLong() ?: 0L,
        fadeOutMs = (map["fadeOutMs"] as? Number)?.toLong() ?: 0L,
    )

    private fun render(call: MethodCall, result: MethodChannel.Result) {
        if (renderJob?.isActive == true) {
            result.error("BUSY", "Another export is still running", null)
            return
        }
        val jobId = call.argument<String>("jobId") ?: ""
        val spec = try {
            val segments = (call.argument<List<Map<*, *>>>("segments") ?: emptyList()).map(::segmentFrom)
            val overlays = (call.argument<List<Map<*, *>>>("overlays") ?: emptyList()).map {
                StudioEngine.Overlay(segmentFrom(it), (it["offsetMs"] as? Number)?.toLong() ?: 0L)
            }
            StudioEngine.RenderSpec(
                segments = segments,
                overlays = overlays,
                crossfadeMs = call.argument<Number>("crossfadeMs")?.toLong() ?: 0L,
                masterGainDb = call.argument<Number>("masterGainDb")?.toDouble() ?: 0.0,
                normalize = call.argument<Boolean>("normalize") ?: false,
                fadeInMs = call.argument<Number>("fadeInMs")?.toLong() ?: 0L,
                fadeOutMs = call.argument<Number>("fadeOutMs")?.toLong() ?: 0L,
                format = if (call.argument<String>("format") == "wav") "wav" else "m4a",
                bitrate = (call.argument<Int>("bitrate") ?: 192_000).coerceIn(64_000, 320_000),
            )
        } catch (t: Throwable) {
            result.error("BAD_ARGS", "Invalid edit", null)
            return
        }
        if (spec.segments.isEmpty()) {
            result.error("BAD_ARGS", "Nothing to export", null)
            return
        }
        val name = sanitize(call.argument<String>("name") ?: "").ifEmpty { "Hangout Studio" }
        val output = uniqueFile(name, spec.format)
        val e = StudioEngine(activity)
        engine = e
        renderJob = scope.launch {
            try {
                val durationMs = withContext(Dispatchers.Default) {
                    e.render(spec, output, workDir) { p ->
                        handler.post { channel.invokeMethod("progress", mapOf("jobId" to jobId, "value" to p)) }
                    }
                }
                result.success(describe(output) + mapOf("durationMs" to durationMs))
            } catch (_: StudioEngine.CancelledException) {
                output.delete()
                result.error("CANCELLED", "Export cancelled", null)
            } catch (t: Throwable) {
                output.delete()
                result.error("RENDER_FAILED", friendly(t), null)
            } finally {
                engine = null
            }
        }
    }

    private fun friendly(t: Throwable): String = when (t) {
        is SecurityException -> "Hangout no longer has access to this file. Pick it again."
        is IllegalArgumentException, is IllegalStateException -> t.message ?: "This audio can't be edited"
        is java.io.IOException -> "Couldn't read or write the audio. Check free space and try again."
        else -> "This audio format isn't supported on this phone"
    }

    // ------------------------------------------------------------------
    // Exports

    private fun sanitize(raw: String): String =
        raw.replace(Regex("[\\\\/:*?\"<>|\\p{Cntrl}]"), " ").replace(Regex("\\s+"), " ").trim().take(80)

    private fun uniqueFile(name: String, ext: String): File {
        var f = File(exportsDir, "$name.$ext")
        var n = 2
        while (f.exists()) f = File(exportsDir, "$name ($n).$ext").also { n++ }
        return f
    }

    /** Only files inside the exports folder are ever touched. */
    private fun exportFile(path: String?): File? {
        if (path == null) return null
        val f = File(path).canonicalFile
        return if (f.parentFile == exportsDir.canonicalFile && f.exists()) f else null
    }

    private fun mimeOf(f: File) = if (f.extension == "wav") "audio/wav" else "audio/mp4"

    private fun describe(f: File): Map<String, Any?> = mapOf(
        "path" to f.absolutePath,
        "name" to f.nameWithoutExtension,
        "format" to f.extension,
        "sizeBytes" to f.length(),
        "modifiedMs" to f.lastModified(),
    )

    private fun listExports(): List<Map<String, Any?>> =
        (exportsDir.listFiles() ?: emptyArray())
            .filter { it.isFile && (it.extension == "m4a" || it.extension == "wav") }
            .sortedByDescending { it.lastModified() }
            .map { f ->
                val duration = try {
                    MediaMetadataRetriever().run {
                        try {
                            setDataSource(f.absolutePath)
                            extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()
                        } finally {
                            release()
                        }
                    }
                } catch (_: Throwable) {
                    null
                }
                describe(f) + mapOf("durationMs" to duration)
            }

    private fun saveToMusic(call: MethodCall, result: MethodChannel.Result) {
        val file = exportFile(call.argument<String>("path"))
        if (file == null) {
            result.error("NOT_FOUND", "This file no longer exists", null)
            return
        }
        scope.launch {
            try {
                val location = withContext(Dispatchers.IO) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        val resolver = activity.contentResolver
                        val values = ContentValues().apply {
                            put(MediaStore.Audio.Media.DISPLAY_NAME, file.name)
                            put(MediaStore.Audio.Media.MIME_TYPE, mimeOf(file))
                            put(MediaStore.Audio.Media.TITLE, file.nameWithoutExtension)
                            put(MediaStore.Audio.Media.RELATIVE_PATH, "${Environment.DIRECTORY_MUSIC}/$MUSIC_SUBDIR")
                            put(MediaStore.Audio.Media.IS_PENDING, 1)
                        }
                        val collection = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                        val uri = resolver.insert(collection, values) ?: throw java.io.IOException("insert failed")
                        try {
                            resolver.openOutputStream(uri)!!.use { out -> file.inputStream().use { it.copyTo(out) } }
                            values.clear()
                            values.put(MediaStore.Audio.Media.IS_PENDING, 0)
                            resolver.update(uri, values, null, null)
                        } catch (t: Throwable) {
                            resolver.delete(uri, null, null)
                            throw t
                        }
                        "Music/$MUSIC_SUBDIR"
                    } else {
                        // Android 8–9: the app's own Music folder, so no storage permission is needed.
                        val dir = File(activity.getExternalFilesDir(Environment.DIRECTORY_MUSIC), MUSIC_SUBDIR).apply { mkdirs() }
                        val target = File(dir, file.name)
                        file.copyTo(target, overwrite = true)
                        MediaScannerConnection.scanFile(activity, arrayOf(target.absolutePath), arrayOf(mimeOf(file)), null)
                        "Android/data/${activity.packageName}/files/Music/$MUSIC_SUBDIR"
                    }
                }
                result.success(location)
            } catch (t: Throwable) {
                result.error("SAVE_FAILED", "Couldn't save to Music. Check free space and try again.", null)
            }
        }
    }

    private fun saveAs(call: MethodCall, result: MethodChannel.Result) {
        val file = exportFile(call.argument<String>("path"))
        if (file == null) {
            result.error("NOT_FOUND", "This file no longer exists", null)
            return
        }
        pendingSaveAs?.first?.success(false)
        pendingSaveAs = result to file
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mimeOf(file)
            putExtra(Intent.EXTRA_TITLE, file.name)
        }
        try {
            activity.startActivityForResult(intent, REQUEST_SAVE_AS)
        } catch (_: ActivityNotFoundException) {
            pendingSaveAs = null
            result.error("NO_PICKER", "No file picker is available on this phone", null)
        }
    }

    private fun share(call: MethodCall, result: MethodChannel.Result) {
        val file = exportFile(call.argument<String>("path"))
        if (file == null) {
            result.error("NOT_FOUND", "This file no longer exists", null)
            return
        }
        try {
            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.studio.files", file)
            val send = Intent(Intent.ACTION_SEND).apply {
                type = mimeOf(file)
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            activity.startActivity(Intent.createChooser(send, file.nameWithoutExtension))
            result.success(true)
        } catch (t: Throwable) {
            result.error("SHARE_FAILED", "Couldn't open the share sheet", null)
        }
    }

    private fun pickAudio(result: MethodChannel.Result) {
        pendingPick?.success(null)
        pendingPick = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "audio/*"
        }
        try {
            activity.startActivityForResult(intent, REQUEST_PICK_AUDIO)
        } catch (_: ActivityNotFoundException) {
            pendingPick = null
            result.error("NO_PICKER", "No file picker is available on this phone", null)
        }
    }

    /** Returns true when the request code belonged to Studio. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        when (requestCode) {
            REQUEST_PICK_AUDIO -> {
                val result = pendingPick ?: return true
                pendingPick = null
                val uri = data?.data
                if (resultCode != Activity.RESULT_OK || uri == null) {
                    result.success(null)
                    return true
                }
                try {
                    activity.contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                } catch (_: SecurityException) {
                }
                scope.launch {
                    val meta = withContext(Dispatchers.IO) { pickedMeta(uri) }
                    result.success(meta)
                }
                return true
            }
            REQUEST_SAVE_AS -> {
                val (result, file) = pendingSaveAs ?: return true
                pendingSaveAs = null
                val uri = data?.data
                if (resultCode != Activity.RESULT_OK || uri == null) {
                    result.success(false)
                    return true
                }
                scope.launch {
                    try {
                        withContext(Dispatchers.IO) {
                            activity.contentResolver.openOutputStream(uri, "w")!!.use { out ->
                                file.inputStream().use { it.copyTo(out) }
                            }
                        }
                        result.success(true)
                    } catch (_: Throwable) {
                        result.error("SAVE_FAILED", "Couldn't save the file there", null)
                    }
                }
                return true
            }
        }
        return false
    }

    private fun pickedMeta(uri: Uri): Map<String, Any?> {
        var name: String? = null
        try {
            activity.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                if (c.moveToFirst()) name = c.getString(0)
            }
        } catch (_: Throwable) {
        }
        var duration: Long? = null
        var artist: String? = null
        var title: String? = null
        try {
            MediaMetadataRetriever().apply {
                try {
                    setDataSource(activity, uri)
                    duration = extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()
                    artist = extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST)
                    title = extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE)
                } finally {
                    release()
                }
            }
        } catch (_: Throwable) {
        }
        return mapOf(
            "uri" to uri.toString(),
            "title" to (title ?: name?.substringBeforeLast('.') ?: "Audio file"),
            "artist" to artist,
            "durationMs" to duration,
        )
    }

    // ------------------------------------------------------------------
    // Preview

    private fun previewPlay(call: MethodCall, result: MethodChannel.Result) {
        val uriStr = call.argument<String>("uri")
        if (uriStr == null) {
            result.success(false)
            return
        }
        stopPreview()
        val startMs = call.argument<Number>("startMs")?.toInt() ?: 0
        previewEndMs = call.argument<Number>("endMs")?.toLong() ?: -1L
        val uri = if (uriStr.startsWith("/")) Uri.fromFile(File(uriStr)) else Uri.parse(uriStr)
        val player = MediaPlayer()
        preview = player
        try {
            player.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build(),
            )
            player.setDataSource(activity, uri)
            player.setOnPreparedListener {
                if (preview !== it) return@setOnPreparedListener
                it.seekTo(startMs)
                it.start()
                handler.post(previewWatcher)
            }
            player.setOnCompletionListener { stopPreview() }
            player.setOnErrorListener { _, _, _ ->
                stopPreview()
                true
            }
            player.prepareAsync()
            result.success(true)
        } catch (t: Throwable) {
            stopPreview()
            result.success(false)
        }
    }

    fun stopPreview() {
        handler.removeCallbacks(previewWatcher)
        val p = preview ?: return
        preview = null
        try {
            p.stop()
        } catch (_: Throwable) {
        }
        p.release()
        channel.invokeMethod("previewStopped", null)
    }

    fun dispose() {
        engine?.cancelled = true
        stopPreview()
    }
}
