#!/usr/bin/python3
"""Turn a photo into a theme wallpaper: crop to 16:9, scale to 3840x2160 and tint it lightly toward
the theme's palette (shadows toward its background, highlights toward its foreground, with a touch
of the accent colour). Needs python3-pil.
  python3 assets/grade-wallpaper.py PHOTO THEME_ID OUT.jpg
Sources and licences of the bundled photos: config/includes.chroot/usr/share/osprey/themes/CREDITS.md"""
import json
import os
import sys
from PIL import Image, ImageOps

W, H = 3840, 2160
STRENGTH = 0.22          # how much of the palette tint is mixed in (0 = untouched photo)

src, tid, out = sys.argv[1:4]
here = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(here, "..", "config", "includes.chroot", "usr", "share", "osprey", "themes", tid, "theme.json")) as f:
    c = json.load(f)["colors"]

img = ImageOps.fit(Image.open(src).convert("RGB"), (W, H), Image.LANCZOS, centering=(0.5, 0.5))
# Duotone of the photo's brightness: background -> accent (mid-tones) -> foreground.
tint = ImageOps.colorize(ImageOps.grayscale(img), black=c["background"], mid=c["accent"], white=c["foreground"])
img = Image.blend(img, tint, STRENGTH)
img.save(out, quality=86, optimize=True, progressive=True)
print(out, round(os.path.getsize(out) / 1e6, 2), "MB")
