"""Fifth icon sheet: lobby events. Used by icons.py: python icons.py wild"""
import math

import numpy as np

from icons2 import disc, new, slab


def escape():
    m, p = new("i", 17, 10)
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    a = np.degrees(np.arctan2(p.Y, p.X))
    ring = (np.abs(r - 14.2) < 1.9) & ((a > 62) | (a < -128))
    slab(p, ring, "ffffff", 3, 6)
    slab(p, (np.abs(r - 14.2) < 1) & ((a > 62) | (a < -128)), "39d5ff", 2.4, 6)
    for k, c, z in ((1.2, "ffffff", 2.6), (0, "39d5ff", 1.8)):
        slab(p, (p.X > 5 - k) & (p.X < 12.6 + k) & (np.abs(p.Y - 13) < (12.6 - p.X) * .8 + k), c, z, 6)
    p.put(p.rbox((0, -2, 0), (9, 7.2, 5.4), 3), "ff8a2a", True)
    for s in (-1, 1):
        t = np.clip((p.Y - 3) / 9, 0, 1)
        ear = (np.abs(p.X - s * (6 + t * 1.4)) < 3.6 * (1 - t) + .5) & (p.Y > 3) & (p.Y < 12)
        slab(p, ear, "ff8a2a", -2.6, 2.4)
        slab(p, (np.abs(p.X - s * (6 + t * 1.4)) < 2 * (1 - t) + .1) & (p.Y > 3.6) & (p.Y < 9.6), "6b2f1c", -3.4, 0)
        p.paint((np.abs(p.X - s * 6.6) < 3.6) & (p.Y < -3.4) & (p.Z < 1), "fff4dc", True)
        p.paint((np.abs(p.X - s * 4) < 1.8) & (np.abs(p.Y + 1) < 2.4) & (p.Z < -3), "ffffff", True)
        p.paint((np.abs(p.X - s * 3.6) < 1.15) & (np.abs(p.Y + 1.3) < 1.8) & (p.Z < -3), "241a2e", True)
    p.put(p.rbox((0, -5.8, -4.4), (3.8, 2.6, 3), 1.6), "fff4dc", True)
    p.put(p.ell((0, -4.4, -7.4), (1.7, 1.3, 1.2)), "241a2e", True)
    return m


def jar():
    m, p = new("i", 17, 10)
    r = np.sqrt(p.X ** 2 + (p.Z * 1.5) ** 2)
    belly = np.interp(p.Y, [-14, -12, -8, 2, 6, 8], [8.4, 10.6, 11.6, 11.4, 9, 7.6])
    body = (r < belly) & (p.Y > -14) & (p.Y < 8)
    p.put(body, "bfeaff", True)
    fill = 1.4 + np.sin(p.X * .8) * .7
    p.paint(body & (p.Y < fill) & (np.abs(p.X) < belly - 1.7), "ffc62a", True)
    for x, y, s in ((-6, -10, 2.6), (0, -11, 2.7), (6, -10, 2.6), (-7.6, -5, 2.4), (-2.6, -5.8, 2.6), (3, -5.4, 2.6), (7.8, -4.6, 2.3), (-5, -.4, 2.5), (.4, -.4, 2.6), (5.6, .2, 2.5)):
        front = body & (p.Z < 0) & (np.abs(p.X) < belly - 1.5)
        p.paint(front & disc(p, x, y, s), "e08a0c", True)
        p.paint(front & disc(p, x, y, s * .68), "fff07a", True)
    p.paint(body & (p.Z < 0) & (np.abs(p.X + 8.4) < .9) & (p.Y > -8) & (p.Y < 4.6), "ffffff", True)
    p.put((r < 9.4) & (p.Y >= 8) & (p.Y < 11.4), "ff8a2a", True)
    p.put((r < 8) & (p.Y >= 11.4) & (p.Y < 13), "ffb84a", True)
    p.paint((p.Y >= 9.2) & (p.Y < 10.2) & (r > 8.6), "c95a10", True)
    slab(p, disc(p, 0, -3.6, 6.4), "ffffff", -8.6, -5)
    slab(p, disc(p, 0, -5, 2.9), "ff5a4d", -9.6, -5)
    for x, y in ((-3.7, -2.2), (-1.4, .1), (1.6, .1), (3.8, -2.2)):
        slab(p, disc(p, x, y, 1.35), "ff5a4d", -9.6, -5)
    return m


def tug():
    m, p = new("i", 17, 10)
    r = np.sqrt(((p.X - 4.5) / 1.1) ** 2 + ((p.Y + 5) / 1.05) ** 2)
    p.put((r < 10) & (p.Y > -13) & (np.abs(p.Z) < 5), "9a6238", True)
    p.put((r < 10) & (r > 7.6) & (p.Y > 0) & (np.abs(p.Z) < 5.6), "56c83c", True)
    hole = ((p.X - 4) / 6) ** 2 + ((p.Y + 7) / 5.4) ** 2 < 1
    slab(p, hole & (p.Y > -12.4), "1d120c", -5.8, -4.6)
    line = -7 + np.clip(4 - p.X, 0, 40) ** 1.12 * .98
    wide = np.interp(p.X, [-12, -8.5, -3, 6], [4.4, 6.6, 4.9, 3.8])
    tail = (np.abs(p.Y - line) < wide) & (p.X > -11.5) & (p.X < 6)
    slab(p, tail, "ff8a2a", -9.4, -5.8)
    for x in (-.8, -5.4):
        slab(p, tail & (np.abs(p.X - x) < 1.35), "ffffff", -9.6, -5.8)
    slab(p, tail & (p.X < -8.6), "ffffff", -9.6, -5.8)
    return m


def race():
    m, p = new("i", 17, 10)
    slab(p, (np.abs(p.X + 11.5) < 1.7) & (np.abs(p.Y) < 15), "8a5a34", 1, 5)
    wave = np.sin((p.X + 10) * .32) * 1.2
    cloth = (p.X > -10) & (p.X < 14) & (p.Y - wave > -2) & (p.Y - wave < 14)
    slab(p, cloth, "ffffff", 1.6, 4.4)
    dark = ((np.floor((p.X + 10) / 4) + np.floor((p.Y - wave + 2) / 4)) % 2) < 1
    slab(p, cloth & dark, "241a2e", 1.2, 4.4)
    p.put(p.rbox((1, -7, -3), (9.4, 6.6, 5.4), 3), "39c8ff", True)
    for s in (-1, 1):
        slab(p, (np.abs(p.X - 1 - s * 7) < 2.3) & (p.Y > -3) & (p.Y < 5), "39c8ff", -4.6, .6)
        slab(p, (np.abs(p.X - 1 - s * 7) < 1.1) & (p.Y > -2) & (p.Y < 3.4), "ff9ecb", -5, 0)
        p.paint((np.abs(p.X - 1 - s * 4) < 1.9) & (np.abs(p.Y + 6) < 2.4) & (p.Z < -5), "ffffff", True)
        p.paint((np.abs(p.X - 1 - s * 3.6) < 1.2) & (np.abs(p.Y + 6.2) < 1.8) & (p.Z < -5), "241a2e", True)
    p.put(p.rbox((1, -10.4, -7.6), (3.8, 2.4, 2.6), 1.6), "fff4dc", True)
    p.put(p.ell((1, -9.2, -10.2), (1.6, 1.2, 1)), "241a2e", True)
    return m


def giantnap():
    m, p = new("i", 17, 10)
    p.put(p.rbox((-1.5, -4, 0), (12, 8.4, 6.4), 4), "a58bff", True)
    for s in (-1, 1):
        t = np.clip((p.Y - 2) / 10, 0, 1)
        horn = (np.abs(p.X + 1.5 - s * (8 + t * 2)) < 2.8 * (1 - t) + .6) & (p.Y > 2) & (p.Y < 11)
        slab(p, horn, "fff0c8", -2.4, 2.4)
        lid = (np.abs(p.X + 1.5 - s * 5.4) < 3) & (np.abs(p.Y + 2.4 + np.abs(p.X + 1.5 - s * 5.4) * -.28) < .85)
        slab(p, lid, "241a2e", -7, -5)
        p.paint((np.abs(p.X + 1.5 - s * 8.6) < 1.8) & (np.abs(p.Y + 6) < 1.2) & (p.Z < -4), "ff9ecb", True)
    p.put(p.rbox((-1.5, -8.4, -5.4), (6, 3.4, 3), 2), "d9ccff", True)
    for s in (-1, 1):
        p.paint((np.abs(p.X + 1.5 - s * 2.4) < .9) & (np.abs(p.Y + 7) < .9) & (p.Z < -6), "5a43b8", True)

    def zed(x, y, k, color):
        q = (np.abs(p.X - x) < k) & (np.abs(p.Y - y) < k)
        bar = np.abs(np.abs(p.Y - y) - k * .78) < k * .24
        line = np.abs((p.Y - y) - (p.X - x)) < k * .34
        slab(p, (np.abs(p.X - x) < k * 1.24) & (np.abs(p.Y - y) < k * 1.28), "ffffff", -3, 0)
        slab(p, q & (bar | line), color, -4.4, -3)
    zed(8.6, 10.4, 4.4, "3f6bff")
    zed(.6, 12.4, 2.6, "3f6bff")
    return m


def conga():
    m, p = new("i", 17, 10)
    p.put(p.rbox((0, -5, 0), (9.6, 7.4, 5.6), 2.6), "ff8fc0", True)
    for s in (-1, 1):
        p.put(p.rbox((s * 7.4, 2.6, -1), (2.4, 2.8, 2), 1), "f06aa6", True)
        p.paint((np.abs(p.X - s * 4.4) < 1.9) & (np.abs(p.Y + 2.6) < 2.6) & (p.Z < -3), "ffffff", True)
        p.paint((np.abs(p.X - s * 4) < 1.2) & (np.abs(p.Y + 2.9) < 1.9) & (p.Z < -3), "241a2e", True)
    p.put(p.rbox((0, -7.4, -5.4), (4, 2.6, 2.2), 1), "ffb8d8", True)
    for s in (-1, 1):
        slab(p, (np.abs(p.X - s * 1.7) < .8) & (np.abs(p.Y + 7.4) < 1.1), "a8406c", -8.4, -7.2)
    for y, r, c in ((2.4, 6.4, "4ab8ff"), (5.2, 5, "ffd84a"), (8, 3.6, "4ab8ff"), (10.8, 2.2, "ffd84a")):
        p.put((np.sqrt(p.X ** 2 + p.Z ** 2) < r) & (p.Y >= y) & (p.Y < y + 2.8), c, True)
    p.put(p.ell((0, 14.6, 0), (2.6, 2.4, 2.6)), "ff4a5e", True)
    return m


def power():
    m, p = new("i", 17, 10)
    x, y = p.X * .96 + (p.Y + 3.4) * .28, (p.Y + 3.4) * .96 - p.X * .28
    r = np.sqrt(y ** 2 + p.Z ** 2)
    far = np.abs(x)
    p.put((r < 2.1) & (far < 15.4), "e8ecf6", True)
    for near, end, size, tone, edge in ((4.4, 8, 9.4, "ff8a2a", "ffb35a"), (8.6, 11.6, 7.4, "ffcf3a", "ffe88a"), (12, 14, 4.8, "ff5a4d", "ff8f7c")):
        plate = (r < size) & (far >= near) & (far < end)
        p.put(plate, tone, True)
        p.paint(plate & (r > size - 1.6), edge, True)

    def bolt(g):
        a, b = p.X - 8, p.Y - 7.4
        top = (b > -1 - g) & (b < 7 + g) & (np.abs(a - b * .42) < 2.7 + g)
        low = (b <= 1 + g) & (b > -7.4 - g) & (np.abs(a - b * .42 - .8) < 2.3 + g + b * .27)
        return top | low
    slab(p, bolt(1.3), "ffffff", -9.6, -6)
    slab(p, bolt(0), "39d5ff", -10, -9)
    return m


def slumber():
    m, p = new("i", 17, 10)
    r = np.sqrt((p.X + 1) ** 2 + (p.Y + 3) ** 2 + (p.Z * 1.5) ** 2)
    body = (r < 12.6) & (np.sqrt((p.X - 6.6) ** 2 + (p.Y + 1) ** 2) > 9)
    p.put(body, "ffe58a", True)
    p.paint(body & (r > 11), "ffc94a", True)
    front = body & (p.Z < 0)
    p.paint(front & (np.abs(p.X + 7.6) < 2.3) & (np.abs(p.Y + 1.4 - (p.X + 7.6) ** 2 * .2) < .7), "6a3d1c", True)
    p.paint(front & disc(p, -7, -6, 1.5), "ff9f8a", True)
    k = np.clip((p.Y - 5) / 9, 0, 1)
    p.put((np.sqrt((p.X + 3 - k * 9) ** 2 + (p.Z * 1.2) ** 2) < 7 * (1 - k) + .8) & (p.Y > 5) & (p.Y < 14), "5f7dff", True)
    p.put((np.sqrt((p.X + 3) ** 2 + (p.Z * 1.2) ** 2) < 8) & (np.abs(p.Y - 5) < 1.7), "ffffff", True)
    p.put(p.ell((7.4, 13.4, 0), (2.5, 2.5, 2.5)), "ffffff", True)
    for x, y, k in ((8.4, 5, 3.4), (12.4, -2, 2.3)):
        q = (np.abs(p.X - x) < k) & (np.abs(p.Y - y) < k)
        line = (np.abs(np.abs(p.Y - y) - k * .76) < k * .26) | (np.abs((p.Y - y) - (p.X - x)) < k * .36)
        slab(p, (np.abs(p.X - x) < k * 1.3) & (np.abs(p.Y - y) < k * 1.3), "ffffff", -3, 0)
        slab(p, q & line, "3f6bff", -4.4, -3)
    return m


def bath():
    """a rubber duck in foam"""
    m, p = new("i", 17, 13)
    p.put(p.ell((1, -4, 0), (11.4, 7.4, 8)), "ffd02e", True)
    p.put(p.ell((11, 1.4, 0), (3.4, 3.6, 3)), "ffd02e", True)
    p.put(p.ell((-4.6, 5.6, 0), (7.2, 7, 6.6)), "ffd93f", True)
    p.put(p.ell((-12, 4, 0), (4.4, 1.9, 3.8)), "ff8a2a", True)
    slab(p, disc(p, -7, 7.6, 1.9), "2b2440", -9, -4)
    slab(p, disc(p, -7.6, 8.4, .8), "ffffff", -9.6, -8)
    p.put(p.ell((4, -3, -7), (5, 3.4, 2.4)), "f0ad14", True)
    for x, y, r in ((-12, -10, 5), (-5, -12, 5.6), (3, -11, 5.4), (11, -10, 5.2), (-1, 12.4, 3.2), (-6, 13, 3.4)):
        p.put(p.ell((x, y, -4 if y < 0 else 0), (r, r * .85, r)), "ffffff", True)
        p.paint((p.ell((x + r * .3, y - r * .4, -4 if y < 0 else 0), (r, r * .6, r * 1.2)) < 0) & (np.abs(p.X - x) < r) & (p.Y < y - r * .3) & (np.abs(p.Y - y) < r), "e4d6fa", True)
    return m


def low(on):
    def make():
        """a phone with a bolt on its screen"""
        m, p = new("i", 17, 10)
        p.put(p.rbox((0, 0, 0), (8.6, 14.4, 2.6), 2.4), "2b2440", True)
        face = (np.abs(p.X) < 6.8) & (np.abs(p.Y) < 11.2)
        slab(p, face, "7be84a" if on else "b9b4c8", -3.4, -2)
        slab(p, face & (p.Y < -3), "46c22c" if on else "9a94ae", -3.4, -2)
        slab(p, (np.abs(p.X) < 2.2) & (np.abs(p.Y - 12.6) < .6), "6a5f8c", -3.4, -2)
        bolt = ((p.Y > -.6) & (np.abs(p.X - p.Y * .42) < 2.8 - p.Y * .12) & (p.Y < 8.6)) | ((p.Y <= 1.4) & (np.abs(p.X - p.Y * .42 - .6) < 2.6 + p.Y * .28) & (p.Y > -8.8))
        slab(p, bolt, "ffffff", -4.6, -3)
        if not on:
            slab(p, (np.abs(p.X - p.Y) < 2.6) & (np.abs(p.X) < 9.4), "ffffff", -6.4, -4.6)
            slab(p, (np.abs(p.X - p.Y) < 1.5) & (np.abs(p.X) < 8.6), "ff4a4a", -7, -6)
        return m
    return make


MAKE = dict(EvEscape=escape, EvJar=jar, EvTug=tug, EvConga=conga, EvRace=race, EvGiantNap=giantnap, EvPower=power, EvSlumber=slumber, LowOn=low(True), LowOff=low(False), EvBath=bath)
WILD = list(MAKE)
