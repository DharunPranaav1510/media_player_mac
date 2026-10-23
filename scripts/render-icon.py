#!/usr/bin/env python3
"""Renders the app icon iconset (packaging/AppIcon.iconset). `iconutil -c icns` turns it into an .icns on macOS."""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 1024
OUT = os.path.join(os.path.dirname(__file__), "..", "packaging", "AppIcon.iconset")

def squircle_mask(size, n=5.0, inset=0.098):
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)
    c = (size - 1) / 2
    r = size * (0.5 - inset)
    v = (np.abs(xs - c) / r) ** n + (np.abs(ys - c) / r) ** n
    # soft 1.2px edge for antialiasing
    edge = np.clip((1.0 - v) * r / 1.2 / n * 2.0 + 0.5, 0, 1)
    return Image.fromarray((edge * 255).astype(np.uint8), "L")

def radial(size, cx, cy, radius, color, strength):
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)
    d = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2) / radius
    a = np.clip(1 - d, 0, 1) ** 2 * strength
    layer = np.zeros((size, size, 4), np.float32)
    layer[..., 0], layer[..., 1], layer[..., 2], layer[..., 3] = color[0], color[1], color[2], a * 255
    return Image.fromarray(layer.astype(np.uint8), "RGBA")

def render():
    # graphite base with a vertical gradient
    ys = np.linspace(0, 1, S, dtype=np.float32)[:, None]
    base = np.zeros((S, S, 4), np.float32)
    top, bot = np.array([34, 36, 48]), np.array([10, 11, 15])
    for k in range(3):
        base[..., k] = top[k] * (1 - ys) + bot[k] * ys
    base[..., 3] = 255
    img = Image.fromarray(base.astype(np.uint8), "RGBA")
    # coloured glows (violet upper-left, teal lower-right)
    img = Image.alpha_composite(img, radial(S, S * 0.30, S * 0.28, S * 0.78, (140, 100, 255), 0.85))
    img = Image.alpha_composite(img, radial(S, S * 0.80, S * 0.86, S * 0.62, (40, 200, 190), 0.55))

    # glass disc
    disc = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(disc)
    cx = cy = S / 2
    R = S * 0.275
    d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=(255, 255, 255, 38), outline=(255, 255, 255, 110), width=int(S * 0.006))
    img = Image.alpha_composite(img, disc.filter(ImageFilter.GaussianBlur(0.6)))

    # play triangle (slightly right-shifted for optical centre)
    tri = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    td = ImageDraw.Draw(tri)
    tw, th = S * 0.17, S * 0.20
    ox = cx + S * 0.012
    td.polygon([(ox - tw * 0.45, cy - th / 2), (ox - tw * 0.45, cy + th / 2), (ox + tw * 0.62, cy)], fill=(255, 255, 255, 245))
    img = Image.alpha_composite(img, tri.filter(ImageFilter.GaussianBlur(1.0)))

    # waveform bars flanking the disc
    bars = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bars)
    heights = [0.15, 0.085]
    bw, gap = S * 0.022, S * 0.026
    for side in (-1, 1):
        for i, h in enumerate(heights):
            x = cx + side * (R + S * 0.055 + i * (bw + gap))
            hh = S * h * (1 - 0.12 * i) / 2
            alpha = int(235 - i * 60)
            bd.rounded_rectangle([x - bw / 2, cy - hh, x + bw / 2, cy + hh], radius=bw / 2, fill=(255, 255, 255, alpha))
    img = Image.alpha_composite(img, bars.filter(ImageFilter.GaussianBlur(0.8)))

    # clip to squircle, add subtle rim light
    mask = squircle_mask(S)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    rim = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    rim_mask = mask.filter(ImageFilter.GaussianBlur(S * 0.004))
    edge = Image.fromarray(np.clip(np.asarray(mask, np.float32) - np.asarray(rim_mask, np.float32) * 0.0, 0, 255).astype(np.uint8))
    return out

icon = render()
os.makedirs(OUT, exist_ok=True)
sizes = {16: "16x16", 32: "16x16@2x", 33: None, 64: "32x32@2x", 128: "128x128", 256: "128x128@2x",
         257: None, 512: "256x256@2x", 513: None, 1024: "512x512@2x"}
spec = [("icon_16x16.png", 16), ("icon_16x16@2x.png", 32), ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
        ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256), ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
        ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024)]
for name, px in spec:
    icon.resize((px, px), Image.LANCZOS).save(os.path.join(OUT, name))
icon.save(os.path.join(OUT, "..", "AppIcon-preview.png"))
print("wrote", len(spec), "icons")
