package com.webappypie.hangoutmusic

import android.content.ComponentName
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import com.google.common.util.concurrent.ListenableFuture
import com.webappypie.hangoutmusic.audio.AudioEffectsManager
import com.webappypie.hangoutmusic.mediastore.MediaStoreScanner
import com.webappypie.hangoutmusic.playback.HangoutPlaybackService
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
        private const val PERMISSION_REQUEST_CODE = 4101
        private const val LIBRARY_CHANNEL = "com.webappypie.hangoutmusic/library"
        private const val PLAYBACK_CHANNEL = "com.webappypie.hangoutmusic/playback"
        private const val PLAYBACK_EVENTS = "com.webappypie.hangoutmusic/playback_events"
        private const val AUDIO_EFFECTS_CHANNEL = "com.webappypie.hangoutmusic/audio_effects"
    }

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private val effectsManager = AudioEffectsManager()
    private var controllerFuture: ListenableFuture<MediaController>? = null
    private var mediaController: MediaController? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var eventSink: EventChannel.EventSink? = null
    private val handler = Handler(Looper.getMainLooper())

    private val positionTicker = object : Runnable {
        override fun run() {
            emitPlaybackState()
            if (mediaController?.isPlaying == true) {
                handler.postDelayed(this, 500)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        connectMediaController()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LIBRARY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasAudioPermission" -> {
                        result.success(MediaStoreScanner.hasAudioPermission(this))
                    }
                    "requestAudioPermission" -> {
                        if (MediaStoreScanner.hasAudioPermission(this)) {
                            result.success(true)
                        } else {
                            pendingPermissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(MediaStoreScanner.requiredAudioPermission()),
                                PERMISSION_REQUEST_CODE,
                            )
                        }
                    }
                    "scanMediaStore" -> {
                        scope.launch {
                            try {
                                val tracks = MediaStoreScanner.scanAudio(this@MainActivity)
                                result.success(tracks)
                            } catch (t: Throwable) {
                                result.error("SCAN_ERROR", t.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PLAYBACK_CHANNEL)
            .setMethodCallHandler { call, result ->
                val ctrl = mediaController
                when (call.method) {
                    "setQueue" -> {
                        if (ctrl == null) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        @Suppress("UNCHECKED_CAST")
                        val items = (call.argument<List<Map<String, Any?>>>("items") ?: emptyList())
                        val startIndex = call.argument<Int>("startIndex") ?: 0
                        val mediaItems = items.mapNotNull { map ->
                            val uriStr = map["contentUri"] as? String ?: return@mapNotNull null
                            val metadata = MediaMetadata.Builder()
                                .setTitle(map["title"] as? String)
                                .setArtist(map["artist"] as? String)
                                .setAlbumTitle(map["album"] as? String)
                                .build()
                            MediaItem.Builder()
                                .setMediaId(map["id"] as? String ?: uriStr)
                                .setUri(Uri.parse(uriStr))
                                .setMediaMetadata(metadata)
                                .build()
                        }
                        if (mediaItems.isNotEmpty()) {
                            ctrl.setMediaItems(mediaItems, startIndex.coerceIn(0, mediaItems.lastIndex), 0L)
                            ctrl.prepare()
                            ctrl.play()
                        }
                        result.success(true)
                    }
                    "play" -> {
                        ctrl?.play()
                        result.success(true)
                    }
                    "pause" -> {
                        ctrl?.pause()
                        result.success(true)
                    }
                    "seek" -> {
                        val posMs = (call.argument<Number>("positionMs")?.toLong() ?: 0L).coerceAtLeast(0L)
                        ctrl?.seekTo(posMs)
                        result.success(true)
                    }
                    "skipNext" -> {
                        ctrl?.seekToNextMediaItem()
                        result.success(true)
                    }
                    "skipPrevious" -> {
                        ctrl?.seekToPreviousMediaItem()
                        result.success(true)
                    }
                    "setShuffle" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        ctrl?.shuffleModeEnabled = enabled
                        result.success(true)
                    }
                    "setRepeatMode" -> {
                        val mode = call.argument<String>("mode") ?: "off"
                        ctrl?.repeatMode = when (mode) {
                            "all" -> Player.REPEAT_MODE_ALL
                            "one" -> Player.REPEAT_MODE_ONE
                            else -> Player.REPEAT_MODE_OFF
                        }
                        result.success(true)
                    }
                    "getSnapshot" -> {
                        result.success(buildSnapshot())
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, PLAYBACK_EVENTS)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    emitPlaybackState()
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_EFFECTS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCapabilities" -> result.success(effectsManager.getCapabilities())
                    "setEqEnabled" -> result.success(
                        effectsManager.setEqEnabled(call.argument<Boolean>("enabled") ?: true),
                    )
                    "setBandGain" -> result.success(
                        effectsManager.setBandGainDb(
                            call.argument<Int>("bandIndex") ?: 0,
                            call.argument<Double>("db") ?: 0.0,
                        ),
                    )
                    "setBassBoost" -> result.success(
                        effectsManager.setBassBoost(
                            call.argument<Boolean>("enabled") ?: false,
                            call.argument<Double>("strength") ?: 0.0,
                        ),
                    )
                    "setVirtualizer" -> result.success(
                        effectsManager.setVirtualizer(call.argument<Boolean>("enabled") ?: false),
                    )
                    else -> result.notImplemented()
                }
            }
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

                    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                        emitPlaybackState()
                    }
                })
                emitPlaybackState()
            } catch (_: Throwable) {
                mediaController = null
            }
        }, ContextCompat.getMainExecutor(this))
    }

    private fun buildSnapshot(): Map<String, Any?> {
        val ctrl = mediaController
        return mapOf(
            "isPlaying" to (ctrl?.isPlaying ?: false),
            "currentIndex" to (ctrl?.currentMediaItemIndex ?: 0),
            "positionMs" to (ctrl?.currentPosition ?: 0L),
            "mediaId" to ctrl?.currentMediaItem?.mediaId,
        )
    }

    private fun emitPlaybackState() {
        eventSink?.success(buildSnapshot())
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQUEST_CODE) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    override fun onDestroy() {
        handler.removeCallbacks(positionTicker)
        effectsManager.release()
        controllerFuture?.let { MediaController.releaseFuture(it) }
        scope.cancel()
        super.onDestroy()
    }
}
