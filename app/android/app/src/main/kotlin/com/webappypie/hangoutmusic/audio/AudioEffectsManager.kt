package com.webappypie.hangoutmusic.audio

import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.Virtualizer

/**
 * Applies Hangout's Audio Studio settings to the playback service's audio
 * session. The UI exposes 10 reference bands; devices usually implement 5.
 * Each UI band is mapped to the device band whose range contains its centre
 * frequency, and device bands receive the average of the UI bands mapped to
 * them. Requested settings are remembered and re-applied whenever the audio
 * session changes, so effects survive track/stream switches.
 */
class AudioEffectsManager {
    companion object {
        /** Centre frequencies (Hz) of the 10 UI bands. */
        val UI_BANDS_HZ = intArrayOf(31, 62, 125, 250, 500, 1_000, 2_000, 4_000, 8_000, 16_000)
    }

    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null
    private var attachedSessionId: Int = 0

    private var eqEnabled = false
    private val uiGainsDb = DoubleArray(UI_BANDS_HZ.size)
    private var bassEnabled = false
    private var bassStrength = 0.0
    private var virtualizerEnabled = false

    fun attachToSession(audioSessionId: Int) {
        if (audioSessionId <= 0 || audioSessionId == attachedSessionId) return
        release()
        attachedSessionId = audioSessionId
        equalizer = runCatching { Equalizer(0, audioSessionId) }.getOrNull()
        bassBoost = runCatching { BassBoost(0, audioSessionId) }.getOrNull()
        virtualizer = runCatching { Virtualizer(0, audioSessionId) }.getOrNull()
        reapply()
    }

    private fun reapply() {
        runCatching { equalizer?.enabled = eqEnabled }
        applyEqBands()
        setBassBoost(bassEnabled, bassStrength)
        setVirtualizer(virtualizerEnabled)
    }

    fun getCapabilities(): Map<String, Any> {
        val eq = equalizer
        val range = eq?.bandLevelRange
        return mapOf(
            "attached" to (attachedSessionId > 0),
            "eqSupported" to (eq != null),
            "bandCount" to (eq?.numberOfBands?.toInt() ?: 0),
            "minDb" to ((range?.get(0)?.toInt() ?: -1200) / 100.0),
            "maxDb" to ((range?.get(1)?.toInt() ?: 1200) / 100.0),
            "bassBoostSupported" to (bassBoost != null),
            "virtualizerSupported" to (virtualizer != null),
        )
    }

    fun setEqEnabled(enabled: Boolean): Boolean {
        eqEnabled = enabled
        val eq = equalizer ?: return false
        return runCatching {
            eq.enabled = enabled
            if (enabled) applyEqBands()
            true
        }.getOrDefault(false)
    }

    fun setBandGainDb(uiBandIndex: Int, db: Double): Boolean {
        if (uiBandIndex !in uiGainsDb.indices) return false
        uiGainsDb[uiBandIndex] = db
        return applyEqBands()
    }

    private fun applyEqBands(): Boolean {
        val eq = equalizer ?: return false
        return runCatching {
            val deviceBands = eq.numberOfBands.toInt()
            if (deviceBands <= 0) return false
            val sums = DoubleArray(deviceBands)
            val counts = IntArray(deviceBands)
            UI_BANDS_HZ.forEachIndexed { i, hz ->
                val band = eq.getBand(hz * 1000).toInt() // millihertz
                if (band in 0 until deviceBands) {
                    sums[band] += uiGainsDb[i]
                    counts[band] += 1
                }
            }
            val range = eq.bandLevelRange
            for (b in 0 until deviceBands) {
                if (counts[b] == 0) continue
                val millibels = (sums[b] / counts[b] * 100).toInt()
                    .coerceIn(range[0].toInt(), range[1].toInt())
                eq.setBandLevel(b.toShort(), millibels.toShort())
            }
            true
        }.getOrDefault(false)
    }

    fun setBassBoost(enabled: Boolean, strengthNormalized: Double): Boolean {
        bassEnabled = enabled
        bassStrength = strengthNormalized
        val bb = bassBoost ?: return false
        return runCatching {
            bb.enabled = enabled
            if (bb.strengthSupported) {
                bb.setStrength((strengthNormalized.coerceIn(0.0, 1.0) * 1000).toInt().toShort())
            }
            true
        }.getOrDefault(false)
    }

    fun setVirtualizer(enabled: Boolean): Boolean {
        virtualizerEnabled = enabled
        val v = virtualizer ?: return false
        return runCatching {
            v.enabled = enabled
            if (v.strengthSupported) v.setStrength(if (enabled) 500 else 0)
            true
        }.getOrDefault(false)
    }

    fun release() {
        runCatching { equalizer?.release() }
        runCatching { bassBoost?.release() }
        runCatching { virtualizer?.release() }
        equalizer = null
        bassBoost = null
        virtualizer = null
        attachedSessionId = 0
    }
}
