"""Hangout 4.0.1 product demo, 1920x1080 @30fps, for YouTube.

Every app screen is a genuine screen recording of the 4.0.1 release build on a
real phone (adb screenrecord). Titles, motion graphics and the original
soundtrack (reel_music.py, synthesized; no third-party audio) are added here.

Run from the repo root:
  python tools/branding/reel_music.py 92 store_assets/demo/demo_music.wav
  python tools/branding/demo_video.py <frames_dir>
where <frames_dir>/<clip>/%04d.png are 30 fps frames of store_assets/demo/clips/<clip>.mp4.
"""
from __future__ import annotations

import subprocess
import sys
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw

from brand import CORAL, ORCHID, VIOLET, draw_mark, full_icon
from store_screenshots import BLACK, BOLD, SEMI, background, clean_status, font, gradient_text, phone
from reel_video import clamp, ease_in_out, ease_out, back_out, seg, phone_shadow

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "store_assets/demo"
W, H, FPS = 1920, 1080, 30
FRAMES = Path(sys.argv[1]) if len(sys.argv) > 1 else None
PHONE_W = 430

# (clip, seconds, kicker, title lines, bullets, start offset in the clip)
FEATURES = [
    ("home", 8.0, "HOME", ["Music that", "moves with you"],
     ["Live radio picked for your area", "Your own music, one tap away", "No sign-up, no account"], 0.0),
    ("radio", 9.0, "LIVE RADIO", ["Stations from", "where you are"],
     ["Thousands of stations via radio-browser.info", "Local, worldwide, saved and recent", "Filter by genre or search by name"], 0.5),
    ("area", 7.0, "YOUR AREA", ["You choose", "how local"],
     ["Pick a country or region", "Or share your approximate area once", "Only the area name is kept"], 2.6),
    ("player", 8.5, "PLAYER", ["Keeps playing", "in the background"],
     ["Live song info where stations provide it", "Favourites and sleep timer", "Lock-screen and notification controls"], 0.8),
    ("library", 7.0, "YOUR MUSIC", ["The music", "on your phone"],
     ["Plays audio files already on your device", "Queue, shuffle and repeat", "Stays on your phone"], 2.2),
    ("hub", 5.5, "AUDIO STUDIO", ["A studio in", "your pocket"],
     ["Trim, cut out and split", "Fade and volume", "Merge and mix tracks"], 0.3),
    ("studio", 9.0, "TRIM", ["Edit with a", "live waveform"],
     ["Drag to select the part you keep", "Preview the selection", "Fade in and fade out"], 0.5),
    ("mix", 7.0, "EXPORT", ["Processed on", "your phone"],
     ["M4A at 128 or 192 kbps", "WAV and 256 kbps with Premium", "Save to Music, save as, or share"], 1.0),
    ("eq", 6.5, "SOUND & EQ", ["Tune your", "sound"],
     ["10-band equaliser with presets", "Bass boost and virtualizer"], 0.5),
    ("notifications", 6.5, "NOTIFICATION CENTER", ["Stay in", "the loop"],
     ["News and updates in one place", "Notifications only if you turn them on"], 0.3),
    ("themes", 7.5, "THEMES", ["Make it", "yours"],
     ["Dark, light or auto", "Four colour palettes", "Reduce-motion support"], 0.5),
    ("settings", 6.5, "SETTINGS", ["Help is", "one tap away"],
     ["Help & Contact, Rate App, More Apps", "Privacy Policy and Terms of Use"], 0.8),
    ("premium", 6.0, "PREMIUM · OPTIONAL", ["One-time", "unlock"],
     ["No sponsored promotions", "WAV and 256 kbps Studio exports", "Everything else stays free"], 3.2),
]
INTRO, OUTRO, XF = 4.0, 6.0, 0.4


def timeline():
    t, out = INTRO, []
    for f in FEATURES:
        out.append((t, t + f[1], f))
        t += f[1]
    return out, t + OUTRO


SCENES, DUR = timeline()


@lru_cache(maxsize=None)
def bg_base(seed):
    accents = [(CORAL, VIOLET), ((255, 150, 90), VIOLET), (ORCHID, (90, 60, 230)), ((45, 212, 191), VIOLET)]
    a, b = accents[seed % len(accents)]
    tall = background(seed % 6 + 1, accent=a, accent2=b)  # 1080x1920 portrait art
    return tall.resize((W, int(W * tall.height / tall.width)), Image.BICUBIC).crop((0, 600, W, 600 + H))


@lru_cache(maxsize=None)
def clip_files(name):
    return sorted((FRAMES / name).glob("*.png"))


@lru_cache(maxsize=512)
def clip_frame(name, idx):
    files = clip_files(name)
    idx = max(0, min(len(files) - 1, idx))
    img = Image.open(files[idx]).convert("RGB").resize((1080, 2400), Image.BICUBIC)
    return clean_status(img)


def put_phone(canvas, screen, cx, cy, scale=1.0):
    width = int(PHONE_W * scale)
    body = phone(screen, width)
    sh = phone_shadow(body.width, body.height)
    canvas.alpha_composite(sh, (int(cx - sh.width / 2), int(cy - sh.height / 2)))
    canvas.alpha_composite(body, (int(cx - body.width / 2), int(cy - body.height / 2)))


def brand_corner(canvas):
    mark = mark_small()
    canvas.alpha_composite(mark, (72, 56))
    ImageDraw.Draw(canvas).text((72 + mark.width + 16, 56 + mark.height // 2), "Hangout",
                                font=font(BLACK, 34), fill=(255, 255, 255, 230), anchor="lm")


@lru_cache(maxsize=None)
def mark_small():
    return full_icon(64)


def feature_scene(t, dur, idx, clip, kicker, title, bullets, offset):
    canvas = bg_base(idx).copy().convert("RGBA")
    brand_corner(canvas)
    d = ImageDraw.Draw(canvas)
    left = 150
    # kicker
    p = seg(t, 0.15, 0.6)
    d.text((left, 300 + (1 - p) * 20), kicker, font=font(BOLD, 30), fill=(255, 190, 170, int(255 * p)))
    # title (second line gradient)
    y = 350
    for i, line in enumerate(title):
        q = seg(t, 0.25 + i * 0.12, 0.8 + i * 0.12)
        if q > 0:
            tmp = Image.new("RGBA", (1000, 120), (0, 0, 0, 0))
            if i == 1:
                gradient_text(tmp, (0, 0), line, font(BLACK, 92))
            else:
                ImageDraw.Draw(tmp).text((0, 0), line, font=font(BLACK, 92), fill=(255, 255, 255))
            tmp.putalpha(tmp.split()[3].point(lambda a, q=q: int(a * q)))
            canvas.alpha_composite(tmp, (left, int(y + (1 - q) * 40)))
        y += 104
    # bullets
    y += 40
    for i, b in enumerate(bullets):
        q = seg(t, 0.9 + i * 0.25, 1.4 + i * 0.25)
        if q <= 0:
            continue
        a = int(255 * q)
        x = left + int((1 - q) * 30)
        d.ellipse((x, y + 15, x + 14, y + 29), fill=CORAL + (a,))
        d.text((x + 34, y + 22), b, font=font(SEMI, 38), fill=(228, 220, 250, a), anchor="lm")
        y += 66
    # phone with the real recording
    n = len(clip_files(clip))
    idx_f = int((t + offset) * FPS)
    rise = ease_out(seg(t, 0.0, 0.7))
    put_phone(canvas, clip_frame(clip, min(idx_f, n - 1)), 1440, int(H / 2 + (1 - rise) * 120), scale=1.0)
    # progress dots
    for i in range(len(FEATURES)):
        cx = W // 2 - (len(FEATURES) - 1) * 14 + i * 28
        on = i == idx
        d.ellipse((cx - (7 if on else 4), H - 60 - (7 if on else 4), cx + (7 if on else 4), H - 60 + (7 if on else 4)),
                  fill=(255, 255, 255, 230 if on else 90))
    return canvas


@lru_cache(maxsize=None)
def big_icon(size):
    return full_icon(size)


def intro(t):
    canvas = bg_base(0).copy().convert("RGBA")
    p = back_out(seg(t, 0.1, 0.9, lambda x: clamp(x)))
    size = max(8, int(260 * p))
    icon = big_icon(260).resize((size, size), Image.BICUBIC)
    canvas.alpha_composite(icon, (W // 2 - size // 2, 300 - size // 2 + 90))
    d = ImageDraw.Draw(canvas)
    q = seg(t, 0.8, 1.4)
    if q > 0:
        tmp = Image.new("RGBA", (W, 180), (0, 0, 0, 0))
        gradient_text(tmp, (W // 2, 0), "Hangout", font(BLACK, 150), anchor="ma")
        tmp.putalpha(tmp.split()[3].point(lambda a: int(a * q)))
        canvas.alpha_composite(tmp, (0, int(560 + (1 - q) * 30)))
    r = seg(t, 1.4, 2.0)
    if r > 0:
        d.text((W // 2, 770 + (1 - r) * 20), "Live radio · Your music · Audio Studio",
               font=font(SEMI, 46), fill=(228, 220, 250, int(255 * r)), anchor="ma")
    return canvas


def outro(t):
    canvas = bg_base(3).copy().convert("RGBA")
    p = ease_out(seg(t, 0.1, 0.8))
    icon = big_icon(220)
    canvas.alpha_composite(icon, (W // 2 - 110, int(190 + (1 - p) * 40)))
    d = ImageDraw.Draw(canvas)
    tmp = Image.new("RGBA", (W, 160), (0, 0, 0, 0))
    gradient_text(tmp, (W // 2, 0), "Hangout", font(BLACK, 130), anchor="ma")
    tmp.putalpha(tmp.split()[3].point(lambda a: int(a * p)))
    canvas.alpha_composite(tmp, (0, 450))
    q = seg(t, 0.6, 1.2)
    d.text((W // 2, 640), "Music & radio that moves with you", font=font(SEMI, 50),
           fill=(240, 232, 255, int(255 * q)), anchor="ma")
    r = seg(t, 1.1, 1.7)
    d.text((W // 2, 760), "Free on Android  ·  No account needed",
           font=font(SEMI, 38), fill=(214, 204, 240, int(255 * r)), anchor="ma")
    s = seg(t, 1.6, 2.2)
    d.text((W // 2, 840), "webappypie.com/apps-products", font=font(BOLD, 36),
           fill=(255, 190, 170, int(255 * s)), anchor="ma")
    fade = seg(t, OUTRO - 0.8, OUTRO)
    if fade > 0:
        canvas = Image.blend(canvas, Image.new("RGBA", (W, H), (0, 0, 0, 255)), fade)
    return canvas


def raw_frame(t):
    if t < INTRO:
        return intro(t)
    for i, (a, b, f) in enumerate(SCENES):
        if a <= t < b:
            return feature_scene(t - a, b - a, i, f[0], f[2], f[3], f[4], f[5])
    return outro(t - SCENES[-1][1])


def starts():
    return [INTRO] + [b for _, b, _ in SCENES]


def frame_at(t):
    cur = raw_frame(t)
    for s in starts():
        if s <= t < s + XF:
            prev = raw_frame(s - 1 / FPS)
            k = ease_in_out((t - s) / XF)
            # Slide-push transition: previous scene moves left as the new one enters.
            out = Image.new("RGBA", (W, H))
            off = int(W * k)
            out.alpha_composite(prev, (-off, 0)) if off < W else None
            out.alpha_composite(cur, (W - off, 0))
            return out.convert("RGB")
    return cur.convert("RGB")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    music = OUT / "demo_music.wav"
    out = OUT / "hangout_demo_1920x1080.mp4"
    cmd = ["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
           "-r", str(FPS), "-i", "-", "-i", str(music), "-c:v", "libx264", "-preset", "medium", "-crf", "18",
           "-pix_fmt", "yuv420p", "-profile:v", "high", "-c:a", "aac", "-b:a", "192k", "-shortest",
           "-movflags", "+faststart", str(out)]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    total = int(DUR * FPS)
    for i in range(total):
        proc.stdin.write(frame_at(i / FPS).tobytes())
        if i % 150 == 0:
            print(f"frame {i}/{total}", flush=True)
    proc.stdin.close()
    proc.wait()
    print("demo:", out, f"{DUR:.1f}s")


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[2] == "--stills":
        OUT.mkdir(parents=True, exist_ok=True)
        for t in [1.5, 3.0, INTRO + 0.2] + [a + 2.5 for a, _, _ in SCENES] + [DUR - 4]:
            frame_at(t).resize((960, 540)).save(OUT / f"_preview_{t:05.1f}.png")
    else:
        main()
