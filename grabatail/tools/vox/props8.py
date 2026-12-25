"""The curious blocks of the road and the sack of the coin thief."""
import numpy as np

from props1 import one
from props3 import stamp
from vox import mul, pack

RAINBOW = ("ff4d5e", "ff9a2e", "ffe03a", "5ee04a", "38c8ff", "6f7bff", "d768ff")
GOLD, GOLD2, GOLD3 = "ffc928", "e8980e", "fff0a0"
ARROW = ("......X......", ".....XXX.....", "....XXXXX....", "...XXXXXXX...", "..XXXXXXXXX..", ".XXXXXXXXXXX.", ".XXXXXXXXXXX.", "....XXXXX....", "....XXXXX....", "....XXXXX....", "....XXXXX....", "....XXXXX....")
STAR = ("......X......", "......X......", ".....XXX.....", ".....XXX.....", "XXXXXXXXXXXXX", ".XXXXXXXXXXX.", "..XXXXXXXXX..", "...XXXXXXX...", "...XXXXXXX...", "..XXXXXXXXX..", "..XXXX.XXXX..", ".XXX.....XXX.")


def grow(rows):
    w = len(rows[0]) + 2
    pad = ["." * w] + ["." + r + "." for r in rows] + ["." * w]
    near = lambda i, j: any(0 <= i + a < len(pad) and 0 <= j + b < w and pad[i + a][j + b] == "X" for a in (-1, 0, 1) for b in (-1, 0, 1))
    return tuple("".join("X" if near(i, j) else "." for j in range(w)) for i in range(len(pad)))


def cube(name, frame, frame2, sign, ink, line):
    wide = grow(sign)

    def f():
        m, p = one(name, .3, (-12, 0, -12), (12, 24, 12))
        x, y, z = p.X, p.Y - 12, p.Z
        a, b, c = np.abs(x), np.abs(y), np.abs(z)
        body = (a < 10) & (b < 10) & (c < 10)
        turn = np.floor((np.where(c > a, x, z) + y + 70) / 3.4).astype(int) % 7
        p.put(body, np.array([pack(k) for k in RAINBOW], np.int32)[turn])
        for flat, u, v in ((c, a, b), (a, c, b), (b, a, c)):
            p.put((flat >= 9) & (flat < 11) & (u < 11) & (v < 11) & ((u >= 9) | (v >= 9)), frame)
        p.put((a > 8) & (b > 8) & (c > 8) & (a < 12) & (b < 12) & (c < 12), frame2)
        for u, v, w in ((x, z, c), (z, x, a)):
            flip = np.where(v < 0, u, -u) if w is c else np.where(v < 0, -u, u)
            p.put(stamp(p, flip, y + 12, wide, 0, 5) & (w >= 9) & (w < 11), line)
            p.put(stamp(p, flip, y + 12, sign, 0, 6) & (w >= 9) & (w < 12), ink)
        return m
    return f


def sack():
    m, p = one("LootSack", .36, (-9, 0, -8), (9, 19, 8))
    cloth, seam = "b98a52", "8f6638"
    lump = np.sin(p.X * .7) * .25 + np.sin(p.Y * .9 + p.Z * .6) * .3
    d = p.ell((0, 6, 0), (8, 6.6, 7)) + lump * .06
    body = d < 0
    p.put(body, np.where((np.floor(p.X / 2) + np.floor(p.Y / 2) + np.floor(p.Z / 2)) % 2 == 0, pack(cloth), pack(mul(cloth, .94))))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((r < 4.6) & (p.Y >= 11) & (p.Y < 12.4), "e8303f")
    p.put((r < 5.6 + np.sin(np.arctan2(p.X, p.Z) * 6) * .7) & (r > 3) & (p.Y >= 12) & (p.Y < 14.6), cloth)
    p.put((r < 4) & (p.Y >= 12) & (p.Y < 14), GOLD)
    for x, z, y, t in ((-2, 1, 14, 0), (2, -1, 14.4, 1), (0, 2, 15.4, 0)):
        e = np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2)
        coin = (e < 2.6) & (np.abs(p.Z - z) < 1)
        p.put(coin, GOLD)
        p.paint(coin & (e > 1.7), GOLD2)
    face = np.sqrt(p.X ** 2 + (p.Y - 5.6) ** 2)
    for side in (-1, 1):
        badge = (face < 3.6) & (p.Z * side > 5) & (p.Z * side < 7.6)
        p.put(badge, GOLD)
        p.paint(badge & (face > 2.6), GOLD2)
        p.paint(badge & (p.A < .9) & (np.abs(p.Y - 5.6) < 1.9), GOLD3, True)
    p.paint(body & (p.X > 3) & (p.X < 6) & (p.Y > 6.4) & (p.Y < 9.4) & (p.Z < 0), seam)
    p.cut(p.Y < 0)
    return m


ALL = dict(
    CubeSize=cube("CubeSize", "ffffff", GOLD, ARROW, "ffffff", "2b2140"),
    CubeSkin=cube("CubeSkin", "ffffff", "d768ff", STAR, "fff27a", "2b2140"),
    LootSack=sack,
)
