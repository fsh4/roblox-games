"""Sixth icon sheet: potions and the gym phone. Used by icons.py: python icons.py lab"""
import math

import numpy as np

from icons2 import disc, new, slab

GLASS, CORK = "e6f3ff", "b9793f"


def neck(p, y0, y1, r=3.4):
    q = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((q < r) & (p.Y > y0) & (p.Y < y1), GLASS, True)
    p.put((q < r + 1.1) & (p.Y > y1 - 1.6) & (p.Y < y1), "ffffff", True)
    p.put((q < r - .3) & (p.Y >= y1) & (p.Y < y1 + 3), CORK, True)


def fill(p, body, tone, light, dark, line):
    p.put(body, tone, True)
    p.paint(body & (p.Y > line), GLASS, True)
    p.paint(body & (p.Y > line - 1.4) & (p.Y <= line), light, True)
    p.paint(body & (p.Y < line) & (p.X > 4.6), dark, True)
    p.paint(body & (p.X < -4) & (p.X > -6.4) & (np.abs(p.Y + 4) < 3.4) & (p.Z < 0), light, True)


def star5(p, x, y, size):
    a, r = np.arctan2(p.X - x, p.Y - y), np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2)
    k = np.abs(((a + math.pi) % (2 * math.pi / 5)) - math.pi / 5) / (math.pi / 5)
    return r < np.interp(k, [0, 1], [1, .5]) * size


def mutation():
    m, p = new("i", 17, 11)
    body = np.sqrt(p.X ** 2 + (p.Y + 5) ** 2 + (p.Z * 1.15) ** 2) < 10.4
    neck(p, 2, 11)
    fill(p, body, "5fe06a", "b6ffa8", "36b84a", 0)
    front = body & (p.Z < -4)
    for s, c in ((1, "ffffff"), (-1, "d8ffd0")):
        p.paint(front & (np.abs(p.X - s * 2.6 * np.sin((p.Y + 5) * .62)) < 1.1) & (np.abs(p.Y + 6) < 5.6), c, True)
    for y in (-9.6, -4.6):
        p.paint(front & (np.abs(p.X) < 2.4) & (np.abs(p.Y - y) < .6), "ffffff", True)
    return m


def lucky():
    m, p = new("i", 17, 11)
    h = np.clip((p.Y + 14) / 15, 0, 1)
    body = (np.sqrt(p.X ** 2 + (p.Z * 1.2) ** 2) < 11 - h * 6.4) & (p.Y > -14) & (p.Y < 2)
    neck(p, 1, 11)
    fill(p, body, "ffc928", "fff0a0", "ee9a12", -2)
    for x, y in ((0, -5.4), (0, -10.4), (-2.6, -8), (2.6, -8)):
        slab(p, disc(p, x, y, 2.3), "3fbf4a", -11, -5)
    slab(p, disc(p, 0, -8, .9), "d8ffb0", -11, -5)
    return m


def ultra():
    m, p = new("i", 17, 11)
    body = p.rbox((0, -5, 0), (9, 9, 6.4), 2.4) < 0
    neck(p, 3, 11, 4)
    fill(p, body, "4f9dff", "bfe0ff", "2b6fe0", -.6)
    y = p.Y + 5.6
    bolt = ((y > -.6) & (np.abs(p.X - y * .42) < 2.6 - y * .12) & (y < 5.6)) | ((y <= 1.2) & (np.abs(p.X - y * .42 - .6) < 2.3 + y * .28) & (y > -6.6))
    slab(p, bolt, "ffe45a", -7.6, -5)
    for s in (-1, 1):
        p.put(p.box(min(s * 8, s * 10.4), max(s * 8, s * 10.4), -9, -1, -2.4, 2.4), "ffcf3a", True)
    return m


def cosmic():
    m, p = new("i", 17, 11)
    body = np.sqrt(p.X ** 2 + (p.Y + 4.6) ** 2 + (p.Z * 1.15) ** 2) < 9.4
    neck(p, 3, 11)
    fill(p, body, "a64df0", "f0c8ff", "6a2cc0", .4)
    front = body & (p.Z < -3)
    for x, y, s in ((-3.4, -8.6, 1.5), (4, -8, 1.3), (-5, -3.6, 1.1), (3.6, -1.8, 1.2)):
        p.paint(front & (np.abs(p.X - x) + np.abs(p.Y - y) < s), "ffffff", True)
    slab(p, star5(p, 0, -5, 4.4), "ffe45a", -10.6, -6)
    tilt = p.Y + 5 - p.X * .28
    ring = np.sqrt(p.X ** 2 + (p.Z * 1.2) ** 2)
    p.put((ring > 11.4) & (ring < 14.6) & (np.abs(tilt) < 1.1), "ffcf3a", True)
    p.put(star5(p, 0, 14.4, 2.6) & (np.abs(p.Z) < 1.2), "ffe45a", True)
    return m


def cauldron():
    m, p = new("i", 17, 13)
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    pot = np.sqrt((r / 12) ** 2 + ((p.Y + 4) / 9.6) ** 2) < 1
    for x in (-7, 7):
        p.put(p.box(x - 1.6, x + 1.6, -15, -9, -2, 2), "2c2048", True)
    p.put(pot & (p.Y < 2), "4a3878", True)
    p.paint(pot & (p.X < -5) & (np.abs(p.Y + 3) < 3) & (p.X > -8), "8f78c8", True)
    p.put((r < 12.4) & (p.Y > 1.4) & (p.Y < 4.4), "6d559c", True)
    p.put((r < 10) & (p.Y > 3) & (p.Y < 5.2), "5fe06a", True)
    for x, y, z, s in ((-4, 6.4, -3, 3), (3.6, 7, -2, 3.8), (0, 11.4, -1, 2.2), (6.4, 12, 0, 1.5)):
        p.put(p.ell((x, y, z), (s, s, s)), "8cf58c", True)
        p.paint((p.ell((x - s * .3, y + s * .3, z - s * .6), (s * .4, s * .4, s * .7)) < 0), "e4ffdc", True)
    slab(p, star5(p, 0, -4.6, 4.4), "ffcf3a", -13, -9)
    return m


def phone(p, screen):
    p.put(p.rbox((0, 0, 0), (9.4, 15, 2.6), 2.4), "2b2440", True)
    slab(p, (np.abs(p.X) < 7.6) & (np.abs(p.Y) < 12), screen, -3.4, -2)


def games():
    """a phone with a pad on its screen"""
    m, p = new("i", 17, 10)
    phone(p, "39c6ff")
    slab(p, (np.abs(p.X) < 7.6) & (p.Y < -5) & (p.Y > -12), "6fe04a", -3.6, -2)
    slab(p, ((np.abs(p.X + 3.4) < 1.1) & (np.abs(p.Y - 4) < 3)) | ((np.abs(p.X + 3.4) < 3) & (np.abs(p.Y - 4) < 1.1)), "ffffff", -5, -3)
    slab(p, disc(p, 3.4, 5.6, 1.7), "ffe45a", -5, -3)
    slab(p, disc(p, 4.6, 2, 1.7), "ff5a8a", -5, -3)
    slab(p, (np.abs(p.X) < 2.6) & (p.Y > -8.4) & (p.Y < -3.6), "ff8a2a", -5, -3)
    return m


def hop():
    """a log with a jump arrow"""
    m, p = new("i", 17, 10)
    r = np.sqrt((p.Y + 9) ** 2 + p.Z ** 2)
    p.put((r < 5) & (np.abs(p.X) < 12), "9a6236", True)
    p.paint((r < 5) & (np.floor(p.X / 3) % 3 == 0) & (np.abs(p.X) < 12), "7d4c28", True)
    p.put((r < 5) & (np.abs(p.X) >= 11) & (np.abs(p.X) < 12.4), "f0c48a", True)
    a = np.sqrt(p.X ** 2 + (p.Y + 3) ** 2)
    slab(p, (np.abs(a - 11) < 1.9) & (p.Y > -1) & (p.X < 9.4), "ffffff", -2, 2)
    slab(p, (np.abs(p.X - 11) < (p.Y + 5) * .75) & (p.Y > -5) & (p.Y < 2), "ffffff", -2, 2)
    return m


def tower():
    """three blocks stacked a bit off"""
    m, p = new("i", 17, 11)
    for x, y, c, d, w in ((0, -10, "ff8a2a", "d96a14", 10), (2, -2, "39c6ff", "1f94d0", 8.4), (-1, 6, "6fe04a", "48b82c", 7)):
        box = (np.abs(p.X - x) < w) & (np.abs(p.Y - y) < 3.9) & (np.abs(p.Z) < 7)
        p.put(box, c, True)
        p.paint(box & (p.Y < y - 2), d, True)
        for k in (-.5, .5):
            p.put((np.sqrt((p.X - x - k * w) ** 2 + p.Z ** 2) < 1.9) & (p.Y >= y + 3.9) & (p.Y < y + 5.2), c, True)
    return m


MAKE = dict(PotionMutation=mutation, PotionLucky=lucky, PotionUltra=ultra, PotionCosmic=cosmic, Cauldron=cauldron, Games=games, GameHop=hop, GameStack=tower)
LAB = list(MAKE)
