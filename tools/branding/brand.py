"""Hangout brand mark: shared drawing code for the launcher icon, splash and
store assets. Everything is drawn procedurally (no third-party artwork) and
supersampled for clean edges.

Mark: a location pin (place) holding three equalizer bars (music), with two
radio-wave arcs (live radio) — "Music That Moves With You".
"""
from __future__ import annotations

import math
from PIL import Image, ImageDraw, ImageFilter

# Brand colours (Midnight palette accent + warm Ember accent).
INK = (14, 9, 32)            # deep night
INDIGO = (42, 16, 99)
VIOLET = (124, 58, 237)      # ~ #7C3AED
ORCHID = (168, 85, 247)      # ~ #A855F7
CORAL = (255, 122, 107)      # ~ #FF7A6B
WHITE = (255, 255, 255)


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def gradient(size, stops, angle_deg=135):
    """Linear gradient across `size` (w, h) with [(t, rgb), ...] stops."""
    w, h = size
    img = Image.new("RGB", size)
    px = img.load()
    ang = math.radians(angle_deg)
    dx, dy = math.cos(ang), math.sin(ang)
    # Project corners to normalise t into 0..1.
    proj = [x * dx + y * dy for x in (0, w) for y in (0, h)]
    lo, hi = min(proj), max(proj)
    for y in range(h):
        for x in range(w):
            t = ((x * dx + y * dy) - lo) / (hi - lo)
            for i in range(len(stops) - 1):
                t0, c0 = stops[i]
                t1, c1 = stops[i + 1]
                if t <= t1 or i == len(stops) - 2:
                    u = 0 if t1 == t0 else min(max((t - t0) / (t1 - t0), 0), 1)
                    px[x, y] = lerp(c0, c1, u)
                    break
    return img


def brand_background(size):
    """Full-bleed icon background: night indigo → violet → coral, with a soft
    light bloom upper-left."""
    w, h = size
    small = (max(64, w // 4), max(64, h // 4))
    g = gradient(small, [(0.0, INDIGO), (0.45, VIOLET), (0.75, ORCHID), (1.0, CORAL)], 50)
    g = g.resize(size, Image.BICUBIC)
    # Soft central glow behind the mark.
    glow = Image.new("L", size, 0)
    d = ImageDraw.Draw(glow)
    r = int(min(w, h) * 0.30)
    d.ellipse((w // 2 - r, h // 2 - r, w // 2 + r, h // 2 + r), fill=70)
    glow = glow.filter(ImageFilter.GaussianBlur(min(w, h) * 0.14))
    light = Image.new("RGB", size, (236, 220, 255))
    return Image.composite(light, g, glow)


def pin_path(cx, cy, r, tip):
    """Polygon points for a teardrop pin: circle centre (cx, cy), radius r,
    tip at (cx, tip)."""
    pts = []
    # Tangent angle from tip to circle.
    d = tip - cy
    a = math.asin(r / d)
    start = math.pi / 2 + (math.pi / 2 - a)  # left tangent point angle (from +x, y down)
    # Arc over the top from left tangent to right tangent.
    steps = 160
    a0 = math.pi - (math.pi / 2 - a)
    a1 = 2 * math.pi + (math.pi / 2 - a)
    for i in range(steps + 1):
        ang = a0 + (a1 - a0) * i / steps
        pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
    pts.append((cx, tip))
    return pts


def draw_mark(size, scale=1.0, mono=False, bar_color=None, wave=True):
    """RGBA mark centred in a square canvas of `size`. `scale` = mark height
    as a fraction of the canvas (1.0 → fills the 66/108 adaptive safe zone
    when the canvas is the 108dp foreground)."""
    ss = 4
    S = size * ss
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    unit = S * 0.30 * scale        # pin head radius
    cx = S * 0.5 - unit * 0.16     # nudge left to balance the waves
    cy = S * 0.5 - unit * 0.22
    tip = cy + unit * 1.78
    fg = WHITE + (255,)

    # Soft drop shadow for depth (not in mono).
    if not mono:
        sh = Image.new("L", (S, S), 0)
        ImageDraw.Draw(sh).polygon(pin_path(cx, cy + unit * 0.10, unit, tip + unit * 0.10), fill=110)
        sh = sh.filter(ImageFilter.GaussianBlur(unit * 0.16))
        shadow = Image.new("RGBA", (S, S), (20, 6, 50, 0))
        shadow.putalpha(sh)
        img = Image.alpha_composite(img, shadow)
        d = ImageDraw.Draw(img)

    d.polygon(pin_path(cx, cy, unit, tip), fill=fg)

    # Equalizer bars punched into the pin head.
    bars = [0.58, 1.0, 0.74]
    bw = unit * 0.22
    gap = unit * 0.14
    total = 3 * bw + 2 * gap
    x0 = cx - total / 2
    for i, hfrac in enumerate(bars):
        bh = unit * 1.05 * hfrac
        bx = x0 + i * (bw + gap)
        by0 = cy + unit * 0.05 - bh / 2
        box = (bx, by0, bx + bw, by0 + bh)
        if mono:
            d.rounded_rectangle(box, radius=bw / 2, fill=(0, 0, 0, 0))
        else:
            d.rounded_rectangle(box, radius=bw / 2, fill=(bar_color or VIOLET) + (255,))

    # Radio waves to the upper right.
    if wave:
        wcx, wcy = cx + unit * 0.62, cy - unit * 0.48
        for k, (rad, alpha) in enumerate([(unit * 0.72, 255), (unit * 1.08, 170)]):
            width = int(unit * 0.17)
            bb = (wcx - rad, wcy - rad, wcx + rad, wcy + rad)
            d.arc(bb, start=-62, end=-8, fill=(255, 255, 255, alpha if not mono else 255), width=width)
            # Round caps.
            for ang in (-62, -8):
                a = math.radians(ang)
                px, py = wcx + (rad - width / 2) * math.cos(a), wcy + (rad - width / 2) * math.sin(a)
                d.ellipse((px - width / 2, py - width / 2, px + width / 2, py + width / 2),
                          fill=(255, 255, 255, alpha if not mono else 255))

    return img.resize((size, size), Image.LANCZOS)


def rounded_mask(size, radius_frac=0.225):
    ss = 4
    m = Image.new("L", (size * ss, size * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size * ss - 1, size * ss - 1), radius=int(size * ss * radius_frac), fill=255)
    return m.resize((size, size), Image.LANCZOS)


def circle_mask(size):
    ss = 4
    m = Image.new("L", (size * ss, size * ss), 0)
    ImageDraw.Draw(m).ellipse((0, 0, size * ss - 1, size * ss - 1), fill=255)
    return m.resize((size, size), Image.LANCZOS)


def full_icon(size, shape="squircle"):
    """Composited legacy/store icon."""
    bg = brand_background((size, size)).convert("RGBA")
    mark = draw_mark(size, scale=0.70)
    icon = Image.alpha_composite(bg, mark)
    if shape == "square":
        return icon
    mask = circle_mask(size) if shape == "circle" else rounded_mask(size)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(icon, (0, 0), mask)
    return out
