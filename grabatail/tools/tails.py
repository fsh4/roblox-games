"""python tools/tails.py <folder of the Folk Toybox icons>: draws the hanging tails and the stud tile, packs them with the free Toybox icons into Toy.png"""
import math
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL, K = 256, 4
INK = (16, 14, 38)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def curve(points, n=260):
    out = []
    p = [points[0]] + points + [points[-1]]
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for j in range(n):
            t = j / n
            out.append(tuple(.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    return out


def tail(points, wide, color, extra=None):
    im = Image.new("RGBA", (CELL * K, CELL * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    line = curve(points)
    n = len(line)

    def dot(x, y, r, c):
        d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=c + (255,))
    if extra:
        extra(d, line, True)
    for i, (x, y) in enumerate(line):
        dot(x, y, wide(i / n) + 8, INK)
    if extra:
        extra(d, line, False)
    for i, (x, y) in enumerate(line):
        dot(x, y, wide(i / n), mix(color(i / n), INK, .24))
    for i, (x, y) in enumerate(line):
        r = wide(i / n)
        dot(x - r * .16, y - r * .1, r * .84, color(i / n))
    for i, (x, y) in enumerate(line):
        r = wide(i / n)
        dot(x - r * .46, y - r * .16, r * .2, mix(color(i / n), (255, 255, 255), .55))
    return im.resize((CELL, CELL), Image.LANCZOS)


def flat(a):
    return lambda t: rgb(a)


def bands(a, b, n, tip=None):
    return lambda t: rgb(tip) if tip and t > .8 else rgb(a if int(t * n) % 2 == 0 else b)


def tuft(base, r, start=.72, size=30):
    def wide(t):
        if t < start:
            return base + (r - base) * t / start
        k = (t - start) / (1 - start)
        return r + (size - r) * math.sin(min(k * 1.25, 1) * math.pi / 2) * (1 - max(0, k - .62) / .38 * .72)
    return wide


def spikes(d, line, ink):
    n = len(line)
    for k in range(5):
        i = int(n * (.12 + k * .17))
        (x, y), (u, v) = line[i], line[min(i + 6, n - 1)]
        m = math.hypot(u - x, v - y) or 1
        tx, ty = (u - x) / m, (v - y) / m
        nx, ny = ty, -tx
        s = 30 - k * 3.4
        off = 27 - k * 4
        grow = 9 if ink else 0
        a = (x + nx * (off - 14) - tx * (s * .62 + grow), y + ny * (off - 14) - ty * (s * .62 + grow))
        b = (x + nx * (off - 14) + tx * (s * .62 + grow), y + ny * (off - 14) + ty * (s * .62 + grow))
        c = (x + nx * (off + s * .8 + grow * 1.6), y + ny * (off + s * .8 + grow * 1.6))
        d.polygon([(p[0] * K, p[1] * K) for p in (a, b, c)], fill=(INK if ink else rgb("ffb02e")) + (255,))


HANG = [(128, -10), (124, 50), (134, 112), (118, 166), (128, 214)]
SWAY = [(128, -10), (122, 48), (138, 104), (150, 156), (122, 196)]


def coil():
    pts = [(128, -10), (128, 38)]
    for i in range(20):
        a = i / 19 * math.pi * 3.1
        r = 46 - i * .9
        pts.append((128 + math.sin(a) * r, 62 + i * 6.4 + (1 - math.cos(a)) * 13))
    return pts


def main(source):
    tails = [
        tail(coil(), lambda t: 17 - t * 6, flat("ff8fb6")),
        tail(HANG, tuft(17, 13), lambda t: rgb("f39a2e") if t < .74 else rgb("7a3b1c")),
        tail(SWAY, lambda t: 21 - 4 * t, bands("ffffff", "3a3550", 9)),
        tail([(128, -10), (124, 60), (140, 124), (168, 176), (204, 196)], lambda t: 33 * (1 - t) ** .8 + 6, flat("4fd13a"), spikes),
        tail(HANG, lambda t: 18 + 26 * math.sin(max(0, t - .08) / .92 * math.pi) ** 1.2 * (1 - t * .2), lambda t: rgb("ff7a1f") if t < .7 else rgb("fff4e2")),
        tail(HANG, tuft(14, 11, .74, 26), lambda t: rgb("fff6ea") if t < .76 else rgb("4a3730")),
        tail(SWAY, lambda t: 23 - 5 * t, bands("ff9a2b", "2f2433", 9)),
        tail(SWAY, lambda t: 17 + 18 * math.sin(t * math.pi * .86), lambda t: rgb(["ff5f8f", "ffb13d", "ffe75a", "6fe06a", "56bdff", "b483ff"][min(5, int(t * 6))])),
    ]
    icons = ["gifts", "pawheart", "coins", "clock", "trophy", "gear", "group", "thumb"]
    sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    for i, im in enumerate(tails):
        sheet.paste(im, (i % 4 * CELL, i // 4 * CELL))
    for i, name in enumerate(icons):
        im = Image.open(f"{source}/{name}.png").convert("RGBA").resize((CELL, CELL), Image.LANCZOS)
        sheet.paste(im, (i % 4 * CELL, (2 + i // 4) * CELL))
    sheet.save(ROOT + "/assets/images/Toy.png")
    s = 64 * K
    stud = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(stud)
    a, b, w, r = 14 * K, 50 * K, 4 * K, 7 * K
    d.rounded_rectangle([a, a, b, b], r, outline=(255, 255, 255, 235), width=w)
    dark = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(dark).rounded_rectangle([a, a, b, b], r, outline=(0, 0, 0, 235), width=w)
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).polygon([(0, 0), (0, s), (s, s)], fill=255)
    stud.paste(dark, (0, 0), mask)
    clear = Image.new("L", (s, s), 0)
    clear.paste(stud.getchannel("A"))
    stud.putalpha(clear)
    stud.resize((64, 64), Image.LANCZOS).save(ROOT + "/assets/images/Brick.png")


if __name__ == "__main__":
    main(sys.argv[1])
