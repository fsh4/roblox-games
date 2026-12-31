"""Pet Race: the red kart, gates, stands, arrows, ramp, barrels, boost pad and slime"""
import math

import numpy as np

from props1 import one
from stands import FONT as BASE, pic
from vox import Model, hash3, mix, mul

INK, WHITE, GOLD = "2f2a3a", "ffffff", "ffd23c"
RED, DEEP = "f5352f", "c4211f"
FONT = dict(
    BASE,
    T=("XXXXXX", "XXXXXX", "..XX..", "..XX..", "..XX..", "..XX..", "..XX.."), A=(".XXX.", "XX.XX", "XX.XX", "XXXXX", "XX.XX", "XX.XX", "XX.XX"),
    R=("XXXX.", "XX.XX", "XX.XX", "XXXX.", "XX.XX", "XX.XX", "XX.XX"), F=("XXXXX", "XX...", "XX...", "XXXX.", "XX...", "XX...", "XX..."),
    I=("XX", "XX", "XX", "XX", "XX", "XX", "XX"), N=("XX..XX", "XXX.XX", "XXXXXX", "XX.XXX", "XX..XX", "XX..XX", "XX..XX"),
)
STEEL, IRON = "d5dbe8", "8790a6"


def kart():
    """low red kart: nose with bumper, side pods, seat with a high back, engine behind, white stripe"""
    b = .3
    m = Model("RaceKart", b)
    p = m.part("Mesh", (-11, -1, -15), (11, 17, 15))
    p.put(p.rbox((0, 2.6, 0), (5.2, 1.1, 13), .6), "4a4658")
    nose = p.rbox((0, 4.2, -9.6), (5.4, 2.2, 4.8), 1.6)
    p.put(nose, RED)
    p.put((p.rbox((0, 5.4, -7.6), (4.2, 2.6, 3.4), 1.4) < 0) & (p.Y < 7.6), RED)
    p.put(p.rbox((0, 3, -13.6), (8.4, 1, 1.2), .8), WHITE)
    p.put(p.rbox2((7.6, 3.8, -13.4), (1.1, 2.1, 1.4), .5), RED)
    pod = p.rbox2((7.4, 3.8, 0), (2.4, 2.1, 5.2), 1.2)
    p.put(pod, RED)
    p.paint((pod < 0) & (np.abs(p.Y - 3.5) < .6), WHITE)
    p.put(p.rbox2((5.2, 3.6, 0), (1.2, 1.2, 9), .4), DEEP)
    tub = p.rbox((0, 4, 1), (5, 2.4, 8), 1.2)
    p.put(tub, DEEP)
    p.cut(p.box2(0, 3.6, 3.6, 12, -5, 6))
    p.put(p.box2(0, 3.6, 2.6, 3.6, -5, 6), "3a3648")
    seat = p.rbox((0, 8.4, 7.4), (4.4, 5.6, 1.7), 1.3)
    p.put(seat, INK)
    p.paint((seat < 0) & (p.Z < 6.6) & (p.A < 2.6), "5a5470")
    p.paint((seat < 0) & (p.Y > 12), RED)
    p.put(p.rbox2((4.4, 5.6, 3.6), (.9, 1.6, 3.6), .5), INK)
    p.put(p.cap((0, 6, -4.6), (0, 8.2, -2.4), .7), IRON)
    q = np.sqrt(p.X ** 2 + ((p.Y - 8.6) * .8 + (p.Z + 2) * .6) ** 2)
    n = np.abs((p.Y - 8.6) * .6 - (p.Z + 2) * .8)
    p.put((q < 3.4) & (q > 1.9) & (n < .7), INK)
    p.put((q < 1.1) & (n < .7), GOLD)
    p.put(p.rbox((0, 4.6, 11.4), (5, 2, 2.6), .8), STEEL)
    p.paint(p.box2(0, 5, 4, 5, 9, 14), IRON)
    p.put(p.rbox((0, 7.4, 11.2), (2.2, 1.2, 1.8), .6), RED)
    for x in (-3.4, 3.4):
        p.put(p.cap((x, 5.6, 12.6), (x, 6.4, 14.6), 1.2), STEEL)
        p.paint(p.box(x - .7, x + .7, 5.6, 7.2, 14, 15), INK, True)
    p.put(p.rbox((0, 3, 13.6), (7.6, 1, 1), .6), WHITE)
    p.paint((nose < 0) & (p.A < 1.1) & (p.Y > 5), WHITE)
    disc = (np.sqrt(p.X ** 2 + (p.Z + 9.6) ** 2) < 3.1) & (p.Y > 5)
    p.paint(disc, WHITE)
    p.paint(p.box2(2.6, 4.8, 3.6, 5, -15, -13.6) & (nose < 0), "fff3a8", True)
    p.put(p.box2(0, .9, 3, 5, -15, -13.4), GOLD)
    p.cut(p.Y < 1)
    for i, (n, z, r, w) in enumerate((("WheelF", -8.6, 3.3, 1.7), ("WheelB", 8.8, 3.9, 2.2))):
        for sg, tag in ((1, "R"), (-1, "L")):
            c = (sg * (8.6 if i == 0 else 8.8), r - .4, z)
            k = m.part(n + tag, (c[0] - 3, -1, z - 5), (c[0] + 3, 9, z + 5), pivot=c)
            q = np.sqrt((k.Y - c[1]) ** 2 + (k.Z - c[2]) ** 2)
            k.put((q < r) & (np.abs(k.X - c[0]) < w), "34303f")
            a = np.arctan2(k.Y - c[1], k.Z - c[2])
            k.paint((q > r - .9) & (np.floor(a / math.pi * 5) % 2 == 0), "4d475e")
            k.paint((q < 1.9) & (np.abs(k.X - c[0]) > w - 1), GOLD, True)
            k.paint((q < .8) & (np.abs(k.X - c[0]) > w - 1), DEEP, True)
    return m


def write(p, word, y, sc, colour):
    """letters on both faces, each read from its own side"""
    wide = sum(len(FONT[c][0]) + 1 for c in word) - 1
    for sg in (1, -1):
        k = np.zeros(p.X.shape, bool)
        u = -wide / 2
        for ch in word:
            w = len(FONT[ch][0])
            k |= pic(p.X * sg, p.Y, FONT[ch], (u + w / 2) * sc, y, sc)
            u += w + 1
        p.paint(k & (p.Z * sg > 0), colour, True)


def gate(name, word, body, dark, checker):
    def f():
        m, p = one(name, .8, (-33, 0, -5), (33, 42, 5))
        for x in (-28.4, 28.4):
            leg = p.rbox((x, 14, 0), (3.2, 15, 3.2), .8)
            p.put(leg, WHITE)
            p.paint((leg < 0) & (np.floor(p.Y / 4) % 2 == 0), body)
            p.put(p.rbox((x, 1.6, 0), (4.4, 1.8, 4.4), .8), "4a4658")
            p.put(p.rbox((x, 36.6, 0), (2.4, 2.4, 2.4), 2.2), GOLD)
        beam = p.rbox((0, 28.6, 0), (31.6, 6.2, 3.4), 1.6)
        p.put(beam, body)
        p.paint((beam < 0) & ((p.Y > 32.8) | (p.Y < 24.4)), dark)
        p.put((p.rbox((0, 28.6, 0), (23, 5, 4.4), .6) < 0), "2b2440")
        side = (beam < 0) & (p.A > 23.5) & (np.abs(p.Y - 28.6) < 4.2)
        p.paint(side, np.where((np.floor(p.X / 2) + np.floor(p.Y / 2)) % 2 == 0, 0xffffff, 0x2f2a3a) + 1 if checker else np.where(np.floor((p.A + p.Y) / 3) % 2 == 0, 0xffd23c, 0xff8a2a) + 1)
        write(p, word, 25, 1, GOLD if checker else "8dff5a")
        for x in np.linspace(-24, 24, 9):
            h = 4.6 - abs(x) * .06
            p.put(p.cap((x, 34, 0), (x, 34 + h, 0), 1.1), (GOLD, "ff5a8a", "5fd0ff")[int(abs(x) // 6) % 3])
        return m
    return f


def stand():
    """steps full of cheering blocks under a striped roof; the crowd looks to -z"""
    m, p = one("RaceStand", .8, (-20, 0, -11), (20, 30, 13))
    shirts = ("ff5a5a", "ffd23c", "5fd0ff", "8dff5a", "ff8fd0", "b58cff", "ff9f43", WHITE)
    skins = ("f3c7a0", "d29a6c", "8a5a3c", "ffe0c0")
    r = np.random.RandomState(4)
    for row in range(4):
        z0, y1 = -9 + row * 5, 4 + row * 4
        p.put(p.box(-19, 19, 0, y1, z0, z0 + 5), ("f4f6fc", "ff5a5a")[row % 2])
        p.paint(p.box(-19, 19, y1 - 1, y1, z0, z0 + 5), "5a6484")
        for i in range(8):
            if r.rand() < .12:
                continue
            x = -16.6 + i * 4.7 + (row % 2)
            c, s = shirts[r.randint(8)], skins[r.randint(4)]
            up = r.rand() < .45
            p.put(p.box(x - 1.6, x + 1.6, y1, y1 + 3, z0 + 1, z0 + 4), c)
            p.put(p.box(x - 1.2, x + 1.2, y1 + 3, y1 + 5.6, z0 + 1.2, z0 + 3.8), s)
            p.paint(p.box(x - 1.2, x + 1.2, y1 + 5, y1 + 6, z0 + 1, z0 + 4), ("3a2a22", "ffd23c", "7a4a2c", "ff5a5a")[r.randint(4)])
            for q in (-.7, .7):
                p.paint((np.abs(p.X - x - q) < .5) & (np.abs(p.Y - y1 - 4.4) < .6) & (np.abs(p.Z - z0 - 1.5) < .6), INK, True)
            if up:
                for q in (-1.9, 1.9):
                    p.put(p.box(x + q - .6, x + q + .6, y1 + 1.6, y1 + 6, z0 + 2, z0 + 3.4), s)
    for x in (-18.4, 18.4):
        p.put(p.box(x - .8, x + .8, 0, 27, 10, 12), "e7ebf6")
    roof = (np.abs(p.Y - (27.4 + (10 - p.Z) * .09)) < 1) & (p.A < 20) & (p.Z > -6)
    p.put(roof, np.where(np.floor((p.X + 100) / 4) % 2 == 0, 0xff4d4d, 0xffffff) + 1)
    return m


def arrow(name, way):
    def f():
        m, p = one(name, .7, (-7, 0, -2), (7, 13, 2))
        p.put(p.box2(3, 4.4, 0, 6, -.6, 1), "8790a6")
        board = p.rbox((0, 8, 0), (6.6, 4.6, 1.2), .8)
        p.put(board, "ff3f3a")
        for k in (-3, 1.6):
            d = (p.X * way - k) + np.abs(p.Y - 8)
            p.paint((board < 0) & (np.abs(d - 1) < 1.3) & (np.abs(p.Y - 8) < 3.4), WHITE, True)
        return m
    return f


def ramp():
    """wedge the kart drives up; the low end is at +z, the lip at the origin"""
    m, p = one("RaceRamp", .5, (-12, 0, 0), (12, 8, 27))
    top = 6.5 * (1 - p.Z / 26)
    p.put((p.Y < top) & (p.A < 11.6), "3f7bff")
    face = (p.Y > top - 1.4) & (p.A < 9.6)
    p.paint(face & (np.floor((p.Z - np.abs(p.X) * .7 + 60) / 3.4) % 2 == 0), "ffd23c")
    p.paint(face & (np.floor((p.Z - np.abs(p.X) * .7 + 60) / 3.4) % 2 == 1), "ff8a2a")
    p.paint((p.A > 9.6), "ffffff")
    p.paint((p.A > 9.6) & (np.floor(p.Z / 3) % 2 == 0), "ff4d4d")
    return m


def barrel():
    """two stacked tyres with a striped barrel: hop over it"""
    m, p = one("RaceBlock", .4, (-9, 0, -5), (9, 8, 5))
    r = np.sqrt((p.Y - 3.8) ** 2 + p.Z ** 2)
    p.put((r < 3.9) & (p.A < 8.4), "ff8a2a")
    p.paint((r < 4) & (np.floor((p.X + 90) / 3) % 2 == 0), WHITE)
    p.put((r < 4.3) & ((np.abs(p.A - 7.6) < .7) | (p.A < .7)), "5a5470")
    p.paint((r < 2.4) & (p.A > 7.6), "ffd23c")
    return m


def pad():
    m, p = one("RacePad", .5, (-9, 0, -9), (9, 1, 9))
    p.put(p.box2(0, 8, 0, 1, -8, 8), "1f5fe0")
    for z in (-6, 0, 6):
        d = p.Z - z - np.abs(p.X) * .6 + 1.6
        p.paint((np.abs(d) < 1.7) & (p.A < 6.8), "7ff4ff", True)
    p.paint((p.A > 7) | (np.abs(p.Z) > 7), WHITE)
    return m


def goo():
    m, p = one("RaceGoo", .5, (-9, 0, -8), (9, 2, 8))
    a = np.arctan2(p.Z, p.X)
    r = np.hypot(p.X / 8, p.Z / 6.6)
    d = r - .84 - .12 * np.sin(a * 5 + 1) - .05 * np.sin(a * 9)
    p.put((d < 0) & (p.Y < 1), "52cf32")
    p.put((d < -.24) & (p.Y < 2), "79ee4c")
    for x, z, s in ((-3, -2, 1.5), (3.4, 1.4, 1.1), (0, 3, .8)):
        p.paint((np.hypot(p.X - x, p.Z - z) < s) & (d < -.1), "d9ffb0", True)
    return m


ALL = dict(RaceKart=kart, RaceStart=gate("RaceStart", "START", "2fae4a", "1f8a38", False), RaceFinish=gate("RaceFinish", "FINISH", "ff4d4d", "c9302f", True), RaceStand=stand,
           RaceArrowR=arrow("RaceArrowR", 1), RaceArrowL=arrow("RaceArrowL", -1), RaceRamp=ramp, RaceBlock=barrel, RacePad=pad, RaceGoo=goo)
