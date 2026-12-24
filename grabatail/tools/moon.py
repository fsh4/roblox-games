"""python moon.py: the toy brick moon behind the big catch scenes, written to assets/images/Moon.png"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
N, CELLS = 2048, 26
cell = N / (CELLS + 2)
rng = np.random.default_rng(4)
TONES = [(255, 246, 214), (255, 239, 190), (250, 226, 168)]
CRATERS = [(8, 8, 3.1), (17, 6.5, 2.0), (18.5, 15.5, 3.6), (9.5, 18, 2.5), (13, 12.5, 1.5), (4.5, 14, 1.7), (14.5, 21.5, 1.6)]
im = Image.new("RGBA", (N, N))
d = ImageDraw.Draw(im)


def shade(c, k):
    return tuple(int(max(0, min(255, v * k))) for v in c) + (255,)


for y in range(CELLS):
    for x in range(CELLS):
        dx, dy = x + .5 - CELLS / 2, y + .5 - CELLS / 2
        far = np.hypot(dx, dy) / (CELLS / 2)
        if far > 1:
            continue
        tone = np.array(TONES[int(rng.choice(3, p=[.55, .3, .15]))], float)
        light = 1.03 - .16 * max(0, (dx + dy) / CELLS * 1.5)
        for cx, cy, r in CRATERS:
            gap = np.hypot(x + .5 - cx, y + .5 - cy) / r
            if gap < 1:
                tone = np.array((214, 178, 150) if gap < .62 else (232, 201, 158), float)
        a, b = (x + 1) * cell, (y + 1) * cell
        box = [a, b, a + cell - 1, b + cell - 1]
        d.rectangle(box, fill=shade(tone, light * .9))
        d.rectangle([a + 3, b + 3, a + cell - 6, b + cell - 6], fill=shade(tone, light))
        m, r = cell / 2, cell * .29
        d.ellipse([a + m - r + 4, b + m - r + 6, a + m + r + 4, b + m + r + 6], fill=shade(tone, light * .82))
        d.ellipse([a + m - r, b + m - r, a + m + r, b + m + r], fill=shade(tone, light * 1.04))
im = im.resize((1024, 1024), Image.LANCZOS)
im.save(f"{ROOT}/assets/images/Moon.png", optimize=True)
