"""Scenery for the six worlds. Every prop stands on y=0 at the origin; brick size varies with how big it is."""
import math

import numpy as np

from vox import Model, hash3, mix, mul, pack, rgb, smin

BARK, BARK2 = "8a5a38", "6f4529"


def one(name, brick, lo, hi):
    m = Model(name, brick)
    return m, m.part("Mesh", lo, hi)


def blob(p, blobs, cols, seed=1, sc=2):
    """leafy clumps: colour by height inside the clump, with small patches"""
    d = None
    for c, r in blobs:
        e = p.ell(c, r if isinstance(r, tuple) else (r, r * .86, r))
        d = e if d is None else np.minimum(d, e)
    y0 = min(c[1] - (r[1] if isinstance(r, tuple) else r) for c, r in blobs)
    y1 = max(c[1] + (r[1] if isinstance(r, tuple) else r) for c, r in blobs)
    t = (p.Y - y0) / (y1 - y0) + (hash3(np.floor(p.X / sc), np.floor(p.Y / sc), np.floor(p.Z / sc), seed) - .5) * .3
    c = np.select([t < .36, t < .72], [pack(cols[0]), pack(cols[1])], pack(cols[2]))
    p.put(d, c)


def clump(p, c, r, cols, seed=0):
    """one leaf ball with its own light: dark below, bright on top"""
    r = r if isinstance(r, tuple) else (r, r * .84, r)
    d = p.ell(c, r)
    n = hash3(np.floor(p.X / 2), np.floor(p.Y / 2), np.floor(p.Z / 2), seed)
    t = (p.Y - c[1]) / r[1] + (n - .5) * .34
    col = np.select([t < -.42, t < .12, t < .6], [pack(cols[0]), pack(cols[1]), pack(cols[2])], pack(cols[3]))
    p.put(d + (n > .9) * .8, col)


def base(p, r, cols=("36ba17", "4fd824"), tufts=7, seed=1):
    """mossy disc under a prop, one brick high, with a few grass tufts"""
    q = np.sqrt(p.X ** 2 + p.Z ** 2) + np.sin(np.arctan2(p.Z, p.X) * 5 + seed) * .7
    p.put((q < r) & (p.Y < 1), cols[0])
    p.paint((q < r - 1.6) & (p.Y < 1), cols[1])
    g = np.random.RandomState(seed)
    for _ in range(tufts):
        a, k = g.uniform(0, 6.28), g.uniform(r * .55, r - 1.4)
        x, z = int(math.cos(a) * k), int(math.sin(a) * k)
        p.put(p.box(x, x + 1, 1, 2 + g.randint(0, 2), z, z + 1) & (p.v == 0), cols[1], True)


def trunk(p, h, r0, r1, cols, seed=1, lean=0):
    """round tapered trunk with a wide flare at the foot, bark rows and five roots"""
    q = np.sqrt((p.X - lean * p.Y / h) ** 2 + p.Z ** 2)
    an = np.arctan2(p.Z, p.X)
    foot = np.clip(1 - p.Y / (r0 * 2.2), 0, 1) ** 2
    rad = r0 + (r1 - r0) * np.clip(p.Y / h, 0, 1) + foot * r0 * (.55 + .4 * np.cos(an * 5 + seed))
    k = (q < rad) & (p.Y < h) & (p.Y > 0)
    p.put(k, cols[0])
    row = np.floor(p.Y / 2)
    v = hash3(np.floor(an * 2.4 + row * .5), row, 0, seed)
    p.paint(k & (row % 2 == 0), cols[1])
    p.paint(k & (v > .8), cols[2])


def tree(name, cols, seed=1, h=11, spread=1.0):
    cols = cols if len(cols) == 4 else (mul(cols[0], .78),) + tuple(cols)

    def f():
        m, p = one(name, .85, (-16, 0, -16), (16, 38, 16))
        base(p, 7.4, seed=seed)
        r = np.random.RandomState(seed)
        s = spread
        trunk(p, h + 5, 2.5, 1.7, (BARK, BARK2, "9a6842"), seed, .6)
        turn = r.uniform(0, 6.28)
        for i in range(5):
            a = turn + i * 2 * math.pi / 5 + r.uniform(-.16, .16)
            q = r.uniform(4.8, 5.9)
            y = h + (5.6 if i % 2 else 3.8) + r.uniform(-.4, .4)
            if i % 2 == 0:
                p.put(p.cap((0, h - 2.4, 0), (math.cos(a) * 5 * s, y - 1, math.sin(a) * 5 * s), 1.05, .9), BARK2)
            clump(p, (math.cos(a) * 7.4 * s, y, math.sin(a) * 7.4 * s), (q, q * .84, q), cols, seed + i)
        clump(p, (0, h + 9.4, 0), (7.6 * s, 6.4, 7.6 * s), cols, seed + 7)
        clump(p, (r.uniform(-2, 2), h + 15.4, r.uniform(-2, 2)), (5.0 * s, 4.4, 5.0 * s), cols, seed + 9)
        return m
    return f


def pine(name, cols, snow=None):
    def f():
        m, p = one(name, .9, (-11, 0, -11), (11, 40, 11))
        base(p, 5.6, ("dbe8f5", "f6fbff") if snow else ("4f9c46", "66b451"), 0 if snow else 5, 3)
        trunk(p, 30, 1.7, .8, (BARK, BARK2, "9a6842"), 2)
        q = np.sqrt(p.X ** 2 + p.Z ** 2)
        an = np.arctan2(p.Z, p.X)
        dark = mul(cols[0], .74)
        for i, (y, r, h) in enumerate(((6, 9, 7), (12, 7.6, 7), (18, 6, 7), (24, 4.4, 6), (29.5, 2.8, 6))):
            t = (p.Y - y) / h
            edge = r * (1 - np.clip(t, 0, 1) ** .8 * .86) + np.where(np.sin(an * 9 + i * 1.7) > 0, .7, -.5) * (1 - t)
            k = (t > 0) & (t < 1) & (q < edge) & ((t > .16) | (q > r * .34))
            p.put(k, cols[1])
            p.paint(k & (t < .3), cols[0])
            p.paint(k & (t < .16), dark)
            if snow:
                p.paint(k & (t > .3) & (q > edge - 1.8), snow)
                p.paint(k & (t > .72), snow)
        return m
    return f


def rock(name, cols, w=6, h=6, seed=1, brick=.8, cap=None, flat=False):
    def f():
        m, p = one(name, brick, (-w - 3, 0, -w - 3), (w + 3, h * 2, w + 3))
        r = np.random.RandomState(seed)
        d = p.ell((0, h * .3, 0), (w, h, w * .8))
        for i in range(3):
            a = r.uniform(0, 6.28)
            d = np.minimum(d, p.ell((math.cos(a) * w * .6, h * .2, math.sin(a) * w * .5), (w * .5, h * r.uniform(.4, .75), w * .5)))
        cell = hash3(np.floor((p.X + p.Y * .3) / 3), np.floor(p.Y / 3), np.floor(p.Z / 3), seed)
        c = np.select([cell < .34, cell < .67], [pack(cols[0]), pack(cols[1])], pack(cols[2]))
        p.put(d, c)
        p.shade(lo=.88, hi=1.08, steps=3)
        if cap:
            top = p.solid() & ~np.roll(p.solid(), -1, 1)
            p.paint(top & (p.Y > h * .45), cap)
        return m
    return f


def bush(name, cols, berries=None, seed=2):
    def f():
        m, p = one(name, .7, (-8, 0, -7), (8, 10, 7))
        blob(p, [((0, 2.6, 0), 4.6), ((3.6, 1.8, .8), 3.2), ((-3.6, 1.8, -.6), 3.3)], cols, seed)
        if berries:
            h = hash3(p.X, p.Y, p.Z, 5)
            p.skin(h > .93, berries, True)
        return m
    return f


def flowers(name, cols, leaf="4fae3a", seed=3, n=11):
    def f():
        m, p = one(name, .5, (-8, 0, -8), (8, 9, 8))
        r = np.random.RandomState(seed)
        for i in range(n):
            x, z = int(r.randint(-6, 6)), int(r.randint(-6, 6))
            h = int(r.randint(2, 5))
            p.put(p.box(x, x + 1, 0, h, z, z + 1), leaf, True)
            if i % 2:
                p.put(p.box(x - 1, x + 2, 0, 1, z, z + 1), leaf, True)
            c = cols[i % len(cols)]
            p.put(p.box(x - 1, x + 2, h, h + 1, z, z + 1) | p.box(x, x + 1, h, h + 1, z - 1, z + 2), c, True)
            p.put(p.box(x, x + 1, h + 1, h + 2, z, z + 1), "ffd84a" if c != "ffd84a" else "ffffff", True)
        return m
    return f


def fence():
    m, p = one("Fence", .5, (-13, 0, -2), (13, 11, 2))
    W, W2 = "f4ead7", "dccdb2"
    for x in (-11, 0, 11):
        p.put(p.box(x - 1.01, x + 1.01, 0, 9, -1, 1), W)
        p.put(p.box(x - .01 if x < 11 else x - 1.01, x + 1.01, 9, 10, -1, 1), W2)
    p.put(p.box(-12, 12, 2, 4, -1, 0), W2)
    p.put(p.box(-12, 12, 6, 8, -1, 0), W2)
    return m


def hay():
    m, p = one("Hay", .6, (-6, 0, -5), (6, 9, 5))
    A, B, C = "f2c84b", "ddac34", "c8623a"
    r = np.sqrt((p.Y - 4) ** 2 + p.Z ** 2)
    p.put((r < 4.2) & (p.A < 5), A)
    p.paint((np.floor(r) % 2 == 0), B)
    p.paint(((p.A > 2) & (p.A < 3)) & (r > 3), C)
    return m


def barn():
    m, p = one("Barn", 1.0, (-15, 0, -13), (15, 28, 13))
    R, R2, W, RF, RF2 = "d8433a", "bf352e", "fff4e4", "5b4a58", "4a3b48"
    p.put(p.box(-12, 12, 0, 14, -10, 10), R)
    p.paint(np.floor(p.X / 2) % 2 == 0, R2)
    for y in range(14, 25):
        w = 13 - max(0, (y - 14)) * .7 if y < 19 else 9.5 - (y - 19) * 1.75
        p.put(p.box(-w, w, y, y + 1, -10, 10), R if y % 2 else R2)
        p.put(p.box2(w - 1.5, w + 1.2, y, y + 1.6, -12, 12), RF if y % 2 else RF2)
    p.put(p.box(-2, 2, 24, 26, -12, 12), RF)
    for z in (-10.5, 10.5):
        s = (np.abs(p.Z - z) < .6)
        p.put(p.box2(0, 5, 0, 10, -20, 20) & s, W)
        p.put(p.box2(0, 4, 0, 9, -20, 20) & s, R2)
        p.put(p.box2(0, 4, 0, 9, -20, 20) & s & (np.abs(p.A - p.Y * .45) < .7), W)
        p.put(p.box2(0, 3, 15, 20, -20, 20) & s, W)
        p.put(p.box2(0, 2, 16, 19, -20, 20) & s, "4a3340")
    p.put(p.box2(11, 13, 0, 14, -11, -9) | p.box2(11, 13, 0, 14, 9, 11), W)
    return m


def windmill():
    m = Model("Windmill", 1.0)
    p = m.part("Mesh", (-9, 0, -9), (9, 36, 9))
    W, W2, B, BR = "fdf3df", "ecdcc0", "4d7fd0", "8a5a38"
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    k = 6.6 - p.Y * .09
    p.put((r < k) & (p.Y < 25), W)
    p.paint((np.floor(p.Y / 2) + np.floor(np.arctan2(p.Z, p.X) * 3)) % 4 == 0, W2)
    p.put((r < 6.4 - (p.Y - 25) * .72) & (p.Y >= 25) & (p.Y < 33), B)
    p.paint((p.Y >= 25) & (np.floor(p.Y) % 2 == 0), mul(B, .87))
    p.put((r < 7.4) & (p.Y > 7) & (p.Y < 8), BR)
    p.put(p.box(-2, 2, 0, 6, -8, -5), BR)
    p.put(p.box(-1, 1, 14, 17, -7, -4), "5a3d56")
    p.put(p.box(-1, 1, 23, 25, -8, -4), BR)
    s = m.part("Sails", (-17, 7, -11), (17, 41, -7), (0, 24, -8))
    for a in range(4):
        t = math.radians(45 + 90 * a)
        u = s.X * math.cos(t) + (s.Y - 24) * math.sin(t)
        v = -s.X * math.sin(t) + (s.Y - 24) * math.cos(t)
        z = (s.Z > -9) & (s.Z < -8)
        s.put((u > 0) & (u < 15.5) & (np.abs(v) < .9) & z, BR)
        s.put((u > 4) & (u < 15.5) & (v > .9) & (v < 4.6) & z, "ffffff")
        s.paint((u > 4) & (u < 15.5) & (v > .9) & (np.floor(u / 2) % 3 == 0) & z, "ff7a6b")
    s.put(s.ell((0, 24, -8.6), (1.8, 1.8, 1.8)), "ffcf4a")
    return m


def mushroom():
    m, p = one("Mushroom", .6, (-6, 0, -6), (6, 12, 6))
    p.put(p.cap((0, 0, 0), (0, 6, 0), 1.9, 1.5), "fff0da")
    p.put(np.maximum(p.ell((0, 5.6, 0), (5.2, 4.8, 5.2)), 5.4 - p.Y), "ff4d4d")
    h = hash3(np.floor(p.X / 2), np.floor(p.Y / 2), np.floor(p.Z / 2), 8)
    p.skin((h > .76) & (p.Y > 6), "ffffff")
    return m


def acacia():
    m, p = one("Acacia", 1.0, (-18, 0, -14), (18, 30, 14))
    p.put(p.chain([(0, 0, 0), (1, 8, 0), (-1, 14, 0)], (2.0, 1.4, 1.2)), BARK)
    p.put(p.chain([(0, 9, 0), (8, 18, 2)], (1.1, .9)), BARK2)
    p.put(p.chain([(-1, 12, 0), (-8, 20, -2)], (1.1, .9)), BARK)
    blob(p, [((8, 19.5, 2), (8, 2.6, 7)), ((-8, 22, -2), (8.6, 2.8, 7.4)), ((0, 25, 0), (7, 2.2, 6))], ("8a9c33", "a3b53d", "b9c94c"), 4)
    return m


def baobab():
    m, p = one("Baobab", 1.4, (-16, 0, -14), (16, 34, 14))
    T, T2 = "b78a66", "a0744f"
    p.put(p.chain([(0, 0, 0), (0, 8, 0), (0, 18, 0)], (6.4, 5.6, 4.2)), T)
    for a in range(6):
        t = a * 1.05
        p.put(p.chain([(0, 16, 0), (math.cos(t) * 6, 21, math.sin(t) * 5), (math.cos(t) * 10, 25, math.sin(t) * 8)], (2.4, 1.5, 1.0)), T)
        blob(p, [((math.cos(t) * 10, 26, math.sin(t) * 8), (4.4, 2.4, 4.0))], ("7d9a34", "93b23f", "a9c64d"), a)
    p.paint((np.floor(np.arctan2(p.Z, p.X) * 5) % 2 == 0) & (p.Y < 20) & (p.v == pack(T)), T2)
    return m


def termite():
    m, p = one("Termite", .8, (-6, 0, -6), (6, 17, 6))
    p.put(p.chain([(0, 0, 0), (0, 8, 0), (.6, 13, 0)], (4.4, 2.8, 1.0)), "c26a3c")
    p.put(p.chain([(-2.6, 0, 1), (-3, 7, 1)], (2.4, .9)), "b05c33")
    p.speckle(.08, 2, 4)
    return m


def hut():
    m, p = one("Hut", .9, (-10, 0, -10), (10, 20, 10))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((r < 7) & (p.Y < 8), "e0a468")
    p.paint((p.Y > 3) & (p.Y < 5) & (np.floor(np.arctan2(p.Z, p.X) * 6) % 2 == 0), "c8553a")
    p.put((r < 9.6 - (p.Y - 7) * .82) & (p.Y >= 7) & (p.Y < 18), "e9c46a")
    p.paint((p.Y >= 7) & (np.floor(p.Y) % 3 == 0), "d1a94f")
    p.put(p.box(-2, 2, 0, 6, -8, -5), "5a3826")
    return m


def drygrass():
    m, p = one("DryGrass", .5, (-7, 0, -7), (7, 9, 7))
    r = np.random.RandomState(2)
    for i in range(22):
        x, z = r.uniform(-5, 5), r.uniform(-5, 5)
        p.put(p.cap((x * .7, 0, z * .7), (x, r.uniform(3, 7.5), z), .6, .45), ("f6d778", "e2b850", "cfa040")[i % 3], True)
    return m


def cactus():
    m, p = one("Cactus", .7, (-8, 0, -4), (8, 17, 4))
    G, G2 = "56b25a", "43974a"
    p.put(p.cap((0, 0, 0), (0, 13, 0), 2.1, 1.9), G)
    p.put(p.chain([(0, 5, 0), (5, 5.4, 0), (5.2, 10, 0)], (1.4, 1.4, 1.3)), G)
    p.put(p.chain([(0, 7, 0), (-4.6, 7.4, 0), (-4.8, 12, 0)], (1.3, 1.3, 1.2)), G)
    p.paint(np.floor(p.X) % 2 == 0, G2)
    p.put(p.box(-1, 1, 14, 16, -1, 1), "ff6fa5", True)
    return m


def palm():
    m, p = one("Palm", 1.0, (-15, 0, -15), (17, 30, 15))
    pts = [(0, 0, 0), (1, 8, 0), (3, 15, .4), (6, 21, .8)]
    p.put(p.chain(pts, (1.9, 1.4, 1.2, 1.1)), "b08455")
    p.paint(np.floor(p.Y) % 3 == 0, "936a41")
    c = (6, 22, .8)
    for i in range(8):
        a = i * math.pi / 4 + .2
        L = 9.5
        for q in range(12):
            t = q / 11
            x, z = c[0] + math.cos(a) * L * t, c[2] + math.sin(a) * L * t
            y = c[1] + 3.6 * math.sin(t * 2.6) - 5 * t * t
            p.put(p.ell((x, y, z), (1.9 - t * .8, .8, 1.9 - t * .8)), ("2f9a45", "3fb457", "54c867")[(i + q // 5) % 3])
    p.put(p.ell((5, 20.4, 1.8), (1.3, 1.3, 1.3)) , "7a4a2c")
    p.put(p.ell((7.4, 20.2, 0), (1.3, 1.3, 1.3)), "7a4a2c")
    return m


def jungle_tree():
    m, p = one("JungleTree", 1.4, (-16, 0, -16), (16, 38, 16))
    p.put(p.chain([(0, 0, 0), (.6, 12, 0), (0, 25, .6)], (3.4, 2.2, 2.0)), "7d5a3c")
    for a in range(5):
        t = a * 1.257
        p.put(p.chain([(math.cos(t) * 1.4, 5, math.sin(t) * 1.4), (math.cos(t) * 5.4, 0, math.sin(t) * 5.4)], (1.5, .9)), "6b4b31")
    blob(p, [((0, 28, 0), (12, 4.6, 11)), ((6, 24.6, 4), (6.4, 3.4, 6)), ((-7, 25, -3), (6.4, 3.4, 6)), ((0, 32.4, 0), (8, 3.6, 7.4))], ("23803a", "2f9a45", "45b558"), 6)
    for i, (x, z) in enumerate(((8, 5), (-9, -2), (3, 9), (-4, 8), (10, -3))):
        p.put(p.box(x, x + 1, 13 + i * 2, 25, z, z + 1), "56b84a", True)
    return m


def fern(name="Fern", cols=("2f9a45", "46b95c")):
    def f():
        m, p = one(name, .6, (-9, 0, -9), (9, 9, 9))
        for i in range(8):
            a = i * math.pi / 4
            for q in range(9):
                t = q / 8
                p.put(p.ell((math.cos(a) * 7.4 * t, 1 + 5.4 * math.sin(t * 2.5), math.sin(a) * 7.4 * t), (1.4 - t * .7, .8, 1.4 - t * .7)), cols[(i + q // 3) % 2])
        return m
    return f


def temple():
    m, p = one("Temple", 1.1, (-10, 0, -9), (10, 26, 9))
    S, S2, S3, MO = "a3ad98", "8d9883", "76826f", "4fae4f"
    p.put(p.box(-9, 9, 0, 3, -8, 8), S2)
    p.put(p.rbox((0, 11, 0), (6.4, 8.6, 5.6), 1.6), S)
    p.put(p.box2(0, 7.5, 13, 15, -7, 6), S2)
    p.put(p.box2(0, 1.5, 8, 14, -7.5, -5), S2)
    p.cut(p.box2(2, 5, 10, 13, -8, -4.4))
    p.put(p.box2(2, 5, 10, 13, -4.6, -3), "ffd23c", True)
    p.cut(p.box2(0, 4, 4, 7, -8, -4.4))
    p.put(p.box2(0, 4, 4, 7, -4.6, -3), "3c4a3c", True)
    p.put(p.box2(0, 1, 5.9, 7, -6, -4) | p.box2(2, 3, 5.9, 7, -6, -4), S)
    p.put(p.box2(6, 9, 7, 14, -2, 3), S2)
    p.put(p.box(-5, 5, 19, 22, -4, 4), S2)
    p.put(p.box(-3, 3, 22, 24, -2, 2), S3)
    h = hash3(np.floor(p.X / 2), np.floor(p.Y / 2), np.floor(p.Z / 2), 3)
    p.skin((h > .84) & ~p.flat, MO)
    p.paint((h < .14) & ~p.flat, S3)
    return m


def bigflower():
    m, p = one("BigFlower", .8, (-9, 0, -9), (9, 14, 9))
    p.put(p.chain([(0, 0, 0), (0, 6, 0)], (1.1, .9)), "3b9a48")
    for i in range(6):
        a = i * math.pi / 3
        p.put(p.ell((math.cos(a) * 4.4, 7.4, math.sin(a) * 4.4), (2.9, 1.5, 2.9)), "ff5f8a" if i % 2 else "ff7fa6")
    p.put(p.ell((0, 8, 0), (2.6, 2, 2.6)), "ffd23c")
    p.put(p.ell((4, 1.4, 2), (3.4, .8, 1.8)), "46b95c")
    p.put(p.ell((-4, 1.6, -2), (3.4, .8, 1.8)), "2f9a45")
    return m


def icespike():
    m, p = one("IceSpike", .9, (-9, 0, -8), (9, 26, 8))
    A, B, C = "8fd3f6", "b9e8fd", "e6f9ff"
    for a, b, r in (((0, 0, 0), (1.4, 23, 0), 3.8), ((5, 0, 1), (7, 13, 2), 2.6), ((-4.6, 0, -1), (-7, 15, -2), 2.8), ((1, 0, 4.6), (1.6, 9, 6.4), 2.2)):
        p.put(p.cap(a, b, r, .3), A)
    t = p.X + p.Z * .6
    p.paint(t > 1.2, B)
    p.paint((np.floor(p.Y + t) % 9 == 0), C)
    return m


def igloo():
    m, p = one("Igloo", .9, (-10, 0, -15), (10, 12, 10))
    d = p.ell((0, 0, 0), (9, 9.4, 9))
    p.put(d, "f4fbff")
    p.put(np.maximum(np.sqrt((p.X / 4.6) ** 2 + (p.Y / 5.6) ** 2) - 1, np.maximum(-p.Z - 13, p.Z)), "e4f1fb")
    row = np.floor(p.Y / 2)
    an = np.arctan2(p.Z, p.X) * 4 + row * .5
    p.paint((np.floor(an) % 2 == 0) & (p.Z > -8), "dcebf8")
    p.cut(np.maximum(np.sqrt((p.X / 3) ** 2 + (p.Y / 4.2) ** 2) - 1, np.maximum(-p.Z - 14, p.Z + 9)))
    p.paint((np.sqrt((p.X / 3) ** 2 + (p.Y / 4.2) ** 2) < 1), "5a86b0")
    return m


def snowman():
    m, p = one("Snowman", .6, (-9, 0, -8), (9, 24, 8))
    p.put(p.ell((0, 4.2, 0), (5.4, 5, 5.4)), "ffffff")
    p.put(p.ell((0, 11, 0), (4.0, 3.8, 4.0)), "f4f9ff")
    p.put(p.ell((0, 16.4, 0), (3.2, 3.0, 3.2)), "ffffff")
    p.cut(p.Y < 0)
    p.put(np.maximum(np.sqrt(p.X ** 2 + p.Z ** 2) - 4.0, np.abs(p.Y - 13.8) - 1.0), "ff5252")
    p.put(p.box(1, 3, 9, 13, -5, -3.6), "e23f3f")
    p.put(p.box(-1, 1, 15.9, 17, -7, -2), "ff9a2a", True)
    for x in (-2, 1):
        p.put(p.box(x, x + 1, 17, 18.1, -4, -2), "23222c", True)
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((r < 4.2) & (p.Y > 19) & (p.Y < 20), "34303f")
    p.put((r < 2.8) & (p.Y > 19) & (p.Y < 23), "34303f")
    p.paint((p.Y > 20) & (p.Y < 21) & (r < 3), "ff5252")
    for s in (1, -1):
        p.put(p.chain([(3 * s, 11, 0), (7.6 * s, 14, 0)], (.6, .5)), "7a5236", True)
    return m


def ferntree():
    m, p = one("FernTree", 1.0, (-14, 0, -14), (14, 28, 14))
    p.put(p.chain([(0, 0, 0), (-.8, 9, 0), (0, 18, 0)], (2.2, 1.6, 1.5)), "7a5a66")
    p.paint(np.floor(p.Y) % 2 == 0, "644956")
    for k, (n, L, y0) in enumerate(((9, 12, 18), (7, 7.6, 21))):
        for i in range(n):
            a = i * 2 * math.pi / n + k * .4
            for q in range(13):
                t = q / 12
                p.put(p.ell((math.cos(a) * L * t, y0 + 4 * math.sin(t * 2.5) - 3 * t, math.sin(a) * L * t), (1.8 - t, .8, 1.8 - t)), ("2fa784", "48c79f", "64dcb4")[(i + q // 5) % 3])
    return m


def ribs():
    m, p = one("Ribs", 1.0, (-14, 0, -20), (14, 24, 20))
    B, B2 = "fff1d8", "e8d5b5"
    for i, z in enumerate(range(-15, 16, 6)):
        h = 19 - abs(z) * .3
        for s in (1, -1):
            p.put(p.chain([(s * 1, h, z), (s * 9, h - 2, z), (s * 12, h * .5, z), (s * 10.6, 0, z)], (1.2, 1.3, 1.2, .9)), B)
    p.put(p.chain([(0, 16, -18), (0, 19.4, 0), (0, 15, 18)], (1.7, 2.0, 1.4)), B2)
    p.paint((np.floor(p.Z) % 3 == 0) & (p.A < 2), B)
    return m


def crystal(name="Crystal", cols=("b06bff", "c98dff", "ecd1ff")):
    def f():
        m, p = one(name, .8, (-8, 0, -8), (8, 18, 8))
        for a, b, r in (((0, 0, 0), (1, 15, 1), 3.2), ((3.6, 0, 0), (6.4, 9, 1), 2.2), ((-3.4, 0, 1), (-6, 10, 2), 2.3), ((0, 0, -3.6), (0, 7, -6), 2.0)):
            p.put(p.cap(a, b, r, .4), cols[0])
        t = p.X - p.Z
        p.paint(t > 1, cols[1])
        p.paint(np.floor(p.Y + t) % 8 == 0, cols[2])
        return m
    return f


def nest():
    m, p = one("Nest", .8, (-9, 0, -9), (9, 12, 9))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put(np.maximum(np.abs(r - 6) - 2.0, np.abs(p.Y - 1.6) - 1.6), "9a7050")
    p.speckle(.16, 1, 3)
    for i, (x, z, c) in enumerate(((-2.4, 1, "bfe8d4"), (2.6, 1.4, "ffd9a8"), (0, -2.6, "d9c2ff"))):
        p.put(p.ell((x, 4, z), (2.4, 3.4, 2.4)), c)
        h = hash3(np.floor(p.X / 1.5), np.floor(p.Y / 1.5), np.floor(p.Z / 1.5), i)
        p.paint((p.ell((x, 4, z), (2.4, 3.4, 2.4)) < 0) & (h > .72), mul(c, .78))
    return m


def rocket():
    m, p = one("Rocket", .9, (-9, 0, -9), (9, 36, 9))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    w = np.interp(p.Y, [4, 8, 14, 22, 28, 34], [3.4, 5.0, 5.6, 5.0, 3.2, .2])
    p.put((r < w) & (p.Y > 4), "f7f7fb")
    p.paint(p.Y > 27, "ff5252")
    p.paint((p.Y > 9) & (p.Y < 11), "ff5252")
    p.paint((np.sqrt(p.X ** 2 + (p.Y - 20) ** 2) < 2.6) & (p.Z < 0), "4fc3f7", True)
    p.paint((np.abs(np.sqrt(p.X ** 2 + (p.Y - 20) ** 2) - 3) < .5) & (p.Z < 0), "8d93a8", True)
    for a in range(4):
        t = math.radians(45 + 90 * a)
        p.put(p.chain([(math.cos(t) * 4, 10, math.sin(t) * 4), (math.cos(t) * 7.4, 5, math.sin(t) * 7.4), (math.cos(t) * 7.6, 0, math.sin(t) * 7.6)], (1.2, 1.2, 1.0)), "ff5252")
    p.put((r < 2.8) & (p.Y > 2) & (p.Y <= 4), "6b7086")
    return m


def ufo():
    m, p = one("Ufo", .8, (-13, 8, -13), (13, 24, 13))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put(p.ell((0, 14, 0), (12, 3, 12)), "aab4cc")
    p.paint((np.abs(p.Y - 14) < 1) & (np.floor(np.arctan2(p.Z, p.X) * 5) % 2 == 0), "ffe14a", True)
    p.put(np.maximum(p.ell((0, 15.6, 0), (5.6, 5.6, 5.6)), 15.6 - p.Y), "7ff0c8")
    p.put(p.ell((0, 11.6, 0), (4, 1.6, 4)), "8d6bff")
    return m


def flag():
    m, p = one("Flag", .6, (-2, 0, -2), (13, 20, 2))
    p.put(p.box(-1, 0, 0, 19, -1, 0), "e6e9f2")
    p.put(p.box(0, 11, 11, 18, -1, 0), "ff5fa2")
    p.paint(p.box(2, 9, 14, 15, -1, 0) | p.box(7, 9, 13, 16, -1, 0), "ffffff")
    return m


MEADOW = ("5cc443", "74d452", "93e268")
ALL = dict(
    Oak=tree("Oak", ("26a01c", "3fc42a", "68de45"), 1), Cherry=tree("Cherry", ("ee5fa0", "ff82bb", "ffb3d8"), 4), Autumn=tree("Autumn", ("e85a12", "ff8420", "ffb238"), 7, 8, .92),
    Pine=pine("Pine", ("168a44", "1f9f50")), Bush=bush("Bush", ("26a01c", "3fc42a", "68de45"), "ff4b5c"), Rock=rock("Rock", ("8593b8", "98a6c9", "b2bedb"), 6, 6, 1, .8, "4fd824"),
    Flowers=flowers("Flowers", ("ff8fc0", "ffffff", "ffd84a", "ff6a5e")), Fence=fence, Hay=hay, Barn=barn, Windmill=windmill, Mushroom=mushroom,
    Acacia=acacia, Baobab=baobab, Termite=termite, Hut=hut, DryGrass=drygrass, Cactus=cactus, RedRock=rock("RedRock", ("b54822", "c9552a", "d9673a"), 6, 7, 5, .9),
    Palm=palm, JungleTree=jungle_tree, Fern=fern(), Temple=temple, BigFlower=bigflower, MossRock=rock("MossRock", ("5f7a78", "6f8c88", "83a29c"), 6, 6, 9, .9, "20b946"),
    SnowPine=pine("SnowPine", ("1f8a8c", "2a9d9e"), "f2f9ff"), IceSpike=icespike, Igloo=igloo, Snowman=snowman, SnowRock=rock("SnowRock", ("4b93e4", "5aa2f0", "82bdf8"), 6, 6, 3, .8, "ffffff"),
    FernTree=ferntree, Ribs=ribs, Crystal=crystal(), Nest=nest, DarkFern=fern("DarkFern", ("35997b", "4fd0a4")), DarkRock=rock("DarkRock", ("3f2468", "4a2c78", "5a3990"), 6, 8, 6, .9),
    Rocket=rocket, Ufo=ufo, Flag=flag, MoonRock=rock("MoonRock", ("727db9", "7f8ac6", "96a1d8"), 6, 5, 8, .9), MoonCrystal=crystal("MoonCrystal", ("52d6e8", "8bebf5", "e0fcff")),
)
