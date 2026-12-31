"""Late training tools (Giraffe climb, Shark bar, Waffle wall, Comet spin, Giant hands), the level star and the Octopus Gloves"""
import math

import numpy as np

from props1 import one
from props2 import glove
from props5 import B, bar
from props5 import base as plinth
from props6 import gymspin
from vox import Model, hash3, pack

WHITE, INK, GOLD = "fbf7ee", "2a2438", "ffd23c"


def eye(p, x, y, z, r=1.3):
    """white with a dark pupil, looks to -z"""
    p.put(p.ell((x, y, z), (r, r * 1.15, r * .8)), "ffffff", True)
    p.put(p.ell((x, y, z - r * .55), (r * .6, r * .7, r * .6)), INK, True)


def giraffe():
    """a sitting giraffe: you climb the neck, the head looks down at you"""
    m, p = one("GymGiraffe", B, (-16, 0, -11), (16, 54, 13))
    plinth(p, "8a5a38", GOLD, "a9e35a", "ff8a3c", "95d448")
    skin = "ffc65a"
    cell = hash3(np.floor((p.X + 40) / 3), np.floor((p.Y + 1.4 * (np.floor((p.X + 40) / 3) % 2)) / 3), np.floor((p.Z + 40) / 3), 11)
    coat = np.where(cell > .56, pack("b5662a"), pack(skin))
    p.put(p.rbox((0, 6.4, 6), (6.6, 4.8, 5), 2.4), coat)
    for x in (-7.4, 7.4):
        p.put(p.chain([(x * .8, 5, 5), (x, 4, -1), (x, 3.2, -4.4)], (2.4, 1.8, 1.6)), coat)
        p.put(p.rbox((x, 3.2, -5.6), (1.8, 1.4, 1.6), .5), "7a4522")
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((r < 2) & (p.Y >= 3) & (p.Y < 43), coat)
    p.put(p.cap((0, 7, 5), (0, 12, 1), 3.4, 2.4), coat)
    p.put((p.A < .9) & (p.Z > 1.6) & (p.Z < 3.2) & (p.Y > 11) & (p.Y < 44), np.where(np.floor(p.Y) % 3 == 0, pack("8c4a20"), pack("a85a28")))
    for y in (12, 21, 30):
        p.put((r < 2.8) & (p.Y >= y) & (p.Y < y + 1.6), "e8433a")
    p.put(p.rbox((0, 45, -.6), (3.8, 3.6, 4), 1.6), skin)
    p.put(p.rbox((0, 43.4, -5.6), (3.2, 2.4, 3), 1.2), "ffe6b0")
    for x in (-1.3, 1.3):
        p.paint(p.ell((x, 44.2, -8.4), (.7, .7, .8)), "8c4a20", True)
    p.paint((p.A < 2.4) & (np.abs(p.Y - 42.2) < .5) & (p.Z < -6), "8c4a20", True)
    for s in (-1, 1):
        eye(p, s * 3, 46.6, -3.6, 1.6)
        p.put(p.cap((s * 1.8, 48, 0), (s * 2.2, 51.4, 0), .8), skin)
        p.put(p.ell((s * 2.2, 52, 0), (1.3, 1.3, 1.3)), "8c4a20")
        p.put(p.cap((s * 3.6, 47, 1), (s * 7, 48.4, 1.4), 1.4, .6), skin)
    p.put(p.chain([(0, 6, 10), (3, 5, 11), (5.6, 7, 11)], (.8, .7, .7)), skin)
    p.put(p.ell((6, 7.8, 11), (1.2, 1.4, 1.2)), "8c4a20")
    return m


def shark():
    """two sharks jump out of a pool and hold the bar in their teeth"""
    m, p = one("GymShark", B, (-16, 0, -11), (16, 34, 11))
    plinth(p, "2f5f9a", WHITE, "49c4f0", "ff5a4d", "3bb2e2")
    for s in (-1, 1):
        foam = np.sqrt((p.X - s * 11) ** 2 + (p.Z - .6) ** 2)
        a = np.arctan2(p.Z, p.X - s * 11)
        p.put((foam < 4.2 + .6 * np.sin(a * 6)) & (p.Y >= 2) & (p.Y < 3.4), "ffffff")
        skin = "6f97cc"
        body = p.chain([(s * 11.4, 1, .8), (s * 12.4, 8, .8), (s * 11.8, 15, .4)], (3, 3.2, 3))
        p.put(body, skin)
        p.paint((body < 0) & (p.X * s < 11.4), "f4f7fb")
        p.put(p.chain([(s * 11.6, 17.6, 0), (s * 8.4, 18.6, 0), (s * 4.8, 18.2, 0)], (3.1, 2.7, 1.3)), skin)
        p.cut((p.X * s < 10) & (p.X * s > 3) & (p.Y > 12.6) & (p.Y < 16.2) & (np.abs(p.Z) < 4))
        p.put((p.X * s < 10.6) & (p.X * s > 8.6) & (p.Y > 12.6) & (p.Y < 16.4) & (np.abs(p.Z) < 2), "e8455a")
        p.put(p.chain([(s * 11, 11.2, 0), (s * 6.4, 11.8, 0)], (2, 1.3)), "f4f7fb")
        tooth = (p.X * s > 5.4) & (p.X * s < 9.6) & (np.floor(p.X + 32) % 2 == 0) & (np.abs(np.abs(p.Z) - 1.4) < .6)
        p.put(tooth & (p.Y > 15) & (p.Y < 16.4), "ffffff", True)
        p.put(tooth & (p.Y > 12.4) & (p.Y < 13.6), "ffffff", True)
        p.put(p.cap((s * 13.4, 12, .8), (s * 15.6, 17.4, .8), 1.8, .4), "4f77ad")
        p.put(p.cap((s * 12.6, 8, -1.8), (s * 12, 5, -6), 1.6, .5), "4f77ad")
        eye(p, s * 9.4, 19.8, -2.5, 1.3)
        for g in (0, 1.4, 2.8):
            p.paint((np.abs(p.X * s - 11.2 - g) < .4) & (np.abs(p.Y - 16.4) < 1.6) & (p.Z < -2), "4f77ad", True)
    sign = (p.A < 9.4) & (p.Y >= 25) & (p.Y < 32) & (p.Z > 1) & (p.Z < 3)
    for x in (-8.4, 8.4):
        p.put(p.box(x - .8, x + .8, 2, 26, 4, 5.6), "c8793f")
    p.put(sign, "ff5a4d")
    p.paint(sign & (p.A < 8.4) & (p.Y >= 26) & (p.Y < 31), "ffffff")
    fin = (p.Y - 26 < 4.4 - np.abs(p.X + (p.Y - 26) * .4) * .9) & (p.Y >= 26) & sign & (p.Z < 2)
    p.paint(fin, "3f6fb0", True)
    p.paint(sign & (p.Y < 27) & (p.Y >= 26) & (p.A < 8.4), "49c4f0", True)
    bar(p, WHITE, "ff5a4d")
    return m


def waffle():
    """a wall sized waffle: fruit to hold on to, syrup down the sides, butter on top"""
    m, p = one("GymWaffle", B, (-16, 0, -11), (16, 50, 11))
    plinth(p, "7a4522", WHITE, "ffd9ec", "ff7ab8", "ffc6e2")
    slab = p.rbox((0, 23, 2.6), (13, 21, 2.6), 1.6)
    p.put(slab, "f2a845")
    u, v = np.mod(p.X + 65, 6), np.mod(p.Y + 1, 6)
    dent = (u > 1.6) & (u < 5.4) & (v > 1.6) & (v < 5.4)
    p.paint((slab < 0) & (p.Z < 1.2), "ffc46a")
    p.cut((slab < 0) & (p.Z < 1) & dent & (p.A < 11.6))
    p.paint((slab < 0) & (p.Z < 2) & (p.Z >= 1) & dent, "d98a2c")
    drip = 41 - 11 * hash3(np.floor((p.X + 64) / 3), 0, 0, 5) - 4 * (p.A > 10)
    p.put((p.A < 13) & (p.A > 6) & (p.Z > -1.6) & (p.Z < .4) & (p.Y < 44) & (p.Y > drip) & (np.mod(p.X + 64, 3) < 2.6), "a8521c")
    p.put(p.rbox((0, 44.4, 2.4), (13.4, 1.6, 3.6), 1), "a8521c")
    p.put(p.rbox((-1, 47.2, 2.4), (4, 1.8, 2.8), .7), "fff0a0")
    p.paint((np.abs(p.X + 1) < 3) & (p.Y > 48) & (p.Y < 49), "fff9d2")
    g = np.random.RandomState(9)
    for i in range(7):
        for x in (-3, 3):
            y = 6 + i * 5.6 + (2.8 if x > 0 else 0)
            q = x + g.uniform(-.6, .6)
            if (i + (x > 0)) % 3 == 0:
                p.put(p.ell((q, y, -.8), (2, 1.9, 1.7)), "f0364a")
                p.put(p.ell((q, y + 1.7, -.6), (1.6, .7, 1.2)), "4fbf3a")
                p.paint((np.floor(p.X + p.Y) % 3 == 0) & (p.ell((q, y - .3, -1.6), (1.5, 1.2, 1)) < 0), "ffe27a", True)
            elif (i + (x > 0)) % 3 == 1:
                p.put(p.ell((q, y, -.8), (1.8, 1.6, 1.7)), "4a62d8")
                p.paint(p.ell((q, y + .4, -2.3), (.7, .7, .8)), "2f3f9c", True)
            else:
                p.put(p.ell((q, y, -.7), (2.1, 1.7, 1.4)), "fff0b8")
                p.paint(p.ell((q, y, -2), (.9, .7, .8)), "d9a441", True)
    p.put(p.cap((9, 45, 2), (11, 49, 1), .9, .5), "c9d0de")
    return m


def cap_star(p):
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((r < 13.4) & (r > 12) & (p.Y >= 2) & (p.Y < 3) & (np.floor(np.arctan2(p.Z, p.X) * 4) % 2 == 0), "fff3b0")
    for x, y, z, c in ((9, 4, 7, "ff8fd0"), (-9, 5, 6, "7df0ff"), (-8, 4, -8, "ffb04a")):
        p.put(p.ell((x, y, z), (2.2, 2.2, 2.2)), c)
        p.put((np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2) < 3.4) & (np.abs(p.Y - y) < .6), "fff3dc")


def comet():
    """a laughing star with a rainbow tail; pivot on the post, points to +x, hand hold where GymTail has it"""
    m = Model("GymComet", B)
    p = m.part("Mesh", (-11, 28, -8), (26, 50, 8))
    a = np.arctan2(p.Y - 38, p.X)
    r = np.sqrt(p.X ** 2 + (p.Y - 38) ** 2)
    edge = 6 + 3.2 * np.abs(np.cos((a - math.pi / 2) * 2.5)) ** 3
    star = (r < edge) & (np.abs(p.Z) < 4.2 - r * .22)
    p.put(star, GOLD)
    p.paint(star & (r > edge - 1.6), "ffb01f")
    cols = ("ff4d5e", "ff9a2e", "ffe03a", "4fd84a", "3aa8ff", "a062ff")
    top = np.interp(p.X, [4, 9, 16, 22], [40.4, 41.6, 40.2, 35.8])
    low = np.interp(p.X, [4, 9, 16, 22], [33, 35, 34.6, 31.4])
    band = np.clip(np.floor((top - p.Y) / np.maximum(top - low, .1) * 6), 0, 5).astype(int)
    tail = (p.X > 5) & (p.X < 23.4) & (p.Y < top) & (p.Y > low) & (np.abs(p.Z) < 2.2)
    p.put(tail & ~star, np.array([pack(c) for c in cols], np.int32)[band])
    p.put(p.ell((22.5, 32.8, 0), (2.6, 2.6, 2.6)), "fff3b0")
    for s in (-1, 1):
        p.put(p.ell((s * 2.2, 39.4, -4), (1, 1.6, .8)), INK, True)
        p.put(p.ell((s * 2.2 + .3, 40.1, -4.7), (.4, .5, .4)), "ffffff", True)
        p.paint(p.ell((s * 4, 37, -3.6), (1.1, .8, 1)), "ff8a5a", True)
    p.put((np.abs(np.sqrt(p.X ** 2 + (p.Y - 38.2) ** 2) - 2.6) < .5) & (p.Y < 37) & (p.Z < -2.6) & (p.Z > -4.4), INK, True)
    return m


def hands():
    """two giant hands come out of the clouds and hold a golden bar"""
    m, p = one("GymGiant", B, (-16, 0, -11), (16, 36, 11))
    plinth(p, "5a4fb0", GOLD, "cfe6ff", GOLD, "bcd8fb")
    skin, dark = "8fb4ff", "6f92e6"
    for s in (-1, 1):
        for x, z, r in ((11, 3, 4.2), (8, -3.4, 3), (13, -3, 2.6)):
            p.put(p.ell((s * x, 2.6, z), (r, r * .72, r)), "ffffff")
        p.put(p.cap((s * 12, 3, 1.6), (s * 11.6, 11, 1.2), 2.7, 2.4), skin)
        cuff = p.rbox((s * 12, 6.4, 1.5), (3.6, 1.7, 3.6), .8)
        p.put(cuff, GOLD)
        p.paint((cuff < 0) & (np.abs(p.Y - 6.4) < .6) & (np.floor(p.X + p.Z + 64) % 3 == 0), "e0402f", True)
        p.put(p.rbox((s * 10.8, 14.4, 2.2), (3.6, 3.6, 2.2), 1.5), skin)
        for i in range(4):
            x = s * (8 + i * 1.9)
            p.put(p.chain([(x, 16.4, 2.6), (x, 18.6, 0), (x, 16.6, -2.4), (x, 14.4, -2)], (1.05, 1.05, 1, .9)), skin if i % 2 else dark)
            p.paint(p.ell((x, 14.6, -2.9), (.7, .9, .6)), "eaf1ff", True)
        p.put(p.chain([(s * 7.6, 12.4, 1.6), (s * 6.4, 13.4, -.6), (s * 6.2, 14.6, -2)], (1.5, 1.3, 1)), skin)
    ring = np.sqrt(p.X ** 2 + (p.Y - 28) ** 2)
    a = np.arctan2(p.Y - 28, p.X)
    sun = (ring < 4.6 + 2 * (np.floor((a + math.pi) / (math.pi / 6)) % 2)) & (p.Z > 1) & (p.Z < 3)
    p.put(sun, GOLD)
    p.put((ring < 3.8) & (p.Z > .2) & (p.Z < 3.6), "fff3b0")
    for x in (-1.4, 1.4):
        p.paint((np.abs(p.X - x) < .5) & (np.abs(p.Y - 28.8) < .8) & (p.Z < 1.4), INK, True)
    p.paint((np.abs(p.Y - 27 - (p.A > 1)) < .5) & (p.A < 2.4) & (p.Z < 1.4), INK, True)
    for x in (-6, 6):
        p.put(p.chain([(x, 25, 3), (x * 1.6, 23.4, 2.6), (x * 1.9, 20, 2)], (1.6, 2, 1.4)), "ffffff")
    p.put(p.rbox((0, 23, 2.4), (8, 2, 2.2), 1.6), "ffffff")
    bar(p, GOLD, "e8a31c")
    return m


def star():
    m, p = one("GymStar", .25, (-7, 0, -3), (7, 16, 3))
    p.put((p.A < 4.4) & (np.abs(p.Z) < 2.4) & (p.Y < 2), "e0402f")
    a = np.arctan2(p.Y - 8.4, p.X)
    r = np.sqrt(p.X ** 2 + (p.Y - 8.4) ** 2)
    edge = 3.6 + 3 * np.abs(np.cos((a - math.pi / 2) * 2.5)) ** 2.4
    p.put((r < edge) & (np.abs(p.Z) < 1.8), GOLD)
    p.paint((r < edge - 1.6) & (p.Z < -1), "fff0a0", True)
    return m


def g_octopus(p):
    p.put(p.rbox((0, -4, 0), (4.6, 3.6, 4.4), 1.8), "a45cf0")
    p.paint((np.floor(p.X * .7 + 30) % 3 == 0) & (np.floor(p.Y + 40) % 3 == 0) & (p.Y > -6), "8a43d8")
    p.put(p.rbox((0, -.6, 0), (5.2, 1.2, 5), .8), "ff9ac8")
    for x, z in ((-3.6, -2.4), (-1.2, -3.2), (1.2, -3.2), (3.6, -2.4), (-2.6, 2.4), (2.6, 2.4)):
        out = -1 if z < 0 else 1
        p.put(p.chain([(x, -6, z * .8), (x * 1.3, -9.4, z), (x * 1.7, -11.6, z + out * 1.4), (x * 1.9, -10.6, z + out * 3)], (1.4, 1.2, 1, .6)), "a45cf0")
        p.put(p.ell((x * 1.3, -9, z + out * 1.1), (.7, .8, .6)), "ffd0e6", True)
    for s in (-1, 1):
        p.put(p.ell((s * 1.9, -3.4, -4.4), (1.4, 1.6, .9)), "ffffff", True)
        p.put(p.ell((s * 1.7, -3.6, -5.2), (.7, .8, .6)), INK, True)


ALL = dict(
    GymGiraffe=giraffe, GymShark=shark, GymWaffle=waffle, GymSky=gymspin("GymSky", ("7a5cff", "ffffff"), GOLD, ("3f3a9c", "4c46b0"), cap_star), GymComet=comet, GymGiant=hands, GymStar=star,
    GloveOctopus=glove("GloveOctopus", g_octopus),
)
