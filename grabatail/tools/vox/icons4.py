"""Fourth icon sheet: road events, tutorial cursor, pen upgrade, barn moves. Used by icons.py: python icons.py event"""
import math

import numpy as np

from icons2 import disc, new, oval, slab


def head(coat, dark, muzzle, horn, hat=None):
    def f():
        m, p = new("i", 17, 10)
        p.put(p.rbox((0, 1.5, 0), (8, 7.6, 5), 2.6), coat, True)
        p.put(p.rbox((0, -8, -2), (7, 4.4, 5), 2.2), muzzle, True)
        for s in (-1, 1):
            p.put(p.chain([(s * 7, 6, 0), (s * 12.4, 6.4, 0), (s * 14.4, 11, 0), (s * 11.8, 15, 0)], (2.6, 2.5, 2.1, 1)), horn, True)
            p.put(p.rbox((s * 9.8, 1.6, 1), (3, 1.8, 1.6), 1), dark, True)
            p.paint((np.abs(p.X - s * 3.4) < 1.7) & (np.abs(p.Y - 1.4) < 2.5) & (p.Z < -3), "ffffff", True)
            p.paint((np.abs(p.X - s * 2.9) < 1.05) & (np.abs(p.Y - 1) < 1.8) & (p.Z < -3), "241a2e", True)
            p.paint((np.abs(p.X - s * 3.4) < 2.6) & (np.abs(p.Y - 4.2 - (p.X - s * 3.4) * s * .5) < .8) & (p.Z < -3), dark, True)
            p.paint((np.abs(p.X - s * 2.8) < 1.2) & (np.abs(p.Y + 7.4) < 1.4) & (p.Z < -4), dark, True)
        if hat:
            hat(p)
        else:
            p.put(p.ell((0, 9, -1), (4.4, 2.8, 3.8)), dark, True)
        return m
    return f


def leaf(p):
    for a in range(4):
        t = math.radians(45 + 90 * a)
        cx, cy = math.cos(t) * 3.7, 9.6 + math.sin(t) * 3.7
        slab(p, disc(p, cx, cy, 3.1), "eaffd2", -7.6, -4)
        slab(p, disc(p, cx, cy, 2.1), "2f9a45", -8.2, -4)
    slab(p, disc(p, 0, 9.6, 1.5), "2f9a45", -8.4, -4)


def money(p):
    slab(p, disc(p, 0, 9.4, 5.4), "e08a0c", -7.4, -4)
    slab(p, disc(p, 0, 9.4, 4.2), "ffe45a", -8, -4)
    slab(p, (np.abs(p.X) < 1) & (np.abs(p.Y - 9.4) < 2.6), "e08a0c", -8.6, -4)


def grow(p):
    y = p.Y - 10.4
    for k, c, z in ((1.5, "ffffff", -7.6), (0, "38c926", -8.3)):
        shape = ((np.abs(p.X) < 2 + k) & (y < 1) & (y > -5 - k)) | ((np.abs(p.X) < (5.4 - y) + k * .6) & (y > 0 - k) & (y < 5.4 + k))
        slab(p, shape, c, z, -4)


def party(p):
    r = np.sqrt(p.X ** 2 + (p.Z + 1) ** 2)
    cone = (p.Y > 7) & (p.Y < 17) & (r < (17.6 - p.Y) * .56)
    p.put(cone, "8b4dff", True)
    p.paint(cone & (np.floor((p.Y - 7) / 2.4 + p.X * .16) % 2 == 0), "ffe03a", True)
    p.put(p.ell((0, 16.6, -1), (2.3, 2.3, 2.3)), "ff4f9e", True)
    p.put((p.Y > 6.4) & (p.Y < 8.4) & (r < 6.8), "ff4f9e", True)


def meteor():
    m, p = new("i", 17, 9)
    u, v = (p.X - p.Y) * .7071, (p.X + p.Y) * .7071
    tail = v + 3
    k = np.clip(tail / 23, 0, 1)
    edge = 9.2 * (1 - k ** 1.4) + np.sin(v * .9) * 1.1 + np.sin(v * .5 + u * .8) * .9
    fire = (tail > 0) & (np.sqrt(u ** 2 + (p.Z * 1.3) ** 2) < edge)
    p.put(fire, "ff4a1a", True)
    for w, c in ((.74, "ff8d1a"), (.48, "ffc92e"), (.24, "fff7a8")):
        p.paint(fire & (np.abs(u) < edge * w - np.maximum(tail - 12, 0) * .1), c, True)
    p.put(p.ell((-3.6, -3.6, -.6), (8.6, 8.6, 7.6)), "6a4fd8", True)
    rock = p.ell((-3.6, -3.6, -.6), (8.8, 8.8, 7.8)) < 0
    for x, y, s in ((-6.6, -1.2, 2.3), (-1, -6.4, 2.7), (-7.8, -7, 1.5), (-2, -.2, 1.3)):
        p.paint(rock & disc(p, x, y, s) & (p.Z < 0), "3e2a9c", True)
        p.paint(rock & disc(p, x + .5, y - .5, s * .55) & (p.Z < 0), "2a1a78", True)
    return m


def hole():
    m, p = new("i", 17, 9)
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    a = np.arctan2(p.Y, p.X)
    swirl = (a / (2 * math.pi) * 3 - np.log(np.maximum(r, 1)) * 1.7) % 1
    lip = 14.6 + np.cos(3 * (a - np.log(15) * 1.7 * 2 * math.pi / 3)) * 1.6
    slab(p, r < lip, "6a22d8", -.8, 3)
    slab(p, (r < lip - .8) & (swirl < .5), "ff4fd8", -2.4, 2)
    slab(p, (r < lip - .8) & (swirl < .2), "ffd84a", -3.2, 2)
    slab(p, (r < 8.6), "ffb52e", -4.2, 2)
    slab(p, (r < 7.4), "150a2b", -5.2, 2)
    slab(p, disc(p, -2.4, 2.8, 1.5), "5a349c", -5.6, 0)
    return m


def medal():
    m, p = new("i", 16, 7)
    for s in (-1, 1):
        x = p.X - s * (4.6 + (13 - p.Y) * -.32)
        slab(p, (np.abs(x) < 3) & (p.Y > 0) & (p.Y < 14), "2f8bff" if s < 0 else "ff4f6e", -1.4 - s * .3, 1.4)
        slab(p, (np.abs(x) < .9) & (p.Y > 0) & (p.Y < 14), "ffffff", -2 - s * .3, 0)
    slab(p, disc(p, 0, -4.4, 9.8), "e08a0c", -3, 2.6)
    slab(p, disc(p, 0, -4.4, 8.2), "ffd23f", -4, 2)
    t = np.arctan2(p.X, p.Y + 4.4)
    k = np.abs(((t + math.pi) % (2 * math.pi / 5)) - math.pi / 5) / (math.pi / 5)
    slab(p, np.sqrt(p.X ** 2 + (p.Y + 4.4) ** 2) < np.interp(k, [0, 1], [1, .48]) * 6.4, "ffffff", -5, 0)
    return m


def cloud(p, c="6f7fae", low="4a5688", y0=3):
    ball = (p.ell((-7, y0, 0), (6.6, 5.4, 5)) < 0) | (p.ell((0, y0 + 3.4, 0), (7.4, 7, 6)) < 0) | (p.ell((7.4, y0 + .6, 0), (6.4, 5.6, 5)) < 0) | ((p.X > -10) & (p.X < 11) & (p.Y > y0 - 5) & (p.Y < y0) & (np.abs(p.Z) < 4))
    p.put(ball, c, True)
    p.paint(ball & (p.Y < y0 - 1.6), low, True)
    p.paint(ball & disc(p, -2.4, y0 + 6.4, 2.1) & (p.Z < 0), "a9b6da", True)


def bolt(p, x, y, k, c, z0, z1):
    X, Y = (p.X - x) / k, (p.Y - y) / k
    top = (Y > -1) & (Y < 9) & (X > -4.6 + Y * .34) & (X < 1.6 + Y * .34)
    mid = (Y > -2.2) & (Y <= 1) & (X > -4.4) & (X < 5)
    low = (Y <= 1) & (Y > -11) & (X < 4.8 + (Y - 1) * .62) & (X > -1.6 + (Y - 1) * .14)
    slab(p, top | mid | low, c, z0, z1)


def storm():
    m, p = new("i", 17, 8)
    cloud(p, y0=5)
    bolt(p, .2, -4, 1.18, "ff9a1f", -5.4, -1)
    bolt(p, .2, -4, .86, "fff04a", -6.4, -1)
    return m


def letter(p, x, y, k, c, z0=-4, z1=0):
    X, Y = (p.X - x) / k, (p.Y - y) / k
    z = ((np.abs(Y - 4) < 1.25) | (np.abs(Y + 4) < 1.25) | (np.abs(X - Y * .8) < 1.6)) & (np.abs(X) < 4.4) & (np.abs(Y) < 5.2)
    slab(p, z, c, z0, z1)


def sleep():
    m, p = new("i", 17, 7)
    moon = disc(p, -3.4, -2.6, 11.4) & ~disc(p, 2.8, 1.4, 9.8)
    slab(p, moon, "ffd84a", -2.6, 2.8)
    p.paint(moon & (disc(p, -3.4, -2.6, 11.4) & ~disc(p, -2.6, -2, 10.4)), "f0a51e", True)
    letter(p, 1.4, 0, .74, "ffffff")
    letter(p, 7.6, 6.2, .9, "bfe6ff")
    letter(p, 13, 12.4, .62, "ffffff")
    return m


def cursor():
    m, p = new("i", 17, 7)
    c, s = math.cos(.36), math.sin(.36)
    x, y = p.X * c - p.Y * s, p.X * s + p.Y * c
    hand = p.X < -99
    for cx, top, w in ((-4.4, 13.2, 2.3), (0, 3.4, 2.2), (4.1, 2.6, 2.1), (7.8, 1, 1.9)):
        hand |= (np.sqrt((x - cx) ** 2 + np.maximum(np.maximum(y - (top - w), -9 - y), 0) ** 2) < w)
    palm = (np.maximum(np.abs(x - 1.4) - 5.6, 0) ** 2 + np.maximum(np.abs(y + 6) - 4, 0) ** 2) < 6.2
    dx, dy = x + 10.4, y - .6
    t = np.clip((dx * 6 + dy * -8) / 100, 0, 1)
    thumb = np.sqrt((dx - t * 6) ** 2 + (dy + t * 8) ** 2) < 2.2
    slab(p, hand | palm | thumb, "ffffff", -2.8, 2.4)
    for cx in (-2.2, 2.05, 6):
        p.paint((np.abs(x - cx) < .5) & (y > -5) & (y < 1.4) & (p.Z < 0), "c9d3ea", True)
    p.paint((y < -9.6) & (p.Z < 5), "d8dff0", True)
    cuff = (np.abs(x - 1.4) < 7.2) & (np.abs(y + 13.2) < 2.1)
    slab(p, cuff, "ff4f9e", -3.6, 3.2)
    slab(p, cuff & (np.abs(y + 13.2) < .6), "ffd0e4", -4.2, 3.2)
    return m


def upgrade():
    m, p = new("i", 16, 6)
    edge = np.maximum(np.maximum(np.abs(p.X) - 9.6, 0) ** 2 + np.maximum(np.abs(p.Y) - 9.6, 0) ** 2, 0)
    slab(p, edge < 17, "1f8f1c", -.6, 3.4)
    slab(p, edge < 8.4, "4fe03a", -2, 3.4)
    for sx in (-9, 9):
        for sy in (-9, 9):
            slab(p, disc(p, sx, sy, 1.9), "93ff72", -3, 0)
    for k, c, z in ((1.4, "14611a", -3), (0, "ffffff", -4.4)):
        shape = ((np.abs(p.X) < 3.2 + k) & (p.Y < 2) & (p.Y > -9 - k)) | ((np.abs(p.X) < (10.4 - p.Y) * .92 + k) & (p.Y > .4 - k) & (p.Y < 10.2 + k))
        slab(p, shape, c, z, 0)
    return m


def toxic():
    m, p = new("i", 16, 9)
    r = np.sqrt(p.X ** 2 + p.Z ** 2)
    neck = (r < 3.6) & (p.Y > 3) & (p.Y < 11)
    flask = p.ell((0, -4, 0), (10.8, 9.4, 7.4)) < 0
    p.put(neck, "d9f2ff", True)
    p.put(flask, "d9f2ff", True)
    p.paint(flask & (p.Y < -1 + np.sin(p.X * .9) * .8), "7dff1f", True)
    p.paint(flask & (p.Y < -7), "3fd012", True)
    p.put((r < 4.8) & (p.Y > 10.4) & (p.Y < 13.4), "9a5a34", True)
    for x, y, s in ((-4.4, -4.6, 1.7), (1.6, -6.6, 2.2), (5.4, -3.6, 1.3)):
        p.paint(flask & disc(p, x, y, s) & (p.Z < 0), "d8ff8a", True)
    for x, y, s in ((-6.6, 9.4, 2.1), (7.2, 7.4, 1.5), (5.4, 13.4, 1.1)):
        p.put(p.ell((x, y, 0), (s, s, s)), "7dff1f", True)
    return m


def shocked():
    m, p = new("i", 17, 6)
    bolt(p, 0, 1, 1.55, "1d2b66", -1.4, 3)
    bolt(p, 0, 1, 1.22, "ffd21f", -3, 3)
    bolt(p, .3, 1, .66, "fffbd0", -3.8, 0)
    return m


def yinyang():
    m, p = new("i", 16, 6)
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    slab(p, r < 14, "17171f", -2.4, 2.4)
    dark = ((p.X > 0) | disc(p, 0, -6.4, 6.4)) & ~disc(p, 0, 6.4, 6.4)
    slab(p, (r < 12.8) & ~dark, "ffffff", -3, 2)
    slab(p, (r < 12.8) & dark, "23232e", -3, 2)
    slab(p, disc(p, 0, 6.4, 2.1), "23232e", -3.6, 0)
    slab(p, disc(p, 0, -6.4, 2.1), "ffffff", -3.6, 0)
    return m


def house(p, x=0, y=0):
    X, Y = p.X - x, p.Y - y
    roof = np.interp(Y, [2, 7, 11], [9.4, 7, 0])
    slab(p, (np.abs(X) < 8) & (Y > -9) & (Y < 5), "e23b3b", -3, 4)
    slab(p, (np.abs(X) < roof) & (Y >= 2), "e23b3b", -3, 4)
    slab(p, (np.abs(np.abs(X) - roof) < 1.5) & (Y >= 1.6) & (Y < 11.4), "ffffff", -4.2, 4.6)
    slab(p, (np.abs(X) < 4.6) & (Y > -9) & (Y < 1.4), "ffffff", -3.8, 0)
    slab(p, (np.abs(X) < 3.4) & (Y > -9) & (Y < .2), "7a1f2b", -4.4, 0)


def move(into):
    def f():
        m, p = new("i", 17, 8)
        house(p, 3.4, 3)
        c = "35c81f" if into else "ff9a1f"
        X = (p.X + 6.4) * (1 if into else -1)
        Y = p.Y + 8
        for k, col, z in ((1.5, "ffffff", -5.4), (0, c, -6.6)):
            shape = ((np.abs(Y) < 2.4 + k) & (X > -8 - k) & (X < 1)) | ((np.abs(Y) < (8.4 - X) * .86 + k) & (X > .4 - k) & (X < 8.2 + k))
            slab(p, shape, col, z, -2)
        return m
    return f


MAKE = dict(
    EvLucky=head("4fcf3f", "1f7a2c", "c9ffb0", "ffe07a", leaf),
    EvGold=head("ffc81f", "b86a08", "fff0a8", "ffffff", money),
    EvGiant=head("ff6fb4", "a8286e", "ffd3e8", "fff4dc", grow),
    EvParty=head("8a5136", "4b2a1c", "e8b48c", "fff4dc", party),
    EvMeteor=meteor, EvHole=hole, EvStorm=storm, Sleep=sleep, Cursor=cursor, Upgrade=upgrade,
    Toxic=toxic, Shocked=shocked, YinYang=yinyang, BarnIn=move(True), BarnOut=move(False), Medal=medal,
)
EVENT = list(MAKE)
