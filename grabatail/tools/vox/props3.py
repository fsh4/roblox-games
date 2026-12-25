"""The lobby: shops, world tunnels, boards, crates, leaf drapes."""
import math

import numpy as np

from props1 import BARK, BARK2, base, one
from props2 import CREAM, LIME, NAVY, PINK, WOOD, WOOD2, WOOD3
from vox import Model, hash3, mix, mul, pack, rgb

STONE = ("7f86a3", "8f96b2", "a2a9c2")


def bond(p, w, h, cols, seed=1, axis="X"):
    """running bond colours for bricks w wide and h high"""
    row = np.floor(p.Y / h)
    a = p.X if axis == "X" else p.Z
    k = hash3(np.floor((a + row % 2 * w / 2) / w), row, 0, seed)
    n = len(cols)
    out = np.full(p.v.shape, pack(cols[0]), np.int32)
    for i in range(1, n):
        out = np.where(k > i / n, pack(cols[i]), out)
    return out


def planks(p, w, cols, axis="X", seed=1):
    a = dict(X=p.X, Y=p.Y, Z=p.Z)[axis]
    k = np.floor(a / w).astype(int) % len(cols)
    return np.array([pack(c) for c in cols], np.int32)[k]


PAW = ("...XX.XX...", "...XX.XX...", "XX.XX.XX.XX", "XX.......XX", "XX.XXXXX.XX", "..XXXXXXX..", ".XXXXXXXXX.", ".XXXXXXXXX.", "..XXX.XXX..")


def stamp(p, u, v, rows, cx, y0, ch="X", k=1):
    """picture made of letters: u runs right, v up, y0 is the bottom row, k bricks per letter"""
    w, h = len(rows[0]), len(rows)
    a = np.floor((u - cx) / k + w / 2).astype(int)
    b = h - 1 - np.floor((v - y0) / k).astype(int)
    grid = np.array([[c == ch for c in r] for r in rows])
    ok = (a >= 0) & (a < w) & (b >= 0) & (b < h)
    return ok & grid[np.clip(b, 0, h - 1), np.clip(a, 0, w - 1)]


def ring():
    """round button on the ground in front of a shop"""
    m, p = one("Ring", .5, (-13, 0, -13), (13, 1, 13))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put(r < 13, "e8eef9")
    p.paint(r < 11.6, "2fb7e6")
    p.paint(r < 10, "6fe0ff")
    p.paint(r < 5, "b6f3ff")
    return m


def portal(name, cols, glow, crest):
    """tunnel mouth in the cliff: thick brick frame, stepped arch, bright inside"""
    def f():
        m, p = one(name, .8, (-17, 0, -5), (17, 34, 6))
        a, b, c = cols
        arch = np.where(p.A < 9, 20 - np.maximum(p.A - 4, 0) * .8, 0)
        hole = (p.A < 9) & (p.Y < np.floor(arch))
        out = np.where(p.A < 15, 25 - np.maximum(p.A - 7, 0) * .6, 0)
        k = (p.A < 15) & (p.Y < np.floor(out)) & (p.Z > -2) & (p.Z < 5)
        p.put(k, bond(p, 5, 3, (a, b, mix(a, b, .5)), 4))
        rim = k & (p.A < 11) & (p.Y < np.floor(arch) + 2) & (p.Z < 0)
        p.put(rim, c)
        p.put(rim & (p.Z > -3) & (p.Z < -1), c)
        p.cut(hole & (p.Z < 3))
        # inside: rings that get brighter to the middle
        r = np.sqrt((p.X / 9) ** 2 + ((p.Y - 9) / 11) ** 2)
        q = np.floor(r * 4) / 4
        cs = [mix("ffffff", glow, .25), mix("ffffff", glow, .6), glow, mul(glow, .78), mul(glow, .6)]
        col = np.array([pack(x) for x in cs], np.int32)[np.clip((q * 4).astype(int), 0, 4)]
        p.put(hole & (p.Z > 2) & (p.Z < 3), col, True)
        for s in (1, -1):
            p.put(p.box(min(s * 11, s * 16), max(s * 11, s * 16), 0, 3, -4, 5), c)
            p.put(p.box(min(s * 11, s * 16), max(s * 11, s * 16), 14, 16, -3, 5), c)
        p.put(p.box(-9, 9, 0, 1, -4, 3), c)
        crest(p)
        return m
    return f


def c_sun(p):
    p.put((np.sqrt(p.X ** 2 + (p.Y - 28) ** 2) < 4) & (np.abs(p.Z) < 2), "ffcf3a")
    for i in range(8):
        a = i * math.pi / 4
        p.put(p.cap((math.cos(a) * 4.6, 28 + math.sin(a) * 4.6, 0), (math.cos(a) * 5.4, 28 + math.sin(a) * 5.4, 0), .8), "ff8a1f")
    p.paint((np.sqrt(p.X ** 2 + (p.Y - 28) ** 2) < 2.2) & (np.abs(p.Z) < 2), "fff0a0")


def c_leaf(p):
    for x, y, a in ((-6, 25.5, .7), (6, 25.5, -.7), (0, 28, 0)):
        d = p.cap((x, y - 2, 0), (x + math.sin(a) * -5, y + 4, 0), 2.2, .7)
        p.put(d, "46b95c")
        p.paint((np.abs(p.X - (x + math.sin(a) * -5 * (p.Y - y + 2) / 6)) < .6) & (d < 0), "7fe07a")
    for x in (-12, 12):
        k = (np.abs(p.X - x) < 1.6) & (p.Y > 8 + 2 * np.sin(p.X * 2)) & (p.Y < 23) & (p.Z > -4) & (p.Z < -2)
        p.put(k & (np.floor(p.X) % 2 == 0), "3fb457")


def c_ice(p):
    for x, h, r in ((0, 8, 2.4), (-4, 5.5, 1.9), (4, 6, 1.9), (-8, 4, 1.6), (8, 3.6, 1.6)):
        p.put((np.abs(p.X - x) + np.abs(p.Z) < np.maximum(r * (1 - (p.Y - 24) / h) + .6, 0)) & (p.Y > 22) & (p.Y < 24 + h), "c9f1ff")
        p.paint((p.X < x) & (np.abs(p.X - x) < r) & (p.Y > 24), "8fdcff")
    p.put((p.A < 15) & (p.Z < -2) & (p.Z > -3) & (p.Y < 25 - np.maximum(p.A - 7, 0) * .6) & (p.Y > 22 - np.maximum(p.A - 7, 0) * .6 - np.abs(np.sin(p.X * .9)) * 2.6), "ffffff")


def c_skull(p):
    p.put(p.rbox((0, 28.4, 0), (4.6, 3.6, 2.6), 1.6), "fff1d8")
    p.put(p.box(-3, 3, 23, 26, -3, 1.4), "fff1d8")
    p.cut(p.box2(1, 3, 27, 29, -4, -1.6))
    p.put(p.box2(1, 3, 27, 29, -1.6, -.6), "3a2f44", True)
    p.cut(p.box(-3, 3, 24, 25, -4, -2) & (np.floor(p.X) % 2 == 0))
    for s in (1, -1):
        p.put(p.chain([(s * 4, 29, 0), (s * 7.4, 30, 0), (s * 8.6, 33, 0)], (1.3, 1, .5)), "ffe2b0")


def c_moon(p):
    r = np.sqrt(p.X ** 2 + (p.Y - 28.4) ** 2)
    p.put((r < 4.8) & (np.abs(p.Z) < 2), "ffe14a")
    p.cut((np.sqrt((p.X - 2.2) ** 2 + (p.Y - 29.6) ** 2) < 3.6) & (np.abs(p.Z) < 3) & (p.Y > 24.9))
    for x, y in ((-10, 24.4), (10, 24.4)):
        p.put(((np.abs(p.X - x) + np.abs(p.Y - y)) < 1.8) & (np.abs(p.Z) < 1), "bfe6ff", True)


def shut():
    """boards and a padlock across a tunnel that is still closed"""
    m, p = one("Shut", .8, (-11, 0, -3), (11, 20, 2))
    for y, t in ((3, .12), (8.6, -.1), (14, .08)):
        k = (np.abs(p.Y - y - p.X * t) < 1.6) & (p.A < 10) & (p.Z > -1) & (p.Z < 1)
        p.put(k, WOOD)
        p.paint(k & (np.abs(p.Y - y - p.X * t) > .9), WOOD2)
        p.put(k & (p.A > 8) & (p.A < 9) & (np.abs(p.Y - y - p.X * t) < .6), "5b6180")
    p.put((np.abs(p.X) < 3) & (p.Y > 5) & (p.Y < 10) & (p.Z > -3) & (p.Z < -1), "ffc928")
    r = np.sqrt(p.X ** 2 + (p.Y - 10) ** 2)
    p.put((r < 2.9) & (r > 1.6) & (p.Y > 10) & (p.Z > -3) & (p.Z < -1), "c9d2e6")
    p.paint((np.abs(p.X) < .9) & (p.Y > 6) & (p.Y < 8.6) & (p.Z < -2), NAVY, True)
    return m


def ledger(name, c1, crest):
    """two-sided leaderboard: navy panel in a coloured frame on two stone feet"""
    def f():
        m, p = one(name, .8, (-15, 0, -4), (15, 36, 4))
        for s in (1, -1):
            p.put(p.box(min(s * 9, s * 12), max(s * 9, s * 12), 0, 8, -2, 2), WOOD3)
            p.put(p.box(min(s * 8, s * 13), max(s * 8, s * 13), 0, 2, -4, 4), STONE[1])
        p.put(p.box(-14, 14, 6, 29, -2, 2), c1)
        p.paint((p.Y > 6) & (p.Y < 29) & ((np.floor((p.X + p.Y) / 3) % 2) == 0) & (p.A < 14), mul(c1, .9))
        p.cut(p.box(-12, 12, 8, 26, -3, -1) | p.box(-12, 12, 8, 26, 1, 3))
        p.put(p.box(-12, 12, 8, 26, -1, 1), NAVY, True)
        for x, y in ((-13, 7), (13, 7), (-13, 28), (13, 28)):
            p.put(p.box(x - 1, x + 1, y - 1, y + 1, -3, 3), "ffffff")
        crest(p)
        return m
    return f


def l_cup(p):
    p.put((p.A < 5) & (p.Y > 29) & (p.Y < 30) & (np.abs(p.Z) < 2), "e89c12")
    p.put((p.A < 2) & (p.Y > 30) & (p.Y < 31) & (np.abs(p.Z) < 1), "e89c12")
    w = np.interp(p.Y, [31, 32, 35], [2, 3.6, 4])
    p.put((p.A < w) & (p.Y > 31) & (p.Y < 35) & (np.abs(p.Z) < 2), "ffc928")
    p.put((p.A > 4) & (p.A < 6) & (p.Y > 32) & (p.Y < 35) & (np.abs(p.Z) < 1) & ~((p.A < 5) & (p.Y > 33) & (p.Y < 34)), "ffc928")


def l_clover(p):
    for x, y in ((-2.2, 33.6), (2.2, 33.6), (-2.2, 30.8), (2.2, 30.8)):
        p.put((np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2) < 2.3) & (np.abs(p.Z) < 1.1), "6fe04a")
    p.put((p.A < 1) & (p.Y > 28.9) & (p.Y < 33) & (np.abs(p.Z) < 1.1), "3fb431")


def l_coin(p):
    r = np.sqrt(p.X ** 2 + (p.Y - 32) ** 2)
    p.put((r < 3.9) & (np.abs(p.Z) < 1.4) & (p.Y > 29), "ffc928", True)
    p.paint((r > 2.8) & (p.Y > 29) & (p.A < 5), "e89c12", True)


def podium():
    m, p = one("Podium", .8, (-17, 0, -17), (17, 12, 17))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    a = np.floor(np.arctan2(p.Z, p.X) / (math.pi / 12)) % 2
    p.put((r < 16) & (p.Y < 1), "e6ecf8")
    p.put((r < 13) & (p.Y < 3), np.where(a == 0, pack("ff5fa2"), pack("ffffff")))
    p.put((r < 11) & (p.Y < 5), "ffcf4a")
    p.paint((r < 11) & (r > 9.6) & (p.Y > 4), "e8a21c")
    p.paint((r < 5) & (p.Y > 4), "ffe99a")
    for i in range(8):
        t = i * math.pi / 4 + math.pi / 8
        x, z = round(math.cos(t) * 14.5), round(math.sin(t) * 14.5)
        p.put(p.box(x - 1, x + 1, 1, 8, z - 1, z + 1), "ffcf4a")
        p.put(p.box(x - 1, x + 1, 8, 9, z - 1, z + 1), "ff5fa2")
    return m


def crate():
    """travel crate for a caught animal; the lid is its own mesh"""
    m = Model("Crate", .5)
    p = m.part("Mesh", (-9, 0, -9), (9, 15, 9))
    q = np.maximum(p.A, np.abs(p.Z))
    k = (q < 8) & (p.Y < 13) & ((q > 6) | (p.Y < 1))
    p.put(k, WOOD)
    p.paint(k & (np.floor(p.Y / 3) % 2 == 0), WOOD2)
    e = ((np.minimum(p.A, np.abs(p.Z)) > 6) & (q < 9) & (q > 6)) | ((q < 9) & (q > 6) & ((p.Y < 2) | (p.Y > 11)))
    p.put(e & (p.Y < 13), "ffb52e")
    p.paint(e & (p.Y < 1), "e8911c")
    for s in (0, 1):
        u = p.X if s == 0 else p.Z
        w = np.abs(p.Z) if s == 0 else p.A
        f = (w > 7) & (w < 8)
        p.paint(f & stamp(p, u, p.Y, PAW, 0, 2), CREAM, True)
    d = m.part("Lid", (-10, 13, -10), (10, 17, 10), (0, 13, 9))
    q = np.maximum(d.A, np.abs(d.Z))
    d.put((q < 9.5) & (d.Y < 15), "ffb52e")
    d.paint((q < 7) & (d.Y > 14), WOOD)
    d.paint((q < 7) & (d.Y > 14) & (np.floor(d.X / 2) % 2 == 0), WOOD2)
    d.paint((d.Y < 14), "e8911c")
    return m


def drape(name, w, seed):
    """blocks of grass that hang over a cliff edge; the top is y=0, the wall is behind (+z)"""
    def f():
        m, p = one(name, 1.0, (-w, -12, -4), (w, 2, 2))
        k = np.floor((p.X + 64) / 4)
        n, n2 = hash3(k, 0, 0, seed), hash3(k, 3, 0, seed)
        low = -4 - 2 * np.floor(n * 4)
        p.put((p.Y < 1) & (p.Y > low) & (p.Z > -1) & (p.Z < 1), "38bf18")
        p.put((p.Y < 1) & (p.Y > low / 2 - 1) & (p.Z > -2) & (p.Z < 1) & (n2 > .3), "3fcb1c")
        p.put((p.Y < 1) & (p.Y > low / 4 - 1) & (p.Z > -3) & (p.Z < 1) & (n2 > .66), "4fd824")
        p.paint(p.Y > 0, "4fd824")
        return m
    return f


def lantern():
    """tall lamp with a hanging lantern"""
    m, p = one("Lantern", .5, (-5, 0, -9), (5, 30, 5))
    p.put(p.box(-3, 3, 0, 2, -3, 3), STONE[1])
    p.put(p.box(-2, 2, 2, 3, -2, 2), STONE[2])
    p.put(p.box(-1, 1, 3, 26, -1, 1), WOOD3)
    p.paint((np.floor(p.Y / 4) % 2 == 0) & (p.Y > 3), "7a4c2e")
    p.put(p.box(-1, 1, 26, 28, -7, 2), WOOD3)
    p.put(p.box(-1, 1, 24, 26, -3, -1), WOOD3)
    p.put(p.box(-.5, .5, 25, 26, -6, -5), NAVY)
    p.put(p.box(-2, 2, 24, 25, -8, -3), "e9702e")
    p.put(p.box(-2, 2, 20, 24, -8, -4), "ffe99a", True)
    p.paint(p.box(-2, 2, 20, 24, -8, -4) & (p.A > 1) & ((p.Z < -7) | (p.Z > -5)), "e9702e")
    p.put(p.box(-2, 2, 19, 20, -8, -4), "e9702e")
    return m


def signpost():
    """arrow post: road one way, pens the other"""
    m, p = one("Signpost", .6, (-12, 0, -3), (12, 26, 3))
    p.put(p.box(-1, 1, 0, 24, -1, 1), WOOD3)
    p.put(p.box(-2, 2, 0, 2, -2, 2), STONE[1])
    for y, s, c in ((16, 1, "8ee53f"), (9, -1, "ffcf4a")):
        x = p.X * s
        k = (x > -8) & (x < 9 - np.abs(p.Y - y - 2.5) * .9) & (p.Y > y) & (p.Y < y + 5) & (p.Z > -2) & (p.Z < -1)
        p.put(k, c)
        p.paint(k & ((p.Y < y + 1) | (p.Y > y + 4)), mul(c, .84))
    p.put(p.box(-2, 2, 24, 25, -2, 2), "ff5fa2")
    return m


ALL = dict(
    Ring=ring,
    PortalSavanna=portal("PortalSavanna", ("e39a4c", "d18438", "a8512a"), "ffb52e", c_sun), PortalJungle=portal("PortalJungle", ("7d8b6a", "6b7a59", "2f8a45"), "3fe08a", c_leaf),
    PortalSnow=portal("PortalSnow", ("a9d9f2", "8cc6e8", "4f86c4"), "6fd8ff", c_ice), PortalDino=portal("PortalDino", ("6b5a8c", "5a4a78", "ff7a1a"), "c07bff", c_skull),
    PortalMoon=portal("PortalMoon", ("7d85a3", "6a7291", "2b2350"), "7a5cff", c_moon), Shut=shut,
    LedgerBest=ledger("LedgerBest", "ff8a3c", l_cup), LedgerLuck=ledger("LedgerLuck", "3fc04a", l_clover), LedgerPen=ledger("LedgerPen", "4d9bff", l_coin),
    Podium=podium, Crate=crate, DrapeA=drape("DrapeA", 8, 1), DrapeB=drape("DrapeB", 6, 5), DrapeC=drape("DrapeC", 10, 9), Lantern=lantern, Signpost=signpost,
)
