package com.webappypie.hangoutmusic.playback

/**
 * In-process bridge between [HangoutPlaybackService] (owns ExoPlayer) and the
 * activity (owns the Flutter channels). MediaController does not expose the
 * audio session id or raw ICY metadata, so the service publishes them here.
 */
object PlaybackRegistry {
    @Volatile
    var audioSessionId: Int = 0
        private set

    /** "Now playing" text broadcast by a live station (ICY StreamTitle / ID3). */
    @Volatile
    var streamTitle: String? = null
        private set

    private val listeners = mutableSetOf<() -> Unit>()

    @Synchronized
    fun addListener(listener: () -> Unit) {
        listeners.add(listener)
    }

    @Synchronized
    fun removeListener(listener: () -> Unit) {
        listeners.remove(listener)
    }

    fun publishAudioSession(id: Int) {
        if (id == audioSessionId) return
        audioSessionId = id
        notifyListeners()
    }

    fun publishStreamTitle(title: String?) {
        val clean = title?.trim()?.takeIf { it.isNotEmpty() && it != "-" }
        if (clean == streamTitle) return
        streamTitle = clean
        notifyListeners()
    }

    private fun notifyListeners() {
        val snapshot = synchronized(this) { listeners.toList() }
        snapshot.forEach { it() }
    }
}
