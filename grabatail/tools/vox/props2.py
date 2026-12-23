"""Things you touch or use: coins, honey, obstacles, ramps, gates, cannon, fair buildings, hats and gloves."""
import math

import numpy as np

from props1 import BARK, BARK2, blob, one
from vox import Model, hash3, mix, mul, pack

NAVY, CREAM, LIME, PINK = "2b2350", "fff4dc", "8ee53f", "ff5fa2"
WOOD, WOOD2, WOOD3 = "c98a4b", "b5763b", "8a5a38"


def coin():
    m, p = one("Coin", .3, (-6, -6, -2), (6, 6, 2))
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    p.put((r < 5.4) & (np.abs(p.Z) < 1), "ffc928", True)
    p.paint(r > 4.2, "e89c12", True)
    for x, y, q in ((0, -1.2, 1.9), (-2.6, 1, .95), (-1, 2.4, .95), (1, 2.4, .95), (2.6, 1, .95)):
        k = (np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2) < q) & (np.abs(p.Z) < 1)
        p.paint(k, "fff3b0", True)
    return m


def honey():
    m, p = one("Honey", .42, (-6, -6, -6), (6, 8, 6))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    w = np.interp(p.Y, [-6, -4.6, -1, 2, 4], [3.6, 5.0, 5.5, 4.9, 3.6])
    p.put((r < w) & (p.Y < 4), "e8913a")
    p.put((r < 4.6) & (p.Y > 3) & (p.Y < 5), "c96f22")
    p.put((r < 4.2) & (p.Y > 5) & (p.Y < 6), "ffcf3a", True)
    a = np.arctan2(p.Z, p.X)
    p.paint((r > 3) & (p.Y > 4 - 3.4 * np.abs(np.sin(a * 2.5))) & (p.Y < 5), "ffcf3a", True)
    p.paint(p.box(-3, 3, -4, 0, -7, 0), CREAM, True)
    p.paint(p.box(-2, 2, -3, -1, -7, 0), "e8913a", True)
    p.put(p.cap((1.4, 5, 0), (4, 8.6, 0), .8), WOOD3, True)
    return m


def heart():
    m, p = one("Heart", .36, (-6, -6, -2), (6, 6, 2))
    q = np.minimum(p.ell2((2.4, 1.6, 0), (2.9, 2.9, 1.9)), np.maximum(p.A + np.abs(p.Y + .2) - 5.2 + (p.Y > .4) * 9, np.abs(p.Z) - 1.6))
    p.put(q, "ff4f6d")
    p.paint((p.X < -1.4) & (p.Y > 1.6) & (p.X > -4), "ff9db0")
    return m


def log(name="ObLog", c=("8a5a38", "7a4d2f"), ring=("e8c08a", "c99a62"), top=None, w=14):
    def f():
        m, p = one(name, .7, (-w / 2 - 2, 0, -5), (w / 2 + 2, 9, 5))
        r = np.sqrt((p.Y - 3.6) ** 2 + p.Z ** 2)
        p.put((r < 3.9) & (p.A < w / 2), c[0])
        p.paint((np.floor(np.arctan2(p.Y - 3.6, p.Z) * 4) % 2 == 0), c[1])
        p.paint((p.A > w / 2 - 1) & (r < 3.1), ring[0])
        p.paint((p.A > w / 2 - 1) & (np.abs(r - 1.6) < .5), ring[1])
        p.put(p.cap((2, 6, 0), (3.4, 9.4, .6), 1.1, .8), c[0])
        if top:
            p.skin((p.Y > 5.4) & (hash3(np.floor(p.X / 2), 0, np.floor(p.Z / 2), 4) > .3), top)
        return m
    return f


def crate():
    m, p = one("ObCrate", .7, (-5, 0, -5), (5, 10, 5))
    p.put(p.box(-4, 4, 0, 8, -4, 4), WOOD)
    e = (p.A > 3).astype(int) + (np.abs(p.Z) > 3) + (np.abs(p.Y - 4) > 3)
    p.paint(e >= 2, WOOD3)
    p.paint((e == 1) & (np.floor(p.X + p.Y + p.Z) % 4 == 0), WOOD2)
    return m


def spikes(name, cols, seed=3, w=6):
    """a row of pointy stones across the lane"""
    def f():
        m, p = one(name, .8, (-w - 2, 0, -4), (w + 2, 12, 4))
        r = np.random.RandomState(seed)
        for i in range(5):
            x = -w + 1.4 + i * (2 * w - 2.8) / 4
            h = r.uniform(5, 9.5)
            p.put(p.cap((x, 0, r.uniform(-.6, .6)), (x + r.uniform(-1, 1), h, 0), 2.1, .5), cols[i % len(cols)])
        p.put(p.ell((0, 0, 0), (w, 2.2, 3)), cols[0])
        h = hash3(np.floor(p.X / 2), np.floor(p.Y / 2), 0, seed)
        p.paint(h > .74, cols[-1])
        return m
    return f


def snowlump():
    m, p = one("ObSnow", .8, (-8, 0, -5), (8, 10, 5))
    p.put(p.ell((0, 1, 0), (7, 5.4, 4)), "ffffff")
    p.put(p.ell((3.4, 2.6, .4), (3.2, 4, 3)), "f1f8ff")
    p.put(p.ell((-3.4, 1.6, 0), (3, 3.4, 3)), "e3f0fb")
    p.paint(p.Y < 1.4, "c9dff2")
    for x in (-1.6, 1.6):
        p.put(p.box(x - .6, x + .6, 3, 5, -5, -3), "2c3550", True)
    p.put(p.box(-1, 1, 1.9, 3, -6, -3), "ff9a2a", True)
    return m


def bone():
    m, p = one("ObBone", .8, (-9, 0, -4), (9, 9, 4))
    p.put(p.cap((-6, 3.4, 0), (6, 3.4, 0), 1.7), "fff1d8")
    for x in (-6.6, 6.6):
        for y in (1.9, 4.9):
            p.put(p.ell((x, y, 0), (2.1, 1.9, 2)), "fff8e8")
    p.speckle(.05, 2, 3)
    return m


def crateralien():
    m, p = one("ObAlien", .7, (-7, 0, -5), (7, 12, 5))
    p.put(p.ell((0, 2.4, 0), (5, 4.4, 4)), "7cf07a")
    p.put(p.ell2((2.2, 6.4, 0), (1.2, 1.6, 1.2)), "7cf07a")
    p.put(p.cap((2.2, 6, 0), (2.8, 9, 0), .7), "7cf07a")
    p.put(p.cap((-2.2, 6, 0), (-2.8, 9, 0), .7), "7cf07a")
    p.put(p.ell2((2.9, 9.6, 0), (1.6, 1.6, 1.6)), "ffffff", True)
    p.put(p.box2(2, 4, 9, 11, -3, -1), "23222c", True)
    p.paint(p.box(-3, 3, 1.9, 3.1, -6, -2), "2b6b3a", True)
    p.paint((hash3(np.floor(p.X / 2), np.floor(p.Y / 2), np.floor(p.Z / 2), 4) > .8) & (p.Y < 6), "52d067")
    return m


def ramp():
    m, p = one("Ramp", .8, (-9, 0, -9), (9, 9, 9))
    h = (8 - p.Z) * .44
    p.put((p.Y < h) & (p.A < 8) & (np.abs(p.Z) < 8), WOOD)
    p.paint(np.floor(p.Z) % 2 == 0, WOOD2)
    top = (p.Y > h - 1.6)
    v = np.floor(p.A * .8 + p.Z) % 6
    p.paint(top & (v < 3), LIME)
    p.paint(top & (v >= 3), CREAM)
    p.paint(p.A > 7, PINK)
    return m


def arch(name, cols, topper):
    """gate: two posts and a beam, 60 studs wide, painted per world; the sign text is added in the game"""
    def f():
        m, p = one(name, 1.2, (-33, 0, -5), (33, 32, 5))
        a, b, c = cols
        p.put(p.box2(27, 32, 0, 22, -2, 3), a)
        p.paint((np.floor(p.Y / 3) % 2 == 0), b)
        p.put(p.box2(26, 33, 0, 3, -3, 4), c)
        p.put(p.box2(26, 33, 20, 23, -3, 4), c)
        arc = 23 + 3.4 * np.cos(p.X / 32 * 1.4)
        p.put((p.A < 31) & (p.Y > arc - 7.4) & (p.Y < arc + .6) & (p.Z > -2) & (p.Z < 3), c)
        p.put((p.A < 26.4) & (p.Y > arc - 6.2) & (p.Y < arc - .8) & (((p.Z > -3) & (p.Z < 0)) | ((p.Z > 2) & (p.Z < 4))), a)
        topper(p)
        return m
    return f


def top_meadow(p):
    for i, x in enumerate((-29.5, 29.5)):
        for a in range(6):
            t = a * math.pi / 3
            p.put(p.ell((x + math.cos(t) * 2.4, 26.4 + math.sin(t) * 2.4, .5), (1.5, 1.5, 1.4)), "ffffff")
        p.put(p.ell((x, 26.4, .5), (1.6, 1.6, 2)), "ffd23c")


def top_savanna(p):
    for x in (-29.5, 29.5):
        p.put(p.ell((x, 25.6, .5), (3, 3, 3)), "ffb52e")
        p.put(p.ell((x, 25.6, .5), (4.4, .8, .8)), "ff8a1f")
        p.put(p.ell((x, 25.6, .5), (.8, 4.4, .8)), "ff8a1f")


def top_jungle(p):
    for x in (-29.5, 29.5):
        for i in range(6):
            a = i * math.pi / 3
            for q in range(7):
                t = q / 6
                p.put(p.ell((x + math.cos(a) * 5 * t, 23 + 3.6 * math.sin(t * 2.4), .5 + math.sin(a) * 4 * t), (1.3 - t * .6, .8, 1.3 - t * .6)), "3fb457" if i % 2 else "2f9a45")
    p.put((p.A < 26) & (p.Y > 13 + 3 * np.sin(p.X * 1.1)) & (p.Y < 18.6) & (np.floor(p.X) % 4 == 0) & (p.Z > -2) & (p.Z < -1), "46b95c", True)


def top_snow(p):
    for x in (-29.5, 29.5):
        p.put(p.ell((x, 24.6, .5), (4, 3, 3.6)), "ffffff")
    arc = 23 + 3.4 * np.cos(p.X / 32 * 1.4)
    p.put((p.A < 31) & (p.Y > arc) & (p.Y < arc + 2) & (p.Z > -3) & (p.Z < 4), "ffffff")
    d = 2 + 2.6 * np.abs(np.sin(p.X * .9))
    p.put((p.A < 26) & (p.Y > arc - 7.4 - d) & (p.Y < arc - 7) & (p.Z > 0) & (p.Z < 1), "d6f2ff", True)


def top_dino(p):
    for x in (-29.5, 29.5):
        p.put(p.ell((x, 26, 0), (3, 2.8, 3)), "fff1d8")
        p.put(p.ell((x, 24.2, -1.6), (2.2, 1.6, 2)), "fff1d8")
        for d in (-1.2, 1.2):
            p.paint(p.ell((x + d, 26, -2.4), (.9, .9, 1.4)), "3a2f44", True)
    for x in range(-22, 23, 4):
        p.put(p.cap((x, 14.5, .5), (x, 18, .5), .4, 1.3), "fff1d8")


def top_moon(p):
    for x in (-29.5, 29.5):
        p.put(p.ell((x, 26, .5), (3, 3, 3)), "ffe14a")
        p.cut(p.ell((x + (1.8 if x < 0 else -1.8), 27, .5), (2.6, 2.6, 4)))


def bridge():
    m, p = one("Bridge", 1.0, (-7, 0, -23), (7, 16, 23))
    deck = 6.4 * np.cos(p.Z / 22 * math.pi / 2)
    p.put((p.A < 6) & (p.Y < deck + 1) & (p.Y > deck - 1.4) & (np.abs(p.Z) < 22), "e9702e")
    p.paint(np.floor(p.Z) % 2 == 0, "d65f22")
    p.put((p.A > 5) & (p.A < 6) & (p.Y > deck + 4) & (p.Y < deck + 5.2) & (np.abs(p.Z) < 22), "ff8a3c")
    p.put((p.A > 5) & (p.A < 6) & (p.Y > deck) & (p.Y < deck + 4.4) & (np.floor(p.Z) % 4 == 0) & (np.abs(p.Z) < 22), "c4521a")
    for z in (-21, 0, 21):
        d = 6.4 * math.cos(z / 22 * math.pi / 2)
        p.put((p.A > 4.6) & (p.A < 6.6) & (np.abs(p.Z - z) < 1.1) & (p.Y < d + 7), "b2451a")
        p.put((p.A > 4) & (p.A < 7) & (np.abs(p.Z - z) < 1.6) & (p.Y > d + 6) & (p.Y < d + 8), "ffb84a")
    return m


def roadbridge(name, a, b, c):
    """deck over the river of a D road piece; origin = middle of the piece at road level 0"""
    def f():
        m, p = one(name, 1.0, (-34, -6, -25), (34, 20, 25))
        deck = np.round(12 * np.sin(math.pi * np.clip((100 - p.Z) / 200, 0, 1)) ** 2)
        k = np.abs(p.Z) < 24
        p.put(k & (p.A < 30) & (p.Y < deck) & (p.Y > deck - 2), a)
        p.paint(np.floor(p.Z / 2) % 2 == 0, b)
        p.put(k & (p.A > 29) & (p.A < 31) & (p.Y > deck - 3) & (p.Y < deck + 1), c)
        p.put(k & (p.A > 29) & (p.A < 31) & (p.Y > deck + 4) & (p.Y < deck + 5.1), c)
        for z in (-22, -11, 0, 11, 22):
            p.put((p.A > 28.6) & (p.A < 31.6) & (np.abs(p.Z - z) < 1.6) & (p.Y < deck + 7), b)
            p.put((p.A > 28) & (p.A < 32) & (np.abs(p.Z - z) < 2) & (p.Y > deck + 6) & (p.Y < deck + 8), "ffcf4a")
        return m
    return f


BRIDGES = dict(Meadow=("e9702e", "d65f22", "ff8a3c"), Savanna=("b5763b", "a3672f", "8a5a38"), Jungle=("8a6b45", "7a5c39", "4fae4f"), Snow=("a9d8f4", "93c9ec", "ffffff"), Dino=("e8d5b5", "d6bf9a", "fff1d8"), Moon=("8f98b8", "7f88a8", "4dffd2"))


def gianttree():
    m, p = one("GiantTree", 1.7, (-24, 0, -24), (24, 50, 24))
    p.put(p.chain([(0, 0, 0), (1, 10, 0), (-1, 20, 1), (0, 30, 0)], (6.4, 4.6, 4.0, 3.0)), BARK)
    for a in range(7):
        t = a * .9
        p.put(p.chain([(math.cos(t) * 3, 6, math.sin(t) * 3), (math.cos(t) * 8, 1.4, math.sin(t) * 8), (math.cos(t) * 11, 0, math.sin(t) * 11)], (2.6, 1.8, 1.0)), BARK)
    for a in range(5):
        t = a * 1.257 + .4
        p.put(p.chain([(0, 19, 0), (math.cos(t) * 9, 27, math.sin(t) * 9)], (2.4, 1.4)), BARK2)
    p.paint((np.floor(np.arctan2(p.Z, p.X) * 6) % 2 == 0) & (p.v == pack(BARK)), BARK2)
    b = [((0, 38, 0), (14, 9, 14))]
    for a in range(6):
        t = a * 1.047
        b.append(((math.cos(t) * 13, 31 + (a % 2) * 2.4, math.sin(t) * 13), (8.6, 6, 8.6)))
    b.append(((3, 45, -2), (8, 5, 8)))
    blob(p, b, ("e56a9c", "ff8fbe", "ffc0dc"), 3, 3)
    p.put(p.box(-3, 2, 0, 5, -7, -4), "5a3826")
    p.put(p.box(-2, 1, 0, 4, -8, -5), "7a4c2e")
    return m


CABINS = ("ff4b5c", "ffb01f", "22b8ff", "8a3df0")


def ferris():
    """big wheel. Across (z): cabins hang between the rims (0-3), rims and spokes 4-5, bulbs 5-6, legs 7-9; nothing shares a layer"""
    m = Model("Ferris", 1.2)
    hub, big = 30, 20
    p = m.part("Mesh", (-20, 0, -13), (20, 36, 13))
    Z = np.abs(p.Z)
    for s in (1, -1):
        leg = np.abs(p.X * s - (hub - p.Y) * .46) < 1.6
        k = leg & (p.Y < hub + 1) & (Z > 7) & (Z < 9)
        p.put(k, "1f8cff")
        p.paint(k & (np.floor(p.Y / 3) % 2 == 0), "167ceb")
        p.put((np.abs(p.X * s - 14) < 3.01) & (Z > 6) & (Z < 10) & (p.Y < 2), "ffffff")
    brace = (np.abs(p.Y - 11) < 1.01) & (p.A < 9) & (Z > 7) & (Z < 9)
    p.put(brace, "ffffff")
    r = np.sqrt(p.X ** 2 + (p.Y - hub) ** 2)
    p.put((r < 3.2) & (Z > 6) & (Z < 10), "ffd21f")
    p.put((r < 1.6) & (Z > 9.99) & (Z < 11), "ff4b5c")
    p.put((r < 1.2) & (Z < 10), "5b6180")
    # platform with steps
    p.put(p.box(-7, 7, 0, 2, -5, 5), "ffffff")
    p.paint(p.box(-7, 7, 0, 2, -5, 5) & (np.floor((p.X + 64) / 2) % 2 == 0), "ff4b5c")
    w = m.part("Wheel", (-23, hub - 23, -7), (23, hub + 23, 7), (0, hub, 0))
    r = np.sqrt(w.X ** 2 + (w.Y - hub) ** 2)
    z = np.abs(w.Z)
    side = (z > 4) & (z < 5)
    for i in range(16):
        t = i * math.pi / 8
        u, v = w.X * math.cos(t) + (w.Y - hub) * math.sin(t), -w.X * math.sin(t) + (w.Y - hub) * math.cos(t)
        if i % 2 == 0:
            w.put((u > 0) & (u < big) & (np.abs(v) < .75) & side, "ffffff")
        a, b = round(math.cos(t) * big - .5) + .5, round(math.sin(t) * big - .5) + .5 + hub
        w.put((np.abs(w.X - a) < .6) & (np.abs(w.Y - b) < .6) & (z >= 5) & (z < 6), "fff2a0", True)
    a = np.floor(np.arctan2(w.Y - hub, w.X) / (math.pi / 8) + .5) % 2
    w.put((np.abs(r - big) < 1.1) & side, np.where(a == 0, pack("ff4fa6"), pack("ff7cc0")))
    w.put((np.abs(r - 11) < .8) & side, "ffd21f")
    w.put((r < 4) & (z < 5), "ff4fa6")
    w.put((r < 2.4) & (z >= 5) & (z < 6), "ffd21f")
    for i in range(8):
        t = i * math.pi / 4
        w.put((np.sqrt((w.X - math.cos(t) * big) ** 2 + (w.Y - hub - math.sin(t) * big) ** 2) < .8) & (z < 5), "5b6180")
    for i, hue in enumerate(CABINS):
        c = m.part(f"Cabin{i + 1}", (-5, -10, -4), (5, 3, 4))
        inside = np.abs(c.Z) < 3
        c.put(c.box(-1, 1, -3, 2, -2, 2), "5b6180")
        c.put((c.A < 4.01) & (c.Y > -4) & (c.Y < -3) & inside, hue)
        c.put((c.A < 3.01) & (c.Y >= -3) & (c.Y < -2) & (np.abs(c.Z) < 2), hue)
        for q in (1, -1):
            for e in (1, -1):
                c.put(c.box(min(q * 3, q * 4), max(q * 3, q * 4), -7, -4, min(e * 2, e * 3), max(e * 2, e * 3)), "ffffff")
        c.put((c.A < 4.01) & (c.Y > -9) & (c.Y < -6.5) & inside, hue)
        c.paint((c.A < 4.01) & (c.Y > -7.6) & (c.Y < -6.5), "ffffff")
        c.cut((c.A < 3) & (c.Y > -8) & (np.abs(c.Z) < 2) & (c.Y < -4))
    return m


def tent():
    m, p = one("Tent", 1.3, (-17, 0, -17), (17, 30, 17))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    a = np.floor(np.arctan2(p.Z, p.X) / (math.pi / 8)) % 2
    wall = (r < 14) & (p.Y < 9)
    p.put(wall, np.where(a == 0, pack("ff4d5e"), pack(CREAM)))
    w = np.interp(p.Y, [9, 10, 24], [16.5, 15.4, 1.0])
    p.put((r < w) & (p.Y >= 9) & (p.Y < 24), np.where(a == 0, pack("ff4d5e"), pack(CREAM)))
    p.put((r < 16.6) & (r > 14.4) & (p.Y > 7) & (p.Y < 9) & (np.floor(np.arctan2(p.Z, p.X) / (math.pi / 16)) % 2 == 0), "ffcf4a")
    p.put(p.box(-1, 1, 23, 28, -1, 1), WOOD3)
    p.put(p.box(1, 6, 25, 28, -1, 0), "4d9bff")
    p.put(p.box(-4, 4, 0, 7, -16, -12), "4a2a4a")
    p.put(p.box2(3, 5, 0, 8, -15, -12), "ffcf4a")
    return m


def stall():
    m, p = one("Stall", .8, (-13, 0, -8), (13, 22, 8))
    p.put(p.box(-11, 11, 0, 6, -5, -1), WOOD)
    p.paint(np.floor(p.X / 2) % 2 == 0, WOOD2)
    p.put(p.box(-12, 12, 6, 7, -6, 0), CREAM)
    p.put(p.box2(10, 11, 0, 15, -5, -4) | p.box2(10, 11, 0, 17, 5, 6), WOOD3)
    p.put(p.box(-11, 11, 0, 15, 5, 6), "7a4fc2")
    p.paint((p.Z > 5) & (np.floor(p.X / 3) % 2 == 0) & (p.Y < 15) & (p.A < 10), "8d63d4")
    for s in (8, 11.5):
        p.put(p.box(-10, 10, s, s + 1, 3, 5), WOOD)
    roof = 19 - (6 - p.Z) * .32
    st = np.floor((p.X + 13) / 3.25) % 2
    k = (p.Y < roof) & (p.Y > roof - 1.6) & (p.A < 13) & (p.Z > -7) & (p.Z < 7)
    p.put(k, np.where(st == 0, pack("ff5fa2"), pack("ffffff")))
    k = (p.A < 13) & (p.Z > -8) & (p.Z < -6) & (p.Y < 15) & (p.Y > 12.4 + np.abs(((p.X + 13) % 3.25) - 1.6) * .9)
    p.put(k, np.where(st == 0, pack("e54a8c"), pack("f1e6ee")))
    return m


def board():
    m, p = one("Board", .8, (-13, 0, -3), (13, 26, 3))
    p.put(p.box2(9, 11, 0, 22, -1, 1), WOOD3)
    p.put(p.box(-12, 12, 4, 22, -1, 1), "ffcf4a")
    p.put(p.box(-11, 11, 5, 21, -1.01, 0) , NAVY)
    p.cut(p.box(-11, 11, 5, 21, -2, 0))
    p.put(p.box(-11, 11, 5, 21, -.01, 1), NAVY, True)
    st = np.floor((p.X + 13) / 2.6) % 2
    p.put((p.A < 13) & (p.Y > 22) & (p.Y < 25 - p.A * .1) & (np.abs(p.Z) < 2), np.where(st == 0, pack("4d9bff"), pack("ffffff")))
    p.put(p.ell2((12, 22.5, 0), (1.6, 1.6, 1.8)), "ff5fa2")
    return m


def cannon():
    m = Model("Cannon", .8)
    p = m.part("Mesh", (-10, 0, -10), (10, 12, 12))
    for s in (1, -1):
        r = np.sqrt((p.Y - 5) ** 2 + p.Z ** 2)
        k = (p.X * s > 5) & (p.X * s < 7)
        p.put((r < 5) & (r > 3.4) & k, WOOD3)
        p.put((r < 1.6) & (p.X * s > 4) & (p.X * s < 8), "ffcf4a")
        for i in range(4):
            t = i * math.pi / 4
            p.put((np.abs((p.Y - 5) * math.cos(t) + p.Z * math.sin(t)) < .8) & (r < 4) & k, WOOD)
    p.put(p.box(-4, 4, 3, 6, -4, 8), "4d7fd0")
    p.put(p.box(-3, 3, 0, 4, 7, 11), "4d7fd0")
    b = m.part("Barrel", (-7, 0, -19), (7, 14, 9), (0, 7, 0))
    r = np.sqrt(b.X ** 2 + (b.Y - 7) ** 2)
    w = np.interp(b.Z, [-18, -16, -15, 4, 8], [5.8, 5.8, 4.8, 5.4, 2.6])
    b.put((r < w) & (b.Z > -18) & (b.Z < 8), "ff5fa2")
    b.paint(np.floor((b.Z + 18) / 4) % 2 == 1, "ffffff")
    b.paint(b.Z < -15, "ffcf4a")
    b.cut((r < 3.8) & (b.Z < -2))
    b.paint((r < 4.2) & (b.Z < -1), "33284f")
    b.put(b.cap((0, 11, 5), (0, 13.4, 6), .8), "fff4dc")
    return m


def podium():
    m, p = one("Podium", 1.0, (-11, 0, -11), (11, 6, 11))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    a = np.floor(np.arctan2(p.Z, p.X) / (math.pi / 10)) % 2
    p.put((r < 10) & (p.Y < 2), np.where(a == 0, pack("ff5fa2"), pack("ffffff")))
    p.put((r < 8) & (p.Y < 4), "ffcf4a")
    p.paint((r < 8) & (p.Y > 3) & (r > 7), "e8a21c")
    return m


def bunting():
    m, p = one("Bunting", .7, (-24, -10, -1), (24, 2, 1))
    y = -5 * (1 - (p.X / 23) ** 2)
    p.put((np.abs(p.Y - y) < .7) & (p.A < 23) & (p.Z < 0), CREAM)
    k = np.floor((p.X + 24) / 4)
    u = np.abs((p.X + 24) % 4 - 2)
    cs = [pack(c) for c in ("ff5fa2", "ffcf4a", "5fd0ff", "8ee53f")]
    c = np.array(cs)[(k % 4).astype(int)]
    p.put((p.Y < y) & (p.Y > y - 4.4 + u * 1.6) & (u < 1.9) & (p.A < 22) & (p.Z < 0), c, True)
    return m


def lamp():
    m, p = one("Lamp", .6, (-4, 0, -4), (4, 24, 4))
    p.put(p.box(-2, 2, 0, 2, -2, 2), NAVY)
    p.put(p.box(-1, 1, 0, 17, -1, 1), "4d3f86")
    p.put(p.box(-3, 3, 17, 18, -3, 3), NAVY)
    p.put(p.box(-2, 2, 18, 21, -2, 2), "fff2a8", True)
    p.put(p.box(-3, 3, 21, 22, -3, 3), NAVY)
    p.put(p.box(-1, 1, 22, 23, -1, 1), "ff5fa2")
    return m


def bench():
    m, p = one("Bench", .6, (-8, 0, -4), (8, 9, 4))
    p.put(p.box(-7, 7, 3, 4, -3, 3), "ff8a3c")
    p.put(p.box(-7, 7, 5, 8, 2, 3), "ff8a3c")
    p.paint(p.box(-7, 7, 6, 7, 2, 3), "e9702e")
    p.put(p.box2(5, 6, 0, 8, -2, 3) & ~((p.Y > 4) & (p.Z < 2)), NAVY)
    return m


def balloon():
    m, p = one("Balloon", 1.3, (-13, 0, -13), (13, 36, 13))
    a = np.floor(np.arctan2(p.Z, p.X) / (math.pi / 6)) % 3
    d = smooth_union(p.ell((0, 23, 0), (11.4, 11.4, 11.4)), p.cap((0, 9, 0), (0, 18, 0), 3, 8))
    p.put(d, np.select([a == 0, a == 1], [pack("ff5fa2"), pack("ffcf4a")], pack("5fd0ff")))
    p.put(p.box(-3, 3, 0, 4, -3, 3), WOOD)
    p.paint((p.Y < 4) & (np.floor(p.X + p.Y) % 2 == 0), WOOD2)
    p.put((p.A > 2) & (p.A < 3) & (np.abs(p.Z) > 2) & (np.abs(p.Z) < 3) & (p.Y > 3) & (p.Y < 9), WOOD3)
    return m


def smooth_union(a, b, k=3):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


# hats sit on a head whose top is y=0; brick .2, an R6 head is about 6 bricks wide
def hat(name, paint, lo=(-8, -7, -8), hi=(8, 10, 8)):
    def f():
        m, p = one(name, .2, lo, hi)
        p.R = np.sqrt(p.X ** 2 + p.Z ** 2)
        paint(p)
        return m
    return f


def h_granny(p):
    p.put(np.maximum(p.ell((0, -.6, .4), (4.2, 3.4, 4.2)), -.6 - p.Y - (p.Z > 1) * 3), "d9d9e4")
    p.put(p.ell((0, 3.2, 1.6), (2.2, 2.0, 2.2)), "c5c6d6")
    p.put((p.box2(.6, 3.2, -4, -2, -5, -3.4)), "ff7fb5", True)
    p.cut(p.box2(1.2, 2.4, -3.6, -2.4, -5, -3))


def h_chef(p):
    p.put((p.R < 3.6) & (p.Y > -1) & (p.Y < 2), "ffffff")
    p.put(p.ell((0, 4.4, 0), (4.8, 3.2, 4.8)), "ffffff")
    p.paint((p.Y > 2) & (np.floor(np.arctan2(p.Z, p.X) * 3) % 2 == 0), "e8ecf5")
    p.paint((p.Y > -1) & (p.Y < 0), "ff5f5f")


def h_viking(p):
    p.put(np.maximum(p.ell((0, -.6, 0), (4, 3.6, 4)), -1.0 - p.Y), "9aa6bf")
    p.paint((p.Y < 0) | (p.A < .8), "d9a441")
    for s in (1, -1):
        p.put(p.chain([(3.4 * s, .6, 0), (5.8 * s, 1.6, 0), (6.4 * s, 5.6, 0)], (1.3, 1.1, .4)), "fff1d8")
    p.put(p.box(-3, 3, -7, -4, -4.6, -3), "e8792b")


def h_cowboy(p):
    p.put((np.sqrt((p.X / 7.4) ** 2 + (p.Z / 5.8) ** 2) < 1) & (p.Y > -1 + (p.A > 5) * 1) & (p.Y < 0 + (p.A > 5) * 1), "9a5f33")
    p.put(p.ell((0, .4, 0), (3.8, 4.2, 3.6)) if False else ((np.sqrt((p.X / 3.8) ** 2 + (p.Z / 3.6) ** 2) < 1) & (p.Y > 0) & (p.Y < 4 - (p.A < 1) * 1)), "b5763b")
    p.paint((p.Y > 0) & (p.Y < 1), "ff5f5f")


def h_astronaut(p):
    d = p.ell((0, -3, 0), (5.2, 5.2, 5.2))
    p.put((d < 0) & (d > -1.4), "f4f6fb")
    p.cut(p.box(-3, 3, -6, -.9, -6, -2))
    p.paint(p.box(-4, 4, -7, 0, -6, -3) , "ffb52e")
    p.put(p.box2(4, 6, -4, -2, -1, 1), "ff5f5f")


def h_pirate(p):
    k = np.sqrt((p.X / 7) ** 2 + (p.Z / 4) ** 2)
    p.put((k < 1) & (p.Y > -1) & (p.Y < 3.4 - p.A * .28 + (p.Z > 0) * .4), "2c2a3a")
    p.put((k < .8) & (p.Y > 0) & (p.Y < 4.4 - p.A * .5), "2c2a3a")
    p.put(p.box(-1, 1, 1, 3, -4, -3), "ffffff", True)
    p.paint((p.Y > -1) & (p.Y < 0), "ffcf4a")
    p.put(p.box(.4, 2.6, -4, -2, -4.4, -3), "23222c", True)


def h_clown(p):
    p.put(p.ell2((4, -2, .6), (2.4, 2.8, 2.8)), "ff4d5e")
    p.put((p.R < 2.6 - p.Y * .32) & (p.Y > -1) & (p.Y < 7), "ffcf4a")
    p.paint((np.floor(p.Y / 1.5) % 2 == 0) & (p.R < 3) & (p.Y > -1), "4d9bff")
    p.put(p.ell((0, 7, 0), (1.2, 1.2, 1.2)), "ff5fa2")
    p.put(p.box(-1, 1, -4, -2, -5, -3), "ff2f3f", True)


def h_king(p):
    p.put((p.R < 4) & (p.R > 2.8) & (p.Y > -1) & (p.Y < 1.6 + 1.8 * (np.floor(np.arctan2(p.Z, p.X) * 2.55) % 2)), "ffcf2e")
    p.paint((p.Y > -1) & (p.Y < 0), "e59a14")
    p.paint((np.floor(np.arctan2(p.Z, p.X) * 2.55) % 2 == 1) & (p.Y > 0) & (p.Y < 1), "ff4d7d", True)
    p.put((p.R < 2.8) & (p.Y > -1) & (p.Y < 1), "a8325a")


def h_duck(p):
    p.put(p.ell((0, 1.8, 0), (3.8, 2.8, 4.4)), "ffd83a")
    p.put(p.ell((0, 5.8, -2), (2.6, 2.5, 2.6)), "ffd83a")
    p.put(p.box(-1.4, 1.4, 4.9, 6.1, -6, -3), "ff8a2a", True)
    p.put(p.box2(1, 2, 6, 7.1, -5, -3.6), "23222c", True)
    p.put(p.cap((0, 3, 3), (0, 5, 5.4), 1.2, .6), "ffd83a")


def h_shark(p):
    p.put(p.ell((0, -1.4, .4), (5, 4.6, 5.2)), "5d8fc4")
    p.put(p.chain([(0, 2, .6), (0, 6, 2.6)], (1.6, .5)), "4a7bb0")
    p.cut(p.box(-3.1, 3.1, -7, -.8, -7, -1))
    p.cut(p.box(-3.1, 3.1, -7, 0, -3.1, 3.1))
    p.put(p.box2(.2, 3.1, -1.4, -.4, -5, -4) & (np.floor(p.X) % 2 == 0), "ffffff", True)
    p.put(p.box2(3.4, 5, .6, 1.8, -3, -1.6), "23222c", True)


def h_robot(p):
    p.put(p.box(-4, 4, -6.6, 1, -4, 4), "b9c4d8")
    p.paint(p.box(-3, 3, -4, -1, -5, -3), "23303f", True)
    p.paint(p.box2(1, 2.1, -3.1, -1.9, -5, -3), "4dffd2", True)
    p.put(p.box(-.6, .6, 1, 4, -.6, .6), "7f8ba3")
    p.put(p.ell((0, 5, 0), (1.4, 1.4, 1.4)), "ff4d5e", True)


def h_hero(p):
    p.put(np.maximum(p.ell((0, -.8, .3), (4.1, 3.2, 4.1)), -.9 - p.Y - (p.Z > .5) * 3), "3a2a22")
    p.put(p.box(-3.6, 3.6, -3.6, -2, -4.2, -3), "ff3f55", True)
    p.cut(p.box2(.9, 2.1, -3.4, -2.2, -5, -2))
    p.put(p.cap((-1, 1.6, -3), (2.4, 2.6, -4), 1, .6), "3a2a22")


HATS = dict(Granny=h_granny, Chef=h_chef, Viking=h_viking, Cowboy=h_cowboy, Astronaut=h_astronaut, Pirate=h_pirate, Clown=h_clown, King=h_king, Duck=h_duck, Shark=h_shark, Robot=h_robot, Hero=h_hero)


# a glove wraps the end of an R6 arm: arm is 1x2x1 studs, hand end at y=-1, centre of the arm at 0
def glove(name, draw):
    def f():
        m, p = one(name, .16, (-9, -13, -9), (9, 6, 9))
        draw(p)
        return m
    return f


def g_basic(c, cuff, dark):
    def f(p):
        p.put(p.rbox((0, -4.6, 0), (4, 3.4, 4), 1.2), c)
        p.put(p.rbox((0, -1.4, 0), (4.4, 1.2, 4.4), .8), cuff)
        p.put(p.box(-.99, .99, -6, -2.6, -5, -4), dark)
        for x in (-2.5, .5):
            p.paint((p.Y < -6) & (np.abs(p.X - x) < .5), dark)
    return f


def g_boxing(p):
    p.put(p.rbox((0, -5.4, 0), (5.6, 4.4, 5.6), 2.4), "ff3f4f")
    p.put(p.ell((-4.6, -4, -2), (2, 2.6, 2)), "ff5f6c")
    p.put(p.rbox((0, -.8, 0), (4.4, 1.4, 4.4), .8), "ffffff")
    p.paint((p.Y > -7) & (p.Y < -6) & (p.Z < 0), "d92a3a")


def g_goo(p):
    p.put(p.rbox((0, -4.6, 0), (4.6, 3.8, 4.6), 1.6), "5fe04a")
    for x, z, h in ((-3, 2, 4), (2.4, -2.6, 3), (3, 3, 2.4), (-2, -3, 2)):
        p.put(p.cap((x, -7, z), (x, -8 - h, z), 1.2, .7), "46c738")
    p.put(p.rbox((0, -1, 0), (4.5, 1.4, 4.5), .8), "8bf56f")
    p.paint(p.ell((2, -4, -4.6), (1.3, 1.3, 1.3)), "c8ffb0")


def g_claw(p):
    p.put(p.rbox((0, -3, 0), (4.3, 2.6, 4.3), .8), "8d99b3")
    p.paint((p.Y > -2) & (p.Y < -1), "ffcf4a")
    for a in range(3):
        t = a * 2.094 + .5
        x, z = math.cos(t), math.sin(t)
        p.put(p.chain([(x * 3, -5, z * 3), (x * 6, -8, z * 6), (x * 3.4, -12, z * 3.4)], (1.4, 1.3, .7)), "c3cde0")


def g_king(p):
    g_basic("ffd23c", "ffffff", "e59a14")(p)
    p.put(p.ell((0, -4.4, -4.4), (1.7, 1.7, 1.4)), "ff3f7d", True)
    p.put(p.ell2((3.2, -4.4, -4), (1, 1, 1)), "4dd8ff", True)


def g_rainbow(p):
    cs = ["ff4d5e", "ff9a2e", "ffe03a", "5fe04a", "3fb8ff", "a45fff"]
    p.put(p.rbox((0, -4.6, 0), (4.6, 3.8, 4.6), 1.4), "ffffff")
    for i, c in enumerate(cs):
        p.paint((np.floor((p.Y + p.X * .4 + 14) / 1.7) % 6 == i), c)
    p.put(p.rbox((0, -.6, 0), (4.8, 1.2, 4.8), .8), "ffffff")
    for a in range(5):
        t = a * 1.257
        p.put(p.ell((math.cos(t) * 5.4, -1 + (a % 2), math.sin(t) * 5.4), (1.1, 1.1, 1.1)), "fff7b0", True)


GLOVES = dict(Garden=g_basic("5fc46a", "ffd84a", "46a552"), Cowboy=g_basic("a9683a", "7d4826", "8a5230"), Boxing=g_boxing, Goo=g_goo, Claw=g_claw, King=g_king, Rainbow=g_rainbow)

ALL = dict(
    Coin=coin, Honey=honey, Heart=heart, ObLog=log(), ObMossLog=log("ObMossLog", ("6f4f35", "5f4229"), ("d9b987", "b08f5c"), "46b95c"), ObCrate=crate, ObStone=spikes("ObStone", ("94a0b3", "a4afc0", "b8c2d0")),
    ObRed=spikes("ObRed", ("bd5a31", "d0693c", "e89a5e"), 5), ObIce=spikes("ObIce", ("7eccf2", "a9e2fb", "e6f9ff"), 8), ObSnow=snowlump, ObBone=bone, ObLava=spikes("ObLava", ("3a2f44", "4d4263", "ff7a1a"), 11), ObAlien=crateralien,
    ObMoon=spikes("ObMoon", ("7d85a3", "a7aec4", "8a5cff"), 13), Ramp=ramp,
    GateMeadow=arch("GateMeadow", ("3fcb1c", "36ba17", WOOD3), top_meadow), GateSavanna=arch("GateSavanna", ("ffb01f", "f29a10", "a04722"), top_savanna), GateJungle=arch("GateJungle", ("14a83a", "109a33", "6b3f22"), top_jungle),
    GateSnow=arch("GateSnow", ("6fc4ff", "5ab4f5", "2f7fd8"), top_snow), GateDino=arch("GateDino", ("8a3df0", "7a2fdf", "3a2160"), top_dino), GateMoon=arch("GateMoon", ("5b6bff", "4d5cec", "1d1640"), top_moon),
    Bridge=bridge, GiantTree=gianttree, Ferris=ferris, Tent=tent, Stall=stall, Board=board, Cannon=cannon, Podium=podium, Lamp=lamp, Bench=bench, Bunting=bunting, Balloon=balloon,
)
for k, v in BRIDGES.items():
    ALL["RoadBridge" + k] = roadbridge("RoadBridge" + k, *v)
for k, v in HATS.items():
    ALL["Hat" + k] = hat("Hat" + k, v)
for k, v in GLOVES.items():
    ALL["Glove" + k] = glove("Glove" + k, v)
