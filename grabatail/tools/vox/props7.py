"""Sky events: the meteor, its crater, loose stones and the ring of the black hole."""
import math

import numpy as np

from props1 import one
from vox import hash3, pack

DARK, MID, PALE = "2b2140", "3d3059", "554578"
HOT, FIRE, DEEP = "fff0b4", "ffab3d", "ff5f3a"


def stone(p, c, r, seed):
    q = hash3(np.floor(p.X / 2), np.floor(p.Y / 2), np.floor(p.Z / 2), seed)
    d = np.sqrt((p.X - c[0]) ** 2 + (p.Y - c[1]) ** 2 + (p.Z - c[2]) ** 2)
    lump = np.sin(p.X * .62 + seed) + np.sin(p.Y * .55 + seed * 2) + np.sin(p.Z * .67 + seed * 3)
    m = d < r + lump * r * .07
    p.put(m, np.where(q > .66, pack(PALE), np.where(q > .3, pack(MID), pack(DARK))))
    a = np.abs(np.sin(p.X * .5 + np.sin(p.Y * .4 + seed) * 1.6 + p.Z * .22))
    b = np.abs(np.sin(p.Z * .46 + np.sin(p.X * .36 + seed) * 1.7 - p.Y * .3))
    crack = np.minimum(a, b)
    p.paint(m & (crack < .2), DEEP, True)
    p.paint(m & (crack < .12), FIRE, True)
    p.paint(m & (crack < .05), HOT, True)
    return m


def meteor():
    m, p = one("Meteor", .7, (-12, -12, -12), (12, 12, 12))
    body = stone(p, (0, 0, 0), 9.6, 1)
    for x, y, z, r in ((5, 4, -6, 2.6), (-6, -1, -6, 2.9), (1, 7.4, 4, 2.6), (-3, -7, 4, 2.4)):
        hole = np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2 + (p.Z - z) ** 2)
        p.cut(hole < r)
        p.paint(body & (hole >= r) & (hole < r + 1), DARK)
    nose = np.sqrt(p.X ** 2 + (p.Y + 9) ** 2 + p.Z ** 2)
    p.paint(body & (nose < 6), DEEP, True)
    p.paint(body & (nose < 4.6), FIRE, True)
    p.paint(body & (nose < 3), HOT, True)
    return m


def bit():
    m, p = one("MeteorBit", .7, (-5, -5, -5), (5, 5, 5))
    stone(p, (0, 0, 0), 3.5, 5)
    return m


def crater():
    m, p = one("Crater", .7, (-16, 0, -16), (16, 6, 16))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    turn = np.arctan2(p.X, p.Z)
    wave = np.sin(turn * 5 + 1) * .9 + np.sin(turn * 9) * .6
    rim = (r > 8 + wave * .3) & (r < 14 + wave)
    high = 3.6 - np.abs(r - 10.6) * .9 + np.sin(turn * 7 + 2) * .6
    q = hash3(np.floor(p.X / 2), np.floor(p.Y), np.floor(p.Z / 2), 3)
    p.put(rim & (p.Y < np.maximum(high, .9)), np.where(q > .6, pack("7a5a48"), np.where(q > .28, pack("614437"), pack("4a3330"))))
    p.put((r <= 9) & (p.Y < 1), "33233c")
    glow = (r <= 9) & (p.Y < 1)
    c = np.abs(np.sin(p.X * .8 + np.sin(p.Z * .6) * 1.5))
    p.paint(glow & (c < .4), DEEP, True)
    p.paint(glow & (c < .2) | glow & (r < 3.4), FIRE, True)
    p.paint(glow & (r < 2), HOT, True)
    for x, z, s in ((0, 0, 4), (4, 3, 1.8), (-4.6, 2, 2)):
        stone(p, (x, 1 if s < 3 else 1.6, z), s, 7)
    p.cut(p.Y < 0)
    return m


def holering():
    m, p = one("HoleRing", 1.4, (-31, -2, -31), (31, 2, 31))
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    turn = np.arctan2(p.X, p.Z)
    arm = np.sin(turn * 3 + r * .34) * 2.4 + np.sin(turn * 7 - r * .5)
    edge = r + arm * np.clip((r - 13) / 12, 0, 1)
    body = (r > 11.5) & (edge < 28) & (np.abs(p.Y) < np.where(r < 18, 1, np.where(r < 23, 1.6, 1)))
    p.put(body, "3a1a7a", True)
    for far, c in ((25.4, "5a26b0"), (22.8, "8a35d8"), (20.4, "c546e6"), (18.2, "ff5cc0"), (16.2, "ff8a4a"), (14.6, "ffc94a"), (13.2, "fff6d0")):
        p.paint(body & (edge < far), c, True)
    for k in range(9):
        a = k * 2 * math.pi / 9 + .4
        far = 28.5 + (k % 3)
        p.put(p.box(math.sin(a) * far - 1, math.sin(a) * far + 1, -1, 1, math.cos(a) * far - 1, math.cos(a) * far + 1), "8a35d8" if k % 2 else "ff5cc0", True)
    return m


ALL = dict(Meteor=meteor, MeteorBit=bit, Crater=crater, HoleRing=holering)
