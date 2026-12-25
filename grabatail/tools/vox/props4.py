"""Player pens: floor, fence with a real gate, two sign boards and a stable that gets bigger and richer with every level."""
import math

import numpy as np

from props1 import one
from props2 import CREAM, NAVY, WOOD2, WOOD3
from props3 import PAW, STONE, stamp
from vox import hash3, mul, pack

# studs: width, gate opening, depth per level
WIDE, GAP = 38, 12
DEEP = (40, 46, 52, 58, 64, 70, 76, 79, 82)
B = .5
FLOOR = B
BOARD = dict(x=13, y=3.7, z=-1, w=9, h=4.2)
HUES = ("ff4b5c", "ff9428", "ffd21f", "4fd824", "22b8ff", "5b6bff", "b44cff")
STYLE = (
    dict(post="a4672f", post2="945a26", rail="cf914c", cap="6e4220", floor=("c08a50", "b47e45"), edge="8c5a2c", board="a4672f"),
    dict(post="ffffff", post2="e6edfb", rail="f6f9ff", cap="ff4b5c", floor=("7fe83a", "72dc2f"), edge="ff4b5c", board="ff4b5c"),
    dict(post="1f8cff", post2="167ceb", rail="9ad2ff", cap="ffffff", floor=("a9dcff", "98d2fc"), edge="1f8cff", board="1f8cff"),
    dict(post="8a3df0", post2="7a2fdf", rail="c79bff", cap="ffd21f", floor=("dcc4ff", "d0b2ff"), edge="8a3df0", board="8a3df0"),
    dict(post="ff4fa6", post2="ffffff", rail="ff9ccf", cap="ffffff", floor=("ffc9e4", "ffb8db"), edge="ff4fa6", board="ff4fa6"),
    dict(post="ffc21a", post2="f5ad0c", rail="ffe169", cap="ff5a2c", floor=("fff0a8", "ffe68a"), edge="f5ad0c", board="f5ad0c"),
    dict(post="ffffff", post2="eaf0ff", rail="ffd21f", cap="ffd21f", floor=("ffffff", "e3ecff"), edge="ffd21f", board="b44cff"),
    dict(post="4a4fd0", post2="3d42b8", rail="a9b2ff", cap="ffd21f", floor=("b9c2ff", "a8b3fb"), edge="4a4fd0", board="3b3fb4"),
    dict(post="fff4d2", post2="ffe9ae", rail="ffc928", cap="e5233f", floor=("fff8e2", "ffeebc"), edge="ffc21a", board="d11f3a"),
)
STAR = ("..X..", "..X..", "XXXXX", ".XXX.", ".X.X.")
GEMS = ("ff3d5e", "35b6ff", "4fe03a", "c04bff")
BARNS = (
    dict(hw=15, d=16, h=13, roof="lean", wall="c98a48", trim="7d4c22", top=("f2c84b", "e3b437")),
    dict(hw=18, d=20, h=15, roof="barn", wall="e8303f", trim="ffffff", top=("8c2230", "7c1c29")),
    dict(hw=20, d=22, h=17, roof="barn", wall="ffffff", trim="1f8cff", top=("1f8cff", "3d9dff")),
    dict(hw=22, d=22, h=19, roof="gable", wall="efe2ff", trim="ffd21f", top=("8a3df0", "9b55f5")),
    dict(hw=23, d=24, h=19, roof="tent", wall="ffe3f1", trim="ffd21f", top=("ff4fa6", "ffffff")),
    dict(hw=25, d=24, h=21, roof="barn", wall="fff3c4", trim="ff5a2c", top=("ffc21a", "f5ad0c")),
    dict(hw=25, d=26, h=23, roof="keep", wall="ffffff", trim="ffd21f", top=HUES),
    dict(hw=26, d=28, h=20, roof="dome", wall="5a60e6", trim="ffd21f", top=("2c2f92", "343aa8")),
    dict(hw=28, d=28, h=22, roof="crown", wall="fffaf0", trim="ffc21a", top=("ffc928", "ffb80f")),
)


def picks(p, axis, width, cols):
    k = np.floor((axis + 640) / width).astype(int) % len(cols)
    return np.array([pack(c) for c in cols], np.int32)[k]


def stable(p, z1, hw, d, h, roof, wall, trim, top):
    """open house at the back fence: the front is a wide door, the roof carries the look"""
    z0 = z1 - d
    A, Y, Z = p.A, p.Y, p.Z
    deep = (Z > z0) & (Z < z1)
    door = (A < hw - 5) & (Y < h - 3) & (Z < z0 + 2)
    shell = (A < hw) & (Y < h) & deep & ~((A < hw - 2) & (Y < h - 1) & (Z < z1 - 2) & (Z > z0 + 2)) & ~door & (Y > 0)
    p.put(shell, picks(p, np.where((Z > z0 + 2) & (A > hw - 2), Z, p.X), 3, (wall, mul(wall, .93))))
    p.paint(shell & (A > hw - 2) & (Z < z0 + 2), trim)
    p.paint(shell & (Y > h - 3) & (Z < z0 + 2), trim)
    p.paint(shell & (Y > h - 3) & (Y < h - 1) & (Z < z0 + 1) & (A < hw - 2), mul(trim, .9))
    # straw inside
    k = (A < hw - 2) & (Z > z0 + 3) & (Z < z1 - 2) & (Y > 0) & (Y < 2 + np.floor(hash3(np.floor(p.X / 2), 0, np.floor(Z / 2), 3) * 2.4) + (Z > z1 - 8) * 2)
    p.put(k & ((A > hw - 5) | (Z > z1 - 5)), picks(p, p.X + Z, 2, ("f4cc4e", "e5b63a")))
    # an empty bay for the egg nest: a low plank deck from the back wall out through the door
    deck = (A < hw - 5) & (Z > z0 - 11) & (Z < z1 - 5) & (Y > 0) & (Y < 2)
    p.put(deck, picks(p, p.X, 4, ("d9a35c", "cb9450")))
    p.paint(deck & ((A > hw - 6) | (Z < z0 - 10)), trim)
    over = (Z > z0 - 2) & (Z < z1 + .01)
    if roof == "lean":
        r = h + 1 + (z1 - Z) * .34
        p.put((A < hw + 2) & (Y < r + 1) & (Y > r - 2) & over, picks(p, p.X, 3, top))
        p.put((A < hw) & (A > hw - 2) & (Y > h - .01) & (Y < r - 1) & deep, wall)
        for q in (hw - 1,):
            p.put((np.abs(A - q) < 1.01) & (Y > 0) & (Y < h + 6) & (Z > z0 - 1) & (Z < z0 + 1), trim)
        return
    if roof == "tent":
        r = h - 1 + np.interp(A, [0, 3, 10, hw + 2], [21, 14.5, 7, 0])
        stripe = picks(p, p.X + 3, 6, top)
        p.put((A < hw + 2) & (Y < r + 1) & (Y > r - 2) & over, stripe)
        p.put((A < hw) & (Y > h - .01) & (Y < r - 1) & (Z > z0) & (Z < z0 + 2), stripe)
        p.put((A < hw) & (Y > h - .01) & (Y < r - 1) & (Z < z1) & (Z > z1 - 2), stripe)
        fringe = (A < hw + 2) & (Z > z0 - 2.01) & (Z < z0 - .99) & (Y > h - 4 + (np.floor((p.X + 64) / 2) % 3 == 0)) & (Y < h)
        p.put(fringe, picks(p, p.X, 3, (trim, "ffffff")))
        p.put(p.box(-1, 1, h + 20, h + 27, z0 + d // 2 - 1, z0 + d // 2 + 1), trim)
        p.put(p.box(1, 8, h + 23, h + 27, z0 + d // 2 - .01, z0 + d // 2 + 1.01), "22b8ff")
        return
    if roof == "keep":
        p.put((A < hw + 1) & (Y > h - 1.01) & (Y < h + 3) & over & ~((A < hw - 1) & (Y > h) & (Z > z0) & (Z < z1 - 2)), wall)
        p.put((A < hw + 1) & (Y > h + 1.99) & (Y < h + 5) & over & ~((A < hw - 1) & (Z > z0) & (Z < z1 - 2)) & (np.floor((p.X + Z + 640) / 3) % 2 == 0), trim)
        for s in (1, -1):
            t = np.sqrt((p.X - s * (hw - 1)) ** 2 + (Z - z0 - 3) ** 2)
            p.put((t < 6.2) & (Y > 0) & (Y < h + 9), wall)
            p.paint((t < 6.2) & (np.floor(Y / 3) % 2 == 0), mul(wall, .94))
            p.put((t < 7) & (Y > h + 7) & (Y < h + 9), trim)
            c = 7.4 - (Y - h - 9) * .55
            p.put((t < c) & (Y > h + 8.99) & (Y < h + 23), picks(p, Y, 2, top))
        arch = np.sqrt(p.X ** 2 + (Y - h + 4) ** 2)
        for i, hue in enumerate(top):
            p.put((arch < 21 - i * 1.6) & (arch >= 19.4 - i * 1.6) & (Y > h + 2.99) & (Z > z0 + 4) & (Z < z0 + 7), hue)
        return
    if roof == "dome":
        mid = z0 + d / 2
        p.put((A < hw + 1.5) & (Y > h - .01) & (Y < h + 3) & over, trim)
        p.put((A < hw + .5) & (Y > h + .99) & (Y < h + 2) & (Z > z0 - 2.01) & (Z < z0 - .99), mul(trim, .84))
        ball = np.sqrt(p.X ** 2 + ((Z - mid) * 1.62) ** 2 + ((Y - h - 2) * 1.02) ** 2)
        cap = (ball < 23.4) & (Y > h + 2.5)
        p.put(cap & (ball > 20.6), picks(p, np.arctan2(Z - mid, p.X) * 9, 3.6, top))
        slit = cap & (A < 3.2) & (Z < mid) & (Y > h + 5)
        p.cut(slit)
        p.put(cap & (ball > 20) & (ball < 21.6) & (A < 4.4) & (Z < mid) & (Y > h + 5) & (A > 3.1), trim)
        p.put(cap & (ball < 20.7) & (ball > 19) & (A < 3.4) & (Z < mid) & (Y > h + 5), "bfe6ff", True)
        for x, y in ((-13, 8), (12, 6), (-8, 15), (9, 14), (-18, 4), (18, 5)):
            near = (np.abs(p.X - x) + np.abs(Y - h - 3 - y) < 2.1) & cap & (Z < mid) & (ball > 20.6)
            p.paint(near, "ffe98a", True)
        tube = np.sqrt(p.X ** 2 + ((Y - h - 17) * .82 - (z0 + 6 - Z) * .57) ** 2)
        long = (z0 + 6 - Z) * .82 + (Y - h - 17) * .57
        p.put((tube < 3.1) & (long > -9) & (long < 7) & (Z > z0 - 2), "f2f5ff")
        p.paint((tube < 3.6) & (np.abs(long - 5.4) < 1.4) & (Z > z0 - 2) & (Y > h + 12), trim)
        for s in (1, -1):
            x = p.X - s * (hw - 2)
            p.put((np.sqrt(x ** 2 + (Z - z0 - 2) ** 2) < 1.2) & (Y > h + 2) & (Y < h + 8), trim)
            orb = np.sqrt(x ** 2 + (Z - z0 - 2) ** 2 + (Y - h - 11) ** 2)
            p.put(orb < 4, "ff9a4a" if s > 0 else "6fe3ff", True)
            p.paint((orb < 4) & (np.floor(Y) % 3 == 0), "ffc58a" if s > 0 else "b9f3ff", True)
            ring = np.sqrt(x ** 2 + (Z - z0 - 2) ** 2)
            p.put((ring > 4.6) & (ring < 6.2) & (np.abs(Y - h - 11) < .6), trim, True)
        return
    if roof == "crown":
        mid = z0 + d / 2
        p.put((A < hw + 1.5) & (Y > h - 1.01) & (Y < h + 2) & over, trim)
        p.put((A < hw) & (Y > h + 1.99) & (Y < h + 4) & (Z > z0) & (Z < z1), wall)
        for s in (1, -1):
            for x in (hw - 1, hw - 7):
                t = np.sqrt((p.X - s * x) ** 2 + (Z - z0 + .5) ** 2)
                p.put((t < 2.4) & (Y > 0) & (Y < h), "ffffff")
                p.paint((t < 2.4) & (np.floor(np.arctan2(Z - z0 + .5, p.X - s * x) * 3) % 2 == 0), "ece6d8")
                p.put((t < 3.2) & (((Y > 0) & (Y < 2)) | ((Y > h - 3) & (Y < h))), trim)
        q = np.sqrt((p.X / 23) ** 2 + ((Z - mid) / 11.6) ** 2)
        a = np.arctan2((Z - mid) / 11.6, p.X / 23)
        wave = np.abs(((a / (2 * math.pi) * 8 + 8.5) % 1) - .5) * 2
        rim = h + 10 + 14 * np.clip(1 - wave * 1.35, 0, 1)
        body = (q < 1) & (q > .86) & (Y > h + 3) & (Y < rim)
        p.put(body, picks(p, Y, 3, top))
        p.put((q < 1.05) & (q > .82) & (Y > h + 3) & (Y < h + 6), "fff0a8")
        p.put((q < 1.05) & (q > .82) & (Y > h + 8) & (Y < h + 9), "e08a0c")
        p.put((q < .86) & (Y > h + 3) & (Y < h + 13 - q * 7), "c5142f")
        for i in range(8):
            t = math.pi * 2 * (i + .5) / 8 - math.pi / 2 - math.pi / 8
            x, z = math.cos(t) * 21.6, mid + math.sin(t) * 10.8
            p.put(np.sqrt((p.X - x) ** 2 + (Z - z) ** 2 + (Y - h - 25.4) ** 2) < 2.7, "fff4bd")
            g = np.abs(p.X - x * 1.05) + np.abs(Y - h - 13)
            p.paint(body & (g < 3) & ((Z - mid) * math.sin(t) > 0), GEMS[i % 4], True)
        for x, c in ((0, GEMS[0]), (-9, GEMS[1]), (9, GEMS[2])):
            p.paint((q < 1.05) & (Y > h + 3) & (Y < h + 6) & (np.abs(p.X - x) < 1.6) & (Z < mid), c, True)
        cross = ((A < 1.1) & (Y > h + 12) & (Y < h + 24)) | ((A < 3.6) & (np.abs(Y - h - 20) < 1.1))
        p.put(cross & (np.abs(Z - mid) < 1.1), "ffe45a")
        shield = (A < 5.4 - np.maximum(h - 4 - Y, 0) * .8) & (Y < h + 1.5) & (Y > h - 9.4) & (Z > z0 - 2.01) & (Z < z0 - .99)
        p.put(shield, "d11f3a")
        p.paint(shield & ((A > 4.2 - np.maximum(h - 4 - Y, 0) * .8) | (Y > h + .4)), "fff0a8")
        p.put(stamp(p, p.X, Y, STAR, 0, h - 6) & (Z > z0 - 3.01) & (Z < z0 - 1.99), "ffe45a", True)
        return
    if roof == "barn":
        r = h + np.minimum((hw + 2 - A) * 1.5, 7 + (hw + 2 - A) * .42)
    else:
        r = h + (hw + 2 - A) * .72
    p.put((A < hw + 2) & (Y < r + 1) & (Y > r - 2.4) & (Y > h - 3) & over, picks(p, Z, 4, top))
    for z in (z0, z1 - 2):
        p.put((A < hw) & (Y > h - .01) & (Y < r - 1.4) & (Z > z) & (Z < z + 2), picks(p, p.X, 3, (wall, mul(wall, .93))))
    p.paint((A < hw + 2) & (Y < r + 1) & (Y > r - 2.4) & (Z < z0 - 1) & (Y > h - 3), trim)
    disc = np.sqrt(p.X ** 2 + (Y - h - 6) ** 2)
    p.put((disc < 5.2) & (Z > z0 - 1.01) & (Z < z0 + .01), trim)
    p.put((disc < 4.1) & (Z > z0 - 1.01) & (Z < z0 + .01), wall if roof == "gable" else mul(top[0], .9), True)
    p.put(stamp(p, p.X, Y, ("X.X.X", "X.X.X", ".XXX.", "XXXXX", "XX.XX"), 0, h + 4) & (Z > z0 - 1.01) & (Z < z0 + .01), trim if roof == "gable" else "ffffff", True)


def post(p, x, z, high, s, hue=None, fat=1.5):
    a, b = np.abs(p.X - x), np.abs(p.Z - z)
    k = (a < fat) & (b < fat) & (p.Y < high)
    p.put(k, hue or s["post"])
    p.paint(k & (np.floor(p.Y / 2) % 2 == 0), mul(hue, .9) if hue else s["post2"])
    p.put((a < fat + .5) & (b < fat + .5) & (p.Y >= high) & (p.Y < high + 1), s["cap"])
    p.put((a < fat - .4) & (b < fat - .4) & (p.Y >= high + 1) & (p.Y < high + 2), s["cap"])


def pen(level):
    s = STYLE[level - 1]
    name = f"Pen{level}"

    def f():
        w, d = int(WIDE / B / 2), int(DEEP[level - 1] / B)
        high = 40 if level == 1 else 56 if level < 8 else 64
        m, p = one(name, B, (-w - 1, 0, -4), (w + 1, high, d + 1))
        m.tile = 16.0
        X, Y, Z, A = p.X, p.Y, p.Z, p.A
        floor = (A < w) & (Z > 0) & (Z < d) & (Y < 1)
        chk = (np.floor(X / 16) + np.floor(Z / 16)) % 2 == 0
        p.put(floor, np.where(chk, pack(s["floor"][0]), pack(s["floor"][1])))
        if level == 7:
            for i, hue in enumerate(HUES):
                p.paint(floor & (X > -10.5 + i * 3) & (X < -7.5 + i * 3) & (Z < d - 28), hue)
        edge = (A < w) & (Z > 0) & (Z < d) & ((A > w - 3) | (Z > d - 3) | ((Z < 3) & (A > GAP))) & (Y < 2)
        p.put(edge, s["edge"])
        # rails
        hue = (lambda i: HUES[i % 7]) if level == 7 else (lambda i: None)
        for y in (3, 7):
            k = (((A > w - 2) & (A < w - 1) & (Z > 1) & (Z < d - 1)) | ((Z > d - 2) & (Z < d - 1) & (A < w - 1)) | ((Z > 1) & (Z < 2) & (A > GAP) & (A < w - 1))) & (Y >= y) & (Y < y + 2)
            p.put(k, s["rail"])
            p.paint(k & (Y < y + 1), mul(s["rail"], .9))
        n = max(4, round(d / 13)) + 1
        for i, z in enumerate(np.linspace(1.5, d - 1.5, n)):
            for q in (1, -1):
                post(p, q * (w - 1.5), round(z - .5) + .5, 10, s, hue(i))
        for i, x in enumerate((-w * .5, 0, w * .5)):
            post(p, round(x) + .5, d - 1.5, 10, s, hue(i + 2))
        # the gate: two tall posts, a beam and a paw on top
        for q in (1, -1):
            post(p, q * (GAP + 2), 1, 21, s, hue(5), 2)
        k = (A < GAP + 6) & (Y >= 17) & (Y < 20) & (Z > 0) & (Z < 2)
        p.put(k, s["rail"])
        p.paint(k & (Y < 18), mul(s["rail"], .9))
        disc = np.sqrt(X ** 2 + (Y - 21) ** 2)
        p.put((disc < 7.2) & (Z > -.01) & (Z < 2.01) & (Y > 15), s["board"])
        p.put((disc < 6) & (Z > -1.01) & (Z < 0) & (Y > 15), "ffffff" if level != 2 else "fff4dc", True)
        p.put(stamp(p, X, Y, PAW, 0, 17) & (Z > -1.01) & (Z < 0), s["board"], True)
        # sign boards: name on the left of a visitor (+x), upgrade on the right
        for q in (1, -1):
            c = q * BOARD["x"] / B
            u = np.abs(X - c)
            hw, y0, y1 = BOARD["w"] / B / 2, (BOARD["y"] - BOARD["h"] / 2) / B, (BOARD["y"] + BOARD["h"] / 2) / B
            y0, y1 = math.floor(y0), math.ceil(y1)
            p.put((np.abs(u - hw + 1) < 1.01) & (Z > -1.01) & (Z < 1.01) & (Y < y0 + 1), s["post"])
            p.put((u < hw + 1) & (Y >= y0 - 1) & (Y < y1 + 1) & (Z > -2) & (Z < 0), s["board"])
            p.paint((u < hw + 1) & (Y >= y1) & (Y < y1 + 1) & (Z > -2) & (Z < 0), s["cap"])
            p.paint((u < hw) & (Y >= y0) & (Y < y1) & (Z > -2) & (Z < -1), "1d1640", True)
        stable(p, d - 3, **BARNS[level - 1])
        hw = BARNS[level - 1]["hw"]
        # hay on one side of the house, water on the other
        k = p.box(-w + 4, -hw - 2, 1, 5, d - 11, d - 4)
        p.put(k, np.where(hash3(X, Y, Z, 5) > .66, pack("ddac34"), pack("f4cc4e")))
        p.paint(k & (np.floor(X) == -w + 6), "e8303f")
        if level >= 3:
            p.put(p.box(-w + 4, -hw - 3, 5, 9, d - 10, d - 5), "f4cc4e")
        t = p.box(hw + 2, w - 4, 1, 4, d - 12, d - 4)
        p.put(t, WOOD2)
        p.paint(t & (np.floor(Y) == 2), WOOD3)
        p.put(p.box(hw + 3, w - 5, 3, 4, d - 11, d - 5), "2aa8ff", True)
        if level >= 4:
            for q in (1, -1):
                x0 = q * (w - 1.5)
                p.put((np.abs(X - x0) < 1) & (np.abs(Z - 1.5) < 1) & (Y >= 12) & (Y < 14), NAVY)
                p.put((np.abs(X - x0) < 1.6) & (np.abs(Z - 1.5) < 1.6) & (Y >= 14) & (Y < 18), "ffe99a", True)
                p.put((np.abs(X - x0) < 1.6) & (np.abs(Z - 1.5) < 1.6) & (Y >= 18) & (Y < 19), s["cap"])
        if level >= 5:
            for i, z in enumerate(np.linspace(1.5, d - 1.5, n)[1:-1:2]):
                for q in (1, -1):
                    z0 = round(z - .5) + .5
                    p.put((np.abs(X - q * (w - 1.5)) < .6) & (np.abs(Z - z0) < .6) & (Y >= 11) & (Y < 22), CREAM)
                    k = (np.abs(X - q * (w - 1.5)) < .6) & (Z > z0) & (Z < z0 + 7 - np.abs(Y - 18.5)) & (Y > 16) & (Y < 21)
                    p.put(k, HUES[(i * 2 + (q > 0)) % 7])
        if level == 8:
            for i in range(11):
                x, z = (hash3(np.array([i]), 3, 7, 1)[0] - .5) * (w * 1.5), 12 + hash3(np.array([i]), 5, 2, 9)[0] * (d - 56)
                p.paint((np.floor(Y) == 0) & (np.abs(X - x) + np.abs(Z - z) < 3.4), "ffe98a")
        if level == 9:
            p.paint((A < 9) & (Y < 1) & (Z > 3) & (Z < d - 30), "e02a45")
            p.paint((A < 9) & (A > 7) & (Y < 1) & (Z > 3) & (Z < d - 30), "ffd23f")
        if level >= 6:
            for q in (1, -1):
                k = np.maximum(np.abs(X - q * 31), np.abs(Z - 12))
                p.put((k < 4) & (Y < 4), STONE[2])
                p.put((k < 3) & (Y >= 4) & (Y < 5), "ffffff")
                p.put((np.sqrt((X - q * 31) ** 2 + (Z - 12) ** 2) < 1.4) & (Y >= 5) & (Y < 8), "ffc21a")
                p.put(stamp(p, X, Y, PAW, q * 31, 8) & (np.abs(Z - 12) < 1), "ffc21a")
        return m
    return f


def zone():
    """dashed white frame on the ground in front of a counter: walk in and it opens"""
    m, p = one("Zone", .5, (-17, 0, -11), (17, 1, 11))
    a, b = np.abs(p.X), np.abs(p.Z)
    ring = (a < 16) & (b < 10) & ~((a < 14) & (b < 8))
    dash = np.where(b >= 8, np.floor((a + 2) / 4) % 2 == 0, np.floor((b + 2) / 4) % 2 == 0)
    corner = (a > 11) & (b > 5)
    p.put(ring & (dash | corner), "ffffff", True)
    return m


def foam():
    """white blocks where the water lands"""
    m, p = one("Foam", 1.0, (-11, 0, -5), (11, 5, 5))
    r = np.random.RandomState(6)
    for _ in range(26):
        x, z = r.randint(-9, 8), r.randint(-3, 3)
        w, d = r.randint(1, 4), r.randint(1, 3)
        h = max(1, int(4 - abs(x) * .28 - abs(z) * .5 + r.randint(0, 2)))
        p.put(p.box(x, x + w, 0, h, z, z + d), ("ffffff", "e3f6ff", "c4ecff")[r.randint(3)])
    return m


def lily():
    m, p = one("Lily", .5, (-6, 0, -6), (6, 3, 6))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    an = np.arctan2(p.Z, p.X)
    p.put((r < 5) & (p.Y < 1) & ~((np.abs(an - .6) < .3) & (r > 1)), "38bf18")
    p.paint((r < 5) & (np.floor(an * 2) % 2 == 0), "4fd824")
    q = np.abs(p.X + 1) + np.abs(p.Z - 1)
    p.put((q < 2.6) & (p.Y < 2), "ff7ab8")
    p.put((q < 1.2) & (p.Y < 3), "ffe14a")
    return m


def reed():
    m, p = one("Reed", .5, (-6, 0, -4), (6, 14, 4))
    r = np.random.RandomState(2)
    for _ in range(9):
        x, z, h = r.randint(-5, 5), r.randint(-3, 3), r.randint(6, 12)
        p.put(p.box(x, x + 1, 0, h, z, z + 1), ("2fae1c", "3fcb1c")[r.randint(2)])
        if h > 8:
            p.put(p.box(x, x + 1, h - 3, h + 1, z, z + 1), "8a4f2a")
    return m


ALL = {f"Pen{i}": pen(i) for i in range(1, len(DEEP) + 1)}
ALL.update(Zone=zone, Foam=foam, Lily=lily, Reed=reed)
