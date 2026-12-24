"""eggs that hatch with play time (body + lid) and the mixer that joins three pets"""
import math

import numpy as np

from crates import B, GLOW, pair, ring, turn
from props3 import PAW, stamp
from vox import Model, hash3

RAINBOW = ("ff5a5a", "ff9d3c", "ffe04a", "63d94f", "45b8ff", "9a6bff")


def shell(q):
    y = q.Y - 12.4
    w = np.where(y > 0, 10.6 - y * .17, 10.6)
    return (q.X / w) ** 2 + (y / np.where(y > 0, 14.6, 12.4)) ** 2 + (q.Z / w) ** 2


def edge(q):
    t = np.abs(((np.arctan2(q.X, -q.Z) / (2 * math.pi) + 1) * 9 + .5) % 1 - .5) * 2
    return 11.4 + np.floor(t * 4.9)


def egg(name, base, low, high, art, extra=None):
    def make():
        m, p, d = pair(name, (-14, -1, -14), (14, 20, 14), (-14, 9, -14), (14, 36, 14), (0, 13, 9))
        k = shell(p) < 1
        p.put(k & (p.Y < edge(p)), base)
        p.paint(k & (p.Y < 5), low)
        art(p)
        p.paint((shell(p) < .72) & (p.Y > edge(p) - 2), GLOW, True)
        k = shell(d) < 1
        d.put(k & (d.Y >= edge(d)), base)
        d.paint(k & (d.Y > 23.4), high)
        art(d)
        if extra:
            extra(d)
        return m
    return make


def dots(rows, dark, light=None):
    def art(q):
        for x, y, z, s in rows:
            f = np.sqrt((q.X - x) ** 2 + (q.Y - y) ** 2 + (q.Z - z) ** 2)
            if light:
                q.paint(f < s + .9, light)
            q.paint(f < s, dark)
    return art


AROUND = ((-5, 15, -8, 3.3), (6, 10, -8, 3), (1, 21, -7, 2.8), (-8, 7, -4, 2.8), (9, 17, 1, 3), (-9, 18, 3, 3), (0, 5, -8, 2.4), (5, 23, 4, 2.6), (-3, 12, 10, 3), (8, 6, 6, 3), (-4, 22, 6, 2.6))


def paws(q):
    front = q.Z < 0
    for x, y in ((0, 13.4), ):
        q.paint(front & stamp(q, q.X, q.Y, PAW, x, y), "ff5fa8", True)
    for x, y, z, s in ((-8, 20, -3, 2), (8, 20, -3, 2), (-9, 6, -3, 2), (9, 6, -3, 2), (0, 16, 10, 3)):
        q.paint(np.sqrt((q.X - x) ** 2 + (q.Y - y) ** 2 + (q.Z - z) ** 2) < s, "ffb0d2")


def stripes(q):
    w = q.Y + np.abs((np.arctan2(q.X, -q.Z) * 6 / math.pi) % 1 - .5) * 5
    q.paint(np.floor(w / 3.4) % 2 == 0, "22b8c8")
    q.paint((np.floor(w / 3.4) % 4 == 0), "0f8ea6")


def swirl(q):
    w = np.arctan2(q.X, -q.Z) / (2 * math.pi) * 6 + q.Y * .11
    q.paint((w % 1) < .5, "ff6fae")
    q.paint((w % 1) < .1, "ffc4de")


def gold(q):
    r = turn(q, 12)
    q.paint(np.abs(q.Y - 8.6) < 1.7, "ff4a5e")
    q.paint((np.abs(q.Y - 8.6) < 1.2) & (r % 3 == 0), "fff6d0")
    q.paint((np.abs(q.Y - 19.4) < 1.7), "ff4a5e")
    q.paint((np.abs(q.Y - 19.4) < 1.2) & (r % 3 == 1), "fff6d0")
    q.paint((q.Z < 0) & (np.abs(q.X) + np.abs(q.Y - 14.2) < 4.4), "fff3b0")
    q.paint((q.Z < 0) & (np.abs(q.X) + np.abs(q.Y - 14.2) < 3.2), "45b8ff", True)


def crown(d):
    r, y = ring(d), d.Y - 25
    d.put((r < 5.8) & (r > 3) & (y > -1) & (y < 2), "ffd23a")
    d.put((r < 5.8) & (r > 4) & (y >= 2) & (y < 5) & (turn(d, 10) % 2 == 0), "ffe98a")


def facets(q):
    f = hash3(np.floor(q.X / 4 + q.Y / 6), np.floor(q.Y / 4 - q.Z / 7), np.floor(q.Z / 4), 5)
    q.paint(f < .33, "7fe0ff")
    q.paint(f > .7, "e8fbff")


def spikes(d):
    for x, z, h, w in ((0, 0, 9, 3), (4, -2, 6, 2.2), (-4, 2, 6.6, 2.2), (-2, -5, 5, 1.9), (3, 4, 5, 1.9)):
        y = d.Y - 23
        d.put((np.abs(d.X - x - y * x * .05) + np.abs(d.Z - z - y * z * .05) < w * np.clip(1.5 - y / h, 0, 1.2)) & (y > -2) & (y < h), "9feaff")


def cosmos(q):
    f = hash3(np.floor(q.X / 1.4), np.floor(q.Y / 1.4), np.floor(q.Z / 1.4), 9)
    b = np.sin(q.X * .3 + q.Y * .42) + np.cos(q.Z * .33 - q.Y * .3)
    q.paint(b > .7, "5b2fb8")
    q.paint(b > 1.25, "b04fe0")
    q.paint(f > .955, "fff6c8", True)
    q.paint((f > .92) & (f < .94), "8fe8ff", True)


def planet(d):
    r = ring(d)
    tilt = d.Y - 21.5 - d.X * .28
    d.put((np.abs(tilt) < .9) & (r > 10.4) & (r < 13.4), "ffcf5a")
    d.paint((np.abs(tilt) < .9) & (r > 12.4) & (r < 13.4), "ff9d3c")


def bands(q):
    n = np.clip(np.floor((q.Y - 1) / 4.3), 0, 5).astype(int)
    for i, c in enumerate(RAINBOW):
        q.paint(n == 5 - i, c)
    q.paint((q.Y - 1) % 4.3 < .8, "ffffff")


def star(d):
    y = d.Y - 29.5
    t = np.arctan2(d.X, y)
    r = np.sqrt(d.X ** 2 + y ** 2)
    k = r < 3.1 + 2.6 * np.abs(((t / (2 * math.pi) * 5) % 1) * 2 - 1)
    d.put(k & (np.abs(d.Z) < 1.7), "ffe04a")
    d.paint(k & (np.abs(d.Z) < 1.7) & (r < 2.4), "fff6c0")


def night(q):
    f = hash3(np.floor(q.X / 1.6), np.floor(q.Y / 1.6), np.floor(q.Z / 1.6), 4)
    q.paint(f > .95, "ffe98a", True)
    a = np.sqrt((q.X + 1) ** 2 + (q.Y - 12) ** 2)
    b = np.sqrt((q.X - 1.6) ** 2 + (q.Y - 13.4) ** 2)
    q.paint((q.Z < 0) & (a < 5.2) & (b > 4.4), "fff0a8", True)


def cap(d):
    r, y = ring(d), d.Y - 21.4
    d.put((r < 9) & (y > 0) & (y < 3), "ffffff")
    cx = np.clip((y - 5) / 8, 0, 1) * 7
    rr = np.sqrt((d.X - cx) ** 2 + d.Z ** 2)
    cone = (rr < 7.8 - (y - 3) * .72) & (y >= 3) & (y < 12.6)
    d.put(cone, "7a5cff")
    d.paint(cone & (np.floor((y - 3) / 2) % 2 == 0), "a08aff")
    d.put(np.sqrt((d.X - 9) ** 2 + (y - 10) ** 2 + d.Z ** 2) < 2.7, "ffffff")


def mixer():
    m, p, d = pair("CrateMix", (-16, 0, -14), (16, 24, 14), (-13, 20, -13), (13, 34, 13), (0, 22, 10))
    r = ring(p)
    pot = (np.sqrt((p.X / 13) ** 2 + ((p.Y - 11) / 9.6) ** 2 + (p.Z / 13) ** 2) < 1) & (p.Y < 19)
    p.put(pot, "6f3fd8")
    p.paint(pot & (p.Y < 6), "4f2aa8")
    p.paint(pot & (p.Y > 8) & (p.Y < 14) & (((np.arctan2(p.X, -p.Z) / (2 * math.pi) + 1) * 8 + p.Y * .16) % 1 < .4), "ff7fc8")
    p.paint(pot & (p.Y > 8) & (p.Y < 14) & (((np.arctan2(p.X, -p.Z) / (2 * math.pi) + 1) * 8 + p.Y * .16) % 1 > .72), "58f0ff")
    p.put((r < 12.4) & (r > 8.6) & (p.Y >= 17) & (p.Y < 21), "ffc83a")
    p.paint((r < 12.4) & (r > 8.6) & (p.Y >= 17) & (p.Y < 18), "d9921c")
    p.put((r <= 8.8) & (p.Y >= 15) & (p.Y < 19.4), "7dffb0", True)
    p.paint((r <= 8.8) & (p.Y >= 18) & (hash3(np.floor(p.X / 2), 0, np.floor(p.Z / 2), 2) > .7), "e0ffe8", True)
    for t in (.6, 2.55, 3.75, 5.7):
        x, z = math.cos(t) * 9, math.sin(t) * 9
        p.put(p.cap((x * .8, 5, z * .8), (x * 1.16, 0, z * 1.16), 1.9, 1.7), "ffc83a")
    for s in (-1, 1):
        t = np.sqrt((p.X - s * 13.4) ** 2 + (p.Y - 14) ** 2)
        p.put((t < 3.4) & (t > 1.6) & (np.abs(p.Z) < 1.3), "ffc83a")
    r, y = ring(d), d.Y - 21
    d.put((r < 11.6) & (y >= 0) & (y < 2), "ffc83a")
    d.put((r < 10.6 - (y - 2) * 1.5) & (y >= 2) & (y < 6), "6f3fd8")
    d.paint((r < 11) & (y >= 2) & (y < 6) & (turn(d, 9) % 3 == 0), "ff7fc8")
    d.put(np.sqrt(d.X ** 2 + (y - 8.4) ** 2 + d.Z ** 2) < 3, "58f0ff", True)
    return m


def nest():
    m = Model("EggNest", B)
    p = m.part("Mesh", (-22, 0, -16), (22, 9, 16))
    a = np.arctan2(p.X, p.Z)
    n = hash3(np.floor((a + 4) * 7), np.floor(p.Y), 0, 3)
    for cx, big in ((-6, 12.6), (13, 7.6)):
        r = np.sqrt((p.X - cx) ** 2 + p.Z ** 2)
        k = (r < big - np.abs(p.Y - 2.6) * .7 + n) & (r > big * .5) & (p.Y < 5.4 * (big / 12.6) ** .4)
        p.put(k & (p.v == 0), "c98f4e")
        p.paint(k & (n > .62), "f0c46a")
        p.paint(k & (n < .3), "a06a32")
        p.put((r < big * .62) & (p.Y < 1.6), "7f5228")
    for x, z, c in ((-18, -3, "ff6fae"), (-15, 9, "ffe04a"), (4, -10, "6fd0ff"), (20, 4, "ffe04a")):
        f = np.sqrt((p.X - x) ** 2 + (p.Y - 6) ** 2 + (p.Z - z) ** 2)
        p.put(p.box(x - .9, x + .9, 0, 5, z - .9, z + .9), "4fae3c")
        p.put(f < 2, c)
        p.paint(f < 1, "ffffff")
    return m


ALL = dict(
    EggNest=nest,
    EggLucky=egg("EggLucky", "fff8ea", "f3dfc2", "ffffff", paws),
    EggSpotty=egg("EggSpotty", "fff6e2", "f0dcb4", "ffffff", dots(AROUND, "ff8a2c", "ffc27a")),
    EggStripe=egg("EggStripe", "e6fdff", "bfeef2", "ffffff", stripes),
    EggCandy=egg("EggCandy", "fff4fa", "ffd3e6", "ffffff", swirl),
    EggGolden=egg("EggGolden", "ffcf2e", "e89c12", "ffe878", gold, crown),
    EggCrystal=egg("EggCrystal", "b8f2ff", "6fc6ee", "f4feff", facets, spikes),
    EggCosmic=egg("EggCosmic", "2c1f78", "1d1452", "43309e", cosmos, planet),
    EggRainbow=egg("EggRainbow", "ffffff", "ffffff", "ffffff", bands, star),
    EggDream=egg("EggDream", "33429e", "232d74", "4a5cc4", night, cap),
    CrateMix=mixer,
)
