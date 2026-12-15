"""Builds Google Play phone screenshots (1080x1920) from genuine captures of
the running app (store_assets/raw/*.png, taken on a real device).

Every phone screen and every callout is a crop of a real capture; only the
status bar is redrawn (clean 9:41, no personal notification icons).

Run from the repo root:  python tools/branding/store_screenshots.py
"""
from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

from brand import CORAL, ORCHID, VIOLET, draw_mark

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "store_assets/raw"
OUT = ROOT / "store_assets/screenshots"
W, H = 1080, 1920
FONTS = Path("C:/Windows/Fonts")
BLACK = str(FONTS / "seguibl.ttf")
BOLD = str(FONTS / "segoeuib.ttf")
SEMI = str(FONTS / "seguisb.ttf")
NIGHT = (11, 7, 26)


def font(path, size):
    return ImageFont.truetype(path, size)


# ---------------------------------------------------------------- background

def background(seed: int, accent=CORAL, accent2=VIOLET) -> Image.Image:
    rnd = random.Random(seed)
    img = Image.new("RGB", (W, H), NIGHT)
    glow = Image.new("RGB", (W, H), NIGHT)
    d = ImageDraw.Draw(glow)
    blobs = [
        (rnd.uniform(-0.1, 0.4) * W, rnd.uniform(-0.05, 0.25) * H, 0.75 * W, accent2),
        (rnd.uniform(0.6, 1.1) * W, rnd.uniform(0.55, 0.95) * H, 0.7 * W, accent),
        (rnd.uniform(0.2, 0.8) * W, rnd.uniform(0.35, 0.6) * H, 0.45 * W, ORCHID),
    ]
    for x, y, r, col in blobs:
        d.ellipse((x - r, y - r, x + r, y + r), fill=tuple(int(c * 0.55) for c in col))
    glow = glow.filter(ImageFilter.GaussianBlur(170))
    img = Image.blend(img, glow, 0.85)
    # Faint radio rings motif.
    rings = Image.new("L", (W, H), 0)
    rd = ImageDraw.Draw(rings)
    cx, cy = rnd.choice([(W * 0.85, H * 0.12), (W * 0.1, H * 0.8), (W * 0.9, H * 0.75)])
    for i in range(1, 9):
        r = i * 120
        rd.ellipse((cx - r, cy - r, cx + r, cy + r), outline=22, width=3)
    img = Image.composite(Image.new("RGB", (W, H), (210, 190, 255)), img, rings)
    # Subtle grain.
    noise = Image.effect_noise((W, H), 14).convert("L")
    img = Image.blend(img, Image.merge("RGB", (noise,) * 3), 0.035)
    return img


# ---------------------------------------------------------------- screens

def clean_status(img: Image.Image) -> Image.Image:
    """Redraws the status bar: 9:41, signal, wifi, full battery."""
    img = img.convert("RGB").copy()
    bar_h = 88
    bg = img.getpixel((540, bar_h + 6))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, img.width, bar_h), fill=bg)
    lum = 0.299 * bg[0] + 0.587 * bg[1] + 0.114 * bg[2]
    fg = (255, 255, 255) if lum < 140 else (20, 20, 28)
    d.text((48, 44), "9:41", font=font(SEMI, 40), fill=fg, anchor="lm")
    x = img.width - 60
    # Battery.
    d.rounded_rectangle((x - 62, 30, x, 58), radius=7, outline=fg, width=3)
    d.rounded_rectangle((x - 57, 35, x - 5, 53), radius=4, fill=fg)
    d.rectangle((x + 2, 39, x + 6, 49), fill=fg)
    # Wifi.
    wx, wy = x - 110, 58
    for i, r in enumerate((30, 20, 10)):
        d.arc((wx - r, wy - r - 4, wx + r, wy + r - 4), 225, 315, fill=fg, width=5)
    d.ellipse((wx - 4, wy - 8, wx + 4, wy), fill=fg)
    # Signal bars.
    sx = x - 200
    for i in range(4):
        h = 10 + i * 7
        d.rounded_rectangle((sx + i * 12, 58 - h, sx + i * 12 + 8, 58), radius=2, fill=fg)
    return img


def load(name: str) -> Image.Image:
    return clean_status(Image.open(RAW / f"{name}.png"))


def phone(screen: Image.Image, width: int) -> Image.Image:
    """Screen inside a slim modern phone body with a soft rim light."""
    bezel = int(width * 0.028)
    sw = width - 2 * bezel
    sh = int(sw * screen.height / screen.width)
    h = sh + 2 * bezel
    radius = int(width * 0.105)
    body = Image.new("RGBA", (width, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(body)
    bd.rounded_rectangle((0, 0, width - 1, h - 1), radius=radius, fill=(16, 14, 22, 255))
    bd.rounded_rectangle((2, 2, width - 3, h - 3), radius=radius - 2, outline=(92, 84, 120, 255), width=3)
    scr = screen.convert("RGBA").resize((sw, sh), Image.LANCZOS)
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, sw - 1, sh - 1), radius=radius - bezel, fill=255)
    body.paste(scr, (bezel, bezel), mask)
    # Punch-hole camera.
    cx = width // 2
    bd.ellipse((cx - bezel * 0.55, bezel * 1.6, cx + bezel * 0.55, bezel * 2.7), fill=(8, 8, 12, 255))
    return body


def shadowed(layer: Image.Image, blur=40, offset=(0, 30), alpha=170) -> Image.Image:
    pad = blur * 3
    out = Image.new("RGBA", (layer.width + 2 * pad, layer.height + 2 * pad), (0, 0, 0, 0))
    sh = Image.new("RGBA", layer.size, (0, 0, 0, alpha))
    sh.putalpha(Image.eval(layer.split()[3], lambda a: a * alpha // 255))
    out.alpha_composite(sh, (pad + offset[0], pad + offset[1]))
    out = out.filter(ImageFilter.GaussianBlur(blur))
    out.alpha_composite(layer, (pad, pad))
    return out


def place(canvas: Image.Image, layer: Image.Image, cx: int, cy: int, angle=0.0, shadow=True):
    if angle:
        layer = layer.rotate(angle, resample=Image.BICUBIC, expand=True)
    if shadow:
        layer = shadowed(layer)
    canvas.alpha_composite(layer, (int(cx - layer.width / 2), int(cy - layer.height / 2)))


def callout(src: Image.Image, box, scale: float, radius=34, border=(255, 255, 255, 60)) -> Image.Image:
    """A real UI crop, enlarged, as a floating card."""
    crop = src.crop(box).convert("RGBA")
    crop = crop.resize((int(crop.width * scale), int(crop.height * scale)), Image.LANCZOS)
    mask = Image.new("L", crop.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, crop.width - 1, crop.height - 1), radius=radius, fill=255)
    card = Image.new("RGBA", crop.size, (0, 0, 0, 0))
    card.paste(crop, (0, 0), mask)
    ImageDraw.Draw(card).rounded_rectangle((1, 1, crop.width - 2, crop.height - 2), radius=radius, outline=border, width=3)
    return card


# ---------------------------------------------------------------- type

def gradient_text(canvas, xy, text, fnt, colors=(CORAL, ORCHID), anchor="la"):
    d = ImageDraw.Draw(canvas)
    bbox = d.textbbox(xy, text, font=fnt, anchor=anchor)
    w, h = bbox[2] - bbox[0], bbox[3] - bbox[1]
    grad = Image.new("RGBA", (w + 4, h + 4))
    gd = ImageDraw.Draw(grad)
    for x in range(w + 4):
        t = x / max(1, w)
        c = tuple(int(colors[0][i] + (colors[1][i] - colors[0][i]) * t) for i in range(3))
        gd.line((x, 0, x, h + 4), fill=c + (255,))
    mask = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(mask).text(xy, text, font=fnt, fill=255, anchor=anchor)
    m = mask.crop((bbox[0], bbox[1], bbox[0] + w + 4, bbox[1] + h + 4))
    canvas.paste(grad, (bbox[0], bbox[1]), m)


def headline(canvas, lines, top, size=104, sub=None, accent_line=1, align="center"):
    """lines: list of strings; the line at accent_line gets the gradient."""
    d = ImageDraw.Draw(canvas)
    f = font(BLACK, size)
    y = top
    x = W // 2 if align == "center" else 80
    anchor = "ma" if align == "center" else "la"
    for i, line in enumerate(lines):
        if i == accent_line:
            gradient_text(canvas, (x, y), line, f, anchor=anchor)
        else:
            d.text((x, y), line, font=f, fill=(255, 255, 255), anchor=anchor)
        y += int(size * 1.08)
    if sub:
        fs = font(SEMI, 40)
        y += 18
        for s in sub:
            d.text((x, y), s, font=fs, fill=(214, 204, 240), anchor=anchor)
            y += 54
    return y


def chips(canvas, labels, y, center=True):
    overlay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    f = font(SEMI, 34)
    widths = [d.textbbox((0, 0), l, font=f)[2] + 64 for l in labels]
    gap = 18
    total = sum(widths) + gap * (len(labels) - 1)
    x = (W - total) // 2 if center else 80
    for l, w in zip(labels, widths):
        d.rounded_rectangle((x, y, x + w, y + 70), radius=35, fill=(255, 255, 255, 26), outline=(255, 255, 255, 70), width=2)
        d.ellipse((x + 22, y + 29, x + 34, y + 41), fill=CORAL)
        d.text((x + 44, y + 35), l, font=f, fill=(255, 255, 255), anchor="lm")
        x += w + gap
    canvas.alpha_composite(overlay)


def brand_tag(canvas, x=W // 2, y=96):
    mark = draw_mark(96, scale=0.95)
    d = ImageDraw.Draw(canvas)
    f = font(BLACK, 44)
    tw = d.textbbox((0, 0), "Hangout", font=f)[2]
    total = 86 + 12 + tw
    left = x - total // 2
    canvas.alpha_composite(mark, (left - 6, y - 50))
    d.text((left + 92, y), "Hangout", font=f, fill=(255, 255, 255), anchor="lm")


def finish(canvas: Image.Image, name: str):
    OUT.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(OUT / f"{name}.png", optimize=True)


# ---------------------------------------------------------------- slides

def s1_hero():
    c = background(1).convert("RGBA")
    brand_tag(c)
    headline(c, ["Music that", "moves with you"], 190, size=112,
             sub=["Live local radio, your songs and a", "pocket audio studio — in one app."])
    place(c, phone(load("01_home_playing"), 720), W // 2, 1420)
    finish(c, "01_music_that_moves")


def s2_radio():
    c = background(2, accent=(255, 150, 90)).convert("RGBA")
    headline(c, ["Live radio from", "where you are"], 120, size=100,
             sub=["Stations ranked for your area,", "language and mood."])
    scr = load("03_radio")
    place(c, phone(scr, 660), 560, 1300, angle=-4)
    # Real UI crops: the listening-area chip and a live station row.
    place(c, callout(scr, (640, 150, 900, 230), 1.45, radius=60), 840, 640, angle=0)
    place(c, callout(scr, (0, 2000, 1080, 2150), 0.78, radius=36), 600, 1760, angle=0)
    finish(c, "02_local_radio")


def s3_player():
    c = background(3).convert("RGBA")
    headline(c, ["Keeps playing", "in the background"], 120, size=98,
             sub=["Lock your phone or switch apps —", "the music keeps going."])
    chips(c, ["Live song info", "Sleep timer", "Data saver"], 500)
    place(c, phone(load("02_player"), 620), W // 2, 1380)
    finish(c, "03_background_play")


def s4_studio():
    c = background(4, accent=ORCHID, accent2=(90, 60, 230)).convert("RGBA")
    headline(c, ["A studio", "in your pocket"], 120, size=110,
             sub=["Trim, cut, split, merge, mix and fade", "— processed right on your phone."])
    scr = load("04_studio")
    place(c, phone(scr, 650), 640, 1330, angle=4)
    place(c, callout(scr, (40, 300, 530, 740), 0.8), 260, 1120, angle=-6)
    finish(c, "04_pocket_studio")


def s5_trim():
    c = background(5).convert("RGBA")
    headline(c, ["Edit with a", "live waveform"], 120, size=108,
             sub=["Drag to select, nudge to a tenth of", "a second, preview, add fades."])
    scr = load("06_trim")
    place(c, phone(scr, 640), W // 2, 1350)
    place(c, callout(scr, (30, 440, 1050, 980), 0.98, radius=40), W // 2, 1060)
    finish(c, "05_live_waveform")


def s6_merge_mix():
    c = background(6, accent=(255, 110, 150)).convert("RGBA")
    headline(c, ["Merge & mix", "your tracks"], 120, size=112,
             sub=["Join songs with crossfades or layer", "a beat under a voice-over."])
    place(c, phone(load("09_merge"), 560), 380, 1290, angle=6)
    place(c, phone(load("10_mix"), 560), 720, 1380, angle=-5)
    finish(c, "06_merge_and_mix")


def s7_export():
    c = background(7).convert("RGBA")
    headline(c, ["Export", "your way"], 120, size=118,
             sub=["M4A up to 256 kbps or lossless WAV*.", "Save to Music, save anywhere, share."])
    scr = load("08_export_done")
    place(c, phone(scr, 600), 650, 1290, angle=-4)
    place(c, callout(scr, (0, 1560, 1080, 2400), 0.62, radius=44), 370, 1450, angle=5)
    band = Image.new("RGBA", c.size, (0, 0, 0, 0))
    ImageDraw.Draw(band).rectangle((0, 1830, W, H), fill=(11, 7, 26, 235))
    c.alpha_composite(band)
    d = ImageDraw.Draw(c)
    d.text((W // 2, 1858), "*WAV and 256 kbps with Lifetime Premium", font=font(SEMI, 28),
           fill=(190, 180, 220), anchor="ma")
    finish(c, "07_export_your_way")


def s8_themes():
    c = background(8, accent=(45, 212, 191), accent2=VIOLET).convert("RGBA")
    headline(c, ["Make it", "yours"], 120, size=120,
             sub=["4 colour palettes · dark & light"])
    place(c, phone(load("15_home_ember_light"), 470), 270, 1310, angle=8)
    place(c, phone(load("16_home_monsoon_light"), 470), 810, 1310, angle=-8)
    place(c, phone(load("14_home_aurora_dark"), 520), W // 2, 1250)
    finish(c, "08_make_it_yours")


def contact_sheet():
    files = sorted(OUT.glob("0*.png"))
    thumbs = [Image.open(f).resize((270, 480)) for f in files]
    sheet = Image.new("RGB", (270 * 4 + 50, 480 * 2 + 30), (30, 30, 36))
    for i, t in enumerate(thumbs):
        sheet.paste(t, (10 + (i % 4) * 280, 10 + (i // 4) * 490))
    sheet.save(ROOT / "store_assets/screenshots_overview.png")


if __name__ == "__main__":
    for fn in (s1_hero, s2_radio, s3_player, s4_studio, s5_trim, s6_merge_mix, s7_export, s8_themes):
        fn()
    contact_sheet()
    print("screenshots built")
