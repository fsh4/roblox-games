"""Third icon sheet: road powers, crate and training icons. Used by icons.py: python icons.py extra"""
import math

import numpy as np

import props5
from icons2 import disc, new, slab


def shoe():
    m, p = new("i", 15, 6)
    r = np.sqrt(p.X ** 2 + (p.Y - 1.6) ** 2)
    ring = (r < 11.6) & (r > 6) & (p.Y > 1.6)
    legs = (p.A > 6) & (p.A < 11.6) & (p.Y <= 1.6) & (p.Y > -9.4)
    feet = (p.A > 4.2) & (p.A < 11.6) & (p.Y <= -8) & (p.Y > -12)
    slab(p, ring | legs | feet, "ffc928", -2.6, 2.6)
    rim = ((r > 10.4) & (p.Y > 1.6)) | ((p.A > 10.4) & (p.Y <= 1.6))
    p.paint(rim, "e89c12", True)
    p.paint((p.Y <= -8), "e89c12", True)
    for a in (-38, 0, 38, 90, 142, 180, 218):
        t = math.radians(a)
        x, y = math.cos(t) * 8.8, 1.6 + math.sin(t) * 8.8
        p.paint(disc(p, x, y, 1.15) & (p.Z < 0), "7a4a12", True)
    return m


def dice():
    m, p = new("i", 14, 12, .3)
    p.put(p.rbox((0, 0, 0), (9.4, 9.4, 9.4), 2.4), "ffffff", True)
    front = p.Z < -8
    for x, y in ((-4.6, 4.6), (4.6, -4.6), (0, 0), (-4.6, -4.6), (4.6, 4.6)):
        p.paint(disc(p, x, y, 1.9) & front, "ff3d6e", True)
    top = p.Y > 8
    for x, z in ((-4.4, -4.4), (4.4, 4.4)):
        p.paint((np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2) < 1.9) & top, "1b8cff", True)
    for s in (-1, 1):
        side = p.X * s > 8
        for y, z in ((-4.4, -4.4), (0, 0), (4.4, 4.4)):
            p.paint((np.sqrt((p.Y - y) ** 2 + (p.Z - z) ** 2) < 1.9) & side, "31c81e", True)
    return m


def dumbbell():
    m, p = new("i", 16, 9)
    u, v = p.X * .82 + p.Y * .57, -p.X * .57 + p.Y * .82
    r = np.sqrt(v ** 2 + p.Z ** 2)
    p.put((np.abs(u) < 14) & (r < 1.7), "c9d2e6", True)
    for s in (-1, 1):
        q = u * s
        p.put((q > 5.4) & (q < 9) & (r < 7.6), "ff4a55", True)
        p.paint((q > 5.4) & (q < 9) & (r > 6.2), "b8121f", True)
        p.put((q > 9) & (q < 12) & (r < 5.4), "ffc928", True)
        p.paint((q > 9) & (q < 12) & (r > 4.4), "e89c12", True)
    return m


def bell():
    m, p = new("i", 14, 9)
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    w = np.interp(p.Y, [-8, -6, 2, 7, 9], [9.6, 8.2, 6.4, 5, 2])
    p.put((r < w) & (p.Y > -8) & (p.Y < 9), "ffc928", True)
    p.paint((p.Y < -5.6), "e89c12", True)
    p.paint((p.X < -2.4) & (p.X > -4.6) & (p.Y > -4) & (p.Y < 5) & (p.Z < 0), "fff3b0", True)
    p.put(p.ell((0, -9.4, 0), (2.8, 2.6, 2.8)), "7a4a12", True)
    q = np.sqrt(p.X ** 2 + (p.Y - 10.4) ** 2)
    slab(p, (q < 3.4) & (q > 1.4), "e89c12", -1.4, 1.4)
    return m


def globe():
    m, p = new("i", 14, 12, .3)
    d = p.ell((0, 0, 0), (11, 11, 11))
    p.put(d, "36b6ff", True)
    land = np.sin(p.X * .42 + 1.1) * np.cos(p.Y * .36 - .5) + np.sin(p.Z * .4 + p.X * .2 + .4) * .7
    p.paint(land > .42, "4fe05a", True)
    p.paint(np.abs(p.Y) > 9.2, "ffffff", True)
    return m


def bolt():
    m, p = new("i", 14, 4)
    s = np.zeros(p.X.shape, bool)
    for (ax, ay), (bx, by), (cx, cy) in (((3, 13), (-9, -1), (2, -1)), ((3, 13), (2, -1), (4, 2.4)), ((-3, -13), (9, 1.4), (-2, 1.4)), ((-3, -13), (-2, 1.4), (-4, -2))):
        def side(x0, y0, x1, y1):
            return (p.X - x1) * (y0 - y1) - (x0 - x1) * (p.Y - y1)
        a, b, c = side(ax, ay, bx, by), side(bx, by, cx, cy), side(cx, cy, ax, ay)
        s |= ((a >= 0) & (b >= 0) & (c >= 0)) | ((a <= 0) & (b <= 0) & (c <= 0))
    slab(p, s, "ffffff", -2.4, 2.4)
    for i, c in enumerate(("ff4d5e", "ff9a2e", "ffe03a", "5fe04a", "3fb8ff", "a45fff")):
        p.paint(np.floor((13 - p.Y) / 4.4) == i, c, True)
    return m


def show():
    m, p = new("i", 15, 10, .3)
    p.put(p.box(-9, 9, -12, 0, -7, 7), "d99a55", True)
    p.paint(((p.A > 6.4) | (p.Y < -9.6) | (p.Y > -2.4)), "a9683a", True)
    p.paint(disc(p, 0, -6, 2.2) & (p.Z < -5), "ffc928", True)
    for a, c in ((-46, "ffe03a"), (-16, "ffffff"), (16, "ffffff"), (46, "ffe03a")):
        t = math.radians(a)
        x, y = math.sin(t), math.cos(t)
        u, w = p.X * x + (p.Y - 1) * y, p.X * y - (p.Y - 1) * x
        slab(p, (u > 2) & (u < 12) & (np.abs(w) < .6 + u * .13), c, -1.4, 1.4)
    return m


def star():
    m, p = new("i", 14, 5)
    a = np.arctan2(p.X, p.Y - 0)
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    k = np.abs(((a + math.pi) % (2 * math.pi / 5)) - math.pi / 5) / (math.pi / 5)
    edge = np.interp(k, [0, 1], [1, .5]) * 12.8
    slab(p, r < edge, "ffc928", -2.8, 2.8)
    p.paint((r > edge - 1.7), "e89c12", True)
    return m


EXTRA = ["PowerMagnet", "PowerPurse", "PowerHelmet", "PowerBalloon", "LuckyChest", "Trolley", "GoldCrate", "Shoe", "Dice", "Dumbbell", "Bell", "Globe", "Rush", "Show", "StarGold", "Bar1"]
MAKE = dict(Shoe=shoe, Dice=dice, Dumbbell=dumbbell, Bell=bell, Globe=globe, Rush=bolt, Show=show, StarGold=star)
for name in EXTRA:
    if name not in MAKE:
        MAKE[name] = props5.ALL[name]
