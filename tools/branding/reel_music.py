"""Original 26 s soundtrack for the Hangout promo reel (synthesized here; no
samples or third-party audio). 104 BPM, A minor, Am–F–C–G.

Run from the repo root:  python tools/branding/reel_music.py
"""
from pathlib import Path
import sys
import wave

import numpy as np

SR = 44100
BPM = 104
BEAT = 60 / BPM
# Optional: reel_music.py <seconds> <out.wav> (defaults: the 26 s reel).
DUR = float(sys.argv[1]) if len(sys.argv) > 1 else 26.0
N = int(SR * DUR)
ROOT = Path(__file__).resolve().parents[2]
t_all = np.arange(N) / SR


def note(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def env(length, a=0.005, d=0.2, s=0.0, r=0.05):
    n = int(length * SR)
    e = np.ones(n)
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    e[:na] = np.linspace(0, 1, max(na, 1))[:na] if na else 1
    if nd:
        e[na:na + nd] = np.linspace(1, s, nd)[: max(0, min(nd, n - na))]
    e[na + nd:] = s
    if nr and n > nr:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


def add(buf, start, sig, gain=1.0):
    i = int(start * SR)
    if i >= len(buf):
        return
    j = min(len(buf), i + len(sig))
    buf[i:j] += sig[: j - i] * gain


def kick():
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    f = 48 + 110 * np.exp(-t * 28)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-t * 7.5)


def clap():
    n = int(0.25 * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(7)
    noise = rng.standard_normal(n)
    # Band-ish: difference of smoothed noise.
    k = np.convolve(noise, np.ones(6) / 6, "same") - np.convolve(noise, np.ones(40) / 40, "same")
    return k * np.exp(-t * 22) * 1.4


def hat(open_=False):
    n = int((0.18 if open_ else 0.05) * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(3)
    noise = rng.standard_normal(n)
    hp = noise - np.convolve(noise, np.ones(4) / 4, "same")
    return hp * np.exp(-t * (14 if open_ else 70))


def saw(freq, length, detune=0.0):
    t = np.arange(int(length * SR)) / SR
    out = 0
    for dt in (-detune, 0, detune):
        out = out + 2 * ((t * freq * (1 + dt)) % 1) - 1
    return out / 3


def lowpass(x, k):
    return np.convolve(x, np.ones(k) / k, "same")


def build():
    L = np.zeros(N)
    R = np.zeros(N)
    bars = int(DUR / (4 * BEAT)) + 1
    prog = [(57, [57, 60, 64]), (53, [53, 57, 60]), (48, [48, 52, 55]), (55, [55, 59, 62])]
    intro_end = 2.4  # brand intro: pad + riser only
    outro = DUR - 4.0  # end card: drums drop to a soft groove

    for b in range(bars):
        root, chord = prog[b % 4]
        bar_t = b * 4 * BEAT
        # Pad (wide, soft).
        pad = sum(lowpass(saw(note(m + 12), 4 * BEAT, 0.004), 30) for m in chord) * 0.07
        pad *= env(4 * BEAT, a=0.4, d=0.1, s=1.0, r=0.4)
        add(L, bar_t, pad, 1.0)
        add(R, bar_t, pad, 0.9)
        for beat in range(4):
            t0 = bar_t + beat * BEAT
            if t0 >= DUR:
                break
            drums = t0 >= intro_end
            soft = t0 >= outro
            if drums:
                add(L, t0, kick(), 0.9 if not soft else 0.55)
                add(R, t0, kick(), 0.9 if not soft else 0.55)
                if beat in (1, 3) and not soft:
                    add(L, t0, clap(), 0.35)
                    add(R, t0, clap(), 0.4)
                for h in (0.5,):
                    add(L, t0 + h * BEAT, hat(beat == 3), 0.16)
                    add(R, t0 + h * BEAT, hat(beat == 3), 0.2)
                # Bass: root on 8ths with octave pop.
                for e8 in range(2):
                    m = root - 12 + (12 if (e8 == 1 and beat % 2 == 1) else 0)
                    bs = lowpass(saw(note(m), BEAT / 2 * 0.9), 18) * env(BEAT / 2 * 0.9, a=0.004, d=0.18, s=0.3, r=0.03)
                    add(L, t0 + e8 * BEAT / 2, bs, 0.22)
                    add(R, t0 + e8 * BEAT / 2, bs, 0.22)
            # Pluck arp (16ths), from the intro on.
            for s16 in range(4):
                ts = t0 + s16 * BEAT / 4
                m = chord[(beat * 4 + s16) % 3] + 24
                tt = np.arange(int(BEAT / 4 * SR)) / SR
                pl = (np.sin(2 * np.pi * note(m) * tt) + 0.3 * np.sin(4 * np.pi * note(m) * tt)) * np.exp(-tt * 18)
                g = 0.05 if t0 < intro_end else 0.075
                add(L, ts, pl, g * (1.2 if s16 % 2 == 0 else 0.7))
                add(R, ts, pl, g * (0.7 if s16 % 2 == 0 else 1.2))

    # Riser into the first drop and a reverse swell before the end card.
    for start, length in ((0.6, 1.8), (DUR - 5.4, 1.4)):
        n = int(length * SR)
        tt = np.arange(n) / SR
        rng = np.random.default_rng(11)
        sw = rng.standard_normal(n) * (tt / length) ** 2 * 0.045
        sw = sw - lowpass(sw, 8)
        add(L, start, sw)
        add(R, start, sw)
    # Final chord swell + fade.
    fade = np.ones(N)
    fl = int(1.6 * SR)
    fade[-fl:] = np.linspace(1, 0, fl) ** 1.5
    fade[: int(0.3 * SR)] = np.linspace(0, 1, int(0.3 * SR))
    L *= fade
    R *= fade
    # Glue: soft saturation + normalize to -1 dBFS.
    mix = np.stack([L, R], axis=1)
    mix = np.tanh(mix * 1.3)
    mix /= np.max(np.abs(mix)) / 0.89
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "store_assets/reels/hangout_reel_music.wav"
    out.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(out), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((mix * 32767).astype(np.int16).tobytes())
    print("music:", out)


if __name__ == "__main__":
    build()
