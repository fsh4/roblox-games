"""Things that hang in the sky during events: the Yin Yang disc with its two koi, the sleeping moon and the golden dumbbell"""
import math

import numpy as np

from props1 import one

INK, WHITE, GOLD = "241f33", "fbf8ff", "ffcf3a"


def yinyang():
    """the disc looks to -z"""
    m, p = one("SkyDuo", 1.1, (-27, -27, -4), (27, 27, 4))
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    a = np.arctan2(p.Y, p.X)
    disc = (r < 22) & (np.abs(p.Z) < 2)
    up, low = np.sqrt(p.X ** 2 + (p.Y - 11) ** 2), np.sqrt(p.X ** 2 + (p.Y + 11) ** 2)
    dark = ((p.X > 0) & (up > 11)) | (low < 11)
    p.put(disc, WHITE, True)
    p.paint(disc & dark, INK, True)
    seam = disc & (np.abs(p.Z) > 1)
    p.paint(seam & ~dark & ((r > 20.4) | ((np.abs(up - 11) < 1) & (p.X > 0)) | ((np.abs(low - 11) < 1) & (p.X < 0))), "ddd2f2", True)
    p.paint(seam & dark & ((r > 20.4) | ((np.abs(up - 11) < 1) & (p.X > 0)) | ((np.abs(low - 11) < 1) & (p.X < 0))), "453a66", True)
    for y, face, ring, core in ((11, INK, "8a7cc0", "4b3f73"), (-11, WHITE, "c9bdf0", "ffffff")):
        near = np.sqrt(p.X ** 2 + (p.Y - y) ** 2)
        p.put((near < 4.4) & (np.abs(p.Z) < 3), ring, True)
        p.put((near < 3.4) & (np.abs(p.Z) < 3.6), face, True)
        p.paint((np.sqrt((p.X + 1.1) ** 2 + (p.Y - y - 1.1) ** 2) < 1.2) & (np.abs(p.Z) > 2.4), core, True)
    for x, y in ((9, 6), (14, -2), (16, 7), (10, 14), (12, -8), (5, -2)):
        q = np.abs(p.X - x) + np.abs(p.Y - y)
        p.paint(disc & dark & (np.abs(p.Z) > 1) & (q < 1.3), "b9a8ff", True)
    for x, y in ((-9, -4), (-14, 4), (-11, -11), (-8, 8), (-15, -4)):
        cloud = (np.sqrt((p.X - x) ** 2 + ((p.Y - y) * 1.5) ** 2) < 2.2) | (np.sqrt((p.X - x - 2.2) ** 2 + ((p.Y - y + .4) * 1.6) ** 2) < 1.6)
        p.paint(disc & ~dark & (np.abs(p.Z) > 1) & cloud, "e6dcfa", True)
    rim = (r >= 22) & (r < 24.6) & (np.abs(p.Z) < 3)
    p.put(rim, GOLD, True)
    p.paint(rim & (np.abs(p.Z) > 2) & (r < 23), "e09a1a", True)
    p.paint(rim & (np.floor((a + math.pi) / (math.pi / 16)) % 4 == 0) & (np.abs(p.Z) > 2), "fff0a8", True)
    for k in range(8):
        t = k * math.pi / 4
        x, y = math.cos(t) * 24.4, math.sin(t) * 24.4
        p.put(p.ell((x, y, 0), (2.4, 2.4, 3.4)), WHITE if k % 2 else INK, True)
    return m


def koi(name, body, spot, fin, eye):
    def make():
        """swims to -z"""
        m, p = one(name, .55, (-9, -6, -13), (9, 8, 15))
        bend = np.sin((p.Z + 4) * .2) * 1.6 * np.clip((p.Z + 3) / 10, 0, 1.4)
        wide = np.interp(p.Z, [-12, -10, -6, 0, 6, 10], [1.4, 3, 4.4, 4.2, 2.4, 1.1])
        inside = ((p.X - bend) / wide) ** 2 + (p.Y / (wide * .92)) ** 2 < 1
        p.put(inside & (p.Z > -12) & (p.Z < 10), body, True)
        for x, z, r in ((1.6, -7, 2.6), (-2, -1.6, 2.8), (1.2, 4, 2.4)):
            p.paint(inside & (p.Y > .6) & (np.sqrt((p.X - bend - x) ** 2 + (p.Z - z) ** 2) < r), spot, True)
        tail = (np.abs(p.X - bend) < (p.Z - 8.4) * .92) & (p.Z > 8.6) & (p.Z < 14.4 - np.clip(3 - np.abs(p.X - bend), 0, 3)) & (np.abs(p.Y) < .8)
        p.put(tail, fin, True)
        p.put((np.abs(p.X - bend) < .7) & (p.Y > 2) & (p.Y < 6.2 - np.abs(p.Z + 1) * .5) & (p.Z > -6) & (p.Z < 5), fin, True)
        for s in (-1, 1):
            q = s * p.X
            p.put((q > 3) & (q < 8) & (np.abs(p.Z + 4 - (q - 3) * .8) < 2.4 - (q - 3) * .26) & (np.abs(p.Y + 1.2) < .7), fin, True)
            p.put(p.ell((s * 3.1, 1, -8.6), (1, 1.2, 1.2)), "ffffff", True)
            p.put(p.ell((s * 3.6, 1, -9), (.7, .8, .8)), eye, True)
            p.put(p.chain([(s * 1.6, -1, -11.6), (s * 2.8, -2, -12.4)], (.5, .4)), fin, True)
        return m
    return make


def moon():
    """a sleeping crescent moon with a night cap, looks to -z"""
    m, p = one("SkyMoon", .9, (-24, -24, -8), (24, 32, 8))
    r = np.sqrt(p.X ** 2 + p.Y ** 2 + (p.Z * 1.7) ** 2)
    bite = np.sqrt((p.X - 9) ** 2 + (p.Y - 3) ** 2) < 14.6
    body = (r < 20) & ~bite
    p.put(body, "fff0b0")
    p.paint(body & (np.sqrt(p.X ** 2 + p.Y ** 2) > 17.6), "ffdc7a")
    for x, y, s in ((-12, 9, 2.6), (-8, -13, 3), (2, -16.4, 2), (-15.4, -5, 1.8)):
        p.paint(body & (np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2) < s), "ffe08e", True)
    front = body & (p.Z < 0)
    lid = np.abs(p.Y - 1 - ((p.X + 11.6) ** 2) * .13) < 1.05
    p.paint(front & lid & (np.abs(p.X + 11.6) < 4), "7a4a2a", True)
    p.paint(front & (np.sqrt((p.X + 11.6) ** 2 + ((p.Y + 4) * 1.4) ** 2) < 2), "ff9f8a", True)
    p.paint(front & (np.sqrt((p.X + 6) ** 2 + (p.Y + 6.6) ** 2) < 1.5), "7a4a2a", True)
    cap = np.clip((p.Y - 12) / 16, 0, 1)
    lean = -3 + cap * 12 + cap ** 2 * 5
    p.put((np.sqrt((p.X - lean) ** 2 + (p.Z * 1.3) ** 2) < 10.4 * (1 - cap) + 1) & (p.Y > 13) & (p.Y < 28), "6f8cff")
    p.paint((np.floor((p.Y - 13) / 3) % 2 == 1) & (p.Y > 15.4), "8fb0ff")
    p.put((np.sqrt((p.X + 3) ** 2 + (p.Z * 1.25) ** 2) < 11.6) & (np.abs(p.Y - 13.4) < 2.2), "ffffff", True)
    p.put(p.ell((14.4, 27.4, 0), (3.2, 3.2, 3.2)), "ffffff", True)
    return m


def dumbbell():
    m, p = one("SkyPower", .8, (-30, -15, -15), (30, 15, 15))
    r = np.sqrt(p.Y ** 2 + p.Z ** 2)
    x = np.abs(p.X)
    p.put((r < 2.8) & (x < 28), "e8ecf6", True)
    p.paint((r < 3.2) & (x < 9) & (np.floor(p.X + 60) % 2 == 0), "a9b2c8", True)
    p.put((r < 4) & (x < 11.4) & (x > 9.4), GOLD, True)
    for near, far, size, tone, edge in ((11.4, 16, 13.4, "ff8a2a", "ffb35a"), (16.6, 20.6, 10.8, GOLD, "ffe88a"), (21.2, 24.4, 8, "ff5a4d", "ff8f7c")):
        plate = (r < size) & (x >= near) & (x < far)
        p.put(plate, tone, True)
        p.paint(plate & (r > size - 1.8), edge, True)
    p.put((r < 4) & (x >= 24.4) & (x < 27), GOLD, True)
    a = np.arctan2(p.Y, p.Z)
    star = r < 3.6 + 2.6 * np.abs(np.cos((a - math.pi / 2) * 2.5)) ** 2.2
    p.paint(star & (x > 23.2) & (x < 24.4), "ffffff", True)
    return m


ALL = dict(SkyDuo=yinyang, KoiYin=koi("KoiYin", INK, "6d5bb0", "4a3f78", "ffffff"), KoiYang=koi("KoiYang", WHITE, "ff7a4a", "e2d6fb", INK), SkyMoon=moon, SkyPower=dumbbell)
