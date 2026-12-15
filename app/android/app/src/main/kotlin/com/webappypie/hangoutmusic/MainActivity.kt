package com.webappypie.hangoutmusic

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import com.google.common.util.concurrent.ListenableFuture
import com.webappypie.hangoutmusic.audio.AudioEffectsManager
import com.webappypie.hangoutmusic.location.CoarseAreaResolver
import com.webappypie.hangoutmusic.mediastore.MediaStoreScanner
import com.webappypie.hangoutmusic.playback.HangoutPlaybackService
import com.webappypie.hangoutmusic.playback.PlaybackRegistry
import com.webappypie.hangoutmusic.studio.StudioChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

class MainActivity : FlutterActivity() {
    companion object {
        private const val AUDIO_PERMISSION_REQUEST = 4101
        private const val LOCATION_PERMISSION_REQUEST = 4102
        private const val LIBRARY_CHANNEL = "com.webappypie.hangoutmusic/library"
        private const val PLAYBACK_CHANNEL = "com.webappypie.hangoutmusic/playback"
        private const val PLAYBACK_EVENTS = "com.webappypie.hangoutmusic/playback_events"
        private const val AUDIO_EFFECTS_CHANNEL = "com.webappypie.hangoutmusic/audio_effects"
        private const val LOCATION_CHANNEL = "com.webappypie.hangoutmusic/location"
        private const val APP_CHANNEL = "com.webappypie.hangoutmusic/app"
    }

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private val effectsManager = AudioEffectsManager()
    private var controllerFuture: ListenableFuture<MediaController>? = null
    private var mediaController: MediaController? = null
    private var pendingAudioPermission: MethodChannel.Result? = null
    private var pendingLocation: MethodChannel.Result? = null
    private var eventSink: EventChannel.EventSink? = null
    private val handler = Handler(Looper.getMainLooper())
    private var lastError: PlaybackException? = null
    private val pendingCommands = mutableListOf<(MediaController) -> Unit>()
    private var studio: StudioChannel? = null

    private val registryListener: () -> Unit = {
        handler.post {
            effectsManager.attachToSession(PlaybackRegistry.audioSessionId)
            emitPlaybackState()
        }
    }

    private val positionTicker = object : Runnable {
        override fun run() {
            emitPlaybackState()
            if (mediaController?.isPlaying == true) handler.postDelayed(this, 1000)
        }
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        // Android 12+: drop the system splash without its default fade. The
        // Flutter splash underneath starts on the identical mark, so the
        // hand-off is seamless instead of briefly dimming the icon.
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { view -> view.remove() }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PlaybackRegistry.addListener(registryListener)
        connectMediaController()
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        studio = StudioChannel(this, messenger, scope)

        MethodChannel(messenger, APP_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                // Notification and promotion links: https only, opened by the user's browser/app.
                "openUrl" -> {
                    val url = call.argument<String>("url")
                    val uri = url?.let(Uri::parse)
                    if (uri == null || uri.scheme != "https" || uri.host.isNullOrEmpty()) {
                        result.success(false)
                    } else {
                        try {
                            startActivity(Intent(Intent.ACTION_VIEW, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                            result.success(true)
                        } catch (_: android.content.ActivityNotFoundException) {
                            result.success(false)
                        }
                    }
                }
                // "Rate app": the Play Store app first, then the Play web page in a browser.
                "openStoreListing" -> {
                    val market = Intent(
                        Intent.ACTION_VIEW,
                        Uri.parse("market://details?id=$packageName"),
                    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    val web = Intent(
                        Intent.ACTION_VIEW,
                        Uri.parse("https://play.google.com/store/apps/details?id=$packageName"),
                    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    val opened = try {
                        startActivity(Intent(market).setPackage("com.android.vending"))
                        true
                    } catch (_: android.content.ActivityNotFoundException) {
                        try {
                            startActivity(market)
                            true
                        } catch (_: android.content.ActivityNotFoundException) {
                            try {
                                startActivity(web)
                                true
                            } catch (_: android.content.ActivityNotFoundException) {
                                false
                            }
                        }
                    }
                    result.success(opened)
                }
                "appVersion" -> {
                    val info = packageManager.getPackageInfo(packageName, 0)
                    result.success(
                        mapOf(
                            "versionName" to (info.versionName ?: ""),
                            "versionCode" to info.longVersionCode,
                        ),
                    )
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, LIBRARY_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasAudioPermission" -> result.success(MediaStoreScanner.hasAudioPermission(this))
                "requestAudioPermission" -> {
                    if (MediaStoreScanner.hasAudioPermission(this)) {
                        result.success(true)
                    } else {
                        pendingAudioPermission?.success(false)
                        pendingAudioPermission = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(MediaStoreScanner.requiredAudioPermission()),
                            AUDIO_PERMISSION_REQUEST,
                        )
                    }
                }
                "scanMediaStore" -> scope.launch {
                    try {
                        result.success(MediaStoreScanner.scanAudio(this@MainActivity))
                    } catch (t: Throwable) {
                        result.error("SCAN_ERROR", t.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, PLAYBACK_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "setQueue" -> {
                    @Suppress("UNCHECKED_CAST")
                    val items = (call.argument<List<Map<String, Any?>>>("items") ?: emptyList())
                    val startIndex = call.argument<Int>("startIndex") ?: 0
                    val mediaItems = items.mapNotNull { map ->
                        val uriStr = map["contentUri"] as? String ?: return@mapNotNull null
                        MediaItem.Builder()
                            .setMediaId(map["id"] as? String ?: uriStr)
                            .setUri(Uri.parse(uriStr))
                            .setMediaMetadata(
                                MediaMetadata.Builder()
                                    .setTitle(map["title"] as? String)
                                    .setArtist(map["artist"] as? String)
                                    .setAlbumTitle(map["album"] as? String)
                                    .build(),
                            )
                            .build()
                    }
                    if (mediaItems.isEmpty()) {
                        result.success(false)
                    } else {
                        withController { ctrl ->
                            lastError = null
                            ctrl.setMediaItems(mediaItems, startIndex.coerceIn(0, mediaItems.lastIndex), 0L)
                            ctrl.prepare()
                            ctrl.play()
                        }
                        result.success(true)
                    }
                }
                "playStream" -> {
                    val url = call.argument<String>("url")
                    val id = call.argument<String>("id")
                    if (url.isNullOrBlank() || id.isNullOrBlank() ||
                        !(url.startsWith("http://") || url.startsWith("https://"))
                    ) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val artwork = call.argument<String>("artworkUrl")?.takeIf { it.startsWith("https://") }
                    val builder = MediaItem.Builder()
                        .setMediaId(id)
                        .setUri(Uri.parse(url))
                        .setMediaMetadata(
                            MediaMetadata.Builder()
                                .setTitle(call.argument<String>("title"))
                                .setArtist(call.argument<String>("subtitle"))
                                .setArtworkUri(artwork?.let(Uri::parse))
                                .setIsBrowsable(false)
                                .setIsPlayable(true)
                                .setMediaType(MediaMetadata.MEDIA_TYPE_RADIO_STATION)
                                .build(),
                        )
                    if (call.argument<Boolean>("isHls") == true) builder.setMimeType(MimeTypes.APPLICATION_M3U8)
                    val item = builder.build()
                    withController { ctrl ->
                        lastError = null
                        ctrl.setMediaItem(item)
                        ctrl.repeatMode = Player.REPEAT_MODE_OFF
                        ctrl.prepare()
                        ctrl.play()
                    }
                    result.success(true)
                }
                "play" -> { withController { it.play() }; result.success(true) }
                "pause" -> { withController { it.pause() }; result.success(true) }
                "stop" -> {
                    withController { it.stop(); it.clearMediaItems() }
                    result.success(true)
                }
                "seek" -> {
                    val posMs = (call.argument<Number>("positionMs")?.toLong() ?: 0L).coerceAtLeast(0L)
                    withController { it.seekTo(posMs) }
                    result.success(true)
                }
                "skipNext" -> { withController { it.seekToNextMediaItem() }; result.success(true) }
                "skipPrevious" -> { withController { it.seekToPreviousMediaItem() }; result.success(true) }
                "setVolume" -> {
                    val v = (call.argument<Number>("volume")?.toFloat() ?: 1f).coerceIn(0f, 1f)
                    withController { it.volume = v }
                    result.success(true)
                }
                "setShuffle" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    withController { it.shuffleModeEnabled = enabled }
                    result.success(true)
                }
                "setRepeatMode" -> {
                    val mode = when (call.argument<String>("mode")) {
                        "all" -> Player.REPEAT_MODE_ALL
                        "one" -> Player.REPEAT_MODE_ONE
                        else -> Player.REPEAT_MODE_OFF
                    }
                    withController { it.repeatMode = mode }
                    result.success(true)
                }
                "getSnapshot" -> result.success(buildSnapshot())
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, PLAYBACK_EVENTS).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
                emitPlaybackState()
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })

        MethodChannel(messenger, AUDIO_EFFECTS_CHANNEL).setMethodCallHandler { call, result ->
            effectsManager.attachToSession(PlaybackRegistry.audioSessionId)
            when (call.method) {
                "getCapabilities" -> result.success(effectsManager.getCapabilities())
                "setEqEnabled" -> result.success(effectsManager.setEqEnabled(call.argument<Boolean>("enabled") ?: true))
                "setBandGain" -> result.success(
                    effectsManager.setBandGainDb(
                        call.argument<Int>("bandIndex") ?: 0,
                        call.argument<Number>("db")?.toDouble() ?: 0.0,
                    ),
                )
                "setBassBoost" -> result.success(
                    effectsManager.setBassBoost(
                        call.argument<Boolean>("enabled") ?: false,
                        call.argument<Number>("strength")?.toDouble() ?: 0.0,
                    ),
                )
                "setVirtualizer" -> result.success(effectsManager.setVirtualizer(call.argument<Boolean>("enabled") ?: false))
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, LOCATION_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "resolveArea" -> {
                    if (hasCoarseLocation()) {
                        resolveArea(result)
                    } else {
                        pendingLocation?.success(mapOf("status" to "unavailable", "reason" to "Superseded"))
                        pendingLocation = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION),
                            LOCATION_PERMISSION_REQUEST,
                        )
                    }
                }
                "openAppSettings" -> {
                    startActivity(
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null))
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hasCoarseLocation(): Boolean =
        ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

    private fun resolveArea(result: MethodChannel.Result) {
        scope.launch {
            val map = when (val r = runCatching { CoarseAreaResolver.resolve(this@MainActivity) }
                .getOrElse { CoarseAreaResolver.Result.Unavailable("Lookup failed") }) {
                is CoarseAreaResolver.Result.Area -> mapOf(
                    "status" to "ok",
                    "countryCode" to r.countryCode,
                    "countryName" to r.countryName,
                    "adminArea" to r.adminArea,
                    "locality" to r.locality,
                )
                is CoarseAreaResolver.Result.Unavailable -> mapOf("status" to "unavailable", "reason" to r.reason)
            }
            result.success(map)
        }
    }

    /** Runs now if connected, otherwise queues until the session is ready. */
    private fun withController(block: (MediaController) -> Unit) {
        val ctrl = mediaController
        if (ctrl != null) block(ctrl) else pendingCommands.add(block)
    }

    private fun connectMediaController() {
        val token = SessionToken(this, ComponentName(this, HangoutPlaybackService::class.java))
        val future = MediaController.Builder(this, token).buildAsync()
        controllerFuture = future
        future.addListener({
            try {
                val ctrl = future.get()
                mediaController = ctrl
                ctrl.addListener(object : Player.Listener {
                    override fun onIsPlayingChanged(isPlaying: Boolean) {
                        handler.removeCallbacks(positionTicker)
                        if (isPlaying) handler.post(positionTicker)
                        emitPlaybackState()
                    }

                    override fun onPlaybackStateChanged(playbackState: Int) = emitPlaybackState()

                    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) = emitPlaybackState()

                    override fun onPlayerError(error: PlaybackException) {
                        lastError = error
                        emitPlaybackState()
                    }
                })
                pendingCommands.forEach { it(ctrl) }
                pendingCommands.clear()
                effectsManager.attachToSession(PlaybackRegistry.audioSessionId)
                emitPlaybackState()
            } catch (_: Throwable) {
                mediaController = null
            }
        }, ContextCompat.getMainExecutor(this))
    }

    private fun buildSnapshot(): Map<String, Any?> {
        val ctrl = mediaController
        val state = when (ctrl?.playbackState) {
            Player.STATE_BUFFERING -> "buffering"
            Player.STATE_READY -> "ready"
            Player.STATE_ENDED -> "ended"
            else -> "idle"
        }
        val err = lastError
        val duration = ctrl?.duration ?: 0L
        return mapOf(
            "isPlaying" to (ctrl?.isPlaying ?: false),
            "playbackState" to state,
            "currentIndex" to (ctrl?.currentMediaItemIndex ?: 0),
            "positionMs" to (ctrl?.currentPosition ?: 0L),
            "durationMs" to if (duration > 0) duration else null,
            "mediaId" to ctrl?.currentMediaItem?.mediaId,
            "streamTitle" to PlaybackRegistry.streamTitle,
            "errorCode" to err?.errorCodeName,
            "errorMessage" to err?.let { describeError(it) },
        )
    }

    private fun describeError(e: PlaybackException): String = when (e.errorCode) {
        PlaybackException.ERROR_CODE_IO_NETWORK_CONNECTION_FAILED,
        PlaybackException.ERROR_CODE_IO_NETWORK_CONNECTION_TIMEOUT -> "Network connection failed"
        PlaybackException.ERROR_CODE_IO_BAD_HTTP_STATUS -> "Station returned an error"
        PlaybackException.ERROR_CODE_IO_CLEARTEXT_NOT_PERMITTED -> "Insecure stream blocked"
        PlaybackException.ERROR_CODE_PARSING_CONTAINER_UNSUPPORTED,
        PlaybackException.ERROR_CODE_DECODER_INIT_FAILED -> "Unsupported stream format"
        else -> "Playback failed"
    }

    private fun emitPlaybackState() {
        eventSink?.success(buildSnapshot())
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        when (requestCode) {
            AUDIO_PERMISSION_REQUEST -> {
                pendingAudioPermission?.success(granted)
                pendingAudioPermission = null
            }
            LOCATION_PERMISSION_REQUEST -> {
                val result = pendingLocation ?: return
                pendingLocation = null
                if (granted) {
                    resolveArea(result)
                } else {
                    val permanent = !ActivityCompat.shouldShowRequestPermissionRationale(
                        this,
                        Manifest.permission.ACCESS_COARSE_LOCATION,
                    )
                    result.success(mapOf("status" to "denied", "permanent" to permanent))
                }
            }
        }
    }

    @Deprecated("Activity results for the system file pickers used by Audio Studio")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (studio?.onActivityResult(requestCode, resultCode, data) == true) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        studio?.dispose()
        PlaybackRegistry.removeListener(registryListener)
        handler.removeCallbacks(positionTicker)
        effectsManager.release()
        controllerFuture?.let { MediaController.releaseFuture(it) }
        scope.cancel()
        super.onDestroy()
    }
}
