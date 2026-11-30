package com.webappypie.hangoutmusic.audio

import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.Virtualizer

class AudioEffectsManager {
    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null
    private var attachedSessionId: Int = 0

    fun attachToSession(audioSessionId: Int) {
        if (audioSessionId <= 0 || audioSessionId == attachedSessionId) return
        release()
        attachedSessionId = audioSessionId
        try {
            equalizer = Equalizer(0, audioSessionId).apply { enabled = true }
        } catch (_: Throwable) {
            equalizer = null
        }
        try {
            bassBoost = BassBoost(0, audioSessionId)
        } catch (_: Throwable) {
            bassBoost = null
        }
        try {
            virtualizer = Virtualizer(0, audioSessionId)
        } catch (_: Throwable) {
            virtualizer = null
        }
    }

    fun getCapabilities(): Map<String, Any> {
        val eq = equalizer
        val range = eq?.bandLevelRange
        return mapOf(
            "eqSupported" to (eq != null),
            "bandCount" to (eq?.numberOfBands?.toInt() ?: 0),
            "minDb" to ((range?.get(0)?.toInt() ?: -1200) / 100.0),
            "maxDb" to ((range?.get(1)?.toInt() ?: 1200) / 100.0),
            "bassBoostSupported" to (bassBoost != null),
            "virtualizerSupported" to (virtualizer != null),
        )
    }

    fun setEqEnabled(enabled: Boolean): Boolean {
        return try {
            equalizer?.enabled = enabled
            equalizer != null
        } catch (_: Throwable) {
            false
        }
    }

    fun setBandGainDb(bandIndex: Int, db: Double): Boolean {
        val eq = equalizer ?: return false
        return try {
            val bands = eq.numberOfBands.toInt()
            if (bandIndex < 0 || bandIndex >= bands) return false
            val range = eq.bandLevelRange
            val millibels = (db * 100).toInt().coerceIn(range[0].toInt(), range[1].toInt())
            eq.setBandLevel(bandIndex.toShort(), millibels.toShort())
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun setBassBoost(enabled: Boolean, strengthNormalized: Double): Boolean {
        val bb = bassBoost ?: return false
        return try {
            bb.enabled = enabled
            if (bb.strengthSupported) {
                val strength = (strengthNormalized.coerceIn(0.0, 1.0) * 1000).toInt().toShort()
                bb.setStrength(strength)
            }
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun setVirtualizer(enabled: Boolean): Boolean {
        val v = virtualizer ?: return false
        return try {
            v.enabled = enabled
            if (v.strengthSupported) {
                v.setStrength(if (enabled) 500 else 0)
            }
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun release() {
        try { equalizer?.release() } catch (_: Throwable) {}
        try { bassBoost?.release() } catch (_: Throwable) {}
        try { virtualizer?.release() } catch (_: Throwable) {}
        equalizer = null
        bassBoost = null
        virtualizer = null
        attachedSessionId = 0
    }
}
