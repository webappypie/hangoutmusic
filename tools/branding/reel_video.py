"""Hangout promo reel, 1080x1920 @30fps, 26 s, for Instagram Reels / Shorts.

Every app screen is a genuine screen recording or capture from a real device
(store_assets/reels/clips, store_assets/raw); motion graphics, type and the
original soundtrack (reel_music.py) are composed here.

Run from the repo root:
  python tools/branding/reel_music.py
  python tools/branding/reel_video.py <frames_dir>
where <frames_dir> holds 30fps PNG sequences extracted from the clips:
  ffmpeg -i clips/NAME.mp4 -vf "fps=30,crop=576:1280:72:0" <frames_dir>/NAME/%04d.png
"""
from __future__ import annotations

import math
import subprocess
import sys
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

from brand import CORAL, ORCHID, VIOLET, draw_mark, full_icon
from store_screenshots import BLACK, SEMI, background, clean_status, font, gradient_text, phone

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "store_assets/raw"
OUT = ROOT / "store_assets/reels"
W, H, FPS, DUR = 1080, 1920, 30, 26.0
FRAMES = Path(sys.argv[1]) if len(sys.argv) > 1 else None

# ------------------------------------------------------------------ easing

def clamp(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def ease_out(x):
    x = clamp(x)
    return 1 - (1 - x) ** 3


def ease_in_out(x):
    x = clamp(x)
    return 4 * x ** 3 if x < 0.5 else 1 - (-2 * x + 2) ** 3 / 2


def back_out(x, s=1.7):
    x = clamp(x)
    return 1 + (s + 1) * (x - 1) ** 3 + s * (x - 1) ** 2


def seg(t, a, b, fn=ease_out):
    return fn((t - a) / (b - a)) if b > a else float(t >= a)


# ------------------------------------------------------------------ assets

@lru_cache(maxsize=None)
def bg(seed):
    accents = {1: (CORAL, VIOLET), 2: ((255, 150, 90), VIOLET), 3: (CORAL, VIOLET),
               4: (ORCHID, (90, 60, 230)), 5: ((255, 110, 150), VIOLET), 6: ((45, 212, 191), VIOLET)}
    a, b = accents.get(seed, (CORAL, VIOLET))
    big = background(seed, accent=a, accent2=b).resize((int(W * 1.12), int(H * 1.12)), Image.BICUBIC)
    return big


def bg_frame(seed, t):
    big = bg(seed)
    dx = int((big.width - W) / 2 + math.sin(t * 0.6) * 40)
    dy = int((big.height - H) / 2 + math.cos(t * 0.5) * 50)
    return big.crop((dx, dy, dx + W, dy + H)).convert("RGBA")


@lru_cache(maxsize=4096)
def clip_frame(name, idx):
    files = sorted((FRAMES / name).glob("*.png"))
    idx = max(0, min(len(files) - 1, idx))
    img = Image.open(files[idx]).convert("RGB").resize((1080, 2400), Image.BICUBIC)
    return clean_status(img)


@lru_cache(maxsize=None)
def still(name):
    return clean_status(Image.open(RAW / f"{name}.png"))


@lru_cache(maxsize=None)
def phone_shadow(width, height):
    pad = 90
    m = Image.new("L", (width + 2 * pad, height + 2 * pad), 0)
    ImageDraw.Draw(m).rounded_rectangle((pad, pad + 30, pad + width, pad + height + 30), radius=int(width * 0.1), fill=170)
    m = m.filter(ImageFilter.GaussianBlur(40))
    sh = Image.new("RGBA", m.size, (0, 0, 0, 255))
    sh.putalpha(m)
    return sh


def put_phone(canvas, screen, width, cx, cy, angle=0.0, scale=1.0, alpha=1.0):
    width = int(width * scale)
    if width < 20 or alpha <= 0:
        return
    body = phone(screen, width)
    sh = phone_shadow(body.width, body.height)
    if angle:
        body = body.rotate(angle, resample=Image.BICUBIC, expand=True)
        sh = sh.rotate(angle, resample=Image.BICUBIC, expand=True)
    if alpha < 1:
        body.putalpha(body.split()[3].point(lambda a: int(a * alpha)))
        sh.putalpha(sh.split()[3].point(lambda a: int(a * alpha)))
    canvas.alpha_composite(sh, (int(cx - sh.width / 2), int(cy - sh.height / 2)))
    canvas.alpha_composite(body, (int(cx - body.width / 2), int(cy - body.height / 2)))


def text_layer(lines, size, t, start, accent=1, y=140, stagger=0.12, sub=None):
    """Kinetic headline: each line rises and fades in, accent line gradient."""
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    f = font(BLACK, size)
    yy = y
    for i, line in enumerate(lines):
        p = seg(t, start + i * stagger, start + i * stagger + 0.45)
        if p <= 0:
            yy += int(size * 1.08)
            continue
        tmp = Image.new("RGBA", (W, int(size * 1.4)), (0, 0, 0, 0))
        if i == accent:
            gradient_text(tmp, (W // 2, 0), line, f, anchor="ma")
        else:
            ImageDraw.Draw(tmp).text((W // 2, 0), line, font=f, fill=(255, 255, 255), anchor="ma")
        tmp.putalpha(tmp.split()[3].point(lambda a: int(a * p)))
        layer.alpha_composite(tmp, (0, int(yy + (1 - p) * 60)))
        yy += int(size * 1.08)
    if sub:
        p = seg(t, start + len(lines) * stagger + 0.15, start + len(lines) * stagger + 0.6)
        if p > 0:
            d = ImageDraw.Draw(layer)
            fs = font(SEMI, 40)
            for j, s in enumerate(sub):
                d.text((W // 2, yy + 20 + j * 54 + (1 - p) * 30), s, font=fs,
                       fill=(214, 204, 240, int(255 * p)), anchor="ma")
    return layer


def chip_row(labels, y, p):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if p <= 0:
        return layer
    d = ImageDraw.Draw(layer)
    f = font(SEMI, 34)
    widths = [d.textbbox((0, 0), l, font=f)[2] + 64 for l in labels]
    total = sum(widths) + 18 * (len(labels) - 1)
    x = (W - total) // 2
    for i, (l, w) in enumerate(zip(labels, widths)):
        q = clamp(p * len(labels) - i)
        if q <= 0:
            break
        a = int(255 * q)
        oy = int((1 - ease_out(q)) * 30)
        d.rounded_rectangle((x, y + oy, x + w, y + 70 + oy), radius=35, fill=(255, 255, 255, int(28 * q)),
                            outline=(255, 255, 255, int(80 * q)), width=2)
        d.ellipse((x + 22, y + 29 + oy, x + 34, y + 41 + oy), fill=CORAL + (a,))
        d.text((x + 44, y + 35 + oy), l, font=f, fill=(255, 255, 255, a), anchor="lm")
        x += w + 18
    return layer


def rings(cx, cy, t, n=4, base=160, color=(196, 181, 253)):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for i in range(n):
        p = ((t * 0.55) + i / n) % 1
        r = base + p * 520
        a = int(110 * (1 - p))
        d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=color + (a,), width=4)
    return layer


# ------------------------------------------------------------------ scenes

def s_intro(t):
    c = Image.new("RGBA", (W, H), (14, 9, 32, 255))
    glow = seg(t, 0.0, 1.2)
    if glow > 0:
        g = bg_frame(1, t)
        g.putalpha(int(255 * glow))
        c.alpha_composite(g)
    c.alpha_composite(rings(W // 2, 820, t))
    pop = back_out(seg(t, 0.05, 0.75, lambda x: x))
    size = int(430 * max(0.01, pop))
    if size > 4:
        m = mark_cached(size)
        lift = seg(t, 0.9, 1.5, ease_in_out) * 120
        c.alpha_composite(m, (W // 2 - size // 2, int(820 - size // 2 - lift)))
    p = seg(t, 1.1, 1.7)
    if p > 0:
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(layer).text((W // 2, 1000 + (1 - p) * 40), "Hangout", font=font(BLACK, 150),
                                   fill=(255, 255, 255, int(255 * p)), anchor="ma")
        c.alpha_composite(layer)
    p2 = seg(t, 1.5, 2.1)
    if p2 > 0:
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        spacing = " " if p2 > 0.5 else "  "
        txt = spacing.join("MUSIC THAT MOVES WITH YOU")
        ImageDraw.Draw(layer).text((W // 2, 1200), txt, font=font(SEMI, 30),
                                   fill=(230, 220, 255, int(255 * p2)), anchor="ma")
        c.alpha_composite(layer)
    return c


@lru_cache(maxsize=64)
def mark_cached(size):
    return draw_mark(size, scale=0.95)


def s_radio(t):
    c = bg_frame(2, t)
    c.alpha_composite(text_layer(["Live radio from", "where you are"], 104, t, 0.05,
                                 sub=["Stations near you, ranked for", "your language and mood"]))
    p = seg(t, 0.15, 0.9)
    # home.mp4 then radio.mp4 (real recordings).
    fi = int(t * FPS)
    screen = clip_frame("home", fi + 20) if t < 2.0 else clip_frame("radio", int((t - 2.0) * FPS) + 40)
    put_phone(c, screen, 640, W // 2, int(1330 + (1 - p) * 700), angle=-3 * (1 - p))
    return c


def s_player(t):
    c = bg_frame(3, t)
    c.alpha_composite(text_layer(["Keeps playing", "in the background"], 100, t, 0.0))
    c.alpha_composite(chip_row(["Live song info", "Sleep timer", "Data saver"], 400, seg(t, 0.5, 1.4, lambda x: x)))
    zoom = 1.0 + 0.06 * seg(t, 0.0, 3.0, ease_in_out)
    screen = clip_frame("player", 60 + int(t * FPS))
    put_phone(c, screen, 620, W // 2, 1340, scale=zoom)
    return c


def s_studio(t):
    c = bg_frame(4, t)
    c.alpha_composite(text_layer(["A studio", "in your pocket"], 112, t, 0.0,
                                 sub=["Trim · cut · split · fade — on device"]))
    # Studio recording from 3.0 s (loading → waveform → preview).
    screen = clip_frame("studio", 90 + int(t * FPS * 1.35))
    p = seg(t, 0.0, 0.7)
    put_phone(c, screen, 660, W // 2, int(1350 + (1 - p) * 120), alpha=p)
    return c


def s_tools(t):
    """Merge · Mix · Export: three real stills whipping in on the beat."""
    c = bg_frame(5, t)
    items = [("Merge", "09_merge"), ("Mix", "10_mix"), ("Export", "08_export_done")]
    beat = 60 / 104 * 2  # ~1.15 s
    idx = min(2, int(t / beat))
    local = t - idx * beat
    # Labels row: active word lit.
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    f = font(BLACK, 96)
    x0 = [W // 2 - 330, W // 2, W // 2 + 330]
    for i, (label, _) in enumerate(items):
        lit = i == idx
        if lit:
            gradient_text(layer, (x0[i], 150), label, f, anchor="ma")
        else:
            d.text((x0[i], 150), label, font=f, fill=(255, 255, 255, 90 if i < idx else 50), anchor="ma")
    c.alpha_composite(layer)
    d2 = ImageDraw.Draw(c)
    d2.text((W // 2, 290), "Join songs · layer tracks · save or share", font=font(SEMI, 40),
            fill=(214, 204, 240), anchor="ma")
    # Previous card slides out left, current whips in from right.
    p = seg(local, 0.0, 0.35, ease_out)
    if idx > 0:
        put_phone(c, still(items[idx - 1][1]), 640, int(W // 2 - p * 900), 1300, angle=6 * p, alpha=1 - p * 0.6)
    put_phone(c, still(items[idx][1]), 640, int(W // 2 + (1 - p) * 900), 1300, angle=-6 * (1 - p))
    return c


def s_themes(t):
    c = bg_frame(6, t)
    c.alpha_composite(text_layer(["Make it", "yours"], 120, t, 0.0, sub=["4 palettes · dark & light"]))
    screen = clip_frame("themes", 20 + int(t * FPS * 2.0))
    put_phone(c, screen, 640, W // 2, 1340)
    return c


@lru_cache(maxsize=1)
def end_icon():
    return full_icon(360, "squircle")


def s_end(t):
    c = bg_frame(1, t + 3)
    c.alpha_composite(rings(W // 2, 700, t, base=230))
    p = back_out(seg(t, 0.0, 0.6, lambda x: x))
    s = int(360 * max(0.01, p))
    if s > 4:
        icon = end_icon().resize((s, s), Image.LANCZOS)
        c.alpha_composite(icon, (W // 2 - s // 2, 700 - s // 2))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    q = seg(t, 0.35, 0.9)
    d.text((W // 2, 960 + (1 - q) * 40), "Hangout", font=font(BLACK, 150), fill=(255, 255, 255, int(255 * q)), anchor="ma")
    c.alpha_composite(layer)
    q2 = seg(t, 0.6, 1.1)
    if q2 > 0:
        tl = Image.new("RGBA", (W, 120), (0, 0, 0, 0))
        gradient_text(tl, (W // 2, 0), "Music That Moves With You", font(BLACK, 58), anchor="ma")
        tl.putalpha(tl.split()[3].point(lambda a: int(a * q2)))
        c.alpha_composite(tl, (0, 1150))
    c.alpha_composite(chip_row(["Local radio", "Your music", "Audio Studio"], 1300, seg(t, 0.9, 1.8, lambda x: x)))
    q3 = seg(t, 1.6, 2.1)
    if q3 > 0:
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.rounded_rectangle((W // 2 - 250, 1500, W // 2 + 250, 1600), radius=50, fill=(255, 255, 255, int(240 * q3)))
        d.text((W // 2, 1550), "Free on Android", font=font(BLACK, 44), fill=(60, 25, 140, int(255 * q3)), anchor="mm")
        c.alpha_composite(layer)
    return c


SCENES = [  # (start, end, fn)
    (0.0, 2.6, s_intro),
    (2.6, 7.2, s_radio),
    (7.2, 10.2, s_player),
    (10.2, 14.4, s_studio),
    (14.4, 17.9, s_tools),
    (17.9, 21.4, s_themes),
    (21.4, 26.0, s_end),
]
XF = 0.28  # transition length


def frame_at(t):
    for i, (a, b, fn) in enumerate(SCENES):
        if a <= t < b or (i == len(SCENES) - 1 and t >= a):
            cur = fn(t - a)
            if i > 0 and t - a < XF:
                # Zoom-through cross transition from the previous scene.
                pa, pb, pfn = SCENES[i - 1]
                prev = pfn(t - pa)
                k = ease_in_out((t - a) / XF)
                prev_z = prev.resize((int(W * (1 + 0.12 * k)), int(H * (1 + 0.12 * k))), Image.BILINEAR)
                ox, oy = (prev_z.width - W) // 2, (prev_z.height - H) // 2
                prev_z = prev_z.crop((ox, oy, ox + W, oy + H))
                cur_z = cur.resize((int(W * (1.08 - 0.08 * k)), int(H * (1.08 - 0.08 * k))), Image.BILINEAR)
                ox, oy = (cur_z.width - W) // 2, (cur_z.height - H) // 2
                cur_z = cur_z.crop((ox, oy, ox + W, oy + H))
                return Image.blend(prev_z.convert("RGB"), cur_z.convert("RGB"), k)
            return cur.convert("RGB")
    return SCENES[-1][2](t - SCENES[-1][0]).convert("RGB")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    music = OUT / "hangout_reel_music.wav"
    out = OUT / "hangout_reel_1080x1920.mp4"
    cmd = ["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
           "-r", str(FPS), "-i", "-", "-i", str(music), "-c:v", "libx264", "-preset", "slow", "-crf", "18",
           "-pix_fmt", "yuv420p", "-profile:v", "high", "-c:a", "aac", "-b:a", "192k", "-shortest",
           "-movflags", "+faststart", str(out)]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    total = int(DUR * FPS)
    for i in range(total):
        proc.stdin.write(frame_at(i / FPS).tobytes())
        if i % 60 == 0:
            print(f"frame {i}/{total}", flush=True)
    proc.stdin.close()
    proc.wait()
    print("reel:", out)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[2] == "--stills":
        for t in [0.4, 1.0, 1.9, 3.5, 6.0, 7.4, 8.8, 11.0, 13.5, 14.6, 15.7, 17.2, 18.4, 20.5, 21.6, 23.5, 25.0]:
            frame_at(t).resize((270, 480)).save(OUT / f"_preview_{t:05.1f}.png")
    else:
        main()
