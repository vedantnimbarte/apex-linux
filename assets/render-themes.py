#!/usr/bin/python3
"""Render a wallpaper for each bundled theme that has none (themes/<id>/wallpapers/1.jpg).
Soft blurred colour fields from the theme's palette. Needs python3-pil. Run: python3 assets/render-themes.py"""
import json
import os
import random
from PIL import Image, ImageDraw, ImageFilter

here = os.path.dirname(os.path.abspath(__file__))
themes = os.path.join(here, "..", "config", "includes.chroot", "usr", "share", "apex", "themes")
W, H, S = 3840, 2160, 4          # drawn at 1/S size, blurred, then scaled up (smooth, so no detail lost)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


for tid in sorted(os.listdir(themes)):
    with open(os.path.join(themes, tid, "theme.json")) as f:
        t = json.load(f)
    if "wallpapers" in t:
        continue
    c = t["colors"]
    rnd = random.Random(tid)                    # same picture on every run
    w, h = W // S, H // S
    img = Image.new("RGB", (w, h), rgb(c["background"]))
    layer = Image.new("RGB", (w, h), rgb(c["background"]))
    d = ImageDraw.Draw(layer)
    for key, size in (("surface", 1.1), ("accent", 0.55), ("magenta", 0.45), ("blue", 0.5), ("cyan", 0.3)):
        cx, cy = rnd.uniform(0.1, 0.9) * w, rnd.uniform(0.2, 1.0) * h
        rx, ry = size * w * rnd.uniform(0.35, 0.6), size * h * rnd.uniform(0.35, 0.6)
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=rgb(c[key]))
    layer = layer.filter(ImageFilter.GaussianBlur(w / 9))
    img = Image.blend(img, layer, 0.55)
    img = img.resize((W, H), Image.LANCZOS)
    noise = Image.effect_noise((W, H), 6).convert("RGB")      # breaks up banding in the gradients
    img = Image.blend(img, noise, 0.025)
    out = os.path.join(themes, tid, "wallpapers")
    os.makedirs(out, exist_ok=True)
    img.save(os.path.join(out, "1.jpg"), quality=88, optimize=True, progressive=True)
    print("rendered", tid)
