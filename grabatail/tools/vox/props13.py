"""The potion lab in the lobby: a cauldron on a stone ring in front of a shelf of bottles, and the flask that floats over it. Front looks to -z"""
import math

import numpy as np

from props1 import one

INK, GOLD = "3a2b5c", "ffcf3a"
KINDS = (("5fe06a", "b6ffa8"), ("ffc928", "fff0a0"), ("4f9dff", "bfe0ff"), ("c46bff", "efc8ff"))


def flask(p, x, y, z, r, tone, light):
    """a round bottle with a cork"""
    d = np.sqrt((p.X - x) ** 2 + ((p.Y - y - r) * 1.05) ** 2 + (p.Z - z) ** 2)
    q = np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2)
    top = y + r * 1.8
    p.put((q < r * .42) & (p.Y > top) & (p.Y < top + r * .9), "e9f4ff", True)
    p.put(d < r, tone, True)
    p.paint((d < r) & (p.Y > y + r * 1.45), "e9f4ff", True)
    p.paint((d < r) & (p.X < x - r * .3) & (p.Y > y + r * .8) & (p.Z < z), light, True)
    p.put((q < r * .5) & (p.Y >= top + r * .8) & (p.Y < top + r * 1.4), "b9793f", True)


def lab():
    m, p = one("PotionLab", .5, (-17, 0, -15), (17, 34, 13))
    q = np.sqrt(p.X ** 2 + (p.Z + 1) ** 2)
    a = np.arctan2(p.Z + 1, p.X)
    p.put((q < 14) & (p.Y < 1.6), "8f96b2")
    p.paint((q < 14) & (np.floor((a + math.pi) / (math.pi / 9)) % 2 == 0) & (q > 9), "a2a9c2")
    p.put((q < 9.4) & (p.Y < 2.6), "777e9e")
    # shelf wall
    wood = "b97a45"
    for s in (-1, 1):
        p.put(p.box(min(s * 13, s * 15.6), max(s * 13, s * 15.6), 0, 28, 6, 11), "8a5630")
    p.put(p.box(-13, 13, 2, 27, 9, 11), wood)
    p.paint(p.box(-13, 13, 2, 27, 9, 11) & (np.floor(p.X / 3) % 2 == 0), "a96c3a")
    for y in (14, 21):
        p.put(p.box(-13, 13, y, y + 1.2, 5.6, 10), "8a5630")
    for i, (tone, light) in enumerate(KINDS):
        flask(p, -9.6 + i * 6.4, 15.2, 7.2, 2.2, tone, light)
    for i, k in enumerate((2, 0, 3, 1)):
        flask(p, -9.6 + i * 6.4, 22.2, 7.2, 1.7, *KINDS[k])
    # striped roof
    roof = (p.Y > 27 + (6 - p.Z) * -.32) & (p.Y < 29.6 + (6 - p.Z) * -.32) & (p.Z > -1) & (p.Z < 12) & (np.abs(p.X) < 16.6)
    p.put(roof, "8b4fe0")
    p.paint(roof & (np.floor((p.X + 16.6) / 4.15) % 2 == 1), "fff3ff")
    p.put(p.box(-16.6, 16.6, 22.6, 25, -1.6, -.4) & (np.floor((p.X + 16.6) / 4.15) % 2 == 0), "8b4fe0")
    p.put(p.box(-16.6, 16.6, 23.4, 25, -1.6, -.4) & (np.floor((p.X + 16.6) / 4.15) % 2 == 1), "fff3ff")
    # fire
    for k in range(5):
        t = k * math.pi * 2 / 5 + .3
        p.put(p.chain([(math.cos(t) * 6, 3, -5 + math.sin(t) * 5), (math.cos(t) * 2, 4, -5 + math.sin(t) * 1.6)], (1, .9)), "7a4a28", True)
    p.put(p.ell((0, 3.6, -5), (4.4, 2, 4)), "ff8a2a", True)
    # cauldron
    r = np.sqrt(p.X ** 2 + (p.Z + 5) ** 2)
    pot = np.sqrt((r / 8) ** 2 + ((p.Y - 9.6) / 5.6) ** 2) < 1
    p.put(pot & (p.Y < 13.4), INK, True)
    p.paint(pot & (p.Y < 13.4) & (p.X < -3) & (p.Y > 9) & (p.Y < 11), "6d559c", True)
    p.put((r < 7.8) & (r > 5.8) & (p.Y > 12.6) & (p.Y < 14.6), "57428a", True)
    p.cut((r < 5.8) & (p.Y > 11.4) & (p.Y < 16))
    p.put((r < 6) & (p.Y > 11) & (p.Y < 13.4), "5fe06a", True)
    p.paint((r < 6) & (np.sin(p.X * 1.1) + np.cos(p.Z * 1.3) > .8) & (p.Y > 12) & (p.Y < 13.4), "b6ffa8", True)
    for x, z, s in ((-2.4, -6.6, 1.7), (2.6, -3.4, 1.4), (1.6, -7.8, 1.1)):
        p.put(p.ell((x, 13.6, z), (s, s, s)), "a4ff94", True)
    star = np.abs(p.X) + np.abs(p.Y - 9) < 2.6
    p.paint(star & pot & (p.Z < -8), GOLD, True)
    for s in (-1, 1):
        p.put((np.sqrt((p.X - s * 8.4) ** 2 + (p.Y - 10.4) ** 2) < 1.9) & (np.sqrt((p.X - s * 8.4) ** 2 + (p.Y - 10.4) ** 2) > .8) & (np.abs(p.Z + 5) < .9), GOLD, True)
    # open book on a stump
    p.put((np.sqrt((p.X - 11.6) ** 2 + (p.Z + 8) ** 2) < 2.6) & (p.Y > 1) & (p.Y < 7), "a96c3a", True)
    p.put(p.box(8.6, 14.6, 7, 8, -10.4, -5.6), "ff4f8f", True)
    p.put(p.box(9, 14.2, 8, 8.8, -10, -6), "fff8e8", True)
    p.paint(p.box(11.4, 12, 8, 8.8, -10, -6), "d9cbb0", True)
    return m


def potion():
    m, p = one("PotionFlask", .28, (-9, 0, -9), (9, 20, 9))
    flask(p, 0, 0, 0, 7, *KINDS[3])
    for x, y, z in ((3, 5, -5), (-4, 4, -4.4), (1, 9, -6)):
        p.paint((np.abs(p.X - x) + np.abs(p.Y - y) < 1.4) & (p.Z < 0) & (p.v > 0), "ffffff", True)
    return m


ALL = dict(PotionLab=lab, PotionFlask=potion)
