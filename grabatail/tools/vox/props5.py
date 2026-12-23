"""Version 12: pick-ups and rolling things on the road, the trolley, the crate stage, six pull-up stations."""
import math

import numpy as np

from props1 import one
from props2 import CREAM, NAVY, PINK, WOOD, WOOD2, WOOD3
from props3 import PAW, STONE, stamp
from vox import Model, hash3, mix, mul, pack, smin

GOLD, GOLD2, GOLD3 = "ffc928", "f0a818", "fff0a0"


def bands(v, cols, w=1):
    k = np.floor(v / w).astype(int) % len(cols)
    return np.array([pack(c) for c in cols], np.int32)[k]


def magnet():
    m, p = one("PowerMagnet", .4, (-7, 0, -3), (7, 14, 3))
    r = np.sqrt(p.X ** 2 + (p.Y - 7) ** 2)
    arch = (r < 6.6) & (r > 2.9) & (p.Y >= 7)
    legs = (p.A > 2.9) & (p.A < 6.6) & (p.Y < 7)
    k = (arch | legs) & (np.abs(p.Z) < 2)
    p.put(k, "f2323c")
    p.paint(k & (r > 5.4) & (p.Y >= 7), "ff5a5a")
    p.paint(k & (p.Y < 3), "f4f7ff")
    p.paint(k & (p.Y >= 3) & (p.Y < 4), "c9d2e6")
    p.put(p.box2(3.9, 5.6, 0, 1, -2.2, 2.2), "ffffff")
    return m


def purse():
    m, p = one("PowerPurse", .4, (-7, 0, -6), (7, 14, 6))
    d = smin(p.ell((0, 4.6, 0), (6.3, 5, 5.2)), p.cap((0, 7, 0), (0, 9.4, 0), 3.4, 2.4), 2)
    p.put(d, "3fbf3a")
    p.paint(p.X * .5 + p.Y * .2 > 2.2, "36a832")
    neck = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((neck < 3) & (p.Y >= 9) & (p.Y < 10), GOLD)
    p.put((neck < 2) & (p.Y >= 10) & (p.Y < 11), "36a832")
    p.put((neck < 3.6) & (p.Y >= 11) & (p.Y < 12.6), "52d64c")
    face = np.sqrt(p.X ** 2 + (p.Y - 5) ** 2)
    p.put((face < 4.2) & (p.Z < -3) & (p.Z > -6), GOLD)
    p.paint((face < 3) & (p.Z < -5), GOLD3, True)
    p.paint((p.A < 1) & (np.abs(p.Y - 5) < 2.1) & (p.Z < -5), GOLD2, True)
    return m


def helmet():
    m, p = one("PowerHelmet", .4, (-7, 0, -7), (7, 12, 7))
    d = np.maximum(p.ell((0, 3, 0), (6, 7, 6.2)), -(p.Y - 1))
    p.put(d, "2f8bff")
    p.cut((p.ell((0, 2.6, 0), (4.8, 5.4, 4.9)) < 0) & (p.Y < 6))
    p.paint((p.A < 1.6), GOLD)
    p.put(p.box(-7, 7, 1, 3, -7, 7) & (p.ell((0, 2, 0), (6.9, 3, 6.9)) < 0) & (p.ell((0, 2, 0), (5, 9, 5)) > 0), "1f63d6")
    p.put((p.A < 4.4) & (p.Y < 5) & (p.Y >= 3) & (p.Z < -4.6) & (p.Z > -6), "bff0ff", True)
    p.put(p.box(-2, 2, 8, 11, -1, 4) & (p.A < 1.2), "f2323c")
    p.put(p.box(-1.2, 1.2, 10, 11, -3, 3), "f2323c")
    return m


def lift():
    m, p = one("PowerBalloon", .4, (-8, 0, -4), (8, 18, 4))
    for x, y, r, c in ((-3.6, 11, 3.6, "ff5fa2"), (3.6, 11.6, 3.6, "4ab8ff"), (0, 14, 3.8, GOLD)):
        p.put(p.cap((0, 1, 0), (x, y - 3, 0), .95, .95), "ffffff")
        d = p.ell((x, y, 0), (r, r * 1.08, 3.4))
        p.put(d, c)
        p.paint((d < 0) & (np.abs(p.X - x + 1.4) < .9) & (np.abs(p.Y - y - 1.4) < 1) & (p.Z < 0), "ffffff", True)
    p.put(p.box(-2, 2, 0, 2, -2, 2), WOOD)
    p.paint(p.Y < 1, WOOD3)
    return m


def coffer(name, body, band, seam):
    def f():
        m = Model(name, .5)
        p = m.part("Mesh", (-10, 0, -7), (10, 9, 7))
        k = (p.A < 9) & (np.abs(p.Z) < 6) & (p.Y < 8)
        hole = (p.A < 7) & (np.abs(p.Z) < 4) & (p.Y > 2)
        p.put(k & ~hole, np.where(np.floor(p.Y / 2) % 2 == 0, pack(body), pack(mul(body, .88))))
        rim = k & ~hole & ((p.Y > 7) | (p.Y < 1) | (p.A > 8) & (np.abs(p.Z) > 5) | (p.A > 4) & (p.A < 6))
        p.paint(rim, band)
        p.put((p.A < 7) & (np.abs(p.Z) < 4) & (p.Y > 2) & (p.Y < 5 + hash3(np.floor(p.X / 2), 0, np.floor(p.Z / 2), 3) * 2.4), GOLD)
        p.put(p.box(-1.6, 1.6, 4, 8, -7, -5), band)
        p.put(p.box(-.6, .6, 5, 7, -7, -6), seam, True)
        d = m.part("Lid", (-10, 8, -7), (10, 15, 7), (0, 8, 6))
        r = np.sqrt((d.Y - 8) ** 2 + d.Z ** 2)
        k = (d.A < 9) & (r < 6)
        d.put(k & ((r > 4) | (d.A > 7)), np.where(np.floor((d.Z + 32) / 2) % 2 == 0, pack(body), pack(mul(body, .88))))
        d.paint(((d.A > 8) | (d.A > 4) & (d.A < 6) | (d.Y < 9)), band)
        d.put(stamp(d, d.X, d.Y, ("..XX.XX..", ".XXXXXXX.", ".XXXXXXX.", "..XXXXX..", "...XXX...", "....X...."), 0, 8) & (d.Z < -5) & (d.Z > -7), seam)
        return m
    return f


def bale():
    m, p = one("RollMeadow", .6, (-9, -9, -6), (9, 9, 6))
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    a = np.arctan2(p.Y, p.X)
    p.put((r < 8.4) & (np.abs(p.Z) < 5), np.where(hash3(np.floor(a * 7), 0, np.floor(p.Z / 2), 2) > .6, pack("e2b638"), pack("f6cf52")))
    turn = np.floor((r + a / (2 * math.pi) * 2.6) / 1.3) % 2
    p.paint((np.abs(p.Z) > 4) & (turn == 0), "d59a2a")
    p.paint((r > 7.2) & (np.abs(np.abs(p.Z) - 2) < .6), "e8303f")
    return m


def weed():
    m, p = one("RollSavanna", .6, (-9, -9, -8), (9, 9, 8))
    r = np.sqrt(p.X ** 2 + p.Y ** 2 + (p.Z * 1.15) ** 2)
    n = np.sin(p.X * .9 + p.Y * .5) + np.sin(p.Y * 1.1 - p.Z * .7) + np.sin(p.Z * 1.0 + p.X * .6)
    p.put(r < 6.6, "8a5a2c")
    p.put((r < 8.4) & (n > .35), "c98a45")
    p.paint((r > 7.4) & (n > .35), "e6ad62")
    p.paint((r < 7) & (n < -1.2), "6d4420")
    return m


def wheel():
    m, p = one("RollJungle", .6, (-9, -9, -5), (9, 9, 5))
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    a = np.arctan2(p.Y, p.X)
    p.put((r < 8.6) & (np.abs(p.Z) < 4), np.where(hash3(np.floor(a * 4), 0, 0, 5) > .5, pack("8d9a72"), pack("7b8a63")))
    side = np.abs(p.Z) > 3
    p.paint(side & (r < 7) & (r > 6), "5d6c4b")
    p.paint(side & (r < 6), "a3b086")
    for x in (-2.6, 2.6):
        p.paint(side & (np.abs(p.X - x) < 1.3) & (np.abs(p.Y - 1.6) < 1.3), "3a4632", True)
        p.paint(side & (np.abs(p.X - x) < .6) & (np.abs(p.Y - 1.6) < .6), "ffcf4a", True)
    p.paint(side & (p.A < 3.4) & (p.Y > -3.2) & (p.Y < -1.4), "3a4632", True)
    p.paint(side & (p.A < 3.4) & (p.Y > -3.2) & (p.Y < -2.4) & (np.floor(p.X + 32) % 2 == 0), "f4f7e6", True)
    p.paint((r > 7) & (hash3(np.floor(p.X / 3), np.floor(p.Y / 3), 0, 9) > .66), "43c02a")
    return m


def snowball():
    m, p = one("RollSnow", .6, (-9, -9, -9), (9, 9, 9))
    r = np.sqrt(p.X ** 2 + p.Y ** 2 + p.Z ** 2)
    n = hash3(np.floor(p.X / 3), np.floor(p.Y / 3), np.floor(p.Z / 3), 4)
    p.put(r < 8.2 + (n > .75), "ffffff")
    p.paint(n > .55, "e4f3ff")
    p.paint(n > .82, "c2e2fb")
    for x, y, z in ((5, 5, -5), (-6, -2, -5), (4, -6, 5), (-3, 7, 4)):
        p.put(p.cap((x, y, z), (x * 1.32, y * 1.32, z * 1.32), .8), WOOD3)
    return m


def egg():
    m, p = one("RollDino", .6, (-9, -10, -8), (9, 10, 8))
    d = p.ell((0, 0, 0), (7.2, 8.6, 7.2))
    p.put(d, "fff2d0")
    for i, (x, y, z, r) in enumerate(((3, 4, -6, 2.6), (-4, 1, -6, 2.8), (2, -5, -5, 2.4), (6, -1, 2, 2.8), (-5, 5, 3, 2.6), (-3, -5, 5, 2.8), (2, 3, 6, 2.7), (-7, -2, 0, 2))):
        q = np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2 + (p.Z - z) ** 2)
        p.paint(q < r, ("a35cf0", "7a3fd0")[i % 2])
    zig = np.abs(p.Y - 1 - np.abs((p.X + p.Z + 64) % 6 - 3)) < .7
    p.paint(zig & (d > -1.6), "ff8a2a")
    return m


def meteor():
    m, p = one("RollMoon", .6, (-10, -10, -10), (10, 10, 10))
    r = np.sqrt(p.X ** 2 + p.Y ** 2 + p.Z ** 2)
    n = hash3(np.floor(p.X / 3), np.floor(p.Y / 3), np.floor(p.Z / 3), 8)
    p.put(r < 7.6 + n * 1.6, "565d80")
    p.paint(n > .6, "6d7599")
    for x, y, z, q in ((4, 5, -6, 3), (-6, -2, -5, 3.2), (5, -5, 4, 3), (-3, 6, 5, 3), (0, -3, -8, 2.4)):
        d = np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2 + (p.Z - z) ** 2)
        p.paint(d < q, "3d4364")
        p.paint(d < q - 1.3, "7df0ff", True)
    return m


def mile():
    """two posts and a board beside the road; the number is drawn on the board in game"""
    m, p = one("MileSign", .5, (-13, 0, -3), (13, 26, 3))
    for s in (1, -1):
        x = p.X * s
        p.put((np.abs(x - 9) < 1.01) & (np.abs(p.Z) < 1) & (p.Y < 22), WOOD3)
        p.put((np.abs(x - 9) < 2) & (np.abs(p.Z) < 2) & (p.Y < 2), STONE[1])
        p.put((np.abs(x - 9) < 1.6) & (np.abs(p.Z) < 1.6) & (p.Y >= 22) & (p.Y < 23), GOLD)
    k = (p.A < 12) & (p.Y >= 11) & (p.Y < 21) & (p.Z > -2) & (p.Z < 0)
    p.put(k, "ff8a2a")
    p.paint(k & ((p.Y >= 20) | (p.Y < 12) | (p.A > 11)), "ffffff")
    p.paint(k & (p.A < 10) & (p.Y >= 13) & (p.Y < 19), "2a1c4a", True)
    return m


def pennant():
    m, p = one("RecordFlag", .5, (-3, 0, -3), (15, 30, 3))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((r < 2.6) & (p.Y < 2), STONE[1])
    p.put((r < 1.3) & (p.Y < 27), "ffffff")
    p.paint((r < 1.3) & (np.floor(p.Y / 3) % 2 == 0), "ff5fa2")
    p.put((r < 2) & (p.Y >= 27) & (p.Y < 29), GOLD)
    sway = np.round(np.sin(p.X * .45) * .8)
    k = (p.X > 1) & (p.X < 14) & (p.Y > 16) & (p.Y < 26) & (np.abs(p.Z - sway) < .6)
    p.put(k, np.where((np.floor((p.X - 1) / 2.5) + np.floor((p.Y - 16) / 2.5)) % 2 == 0, pack("ffffff"), pack("20264a")), True)
    return m


def trolley():
    """the wagon a tamed animal rides in; pulled by a rope from the front (-z)"""
    m, p = one("Trolley", .5, (-9, 0, -11), (9, 9, 9))
    p.put(p.box(-6, 6, 3, 5, -8, 8), WOOD)
    p.paint(p.box(-6, 6, 3, 5, -8, 8) & (np.floor(p.Z / 2) % 2 == 0), WOOD2)
    rail = (p.A < 7) & (np.abs(p.Z) < 9) & ~((p.A < 6) & (np.abs(p.Z) < 8))
    p.put(rail & (p.Y >= 3) & (p.Y < 7), "e8303f")
    p.paint(rail & (p.Y >= 6), GOLD)
    p.paint(rail & (p.Y < 4), mul("e8303f", .82))
    p.put((p.A > 5.9) & (p.A < 7.1) & (np.abs(np.abs(p.Z) - 8.4) < 1) & (p.Y >= 3) & (p.Y < 8), GOLD)
    p.put(stamp(p, p.X, p.Y, ("X.X", "XXX"), 0, 4) & (p.Z > 7) & (p.Z < 9), "ffffff", True)
    for z in (-5, 5):
        d = np.sqrt((p.Y - 2.5) ** 2 + (p.Z - z) ** 2)
        p.put((d < 2.6) & (p.A > 7) & (p.A < 8.6), "3b2a55")
        p.put((d < 1.4) & (p.A > 7) & (p.A < 8.8), GOLD)
    p.put(p.box(-1, 1, 3, 5, -11, -8), "5b6284")
    return m


def plate():
    """the round barn-wood stage a crate opens on, laid over the paw circle"""
    m, p = one("StagePlate", .5, (-42, 0, -42), (42, 3, 42))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    a = np.arctan2(p.Z, p.X)
    row = np.floor((p.X + 42) / 6)
    end = np.floor((p.Z + 42 + row % 3 * 9) / 27)
    tone = (row * 7 + end * 5) % 3
    p.put((r < 41) & (p.Y < 1), "6b4028")
    p.put((r < 39) & (p.Y < 2), "b5784a")
    p.paint((r < 39) & (p.Y > 1) & (tone == 1), "a96d42")
    p.paint((r < 39) & (p.Y > 1) & (tone == 2), "c08453")
    p.paint((r < 36) & (p.Y > 1) & ((p.X + 42) % 6 < 1), "8a5633")
    p.paint((r < 36) & (p.Y > 1) & ((p.Z + 42 + row % 3 * 9) % 27 < 1), "8a5633")
    p.paint((r >= 36) & (r < 39) & (p.Y > 1), "7d4c2c")
    bulb = np.floor((a + math.pi) / (math.pi / 20))
    spot = np.abs((a + math.pi) / (math.pi / 20) - bulb - .5) < .17
    p.paint((r >= 36.6) & (r < 38.4) & (p.Y > 1) & spot, "ffe08a")
    p.paint((r > 17.4) & (r < 19) & (p.Y > 1), "f3e3c4")
    return m


def golden():
    m = Model("GoldCrate", .5)
    p = m.part("Mesh", (-10, 0, -10), (10, 15, 10))
    q = np.maximum(p.A, np.abs(p.Z))
    k = (q < 8) & (p.Y < 13) & ((q > 6) | (p.Y < 1))
    p.put(k, "e2551f")
    p.paint(k & (np.floor(p.Y / 3) % 2 == 0), "f0692a")
    e = ((np.minimum(p.A, np.abs(p.Z)) > 6) & (q < 9) & (q > 6)) | ((q < 9) & (q > 6) & ((p.Y < 2) | (p.Y > 11)))
    p.put(e & (p.Y < 13), GOLD)
    p.paint(e & (p.Y < 1), GOLD2)
    corner = (np.minimum(p.A, np.abs(p.Z)) > 7) & (q < 9)
    p.paint(corner & ((p.Y < 3) | (p.Y > 10)) & (p.Y < 13), "fff3b0")
    for s in (0, 1):
        u = p.X if s == 0 else p.Z
        w = np.abs(p.Z) if s == 0 else p.A
        f = (w > 7) & (w < 8)
        p.paint(f & stamp(p, u, p.Y, PAW, 0, 2), "ffe25a", True)
    d = m.part("Lid", (-10, 13, -10), (10, 18, 10), (0, 13, 9))
    q = np.maximum(d.A, np.abs(d.Z))
    d.put((q < 9.5) & (d.Y < 15), GOLD)
    d.paint((q < 7) & (d.Y > 14), "f0692a")
    d.paint(d.Y < 14, GOLD2)
    r = np.sqrt(d.X ** 2 + d.Z ** 2)
    d.put((r < 4) & (d.Y >= 15) & (d.Y < 16), GOLD2)
    d.put((r < 2) & (d.Y >= 16) & (d.Y < 18), "fff3b0")
    return m


# ---- pull-up stations: grip at 7.2 studs, front is -z
GRIP = 7.2
B = .5


def base(p, skirt, trim, floor, mat, tile=None):
    """studded plinth with a skirt, a trim line and a mat"""
    a, b = p.A, np.abs(p.Z)
    p.put((a < 15) & (b < 9) & (p.Y < 1), skirt)
    p.paint((p.Y < 1) & (np.floor((p.X + p.Z + 64) / 2) % 2 == 0), mul(skirt, .84))
    p.put((a < 14) & (b < 8) & (p.Y >= 1) & (p.Y < 2), trim)
    p.paint((a < 13) & (b < 7) & (p.Y >= 1) & (p.Y < 2), floor)
    if tile:
        p.paint((a < 13) & (b < 7) & (p.Y >= 1) & (p.Y < 2) & ((np.floor(p.X / 3) + np.floor(p.Z / 3)) % 2 == 0), tile)
    p.paint((a < 5) & (b < 5) & (p.Y >= 1) & (p.Y < 2), mat)
    p.paint((a < 5) & (b < 5) & ~((a < 4) & (b < 4)) & (p.Y >= 1) & (p.Y < 2), trim)
    p.put((a < 6) & (p.Z < -8) & (p.Z > -10) & (p.Y < 1), trim)
    corner = (np.abs(a - 13) < 1.01) & (np.abs(b - 7) < 1.01)
    p.put(corner & (p.Y >= 2) & (p.Y < 5), skirt)
    p.paint(corner & (p.Y >= 4) & (p.Y < 5), trim)


def bar(p, c1, c2):
    y = GRIP / B
    k = (p.A < 9) & (np.abs(p.Y - y) < .9) & (np.abs(p.Z) < .9)
    p.put(k, c1)
    p.paint(k & (np.floor((p.X + 64) / 1.5) % 2 == 0), c2)


def column(p, x, w, y0, y1, cols, cap, h=3):
    k = (np.abs(p.A - x) < w) & (np.abs(p.Z) < w) & (p.Y >= y0) & (p.Y < y1)
    p.put(k, bands(p.Y - y0, cols, h))
    for a, b in ((y0, y0 + 2), (y1 - 2, y1)):
        p.put((np.abs(p.A - x) < w + 1) & (np.abs(p.Z) < w + 1) & (p.Y >= a) & (p.Y < b), cap)


def station(name, fn, top=40):
    def f():
        m, p = one(name, B, (-16, 0, -11), (16, top, 11))
        fn(p)
        return m
    return f


def t_meadow(p):
    base(p, "8a5a38", "ffe9c0", "4fd824", "e8303f", "43c91c")
    column(p, 10.5, 2, 2, 20, ("c8793f", "b56a35"), "e8303f", 2)
    p.put((p.A < 14) & (np.abs(p.Z) < 3) & (p.Y >= 20) & (p.Y < 23), "e8303f")
    p.paint((p.Y >= 22) & (p.Y < 23), "ffffff")
    roof = (p.Y >= 23) & (p.Y < 31) & (p.A < 14 - (p.Y - 23) * 1.5) & (np.abs(p.Z) < 2)
    p.put(roof, "ffffff")
    p.paint(roof & (p.A < 12.4 - (p.Y - 23) * 1.5), "e8303f")
    r = np.sqrt(p.X ** 2 + ((p.Y - 27) * 1.0) ** 2)
    p.put((r < 3.6) & (p.Z < -1) & (p.Z > -3), GOLD)
    p.put((r < 2.2) & (p.Z < -1) & (p.Z > -3), "ffffff", True)
    p.put(p.box2(11, 15, 2, 6, 4, 8), "f4cc4e")
    p.paint(p.box2(11, 15, 2, 6, 4, 8) & (np.floor(p.X) % 3 == 0), "ddac34")
    bar(p, "ffffff", "e8303f")


def t_savanna(p):
    base(p, "a8512a", GOLD, "f0b45c", "ff7a2a", "e7a54c")
    k = (np.abs(p.A - 10.5) < 2.4) & (np.abs(p.Z) < 2.4) & (p.Y >= 2) & (p.Y < 21)
    p.put(k, bands(p.Y + np.floor(p.X / 2) % 2 * 2, ("ff9a3c", "ff9a3c", "f07a24", "3c2415"), 2))
    p.put((np.abs(p.A - 10.5) < 3.4) & (np.abs(p.Z) < 3.4) & ((p.Y < 4) & (p.Y >= 2) | (p.Y >= 19) & (p.Y < 21)), "8c3f1e")
    p.put((p.A < 15) & (np.abs(p.Z) < 3) & (p.Y >= 21) & (p.Y < 24), "d8622a")
    p.paint((p.Y >= 21) & (p.Y < 24) & (np.floor((p.X + 64) / 2) % 2 == 0) & (np.floor(p.Y) == 22), GOLD)
    r = np.sqrt(p.X ** 2 + (p.Y - 30) ** 2)
    a = np.arctan2(p.Y - 30, p.X)
    sun = (r < 6 + 2.6 * (np.floor((a + math.pi) / (math.pi / 8)) % 2 == 0)) & (np.abs(p.Z) < 1.6) & (p.Y >= 24)
    p.put(sun, "ffb52e")
    p.put((r < 5) & (np.abs(p.Z) < 2.2), "ffe05a")
    for x in (-1.8, 1.8):
        p.paint((np.abs(p.X - x) < .7) & (np.abs(p.Y - 31) < 1), "5a2c12", True)
    p.paint((p.A < 2) & (np.abs(p.Y - 28.4) < .6), "5a2c12", True)
    p.put(p.box2(12, 15, 2, 5, 4, 7), "b04a24")
    p.put(p.box2(12.6, 14.4, 5, 8, 4.6, 6.4), "4fae4a")
    bar(p, "fff0c8", "3c2415")


def t_jungle(p):
    base(p, "4a5a3c", "b8c49a", "8d9a72", "2f9e4a", "7f8c66")
    k = (np.abs(p.A - 10.5) < 2.6) & (np.abs(p.Z) < 2.6) & (p.Y >= 2) & (p.Y < 21)
    p.put(k, np.where(hash3(np.floor(p.X / 3), np.floor(p.Y / 3), np.floor(p.Z / 3), 3) > .5, pack("8f9c75"), pack("7d8b64")))
    p.paint(k & (np.floor(p.Y) % 6 == 0), "5f6d4a")
    p.put((p.A < 15) & (np.abs(p.Z) < 3.6) & (p.Y >= 21) & (p.Y < 25), "a3b086")
    p.paint((p.Y >= 21) & (p.Y < 22) & (p.A < 15), "5f6d4a")
    face = (p.A < 5) & (p.Y >= 25) & (p.Y < 34) & (np.abs(p.Z) < 2.6)
    p.put(face, "8f9c75")
    p.put((p.A < 6) & (p.Y >= 34) & (p.Y < 36) & (np.abs(p.Z) < 3), GOLD)
    p.put((p.A < 2) & (p.Y >= 36) & (p.Y < 39) & (np.abs(p.Z) < 1.4), "ff5fa2")
    front = p.Z < -1.4
    p.paint(face & front & (np.abs(p.A - 2.6) < 1.2) & (np.abs(p.Y - 31) < 1.2), GOLD, True)
    p.paint(face & front & (np.abs(p.A - 2.6) < .6) & (np.abs(p.Y - 31) < .6), "24301e", True)
    p.paint(face & front & (p.A < 3.6) & (p.Y > 26) & (p.Y < 28.6), "24301e", True)
    p.paint(face & front & (p.A < 3.6) & (p.Y > 27.6) & (p.Y < 28.6) & (np.floor(p.X + 32) % 2 == 0), "f4f7e6", True)
    v = hash3(np.floor(p.X / 2), 1, np.floor(p.Z / 2), 6)
    p.put((p.A < 16) & (np.abs(p.Z) < 4.6) & (np.abs(p.Z) > 2.5) & (p.Y < 26) & (p.Y > 24 - v * 11) & (v > .45) & (p.A > 5), "3fcb1c")
    p.put((p.A < 15) & (np.abs(p.Z) < 4) & (p.Y >= 25) & (p.Y < 26) & (p.A > 6), "4fd824")
    bar(p, "e6d28a", "7a4c2e")


def t_snow(p):
    base(p, "3f74b4", "ffffff", "bfe6ff", "4ab8ff", "d8f1ff")
    k = (np.abs(p.A - 10.5) < 2.2) & (np.abs(p.Z) < 2.2) & (p.Y >= 2) & (p.Y < 21)
    p.put(k, bands(p.Y + p.A, ("9fdcff", "c9efff", "7cc8f5"), 2))
    p.put((np.abs(p.A - 10.5) < 3.4) & (np.abs(p.Z) < 3.4) & ((p.Y < 4) & (p.Y >= 2) | (p.Y >= 19) & (p.Y < 21)), "ffffff")
    p.put((p.A < 14) & (np.abs(p.Z) < 3) & (p.Y >= 21) & (p.Y < 24), "4f9be0")
    p.put((p.A < 15) & (np.abs(p.Z) < 4) & (p.Y >= 24) & (p.Y < 26), "ffffff")
    drip = hash3(np.floor(p.X / 2), 0, 0, 7)
    p.put((p.A < 14) & (p.Z < -2) & (p.Z > -4) & (p.Y < 24) & (p.Y > 22.5 - drip * 5), "e9f8ff")
    r = np.sqrt(p.X ** 2 + (p.Y - 32) ** 2)
    a = np.arctan2(p.Y - 32, p.X) + math.pi / 2
    arm = np.zeros(p.v.shape, bool)
    for i in range(6):
        t = i * math.pi / 3
        u, w = p.X * math.sin(t) + (p.Y - 32) * math.cos(t), p.X * math.cos(t) - (p.Y - 32) * math.sin(t)
        arm |= (np.abs(w) < .9) & (u > 0) & (u < 7) | (np.abs(np.abs(w) - (u - 3.6)) < .9) & (np.abs(w) < 2.6) & (u > 3)
    p.put(arm & (np.abs(p.Z) < 1.2) & (p.Y >= 25), "8fe0ff")
    p.put((r < 2) & (np.abs(p.Z) < 1.8), "ffffff")
    for s, h in ((1, 8), (-1, 6)):
        p.put((np.abs(p.X - s * 13) + np.abs(p.Z - 6) < 2.4 - (p.Y - 2) * .2) & (p.Y >= 2) & (p.Y < 2 + h), "8fe0ff")
    bar(p, "ffffff", "2f8bff")


def t_dino(p):
    base(p, "3a2c58", "ff9a3c", "6b5a8c", "ff5a2a", "5d4d7c")
    bend = 1.8 * np.sin(np.clip((p.Y - 2) / 19, 0, 1) * math.pi)
    r = np.sqrt((p.A - 10.5 - bend) ** 2 + p.Z ** 2)
    p.put((r < 2.2) & (p.Y >= 2) & (p.Y < 22), "fff2d6")
    p.paint((r < 2.2) & (np.floor(p.Y) % 5 == 0) & (p.Y >= 2) & (p.Y < 22), "e2cfa8")
    for y in (3, 20):
        for dz in (-1.6, 1.6):
            p.put(p.ell((10.5, y, dz), (2.6, 2, 2)) < 0, "fff2d6")
            p.put(p.ell((-10.5, y, dz), (2.6, 2, 2)) < 0, "fff2d6")
    p.put((p.A < 15) & (np.abs(p.Z) < 2.4) & (p.Y >= 21) & (p.Y < 24), "7d6aa6")
    p.paint((p.A < 15) & (p.Y >= 23) & (p.Y < 24), "9a86c6")
    sk = p.rbox((0, 29, 0), (5.6, 4.6, 4), 1.6)
    p.put(sk, "fff2d6")
    p.put(p.rbox((0, 26, -4), (4, 2.6, 3), 1), "fff2d6")
    p.put((np.abs(p.A - 2.8) < 1.5) & (np.abs(p.Y - 30) < 1.5) & (p.Z < -3) & (p.Z > -5), "2a1d40", True)
    p.paint((np.abs(p.A - 2.8) < .7) & (np.abs(p.Y - 30) < .7) & (p.Z < -2), "ff5a2a", True)
    p.paint((np.abs(p.A - 1.2) < .6) & (np.abs(p.Y - 27) < .6) & (p.Z < -5), "2a1d40", True)
    p.put((p.A < 4) & (np.floor(p.X + 32) % 2 == 0) & (p.Y >= 22) & (p.Y < 24) & (p.Z < -4) & (p.Z > -7), "ffffff")
    for y0, z0 in ((33, 1), (32, 4)):
        p.put(p.cap((0, y0, z0), (0, y0 + 3, z0 + .5), 1.6, .4), "ff9a3c")
    bar(p, "fff2d6", "ff5a2a")


def t_moon(p):
    base(p, "231a48", "7df0ff", "8f98bd", "7a5cff", "7d86ab")
    k = (np.abs(p.A - 10.5) < 2.2) & (np.abs(p.Z) < 2.2) & (p.Y >= 2) & (p.Y < 23)
    p.put(k, "e9ecff")
    p.paint(k & (np.floor((p.Y - 2) / 3) % 3 == 1), "7a5cff")
    p.paint(k & (np.abs(p.A - 10.5) < .8) & (p.Y > 4) & (p.Y < 20), "7df0ff", True)
    p.put((np.abs(p.A - 10.5) < 3.4) & (np.abs(p.Z) < 3.4) & (p.Y < 4) & (p.Y >= 2), "3a2f78")
    p.put((p.A < 15) & (np.abs(p.Z) < 3) & (p.Y >= 21) & (p.Y < 24), "3a2f78")
    p.paint((p.A < 15) & (p.Y >= 22) & (p.Y < 23) & (np.floor((p.X + 64) / 3) % 2 == 0), "7df0ff", True)
    r = np.sqrt(p.X ** 2 + (p.Y - 31) ** 2)
    q = np.sqrt((p.X - 3) ** 2 + (p.Y - 32.4) ** 2)
    p.put((r < 7) & (q > 5.4) & (np.abs(p.Z) < 1.8), GOLD)
    p.paint((r < 7) & (r > 5.8), "ffe47a")
    s = np.abs(p.X - 4) + np.abs(p.Y - 33)
    p.put((s < 2.6) & (np.abs(p.Z) < 1.2), "ffffff", True)
    for x in (-10.5, 10.5):
        p.put(p.ell((x, 26, 0), (2.4, 2.4, 2.4)), "7df0ff")
    bar(p, "ffffff", "7a5cff")


ALL = dict(
    PowerMagnet=magnet, PowerPurse=purse, PowerHelmet=helmet, PowerBalloon=lift,
    LuckyChest=coffer("LuckyChest", "2fae4a", GOLD, "ffffff"),
    RollMeadow=bale, RollSavanna=weed, RollJungle=wheel, RollSnow=snowball, RollDino=egg, RollMoon=meteor,
    MileSign=mile, RecordFlag=pennant, Trolley=trolley, StagePlate=plate, GoldCrate=golden,
    Bar1=station("Bar1", t_meadow), Bar2=station("Bar2", t_savanna), Bar3=station("Bar3", t_jungle),
    Bar4=station("Bar4", t_snow), Bar5=station("Bar5", t_dino), Bar6=station("Bar6", t_moon),
)
