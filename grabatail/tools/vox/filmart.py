"""python tools/vox/filmart.py: paints the studded pictures of the Storybook films into assets/images"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + "/assets/images/"
INK = (27, 24, 66)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def bricks(small, cell, seed=1):
    """turns a small RGBA picture into studded bricks, one per pixel"""
    a = np.asarray(small).astype(float)
    h, w = a.shape[:2]
    rng = np.random.default_rng(seed)
    tone = 1 + (rng.random((h, w, 1)) - 0.5) * 0.11
    big = np.repeat(np.repeat(a[..., :3] * tone, cell, 0), cell, 1)
    alpha = np.repeat(np.repeat(a[..., 3], cell, 0), cell, 1)
    y, x = np.mgrid[0:cell, 0:cell] / (cell - 1) * 2 - 1
    edge = np.ones((cell, cell))
    edge[:max(1, cell // 9)] *= 1.16
    edge[:, :max(1, cell // 9)] *= 1.08
    edge[-max(1, cell // 9):] *= 0.74
    edge[:, -max(1, cell // 9):] *= 0.84
    r = np.hypot(x, y)
    edge = np.where(r < 0.52, 1.1 - y * 0.05, edge)
    edge = np.where((r >= 0.44) & (r < 0.56), np.where(x + y < 0, 1.3, 0.76), edge)
    big *= np.tile(edge, (h, w))[..., None]
    return Image.fromarray(np.dstack([np.clip(big, 0, 255), alpha]).astype(np.uint8), "RGBA")


def grid(n, paint, m=None):
    m = m or n
    im = np.zeros((m, n, 4), np.uint8)
    for y in range(m):
        for x in range(n):
            c = paint((x + 0.5) / n * 2 - 1, (y + 0.5) / m * 2 - 1, x, y)
            if c:
                im[y, x] = (*rgb(c), 255)
    return Image.fromarray(im, "RGBA")


def rim(small, color=INK):
    """one dark brick around the shape"""
    a = np.asarray(small).copy()
    full = a[..., 3] > 0
    near = np.zeros_like(full)
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        near |= np.roll(np.roll(full, dy, 0), dx, 1)
    a[near & ~full] = (*color, 255)
    return Image.fromarray(a, "RGBA")


def save(name, im, size):
    im.resize((size, size), Image.LANCZOS).save(OUT + name + ".png", optimize=True)


def dial():
    def paint(x, y, *_):
        r, a = math.hypot(x, y), math.atan2(x, -y)
        if r > 0.97:
            return None
        if r > 0.92:
            return "8a5216"
        if r > 0.82:
            return "ffe27a" if x + y < -0.5 else "ffc22e" if x + y < 0.6 else "d98a1c"
        if r > 0.775:
            return "8a5216"
        hour = a / (math.pi / 6)
        off = abs(hour - round(hour)) * math.pi / 6 * r
        if 0.55 < r < 0.72 and off < (0.05 if round(hour) % 3 == 0 else 0.024):
            return "e2483f" if round(hour) % 3 == 0 else "2b2450"
        if r < 0.4:
            k = 0.3 + 0.1 * math.cos(a * 8)
            if r < k:
                return "b58cf0" if math.cos(a * 8) > 0.2 else "9a6ce0"
        return "fff6dc" if r < 0.62 - (x + y) * 0.1 else "f1dfb4"
    save("FilmDial", bricks(grid(64, paint), 16, 3), 1024)


def gear():
    def paint(x, y, *_):
        r, a = math.hypot(x, y), math.atan2(y, x)
        edge = 0.95 if math.cos(a * 10) > 0.1 else 0.77
        if r > edge or r < 0.17:
            return None
        if 0.34 < r < 0.56 and math.cos(a * 5) > -0.15:
            return None
        if r < 0.24 or 0.6 > r > 0.56 or r > edge - 0.07:
            return "a8641a"
        return "ffd75a" if x + y < -0.35 else "f2ae2a" if x + y < 0.45 else "cf821c"
    save("FilmGear", bricks(rim(grid(50, paint)), 11, 5), 512)


def page():
    def paint(x, y, gx, gy):
        if abs(x) > 0.72:
            return None
        if x > 0.42 and y < -0.72 and x - 0.42 > (y + 1) * 1.05 - 0.02:
            return None
        if gx in (5,) or gy == 0:
            return "fffaf0"
        if y < -0.1:
            d = math.hypot(x + 0.28, y + 0.5)
            if d < 0.2:
                return "ffc93a"
            if x > 0.05 and -0.68 < y < -0.55 and x < 0.4:
                return "7ad8c8"
            if -0.32 < y < -0.2 and abs(x) < 0.5:
                return "ff8fc6" if gx % 4 else "8a6ae8"
        elif gy % 4 == 1 and abs(x) < 0.5 - (0.3 if gy % 8 == 1 else 0) * (x > 0):
            return "8f86b8"
        return "fbefd2" if x < 0.35 else "ecd9ad"
    save("FilmPage", bricks(rim(grid(36, paint), (112, 84, 60)), 14, 7), 512)


UPPER = [(0, .5), (.03, .32), (.2, .15), (.45, .05), (.7, .03), (.9, .07), (.98, .17), (.93, .3), (.86, .4), (.74, .5), (.5, .56), (.2, .57)]
LOWER = [(0, .53), (.3, .59), (.52, .64), (.62, .74), (.6, .86), (.5, .95), (.37, .97), (.27, .9), (.12, .76)]


def wing(side, n=46):
    def mask(shape, grow):
        im = Image.new("L", (n * 8, n * 8), 0)
        ImageDraw.Draw(im).polygon([(x * n * 8, y * n * 8) for x, y in shape], fill=255)
        full = np.asarray(im.resize((n, n), Image.BOX)) > 120
        depth = np.zeros((n, n), int)
        while full.any():
            depth += full
            full = full & np.roll(full, 1, 0) & np.roll(full, -1, 0) & np.roll(full, 1, 1) & np.roll(full, -1, 1)
        return depth
    top, low = mask(UPPER, 0), mask(LOWER, 0)

    def paint(x, y, gx, gy):
        gx = gx if side == "R" else n - 1 - gx
        u, v = (gx + 0.5) / n, (gy + 0.5) / n
        over = top[gy, gx] > 0
        k = top[gy, gx] if over else low[gy, gx]
        if k == 0:
            return None
        cx, cy, big = (0.64, 0.25, 1) if over else (0.4, 0.78, 0.68)
        d = math.hypot(u - cx, v - cy) / big
        for edge, color in ((0.035, "ffffff"), (0.085, "241a4a"), (0.14, "39d6d6"), (0.165, "fff2b8"), (0.195, "5a2a6a")):
            if d < edge:
                return color
        if k <= 2:
            return "6a2f78"
        if k <= 4:
            return "ffe9a0" if (gx + gy) % 5 else "6a2f78"
        far = math.hypot(u, v - 0.52)
        if abs(math.sin(math.atan2(0.52 - v, u) * 8)) < 0.16 and far > 0.2:
            return "e0762c"
        return "ffcf6a" if far > 0.6 else "ffb04a" if far > 0.34 else "ee8a36"
    save("FilmWing" + side, bricks(rim(grid(n, paint)), 12, 9), 512)


def ink():
    rng = np.random.default_rng(4)
    drops = [(rng.uniform(-0.8, 0.8), rng.uniform(-0.95, -0.2), rng.uniform(0.03, 0.075)) for _ in range(13)]

    def paint(x, y, *_):
        for a, b, r in drops:
            if math.hypot(x - a, y - b) < r:
                return "4a3fa8"
        crown = 0.44 + 0.42 * max(0, math.cos(x * 9.2 + 0.4)) ** 3 * (1 - abs(x) * 0.45) + 0.16 * math.sin(x * 5 + 1)
        side = 0.55 + (1 - y) * 0.2
        if y > 0.86 or abs(x) > side or y < 0.9 - crown * 1.35:
            return None
        depth = (y - (0.9 - crown * 1.35)) / 0.5
        if depth < 0.14:
            return "a79cff"
        if depth < 0.36:
            return "5b4fd0"
        return "352c8c" if math.sin(x * 11 + y * 3) > -0.2 else "241d62"
    save("FilmInk", bricks(grid(48, paint), 11, 11), 512)


def doodle(name, shape, fill, line, n=30):
    """a thick crayon picture: uneven line, strokes inside"""
    big = Image.new("L", (n * 8, n * 8), 0)
    d = ImageDraw.Draw(big)
    pts = [((x * 0.8 + 1) * n * 4, (y * 0.8 + 1) * n * 4) for x, y in shape]
    d.polygon(pts, fill=255)
    full = np.asarray(big.resize((n, n), Image.BOX)) > 120
    edge = full & ~(np.roll(full, 1, 0) & np.roll(full, -1, 0) & np.roll(full, 1, 1) & np.roll(full, -1, 1))
    im = np.zeros((n, n, 4), np.uint8)
    for y in range(n):
        for x in range(n):
            if edge[y, x]:
                im[y, x] = (*rgb(line), 255)
            elif full[y, x]:
                wax = (x + y + round(math.sin(y * 0.7) * 1.4)) % 6
                c = np.array(rgb(fill)) * (0.8 if wax == 0 else 0.92 if wax in (1, 5) else 1)
                im[y, x] = (*c.astype(np.uint8), 255)
    save(name, bricks(Image.fromarray(im, "RGBA"), 9, 13), 256)


def round_shape(f, steps=96):
    return [(math.sin(i / steps * math.tau) * f(i / steps * math.tau), -math.cos(i / steps * math.tau) * f(i / steps * math.tau)) for i in range(steps)]


def doodles():
    doodle("FilmStar", round_shape(lambda a: 0.72 + 0.34 * math.cos(a * 5)), "ffd23a", "fff6c8")
    doodle("FilmSun", round_shape(lambda a: 0.82 + 0.17 * math.copysign(1, math.cos(a * 9))), "ff9a3c", "ffe27a")
    heart = [(math.sin(t) ** 3 * 1.05, -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 15) for t in np.linspace(0, math.tau, 80)]
    doodle("FilmHeart", heart, "ff5f9e", "ffd0e4")
    doodle("FilmFlower", round_shape(lambda a: 0.5 + 0.5 * abs(math.cos(a * 2.5))), "b06bff", "ecd6ff")
    doodle("FilmFish", [(x, y) for x, y in [(-1, -0.6), (-0.55, -0.12), (-0.1, -0.55), (0.45, -0.55), (0.95, 0), (0.45, 0.55), (-0.1, 0.55), (-0.55, 0.12), (-1, 0.6)]], "3ad0c8", "d2fff8")


def pen():
    def paint(x, y, gx, gy):
        if abs(x) > 0.17:
            return None
        k = (y + 1) / 2
        if k > 0.84:
            return None if abs(x) > (1 - k) * 1.15 else "2a2140" if k > 0.94 else "f2cf9a" if x < 0.03 else "d8a869"
        if k < 0.11:
            return "ff8fc6" if x < 0.05 else "d8609c"
        if k < 0.19:
            return "e8eef8" if gy % 2 else "a8b4cc"
        return "ffe06a" if x < -0.07 else "ffbf2a" if x < 0.08 else "d9901c"
    save("FilmPen", bricks(rim(grid(52, paint)), 10, 15), 512)


if __name__ == "__main__":
    for job in (dial, gear, page, ink, doodles, pen):
        job()
    wing("L")
    wing("R")
