"""one box per zone: each is a thing of that place, body + lid (lid turns on its back edge)"""
import math

import numpy as np

from props2 import CREAM, NAVY
from props3 import PAW, stamp
from vox import Model, hash3, mix, mul

B = .42
GLOW = "ffe99a"


def pair(name, low, high, lid0, lid1, hinge):
    m = Model(name, B)
    return m, m.part("Mesh", low, high), m.part("Lid", lid0, lid1, hinge)


def ring(p):
    return np.sqrt(p.X ** 2 + p.Z ** 2)


def turn(p, n):
    """slot number around the middle"""
    return np.floor((np.arctan2(p.X, -p.Z) / (2 * math.pi) + 1) * n)


def front(p, z):
    return (p.Z < z) & p.surface()


def meadow():
    m, p, d = pair("CrateMeadow", (-12, 0, -13), (12, 15, 12), (-14, 13, -13), (14, 28, 13), (0, 13, 11))
    a, b = p.A, np.abs(p.Z)
    body = (a < 11) & (b < 10) & (p.Y < 13)
    p.put(body, "d8342c")
    side = np.where(b > 9, p.X, p.Z)
    p.paint(body & (np.floor((side + 60) / 3) % 2 == 0), "c22a26")
    p.paint(body & (p.Y < 2), "8f97a8")
    p.paint(body & (p.Y < 2) & (np.floor((side + 60) / 4) % 2 == 0), "a7afc0")
    corner = (a > 9) & (b > 8) & (a < 11) & (b < 10) & (p.Y >= 2) & (p.Y < 13)
    p.paint(corner, "ffffff")
    p.paint(body & (p.Y > 11), "ffffff")
    p.paint((a < 9) & (b < 8) & (p.Y > 12), GLOW, True)
    door = (a < 6) & (p.Y >= 1) & (p.Y < 11) & (p.Z < -9) & (p.Z > -11)
    p.put(door, "a81f22")
    y = p.Y - 6
    p.paint(door & ((a > 4.9) | (p.Y < 2) | (p.Y > 9.9) | (np.abs(a - np.abs(y) * 1.05) < .95)), "ffffff")
    for s in (-1, 1):
        w = (np.abs(p.X * s - 8) < 1.1) & (p.Y > 4) & (p.Y < 9) & (p.Z < -9) & (p.Z > -11)
        hay = hash3(p.X, p.Y, p.Z, 5) > .35
        p.put((np.abs(p.X * s - 8.5) < 2.6) & (p.Y < 4 - np.abs(p.X * s - 8.5) * .5) & (p.Z < -9) & (p.Z > -12.6) & hay, "f4c542")
        p.put((np.abs(p.X * s - 8.5) < 2.6) & (p.Y < 3 - np.abs(p.X * s - 8.5) * .5) & (p.Z < -9) & (p.Z > -12.6), "e0a92e")
        p.put(w & (p.Y < 0), "ffffff")
    y = d.Y - 13
    half = 13.2 - np.where(y < 5, y * .75, 3.75 + (y - 5) * 1.25)
    k = (d.A < half) & (np.abs(d.Z) < 10) & (y >= 0)
    d.put(k, "d8342c")
    d.paint(k & (np.floor((d.X + 60) / 3) % 2 == 0), "c22a26")
    roof = (d.A < half + 1.6) & ~(d.A < half - .6) & (np.abs(d.Z) < 12) & (y >= 0)
    d.put(roof, "4b5675")
    d.paint(roof & (np.floor((y + 1) / 2) % 2 == 0), "3d4763")
    d.paint(roof & (np.abs(d.Z) > 10.9), "ffffff")
    top = (half < 1.8) & (d.A < 2) & (np.abs(d.Z) < 12) & (half > -1.5)
    d.put(top, "ffffff")
    r = np.sqrt(d.X ** 2 + (d.Y - 19) ** 2)
    loft = (r < 3.6) & (d.Z < -9) & (d.Z > -11)
    d.put(loft, "ffffff")
    d.paint(loft & (r < 2.5), "f4c542")
    d.paint(loft & (r < 2.5) & (hash3(d.X, d.Y, 0, 3) > .5), "ffde70")
    return m


def city():
    m, p, d = pair("CrateCity", (-14, 0, -12), (14, 20, 12), (-12, 18, -12), (12, 29, 12), (0, 18, 10))
    r = ring(p)
    rib = turn(p, 20) % 2 == 0
    grow = 8.6 + p.Y * .06
    p.put((r < grow) & (p.Y < 18), "8d9ab2")
    p.put((r < grow + 1) & rib & (p.Y > 1) & (p.Y < 17), "a9b6cc")
    for y0, y1 in ((0, 2), (8.9, 10.1), (16, 18)):
        p.put((r < grow + 1.2) & (p.Y > y0) & (p.Y < y1), "6d7a94")
    p.paint((r < 8) & (p.Y > 17), GLOW, True)
    for s in (-1, 1):
        x = p.X * s
        p.put((x > 9) & (x < 13) & (np.abs(p.Z) < 3) & (p.Y > 11) & (p.Y < 15) & ~((x < 12) & (np.abs(p.Z) < 1.6) & (p.Y < 14)), "5b6780")
    plate = (p.A < 7) & (p.Y > 2) & (p.Y < 15) & (p.Z < -7) & (r < grow + 1.9) & (r > 7)
    p.put(plate, "2fae5b")
    p.paint(plate & ((p.A > 5.9) | (p.Y < 3) | (p.Y > 14)), "ffffff")
    p.paint(plate & stamp(p, p.X, p.Y, PAW, 0, 4), "ffffff", True)
    r = ring(d)
    y = d.Y - 18
    d.put((r < 11.4) & (y >= 0) & (y < 2), "6d7a94")
    dome = (r / 10.4) ** 2 + ((y - 1) / 6.2) ** 2 < 1
    d.put(dome & (y >= 2), "9eabc2")
    d.paint(dome & (y >= 2) & (turn(d, 12) % 2 == 0), "b4c0d6")
    d.put((d.A < 3.2) & (np.abs(d.Z) < 1.1) & (y > 6) & (y < 10) & ~((d.A < 2) & (y < 9)), "5b6780")
    fish = (np.abs(d.Z + 8.4) < 1.1)
    d.put(fish & (np.abs(d.X - 6) < 1.1) & (y > -.1) & (y < 8), "f4efe2")
    for q in (2.5, 4.5, 6.5):
        d.put(fish & (np.abs(d.X - 6) < 3.2 - q * .2) & (np.abs(y - q) < .6), "f4efe2")
    d.put(fish & (np.abs(d.X - 6) < 2.6 - np.abs(y - 9) * .3) & (y > 7.6) & (y < 10.6), "f4efe2")
    d.paint(fish & (np.abs(d.X - 6.5) < .6) & (np.abs(y - 9.5) < .6), NAVY)
    return m


def savanna():
    m, p, d = pair("CrateSavanna", (-14, 0, -14), (14, 18, 14), (-13, 16, -13), (13, 28, 13), (0, 16, 10))
    r = ring(p)
    wide = 8.2 + 3.6 * np.sin(np.clip(p.Y / 17, 0, 1) * math.pi * .92 + .12)
    k = (r < wide) & (p.Y < 16)
    slot = turn(p, 26)
    weave = (slot + np.floor(p.Y / 2)) % 2 == 0
    p.put(k, "d59a4a")
    p.paint(k & weave, "e8b765")
    p.paint(k & (np.floor(p.Y) % 2 == 1) & ~weave, "bf8339")
    band = k & (p.Y > 5) & (p.Y < 12)
    tri = np.abs(((np.arctan2(p.X, -p.Z) / (2 * math.pi) + 1) * 8 + .5) % 1 - .5) * 2
    p.paint(band, "2b2230")
    p.paint(band & ((p.Y - 5.5) / 6 < 1 - tri), "ff5a2e")
    p.paint(band & ((p.Y - 5.5) / 6 < .62 - tri), "ffd84a")
    p.paint(k & ((np.abs(p.Y - 5.5) < .6) | (np.abs(p.Y - 11.5) < .6)), "fff1d0")
    p.put((r < 9.6) & (p.Y < 1), "8c5a2b")
    p.put((r < wide + 1) & (p.Y > 14) & (p.Y < 16), "a8682f")
    p.paint((r < 8) & (p.Y > 15), GLOW, True)
    for s in (-1, 1):
        x = p.X * s
        ring2 = np.sqrt((p.Y - 12.5) ** 2 + p.Z ** 2)
        p.put((x > 10) & (x < 12.6) & (ring2 < 3.4) & (ring2 > 1.8), "8c5a2b")
    r = ring(d)
    y = d.Y - 16
    cone = (r < 12 - y * 1.25) & (y >= 0)
    d.put(cone, "e8b765")
    d.paint(cone & (np.floor(y) % 2 == 1), "d59a4a")
    d.paint(cone & ((turn(d, 22) + np.floor(y)) % 2 == 0), "c78c3e")
    d.paint(cone & (y < 1), "8c5a2b")
    d.paint(cone & (np.abs(y - 3.5) < .6), "ff5a2e")
    d.put(d.ell((0, 26, 0), (2.5, 2.3, 2.5)), "ff5a2e")
    for s in (-1, 1):
        d.put(d.cap((s * 1.5, 26, 0), (s * 5.4, 27.4, 0), .9, .7), "fff1d0")
    return m


def jungle():
    m, p, d = pair("CrateJungle", (-13, 0, -13), (13, 16, 13), (-14, 14, -14), (14, 27, 14), (0, 14, 11))
    a, b = p.A, np.abs(p.Z)
    k = (np.maximum(a, b) < 11) & (p.Y < 14)
    p.put(k, "8f9a86")
    side = np.where(b > 10, p.X, p.Z)
    row = np.floor(p.Y / 4)
    brick = np.floor((side + 60 + (row % 2) * 3) / 6)
    n = hash3(brick, row, np.sign(p.Z) + 3 * np.sign(p.X), 4)
    p.paint(k & (n > .6), "9ca893")
    p.paint(k & (n < .3), "7f8a78")
    gap = (p.Y % 4 < 1) | ((side + 60 + (row % 2) * 3) % 6 < 1)
    p.paint(k & gap, "667060")
    p.put((np.maximum(a, b) < 12) & (p.Y < 2), "727d6b")
    face = (a < 8) & (p.Y > 1) & (p.Y < 14) & (p.Z < -10) & (p.Z > -13)
    p.put(face, "e8b52a")
    p.paint(face & (a > 6.9), "c08a14")
    p.paint(face & (p.Y > 12.9), "c08a14")
    p.cut((a < 7) & (a > 2) & (p.Y > 7) & (p.Y < 11) & (p.Z < -12))
    p.paint((a < 7) & (a > 2) & (p.Y > 7) & (p.Y < 11) & (p.Z < -11) & (p.Z > -12), "1c4a2c")
    p.paint((a < 5.6) & (a > 3) & (p.Y > 7.9) & (p.Y < 10) & (p.Z < -11) & (p.Z > -12), "5dff9a", True)
    p.put((a < 1.6) & (p.Y > 5) & (p.Y < 9) & (p.Z < -10) & (p.Z > -13), "ffd75a")
    p.paint((a < 5.8) & (p.Y > 2) & (p.Y < 5) & (p.Z < -12), "4a2f12")
    p.paint((a < 5.8) & (p.Y > 2) & (p.Y < 5) & (p.Z < -12) & (np.floor(a / 1.5) % 2 == 0), CREAM)
    p.paint((np.maximum(a, b) < 9) & (p.Y > 13), GLOW, True)
    moss = hash3(np.floor(side / 2), 0, np.sign(p.Z) * 2 + np.sign(p.X), 9) * 5
    p.paint(k & (np.maximum(a, b) > 10) & (p.Y > 13.4 - moss) & (a > 7.5), "4fae3c")
    a, b, y = d.A, np.abs(d.Z), d.Y - 14
    q = np.maximum(a, b)
    for i, (w, c) in enumerate(((12.6, "8f9a86"), (9.6, "9ca893"), (6.6, "a9b5a0"))):
        s = (q < w) & (y >= i * 3) & (y < i * 3 + 3)
        d.put(s, c)
        d.paint(s & (q > w - 1) & (np.floor((d.X + d.Z + 60) / 4) % 2 == 0), mul(c, .88))
        d.paint(s & (y > i * 3 + 2), "4fae3c" if i != 1 else "63c24a")
        d.paint(s & (y > i * 3 + 2) & (hash3(np.floor(d.X / 2), i, np.floor(d.Z / 2), 6) > .55), "3c9430")
    d.put((q < 3.4) & (y >= 9) & (y < 10), "c08a14")
    d.put(d.ell((0, 25, 0), (2.7, 2.7, 2.7)), "35e08a", True)
    for x, low in ((-11, 6), (-8.6, 3), (9.2, 4), (11.4, 7)):
        v = (np.abs(d.X - x) < .9) & (d.Z < -12) & (d.Z > -14) & (d.Y > 14) & (d.Y < 17)
        d.put(v, "3c9430")
        p.put((np.abs(p.X - x) < .9) & (p.Z < -12) & (p.Z > -13) & (p.Y > 14 - low) & (p.Y < 14), "4fae3c")
    return m


def reef():
    m, p, d = pair("CrateReef", (-16, 0, -17), (16, 15, 13), (-16, 8, -17), (16, 28, 13), (0, 9, 10))

    def fan(q):
        x, z = q.X, 9 - q.Z
        ang = np.arctan2(x, z + 5)
        far = np.sqrt(x ** 2 + (z * .92) ** 2)
        fold = .5 + .5 * np.cos(ang * 15)
        return far, fold, (15.2 + fold * 2.2) / np.sqrt(np.sin(ang * .94) ** 2 + (np.cos(ang * .94) * .66) ** 2) * .98 - np.abs(ang) * 1.2
    far, fold, reach = fan(p)
    bowl = np.sqrt(np.clip((p.Y + 1.2) / 10, 0, 1))
    rim = 7.4 + fold * 1.8
    low = (far < reach * bowl) & (p.Y < rim) & (p.Z < 11)
    p.put(low, "a45cf0")
    p.paint(low & (fold < .5), "7637c8")
    p.paint(low & (p.Y > rim - 1.6) & (far > reach - 4), "4fe0e8")
    inner = low & (far < reach - 3.2) & (p.Y > rim - 1.4)
    p.paint(inner, "ff86c4")
    p.paint(inner & (far < reach - 7), "ffb4dc")
    p.put(p.ell((0, 10.4, -5.5), (4.4, 4.4, 4.4)), "fff6ff", True)
    p.paint((p.X - 1.6) ** 2 + (p.Y - 12.4) ** 2 + (p.Z + 8.6) ** 2 < 2.8, "ffcdf0", True)
    far, fold, reach = fan(d)
    lift = 9 + np.clip(9 - d.Z, 0, 40) * .24
    y = d.Y - lift
    size = np.sqrt(np.clip(1 - (np.maximum(y, 0) / (10.4 + fold * 1.4)) ** 2, 0, 1))
    top = (far < reach * size) & (y >= 0) & (d.Z < 11)
    d.put(top, "b970ff")
    d.paint(top & (fold < .5), "8340d6")
    d.paint(top & (np.floor(far / 2.6) % 3 == 0) & (fold >= .5), "d09aff")
    d.paint(top & (y < 1.4), "4fe0e8")
    under = top & (y < 1.2) & (far < reach - 2.6)
    d.paint(under, "ff86c4")
    d.cut((d.X ** 2 + (d.Y - 10.4) ** 2 + (d.Z + 5.5) ** 2) < 27)
    return m


def snow():
    m, p, d = pair("CrateSnow", (-14, 0, -18), (14, 14, 14), (-14, 11, -14), (14, 27, 14), (0, 12, 11))

    def ice(q, k, y):
        row = np.floor(q.Y / 4)
        slot = (np.arctan2(q.X, -q.Z) / (2 * math.pi) + 1) * 14 + (row % 2) * .5
        n = hash3(np.floor(slot), row, 0, 7)
        q.put(k, "d8f0ff")
        q.paint(k & (n > .6), "eef9ff")
        q.paint(k & (n < .3), "bfe3fb")
        q.paint(k & ((q.Y % 4 < 1) | (slot % 1 < .13)), "8cc4ee")
    dome = (p.X / 12.6) ** 2 + (p.Y / 19) ** 2 + (p.Z / 12.6) ** 2 < 1
    ice(p, dome & (p.Y < 12), 0)
    r = np.sqrt(p.X ** 2 + np.maximum(p.Y - 4, 0) ** 2)
    tube = (r < 6.6) & (p.Z < -8) & (p.Z > -16)
    p.put(tube, "eef9ff")
    p.paint(tube & (np.floor(p.Z / 2) % 2 == 0), "cfe9fb")
    p.paint(tube & (p.Z < -15), "8cc4ee")
    p.cut((r < 4.4) & (p.Z < -9.5))
    p.paint((r < 4.4) & (p.Z < -8) & (p.Z > -10), "ffca5a", True)
    p.paint((ring(p) < 8) & (p.Y > 11), GLOW, True)
    p.put((ring(p) < 13.6) & (p.Y < 1), "ffffff")
    y = d.Y
    dome = (d.X / 12.6) ** 2 + (y / 19) ** 2 + (d.Z / 12.6) ** 2 < 1
    ice(d, dome & (y >= 12), 0)
    lip = 14.5 + np.sin(np.arctan2(d.X, d.Z) * 7) * 1.4
    d.put((((d.X / 13.4) ** 2 + ((y - 1) / 19) ** 2 + (d.Z / 13.4) ** 2) < 1) & (y > lip), "ffffff")
    d.put((d.A < .8) & (np.abs(d.Z) < .8) & (y > 18) & (y < 26), "a9683a")
    flag = (d.X > 0) & (d.X < 6 - np.abs(y - 23.5) * .0) & (np.abs(d.Z) < .8) & (y > 21) & (y < 26) & (d.X < 6.6 - np.abs(y - 23.5) * 1.1 + 1.5)
    d.put(flag, "ff4a5e")
    return m


def dino():
    m, p, d = pair("CrateDino", (-15, 0, -15), (15, 20, 15), (-12, 10, -12), (12, 30, 12), (0, 14, 9))

    def shell(q):
        y = (q.Y - 14.2)
        w = np.where(y > 0, 10.4 - y * .16, 10.4)
        return (q.X / w) ** 2 + (y / np.where(y > 0, 14.4, 13)) ** 2 + (q.Z / w) ** 2 < 1

    def zig(q):
        t = np.abs(((np.arctan2(q.X, -q.Z) / (2 * math.pi) + 1) * 9 + .5) % 1 - .5) * 2
        return 12.4 + np.floor(t * 4.9)

    def spots(q):
        for x, y, z, s, c in ((-5, 17, -8, 3.4, "7b4fd8"), (6, 12, -8, 3, "7b4fd8"), (0, 23, -6, 2.8, "7b4fd8"), (-8, 9, -3, 2.8, "7b4fd8"), (9, 19, 1, 3, "7b4fd8"), (-9, 20, 3, 3, "7b4fd8"), (0, 7, -8, 2.4, "7b4fd8"), (5, 24, 5, 2.6, "7b4fd8"), (-3, 14, 10, 3, "7b4fd8"), (8, 8, 6, 3, "7b4fd8")):
            f = np.sqrt((q.X - x) ** 2 + (q.Y - y) ** 2 + (q.Z - z) ** 2)
            q.paint(f < s + .9, "a884f0")
            q.paint(f < s, c)
    k = shell(p)
    p.put(k & (p.Y < zig(p)), "f7ecd2")
    p.paint(k & (p.Y < 6), "e9d6ae")
    p.paint(k & (p.Y > zig(p) - 2) & (ring(p) < 8.6), GLOW, True)
    spots(p)
    r = ring(p)
    n = hash3(np.floor((np.arctan2(p.X, p.Z) + 4) * 6), np.floor(p.Y / 1.0), 0, 3)
    nest = (r < 13.2 - np.abs(p.Y - 2.5) * .7 + n) & (r > 6) & (p.Y < 5)
    p.put(nest, "a8713a")
    p.paint(nest & (n > .62), "c98f4e")
    p.paint(nest & (n < .3), "7f5228")
    for t in (.5, 2.2, 3.6, 5.2):
        x, z = math.cos(t) * 11.4, math.sin(t) * 11.4
        p.put(p.cap((x, 4, z), (x * 1.16, 8.4, z * 1.16), 1.2, .6), "58c23f")
    k = shell(d)
    d.put(k & (d.Y >= zig(d)), "f7ecd2")
    d.paint(k & (d.Y > 24), "fffaf0")
    spots(d)
    return m


def toy():
    m, p, d = pair("CrateToy", (-12, 0, -12), (12, 16, 12), (-13, 14, -13), (13, 30, 13), (0, 14, 12))
    a, b = p.A, np.abs(p.Z)
    q = np.maximum(a, b)
    k = (q < 11) & (p.Y < 14)
    p.put(k, "35c3ff")
    u = np.where(b > a, p.X, p.Z)
    row = np.floor(p.Y / 5)
    cu, cy = ((u + 60 + (row % 2) * 3.5) % 7) - 3.5, (p.Y % 5) - 2.5
    p.paint(k & (cu ** 2 + cy ** 2 < 2.9), "ffffff")
    p.put((np.minimum(a, b) < 2.6) & (q < 11.9) & (p.Y < 14), "ffd23a")
    p.paint((np.minimum(a, b) < 2.6) & (np.minimum(a, b) > 1.4) & (p.Y < 14) & (q > 10), "ff9d1e")
    p.paint((q < 9) & (p.Y > 13), GLOW, True)
    a, b, y = d.A, np.abs(d.Z), d.Y - 14
    q = np.maximum(a, b)
    k = (q < 12) & (y >= 0) & (y < 4)
    d.put(k, "ff4f9a")
    d.paint(k & (y < 1), "d93a80")
    d.put((np.minimum(a, b) < 2.6) & (q < 12.8) & (y >= 0) & (y < 5), "ffd23a")
    d.paint((np.minimum(a, b) < 2.6) & (np.minimum(a, b) > 1.4) & (y >= 0) & (y < 5), "ff9d1e")
    for s in (-1, 1):
        e = ((d.X - s * 5.6) * math.cos(.5) + (d.Y - 22.6) * s * math.sin(.5)) / 5.8, (-(d.X - s * 5.6) * s * math.sin(.5) + (d.Y - 22.6) * math.cos(.5)) / 3.7
        f = e[0] ** 2 + e[1] ** 2
        loop = (f < 1) & (np.abs(d.Z) < 3)
        d.put(loop, "ffd23a")
        d.paint(loop & (np.abs(d.Z) > 1.9), "ff9d1e")
        d.cut((f < .28) & (np.abs(d.Z) < 3))
    d.put(d.ell((0, 20.6, 0), (2.9, 2.7, 3.4)), "ff9d1e")
    return m


def moon():
    m, p, d = pair("CrateMoon", (-14, 0, -14), (14, 18, 14), (-12, 16, -12), (12, 32, 12), (0, 16, 9))
    r = ring(p)
    k = (r < 10.6) & (p.Y > 2) & (p.Y < 16)
    slot = turn(p, 12)
    p.put(k, "e9eef8")
    p.paint(k & (slot % 3 == 0), "cfd8ea")
    p.paint(k & (np.abs(p.Y - 9) < .6), "a9b5cf")
    p.put((r < 11.6) & (p.Y > 2) & (p.Y < 5), "ff7a2e")
    p.paint((r < 11.6) & (p.Y > 2) & (p.Y < 5) & ((turn(p, 24) + np.floor(p.Y)) % 4 < 2), NAVY)
    p.put((r < 11.6) & (p.Y > 14) & (p.Y < 16), "55608a")
    p.paint((r < 9) & (p.Y > 15), GLOW, True)
    for i in range(4):
        t = math.pi / 4 + i * math.pi / 2
        x, z = math.cos(t), math.sin(t)
        p.put(p.cap((x * 10, 4, z * 10), (x * 12.4, .8, z * 12.4), 1.5, 1.5), "55608a")
        p.put((np.sqrt((p.X - x * 12.4) ** 2 + (p.Z - z * 12.4) ** 2) < 2) & (p.Y < 1), "3a4468")
    w = np.sqrt(p.X ** 2 + (p.Y - 9.5) ** 2)
    port = (w < 5.6) & (p.Z < -7) & (p.Z > -12.4)
    p.put(port, "55608a")
    p.paint(port & (w < 4.2), "58f0ff", True)
    p.paint(port & (w < 4.2) & (p.X + p.Y > 11.5), "d4fdff", True)
    r = ring(d)
    y = d.Y - 16
    dome = (r / 11) ** 2 + (y / 9.6) ** 2 < 1
    k = dome & (y >= 0)
    d.put(k, "7a5cff")
    d.paint(k & (y > 4), "9079ff")
    d.paint(k & ((turn(d, 32) % 8 == 0) | (y < 2)), "e9eef8")
    d.paint(k & (y > 8), "e9eef8")
    star = hash3(np.floor(d.X / 1), np.floor(d.Y), np.floor(d.Z), 2) > .965
    d.paint(k & star & (y > 2) & (y < 8), "fff6b0", True)
    d.put((r < 1.1) & (y > 9) & (y < 13), "55608a")
    d.put(d.ell((0, 30, 0), (2, 2, 2)), "ff4a5e", True)
    for s in (-1, 1):
        d.put(d.cap((s * 7, 21, 0), (s * 10.6, 28, 0), .8, .6), "55608a")
    return m


def myth():
    m, p, d = pair("CrateMyth", (-16, 0, -13), (16, 24, 13), (-9, 21, -9), (9, 33, 9), (0, 22, 7))
    prof = [(0, 6.6), (2, 6.6), (3, 4.6), (6, 8.6), (10, 11.6), (13, 11.4), (16, 8.4), (18, 5.6), (20, 5.6), (21, 7.8), (22, 7.8)]
    wide = np.interp(p.Y, [q[0] for q in prof], [q[1] for q in prof])
    r = ring(p)
    k = (r < wide) & (p.Y < 22)
    p.put(k, "ee7c34")
    p.paint(k & (p.Y < 3), "2a2036")
    p.paint(k & (p.Y > 17.9), "2a2036")
    p.paint(k & (p.Y > 20), "ffc83a")
    around = (np.arctan2(p.X, -p.Z) / (2 * math.pi) + 1)
    p.paint(k & (p.Y > 3) & (p.Y < 6.4) & (turn(p, 16) % 2 == 0), "2a2036")
    band = k & (p.Y > 13.9) & (p.Y < 17.9)
    p.paint(band, "2a2036")
    key = (around * 12) % 1
    yy = np.floor(p.Y - 14)
    p.paint(band & (((yy == 0) & (key < .75)) | ((yy == 3) & (key > .2)) | ((yy == 1) & (key < .2)) | ((yy == 2) & ((key < .2) | ((key > .45) & (key < .75)))) | ((yy == 1) & (key > .55) & (key < .75))), "ffd98a")
    p.paint(k & (np.abs(p.Y - 13.5) < .6), "ffc83a")
    p.paint(k & (np.abs(p.Y - 6.5) < .6), "ffc83a")
    disc = np.sqrt(p.X ** 2 + (p.Y - 10) ** 2)
    p.paint(k & (p.Z < 0) & (disc < 5.4), "ffc83a")
    p.paint(k & (p.Z < 0) & (disc < 4.5), "2a2036")
    bolt = ("...XXX.", "..XXX..", ".XXXXX.", "...XX..", "..XX...", ".XX....", ".X.....")
    p.paint(k & (p.Z < 0) & stamp(p, p.X, p.Y, bolt, 0, 6.5), "ffe45a", True)
    p.paint((r < 5) & (p.Y > 21), GLOW, True)
    for s in (-1, 1):
        pts = [(s * 6.5, 19, 0), (s * 11.5, 20, 0), (s * 13.6, 16.5, 0), (s * 10.6, 12, 0)]
        p.put((p.chain(pts, [1.2, 1.4, 1.4, 1.3]) < 0) & (r > wide - 1), "ffc83a")
    r = ring(d)
    y = d.Y - 22
    d.put((r < 8.4) & (y >= 0) & (y < 2), "ffc83a")
    d.paint((r < 8.4) & (y < 1), "d9921c")
    d.put((r < 6.6 - (y - 2) * 1.1) & (y >= 2) & (y < 6), "ffd95e")
    d.paint((r < 7) & (y >= 2) & (y < 6) & (turn(d, 10) % 2 == 0), "f2b02a")
    flame = (r < 2.9 * np.sqrt(np.clip((10.6 - y) / 5, 0, 1))) & (y >= 5) & (y < 10.6)
    d.put(flame, "49b8ff", True)
    d.paint(flame & (y > 7.6), "bff0ff", True)
    return m


ALL = dict(CrateMeadow=meadow, CrateCity=city, CrateSavanna=savanna, CrateJungle=jungle, CrateReef=reef, CrateSnow=snow, CrateDino=dino, CrateToy=toy, CrateMoon=moon, CrateMyth=myth)
