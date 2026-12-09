#!/usr/bin/env python3
"""Generate Android + iOS launcher icons from the AndVPN brand mark.

Source preference: desktop icon.png (512) > assets/branding/andvpn-mark.png
No Flutter default assets remain after this runs.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
DESKTOP_ICON = Path(
    r"d:\coding_env\web\andvpn\andvpn-desktop\src-tauri\icons\icon.png"
)
MOBILE_MARK = ROOT / "assets" / "branding" / "andvpn-mark.png"
BRAND_BLUE = (37, 99, 235, 255)  # #2563eb


def punch_near_white(im: Image.Image, threshold: int = 245) -> Image.Image:
    """Turn near-white opaque pixels into transparent (adaptive foreground)."""
    px = im.copy()
    data = px.getdata()
    out = []
    for r, g, b, a in data:
        if a > 0 and r >= threshold and g >= threshold and b >= threshold:
            out.append((r, g, b, 0))
        else:
            out.append((r, g, b, a))
    px.putdata(out)
    return px


def load_source() -> Image.Image:
    if DESKTOP_ICON.is_file():
        src = Image.open(DESKTOP_ICON).convert("RGBA")
        # Keep a high-res copy in the mobile branding folder for offline regen.
        out = ROOT / "assets" / "branding" / "andvpn-icon-512.png"
        src.save(out, "PNG")
        print(f"source: {DESKTOP_ICON} -> cached {out}")
        return src
    if MOBILE_MARK.is_file():
        print(f"source: {MOBILE_MARK}")
        return Image.open(MOBILE_MARK).convert("RGBA")
    raise SystemExit("No AndVPN brand source found")


def fit_on_canvas(
    mark: Image.Image,
    size: int,
    *,
    bg: tuple[int, int, int, int] | None,
    pad_ratio: float = 0.12,
) -> Image.Image:
    canvas = Image.new("RGBA", (size, size), bg if bg is not None else (0, 0, 0, 0))
    inner = max(1, int(size * (1.0 - 2 * pad_ratio)))
    scaled = mark.copy()
    scaled.thumbnail((inner, inner), Image.Resampling.LANCZOS)
    x = (size - scaled.width) // 2
    y = (size - scaled.height) // 2
    canvas.alpha_composite(scaled, (x, y))
    return canvas


def save_png(im: Image.Image, path: Path, *, flatten_rgb: bool = False) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if flatten_rgb:
        bg = Image.new("RGB", im.size, (255, 255, 255))
        bg.paste(im, mask=im.split()[-1] if im.mode == "RGBA" else None)
        bg.save(path, "PNG", optimize=True)
    else:
        im.save(path, "PNG", optimize=True)
    print(f"wrote {path.relative_to(ROOT)} ({path.stat().st_size} B)")


def generate_android(mark: Image.Image, shield: Image.Image) -> None:
    res = ROOT / "android" / "app" / "src" / "main" / "res"
    densities = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, size in densities.items():
        # Legacy launcher: white square with centered shield (no Flutter logo).
        icon = fit_on_canvas(mark, size, bg=(255, 255, 255, 255), pad_ratio=0.1)
        save_png(icon, res / folder / "ic_launcher.png", flatten_rgb=True)

    # Adaptive icon layers (xxxhdpi 432 = 108dp * 4).
    anydpi = res / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (res / "mipmap-xxxhdpi").mkdir(parents=True, exist_ok=True)

    # Density foregrounds for quality on lower buckets (transparent surround).
    for folder, size in {
        "mipmap-mdpi": 108,
        "mipmap-hdpi": 162,
        "mipmap-xhdpi": 216,
        "mipmap-xxhdpi": 324,
        "mipmap-xxxhdpi": 432,
    }.items():
        layer = fit_on_canvas(shield, size, bg=None, pad_ratio=0.22)
        save_png(layer, res / folder / "ic_launcher_foreground.png")

    for folder, size in {
        "mipmap-mdpi": 108,
        "mipmap-hdpi": 162,
        "mipmap-xhdpi": 216,
        "mipmap-xxhdpi": 324,
        "mipmap-xxxhdpi": 432,
    }.items():
        solid = Image.new("RGB", (size, size), BRAND_BLUE[:3])
        save_png(
            solid.convert("RGBA"),
            res / folder / "ic_launcher_background.png",
            flatten_rgb=True,
        )

    (anydpi / "ic_launcher.xml").write_text(
        """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
""",
        encoding="utf-8",
    )
    print(f"wrote {(anydpi / 'ic_launcher.xml').relative_to(ROOT)}")

    # Splash drawable bitmap.
    splash = fit_on_canvas(mark, 288, bg=(255, 255, 255, 255), pad_ratio=0.18)
    save_png(splash, res / "drawable" / "splash_mark.png", flatten_rgb=True)
    save_png(splash, res / "drawable-v21" / "splash_mark.png", flatten_rgb=True)


def generate_ios(mark: Image.Image) -> None:
    iconset = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    # (filename, pixel size) — matches Contents.json
    specs = [
        ("Icon-App-20x20@1x.png", 20),
        ("Icon-App-20x20@2x.png", 40),
        ("Icon-App-20x20@3x.png", 60),
        ("Icon-App-29x29@1x.png", 29),
        ("Icon-App-29x29@2x.png", 58),
        ("Icon-App-29x29@3x.png", 87),
        ("Icon-App-40x40@1x.png", 40),
        ("Icon-App-40x40@2x.png", 80),
        ("Icon-App-40x40@3x.png", 120),
        ("Icon-App-60x60@2x.png", 120),
        ("Icon-App-60x60@3x.png", 180),
        ("Icon-App-76x76@1x.png", 76),
        ("Icon-App-76x76@2x.png", 152),
        ("Icon-App-83.5x83.5@2x.png", 167),
        ("Icon-App-1024x1024@1x.png", 1024),
    ]
    for name, size in specs:
        # iOS marketing icons must be opaque RGB (no alpha).
        icon = fit_on_canvas(mark, size, bg=(255, 255, 255, 255), pad_ratio=0.1)
        save_png(icon, iconset / name, flatten_rgb=True)

    launch = ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset"
    for name, size in [
        ("LaunchImage.png", 168),
        ("LaunchImage@2x.png", 336),
        ("LaunchImage@3x.png", 504),
    ]:
        img = fit_on_canvas(mark, size, bg=(255, 255, 255, 255), pad_ratio=0.2)
        save_png(img, launch / name, flatten_rgb=True)


def main() -> None:
    mark = load_source()
    # Upscale soft source to 1024 working canvas for cleaner downs.
    working = fit_on_canvas(mark, 1024, bg=None, pad_ratio=0.0)
    # Adaptive foreground needs transparent surround (not a white square).
    shield = punch_near_white(working)
    generate_android(working, shield)
    generate_ios(working)
    # Refresh in-app 128 mark from the same source.
    mark128 = fit_on_canvas(working, 128, bg=(255, 255, 255, 255), pad_ratio=0.08)
    save_png(mark128, MOBILE_MARK, flatten_rgb=False)
    print("done — Flutter default icons replaced")


if __name__ == "__main__":
    main()
