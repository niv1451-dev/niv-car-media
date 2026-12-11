#!/usr/bin/env python3
"""Generates the placeholder 1024x1024 app icon (opaque PNG, as the App Store requires).

Usage: python3 scripts/generate_app_icon.py [output.png]
Requires Pillow (pip install pillow). Replace with a designer-made icon before release.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZE = 1024
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "App/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
FONT_CANDIDATES = [
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "C:/Windows/Fonts/arialbd.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
]


def lerp(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def main():
    # Dark vertical gradient matching the app background (#080D18 -> #111D30).
    icon = Image.new("RGB", (SIZE, SIZE))
    top, bottom = (0x11, 0x1D, 0x30), (0x08, 0x0D, 0x18)
    draw = ImageDraw.Draw(icon)
    for y in range(SIZE):
        draw.line([(0, y), (SIZE, y)], fill=lerp(top, bottom, y / (SIZE - 1)))

    # Soft blue glow behind the mark.
    glow = Image.new("RGB", (SIZE, SIZE), (0, 0, 0))
    ImageDraw.Draw(glow).ellipse([212, 160, 812, 760], fill=(0x36, 0x5E, 0xCB))
    glow = glow.filter(ImageFilter.GaussianBlur(140))
    icon = Image.blend(icon, Image.composite(glow, icon, glow.convert("L")), 0.55)

    # Rounded gradient plate with the "N" mark (same as the in-app BrandMark).
    plate = Image.new("RGB", (560, 560))
    pdraw = ImageDraw.Draw(plate)
    for y in range(560):
        pdraw.line([(0, y), (560, y)], fill=lerp((0x8B, 0xB4, 0xFF), (0x36, 0x5E, 0xCB), y / 559))
    mask = Image.new("L", (560, 560), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, 559, 559], radius=170, fill=255)
    icon.paste(plate, (232, 210), mask)

    font_path = next((p for p in FONT_CANDIDATES if Path(p).exists()), None)
    font = ImageFont.truetype(font_path, 360) if font_path else ImageFont.load_default()
    draw = ImageDraw.Draw(icon)
    draw.text((512, 490), "N", font=font, fill=(255, 255, 255), anchor="mm")

    small = ImageFont.truetype(font_path, 58) if font_path else ImageFont.load_default()
    draw.text((512, 862), "CAR MEDIA", font=small, fill=(0xC3, 0xD0, 0xE4), anchor="mm")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    icon.save(OUT, "PNG", optimize=True)
    print(f"wrote {OUT} {icon.size} mode={icon.mode}")


if __name__ == "__main__":
    main()
