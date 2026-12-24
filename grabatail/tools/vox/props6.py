"""Scenery, obstacles and rolling things for City, Coral Reef, Toy Box and Myth Temple."""
import math

import numpy as np

from props1 import base, clump, one, trunk
from props2 import arch, g_basic, glove, roadbridge
from props3 import portal
from props5 import B, bands, column
from props5 import base as plinth
from vox import Model, hash3, mix, mul, pack

WHITE, INK = "fbf7ee", "2a2438"


def ring(p, axis="y"):
    a, b = dict(y=(p.X, p.Z), z=(p.X, p.Y), x=(p.Y, p.Z))[axis]
    return np.sqrt(a ** 2 + b ** 2)


def brickwork(p, cols, h=2, w=4):
    row = np.floor(p.Y / h)
    u = np.where(np.abs(p.X) * 1. > np.abs(p.Z) * 1., p.Z, p.X)
    k = hash3(np.floor((u + row % 2 * w / 2) / w), row, 0, 3)
    return np.select([k < .34, k < .7], [pack(cols[0]), pack(cols[1])], pack(cols[2]))


def windows(p, x0, x1, y0, y1, z, step, size, glass, frame, lit="ffe48a", seed=1):
    """rows of windows on both faces of a block that runs from -z to z"""
    u = np.floor((p.X - x0) / step[0])
    v = np.floor((p.Y - y0) / step[1])
    fu, fv = (p.X - x0) - u * step[0], (p.Y - y0) - v * step[1]
    area = (p.X > x0) & (p.X < x1) & (p.Y > y0) & (p.Y < y1) & (np.abs(p.Z) > z - 1)
    pane = area & (fu > (step[0] - size[0]) / 2) & (fu < (step[0] + size[0]) / 2) & (fv > (step[1] - size[1]) / 2) & (fv < (step[1] + size[1]) / 2)
    edge = area & (fu > (step[0] - size[0]) / 2 - 1) & (fu < (step[0] + size[0]) / 2 + 1) & (fv > (step[1] - size[1]) / 2 - 1) & (fv < (step[1] + size[1]) / 2 + 1)
    p.paint(edge, frame, True)
    on = hash3(u, v, np.sign(p.Z), seed) > .62
    p.paint(pane, np.where(on, pack(lit), pack(glass)), True)


def sidewin(p, z0, z1, y0, y1, x, step, size, glass, frame, lit="ffe48a", seed=2):
    u = np.floor((p.Z - z0) / step[0])
    v = np.floor((p.Y - y0) / step[1])
    fu, fv = (p.Z - z0) - u * step[0], (p.Y - y0) - v * step[1]
    area = (p.Z > z0) & (p.Z < z1) & (p.Y > y0) & (p.Y < y1) & (p.A > x - 1)
    pane = area & (np.abs(fu - step[0] / 2) < size[0] / 2) & (np.abs(fv - step[1] / 2) < size[1] / 2)
    edge = area & (np.abs(fu - step[0] / 2) < size[0] / 2 + 1) & (np.abs(fv - step[1] / 2) < size[1] / 2 + 1)
    p.paint(edge, frame, True)
    on = hash3(u, v, np.sign(p.X), seed) > .62
    p.paint(pane, np.where(on, pack(lit), pack(glass)), True)


def tower(name, wall, trim, roof, tall, seed, tank=False):
    """brick house with a shop floor, window rows, a cornice and things on the roof"""
    def f():
        m, p = one(name, 1.0, (-14, 0, -12), (14, tall + 18, 12))
        p.put(p.box(-11, 11, 0, tall, -9, 9), brickwork(p, wall))
        p.put(p.box(-12, 12, 0, 2, -10, 10), trim)
        p.put(p.box(-12, 12, 10, 12, -10, 10), trim)
        windows(p, -11, 11, 13, tall - 3, 9, (7.34, 8), (4, 5), "5fb4ee", WHITE, seed=seed)
        sidewin(p, -9, 9, 13, tall - 3, 11, (9, 8), (4, 5), "5fb4ee", WHITE, seed=seed + 1)
        p.paint((p.Y > 3) & (p.Y < 9) & (np.abs(p.Z) > 8) & (p.A > 3) & (p.A < 10), "8fd8ff", True)
        p.paint((p.Y > 2) & (p.Y < 9) & (np.abs(p.Z) > 8) & (p.A < 2), roof, True)
        for s in (1, -1):
            for k in range(3):
                z = s * (9.5 + k)
                p.put((p.A < 11) & (np.abs(p.Z - z) < .6) & (p.Y > 11 - k * 1.1 - 1) & (p.Y < 12 - k * 1.1), np.where(np.floor((p.X + 32) / 2) % 2 == 0, pack(roof), pack(WHITE)))
        p.put(p.box(-13, 13, tall, tall + 2, -11, 11), trim)
        p.put(p.box(-12, 12, tall + 2, tall + 3, -10, 10), roof)
        p.cut(p.box(-11, 11, tall + 2, tall + 4, -9, 9))
        if tank:
            for x in (-7, -2):
                for z in (-3, 3):
                    p.put(p.box(x - .5, x + .5, tall + 2, tall + 7, z - .5, z + .5), "5f4a3a")
            r = np.sqrt((p.X + 4.5) ** 2 + p.Z ** 2)
            p.put((r < 5) & (p.Y > tall + 6) & (p.Y < tall + 13), np.where(np.floor(np.arctan2(p.Z, p.X + 4.5) * 5) % 2 == 0, pack("b5763b"), pack("a3672f")))
            p.put((r < 5.6 - (p.Y - tall - 13) * 1.1) & (p.Y >= tall + 13), "e2574c")
        else:
            p.put(p.box(-8, -3, tall + 2, tall + 6, -4, 2), "b9c0cf")
            p.paint(p.box(-8, -3, tall + 3, tall + 5, -5, 3) & (np.floor(p.Y) % 2 == 0), "8d95a8", True)
            p.put(p.box(4, 9, tall + 2, tall + 7, 0, 5), roof)
        return m
    return f


def glasshouse():
    m, p = one("GlassTower", 1.2, (-12, 0, -12), (12, 62, 12))
    p.put(p.box(-9, 9, 0, 52, -9, 9), "3f8fe0")
    k = (np.floor(p.Y / 4) + np.floor((p.X + p.Z + 64) / 6)) % 3
    p.paint(p.box(-9, 9, 4, 51, -9, 9), np.select([k == 0, k == 1], [pack("63b4f5"), pack("4aa0ee")], pack("3f8fe0")), True)
    p.paint(((p.A > 8) & (np.abs(p.Z) > 8)) | (np.floor(p.Y) % 8 == 0) & (p.Y > 4), WHITE)
    p.put(p.box(-10, 10, 0, 3, -10, 10), "d9dde8")
    p.put(p.box(-10, 10, 51, 53, -10, 10), "d9dde8")
    p.put(p.box(-5, 5, 53, 57, -5, 5), "d9dde8")
    p.put(p.box(-.6, .6, 57, 61, -.6, .6), "ff5a4d")
    p.paint((p.Y > 3) & (p.Y < 9) & (p.A < 3), "ffd23c", True)
    return m


def cafe():
    m, p = one("Cafe", .9, (-19, 0, -15), (19, 30, 14))
    p.put(p.box(-16, 16, 0, 16, -10, 12), brickwork(p, ("ff9a6b", "f58a5a", "ffab80")))
    p.put(p.box(-17, 17, 0, 2, -11, 13), "7a5140")
    p.put(p.box(-17, 17, 16, 18, -11, 13), WHITE)
    p.put(p.box(-13, -3, 4, 12, -11, -9), "8fe0ff", True)
    p.put(p.box(3, 13, 2, 13, -11, -9), "7a5140")
    p.paint(p.box(4, 12, 3, 12, -12, -8), "8fe0ff", True)
    p.paint((p.Z < -9) & (np.abs(p.X - 8) < .7) & (p.Y > 2) & (p.Y < 12), "7a5140", True)
    for k in range(4):
        p.put(p.box(-16, 16, 14 - k, 15 - k, -12 - k, -10 - k), bands(p.X + 32, ("e8433a", WHITE), 3))
    # cup on the roof
    r = np.sqrt(p.X ** 2 + (p.Z - 1) ** 2)
    p.put((r < 5.4) & (p.Y > 18) & (p.Y < 26), WHITE)
    p.paint((r < 5.6) & (p.Y > 21) & (p.Y < 23), "e8433a")
    p.put((r < 4.2) & (p.Y > 25) & (p.Y < 26.4), "7a4a2a", True)
    q = np.sqrt((p.X - 6.4) ** 2 + (p.Y - 22) ** 2)
    p.put((q < 3.2) & (q > 1.7) & (np.abs(p.Z - 1) < 1) & (p.X > 5), WHITE)
    for x in (-1.6, 1.6):
        p.put(p.chain([(x, 26, 1), (x + 1, 27.4, 1), (x, 29, 1)], (.7, .7, .5)), "e6e9f2", True)
    return m


def bus():
    m, p = one("Bus", .8, (-9, 0, -22), (9, 18, 22))
    p.put(p.rbox((0, 9, 0), (7.4, 6.6, 20), 1.6) < -.02, "ffc531")
    p.paint((p.Y < 6) & (p.Y > 4.8), "e8433a")
    p.paint((p.Y > 9) & (p.Y < 13) & (p.A > 6) & (np.floor((p.Z + 40) / 1) % 6 > 0) & (np.abs(p.Z) < 18), "5fc4f5", True)
    p.paint((p.Y > 8) & (p.Y < 13.4) & (p.A < 6) & (np.abs(p.Z) > 18), "5fc4f5", True)
    p.paint((p.Y > 14.4), "fff2c8")
    p.put(p.box2(4, 6, 5, 7, -21, -19), "fff6c0", True)
    p.put(p.box2(4, 6, 5, 7, 19, 21), "e8433a", True)
    p.put(p.box2(0, 7, 2.6, 4, -21, 21), "4a4658")
    for z in (-12, 12):
        q = np.sqrt((p.Y - 3) ** 2 + (p.Z - z) ** 2)
        p.cut((q < 3.9) & (p.A > 5))
        p.put((q < 3.2) & (p.A > 5) & (p.A < 8), INK)
        p.paint((q < 1.5) & (p.A > 6), "c9cfdc", True)
    return m


def car(name, body, dark, taxi=False):
    def f():
        m, p = one(name, .55, (-9, 0, -18), (9, 16, 18))
        p.put(p.rbox((0, 5.6, 0), (7.6, 3.2, 16), 1.8) < -.02, body)
        p.put(p.rbox((0, 10, 1), (6.4, 3.8, 8.4), 1.8) < -.02, body)
        p.paint((p.Y > 8.6) & (p.Y < 12.4) & (p.A > 5.3) & (p.Z > -5.6) & (p.Z < 7.6) & (np.abs(p.Z - 1) > .8), "7fd4ff", True)
        p.paint((p.Y > 8.6) & (p.Y < 12.4) & (p.A < 5.4) & ((p.Z < -4) | (p.Z > 7)), "7fd4ff", True)
        p.paint((p.Y < 4) & (p.Y > 2), dark)
        p.put(p.box2(3.6, 6.4, 5, 7, -17, -14), "fff6c0", True)
        p.put(p.box2(3.6, 6.4, 5, 7, 14, 17), "ff4d4d", True)
        p.put(p.box2(0, 7, 2.4, 4, -17, -14) | p.box2(0, 7, 2.4, 4, 14, 17), "d9dde8")
        p.put(p.box2(0, 2.6, 5, 6.4, -17, -14), "4a4658", True)
        if taxi:
            p.put(p.box2(0, 2.6, 13, 15, 0, 2), WHITE, True)
            p.paint((p.Y > 5.4) & (p.Y < 7) & (p.A > 6.4), bands(p.Z + 64, (INK, WHITE), 1), True)
        for z in (-9.6, 9.6):
            q = np.sqrt((p.Y - 3) ** 2 + (p.Z - z) ** 2)
            p.cut((q < 3.8) & (p.A > 5.4))
            p.put((q < 3.1) & (p.A > 5.2) & (p.A < 8), INK)
            p.paint((q < 1.5) & (p.A > 6.6), "d9dde8", True)
        return m
    return f


def light():
    """traffic light on a long arm; the lamps are parts of the game"""
    m, p = one("TrafficLight", .6, (-5, 0, -4), (24, 34, 4))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((r < 2.6) & (p.Y < 2), "4a4658")
    p.put((r < 1.1) & (p.Y < 32), "565f78")
    p.put(p.box(0, 21, 30, 32, -1, 1), "565f78")
    p.put(p.box(15, 22, 13, 31, -2.4, 2.4), "ffc531")
    p.paint(p.box(15, 22, 13, 31, -4, 4) & (np.abs(p.X - 18.5) > 2.8), "e0a91c")
    for y in (17, 22, 27):
        p.paint((np.sqrt((p.X - 18.5) ** 2 + (p.Y - y) ** 2) < 2.2), INK, True)
    return m


def lamp():
    m, p = one("StreetLamp", .5, (-5, 0, -5), (5, 30, 5))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((r < 2.6) & (p.Y < 3), "3b5a78")
    p.put((r < 1) & (p.Y < 22), "4a6f92")
    p.put((r < 1.8) & (np.abs(p.Y - 8) < .6), "3b5a78")
    p.put((r < 3.2) & (p.Y > 21) & (p.Y < 27), "fff0a8", True)
    p.paint((r < 3.4) & ((p.A > 2) | (np.abs(p.Z) > 2)) & (p.A < 1), "3b5a78", True)
    p.put((r < 4.2 - (p.Y - 27) * 1.2) & (p.Y >= 27), "3b5a78")
    p.put((r < 3.8) & (p.Y > 20) & (p.Y < 21.4), "3b5a78")
    return m


def planter():
    m, p = one("CityTree", .8, (-9, 0, -9), (9, 26, 9))
    p.put(p.box(-5, 5, 0, 4, -5, 5), "d9dde8")
    p.paint((p.Y > 2.9), "b9c0cf")
    p.cut(p.box(-4, 4, 3, 5, -4, 4))
    p.put(p.box(-4, 4, 2, 3.4, -4, 4), "7a5140", True)
    p.put(p.chain([(0, 3, 0), (.4, 13, 0)], (1.2, .9)), "8a5a38")
    G = ("2f9a2c", "3dbb38", "57d44e", "86ea74")
    clump(p, (0, 17, 0), (7, 6, 7), G, 3)
    clump(p, (-2, 22, 1), (4.4, 3.6, 4.4), G, 5)
    return m


def post():
    m, p = one("Mailbox", .45, (-5, 0, -5), (5, 14, 5))
    p.put(p.box2(2.4, 3.6, 0, 3, -3, 3), "27407e")
    p.put(p.box(-4, 4, 2, 9, -3.4, 3.4), "3f6fe0")
    p.put((np.sqrt(((p.Y - 9)) ** 2 + (p.Z) ** 2) < 3.4) & (p.A < 4) & (p.Y >= 9), "3f6fe0")
    p.paint((p.Y > 8) & (p.Y < 9), "27407e")
    p.paint((p.Z < -2) & (p.A < 2.6) & (np.abs(p.Y - 9.8) < .8), INK, True)
    p.paint((p.Z < -2) & (p.A < 2) & (np.abs(p.Y - 5.4) < 1.4), WHITE, True)
    return m


def stand():
    """hot dog cart with a parasol"""
    m, p = one("Snackcart", .6, (-11, 0, -9), (11, 26, 9))
    p.put(p.box(-8, 8, 4, 11, -5, 5), "e8433a")
    p.paint((p.Y > 9.8), WHITE)
    p.paint((p.Y > 5) & (p.Y < 9) & (np.abs(p.Z) > 4) & (np.floor((p.X + 32) / 2) % 2 == 0), "ffd23c")
    for x in (-5, 5):
        q = np.sqrt((p.X - x) ** 2 + (p.Y - 2.6) ** 2)
        p.put((q < 2.7) & (np.abs(p.Z) > 4) & (np.abs(p.Z) < 6.4), INK)
        p.paint((q < 1.2) & (np.abs(p.Z) > 5), "d9dde8", True)
    p.put(p.cap((-3.4, 13, -1), (3.4, 13, -1), 1.7), "f2b45c")
    p.put(p.cap((-4.4, 14, -1), (4.4, 14, -1), 1), "c8442e")
    p.put((np.sqrt(p.X ** 2 + (p.Z - 2) ** 2) < .8) & (p.Y > 10) & (p.Y < 22), "d9dde8")
    r = np.sqrt(p.X ** 2 + (p.Z - 1) ** 2)
    p.put((r < 9 - np.maximum(p.Y - 19, 0) * 2) & (p.Y > 18) & (p.Y < 24), np.where(np.floor((np.arctan2(p.Z - 1, p.X) + math.pi) / math.pi * 4) % 2 == 0, pack("ffd23c"), pack("e8433a")))
    return m


def cone():
    m, p = one("ObCone", .6, (-13, 0, -5), (13, 12, 5))
    for x, z in ((-8, 1), (0, -1), (8, 1)):
        r = np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2)
        p.put(p.box(x - 3.4, x + 3.4, 0, 1.4, z - 3.4, z + 3.4), "3a3f55")
        p.put((r < 3 - p.Y * .22) & (p.Y > 1) & (p.Y < 11), np.where((p.Y > 4) & (p.Y < 6) | (p.Y > 7.6) & (p.Y < 9), pack(WHITE), pack("ff7a1f")))
    return m


def dustbin():
    m, p = one("ObBin", .6, (-9, 0, -6), (9, 17, 6))
    for x, y, c, d in ((-4, 12, "8fa0b8", "7888a0"), (4.4, 10, "4fbf6a", "3da658")):
        r = np.sqrt((p.X - x) ** 2 + p.Z ** 2)
        a = np.floor(np.arctan2(p.Z, p.X - x) * 3.2)
        p.put((r < 3.6 + p.Y * .05) & (p.Y < y), np.where(a % 2 == 0, pack(c), pack(d)))
        p.put((r < 4.8) & (p.Y > y) & (p.Y < y + 1.6), d)
        p.put((r < 1.2) & (p.Y > y) & (p.Y < y + 3), c)
        p.paint((r < 5) & (np.abs(p.Y - y * .5) < .7) & (p.Y < y), d)
    p.put(p.cap((-6.6, 13.4, -3), (-8, 9, -4.6), .9, .6), "ffe169")
    return m


def hydrant():
    m, p = one("ObHydrant", .55, (-7, 0, -6), (7, 15, 6))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((r < 4.2) & (p.Y < 1.6), "c9302b")
    p.put((r < 3) & (p.Y < 10), "f0443c")
    p.put((r < 3.8) & (p.Y > 8.6) & (p.Y < 10), "c9302b")
    p.put(p.ell((0, 10, 0), (3.2, 3.2, 3.2)), "f0443c")
    p.put((r < 1.1) & (p.Y > 12) & (p.Y < 14), "ffd23c")
    p.put(p.cap((-5, 6, 0), (5, 6, 0), 1.5), "ffd23c")
    p.put(p.cap((0, 6, 0), (0, 6, -4.4), 1.9), "ffd23c")
    p.paint((p.Z < -4) & (np.sqrt(p.X ** 2 + (p.Y - 6) ** 2) < 1), INK, True)
    return m


def tyre():
    m, p = one("RollCity", .6, (-9, -9, -5), (9, 9, 5))
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    a = np.arctan2(p.Y, p.X)
    p.put((r < 8.6) & (r > 4) & (np.abs(p.Z) < 3.6), "34303f")
    p.paint((r > 7.6) & (np.floor(a * 6) % 2 == 0), "4c475c")
    p.paint((np.abs(p.Z) > 2.6) & (r > 5.6) & (r < 6.6), WHITE, True)
    p.put((r < 4.4) & (np.abs(p.Z) < 2.4), "c9cfdc")
    p.paint((r < 4) & (np.floor(a / math.pi * 5) % 2 == 0) & (r > 1.6), "8d95a8")
    p.put((r < 1.4) & (np.abs(p.Z) < 3.4), "ffd23c")
    return m


# ---- reef

def branch(name, cols, seed=1, h=14):
    def f():
        m, p = one(name, .7, (-10, 0, -10), (10, h + 6, 10))
        g = np.random.RandomState(seed)
        p.put(p.ell((0, .6, 0), (4.6, 2, 4.6)), cols[0])
        for i in range(7):
            t = i / 7 * 6.28 + g.uniform(-.3, .3)
            a, b = g.uniform(1, 3), g.uniform(4, 6.6)
            y = h * g.uniform(.55, 1)
            pts = [(math.cos(t) * .6, 0, math.sin(t) * .6), (math.cos(t) * a, y * .5, math.sin(t) * a), (math.cos(t) * b, y, math.sin(t) * b)]
            p.put(p.chain(pts, (1.5, 1.2, .9)), cols[1])
            p.put(p.ell(pts[2], (1.5, 1.5, 1.5)), cols[2], True)
            q = (math.cos(t + .9) * (a + 1.8), y * .74, math.sin(t + .9) * (a + 1.8))
            p.put(p.cap(pts[1], q, .9, .8), cols[1])
            p.put(p.ell(q, (1.2, 1.2, 1.2)), cols[2], True)
        return m
    return f


def tubes():
    m, p = one("TubeCoral", .8, (-8, 0, -8), (8, 20, 8))
    for x, z, h, r, c, d in ((0, 0, 17, 2.6, "b25cf0", "9142d6"), (-4, 1, 12, 2.2, "c97af8", "a55ae6"), (3.6, -2, 13, 2.2, "a34be6", "8436c8"), (2.4, 3.8, 8, 1.9, "c97af8", "a55ae6"), (-2, -4.4, 7, 1.8, "b25cf0", "9142d6")):
        q = np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2)
        p.put((q < r + (p.Y > h - 2) * .9) & (p.Y < h), np.where(np.floor(p.Y / 2) % 2 == 0, pack(c), pack(d)))
        p.cut((q < r - .9) & (p.Y > h - 3) & (p.Y < h + 1))
        p.paint((q < r) & (p.Y > h - 4) & (p.Y < h - 2.6), "ffe07a", True)
    return m


def brain():
    m, p = one("BrainCoral", .7, (-9, 0, -9), (9, 10, 9))
    p.put(p.ell((0, .6, 0), (7.6, 7.6, 7.6)), "ff9a4d")
    n = np.sin(p.X * .9 + np.sin(p.Z * .7) * 1.6) + np.sin(p.Z * .8 + np.sin(p.Y * .9) * 1.4)
    p.paint(np.abs(n) < .5, "e06a24")
    p.paint(n > 1.2, "ffc07a")
    return m


def kelp():
    m, p = one("Kelp", .7, (-7, 0, -7), (7, 34, 7))
    for x, z, h, s, c, d in ((0, 0, 32, 0, "2fbf6a", "7be88f"), (-3, 2, 24, 2, "1f9c5c", "4fd884"), (3, -2, 19, 4, "24ab62", "66e08a")):
        pts = [(x + math.sin(i * .9 + s) * 1.6, i * h / 6, z + math.cos(i * .8 + s) * 1.2) for i in range(7)]
        p.put(p.chain(pts, (1, .9, .9, .8, .8, .7, .5)), c)
        for i in range(1, 7):
            a = pts[i]
            k = 1 if i % 2 else -1
            p.put(p.cap(a, (a[0] + k * 3, a[1] + 2.2, a[2] + .4 * k), .9, .5), d)
    return m


def shell():
    m, p = one("Shell", .55, (-8, 0, -6), (8, 14, 6))
    a = np.arctan2(p.X, p.Y + .5)
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    lim = 11.4 + .8 * np.cos(a * 10)
    p.put((r < lim) & (np.abs(a) < 1.1) & (np.abs(p.Z) < 2.6 - r * .14 + .9 * (np.cos(a * 10) > 0)), np.where(np.cos(a * 10) > 0, pack("ffb3c8"), pack("ff86a8")))
    p.paint(r > lim - 1.4, "fff0f4")
    p.put(p.box(-3.4, 3.4, 0, 2.4, -1.6, 1.6), "ff86a8")
    return m


def searock():
    m, p = one("SeaRock", .9, (-10, 0, -9), (10, 14, 9))
    n = hash3(np.floor(p.X / 3), np.floor(p.Y / 3), np.floor(p.Z / 3), 6)
    d = np.minimum(p.ell((0, 1, 0), (8, 8, 7)), p.ell((4, 1, 3), (5, 5, 5)))
    p.put(d + (n > .7) * .8, "4c7fa6")
    p.paint(n > .55, "5b92ba")
    p.paint((p.Y > 6) & (n > .3), "63d9b0")
    for x, y, z in ((-5, 5, -5), (3, 6.4, -5)):
        for t in range(5):
            a = t * 1.257 + 1.57
            p.put(p.cap((x, y, z), (x + math.cos(a) * 2.2, y + math.sin(a) * 2.2, z), .8, .5), "ff7a3c", True)
    return m


def wreck():
    m, p = one("Shipwreck", 1.1, (-15, 0, -26), (15, 42, 26))
    W, W2, W3 = "9a6a3f", "86592f", "6a4526"
    k = np.clip((p.Z + 24) / 14, 0, 1) * np.clip((26 - p.Z) / 7, .4, 1)
    half = 10 * np.sqrt(k)
    hull = (p.A < half) & (p.Y < 12 + 5 * np.clip((-p.Z - 8) / 14, 0, 1) + 3 * (p.Z > 14)) & (p.A < half * (.45 + p.Y / 16)) & (np.abs(p.Z) < 24)
    p.put(hull, np.where(np.floor(p.Y / 2) % 2 == 0, pack(W), pack(W2)))
    p.cut((p.A < half - 1.6) & (p.Y > 8) & (np.abs(p.Z) < 21))
    p.put((p.A < half - 1.2) & (p.Y > 7) & (p.Y < 9) & (np.abs(p.Z) < 21), np.where(np.floor((p.X + 32) / 2) % 2 == 0, pack("c08a55"), pack("ad7845")))
    p.cut(p.ell((10, 5, 6), (6, 4.6, 5)))
    p.cut(p.ell((-10, 9, -6), (5, 3.6, 3.6)))
    p.put(p.box(-1, 1, 6, 38, -3, -1), W3)
    p.put(p.box(-9, 9, 28, 30, -3, -1), W3)
    p.put((p.A < 8) & (p.Y > 15) & (p.Y < 28) & (np.abs(p.Z + 3.6 + np.sin(p.Y * .4)) < .9) & ~((p.X > 2) & (p.Y < 20 + p.X * .6)), np.where(np.floor(p.Y / 3) % 2 == 0, pack(WHITE), pack("7fd0e8")))
    p.put(p.box(-1, 1, 6, 22, 11, 13), W3)
    p.put(p.cap((0, 15, -23), (0, 20, -26), 1), W3)
    n = hash3(np.floor(p.X / 3), np.floor(p.Y / 3), np.floor(p.Z / 3), 12)
    p.paint((p.Y < 7) & (n > .72), "3fc58a")
    for x, y, z, c in ((9, 9, -2, "ff7a8c"), (-9, 5, 6, "ffc04a"), (8, 11, 12, "c97af8")):
        for t in range(4):
            a = t * 1.57 + .5
            p.put(p.cap((x, y, z), (x + math.cos(a) * 2, y + 3.4, z + math.sin(a) * 2), .9, .8), c)
    return m


def ruin():
    m, p = one("SeaRuin", 1.0, (-16, 0, -8), (16, 26, 8))
    for x, h in ((-11, 20), (0, 20), (11, 13)):
        r = np.sqrt((p.X - x) ** 2 + p.Z ** 2)
        a = np.arctan2(p.Z, p.X - x)
        p.put((r < 3) & (p.Y < h), np.where(np.floor(a * 3.2) % 2 == 0, pack("e6f2f0"), pack("c6dcdc")))
        p.put(p.box(x - 4, x + 4, 0, 2, -4, 4), "d4e6e4")
        if h > 15:
            p.put(p.box(x - 4, x + 4, h - 1, h + 1, -4, 4), "d4e6e4")
    p.put(p.box(-15, 4, 21, 25, -4, 4), "e6f2f0")
    p.paint((p.Y > 22) & (p.Y < 24) & (np.floor((p.X + 32) / 2) % 2 == 0) & (np.abs(p.Z) > 3), "7fc9d0")
    n = hash3(np.floor(p.X / 2), np.floor(p.Y / 2), np.floor(p.Z / 2), 4)
    p.paint((n > .8) & (p.Y < 14), "4fc79a")
    return m


def obcoral():
    m, p = one("ObCoral", .65, (-11, 0, -5), (11, 13, 5))
    p.put(p.ell((0, 0, 0), (9.4, 3, 3.6)), "e0486e")
    g = np.random.RandomState(4)
    for i in range(8):
        x = -8 + i * 2.3
        h = g.uniform(7, 11)
        z = g.uniform(-1.6, 1.6)
        p.put(p.chain([(x, 1, z), (x + g.uniform(-1, 1), h * .6, z), (x + g.uniform(-2, 2), h, z)], (1.5, 1.2, 1)), "ff5f86")
        p.put(p.ell((x + g.uniform(-1.6, 1.6), h, z), (1.5, 1.5, 1.5)), "ffc2d2", True)
    return m


def clam():
    m, p = one("ObClam", .7, (-10, 0, -7), (10, 12, 7))
    a = np.arctan2(p.Z - 4, p.X)
    wav = np.cos(p.X * 1.25)
    p.put(p.ell((0, 0, 0), (8.6, 4.4, 5.6)), np.where(wav > 0, pack("8f6af0"), pack("7450d8")))
    p.cut((p.Y > 3 + .9 * (wav > 0)))
    p.put(p.ell((0, 3, .6), (7, 1.6, 4)), "ff8fb4")
    lid = (p.ell((0, 5, 5), (8.6, 7, 3.4)) < 0) & (p.Y > 3)
    p.put(lid, np.where(wav > 0, pack("8f6af0"), pack("7450d8")))
    p.paint(lid & (p.Z < 3.4) & (p.Y > 4), "ffb8d0")
    p.put(p.ell((0, 5.4, -.6), (2.3, 2.3, 2.3)), "fffdf6", True)
    return m


def anchor():
    m, p = one("ObAnchor", .65, (-9, 0, -4), (9, 16, 4))
    c, d = "5b6b8c", "7487ab"
    p.put(p.cap((0, 2.4, 0), (0, 12, 0), 1.3), c)
    q = np.sqrt(p.X ** 2 + (p.Y - 9.6) ** 2)
    p.put((np.abs(q - 7) < 1.2) & (p.Y < 8.4) & (np.abs(p.Z) < 1.3), c)
    p.put(p.box2(5, 8.8, 7, 9, -1.6, 1.6), d)
    p.put(p.cap((-4.6, 11.4, 0), (4.6, 11.4, 0), 1.1), d)
    r = np.sqrt(p.X ** 2 + (p.Y - 13.6) ** 2)
    p.put((r < 2.3) & (r > 1) & (np.abs(p.Z) < 1), "ffc531")
    p.put(p.ell((0, 0, 0), (7, 2, 3.6)), "f7e2a8")
    n = hash3(np.floor(p.X / 2), np.floor(p.Y / 2), 0, 5)
    p.paint((n > .8) & (p.Y > 2) & (p.Y < 11), "46c795")
    return m


def beachball():
    m, p = one("RollReef", .6, (-9, -9, -9), (9, 9, 9))
    r = np.sqrt(p.X ** 2 + p.Y ** 2 + p.Z ** 2)
    a = np.floor((np.arctan2(p.Y, p.X) + math.pi) / (2 * math.pi) * 6).astype(int) % 6
    p.put(r < 8.4, np.array([pack(c) for c in ("ff5a4d", WHITE, "ffd23c", WHITE, "36a9ff", WHITE)], np.int32)[a])
    p.paint(np.abs(p.Z) > 7.4, "ff5a4d")
    return m


# ---- toys

def pencil():
    m, p = one("Pencil", 1.1, (-6, 0, -6), (6, 46, 6))
    r = np.maximum(np.abs(p.X), np.abs(p.X) * .5 + np.abs(p.Z) * .87)
    p.put((r < 4) & (p.Y < 32), np.where(np.floor((np.arctan2(p.Z, p.X) + math.pi) / math.pi * 3) % 2 == 0, pack("ffc531"), pack("f5b01c")))
    p.put((r < 4.4) & (p.Y < 4), "ff7f9c")
    p.put((r < 4.4) & (p.Y > 4) & (p.Y < 7), bands(p.Y, ("c9cfdc", "9aa3b8"), 1))
    p.put((r < 4 - (p.Y - 32) * .32) & (p.Y >= 32) & (p.Y < 44), "f7d5a0")
    p.paint((p.Y > 40), "3f6fe0")
    return m


def crayon(name, c, d):
    def f():
        m, p = one(name, .8, (-5, 0, -5), (5, 22, 5))
        r = np.sqrt(p.X ** 2 + p.Z ** 2)
        p.put((r < 3.4) & (p.Y < 16), c)
        p.paint((p.Y > 3) & (p.Y < 13), d)
        p.paint((np.abs(p.Y - 4) < .6) | (np.abs(p.Y - 12) < .6), INK)
        p.put((r < 2.8 - (p.Y - 16) * .4) & (p.Y >= 16) & (p.Y < 21), c)
        return m
    return f


LETTERS = dict(A=("..X..", ".X.X.", "X...X", "XXXXX", "X...X", "X...X"), B=("XXXX.", "X...X", "XXXX.", "X...X", "X...X", "XXXX."), C=(".XXXX", "X....", "X....", "X....", "X....", ".XXXX"), T=("XXXXX", "..X..", "..X..", "..X..", "..X..", "..X.."), S=(".XXXX", "X....", ".XXX.", "....X", "....X", "XXXX."))


def letter(p, ch, cx, cy, half, z, col):
    """letter on the front and back of a block"""
    u = np.floor((p.X - cx + half * .72) / (half * 1.44) * 5).astype(int)
    v = np.floor((cy + half * .78 - p.Y) / (half * 1.56) * 6).astype(int)
    for r, row in enumerate(LETTERS[ch]):
        for c, k in enumerate(row):
            if k == "X":
                p.paint((np.abs(p.Z) > z - 1.1) & (v == r) & (np.where(p.Z < 0, 4 - u, u) == c), col, True)


def block(p, ch, cx, y, half, c, zc=0):
    p.put(p.rbox((cx, y + half, zc), (half, half, half), .8) < -.02, WHITE)
    e = (np.abs(p.X - cx) > half - 1.2).astype(int) + (np.abs(p.Z - zc) > half - 1.2) + (np.abs(p.Y - y - half) > half - 1.2)
    here = (np.abs(p.X - cx) < half + .1) & (np.abs(p.Y - y - half) < half) & (np.abs(p.Z - zc) < half + .1)
    p.paint(here & (e >= 2), c)
    if zc == 0:
        s = np.where(here, 1, 0)
        k = p.v.copy()
        letter(p, ch, cx, y + half, half, half, c)
        p.v[s == 0] = k[s == 0]


def blocks():
    m, p = one("ToyBlocks", 1.0, (-14, 0, -8), (14, 28, 8))
    block(p, "A", -6.4, 0, 6, "e8433a")
    block(p, "B", 6.4, 0, 6, "3f8fe0")
    block(p, "C", 0, 12, 6, "36b84a")
    return m


def small():
    m, p = one("ToyBlock", .8, (-7, 0, -7), (7, 14, 7))
    block(p, "S", 0, 0, 6, "ff8a1f")
    return m


def dice():
    m, p = one("Dice", 1.0, (-8, 0, -8), (8, 16, 8))
    p.put(p.rbox((0, 7, 0), (7, 7, 7), 2) < -.02, WHITE)
    for a, b in ((-3.4, 3.6), (0, 7), (3.4, 10.4)):
        p.paint((np.sqrt((p.X - a) ** 2 + (p.Y - b) ** 2) < 1.6) & (np.abs(p.Z) > 5.6), "e8433a", True)
    for a in (-3.2, 3.2):
        for b in (3.8, 10.2):
            p.paint((np.sqrt((p.Z - a) ** 2 + (p.Y - b) ** 2) < 1.6) & (p.A > 5.6), INK, True)
    p.paint((np.sqrt(p.X ** 2 + p.Z ** 2) < 2.2) & (p.Y > 12.6), "e8433a", True)
    return m


def rings():
    m, p = one("StackRings", 1.0, (-10, 0, -10), (10, 26, 10))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((r < 9) & (p.Y < 2), "f7e7c8")
    y = 2
    for i, c in enumerate(("e8433a", "ff8a1f", "ffd23c", "36b84a", "3f8fe0")):
        k = 8.6 - i * 1.1
        d = np.sqrt((r - k * .55) ** 2 + ((p.Y - y - 2) * 1.0) ** 2)
        p.put((r < k) & (p.Y > y) & (p.Y < y + 4) & ((np.abs(p.Y - y - 2) < 1.2) | (r < k - .8)), c)
        y += 4
    p.put(p.ell((0, y + 1, 0), (2.8, 2.8, 2.8)), "b25cf0")
    return m


def marbles():
    m, p = one("Marbles", .6, (-9, 0, -7), (9, 9, 7))
    for x, z, r, c, d in ((-4, 0, 3.8, "36a9ff", "d6f0ff"), (3.4, -2, 3, "ff5f86", "ffd6e0"), (3, 3.6, 2.4, "57d44e", "e0ffd6")):
        q = np.sqrt((p.X - x) ** 2 + (p.Y - r) ** 2 + (p.Z - z) ** 2)
        k = np.sin((p.X - x) * .9 + (p.Y - r) * .8 + np.sin((p.Z - z) * .7))
        p.put(q < r, np.where(k > .5, pack(d), pack(c)))
    return m


def castle():
    m, p = one("ToyCastle", 1.1, (-20, 0, -13), (20, 40, 13))
    A, B = ("ff8fb4", "ff7aa4", "ffa2c2"), "8fd0ff"
    p.put(p.box(-14, 14, 0, 16, -7, 7), brickwork(p, A, 3, 5))
    p.put(p.box(-14, 14, 16, 19, -7, 7) & (np.floor((p.X + 45) / 3) % 2 == 0), A[0])
    p.cut(p.box(-12, 12, 16, 20, -5, 5))
    for x in (-15, 15):
        r = np.sqrt((p.X - x) ** 2 + p.Z ** 2)
        p.put((r < 5) & (p.Y < 23), brickwork(p, A, 3, 5))
        p.put((r < 5.8) & (p.Y > 21) & (p.Y < 23), WHITE)
        p.put((r < 6 - (p.Y - 23) * .56) & (p.Y >= 23) & (p.Y < 34), np.where(np.floor(p.Y / 2) % 2 == 0, pack("5a8cf0"), pack("4a78dc")))
        p.put(p.box(x - .5, x + .5, 32, 38, -.5, .5), WHITE)
        p.put(p.box(x, x + 4, 35, 38, -.5, .5), "ffd23c")
        p.paint((np.abs(p.X - x) < 1.4) & (p.Y > 10) & (p.Y < 15), "5a3d80", True)
    d = (p.A < 4.4) & (p.Y < 8 + np.sqrt(np.maximum(0, 19 - p.X ** 2)))
    p.put(d & (np.abs(p.Z) < 8), "8a5a38")
    p.paint(d & (np.abs(p.Z) > 6.5) & (np.floor((p.X + 32) / 2) % 2 == 0), "6f4529")
    p.paint((p.A > 7) & (p.A < 11) & (p.Y > 7) & (p.Y < 12) & (np.abs(p.Z) > 6), B, True)
    return m


def duck():
    m, p = one("ToyDuck", 1.0, (-13, 0, -15), (13, 27, 15))
    Y, Y2 = "ffd531", "f7bf1a"
    p.put(p.ell((0, 7, 2), (10.6, 7, 12)), Y)
    p.cut(p.Y < 1)
    p.put((p.ell((0, 7, 2), (10.6, 7, 12)) < 0) & (p.Y < 2), Y2)
    p.put(p.ell((0, 18, -5), (7, 7, 7)), Y)
    p.put(p.ell2((9.6, 8, 3), (2.4, 4, 7)), Y2)
    p.put(p.cap((0, 9, 12), (0, 13, 14), 2.4, 1.2), Y)
    p.put(p.ell((0, 16.4, -12), (4, 1.8, 3)), "ff8a1f")
    p.paint((np.sqrt((p.A - 3.6) ** 2 + (p.Y - 20) ** 2) < 1.7) & (p.Z < -8), INK, True)
    p.paint((np.sqrt((p.A - 3.1) ** 2 + (p.Y - 20.8) ** 2) < .8) & (p.Z < -8), "ffffff", True)
    return m


def obblock():
    m, p = one("ObBlock", .65, (-9, 0, -6), (9, 12, 6))
    block(p, "T", 0, 0, 5, "3f8fe0")
    return m


def oneblock(p, x, y, c):
    p.put(p.rbox((x, y + 3, 0), (3, 3, 3), .6) < -.02, c)


def obdomino():
    m, p = one("ObDomino", .65, (-10, 0, -4), (10, 13, 4))
    for x, z, a in ((-6, 0, 2), (0, .6, 3), (6, -.4, 1)):
        p.put(p.rbox((x, 6, z), (2.6, 6, 1.6), .6) < -.02, WHITE)
        f = (np.abs(p.X - x) < 2.8)
        p.paint(f & (np.abs(p.Y - 6) < .5), INK, True)
        for k in range(a):
            p.paint(f & (np.sqrt((p.X - x) ** 2 + (p.Y - 9 - (k - (a - 1) / 2) * 2) ** 2) < .9), "e8433a", True)
        p.paint(f & (np.sqrt((p.X - x) ** 2 + (p.Y - 3) ** 2) < 1), "3f8fe0", True)
    return m


def domino():
    """giant stone that falls over the road"""
    m, p = one("Domino", 1.0, (-7, 0, -3), (7, 28, 3))
    p.put(p.rbox((0, 13, 0), (6.4, 13, 2.4), 1.4) < -.02, WHITE)
    p.paint((np.abs(p.Y - 13) < .7), INK, True)
    for x, y in ((-3, 5), (3, 5), (0, 8), (-3, 17), (3, 17), (-3, 22), (3, 22), (0, 19.6)):
        p.paint((np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2) < 1.5) & (np.abs(p.Z) > 1.4), "e8433a" if y > 13 else "3f8fe0", True)
    return m


def objack():
    m, p = one("ObJack", .6, (-8, 0, -8), (8, 14, 8))
    c = (0, 6.4, 0)
    for v, k in (((1, .3, .2), "ff5f86"), ((-.3, 1, .3), "ffd23c"), ((.2, -.3, 1), "36b8ff")):
        n = math.sqrt(sum(a * a for a in v))
        v = [a / n * 6 for a in v]
        a, b = [c[i] + v[i] for i in range(3)], [c[i] - v[i] for i in range(3)]
        p.put(p.cap(a, b, 1.1), k)
        p.put(p.ell(a, (1.8, 1.8, 1.8)), mul(k, .88))
        p.put(p.ell(b, (1.8, 1.8, 1.8)), mul(k, .88))
    p.put(p.ell(c, (2.2, 2.2, 2.2)), WHITE)
    return m


def toyball():
    m, p = one("RollToy", .6, (-9, -9, -9), (9, 9, 9))
    r = np.sqrt(p.X ** 2 + p.Y ** 2 + p.Z ** 2)
    p.put(r < 8.5, "e8433a")
    p.paint(p.Z > 0, "3f8fe0")
    p.paint(np.abs(p.Z) < 2, "ffd23c")
    q = np.sqrt(p.X ** 2 + p.Y ** 2)
    a = np.arctan2(p.Y, p.X)
    p.paint((np.abs(p.Z) > 3) & (q < 4.6 + 1.5 * np.cos(a * 5)) & (q < 5.4), WHITE)
    return m


# ---- myth

GOLD, GOLD2 = "ffc93a", "e8a31c"
RED, RED2 = "e0402f", "c23224"


def eave(p, w, d, y, up, c, c2, trim):
    """one curved temple roof: wide at the foot, corners swept up"""
    for k in range(up):
        t = k / up
        ww, dd = w * (1 - t * .62), d * (1 - t * .7)
        lift = np.floor(np.clip(np.abs(p.X) / w, 0, 1) ** 4 * 3 * (1 - t) + np.clip(np.abs(p.Z) / d, 0, 1) ** 4 * 1.4 * (1 - t))
        k0 = (p.A < ww) & (np.abs(p.Z) < dd) & (p.Y > y + k + lift) & (p.Y < y + k + lift + 1.6)
        p.put(k0, np.where(np.floor((np.where(p.A > np.abs(p.Z) * w / d, p.Z, p.X) + 64) / 2) % 2 == 0, pack(c), pack(c2)))
        if k == 0:
            p.paint(k0 & ((p.A > ww - 1.4) | (np.abs(p.Z) > dd - 1.4)), trim)


def shrine():
    m, p = one("Shrine", 1.1, (-22, 0, -18), (22, 42, 18))
    p.put(p.box(-19, 19, 0, 2, -15, 15), "cfd3de")
    p.put(p.box(-16, 16, 2, 4, -12, 12), "e3e6ee")
    p.put(p.box(-6, 6, 0, 2, -17, -15), "e3e6ee")
    p.put(p.box(-11, 11, 4, 14, -7, 7), "fff0d8")
    for x in (-12, -4, 4, 12):
        for z in (-8.5, 8.5):
            p.put((np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2) < 1.6) & (p.Y > 4) & (p.Y < 15), RED)
            p.put((np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2) < 2.1) & (p.Y > 4) & (p.Y < 5.4), GOLD)
    p.paint((p.A < 3) & (p.Y > 4) & (p.Y < 12) & (np.abs(p.Z) > 6), RED2, True)
    p.paint((p.A < 3) & (p.A > 2) & (p.Y > 4) & (p.Y < 12) & (np.abs(p.Z) > 6), GOLD, True)
    eave(p, 19, 14, 15, 7, "2f8f8a", "277a76", GOLD)
    p.put(p.box(-8, 8, 20, 27, -5, 5), "fff0d8")
    p.paint(p.box(-8, 8, 21, 26, -6, 6) & (np.floor((p.X + 32) / 2) % 2 == 0), RED)
    eave(p, 13, 10, 27, 7, "2f8f8a", "277a76", GOLD)
    p.put(p.cap((0, 33, 0), (0, 39, 0), 1.6, .6), GOLD)
    return m


def torii():
    m, p = one("Torii", 1.0, (-19, 0, -5), (19, 32, 5))
    for s in (-12, 12):
        r = np.sqrt((p.X - s + np.sign(s) * p.Y * .06) ** 2 + p.Z ** 2)
        p.put((r < 2) & (p.Y < 25), RED)
        p.put((r < 2.8) & (p.Y < 3), INK)
    p.put(p.box(-14, 14, 18, 20, -1.4, 1.4), RED2)
    lift = np.floor((p.X / 17) ** 4 * 3)
    p.put((p.A < 17) & (p.Y > 24 + lift) & (p.Y < 27 + lift) & (np.abs(p.Z) < 2.4), RED)
    p.put((p.A < 18) & (p.Y > 27 + lift) & (p.Y < 28.6 + lift) & (np.abs(p.Z) < 3), INK)
    p.put(p.box(-2.4, 2.4, 20, 24, -1.8, 1.8), GOLD)
    for x in (-7, 0, 7):
        p.put(p.cap((x - 3, 17.4, -1.6), (x + 3, 17.4, -1.6), .9), "f7e7c8")
        p.put(p.box(x - .9, x + .9, 13.6, 17, -2.2, -1), WHITE)
    return m


def maple(name, cols, seed):
    def f():
        m, p = one(name, .9, (-13, 0, -13), (13, 32, 13))
        base(p, 6, ("d9803a", "f0a04a"), 5, seed)
        trunk(p, 16, 2, 1.3, ("6a3f38", "5a342f", "7d4c42"), seed, 2)
        p.put(p.chain([(1.4, 11, 0), (6, 16, 2)], (1, .7)), "6a3f38")
        p.put(p.chain([(1.2, 12, 0), (-4, 17, -2)], (1, .7)), "6a3f38")
        clump(p, (1.6, 22, 0), (8, 5, 8), cols, seed)
        clump(p, (7, 18, 3), (5, 3.6, 5), cols, seed + 1)
        clump(p, (-5.4, 19, -3), (5.6, 4, 5.4), cols, seed + 2)
        clump(p, (0, 27, 1), (5, 3.4, 5), cols, seed + 3)
        return m
    return f


def lantern():
    m, p = one("StoneLantern", .7, (-6, 0, -6), (6, 18, 6))
    c, d = "b9bccb", "a3a6b8"
    p.put(p.box(-4, 4, 0, 2, -4, 4), d)
    p.put(p.box(-1.6, 1.6, 2, 8, -1.6, 1.6), c)
    p.put(p.box(-3.6, 3.6, 7, 9, -3.6, 3.6), d)
    p.put(p.box(-2.8, 2.8, 9, 13, -2.8, 2.8), c)
    p.paint((p.Y > 9.4) & (p.Y < 12.6) & ((p.A < 1.6) | (np.abs(p.Z) < 1.6)), "ffd45a", True)
    for k in range(4):
        w = 5.4 - k * 1.4
        p.put(p.box(-w, w, 13 + k, 14 + k, -w, w), d if k % 2 == 0 else c)
    n = hash3(np.floor(p.X), np.floor(p.Y), np.floor(p.Z), 3)
    p.paint((n > .86) & (p.Y < 8), "6fae5a")
    return m


def pillar():
    m, p = one("MythPillar", .9, (-6, 0, -6), (6, 30, 6))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    a = np.arctan2(p.Z, p.X)
    p.put(p.box(-5, 5, 0, 2, -5, 5), "e8dcc4")
    p.put((r < 3.4) & (p.Y < 24), np.where(np.floor((a + math.pi) * 2.6) % 2 == 0, pack("fff4de"), pack("e4d5b8")))
    p.put((r < 4) & ((np.abs(p.Y - 3) < 1) | (np.abs(p.Y - 22) < 1)), GOLD)
    p.put(p.box(-4.6, 4.6, 24, 26, -4.6, 4.6), "e8dcc4")
    p.put((r < 3) & (p.Y > 26) & (p.Y < 27), GOLD2)
    p.put(p.cap((0, 27, 0), (0, 29, 0), 2, .8), "ff8a2a", True)
    return m


def guardian():
    """seated stone lion on a plinth"""
    m, p = one("LionStatue", .8, (-8, 0, -10), (8, 25, 10))
    c, d, e = "d9c39a", "c4ab7e", "ecdcb8"
    p.put(p.box(-6, 6, 0, 5, -8, 8), "a3a6b8")
    p.paint((p.Y > 3.9) | (p.Y < 1), GOLD2)
    p.put(p.ell((0, 9, 2), (4.6, 5.6, 5.6)), c)
    p.put(p.ell2((3.6, 7, 4), (2.2, 3, 4)), d)
    p.put(p.cap((3, 11, -3), (3, 6, -5), 1.7), c)
    p.put(p.cap((-3, 11, -3), (-3, 6, -5), 1.7), c)
    p.put(p.box2(1.4, 4.6, 5, 7, -7.6, -3), e)
    g = p.ell((0, 17, -2), (5.6, 5.4, 4.4))
    n = np.sin(p.X * 1.5) * np.sin(p.Y * 1.5)
    p.put(g + (n > .2) * .7, d)
    p.put(p.rbox((0, 16.6, -4), (3.8, 3.4, 3.4), 1) < -.02, c)
    p.put(p.box2(0, 2.4, 14, 16.4, -8.6, -6), e)
    p.paint((p.Z < -8) & (p.A < 1) & (p.Y > 15.4), INK, True)
    p.paint((np.abs(p.A - 2.2) < .9) & (np.abs(p.Y - 18) < .9) & (p.Z < -6.4), GOLD, True)
    p.put(p.ell((0, 12, 8), (1.8, 3.4, 1.8)), d)
    return m


def urn():
    m, p = one("Urn", .6, (-6, 0, -6), (6, 14, 6))
    amphora(p, 0, 0)
    return m


def amphora(p, x, z, c="d9682e", d="2a2438", h=1):
    r = np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2)
    w = np.interp(p.Y, [0, 1, 4, 7, 9.4, 10.4, 12, 13], [2, 2, 3.8, 4.4, 2.6, 1.7, 1.9, 2.6])
    p.put((r < w) & (p.Y < 13), c)
    k = (r < w + .1) & (p.Y < 13)
    p.paint(k & (((p.Y > 3) & (p.Y < 4)) | ((p.Y > 8) & (p.Y < 9)) | (p.Y > 12)), d)
    p.paint(k & (p.Y > 5) & (p.Y < 7) & (np.floor(np.arctan2(p.Z - z, p.X - x) * 3) % 2 == 0), GOLD)


def oburn():
    m, p = one("ObUrn", .6, (-13, 0, -6), (13, 14, 6))
    amphora(p, -7.6, 0)
    amphora(p, 0, .8, "3f8f8a")
    amphora(p, 7.6, -.4)
    return m


def obpillar():
    """a pillar lying across the lane"""
    m, p = one("ObPillar", .7, (-13, 0, -5), (13, 10, 5))
    r = np.sqrt((p.Y - 4) ** 2 + p.Z ** 2)
    a = np.arctan2(p.Y - 4, p.Z)
    p.put((r < 3.7) & (p.A < 9), np.where(np.floor((a + math.pi) * 2.6) % 2 == 0, pack("fff4de"), pack("e4d5b8")))
    p.put((r < 4.2) & (p.A > 7) & (p.A < 8.6), GOLD)
    p.put((np.abs(p.Y - 4) < 4.4) & (np.abs(p.Z) < 4.2) & (p.X > 9) & (p.X < 11.4), "e8dcc4")
    n = hash3(np.floor(p.X / 2), np.floor(p.Y / 2), np.floor(p.Z / 2), 9)
    p.cut((p.X < -7.4) & (n > .5))
    p.paint((n > .84), "8fbf6a")
    return m


def obidol():
    m, p = one("ObIdol", .7, (-7, 0, -6), (7, 15, 6))
    p.put(p.box(-5.6, 5.6, 0, 2, -4.6, 4.6), "8f93a8")
    p.put(p.rbox((0, 8, 0), (4.8, 6, 3.8), 1.2) < -.02, "a9adc2")
    p.put(p.box(-5, 5, 10, 12, -4.8, 4), "8f93a8")
    p.put(p.box(-1.2, 1.2, 6, 11, -5.4, -3), "bfc3d6")
    p.paint((np.abs(p.A - 2.7) < 1.1) & (np.abs(p.Y - 8.8) < .9) & (p.Z < -3), "59f0ff", True)
    p.paint((p.A < 3.2) & (np.abs(p.Y - 4) < .8) & (p.Z < -3), INK, True)
    p.paint((p.A < 3.2) & (np.abs(p.Y - 4) < .8) & (p.Z < -3) & (np.floor(p.X + 32) % 2 == 0), WHITE, True)
    p.paint((p.A > 3.8) & (np.floor(p.Y) % 3 == 0), GOLD)
    return m


def gong():
    m, p = one("RollMyth", .6, (-9, -9, -4), (9, 9, 4))
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    p.put((r < 8.6) & (np.abs(p.Z) < 2), GOLD2)
    p.put((r < 7) & (np.abs(p.Z) < 2.8), GOLD)
    p.put((r < 2.6) & (np.abs(p.Z) < 3.6), "fff0a0")
    a = np.arctan2(p.Y, p.X)
    p.paint((np.abs(r - 5) < .8) & (np.floor(a * 4) % 2 == 0), RED)
    p.paint((r > 7.6) & (np.floor(a * 5) % 2 == 0), GOLD)
    return m


# ---- gates, tunnels, gloves

def star(p, x, y, z, r, c, depth=1.4):
    a = np.arctan2(p.X - x, p.Y - y)
    q = np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2)
    p.put((q < r * (.62 + .38 * np.cos(a * 5))) & (np.abs(p.Z - z) < depth), c)


def top_city(p):
    for x in (-29.5, 29.5):
        p.put(p.box(x - 2.4, x + 2.4, 23, 32, -1, 2.4), "ffc531")
        for y, c in ((25, "46d66a"), (27.6, "ffb52e"), (30.2, "ff4d4d")):
            p.put((np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2) < 1.3) & (p.Z > -2) & (p.Z < 3.4), c, True)


def top_reef(p):
    for x in (-29.5, 29.5):
        star(p, x, 26.6, .5, 4.6, "ff7a3c")
        p.put(p.ell((x, 26.6, .5), (1.4, 1.4, 2.2)), "ffd0a0")


def top_toy(p):
    for x, c in ((-29.5, "3f8fe0"), (29.5, "36b84a")):
        p.put(p.rbox((x, 26.4, .5), (3.4, 3.4, 3.4), .6) < -.02, c)
        star(p, x, 26.4, .5, 2.8, "fff2c8", 4)


def top_myth(p):
    for x in (-29.5, 29.5):
        p.put(p.ell((x, 25.4, .5), (3.2, 2.8, 3)), "ff6a1f")
        p.put(p.cap((x, 26, .5), (x + .8, 31, .5), 2.2, .5), "ff9a2a")
        p.put(p.cap((x, 25, -1), (x, 28, -1), 1.4, .5), "ffe382", True)


def c_city(p):
    for x, h, c in ((-7, 27.4, "5fb4ee"), (-3.4, 30.6, "ffc531"), (0, 33, "ff7a4a"), (3.6, 29.6, "7f8fd0"), (7, 26.8, "5fb4ee")):
        p.put(p.box(x - 1.7, x + 1.7, 24, h, -1.6, 1.6), c)
        p.paint(p.box(x - 1.7, x + 1.7, 25, h - .6, -3, 3) & (np.floor(p.Y) % 2 == 0) & (np.floor(p.X - x + 32) % 2 == 0), "fff2c8", True)


def c_reef(p):
    a = np.arctan2(p.X, p.Y - 23.5)
    r = np.sqrt(p.X ** 2 + (p.Y - 23.5) ** 2)
    p.put((r < 9 + .6 * np.cos(a * 12)) & (np.abs(a) < 1.2) & (np.abs(p.Z) < 2) & (p.Y > 24), np.where(np.cos(a * 12) > 0, pack("ffc2d2"), pack("ff86a8")))
    p.put(p.ell((0, 26, -2), (1.8, 1.8, 1.8)), "fffdf6", True)


def c_toy(p):
    p.put(p.rbox((0, 28, 0), (4.4, 4.2, 3), .8) < -.02, "ff5fa2")
    star(p, 0, 28, 0, 3.8, "ffe169", 4)
    for x, c in ((-9, "3f8fe0"), (9, "36b84a")):
        p.put(p.ell((x, 25.4, 0), (2.4, 2.4, 2.4)), c)


def c_myth(p):
    p.put(p.ell((0, 26.4, 0), (4.6, 3.6, 2.4)), "ff6a1f")
    for x, h, w in ((0, 34, 2.6), (-3.2, 30.8, 1.8), (3.2, 31.4, 1.8)):
        p.put(p.cap((x, 26, 0), (x * 1.3, h, 0), w, .5), "ff9a2a")
    p.put(p.ell((0, 26.6, -1.6), (2.2, 2.6, 1.8)), "ffe382", True)


def g_oven(p):
    p.put(p.rbox((0, -5, 0), (4.8, 4.2, 4.4), 1.8), "f0504a")
    p.put(p.ell((-5, -3.8, -1), (2, 3, 2)), "f0504a")
    p.paint((np.floor((p.X + p.Y + 60) / 2.4) % 2 == 0) ^ (np.floor((p.X - p.Y + 60) / 2.4) % 2 == 0), "e03a38")
    p.put(p.rbox((0, -.8, 0), (5, 1.4, 4.8), .8), "fff6ea")
    k = (np.sqrt((p.A - 1.1) ** 2 + (p.Y + 5) ** 2) < 1.4) | ((p.A + np.abs(p.Y + 6.4) < 2.4) & (p.Y > -8) & (p.Y < -5.4))
    p.put(k & (p.Z > -5.6) & (p.Z < -3), "ffffff", True)


def g_diver(p):
    p.put(p.rbox((0, -4, 0), (4.2, 3.2, 4), 1.2), "159fb8")
    for a in (-.9, -.3, .3, .9):
        p.put(p.cap((math.sin(a) * 3, -5, 0), (math.sin(a) * 9, -12, 0), 1.5, .8), "ffcf3a")
    web = (p.Y < -6) & (p.Y > -11) & (np.abs(p.Z) < .8) & (p.A < 2.4 + (-p.Y - 5) * .72)
    p.put(web & (p.v == 0), "4fd8ea")
    p.put(p.rbox((0, -.8, 0), (4.5, 1.3, 4.4), .8), "ffcf3a")
    p.paint((np.abs(p.Y + 3) < .6), "0d7f95")


def g_puppet(p):
    p.put(p.rbox((0, -5, -.6), (4.6, 3.6, 5), 1.8), "ff8a3c")
    p.put(p.rbox((0, -8.6, -1.4), (4.2, 1.6, 5.4), 1), "ff8a3c")
    p.paint((p.Y < -7) & (p.Y > -8.4) & (p.Z < 1), "8a1f3a", True)
    p.paint((np.floor((p.Y + 20) / 1.6) % 3 == 0) & (p.Y > -3), "ffe169")
    p.put(p.ell2((2.2, -2.6, -4.6), (2, 2, 1.6)), "ffffff", True)
    p.put(p.ell2((2.2, -2.8, -6), (.9, .9, .7)), "23222c", True)
    p.put(p.cap((-3, -1, 1), (-5, 3, 2), .8, .5), "e0402f")
    p.put(p.cap((0, -1, 1), (0, 4, 2), .8, .5), "e0402f")
    p.put(p.cap((3, -1, 1), (5, 3, 2), .8, .5), "e0402f")


def g_robot(p):
    p.put(p.rbox((0, -4.8, 0), (4.6, 3.6, 4.4), .8), "c3cde0")
    p.paint((np.abs(p.Y + 4.8) < .6) | (p.A < .6), "8d99b3")
    for x in (-3, 0, 3):
        p.put(p.box(x - 1.1, x + 1.1, -10.4, -7.6, -2.4, 2.4), "8d99b3")
        p.put(p.box(x - .7, x + .7, -9.6, -8.4, -3.4, -2), "46f0ff", True)
    p.put(p.rbox((0, -.8, 0), (5, 1.4, 4.8), .6), "ff6a3c")
    p.put(p.ell((0, -4.4, -4.6), (1.7, 1.7, 1)), "46f0ff", True)
    p.put(p.cap((5, -1, 0), (5.6, 4, 0), .7, .5), "8d99b3")
    p.put(p.ell((5.6, 4.4, 0), (1.1, 1.1, 1.1)), "ff4d4d", True)


def g_astro(p):
    p.put(p.rbox((0, -5, 0), (5, 4, 4.8), 2), "f6f8ff")
    p.put(p.ell((-5, -4, -1), (2, 2.8, 2)), "f6f8ff")
    p.paint((p.Y < -7.4) & (np.floor((p.X + 30) / 2) % 2 == 0), "d5dcf0")
    p.put(p.rbox((0, -.6, 0), (5.4, 1, 5.2), .6), "ff8a2a")
    p.put(p.rbox((0, 1.2, 0), (5, 1.2, 4.8), .8), "f6f8ff")
    p.put(p.box(-2, 2, -6, -3, -6, -4), "3b56d8", True)
    star(p, 0, -4.6, -5.6, 1.4, "ffe169", .9)


def g_dragon(p):
    row = np.floor((p.Y + 30) / 1.6)
    p.put(p.rbox((0, -4.4, 0), (4.8, 3.6, 4.6), 1.2), np.where((np.floor((p.X + 30 + (row % 2)) / 2) + row) % 2 == 0, pack("2fae6a"), pack("1f8f58")))
    for x in (-3.2, 0, 3.2):
        p.put(p.chain([(x, -7, -1), (x * 1.3, -10, -2), (x * 1.2, -12.4, -4.6)], (1.4, 1.1, .5)), "ffd23c")
    p.put(p.rbox((0, -.6, 0), (5.2, 1.2, 5), .8), "ffd23c")
    for y in (-6, -3, 0):
        p.put(p.cap((0, y, 4), (0, y + 1.6, 7.4), 1.2, .4), "ff6a3c")
    p.put(p.ell((0, -3.6, -4.8), (1.6, 1.6, 1)), "ff3f4f", True)


def g_phoenix(p):
    p.put(p.rbox((0, -4.6, 0), (4.6, 3.8, 4.4), 1.4), "ff5a24")
    p.paint(p.Y < -5, "ff8a2a")
    p.paint(p.Y < -7, "ffc93a")
    p.put(p.rbox((0, -1, 0), (4.9, 1.2, 4.7), .8), "ffe382")
    for i in range(9):
        t = i / 9 * 6.283
        x, z = math.cos(t), math.sin(t)
        h = 4.6 if i % 2 else 3
        p.put(p.chain([(x * 4, -1, z * 4), (x * 6, 1.6, z * 6), (x * 6.4, h, z * 6.4)], (1.4, 1.1, .5)), "ff8a2a" if i % 2 else "ffc93a")
    p.put(p.ell((0, -4.4, -4.6), (1.6, 2, 1)), "fff6c8", True)


# ---- training tools: same plinth as the bars, front is -z, studs are half bricks

def rope(name, cols, tie, posts, trim, top):
    """thick climbing rope between two posts with a bell under the beam"""
    def f():
        m, p = one(name, B, (-16, 0, -11), (16, 52, 11))
        plinth(p, posts[1], trim, "f3d9a4", "e8433a", "eacb8e")
        column(p, 11, 1.8, 2, 40, posts, trim, 3)
        p.put((p.A < 15) & (np.abs(p.Z) < 3) & (p.Y >= 40) & (p.Y < 43), posts[0])
        p.paint((p.Y >= 42) & (p.Y < 43), trim)
        a = np.arctan2(p.Z, p.X)
        r = np.sqrt(p.X ** 2 + p.Z ** 2)
        twist = np.floor((a / math.pi * 2 + p.Y * .5)) % 2 == 0
        p.put((r < 1.9) & (p.Y >= 3) & (p.Y < 40), np.where(twist, pack(cols[0]), pack(cols[1])))
        for y in (3, 12, 21, 30):
            p.put((r < 2.8) & (p.Y >= y) & (p.Y < y + 2), tie)
        top(p)
        return m
    return f


def r_bell(p):
    r = np.sqrt((p.X - 6) ** 2 + p.Z ** 2)
    p.put((r < np.interp(p.Y, [32, 34, 38, 40], [3.6, 2.8, 2.2, 1])) & (p.Y >= 32) & (p.Y < 40), "ffd23c")
    p.paint((r < 4) & (p.Y >= 32) & (p.Y < 33.5) & (p.X > 2), "e8a31c")
    p.put(p.ell((6, 31.4, 0), (1.1, 1.1, 1.1)), "7a5140")
    for x in (-11, 11):
        p.put(p.ell((x, 45, 0), (2.4, 2.4, 2.4)), "e8433a")


def r_gold(p):
    r = np.sqrt((p.X - 6) ** 2 + p.Z ** 2)
    p.put((r < np.interp(p.Y, [31, 34, 38, 40], [4, 3, 2.2, 1])) & (p.Y >= 31) & (p.Y < 40), "e0402f")
    p.paint((r < 4.4) & (p.Y >= 34) & (p.Y < 35.5) & (p.X > 1.6), GOLD)
    for x in (-11, 11):
        p.put(p.ell((x, 44.6, 0), (2.6, 2.4, 2.6)), "ff6a1f")
        p.put(p.cap((x, 45, 0), (x + .6, 50, 0), 1.8, .4), "ffc93a")
    p.put((p.A < 6) & (np.abs(p.Z) < 1.6) & (p.Y >= 43) & (p.Y < 48), GOLD)
    p.paint((p.A < 5) & (p.Y >= 44) & (p.Y < 47) & (np.floor(p.X + 32) % 2 == 0), RED, True)


def gymwall():
    m, p = one("GymWall", B, (-16, 0, -11), (16, 50, 11))
    plinth(p, "3b5a78", "ffd23c", "8fd0ff", "ff8a3c", "7cc2f5")
    p.put((p.A < 13) & (p.Y >= 2) & (p.Y < 44) & (p.Z > 0) & (p.Z < 5), np.where((np.floor((p.X + 64) / 6) + np.floor(p.Y / 6)) % 2 == 0, pack("9aa3b8"), pack("868fa6")))
    p.put((p.A < 14) & (p.Y >= 43) & (p.Y < 46) & (p.Z > -1) & (p.Z < 6), "3b5a78")
    p.paint((p.A < 14) & (p.Y >= 45) & (p.Y < 46), "ffd23c")
    g = np.random.RandomState(6)
    cs = ("ff5a4d", "ffd23c", "57d44e", "36a9ff", "ff7ab8")
    for i in range(7):
        for x in (-3, 3):
            y = 6 + i * 5.6 + (2.8 if x > 0 else 0)
            p.put(p.ell((x + g.uniform(-.8, .8), y, -.6), (1.9, 1.4, 1.6)), cs[(i * 2 + (x > 0)) % 5])
    for i in range(12):
        x = g.choice([-1, 1]) * g.uniform(6.5, 11)
        p.put(p.ell((x, 6 + i * 3.1, -.4), (1.5, 1.2, 1.3)), cs[i % 5])
    p.put((p.A < 4) & (p.Y >= 46) & (p.Y < 50) & (p.Z > 1) & (p.Z < 3), "ffffff")
    p.paint((p.A < 4) & (p.Y >= 46) & (p.Y < 50) & ((np.floor((p.X + 32) / 2) + np.floor(p.Y / 2)) % 2 == 0), INK, True)
    return m


def gymspin(name, post, trim, floor, cap):
    def f():
        m, p = one(name, B, (-16, 0, -16), (16, 44, 16))
        r = np.sqrt(p.X ** 2 + p.Z ** 2)
        a = np.arctan2(p.Z, p.X)
        p.put((r < 15) & (p.Y < 1), post[1])
        p.put((r < 14) & (p.Y >= 1) & (p.Y < 2), trim)
        p.paint((r < 13) & (p.Y >= 1), np.where(np.floor((a + math.pi) / math.pi * 6) % 2 == 0, pack(floor[0]), pack(floor[1])))
        p.put((r < 4) & (p.Y >= 2) & (p.Y < 5), trim)
        p.put((r < 2.2) & (p.Y >= 5) & (p.Y < 32), bands(p.Y, post, 3))
        p.put((r < 3.2) & (p.Y >= 30) & (p.Y < 32), trim)
        cap(p)
        return m
    return f


def s_cat(p):
    pass


def arm(name, cols, tip, spike):
    """the tail that turns on top of the post; pivot on the post, points to +x"""
    def f():
        m = Model(name, B)
        p = m.part("Mesh", (-9, 30, -8), (26, 48, 8))
        p.put(p.ell((0, 36, 0), (6, 5, 6)), cols[0])
        p.paint(np.floor((p.Y + 64) / 2) % 3 == 0, cols[1])
        pts = [(2, 36, 0), (9, 38, 0), (16, 37, 0), (22, 33, 0)]
        p.put(p.chain(pts, (3, 2.4, 2, 2)), np.where(np.floor((p.X + 64) / 2) % 3 == 0, pack(cols[1]), pack(cols[0])))
        tip(p)
        if spike:
            for x, y in ((3, 40), (8, 41.6), (13, 41), (18, 39)):
                p.put(p.cap((x, y - 1.6, 0), (x + .8, y + 2.4, 0), 1.3, .4), spike)
        p.put(p.ell2((2.2, 38.6, -4.6), (1.5, 1.7, 1.2)), "ffffff", True)
        p.put(p.ell2((2.2, 38.4, -5.6), (.8, .9, .7)), INK, True)
        return m
    return f


def tip_pom(p):
    p.put(p.ell((22.5, 32.6, 0), (3, 3, 3)), "fff2d6")


def tip_fire(p):
    p.put(p.ell((22.5, 32.6, 0), (2.8, 2.8, 2.8)), "ff6a1f")
    p.put(p.cap((22.5, 33, 0), (24, 38, 0), 1.8, .4), "ffc93a")


GATES = dict(City=(("ff8a5a", "f0703e", "3a3f55"), top_city), Reef=(("19c3d8", "12a8c0", "ff6f8a"), top_reef), Toy=(("ff6fb0", "f0559a", "3f8fe0"), top_toy), Myth=(("e0402f", "c23224", "e8a31c"), top_myth))
HOLES = dict(City=(("9aa3b8", "868fa6", "3a3f55"), "ffb27a", c_city), Reef=(("4c7fa6", "3f6f94", "ff6f8a"), "28d6ea", c_reef), Toy=(("ff9ac4", "ff84b6", "3f8fe0"), "ffd23c", c_toy), Myth=(("d9c39a", "c4ab7e", "c23224"), "ff8a2a", c_myth))
SPANS = dict(City=("8d95a8", "7b8398", "ffc531"), Reef=("c08a55", "ad7845", "ff6f8a"), Toy=("ffd23c", "f5b01c", "e8433a"), Myth=("e0402f", "c23224", "ffc93a"))
HANDS = dict(Oven=g_oven, Diver=g_diver, Puppet=g_puppet, Robot=g_robot, Astro=g_astro, Dragon=g_dragon, Phoenix=g_phoenix)

AUT = ("b8322a", "e0502e", "ff7a36", "ffb04a")
AUG = ("d98a1c", "f5ae2a", "ffc93a", "ffe382")
ALL = dict(
    TowerA=tower("TowerA", ("d9604a", "c9523e", "e57058"), "f5ead6", "2f8f6a", 36, 3), TowerB=tower("TowerB", ("f0b85c", "e5a94a", "f7c878"), WHITE, "3f6fe0", 28, 7, True), TowerC=tower("TowerC", ("7f8fd0", "7282c4", "8f9ede"), WHITE, "ff7a4a", 44, 11),
    GlassTower=glasshouse, Cafe=cafe, Bus=bus, CarRed=car("CarRed", "f0443c", "b8302b"), CarBlue=car("CarBlue", "3f8fe0", "2c6cb4"), CarTaxi=car("CarTaxi", "ffc531", "d99a12", True), TrafficLight=light, StreetLamp=lamp, CityTree=planter, Mailbox=post, Snackcart=stand,
    ObCone=cone, ObBin=dustbin, ObHydrant=hydrant, RollCity=tyre,
    CoralPink=branch("CoralPink", ("d93a68", "ff5f8c", "ffc2d4"), 2), CoralGold=branch("CoralGold", ("e07a1c", "ffa52e", "ffe08a"), 5, 11), TubeCoral=tubes, BrainCoral=brain, Kelp=kelp, Shell=shell, SeaRock=searock, Shipwreck=wreck, SeaRuin=ruin,
    ObCoral=obcoral, ObClam=clam, ObAnchor=anchor, RollReef=beachball,
    Pencil=pencil, CrayonRed=crayon("CrayonRed", "e8433a", "ff6a60"), CrayonGreen=crayon("CrayonGreen", "2fa84a", "4fcf6a"), ToyBlocks=blocks, ToyBlock=small, Dice=dice, StackRings=rings, Marbles=marbles, ToyCastle=castle, ToyDuck=duck, Domino=domino,
    ObBlock=obblock, ObDomino=obdomino, ObJack=objack, RollToy=toyball,
    Shrine=shrine, Torii=torii, MapleRed=maple("MapleRed", AUT, 4), MapleGold=maple("MapleGold", AUG, 9), StoneLantern=lantern, MythPillar=pillar, LionStatue=guardian, Urn=urn,
    GymRope=rope("GymRope", ("e0b06a", "c8944c"), "e8433a", ("ff8a3c", "f0752a"), "fff2d6", r_bell), GymWall=gymwall, GymSpin=gymspin("GymSpin", ("ff7ab8", "ffffff"), "ffd23c", ("ffd6e8", "ffc0dc"), s_cat), GymTail=arm("GymTail", ("ff9a3c", "8a4a1f"), tip_pom, None),
    GymGold=rope("GymGold", ("ffd23c", "e8a31c"), "e0402f", ("c23224", "a82a1e"), GOLD, r_gold), GymFire=gymspin("GymFire", ("c23224", "ffc93a"), GOLD, ("7a3a34", "8f463e"), s_cat), GymDragon=arm("GymDragon", ("2fae6a", "1f8f58"), tip_fire, "ffd23c"),
    ObUrn=oburn, ObPillar=obpillar, ObIdol=obidol, RollMyth=gong,
)
for k, v in GATES.items():
    ALL["Gate" + k] = arch("Gate" + k, *v)
for k, v in HOLES.items():
    ALL["Portal" + k] = portal("Portal" + k, *v)
for k, v in SPANS.items():
    ALL["RoadBridge" + k] = roadbridge("RoadBridge" + k, *v)
for k, v in HANDS.items():
    ALL["Glove" + k] = glove("Glove" + k, v)
