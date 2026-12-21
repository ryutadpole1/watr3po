#!/usr/bin/env python3
import math
import os
from PIL import Image, ImageDraw, ImageOps

SIZE = 1024
img = Image.new("RGB", (SIZE, SIZE))
draw = ImageDraw.Draw(img)

for y in range(SIZE):
    t = y / float(SIZE - 1)
    draw.line(
        [(0, y), (SIZE, y)],
        fill=(int(10 + 8 * t), int(54 - 30 * t), int(42 - 26 * t)),
    )

cx = cy = SIZE / 2.0
radius = SIZE * 0.33
ball = (245, 248, 245)
ink = (10, 20, 16)


def pentagon(x, y, r, rotation=-90):
    return [
        (x + r * math.cos(math.radians(rotation + i * 72)),
         y + r * math.sin(math.radians(rotation + i * 72)))
        for i in range(5)
    ]


draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=ball)
draw.polygon(pentagon(cx, cy, radius * 0.28), fill=ink)

for i in range(5):
    angle = -90 + i * 72
    px = cx + radius * 0.62 * math.cos(math.radians(angle))
    py = cy + radius * 0.62 * math.sin(math.radians(angle))
    draw.polygon(pentagon(px, py, radius * 0.18, rotation=angle + 36), fill=ink)
    vx = cx + radius * 0.28 * math.cos(math.radians(angle))
    vy = cy + radius * 0.28 * math.sin(math.radians(angle))
    draw.line([(vx, vy), (px, py)], fill=ink, width=int(SIZE * 0.018))

draw.ellipse(
    [cx - radius, cy - radius, cx + radius, cy + radius],
    outline=ink,
    width=int(SIZE * 0.018),
)

sizes = {
    "Icon.png": 57,
    "Icon@2x.png": 114,
    "Icon-small.png": 29,
    "Icon-small@2x.png": 58,
    "Icon-40.png": 40,
    "Icon-40@2x.png": 80,
    "Icon-60@2x.png": 120,
    "Icon-72.png": 72,
    "Icon-72@2x.png": 144,
    "Icon-76.png": 76,
    "Icon-76@2x.png": 152,
    "iTunesArtwork": 512,
}

for name, size in sizes.items():
    img.resize((size, size), Image.LANCZOS).save(name, format="PNG", optimize=True)
    print(name, size)

launches = {
    "Default.png": (320, 480),
    "Default@2x.png": (640, 960),
    "Default-568h@2x.png": (640, 1136),
    "Default-Portrait.png": (768, 1024),
    "Default-Portrait@2x.png": (1536, 2048),
}
for name, size in launches.items():
    ImageOps.fit(img, size, method=Image.LANCZOS).save(name, format="PNG", optimize=True)
    print(name, size)
