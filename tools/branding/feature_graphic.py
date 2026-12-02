"""Google Play feature graphic, 1024x500 (24-bit PNG, no alpha).

Left: brand mark, wordmark, tagline and the three pillars. Right: two real
app screens (Home playing live radio, Studio waveform editor). Key content
stays inside the centre safe area; nothing important touches the edges.

Run from the repo root:  python tools/branding/feature_graphic.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

from brand import CORAL, INDIGO, ORCHID, VIOLET, draw_mark, gradient
from store_screenshots import BLACK, SEMI, font, gradient_text, load, phone, shadowed

ROOT = Path(__file__).resolve().parents[2]
W, H = 1024, 500


def build():
    bg = gradient((W // 4, H // 4), [(0.0, (12, 7, 30)), (0.45, INDIGO), (0.8, VIOLET), (1.0, CORAL)], 20)
    bg = bg.resize((W, H), Image.BICUBIC)
    glow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(glow).ellipse((560, -120, 1180, 520), fill=120)
    glow = glow.filter(ImageFilter.GaussianBlur(90))
    bg = Image.composite(Image.new("RGB", (W, H), (255, 140, 160)), bg, Image.eval(glow, lambda a: a // 3))
    c = bg.convert("RGBA")

    # Radio rings radiating from the mark.
    rings = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rings)
    for i in range(1, 10):
        r = 70 + i * 62
        rd.ellipse((118 - r, 150 - r, 118 + r, 150 + r), outline=(220, 200, 255, max(8, 46 - i * 4)), width=2)
    c.alpha_composite(rings)

    # Phones on the right (real captures).
    home = phone(load("01_home_playing"), 215)
    trim = phone(load("06_trim"), 215)
    for img, (x, y, a) in ((trim, (920, 300, -9)), (home, (775, 330, 7))):
        layer = shadowed(img.rotate(a, resample=Image.BICUBIC, expand=True), blur=24, offset=(0, 16))
        c.alpha_composite(layer, (int(x - layer.width / 2), int(y - layer.height / 2)))

    # Left copy block.
    mark = draw_mark(128, scale=0.95)
    c.alpha_composite(mark, (54, 92))
    d = ImageDraw.Draw(c)
    d.text((178, 158), "Hangout", font=font(BLACK, 74), fill=(255, 255, 255), anchor="lm")
    gradient_text(c, (66, 226), "Music That Moves With You", font(BLACK, 33), colors=(CORAL, ORCHID))
    pill = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pd = ImageDraw.Draw(pill)
    x = 64
    for label in ("Local radio", "Your music", "Audio Studio"):
        w = d.textbbox((0, 0), label, font=font(SEMI, 21))[2] + 36
        pd.rounded_rectangle((x, 292, x + w, 334), radius=21, fill=(255, 255, 255, 34), outline=(255, 255, 255, 90), width=2)
        pd.text((x + w / 2, 313), label, font=font(SEMI, 21), fill=(255, 255, 255, 255), anchor="mm")
        x += w + 10
    c.alpha_composite(pill)
    d.text((66, 366), "Live stations near you · edit audio on your phone",
           font=font(SEMI, 20), fill=(225, 214, 250))

    out = ROOT / "store_assets/feature_graphic.png"
    c.convert("RGB").save(out, optimize=True)
    print("feature graphic:", out)


if __name__ == "__main__":
    build()
