"""Scenery, obstacles, crate and gates of the Storybook: cut paper, pencils, books and ink"""
import math

import numpy as np

from props1 import one
from props2 import arch, roadbridge
from props3 import portal
from vox import Model, hash3, mix, mul

PAGE, PAGE2, PAGE3, INK, INK2, RULE = "fff8e6", "f0e2c0", "d8c598", "1d2340", "39426e", "8fb8e8"
WAX = ("f0483e", "ff9a2a", "ffd23a", "46c25a", "2f9ae8", "8a5cf0", "ff6fb4")
RED, GOLD, WOOD = "e8453c", "ffc93a", "f7d5a0"


def stick(p, a, b, r, colour, lead=True):
    """a six sided pencil from a to b"""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    L = np.linalg.norm(d)
    d /= L
    u = np.cross(d, (0, 0, 1))
    u /= np.linalg.norm(u)
    w = np.cross(d, u)
    q = np.stack((p.X - a[0], p.Y - a[1], p.Z - a[2]), -1)
    t, x, y = q @ d, q @ u, q @ w
    six = np.maximum(np.abs(x), np.abs(x) * .5 + np.abs(y) * .87)
    tip = r * 2.6
    rad = np.where(t > L - tip, r * (L - t) / tip, r)
    on = (six < rad) & (t > 0) & (t < L)
    p.put(on, colour)
    p.paint(on & (np.floor(np.arctan2(y, x) / math.pi * 3) % 2 == 0), mul(colour, .88))
    p.paint(on & (t < r * 1.1), "ff8fa4")
    p.paint(on & (t >= r * 1.1) & (t < r * 1.9), "c9cfdc")
    p.paint(on & (t > L - tip), WOOD)
    p.paint(on & (t > L - tip * .42), mul(colour, .8) if lead else INK)


def pages(p, mask, axis="Y", every=2):
    p.paint(mask & (np.floor(getattr(p, axis) + 200) % every == 0), PAGE2)


def book(p, c, h, colour, spine=-1):
    """closed book lying flat: cover above and below, pages between, gold lines on the spine side"""
    p.put(p.rbox(c, h, .5), colour)
    x, y, z = c
    inside = p.rbox((x - spine * 1.2, y, z), (h[0], h[1] - 1.1, h[2] + 1), .1) < 0
    p.cut(inside & ((p.X - x) * spine < h[0] - 1.4))
    block = p.rbox((x, y, z), (h[0] - 1, h[1] - 1.1, h[2] - 1), .1) < 0
    p.put(block, PAGE)
    pages(p, block)
    p.paint((p.rbox(c, h, .5) < 0) & ((p.X - x) * spine > h[0] - 1.6) & (np.abs(np.abs(p.Z - z) - h[2] * .55) < 1), GOLD)


def pencils():
    m, p = one("StoryPencils", .8, (-15, -1, -14), (15, 44, 14))
    for i, (x, z, h, r, lx, lz) in enumerate(((0, 2, 40, 4, 2, 1), (-7, -2, 30, 3.4, -4, -2), (7, -2, 33, 3.5, 5, -1), (2, -8, 22, 3, 2, -5))):
        stick(p, (x, -2, z), (x + lx, h, z + lz), r, WAX[(i * 2) % 7])
    p.cut(p.Y < 0)
    return m


def quill(name, tones, lean=1):
    """a writing feather as tall as a tree, standing in its own drop of ink"""
    def f():
        m, p = one(name, .8, (-17, -1, -8), (19, 48, 8))
        p.put(p.ell((0, 0, 0), (9, 2, 6)), INK)
        p.put(p.ell((-3, .6, -1), (3, 1.8, 2)), "4656a8")
        for i in range(70):
            t = i / 69
            x, y = lean * (9 * t ** 1.8 - 2 * math.sin(t * 3)), 45 * t
            r = 1.5 - t * .7
            p.put(p.box(x - r, x + r, y - .5, y + .5, -r, r), GOLD if t < .2 else "ffe9b8", True)
            if t > .2:
                w = 9.6 * math.sin((t - .2) / .84 * math.pi) ** .62
                k = tones[min(int((t - .2) / .81 * len(tones)), len(tones) - 1)]
                for s in (1, -1):
                    q = w - (3.4 if (i + (s > 0) * 5) % 13 < 2 else 0)
                    drop = np.abs(p.X - x) * .34
                    on = ((p.X - x) * s > r) & ((p.X - x) * s < q) & (np.abs(p.Y - y + drop) < .9) & (np.abs(p.Z) < 1.3)
                    p.put(on & (p.v == 0), k if s > 0 else mul(k, .88))
        p.cut(p.Y < 0)
        return m
    return f


def pinwheel(name, tones):
    """a paper windmill on a pencil"""
    def f():
        m, p = one(name, .8, (-16, -1, -7), (16, 44, 7))
        stick(p, (0, -1, 1), (0, 29, 1), 2.2, tones[0], False)
        x, y = p.X, p.Y - 28
        d, a = np.hypot(x, y), np.arctan2(y, x)
        k = np.floor((a / (2 * math.pi) + 1) * 6).astype(int) % 6
        u = ((a / (2 * math.pi) + 1) * 6) % 1
        for q in range(6):
            on = (k == q) & (d < 14.6 - 7 * u) & (np.abs(p.Z + 2 - u * 2) < 1.2)
            p.put(on, tones[q % len(tones)])
            p.paint(on & (d > 13 - 7 * u), PAGE)
        p.put(p.ell((0, 28, -3), (2.6, 2.6, 2)), GOLD)
        return m
    return f


def books():
    m, p = one("StoryBooks", .8, (-16, -1, -13), (16, 30, 13))
    y = 0
    for i, (w, h, d, c, s) in enumerate(((13, 3.5, 10, "2f7fe0", -1), (11.5, 3, 9, RED, 1), (12, 4, 8.6, "18a890", -1), (9.6, 2.5, 8, GOLD, 1))):
        book(p, ((i % 2 - .5) * 2, y + h, (i % 3 - 1) * 1.2), (w, h, d), c, s)
        y += h * 2
    p.put(p.box(4, 7, y - 9, y, -10.6, -9), "ff6fb4")
    return m


def inkpot():
    m, p = one("StoryInk", .7, (-16, -1, -12), (20, 40, 12))
    p.put(p.rbox((0, 7, 0), (10, 7.5, 9), 2.6), "39426e")
    p.paint((p.Y < 9) & (p.Y > 1), "1d2340")
    p.paint((p.Y > 2) & (p.Y < 9) & (p.Z < -7) & (p.A < 6), PAGE)
    p.paint((p.Y > 4) & (p.Y < 5) & (p.Z < -7) & (p.A < 4) | (p.Y > 6) & (p.Y < 7) & (p.Z < -7) & (p.A < 4), INK, True)
    p.put(p.rbox((0, 15, 0), (5.4, 2, 5.4), .8), GOLD)
    p.put(p.rbox((0, 16.4, 0), (3.8, 1.2, 3.8), .5), INK)
    p.put(p.ell((-9, 0, -5), (6, 1.6, 4.6)), INK)
    for i in range(44):
        t = i / 43
        x, y = 1 + 11 * t ** 1.5, 15 + 23 * t
        p.put(p.box(x - .8, x + .8, y - .6, y + .6, -.8, .8), "ffe3a8")
        if t > .28:
            w = 5 * math.sin((t - .28) / .76 * math.pi) ** .6
            if i % 9:
                p.put(p.box(x - w, x + w, y - .6, y + .6, -.9, .9) & (p.v == 0), ("ff6f7f", "ff8f6a", "ffb04a", "ffd24a")[min(int((t - .28) * 5.6), 3)])
    p.cut(p.Y < 0)
    return m


def curls():
    """ribbon bookmarks curling out of the ground"""
    m, p = one("StoryCurl", .5, (-11, -1, -8), (11, 20, 8))
    for x0, z, h, c, s in ((0, 0, 11, RED, 1), (-5, 3, 7, GOLD, -1), (5, 2, 8, "1fb5a0", 1)):
        for i in range(60):
            t = i / 59
            a = max(t - .45, 0) * 9
            r = 3.4 - a * .42
            x = x0 + s * (r * (1 - math.cos(a)) if a else 0)
            y = h * min(t / .45, 1) + (r * math.sin(a) if a else 0)
            p.put(p.box(x - .7, x + .7, y - .7, y + .7, z - 2, z + 2), c if i % 9 else mul(c, .8))
    p.cut(p.Y < 0)
    return m


def eraser():
    m, p = one("StoryRubber", .7, (-12, -1, -9), (12, 14, 9))
    p.put(p.rbox((0, 5, 0), (10, 5.4, 6.4), 1.8), "ff9ab8")
    p.paint((p.X > -3), "5aa8f0")
    p.paint((np.abs(p.X + 3) < 1), PAGE)
    p.paint((p.X > -9) & (p.X < 8) & (p.Z < -5.6) & (np.floor(p.Y) == 5) & (np.floor(p.X) % 5 > 1), PAGE)
    for i in range(6):
        p.put(p.rbox((-9 + i * 1.3, .6, -7 + i % 3), (1, .8, .8), .4), "f27f9f")
    p.cut(p.Y < 0)
    return m


def boat():
    m, p = one("StoryBoat", .7, (-16, -1, -8), (16, 24, 8))
    half = 9 + p.Y * .62
    deep = (5.4 - np.abs(p.X) * .2) * np.clip(.5 + p.Y * .08, 0, 1.2)
    hull = (p.Y > 0) & (p.Y < 8 + np.abs(p.X) * .24) & (p.A < half) & (np.abs(p.Z) < np.maximum(deep, .8))
    p.put(hull, PAGE)
    p.paint(hull & (np.floor(p.Y) % 4 == 2), RULE)
    sail = (p.Y > 5) & (p.Y < 22) & (p.A < (22 - p.Y) * .62) & (np.abs(p.Z) < np.maximum(3 - (p.Y - 5) * .14, .8))
    p.put(sail & (p.v == 0), "ffe1e6")
    p.paint(sail & (p.A < .9), RED)
    p.put(p.box(-.6, .6, 21, 24, -.6, .6), INK2)
    return m


def cutout(name, draw):
    def f():
        m, p = one(name, .9, (-17, 0, -3), (17, 46, 3))
        p.put(p.box(-1, 1, 0, 28, -.9, .9), WOOD)
        slab = np.abs(p.Z) < 1.1
        draw(p, slab)
        return m
    return f


def moon(p, slab):
    d = np.hypot(p.X, p.Y - 33)
    on = slab & (d < 11) & (np.hypot(p.X - 6, p.Y - 36) > 8.4)
    p.put(on, "ffe07a")
    p.paint(on & (d > 9.4), PAGE)
    for x, y, r in ((9, 38, 3), (12, 28, 2.2)):
        q = np.abs(p.X - x) + np.abs(p.Y - y)
        p.put(slab & (q < r), GOLD)


def cloud(p, slab):
    d = np.minimum.reduce([np.hypot(p.X - x, p.Y - y) - r for x, y, r in ((-8, 29, 6), (0, 33, 8), (9, 30, 6), (0, 27, 6))])
    on = slab & (d < 0) & (p.Y > 24)
    p.put(on, "d6ecff")
    p.paint(on & (d > -1.4), PAGE)
    p.paint(on & (np.abs(d + 3.4) < .6), RULE)


def lamp():
    """a desk lamp as tall as a tower: the sun of the bedroom"""
    m, p = one("StoryLamp", 1.3, (-16, 0, -12), (20, 46, 12))
    p.put(p.rbox((-4, 1.6, 0), (10, 2, 9), 1), RED)
    p.put(p.chain([(-4, 3, 0), (-12, 20, 0), (3, 37, 0)], [1.6, 1.6, 1.6]) < 0, "c9cfdc")
    for c in ((-12, 20, 0), (3, 37, 0)):
        p.put(p.ell(c, (2.8, 2.8, 2.8)), GOLD)
    d = np.array((.62, -.78))
    t = (p.X - 4) * d[0] + (p.Y - 37) * d[1]
    r = np.hypot((p.X - 4) * d[1] - (p.Y - 37) * d[0], p.Z)
    shade = (t > 0) & (t < 12) & (r < 3 + t * .62)
    p.put(shade, RED)
    p.paint(shade & (t > 10.4), GOLD)
    p.cut((t > 3) & (t < 12.5) & (r < 1 + t * .62))
    p.put((t > 4) & (t < 12) & (np.hypot(r, (t - 8)) < 4), "fff3b0", True)
    return m


def spread(p, half, deep, thick=3):
    """open book lying on the ground, pages curving up from the fold"""
    top = np.floor(thick + 2.6 * np.sin(np.clip(p.A / half, 0, 1) * 2.4))
    on = (p.A < half) & (np.abs(p.Z) < deep) & (p.Y < top) & (p.Y >= 1)
    p.put((p.A < half + 1.6) & (np.abs(p.Z) < deep + 1.6) & (p.Y < 1), RED)
    p.put(on, PAGE)
    p.paint(on & (p.Y < top - 1) & (np.floor(p.Y) % 2 == 0), PAGE2)
    face = on & (p.Y >= top - 1)
    p.paint(face & (np.floor(p.Z + 90) % 4 == 0) & (p.A > 3) & (p.A < half - 3) & (np.floor(p.X + np.floor(p.Z / 4) * 5 + 90) % 9 > 1), RULE)
    p.paint(face & (p.A < 1), PAGE3)


def castle():
    m, p = one("StoryCastle", 1.1, (-25, 0, -16), (25, 46, 16))
    spread(p, 23, 14)
    for x, z, w, h, c, r in ((0, 2, 6, 25, "fff3d6", "3f7fe0"), (-12, 4, 4, 18, "ffd9e6", "ff6fb4"), (12, 4, 4, 18, "cfe6ff", "8a5cf0"), (-7, -5, 3, 11, "fff3d6", "ffb52e"), (7, -5, 3, 11, "fff3d6", "ffb52e")):
        p.put(p.box(x - w, x + w, 2, h, z - w * .7, z + w * .7), c)
        p.put(p.box(x - w - 1, x + w + 1, h - 3, h, z - w * .7 - 1, z + w * .7 + 1), mul(c, .88))
        p.cut(p.box(x - w - 1, x + w + 1, h - 1, h, z - w * .7 - 1, z + w * .7 + 1) & (np.floor((p.X - x + 40) / 2) % 2 == 0))
        for k in range(int(w * 1.7) + 2):
            q = w - k * .6
            if q > 0:
                p.put(p.box(x - q, x + q, h + k, h + k + 1, z - q * .7, z + q * .7), r if k % 3 else mul(r, .86))
        p.paint(p.box(x - 1, x + 1, h * .55, h * .55 + 4, z - w, z), INK, True)
    p.put(p.box(-13, 13, 2, 9, 0, 2), "ffe9c4")
    p.cut(p.box(-14, 14, 8, 9, -1, 3) & (np.floor((p.X + 40) / 2) % 2 == 0))
    p.paint(p.box(-2, 2, 2, 8, -4, 0), "a96d3d")
    p.put(p.box(-.6, .6, 30, 44, 1.4, 2.6), INK2)
    p.put(p.box(.6, 7, 40, 44, 1.6, 2.4), GOLD)
    return m


def heart():
    """the last page: a standing open book with a big star growing out of it"""
    m, p = one("StoryHeart", .9, (-16, 0, -11), (16, 34, 11))
    spread(p, 14, 9.4)
    for k in range(5):
        a = k * math.pi * .4 + math.pi / 2
        x, y = math.cos(a) * 9, 20 + math.sin(a) * 9
        for i in range(12):
            t = i / 11
            w = 4.4 * (1 - t) + .7
            cx, cy = x * t, 20 + (y - 20) * t
            nx, ny = -math.sin(a), math.cos(a)
            u = (p.X - cx) * nx + (p.Y - cy) * ny
            v = (p.X - cx) * math.cos(a) + (p.Y - cy) * math.sin(a)
            p.put((np.abs(u) < w) & (np.abs(v) < 1) & (np.abs(p.Z) < 2.4 * (1 - t) + .8), ("ffd23a", "ffb52e")[int(k % 2 == 0)])
    p.put(p.ell((0, 20, 0), (3.6, 3.6, 3.6)), "fff3b0", True)
    for i in range(7):
        t = i * .9
        p.put(p.box(math.sin(t) * 6 - 1, math.sin(t) * 6 + 1, 5 + i * 1.1, 7 + i * 1.1, math.cos(t) * 4 - 1, math.cos(t) * 4 + 1), WAX[i])
    return m


def obrubber():
    """one lane wide rubber lying across"""
    m, p = one("ObRubber", .5, (-15, -1, -8), (15, 16, 8))
    p.put(p.rbox((0, 6, 0), (13, 6.4, 6), 2), "ff86a8")
    p.paint((p.X > 2), "4f9ff0")
    p.paint((np.abs(p.X - 2) < 1.2), PAGE)
    p.paint((np.abs(p.Z) > 5) & (p.Y > 4) & (p.Y < 9) & (p.X < -2) & (np.floor((p.X + p.Y + 60) / 3) % 2 == 0), RED)
    for i, x in enumerate((-11, -6, 7, 12)):
        p.put(p.rbox((x, 1, -6.8 + i % 2), (1.6, 1.2, 1), .5), "ff86a8")
    p.cut(p.Y < 0)
    return m


def obpin():
    m, p = one("ObPin", .5, (-11, -1, -10), (11, 22, 10))
    for x, z, k, c in ((0, 2, 1, RED), (-6, -4, .62, GOLD), (6.4, -3, .66, "2f9ae8")):
        r = np.hypot(p.X - x, p.Z - z)
        p.put((r < 7 * k) & (p.Y < 2.4 * k), mul(c, .85))
        p.put((r < (4.4 - np.abs(p.Y / k - 8) * .28) * k) & (p.Y < 14 * k), c)
        p.put((r < 6 * k) & (p.Y > 13 * k) & (p.Y < 16.4 * k), c)
        p.paint((r < 4 * k) & (p.Y > 15.4 * k), mix(c, "ffffff", .4))
        p.put((r < np.maximum((21.5 * k - p.Y) * .25, 0) + .3) & (p.Y > 16 * k) & (p.Y < 21.5 * k), "dfe5f2")
    p.cut(p.Y < 0)
    return m


def obblot():
    """ink jumping out of the page"""
    m, p = one("ObBlot", .55, (-12, -1, -10), (12, 24, 10))
    p.put(p.ell((0, 0, 0), (11, 2.2, 8.6)), INK)
    for x, z, h, r in ((0, 0, 19, 3.6), (-5, -1, 12, 2.6), (5, 1, 14, 2.8), (2, -5, 8, 2.1), (-3, 4, 9, 2.1)):
        p.put(p.chain([(x * .7, 0, z * .7), (x, h * .6, z), (x * 1.2, h, z)], [r, r * .55, r * .5]) < 0, INK if x else INK2)
        p.put(p.ell((x * 1.2, h, z), (r * .86, r * .96, r * .86)), "4656a8")
        p.paint(p.ell((x * 1.2 - r * .4, h + r * .4, z - r * .7), (1, 1, 1)) < 0, "bfeaff", True)
    for x, z in ((-9, 4), (9, -5), (8, 6)):
        p.put(p.ell((x, 0, z), (2, 1.4, 2)), INK2)
    p.cut(p.Y < 0)
    return m


def ball():
    m, p = one("RollStory", .5, (-13, -13, -13), (13, 13, 13))
    n = hash3(np.floor((p.X + p.Y) / 4), np.floor((p.Y - p.Z) / 4), np.floor((p.Z + p.X) / 4), 3)
    d = np.sqrt(p.X ** 2 + p.Y ** 2 + p.Z ** 2) - 9.6 - n * 2.4
    p.put(d < 0, PAGE)
    p.paint(n > .62, PAGE2)
    p.paint(n < .16, PAGE3)
    p.paint((np.floor(p.Y + p.X * .5 + 90) % 5 == 0) & (n > .2), RULE)
    p.paint((np.floor(p.Y + p.X * .5 + 90) % 5 == 2) & (n > .45) & (n < .62), INK2)
    return m


def crate():
    """a fairy tale book with a clasp; the cover lifts and a little paper wood stands up inside"""
    m = Model("CrateStory", .5)
    p = m.part("Mesh", (-18, 0, -17), (18, 26, 17))
    d = m.part("Lid", (-18, 9, -17), (18, 30, 17), (0, 12, 12))
    p.put(p.rbox((0, 1.4, 0), (16, 1.5, 13), .6), RED)
    p.put(p.box(-16, 16, 0, 13, 11, 14), RED)
    block = p.box(-14.6, 14.6, 2, 12, -12, 12)
    p.put(block & (p.v == 0), PAGE)
    pages(p, block)
    p.cut(p.box(-11, 11, 5, 14, -9, 9))
    p.paint(p.box(-12, 12, 4, 13, -10, 10), "5f8fe8")
    for x, z, h, c in ((-7, 4, 12, "2fae7a"), (0, 5, 15, "46c28c"), (7, 4, 12, "2fae7a"), (-3, 0, 9, "ffb52e"), (4, -1, 9, "ff6fb4")):
        t = np.clip((h + 3 - p.Y) / h, 0, 1)
        p.put((np.abs(p.X - x) < 4 * t) & (np.abs(p.Z - z) < .9) & (p.Y > 5) & (p.Y < h + 3), c)
    d.put(d.rbox((0, 15, 0), (16, 3, 13.4), 1), RED)
    d.paint((d.A > 13) & (np.abs(d.Z) > 10.4) & (d.Y > 12), GOLD)
    d.put(d.box(-13, 13, 17.6, 18.6, -10.4, 10.4) & ~d.box(-12, 12, 17, 19, -9.4, 9.4), GOLD)
    r = np.abs(d.X) + np.abs(d.Z)
    d.put((np.maximum(d.A, np.abs(d.Z)) < 5) & (r < 7) & (d.Y > 17) & (d.Y < 20), GOLD)
    d.put((r < 4) & (d.Y > 19) & (d.Y < 21.4), "fff3b0", True)
    for s in (1, -1):
        p.put(p.box(min(s * 15.4, s * 17), max(s * 15.4, s * 17), 0, 3, -13, -8), GOLD)
    d.put(d.rbox((0, 12, -13.6), (3, 4.4, 1.4), .6), GOLD)
    d.paint((d.A < 1) & (d.Y > 9.6) & (d.Y < 13) & (d.Z < -14), "7a4a10", True)
    p.put(p.box(6, 9, 1, 4, -15.6, -11), "ff6fb4")
    return m


def top_story(p):
    for s, c in ((1, "2f9ae8"), (-1, "46c25a")):
        stick(p, (s * 29.5, 22, .5), (s * 29.5, 32, .5), 2.6, c)


def c_story(p):
    top = np.floor(29 + 2 * np.sin(np.clip(p.A / 12, 0, 1) * 2.6))
    on = (p.A < 12) & (p.Y > 24.4) & (p.Y < top) & (np.abs(p.Z) < 3.4)
    p.put(on, PAGE)
    pages(p, on)
    p.put((p.A < 13) & (p.Y > 23) & (p.Y < 25) & (np.abs(p.Z) < 4), RED)
    p.put(p.box(-1, 1, 23, 30, -4, 4), GOLD)


def pagegate(name, tone, icon):
    """half of the road: a standing page to ride through, its colour says what the next chapter brings"""
    def f():
        m, p = one(name, .9, (-15, 0, -3), (15, 27, 3))
        hole = (p.A < 9.6) & (p.Y < 17 - np.maximum(p.A - 5, 0))
        page = (p.A < 13) & (p.Y < 25) & (np.abs(p.Z) < 1.2)
        p.put(page & ~hole, PAGE)
        p.paint(page & (p.A > 11.6) | page & (p.Y > 23.6), tone)
        near = (p.A < 11) & (p.Y < 18.4 - np.maximum(p.A - 5, 0))
        p.put(near & ~hole & (np.abs(p.Z) < 2), tone)
        p.paint(page & (p.A > 10) & (p.Y < 15) & (np.floor(p.Y) % 3 == 0), RULE)
        icon(p, (p.Y > 17.8) & (p.Y < 23.6) & (np.abs(p.Z) < 2) & (p.A < 7))
        for s in (1, -1):
            p.put(p.box(min(s * 10.6, s * 14), max(s * 10.6, s * 14), 0, 3, -2.6, 2.6), mul(tone, .8))
        return m
    return f


def i_coin(p, on):
    for x in (-4.6, 0, 4.6):
        r = np.hypot(p.X - x, p.Y - 20.6)
        p.put(on & (r < 2.7), GOLD)
        p.paint(on & (r < 1.3), "e09a1e")


def i_star(p, on):
    for x, r in ((-4.4, 2.2), (0, 3), (4.4, 2.2)):
        p.put(on & (np.abs(p.X - x) + np.abs(p.Y - 20.6) < r), "ffffff")
        p.put(on & ((np.abs(p.X - x) < .6) | (np.abs(p.Y - 20.6) < .6)) & (np.maximum(np.abs(p.X - x), np.abs(p.Y - 20.6)) < r), GOLD)


ALL = dict(
    StoryPencils=pencils, StoryQuill=quill("StoryQuill", ("ff5f8f", "ff8a5a", "ffb83a", "ffe06a")), StoryQuill2=quill("StoryQuill2", ("2fb8a8", "3f9af0", "6a6cf0", "b07aff"), -1), StoryPinwheel=pinwheel("StoryPinwheel", ("ff5f6f", "ffc93a", "3fb0f0")), StoryPinwheel2=pinwheel("StoryPinwheel2", ("b07aff", "5fd07a", "ff9a3a")),
    StoryBooks=books, StoryInk=inkpot, StoryCurl=curls, StoryRubber=eraser, StoryBoat=boat, StoryMoon=cutout("StoryMoon", moon), StoryCloud=cutout("StoryCloud", cloud),
    StoryLamp=lamp, StoryCastle=castle, StoryHeart=heart, ObRubber=obrubber, ObPin=obpin, ObBlot=obblot, RollStory=ball, PageGold=pagegate("PageGold", "ffb52e", i_coin), PageStar=pagegate("PageStar", "8a5cf0", i_star),
    CrateStory=crate, GateStory=arch("GateStory", (PAGE, PAGE2, RED), top_story), PortalStory=portal("PortalStory", (PAGE, PAGE2, RED), "6fb8ff", c_story), RoadBridgeStory=roadbridge("RoadBridgeStory", "ffdf7a", "f4cf5e", RED),
)
