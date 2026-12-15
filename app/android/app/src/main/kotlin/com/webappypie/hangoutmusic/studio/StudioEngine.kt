package com.webappypie.hangoutmusic.studio

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.net.Uri
import android.os.Build
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.Closeable
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt

/**
 * On-device audio editor. Every source is decoded with the platform codecs
 * (MediaExtractor + MediaCodec) into one working format, 44.1 kHz stereo
 * 16-bit PCM, held in temporary files so long songs never sit in memory.
 * Edits are expressed as a [RenderSpec]: segments played back to back (trim,
 * cut, split, merge), overlays mixed on top (mix), then master gain, normalize
 * and fades. The result is encoded to AAC in an .m4a container or to WAV.
 *
 * Nothing leaves the device: no network, no upload.
 */
class StudioEngine(private val context: Context) {

    companion object {
        const val RATE = 44100
        const val CHANNELS = 2
        private const val CHUNK_FRAMES = 4096
        /** Caps a single render so temporary PCM stays bounded (~530 MB/hour). */
        const val MAX_OUTPUT_MS = 60L * 60L * 1000L
        private const val TIMEOUT_US = 10_000L
    }

    class CancelledException : Exception("Cancelled")

    @Volatile
    var cancelled = false

    private fun checkCancelled() {
        if (cancelled) throw CancelledException()
    }

    // ------------------------------------------------------------------
    // Spec
    // ------------------------------------------------------------------

    data class Segment(
        val uri: Uri,
        val startMs: Long,
        /** -1 means "to the end of the source". */
        val endMs: Long,
        val gainDb: Double = 0.0,
        val fadeInMs: Long = 0,
        val fadeOutMs: Long = 0,
    )

    data class Overlay(
        val segment: Segment,
        /** Where the overlay starts on the output timeline. */
        val offsetMs: Long,
    )

    data class RenderSpec(
        val segments: List<Segment>,
        val overlays: List<Overlay> = emptyList(),
        val crossfadeMs: Long = 0,
        val masterGainDb: Double = 0.0,
        val normalize: Boolean = false,
        val fadeInMs: Long = 0,
        val fadeOutMs: Long = 0,
        /** "m4a" or "wav". */
        val format: String = "m4a",
        val bitrate: Int = 192_000,
    )

    data class SourceInfo(
        val durationMs: Long,
        val sampleRate: Int,
        val channels: Int,
        val mime: String,
        val peaks: FloatArray,
    )

    // ------------------------------------------------------------------
    // Public operations
    // ------------------------------------------------------------------

    /** Duration, format and a [buckets]-point peak envelope for a waveform. */
    fun analyze(uri: Uri, buckets: Int, progress: (Double) -> Unit): SourceInfo {
        val probe = probe(uri)
        val peaks = FloatArray(buckets)
        var frame = 0L
        if (probe.durationMs >= 20_000) {
            // Software decoders run ~15-20x realtime on mid-range phones; decode
            // four slices at once (separate codec instances, separate cores).
            val parts = 4
            val sliceMs = probe.durationMs / parts
            val done = java.util.concurrent.atomic.AtomicLong()
            val pool = java.util.concurrent.Executors.newFixedThreadPool(parts)
            try {
                val futures = (0 until parts).map { i ->
                    pool.submit<Unit> {
                        val from = i * sliceMs
                        val to = if (i == parts - 1) -1L else (i + 1) * sliceMs
                        var local = 0L
                        val sliceFrames = max(1L, sliceMs * RATE / 1000L)
                        val firstBucket = (i * buckets) / parts
                        val lastBucket = ((i + 1) * buckets) / parts - 1
                        decode(uri, from, to, object : PcmSink {
                            override fun write(buf: ShortArray, len: Int) {
                                var j = 0
                                while (j + 1 < len) {
                                    val v = max(abs(buf[j].toInt()), abs(buf[j + 1].toInt())) / 32768f
                                    val b = (firstBucket + (local * (lastBucket - firstBucket + 1)) / sliceFrames)
                                        .toInt().coerceIn(firstBucket, lastBucket)
                                    if (v > peaks[b]) peaks[b] = v
                                    local++
                                    j += 2
                                }
                            }
                        }) { p -> progress((done.get() + p) / parts) }
                        done.incrementAndGet()
                        Unit
                    }
                }
                futures.forEach {
                    try {
                        it.get()
                    } catch (e: java.util.concurrent.ExecutionException) {
                        throw e.cause ?: e
                    }
                }
            } finally {
                pool.shutdownNow()
            }
        } else {
            val expectedFrames = max(1L, probe.durationMs * RATE / 1000L)
            decode(uri, 0, -1, object : PcmSink {
                override fun write(buf: ShortArray, len: Int) {
                    var i = 0
                    while (i + 1 < len) {
                        val v = max(abs(buf[i].toInt()), abs(buf[i + 1].toInt())) / 32768f
                        val b = ((frame * buckets) / expectedFrames).toInt().coerceIn(0, buckets - 1)
                        if (v > peaks[b]) peaks[b] = v
                        frame++
                        i += 2
                    }
                }
            }, progress)
        }
        val durationMs = if (probe.durationMs > 0) probe.durationMs else frame * 1000L / RATE
        return SourceInfo(durationMs, probe.sampleRate, probe.channels, probe.mime, peaks)
    }

    /** Renders [spec] into [output]; returns the output duration in ms. */
    fun render(spec: RenderSpec, output: File, workDir: File, progress: (Double) -> Unit): Long {
        require(spec.segments.isNotEmpty()) { "Nothing to render" }
        workDir.mkdirs()
        val temps = mutableListOf<File>()
        try {
            // Stage weights: decoding dominates.
            val decodeCount = spec.segments.size + spec.overlays.size
            var stage = 0
            fun stageProgress(p: Double) = progress(0.85 * (stage + p) / decodeCount)

            val segmentFiles = spec.segments.map { seg ->
                val f = File.createTempFile("seg", ".pcm", workDir).also(temps::add)
                PcmFileWriter(f).use { w -> decode(seg.uri, seg.startMs, seg.endMs, w, ::stageProgress) }
                stage++
                f
            }
            val overlayFiles = spec.overlays.map { ov ->
                val f = File.createTempFile("ovl", ".pcm", workDir).also(temps::add)
                PcmFileWriter(f).use { w -> decode(ov.segment.uri, ov.segment.startMs, ov.segment.endMs, w, ::stageProgress) }
                stage++
                f
            }

            // 1. Segments back to back, with optional equal-power crossfade.
            val joined = File.createTempFile("join", ".pcm", workDir).also(temps::add)
            PcmFileWriter(joined).use { w ->
                concat(segmentFiles.zip(spec.segments), msToFrames(spec.crossfadeMs), w)
            }

            // 2. Overlays mixed on top.
            val mixed = if (overlayFiles.isEmpty()) {
                joined
            } else {
                val f = File.createTempFile("mix", ".pcm", workDir).also(temps::add)
                PcmFileWriter(f).use { w -> mix(joined, overlayFiles.zip(spec.overlays), w) }
                f
            }

            val totalFrames = mixed.length() / 4
            if (totalFrames <= 0) throw IllegalStateException("The selection is empty")
            if (totalFrames * 1000L / RATE > MAX_OUTPUT_MS) {
                throw IllegalStateException("Result is longer than 60 minutes")
            }
            progress(0.88)

            // 3. Master gain, normalize, fades, then encode.
            var gain = dbToLinear(spec.masterGainDb)
            if (spec.normalize) {
                val peak = peakOf(mixed)
                // Peak to -0.2 dBFS first, then the user's master gain on top.
                if (peak > 0) gain *= 0.977 / peak
            }
            val encoder: PcmEncoder = if (spec.format == "wav") {
                WavEncoder(output)
            } else {
                AacEncoder(output, spec.bitrate)
            }
            try {
                val fadeIn = msToFrames(spec.fadeInMs)
                val fadeOut = msToFrames(spec.fadeOutMs)
                PcmFileReader(mixed).use { r ->
                    val buf = ShortArray(CHUNK_FRAMES * 2)
                    var frame = 0L
                    while (true) {
                        checkCancelled()
                        val n = r.readFrames(buf, CHUNK_FRAMES)
                        if (n <= 0) break
                        for (i in 0 until n) {
                            val f = frame + i
                            var g = gain
                            if (fadeIn > 0 && f < fadeIn) g *= f.toDouble() / fadeIn
                            if (fadeOut > 0 && f >= totalFrames - fadeOut) {
                                g *= (totalFrames - f).toDouble() / fadeOut
                            }
                            if (g != 1.0) {
                                buf[2 * i] = clip(buf[2 * i] * g)
                                buf[2 * i + 1] = clip(buf[2 * i + 1] * g)
                            }
                        }
                        encoder.write(buf, n * 2)
                        frame += n
                        progress(0.88 + 0.12 * frame / totalFrames)
                    }
                }
                encoder.finish()
            } catch (t: Throwable) {
                encoder.abort()
                output.delete()
                throw t
            }
            return totalFrames * 1000L / RATE
        } finally {
            temps.forEach { it.delete() }
        }
    }

    // ------------------------------------------------------------------
    // Stages
    // ------------------------------------------------------------------

    private fun concat(parts: List<Pair<File, Segment>>, crossfadeFrames: Long, out: PcmFileWriter) {
        var tail: ShortArray? = null // frames held back for the next crossfade
        val buf = ShortArray(CHUNK_FRAMES * 2)
        parts.forEachIndexed { index, (file, seg) ->
            val total = file.length() / 4
            val segGain = dbToLinear(seg.gainDb)
            val fadeIn = msToFrames(seg.fadeInMs)
            val fadeOut = msToFrames(seg.fadeOutMs)
            val prevTail = tail
            val cfIn = if (prevTail != null) min(prevTail.size / 2L, min(crossfadeFrames, total)) else 0L
            val hold = if (index < parts.lastIndex && crossfadeFrames > 0) min(crossfadeFrames, total - cfIn) else 0L
            // Unmixed lead of a tail longer than this segment's crossfade.
            if (prevTail != null) {
                val lead = (prevTail.size / 2 - cfIn).toInt()
                if (lead > 0) out.write(prevTail, lead * 2)
            }
            val nextTail = if (hold > 0) ShortArray((hold * 2).toInt()) else null
            PcmFileReader(file).use { r ->
                var frame = 0L
                while (true) {
                    checkCancelled()
                    val n = r.readFrames(buf, CHUNK_FRAMES)
                    if (n <= 0) break
                    for (i in 0 until n) {
                        val f = frame + i
                        var g = segGain
                        if (fadeIn > 0 && f < fadeIn) g *= f.toDouble() / fadeIn
                        if (fadeOut > 0 && f >= total - fadeOut) g *= (total - f).toDouble() / fadeOut
                        var l = buf[2 * i] * g
                        var rr = buf[2 * i + 1] * g
                        if (f < cfIn && prevTail != null) {
                            val tIdx = (prevTail.size / 2 - cfIn + f).toInt()
                            val w = (f + 0.5) / cfIn
                            val a = kotlin.math.sqrt(1 - w)
                            val b = kotlin.math.sqrt(w)
                            l = prevTail[2 * tIdx] * a + l * b
                            rr = prevTail[2 * tIdx + 1] * a + rr * b
                        }
                        buf[2 * i] = clip(l)
                        buf[2 * i + 1] = clip(rr)
                    }
                    // Route frames: crossfaded/body to output, the last `hold` frames to the tail.
                    val bodyEnd = total - hold
                    val writeCount = (min(frame + n, bodyEnd) - frame).coerceIn(0, n.toLong()).toInt()
                    if (writeCount > 0) out.write(buf, writeCount * 2)
                    if (nextTail != null && writeCount < n) {
                        val dstFrame = (frame + writeCount - bodyEnd).toInt()
                        System.arraycopy(buf, writeCount * 2, nextTail, dstFrame * 2, (n - writeCount) * 2)
                    }
                    frame += n
                }
            }
            tail = nextTail
        }
        tail?.let { out.write(it, it.size) }
    }

    private fun mix(base: File, overlays: List<Pair<File, Overlay>>, out: PcmFileWriter) {
        val baseFrames = base.length() / 4
        val readers = overlays.map { (f, _) -> PcmFileReader(f) }
        try {
            val starts = overlays.map { (_, ov) -> msToFrames(ov.offsetMs) }
            val lengths = overlays.map { (f, _) -> f.length() / 4 }
            val gains = overlays.map { (_, ov) -> dbToLinear(ov.segment.gainDb) }
            val fadeIns = overlays.map { (_, ov) -> msToFrames(ov.segment.fadeInMs) }
            val fadeOuts = overlays.map { (_, ov) -> msToFrames(ov.segment.fadeOutMs) }
            var total = baseFrames
            for (i in overlays.indices) total = max(total, starts[i] + lengths[i])
            val mixBuf = FloatArray(CHUNK_FRAMES * 2)
            val tmp = ShortArray(CHUNK_FRAMES * 2)
            val outBuf = ShortArray(CHUNK_FRAMES * 2)
            PcmFileReader(base).use { baseReader ->
                var frame = 0L
                while (frame < total) {
                    checkCancelled()
                    val n = min(CHUNK_FRAMES.toLong(), total - frame).toInt()
                    java.util.Arrays.fill(mixBuf, 0f)
                    val got = baseReader.readFrames(tmp, n)
                    for (i in 0 until got * 2) mixBuf[i] = tmp[i].toFloat()
                    for (k in overlays.indices) {
                        val s = starts[k]
                        val len = lengths[k]
                        val from = max(frame, s)
                        val to = min(frame + n, s + len)
                        if (from >= to) continue
                        val count = (to - from).toInt()
                        val read = readers[k].readFrames(tmp, count)
                        for (i in 0 until read) {
                            val local = from - s + i
                            var g = gains[k]
                            if (fadeIns[k] > 0 && local < fadeIns[k]) g *= local.toDouble() / fadeIns[k]
                            if (fadeOuts[k] > 0 && local >= len - fadeOuts[k]) g *= (len - local).toDouble() / fadeOuts[k]
                            val o = ((from - frame).toInt() + i) * 2
                            mixBuf[o] += (tmp[2 * i] * g).toFloat()
                            mixBuf[o + 1] += (tmp[2 * i + 1] * g).toFloat()
                        }
                    }
                    for (i in 0 until n * 2) outBuf[i] = clip(mixBuf[i].toDouble())
                    out.write(outBuf, n * 2)
                    frame += n
                }
            }
        } finally {
            readers.forEach { it.close() }
        }
    }

    private fun peakOf(file: File): Double {
        var peak = 0
        PcmFileReader(file).use { r ->
            val buf = ShortArray(CHUNK_FRAMES * 2)
            while (true) {
                checkCancelled()
                val n = r.readFrames(buf, CHUNK_FRAMES)
                if (n <= 0) break
                for (i in 0 until n * 2) peak = max(peak, abs(buf[i].toInt()))
            }
        }
        return peak / 32768.0
    }

    // ------------------------------------------------------------------
    // Decoding
    // ------------------------------------------------------------------

    interface PcmSink {
        /** [buf] holds [len] interleaved stereo 44.1 kHz samples. */
        fun write(buf: ShortArray, len: Int)
    }

    private data class Probe(val durationMs: Long, val sampleRate: Int, val channels: Int, val mime: String)

    private fun openExtractor(uri: Uri): MediaExtractor {
        val extractor = MediaExtractor()
        if (uri.scheme == "file" || uri.scheme == null) {
            extractor.setDataSource(uri.path ?: uri.toString())
        } else {
            extractor.setDataSource(context, uri, null)
        }
        return extractor
    }

    private fun audioTrack(extractor: MediaExtractor): Int =
        (0 until extractor.trackCount).firstOrNull {
            extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true
        } ?: throw IllegalArgumentException("This file has no audio track")

    private fun probe(uri: Uri): Probe {
        val extractor = openExtractor(uri)
        try {
            val format = extractor.getTrackFormat(audioTrack(extractor))
            return Probe(
                durationMs = if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION) / 1000 else 0,
                sampleRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE),
                channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT),
                mime = format.getString(MediaFormat.KEY_MIME) ?: "audio/*",
            )
        } finally {
            extractor.release()
        }
    }

    /**
     * Decodes [startMs, endMs) of [uri] to 44.1 kHz stereo PCM in [sink].
     *
     * Uses MediaCodec's asynchronous callback mode: Codec2 software decoders
     * run several times faster than with a synchronous dequeue loop.
     */
    fun decode(uri: Uri, startMs: Long, endMs: Long, sink: PcmSink, progress: (Double) -> Unit) {
        val extractor = openExtractor(uri)
        val thread = android.os.HandlerThread("studio-decode").apply { start() }
        var codec: MediaCodec? = null
        try {
            val track = audioTrack(extractor)
            extractor.selectTrack(track)
            val format = extractor.getTrackFormat(track)
            val mime = format.getString(MediaFormat.KEY_MIME)!!
            val durationUs = if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION) else 0L
            val startUs = max(0L, startMs) * 1000L
            val endUs = if (endMs < 0) Long.MAX_VALUE else endMs * 1000L
            if (endUs <= startUs) return
            if (startUs > 0) extractor.seekTo(startUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            val spanUs = (if (endUs == Long.MAX_VALUE) durationUs else endUs) - startUs

            val decoder = MediaCodec.createDecoderByType(mime)
            codec = decoder
            val state = AsyncDecodeState(
                srcRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE),
                srcChannels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT),
            )
            val resampler = Resampler(state.srcRate, sink)

            decoder.setCallback(object : MediaCodec.Callback() {
                override fun onInputBufferAvailable(c: MediaCodec, index: Int) {
                    if (state.finished || state.inputDone) return
                    try {
                        val inBuf = c.getInputBuffer(index) ?: return
                        val size = extractor.readSampleData(inBuf, 0)
                        val time = extractor.sampleTime
                        if (size < 0 || cancelled || (endUs != Long.MAX_VALUE && time > endUs + 200_000)) {
                            c.queueInputBuffer(index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            state.inputDone = true
                        } else {
                            c.queueInputBuffer(index, 0, size, time, 0)
                            extractor.advance()
                        }
                    } catch (t: Throwable) {
                        state.finish(t)
                    }
                }

                override fun onOutputBufferAvailable(c: MediaCodec, index: Int, info: MediaCodec.BufferInfo) {
                    if (state.finished) return
                    try {
                        if (cancelled) {
                            c.releaseOutputBuffer(index, false)
                            state.finish(CancelledException())
                            return
                        }
                        var reachedEnd = false
                        val ch = state.srcChannels
                        if (info.size > 0 && ch > 0) {
                            val out = c.getOutputBuffer(index)!!
                            out.position(info.offset)
                            out.limit(info.offset + info.size)
                            out.order(ByteOrder.nativeOrder())
                            val samples = if (state.floatPcm) info.size / 4 else info.size / 2
                            val frames = samples / ch
                            if (state.stereo.size < frames * 2) state.stereo = ShortArray(frames * 2)
                            val stereo = state.stereo
                            if (state.floatPcm) {
                                if (state.floatScratch.size < samples) state.floatScratch = FloatArray(samples)
                                val fs = state.floatScratch
                                out.asFloatBuffer().get(fs, 0, samples)
                                for (f in 0 until frames) {
                                    val l = fs[f * ch]
                                    val r = if (ch > 1) fs[f * ch + 1] else l
                                    stereo[2 * f] = clip(l * 32767.0)
                                    stereo[2 * f + 1] = clip(r * 32767.0)
                                }
                            } else if (ch == 2) {
                                out.asShortBuffer().get(stereo, 0, frames * 2)
                            } else {
                                if (state.shortScratch.size < samples) state.shortScratch = ShortArray(samples)
                                val ss = state.shortScratch
                                out.asShortBuffer().get(ss, 0, samples)
                                for (f in 0 until frames) {
                                    val l = ss[f * ch]
                                    stereo[2 * f] = l
                                    stereo[2 * f + 1] = if (ch > 1) ss[f * ch + 1] else l
                                }
                            }
                            // Keep only frames inside [startUs, endUs).
                            val pts = info.presentationTimeUs
                            val frameUs = 1_000_000.0 / state.srcRate
                            val from = if (pts < startUs) ((startUs - pts) / frameUs).toInt().coerceIn(0, frames) else 0
                            val to = if (endUs != Long.MAX_VALUE && pts + frames * frameUs > endUs) {
                                ((endUs - pts) / frameUs).toInt().coerceIn(0, frames)
                            } else {
                                frames
                            }
                            if (to > from) resampler.process(stereo, from, to)
                            if (endUs != Long.MAX_VALUE && pts + frames * frameUs >= endUs) reachedEnd = true
                            if (spanUs > 0 && pts - state.lastReport > 250_000) {
                                state.lastReport = pts
                                progress(((pts - startUs).toDouble() / spanUs).coerceIn(0.0, 1.0))
                            }
                        }
                        c.releaseOutputBuffer(index, false)
                        if (reachedEnd || info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) state.finish()
                    } catch (t: Throwable) {
                        state.finish(t)
                    }
                }

                override fun onError(c: MediaCodec, e: MediaCodec.CodecException) = state.finish(e)

                override fun onOutputFormatChanged(c: MediaCodec, of: MediaFormat) {
                    state.srcRate = of.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    state.srcChannels = of.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    state.floatPcm = Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
                        of.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                        of.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_FLOAT
                    resampler.setInputRate(state.srcRate)
                }
            }, android.os.Handler(thread.looper))
            decoder.configure(format, null, null, 0)
            decoder.start()
            while (!state.done.await(100, java.util.concurrent.TimeUnit.MILLISECONDS)) {
                if (cancelled) state.finish(CancelledException())
            }
            // Stop the codec before touching the sink from this thread.
            try {
                decoder.stop()
            } catch (_: Throwable) {
            }
            // Let any callback already running on the codec thread return.
            val barrier = java.util.concurrent.CountDownLatch(1)
            android.os.Handler(thread.looper).post { barrier.countDown() }
            barrier.await(1, java.util.concurrent.TimeUnit.SECONDS)
            state.failure?.let { throw it }
            resampler.flush()
            progress(1.0)
        } finally {
            try {
                codec?.stop()
            } catch (_: Throwable) {
            }
            codec?.release()
            thread.quitSafely()
            extractor.release()
        }
    }

    private class AsyncDecodeState(var srcRate: Int, var srcChannels: Int) {
        var floatPcm = false
        var stereo = ShortArray(0)
        var shortScratch = ShortArray(0)
        var floatScratch = FloatArray(0)
        var lastReport = 0L
        var inputDone = false
        val done = java.util.concurrent.CountDownLatch(1)

        @Volatile
        var failure: Throwable? = null

        @Volatile
        var finished = false

        fun finish(t: Throwable? = null) {
            if (finished) return
            failure = t
            finished = true
            done.countDown()
        }
    }

    /** Streaming linear-interpolation resampler to [RATE], stereo. */
    private class Resampler(private var inRate: Int, private val sink: PcmSink) {
        private val out = ShortArray(CHUNK_FRAMES * 2)
        private var outLen = 0
        private var pos = 0.0 // next output position, in input frames relative to `base`
        private var lastL = 0
        private var lastR = 0
        private var haveLast = false

        fun setInputRate(rate: Int) {
            if (rate > 0) inRate = rate
        }

        fun process(buf: ShortArray, from: Int, to: Int) {
            if (inRate == RATE) {
                for (f in from until to) emit(buf[2 * f].toInt(), buf[2 * f + 1].toInt())
                return
            }
            val step = inRate.toDouble() / RATE
            val len = to - from
            // Position -1 refers to the last frame of the previous buffer.
            while (true) {
                val idx = kotlin.math.floor(pos).toInt()
                if (idx + 1 >= len) break
                val frac = pos - idx
                val l0: Int
                val r0: Int
                if (idx < 0) {
                    if (!haveLast) {
                        pos = 0.0
                        continue
                    }
                    l0 = lastL; r0 = lastR
                } else {
                    l0 = buf[2 * (from + idx)].toInt(); r0 = buf[2 * (from + idx) + 1].toInt()
                }
                val l1 = buf[2 * (from + idx + 1)].toInt()
                val r1 = buf[2 * (from + idx + 1) + 1].toInt()
                emit((l0 + (l1 - l0) * frac).roundToInt(), (r0 + (r1 - r0) * frac).roundToInt())
                pos += step
            }
            if (len > 0) {
                lastL = buf[2 * (to - 1)].toInt()
                lastR = buf[2 * (to - 1) + 1].toInt()
                haveLast = true
                pos -= len
            }
        }

        private fun emit(l: Int, r: Int) {
            out[outLen++] = l.coerceIn(-32768, 32767).toShort()
            out[outLen++] = r.coerceIn(-32768, 32767).toShort()
            if (outLen == out.size) {
                sink.write(out, outLen)
                outLen = 0
            }
        }

        fun flush() {
            if (outLen > 0) sink.write(out, outLen)
            outLen = 0
        }
    }

    // ------------------------------------------------------------------
    // PCM files
    // ------------------------------------------------------------------

    private class PcmFileWriter(file: File) : PcmSink, Closeable {
        private val stream = BufferedOutputStream(FileOutputStream(file), 1 shl 16)
        private var bytes = ByteArray(0)

        override fun write(buf: ShortArray, len: Int) {
            if (bytes.size < len * 2) bytes = ByteArray(len * 2)
            for (i in 0 until len) {
                val v = buf[i].toInt()
                bytes[2 * i] = (v and 0xff).toByte()
                bytes[2 * i + 1] = ((v shr 8) and 0xff).toByte()
            }
            stream.write(bytes, 0, len * 2)
        }

        override fun close() = stream.close()
    }

    private class PcmFileReader(file: File) : Closeable {
        private val stream = BufferedInputStream(FileInputStream(file), 1 shl 16)
        private var bytes = ByteArray(0)

        /** Reads up to [frames] stereo frames; returns the count read. */
        fun readFrames(dst: ShortArray, frames: Int): Int {
            val want = frames * 4
            if (bytes.size < want) bytes = ByteArray(want)
            var got = 0
            while (got < want) {
                val n = stream.read(bytes, got, want - got)
                if (n < 0) break
                got += n
            }
            val framesRead = got / 4
            for (i in 0 until framesRead * 2) {
                dst[i] = ((bytes[2 * i].toInt() and 0xff) or (bytes[2 * i + 1].toInt() shl 8)).toShort()
            }
            return framesRead
        }

        override fun close() = stream.close()
    }

    // ------------------------------------------------------------------
    // Encoders
    // ------------------------------------------------------------------

    private interface PcmEncoder {
        fun write(buf: ShortArray, len: Int)
        fun finish()
        fun abort()
    }

    private class WavEncoder(private val file: File) : PcmEncoder {
        private val raf = RandomAccessFile(file, "rw").apply { setLength(0); write(ByteArray(44)) }
        private var dataBytes = 0L
        private var bytes = ByteArray(0)

        override fun write(buf: ShortArray, len: Int) {
            if (bytes.size < len * 2) bytes = ByteArray(len * 2)
            for (i in 0 until len) {
                val v = buf[i].toInt()
                bytes[2 * i] = (v and 0xff).toByte()
                bytes[2 * i + 1] = ((v shr 8) and 0xff).toByte()
            }
            raf.write(bytes, 0, len * 2)
            dataBytes += len * 2
        }

        override fun finish() {
            val h = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
            h.put("RIFF".toByteArray()); h.putInt((36 + dataBytes).toInt())
            h.put("WAVE".toByteArray()); h.put("fmt ".toByteArray())
            h.putInt(16); h.putShort(1); h.putShort(CHANNELS.toShort())
            h.putInt(RATE); h.putInt(RATE * CHANNELS * 2)
            h.putShort((CHANNELS * 2).toShort()); h.putShort(16)
            h.put("data".toByteArray()); h.putInt(dataBytes.toInt())
            raf.seek(0)
            raf.write(h.array())
            raf.close()
        }

        override fun abort() {
            try {
                raf.close()
            } catch (_: Throwable) {
            }
        }
    }

    /** AAC-LC in an MPEG-4 (.m4a) container via the platform encoder. */
    private class AacEncoder(file: File, bitrate: Int) : PcmEncoder {
        private val codec: MediaCodec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        private val muxer = MediaMuxer(file.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        private var track = -1
        private var muxerStarted = false
        private var framesQueued = 0L
        private val info = MediaCodec.BufferInfo()

        init {
            val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, RATE, CHANNELS)
            format.setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
            format.setInteger(MediaFormat.KEY_BIT_RATE, bitrate)
            format.setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, CHUNK_FRAMES * 4 * 2)
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            codec.start()
        }

        override fun write(buf: ShortArray, len: Int) {
            var offset = 0
            while (offset < len) {
                val inIdx = codec.dequeueInputBuffer(TIMEOUT_US)
                if (inIdx >= 0) {
                    val inBuf = codec.getInputBuffer(inIdx)!!
                    inBuf.clear()
                    inBuf.order(ByteOrder.nativeOrder())
                    val count = min(len - offset, inBuf.capacity() / 2) and 1.inv()
                    inBuf.asShortBuffer().put(buf, offset, count)
                    val ptsUs = framesQueued * 1_000_000L / RATE
                    codec.queueInputBuffer(inIdx, 0, count * 2, ptsUs, 0)
                    framesQueued += count / 2
                    offset += count
                }
                drain(false)
            }
        }

        private fun drain(endOfStream: Boolean) {
            while (true) {
                val outIdx = codec.dequeueOutputBuffer(info, if (endOfStream) TIMEOUT_US else 0)
                when {
                    outIdx == MediaCodec.INFO_TRY_AGAIN_LATER -> if (!endOfStream) return
                    outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        track = muxer.addTrack(codec.outputFormat)
                        muxer.start()
                        muxerStarted = true
                    }
                    outIdx >= 0 -> {
                        val out = codec.getOutputBuffer(outIdx)!!
                        val isConfig = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
                        if (!isConfig && info.size > 0 && muxerStarted) {
                            out.position(info.offset)
                            out.limit(info.offset + info.size)
                            muxer.writeSampleData(track, out, info)
                        }
                        codec.releaseOutputBuffer(outIdx, false)
                        if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
                    }
                }
            }
        }

        override fun finish() {
            var queued = false
            while (!queued) {
                val inIdx = codec.dequeueInputBuffer(TIMEOUT_US)
                if (inIdx >= 0) {
                    codec.queueInputBuffer(inIdx, 0, 0, framesQueued * 1_000_000L / RATE, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                    queued = true
                } else {
                    drain(false)
                }
            }
            drain(true)
            codec.stop()
            codec.release()
            if (muxerStarted) muxer.stop()
            muxer.release()
        }

        override fun abort() {
            try {
                codec.stop()
            } catch (_: Throwable) {
            }
            codec.release()
            try {
                if (muxerStarted) muxer.stop()
            } catch (_: Throwable) {
            }
            muxer.release()
        }
    }

    // ------------------------------------------------------------------

    private fun msToFrames(ms: Long): Long = max(0L, ms) * RATE / 1000L

    private fun dbToLinear(db: Double): Double = 10.0.pow(db / 20.0)

    private fun clip(v: Double): Short = v.roundToInt().coerceIn(-32768, 32767).toShort()

    private fun clip(v: Float): Short = clip(v.toDouble())
}
