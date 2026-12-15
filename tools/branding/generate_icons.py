"""Generates Hangout launcher icons (adaptive + legacy + themed/monochrome),
the in-app brand mark, and the 512px Play Store icon.

Run from the repo root:  python tools/branding/generate_icons.py
"""
from pathlib import Path

from PIL import Image

from brand import brand_background, draw_mark, full_icon

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "app/android/app/src/main/res"
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def main():
    for name, f in DENSITIES.items():
        d = RES / f"mipmap-{name}"
        d.mkdir(parents=True, exist_ok=True)
        legacy = round(48 * f)
        full_icon(legacy, "squircle").save(d / "ic_launcher.png")
        full_icon(legacy, "circle").save(d / "ic_launcher_round.png")
        layer = round(108 * f)
        brand_background((layer, layer)).save(d / "ic_launcher_background.png")
        # Mark sized for the 66dp safe zone of the 108dp foreground.
        draw_mark(layer, scale=0.50).save(d / "ic_launcher_foreground.png")
        mono = draw_mark(layer, scale=0.50, mono=True)
        # Monochrome layer: alpha only matters (launcher tints it).
        mono.save(d / "ic_launcher_monochrome.png")

    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(exist_ok=True)
    xml = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
"""
    (anydpi / "ic_launcher.xml").write_text(xml, encoding="utf-8")
    (anydpi / "ic_launcher_round.xml").write_text(xml, encoding="utf-8")

    # Splash (Android 12+ windowSplashScreenAnimatedIcon): mark on transparent,
    # sized for the 160dp icon area (inner 2/3 visible).
    for name, f in DENSITIES.items():
        d = RES / f"drawable-{name}"
        d.mkdir(parents=True, exist_ok=True)
        draw_mark(round(288 * f), scale=0.62).save(d / "splash_mark.png")

    # Flutter asset for the animated splash and in-app branding.
    assets = ROOT / "app/assets/branding"
    assets.mkdir(parents=True, exist_ok=True)
    draw_mark(768, scale=0.95).save(assets / "hangout_mark.png")
    full_icon(512, "squircle").save(assets / "hangout_icon.png")

    store = ROOT / "store_assets"
    store.mkdir(exist_ok=True)
    full_icon(512, "square").convert("RGB").save(store / "play_icon_512.png")

    # Preview sheet: different launcher masks.
    prev = Image.new("RGBA", (5 * 220, 240), (238, 238, 244, 255))
    shapes = ["square", "squircle", "circle"]
    for i, s in enumerate(shapes):
        prev.alpha_composite(full_icon(192, s), (14 + i * 220, 24))
    # Themed (monochrome) look on a tinted plate.
    from brand import circle_mask
    plate = Image.new("RGBA", (192, 192), (214, 226, 255, 255))
    m = draw_mark(192, scale=0.60 * 192 / 192 * 1.0, mono=True).split()[3]
    tint = Image.new("RGBA", (192, 192), (34, 61, 140, 255))
    plate.paste(tint, (0, 0), m)
    circ = Image.new("RGBA", (192, 192), (0, 0, 0, 0))
    circ.paste(plate, (0, 0), circle_mask(192))
    prev.alpha_composite(circ, (14 + 3 * 220, 24))
    small = full_icon(48, "circle").resize((96, 96), Image.NEAREST)
    prev.alpha_composite(small, (14 + 4 * 220 + 48, 72))
    prev.save(store / "icon_preview.png")
    print("icons generated")


if __name__ == "__main__":
    main()
