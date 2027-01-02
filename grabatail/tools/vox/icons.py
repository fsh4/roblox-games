"""UI icons in the same brick style as the game. python icons.py icons|gear|fx [out.png]"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

import icons2
import icons3
import props2
import vox
from props1 import one
from sheet import TMP, cf, shoot

HERE = os.path.dirname(os.path.abspath(__file__))
IMAGES = os.path.join(HERE, "../../assets/images")
NAVY = icons2.INK
DIGITS = {"2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"], "X": ["10001", "01010", "01010", "00100", "01010", "01010", "10001"]}


def new(name, r=15, z=6, brick=.3):
    return one(name, brick, (-r, -r, -z), (r, r, z))


def disc(p, x, y, r):
    return np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2) < r


def slab(p, m, c, z0=-2, z1=2):
    p.put(m & (p.Z > z0) & (p.Z < z1), c, True)


def digits(p, text, x, y, c, k=1, z0=-6, z1=-3, back=None):
    for d in text:
        rows = DIGITS[d]
        for pas in ((1, back), (0, c)) if back else ((0, c),):
            for j, row in enumerate(rows):
                for i, v in enumerate(row):
                    if v == "1":
                        g = pas[0]
                        a, b = x + i * k, y - j * k
                        slab(p, (p.X > a - g) & (p.X < a + k + g) & (p.Y > b - k - g) & (p.Y < b + g), pas[1], z0 + (1 if g else 0), z1)
        x += 6 * k


def fist(p, skin="ffc78f", dark="d9935c", tail=("ff9ab0", "ff7a96")):
    c = p.chain([(3, 14, 0), (0, 8, 0), (0, -8, 0), (-3, -14, 0)], (2.4, 2.8, 2.8, 1.8))
    p.put(c, tail[0], True)
    p.paint((np.floor((p.Y + 20) / 3) % 2 == 0) & (c < 0), tail[1], True)
    p.put(p.rbox((0, 0, 0), (8, 7, 6), 2.4), skin, True)
    for y in (3.5, 0, -3.5):
        p.paint((np.abs(p.Y - y) < .6) & (p.Z < -3) & (p.X > -6) & (p.X < 7), dark, True)
    p.put(p.rbox((-7.4, 1, -4), (2.6, 5.4, 2.6), 1.6), skin, True)
    p.paint((p.X > -5) & (p.X < -4) & (p.Z < -4), dark, True)


def grip():
    m, p = new("i", 15, 8)
    fist(p)
    return m


def passgrip():
    m, p = new("i", 15, 9)
    fist(p, "ffd23c", "e59a14", ("ffffff", "8ee53f"))
    digits(p, "2X", -1, -4, "ffffff", 1.35, -9, -5, "2b2350")
    return m


def tails():
    m, p = new("i")
    pts = [(-11, -9, 0), (-7, -11.5, 0), (-1, -9.5, 0), (2, -4, 0), (1, 2, 0), (3, 7, 0), (8, 8.5, 0)]
    c = p.chain(pts, (3.2, 3.2, 3, 2.8, 2.6, 2.6, 3))
    p.put(c, "fff4dc", True)
    p.paint((np.floor((p.Y * .7 + p.X * .7 + 40) / 3.2) % 2 == 0) & (c < 0), "3a3354", True)
    p.put(p.ell((9.4, 9.6, 0), (4.6, 4.2, 3.6)), "ff8a3c", True)
    p.put(p.ell((11, 11.8, 0), (2.4, 2.2, 2.2)), "ffd36b", True)
    return m


def shop():
    m, p = new("i", 15, 9)
    p.put(p.box(-10, 10, -12, 2, -3, 5), "c98a4b", True)
    p.paint(p.box(-7, 7, -5, 2, -4, 5), "43305f", True)
    p.put(p.box(-12, 12, -6, -4, -6, 5), "f2c078", True)
    for i in range(6):
        x0 = -13 + i * 4.34
        col = "ff5fa2" if i % 2 == 0 else "fff4dc"
        m1 = (p.X > x0) & (p.X < x0 + 4.34)
        top = 11 - np.clip(-p.Z + 2, 0, 9) * .62
        slab(p, m1 & (p.Y < top) & (p.Y > top - 3), col, -8, 5)
        slab(p, m1 & (p.Y > 1.4) & (p.Y < 6), col, -8, -6)
        slab(p, np.sqrt((p.X - x0 - 2.17) ** 2 + (p.Y - 1.8) ** 2) < 2.2, col, -8, -6)
    p.put(p.ell((-4, -2.4, -4), (2, 2, 2)), "8ee53f", True)
    p.put(p.ell((3.4, -2.2, -4), (2.4, 2.4, 2)), "ffcf4a", True)
    return m


def gift(c="ffcf4a", r="ff5fa2"):
    def f():
        m, p = new("i", 14, 10)
        p.put(p.box(-9, 9, -12, 2, -8, 8), c, True)
        p.put(p.box(-11, 11, 2, 7, -10, 9), "ffdf7e", True)
        p.paint(p.A < 2.5, r, True)
        p.paint((p.Z > -2) & (p.Z < 3) & (p.A > 8), r, True)
        for s in (-1, 1):
            q = np.sqrt(((p.X - s * 5) / 1.25) ** 2 + (p.Y - 10) ** 2)
            slab(p, (q < 4) & (q > 1.4) & (p.Y > 7), r, -3, 1)
        p.put(p.box(-2.4, 2.4, 7, 11, -4, 2), "ff8fc0", True)
        return m
    return f


def trophy():
    m, p = new("i", 15, 7)
    r = np.sqrt(p.X ** 2 + (p.Z * 1.3) ** 2)
    w = np.interp(p.Y, [-3, -1, 4, 11], [2.5, 6, 8, 8.6])
    p.put((r < w) & (p.Y > -3) & (p.Y < 11), "ffcf3a", True)
    p.paint((p.Y > 9), "ffe68a", True)
    for s in (-1, 1):
        q = np.sqrt((p.X - s * 9) ** 2 + (p.Y - 5.5) ** 2)
        slab(p, (q < 5) & (q > 2.6) & (p.X * s > 7), "f0a520", -1.5, 1.5)
    p.put((r < 2) & (p.Y > -7) & (p.Y < -2), "f0a520", True)
    p.put(p.box(-6, 6, -9, -6, -5, 5), "ffcf3a", True)
    p.put(p.box(-8, 8, -13, -9, -6, 6), "7a4fba", True)
    k = p.paint
    for x, y, q in ((0, 4, 2.6),):
        k(disc(p, x, y, q) & (p.Z < 0), "fff3b0", True)
    return m


def lock():
    m, p = new("i", 14, 6)
    q = np.sqrt(p.X ** 2 + (p.Y - 3.5) ** 2)
    slab(p, ((q < 7.6) & (q > 4.4) & (p.Y > 3)) | ((p.A < 7.6) & (p.A > 4.4) & (p.Y > -1) & (p.Y < 4)), "c9d2e6", -1.6, 1.6)
    p.put(p.rbox((0, -5.5, 0), (10, 7, 4.6), 2), "ffb93a", True)
    p.paint((p.Y > -1.5) & (p.Z < 3) & (p.v == vox.pack("ffb93a")), "ffd673", True)
    p.paint((disc(p, 0, -4, 2.2) | ((p.A < 1.1) & (p.Y > -9) & (p.Y < -4))) & (p.Z < 0), "43305f", True)
    return m


def home():
    m, p = new("i", 15, 9)
    p.put(p.box(-9, 9, -12, 1, -5, 7), "fff4dc", True)
    p.put((p.Y - 1 + p.A * .95 < 12) & (p.Y > 0) & (p.A < 13) & (p.Z > -7) & (p.Z < 8), "ff5d57", True)
    p.paint((p.Y - 1 + p.A * .95 < 8.4) & (p.Z < -5), "fff4dc", True)
    p.put(p.box(-3, 3, -12, -3, -6, 0), "8a5a38", True)
    p.put(p.box(5, 9, 3, 12, 1, 5), "c96a4a", True)
    p.paint(disc(p, 0, 3, 2) & (p.Z < 0), "5fb4ff", True)
    p.paint(p.box(1, 2, -9, -7, -7, -5), "ffcf4a", True)
    return m


def again():
    m, p = new("i")
    r = np.sqrt(p.X ** 2 + (p.Y + 1.5) ** 2)
    a = np.degrees(np.arctan2(p.Y + 1.5, p.X))
    slab(p, (r < 11.4) & (r > 6.6) & ~((a > -4) & (a < 84)), "ffffff", -2.5, 2.5)
    x, y = p.X - .4, p.Y - 7.6
    slab(p, (x > -1) & (x < 9.6) & (np.abs(y) < (9.8 - x) * .78), "ffffff", -2.5, 2.5)
    return m


def speaker(on):
    def f():
        m, p = new("i")
        slab(p, (p.X > -12) & (p.X < -6) & (np.abs(p.Y) < 4.4), "5b4a80", -2.5, 2.5)
        slab(p, (p.X > -7) & (p.X < 1) & (np.abs(p.Y) < 4.4 + (p.X + 7) * .8), "7a66a8", -2.5, 2.5)
        if on:
            for r in (6, 10.4):
                q = np.sqrt((p.X - 0) ** 2 + p.Y ** 2)
                slab(p, (np.abs(q - r) < 1.3) & (p.X > 1) & (np.abs(p.Y) < p.X * 1.0), "5fb4ff", -2, 2)
        else:
            for s in (-1, 1):
                slab(p, (np.abs((p.X - 8) - s * p.Y) < 2.1) & (np.abs(p.X - 8) < 4.6) & (np.abs(p.Y) < 4.6), "ff5d57", -2, 2)
        return m
    return f


def music(on):
    def f():
        m, p = new("i")
        c = "ff5fa2" if on else "a79dbd"
        for x, y in ((-7, -8), (6, -6)):
            slab(p, np.sqrt(((p.X - x) / 1.25) ** 2 + (p.Y - y) ** 2) < 3.7, c, -2.4, 2.4)
            slab(p, (p.X > x + 1.8) & (p.X < x + 4.4) & (p.Y > y) & (p.Y < 10 + (x > 0) * 1.4), c, -2, 2)
        slab(p, (p.X > -5.2) & (p.X < 10.4) & (p.Y > 5.4 + (p.X + 5) * .11) & (p.Y < 10.4 + (p.X + 5) * .11), c, -2, 2)
        if not on:
            slab(p, (np.abs(p.X * .9 + p.Y) < 1.9) & (p.A < 12), "ff5d57", -5, -2.4)
        return m
    return f


def check():
    m, p = new("i")
    d = np.minimum(p.cap((-9, -1, 0), (-3, -7.6, 0), 3), p.cap((-3, -7.6, 0), (10, 8, 0), 3))
    p.put((d < 0) & (np.abs(p.Z) < 2.5), "8ee53f", True)
    return m


def leap():
    m, p = new("i")
    pts = [(-11, -7, 0), (-8, 0, 0), (-3, 4.6, 0), (2.4, 5.4, 0), (6.4, 2.6, 0)]
    p.put((p.chain(pts, (1.8, 2.2, 2.5, 2.7, 2.8)) < 0) & (np.abs(p.Z) < 2.6), "ffffff", True)
    x, y = p.X - 9.2, p.Y + 3.2
    u, v = (x * .64 + y * -.77), (x * .77 + y * .64)
    slab(p, (u < 5) & (u > -4.4) & (np.abs(v) < (5 - u) * .86), "ffffff", -2.6, 2.6)
    return m


def coins(n):
    def f():
        m, p = new("i", 16, 13, .3)
        r = lambda x, z: np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2)

        def pile(x, z, h, y0=-13):
            for i in range(h):
                q = r(x, z)
                y = y0 + i * 2.6
                p.put((q < 5.4) & (p.Y > y) & (p.Y < y + 2.6), "ffc928" if i % 2 == 0 else "ffd95a", True)
                p.paint((q > 4.4) & (p.Y > y) & (p.Y < y + 1), "e89c12", True)
            p.paint((r(x, z) < 3.4) & (p.Y > y0 + h * 2.6 - 1) & (p.Y < y0 + h * 2.6 + 1), "fff3b0", True)
        if n == 1:
            k = p.ell((0, -4, 0), (9, 9, 8))
            p.put(k, "b5763b", True)
            p.put(p.box(-4, 4, 3, 7, -4, 4), "9a5f2c", True)
            p.put(p.rbox((0, 6.4, 0), (5, 1.4, 5), 1), "ffcf4a", True)
            p.put(p.ell((0, 10, 0), (6, 3.4, 5)), "c98a4b", True)
            p.paint(disc(p, 0, -4, 4.8) & (p.Z < 0), "ffc928", True)
            p.paint(disc(p, 0, -4, 3) & (p.Z < 0), "fff3b0", True)
            pile(9, -6, 1)
            pile(-9, -6, 2)
        elif n == 2:
            q = r(0, 2)
            w = 8.6 + 1.6 * np.cos((p.Y + 3) / 11)
            p.put((q < w) & (p.Y < 5), "a9683a", True)
            for y in (-11, -3.6, 3.4):
                p.paint((np.abs(p.Y - y) < 1.2), "7d8aa6", True)
            for a in range(9):
                t = a * .7
                p.put(p.ell((math.cos(t) * 5, 6 + (a % 3) * 1.4, 2 + math.sin(t) * 5), (3.2, 2, 3.2)), "ffc928" if a % 2 else "ffe27a", True)
            pile(10, -7, 2)
            pile(-10, -7, 1)
        else:
            p.put(p.box(-13, 11, -7, 2, -7, 8), "ff5fa2", True)
            p.paint((p.Y > 0) & (p.v > 0), "fff4dc", True)
            for a in range(26):
                t = a * 2.4
                q = math.sqrt(a / 26)
                p.put(p.ell((-1 + math.cos(t) * 10 * q, 3 + (1 - q) * 8, .5 + math.sin(t) * 6 * q), (3, 2.2, 3)), "ffc928" if a % 2 else "ffe27a", True)
            for x in (-8, 7):
                for z0, z1 in ((-10, -7), (8, 11)):
                    d = np.sqrt((p.X - x) ** 2 + (p.Y + 8) ** 2)
                    p.put((d < 5.4) & (p.Z > z0) & (p.Z < z1), "8a5a38", True)
                    p.paint((d < 3.4) & (p.Z > z0) & (p.Z < z1), "ffcf4a", True)
        return m
    return f


def coin():
    m, p = new("i", 13, 4)
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    p.put((r < 11.8) & (np.abs(p.Z) < 2.6), "ffc928", True)
    p.paint(r > 9.2, "e89c12", True)
    p.paint((r < 9.2) & (r > 8) & (p.Z < -2), "ffdf6b", True)
    for x, y, q in ((0, -2.4, 4.1), (-5.6, 2.4, 2.1), (-2.2, 5.4, 2.1), (2.2, 5.4, 2.1), (5.6, 2.4, 2.1)):
        p.paint(disc(p, x, y, q) & (p.Z < 0), "fff3b0", True)
    return m


def hand(c, cuff, dark, extra=None):
    def f():
        m, p = new("i", 15, 6)
        p.put(p.rbox((0, -2, 0), (8, 6, 3.6), 2.6), c, True)
        for x, h in ((-6, 7.4), (-2, 10.4), (2, 10.8), (6, 8.4)):
            p.put(p.cap((x, 0, 0), (x * 1.08, h, 0), 2.15), c, True)
        p.put(p.cap((7, -5, -1), (12, 1.6, -1), 2.3), c, True)
        for x in (-4, 0, 4):
            p.paint((np.abs(p.X - x) < .55) & (p.Y > 2) & (p.Y < 9), dark, True)
        p.put(p.rbox((0, -10.4, 0), (8.6, 3, 4.8), 1.4), cuff, True)
        p.paint((np.abs(p.Y + 10.4) < .6) & (p.Z < -3), dark, True)
        if extra:
            extra(p)
        return m
    return f


def x_cowboy(p):
    p.put(p.ell((0, -2.4, -3.6), (3, 3, 1.6)), "ffcf4a", True)
    for a in range(9):
        slab(p, (np.abs(p.X - 9.4) < 1.6 - (a % 2) * .8) & (np.abs(p.Y + 6 + a) < .6), "7d4826", -2, 2)


def x_garden(p):
    for x, y, c in ((-3.6, -3.4, "ff8fc0"), (3.4, -1.2, "fff4dc")):
        for a in range(5):
            slab(p, disc(p, x + math.cos(a * 1.257) * 1.9, y + math.sin(a * 1.257) * 1.9, 1.3), c, -5, -3)
        slab(p, disc(p, x, y, 1.1), "ffcf4a", -6, -3)


def x_goo(p):
    for x, h in ((-6, 3), (-1, 1.4), (4, 3.4)):
        p.put(p.cap((x, -12, -1), (x, -13 - h, -1), 1.5, .9), "46c738", True)
    p.put(p.ell((-3, -1, -3.6), (1.6, 2.2, 1.2)), "d2ffbf", True)
    p.put(p.ell((3.4, -4.4, -3.6), (1.1, 1.3, 1)), "d2ffbf", True)


def x_king(p):
    p.put(p.ell((0, -2, -3.8), (2.6, 2.6, 1.6)), "ff3f7d", True)
    p.put(p.ell((-5, -2.4, -3.4), (1.5, 1.5, 1.4)), "4dd8ff", True)
    p.put(p.ell((5, -2.4, -3.4), (1.5, 1.5, 1.4)), "4dd8ff", True)
    for x in (-6, 0, 6):
        slab(p, (np.abs(p.X - x) + np.abs(p.Y + 10.4) < 1.8), "8ee53f", -6, -4)


def x_rainbow(p):
    keep = p.v == vox.pack("ffffff")
    for i, c in enumerate(("ff4d5e", "ff9a2e", "ffe03a", "5fe04a", "3fb8ff", "a45fff")):
        p.paint(keep & (np.floor((p.Y + p.X * .35 + 60) / 3) % 6 == i) & (p.Y > -7.4), c, True)
    for x, y in ((-10.6, 9), (11.4, 9.4), (-11.4, -4)):
        slab(p, (np.abs(p.X - x) + np.abs(p.Y - y) < 2.6), "fff7b0", -3, 0)


def x_oven(p):
    slab(p, (np.abs(p.X) < 5) & (np.abs(p.Y + 1.6) < 4.4), "fff2d6", -5, -3)
    q = (np.abs(p.X) < 5) & (np.abs(p.Y + 1.6) < 4.4) & (p.Z < -3)
    p.paint(q & ((np.floor((p.X + 30) / 2) + np.floor((p.Y + 30) / 2)) % 2 == 0) & (p.v > 0) & (p.Y > -7), "ff9a8c", True)
    for x, y in ((-1.4, -.2), (1.4, -.2)):
        slab(p, disc(p, x, y, 1.7), "e8402f", -6, -3)
    slab(p, (np.abs(p.X) + np.abs(p.Y + 1.8) < 2.8) & (p.Y < -.6), "e8402f", -6, -3)


def x_diver(p):
    for x in (-4, 0, 4):
        p.put(p.rbox((x, 3.4, 0), (1.6, 2.6, 1.8), .6), "ffd23c", True)
    p.put(p.ell((0, -2.6, -3.6), (3.4, 3.4, 1.6)), "ffd23c", True)
    p.put(p.ell((0, -2.6, -4.6), (2.3, 2.3, 1.4)), "9ff0ff", True)
    for x, y, r in ((-11.6, 6, 1.7), (-10, 10.6, 1.1), (12, 9, 1.5)):
        slab(p, disc(p, x, y, r), "c8f6ff", -2, 1)


def x_puppet(p):
    for x in (-3.6, 3.6):
        p.put(p.ell((x, 3.4, -3.6), (2.8, 3, 1.8)), "ffffff", True)
        p.put(p.ell((x + .4, 3, -5), (1.2, 1.4, 1.2)), "231f33", True)
    p.put(p.ell((0, -3.4, -3.4), (6, 2.4, 1.6)), "7a1430", True)
    p.put(p.ell((0, -4.2, -4.2), (3.2, 1.3, 1.4)), "ff6f8a", True)
    for x in (-6, -1, 4):
        p.put(p.cap((x, 11, 0), (x + 2, 14, 0), 1, .7), "c92a3a", True)


def x_robot(p):
    for x in (-6, -2, 2, 6):
        p.paint((np.abs(p.X - x) < 2.2) & (np.abs(p.Y - 5.6) < .6), "59637c", True)
        p.paint((np.abs(p.X - x) < 2.2) & (p.Y > 7.6), "35e0d6", True)
    p.put(p.ell((0, -2.4, -3.6), (3.6, 3.6, 1.6)), "59637c", True)
    p.put(p.ell((0, -2.4, -4.4), (2.6, 2.6, 1.6)), "35e0d6", True)
    p.put(p.ell((0, -2.4, -5.4), (1.1, 1.1, 1)), "eaffff", True)
    for x in (-6, 6):
        slab(p, disc(p, x, -6, .9), "ffd23c", -6, -3)


def x_astro(p):
    slab(p, (np.abs(p.X) < 4.4) & (np.abs(p.Y + 2) < 3), "2f4fd0", -5, -3)
    for a in range(5):
        t = math.pi / 2 + a * 1.257
        slab(p, disc(p, math.cos(t) * 1.4, -2 + math.sin(t) * 1.4, 1), "ffd23c", -6, -3)
    for x in (-6, -2, 2, 6):
        p.paint((np.abs(p.X - x) < 2.4) & (np.abs(p.Y - 3.4) < .8), "ff8a3c", True)


def x_dragon(p):
    for x, h in ((-6, 7.4), (-2, 10.4), (2, 10.8), (6, 8.4)):
        p.put(p.cap((x * 1.08, h + 1, 0), (x * 1.14, h + 4.4, -.6), 1.5, .4), "ffd23c", True)
    k = p.v == vox.pack("1f9d5a")
    p.paint(k & ((np.floor((p.X + 30) / 2.4) + np.floor((p.Y + 30) / 2.4)) % 2 == 0) & (p.Y < 3), "2fc074", True)
    p.put(p.ell((0, -2.4, -3.8), (2.8, 2.8, 1.6)), "ff3f4f", True)
    p.put(p.ell((-.8, -1.6, -5), (.9, .9, .8)), "ffc4c8", True)


def x_phoenix(p):
    for x, h in ((-6, 7), (-2, 10), (2, 10.4), (6, 8)):
        p.put(p.cap((x, h - 1, 0), (x * 1.1, h + 3.6, 0), 2, .5), "ffc93a", True)
        p.put(p.cap((x, h, 0), (x * 1.1, h + 1.8, -.8), 1.4, .5), "fff3b0", True)
    for x, y, a in ((-9.6, -8, -1), (9.6, -8, 1), (-9, -12, -1), (9, -12, 1)):
        p.put(p.cap((x, y, 0), (x + a * 3.4, y + 3.4, 0), 1.7, .5), "ffc93a", True)
    p.put(p.ell((0, -2.4, -3.6), (3, 3.4, 1.6)), "ffd23c", True)
    p.put(p.ell((0, -2.4, -4.6), (1.6, 2, 1.4)), "fff3b0", True)


def octopus():
    m, p = new("i", 15, 6)
    p.put(p.rbox((0, -2, 0), (8, 6, 3.6), 2.8), "a45cf0", True)
    for x, h, k in ((-6.4, 7, -1), (-2.2, 10.6, -1), (2.2, 10.8, 1), (6.4, 8, 1)):
        p.put(p.chain([(x, 0, 0), (x * 1.1, h * .7, 0), (x * 1.1 + k, h, 0), (x * 1.1 + k * 2.8, h + .6, -.4)], (2.2, 1.9, 1.5, 1)), "a45cf0", True)
        for y in (3, 5.6):
            p.put(p.ell((x * 1.08, y, -2), (1, .9, .8)), "ffc4e2", True)
    p.put(p.chain([(7, -5, -1), (11.4, -1, -1), (12.6, 2.6, -1)], (2.2, 1.7, 1)), "8a43d8", True)
    for s in (-1, 1):
        p.put(p.ell((s * 3, -2, -3.6), (2.2, 2.5, 1)), "ffffff", True)
        p.put(p.ell((s * 2.6, -2.2, -4.6), (1.1, 1.4, .8)), "2a2438", True)
    p.put(p.rbox((0, -10.4, 0), (8.6, 3, 4.8), 1.4), "ff9ac8", True)
    p.paint((np.abs(p.Y + 10.4) < .6) & (p.Z < -3), "e0679f", True)
    return m


def boxing():
    m, p = new("i", 15, 8)
    p.put(p.rbox((-1, 3, 0), (10, 9, 6.4), 5), "ff3f4f", True)
    p.put(p.cap((8, -2, -2.5), (10.6, 4.6, -2.5), 3.4), "ff5f6c", True)
    p.put(p.rbox((-1, -9.6, 0), (7.4, 4.4, 5.2), 1.6), "fff4dc", True)
    p.paint((np.abs(p.Y + 5.2) < .8) & (p.Z < 5) & (p.v > 0) & (p.X < 7), "c92a3a", True)
    p.paint((np.abs(p.Y + 10) < 1.4) & (p.Z < -3), "ff3f4f", True)
    p.paint(p.ell((-5, 7, -5), (2.4, 3, 2)), "ffa3ab", True)
    return m


def claw():
    m, p = new("i", 15, 9)
    p.put(p.box(-1.6, 1.6, 8, 15, -1.6, 1.6), "8d99b3", True)
    p.put(p.rbox((0, 6.4, 0), (7.4, 3.6, 5.6), 2), "6f7c9a", True)
    p.paint((np.abs(p.Y - 5) < 1), "ffcf4a", True)
    for a in range(3):
        t = a * 2.094 - 1.57
        x, z = math.cos(t), math.sin(t) * .62
        p.put(p.chain([(x * 5, 3, z * 5), (x * 11, -3, z * 11), (x * 9, -9, z * 9), (x * 4, -12.6, z * 4)], (2, 2.1, 1.9, 1)), "c3cde0", True)
    return m


def passcoins():
    m, p = new("i", 15, 9)
    r = np.sqrt((p.X + 1) ** 2 + (p.Y - 2) ** 2)
    p.put((r < 11) & (np.abs(p.Z) < 2.6), "ffc928", True)
    p.paint(r > 8.8, "e89c12", True)
    for x, y, q in ((-1, 0, 3.8), (-6, 4.4, 2), (-3, 7.2, 2), (1, 7.2, 2), (4, 4.4, 2)):
        p.paint(disc(p, x, y, q) & (p.Z < 0), "fff3b0", True)
    digits(p, "2X", -1, -4, "ffffff", 1.35, -8, -4, "2b2350")
    return m


def luck():
    m, p = new("i", 15, 9)
    p.put(p.chain([(0, 0, 0), (2, -7, 0), (6, -13, 0)], (1.5, 1.4, 1.4)), "2f9a45", True)
    for a in range(4):
        t = math.radians(45 + 90 * a)
        cx, cy = math.cos(t) * 6.4, 2 + math.sin(t) * 6.4
        c, s = math.cos(t), math.sin(t)
        x, y = (p.X - cx), (p.Y - cy)
        u, v = x * c + y * s, -x * s + y * c
        k = np.minimum(np.sqrt((u - 1.4) ** 2 + (v - 2.6) ** 2), np.sqrt((u - 1.4) ** 2 + (v + 2.6) ** 2)) < 3.5
        k |= (np.abs(v) < (u + 6) * .82) & (u < 1.8) & (u > -6)
        slab(p, k, "5fe04a", -2.4, 2.4)
        slab(p, (np.abs(v) < .7) & (u < 2.4) & (u > -6), "2f9a45", -2.9, 2.4)
    for x, y in ((-11, 11), (11.5, -5)):
        slab(p, (np.abs(p.X - x) + np.abs(p.Y - y) < 3.2), "ffe27a", -3, 0)
    return m


def chance():
    m, p = new("i", 16, 7)
    q = np.minimum(p.ell2((4, 3, 0), (4.9, 4.9, 3.6)), np.maximum(p.A + np.abs(p.Y - .2) - 8.8 + (p.Y > 1) * 14, np.abs(p.Z) - 3))
    for s in (-1, 1):
        for i, (l, h) in enumerate(((8.6, 6.4), (7.4, 3), (5.6, -.2))):
            p.put(p.cap((s * 6, h - 3, 2), (s * (6 + l), h + 1.6, 2), 1.7), "ffffff", True)
    p.put(q, "ff4f6d", True)
    p.paint((p.X < -2.4) & (p.Y > 3) & (p.X > -6) & (p.Z < 0) & (q < 0), "ffb3c0", True)
    return m


ICONS = ["Coin", "Grip", "Tails", "Shop", "Gift", "Trophy", "Lock", "Home", "Again", "Honey", "SoundOn", "SoundOff", "MusicOn", "MusicOff", "Check", "Leap"]
GEAR2 = ["GloveOven", "GloveDiver", "GlovePuppet", "GloveRobot", "GloveAstro", "GloveDragon", "GlovePhoenix", "GloveOctopus"]
GEAR = ["GloveBare", "GloveGarden", "GloveCowboy", "GloveBoxing", "GloveGoo", "GloveClaw", "GloveKing", "GloveRainbow", "PassGrip", "PassCoins", "PassLuck", "Chance", "Coins1", "Coins2", "Coins3", "Heart"]
MAKE = dict(Coin=coin, Honey=props2.honey, Grip=grip, Tails=tails, Shop=shop, Gift=gift(), Trophy=trophy, Lock=lock, Home=home, Again=again, SoundOn=speaker(True), SoundOff=speaker(False), MusicOn=music(True), MusicOff=music(False), Check=check, Leap=leap,
            GloveBare=hand("ffc78f", "ffd9b0", "e0935c"), GloveGarden=hand("5fc46a", "ffd84a", "3f9a4d", x_garden), GloveCowboy=hand("b5713f", "7d4826", "8a5230", x_cowboy), GloveBoxing=boxing, GloveGoo=hand("5fe04a", "8bf56f", "3cb82f", x_goo), GloveClaw=claw,
            GloveKing=hand("ffd23c", "ffffff", "e59a14", x_king), GloveRainbow=hand("ffffff", "fff4dc", "e8e2f4", x_rainbow), GloveOven=hand("e8402f", "fff2d6", "b52e20", x_oven), GloveDiver=hand("1f8fb0", "ffd23c", "146a86", x_diver), GlovePuppet=hand("ff6a4a", "ffd23c", "d94a2c", x_puppet), GloveRobot=hand("c3cbdc", "59637c", "8d97ad", x_robot),
            GloveAstro=hand("f4f6fb", "ff8a3c", "c5cddd", x_astro), GloveDragon=hand("1f9d5a", "ffd23c", "14733f", x_dragon), GloveOctopus=octopus, GlovePhoenix=hand("ff5a2c", "e02f2f", "c93a1c", x_phoenix), PassGrip=passgrip, PassCoins=passcoins, PassLuck=luck, Chance=chance, Coins1=coins(1), Coins2=coins(2), Coins3=coins(3), Heart=props2.heart)


MAKE.update(icons2.MAKE)
MAKE.update(icons3.MAKE)


def outline(im, width, color=NAVY, soft=1.2):
    a = im.getchannel("A")
    big = a
    for _ in range(width):
        big = big.filter(ImageFilter.MaxFilter(3)) if _ % 2 == 0 else ImageChops.lighter(big, big.filter(ImageFilter.GaussianBlur(1)).point(lambda v: 255 if v > 90 else v))
    big = big.filter(ImageFilter.GaussianBlur(soft)).point(lambda v: max(0, min(255, int((v - 96) * 4))))
    out = Image.new("RGBA", im.size, color + (0,))
    out.putalpha(big)
    out.alpha_composite(im)
    return out


def punch(im, sat=1.12, gain=1.06):
    a = np.asarray(im.convert("RGBA")).astype(float)
    g = a[..., :3].mean(axis=2, keepdims=True)
    a[..., :3] = np.clip((g + (a[..., :3] - g) * sat) * gain, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def fit(im, size, pad):
    box = im.getchannel("A").getbbox()
    im = im.crop(box)
    k = min((size - pad * 2) / im.width, (size - pad * 2) / im.height)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(im, ((size - im.width) // 2, (size - im.height) // 2))
    return out


def sheet(names, file):
    os.makedirs(TMP + "/glb", exist_ok=True)
    os.makedirs(IMAGES, exist_ok=True)
    scenes = []
    for n in names:
        model = MAKE[n]()
        if n not in ("Honey", "Heart"):
            for part in model.parts.values():
                part.v, part.flat = part.v[::-1].copy(), part.flat[::-1].copy()
        ms = model.mesh()
        path = f"{TMP}/glb/I_{n}.glb"
        vox.write_glb(path, ms)
        P = np.concatenate([q["P"] for q in ms])
        lo, hi = P.min(0), P.max(0)
        mid = [float(v) for v in (lo + hi) / 2]
        size = float(np.linalg.norm(hi - lo))
        d = np.array((-.42, .34, -1.0)) if not n.startswith("Coins") else np.array((-.6, .55, -1.0))
        k = size * 2.1 / np.linalg.norm(d)
        scenes.append(dict(name="_i_" + n, w=640, h=640, clear=True, items=[dict(glb=path, cf=cf())], parts=[], cam=dict(p=[mid[i] + float(d[i]) * k for i in range(3)], t=mid, fov=30), shadow=size, sunDir=[-.5, .9, -.75], sunPower=2.0, amb=2.1, ambTop="#ffffff", ambBottom="#cbb7d8"))
    shoot(scenes, TMP)
    S = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    for i, s in enumerate(scenes):
        im = punch(Image.open(f"{TMP}/{s['name']}.png"))
        im = outline(fit(im, 512, 30), 14).resize((256, 256), Image.LANCZOS)
        S.paste(im, (i % 4 * 256, i // 4 * 256))
    S.save(f"{IMAGES}/{file}.png")
    P = Image.new("RGBA", S.size, (150, 200, 235, 255))
    P.alpha_composite(S)
    P.convert("RGB").save(f"{TMP}/shots/{file}.png")


def swish():
    model = MAKE["Swish"]()
    for part in model.parts.values():
        part.v, part.flat = part.v[::-1].copy(), part.flat[::-1].copy()
    ms = model.mesh()
    path = f"{TMP}/glb/I_Swish.glb"
    vox.write_glb(path, ms)
    P = np.concatenate([q["P"] for q in ms])
    lo, hi = P.min(0), P.max(0)
    mid = [float(v) for v in (lo + hi) / 2]
    size = float(np.linalg.norm(hi - lo))
    shoot([dict(name="_i_Swish", w=900, h=900, clear=True, items=[dict(glb=path, cf=cf())], parts=[], cam=dict(p=[mid[0], mid[1] + size * .25, mid[2] - size * 2.4], t=mid, fov=28), shadow=size, sunDir=[-.5, .9, -.75], sunPower=2.0, amb=2.1, ambTop="#ffffff", ambBottom="#cbb7d8")], TMP)
    im = outline(fit(punch(Image.open(f"{TMP}/_i_Swish.png")), 620, 30), 16)
    a = np.asarray(im.getchannel("A")) > 128
    xs = np.where(a.any(axis=0))[0]
    ys = np.where(a[:, xs[0] + 20])[0]
    root = (int(xs[0]) + 30, int(ys.mean()))
    S = Image.new("RGBA", (1240, 1240), (0, 0, 0, 0))
    S.paste(im, (620 - root[0], 620 - root[1]))
    S.resize((768, 768), Image.LANCZOS).save(f"{IMAGES}/Swish.png")


def animals():
    scenes = json.load(open(HERE + "/../../build/cards.json"))
    first, looks = int(os.environ.get("ONLY_FROM", 0)), os.environ.get("LOOKS")
    only = {int(i) for i in os.environ.get("PICK", "").split(",") if i}
    scenes = [s for s in scenes if int(s["name"].split("_")[3]) >= first and (not looks or s["name"].split("_")[2] in looks) and (not only or int(s["name"].split("_")[3]) in only)]
    for s in scenes:
        lo, hi = np.array(s.pop("lo")), np.array(s.pop("hi"))
        mid = [float(v) for v in (lo + hi) / 2]
        d = np.array((-1.0, .36, -.72))
        k = float(np.linalg.norm(hi - lo)) * 2.1 / np.linalg.norm(d)
        s.update(w=512, h=512, clear=True, parts=[], cam=dict(p=[mid[i] + float(d[i]) * k for i in range(3)], t=mid, fov=30), shadow=float(np.linalg.norm(hi - lo)), sunDir=[-.6, .9, -.55], sunPower=2.0, amb=2.1, ambTop="#ffffff", ambBottom="#cbb7d8")
    for at in range(0, len(scenes), 22):
        shoot(scenes[at:at + 22], TMP)
    sheets = {}
    for s in scenes:
        v, i = s["name"].split("_")[2:]
        i = int(i)
        im = punch(Image.open(f"{TMP}/{s['name']}.png"), 1.1, 1.05)
        im = outline(fit(im, 512, 28), 13).resize((256, 256), Image.LANCZOS)
        page = v + str(i // 16 + 1)
        if page not in sheets:
            sheets[page] = Image.open(f"{IMAGES}/Animals{page}.png").convert("RGBA") if only else Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
        S = sheets[page]
        S.paste(im, (i % 4 * 256, i % 16 // 4 * 256))
    for v, S in sheets.items():
        S.save(f"{IMAGES}/Animals{v}.png")


def fx():
    os.makedirs(IMAGES, exist_ok=True)
    k = 4

    def canvas(w, h):
        im = Image.new("RGBA", (w * k, h * k), (255, 255, 255, 0))
        return im, ImageDraw.Draw(im)

    def save(im, name):
        im.resize((im.width // k, im.height // k), Image.LANCZOS).save(f"{IMAGES}/{name}.png")

    im, d = canvas(128, 128)
    blobs = [(64, 66, 38), (38, 74, 25), (92, 72, 25), (54, 44, 24), (80, 46, 22)]
    for x, y, r in blobs:
        d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=(214, 214, 224, 255))
    for x, y, r in blobs:
        d.ellipse([(x - r + 2) * k, (y - r - 1) * k, (x + r - 6) * k, (y + r - 11) * k], fill=(255, 255, 255, 255))
    save(im, "Puff")

    def star(d, cx, cy, r, r2, fill):
        pts = [(cx + math.sin(i * math.pi / 5) * (r if i % 2 == 0 else r2), cy - math.cos(i * math.pi / 5) * (r if i % 2 == 0 else r2)) for i in range(10)]
        pts = [(cx + (x - cx) * .84, cy + (y - cy) * .84) for x, y in pts]
        d.polygon(pts, fill=fill)
        d.line(pts + pts[:2], fill=fill, width=int(r * .26), joint="curve")
    im, d = canvas(128, 128)
    star(d, 64 * k, 68 * k, 60 * k, 31 * k, (222, 214, 214, 255))
    star(d, 64 * k, 66 * k, 47 * k, 24 * k, (255, 255, 255, 255))
    save(im, "Star")

    def heart(d, cx, cy, s, fill):
        pts = []
        for i in range(80):
            t = i / 80 * 2 * math.pi
            pts.append((cx + 16 * math.sin(t) ** 3 * s, cy - (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) * s))
        d.polygon(pts, fill=fill)
    im, d = canvas(128, 128)
    heart(d, 64 * k, 60 * k, 3.5 * k, NAVY + (255,))
    heart(d, 64 * k, 60 * k, 2.95 * k, (255, 79, 129, 255))
    d.ellipse([34 * k, 36 * k, 52 * k, 50 * k], fill=(255, 190, 208, 255))
    save(im, "Heart")

    font = ImageFont.truetype(os.environ.get("FREDOKA", os.environ.get("SP", "/tmp/gatwork") + "/mock/Fredoka.ttf"), 110 * k)
    try:
        font.set_variation_by_axes([700, 100])
    except Exception:
        pass
    im, d = canvas(128, 128)
    d.text((64 * k, 62 * k), "Z", font=font, anchor="mm", fill=(255, 255, 255, 255), stroke_width=9 * k, stroke_fill=NAVY + (255,))
    save(im, "Zed")

    im, d = canvas(256, 256)
    for i in range(6):
        a = i * 60
        d.arc([14 * k, 14 * k, 242 * k, 242 * k], a + 7, a + 53, fill=NAVY + (150,), width=36 * k)
        d.arc([20 * k, 20 * k, 236 * k, 236 * k], a + 9, a + 51, fill=(255, 255, 255, 255), width=24 * k)
    d.ellipse([112 * k, 112 * k, 144 * k, 144 * k], fill=(255, 255, 255, 255))
    save(im, "Ring")

    im, d = canvas(128, 128)
    def arrow(g, fill):
        pts = [(64, 118), (18, 66), (44, 66), (44, 14), (84, 14), (84, 66), (110, 66)]
        p = [(x * k, y * k) for x, y in pts]
        d.polygon(p, fill=fill)
        d.line(p + [p[0], p[1]], fill=fill, width=int(g * 2 * k), joint="curve")
    arrow(9, NAVY + (255,))
    arrow(1, (255, 255, 255, 255))
    save(im, "Point")

    im, d = canvas(120, 60)
    for i, c in enumerate(((255, 255, 255, 255), (222, 216, 228, 255))):
        d.rectangle([i * 60 * k, 0, (i + 1) * 60 * k - 1, 28 * k], fill=c)
        d.ellipse([i * 60 * k, -2 * k, (i + 1) * 60 * k - 1, 58 * k], fill=c)
    save(im, "Awning")


if __name__ == "__main__":
    for what in sys.argv[1:]:
        if what == "icons":
            sheet(ICONS, "Icons")
        elif what == "animals":
            animals()
        elif what == "more":
            sheet(icons2.MORE, "More")
        elif what == "extra":
            sheet(icons3.EXTRA, "Extra")
        elif what == "event":
            import icons4
            MAKE.update(icons4.MAKE)
            sheet(icons4.EVENT, "Event")
        elif what == "wild":
            import icons5
            MAKE.update(icons5.MAKE)
            sheet(icons5.WILD, "Wild")
        elif what == "lab":
            import icons6
            MAKE.update(icons6.MAKE)
            sheet(icons6.LAB, "Lab")
        elif what == "eggs":
            import eggs
            MAKE.update(eggs.ALL)
            sheet([n for n in eggs.ALL if n != "EggNest"], "Eggs")
        elif what == "art":
            icons2.art(IMAGES)
            swish()
        elif what == "gear2":
            sheet(GEAR2, "Gear2")
        elif what == "gear":
            sheet(GEAR, "Gear")
        else:
            fx()
