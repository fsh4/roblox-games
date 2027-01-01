"""Storybook creatures: every one is part animal, part thing, part tale. x right, y up, z back, half size bricks"""
import math

import numpy as np

from critter import blush, pair, rb, rb2, side
from dense import blend, done, eyes, gem, limb, model, plume, smooth, wave
from vox import hash3, mix, mul, pack

PAGE, PAGE2, PAGE3, INK, INK2, RULE = "fff8e6", "f0e2c0", "d8c598", "1d2340", "39426e", "8fb8e8"
GOLD, GOLD2, RED = "ffc93a", "d9931e", "e8453c"
TALE = ("ff5f6f", "ff9a3a", "ffd84a", "5fd07a", "3fb0f0", "7a6cf0", "e07af0")


def star(p, x, y, r, slab, colour, mid=None):
    """five points in the x y plane"""
    dx, dy = p.X - x, p.Y - y
    a = (np.arctan2(dx, dy) / (2 * math.pi) * 5 + 10.5) % 1 - .5
    d = np.hypot(dx, dy)
    on = slab & (d < r * (1 - 1.15 * np.abs(a)))
    p.put(on, colour)
    if mid:
        p.paint(on & (d < r * .36), mid)
    return on


def scribble(p, mask, colour, seed=0, every=6):
    """writing on paper: short words on ruled rows"""
    u = np.floor(p.X + p.Z * .7 + np.floor(p.Y / every) * 7 + seed + 400)
    p.paint(mask & (np.floor(p.Y + 300) % every < 1) & (u % 11 > 2), colour)


def chapterjaw():
    """a hungry spell book on four legs: the cover is its head, torn pages are its teeth"""
    m = model("Chapterjaw")
    C, C2, D = "7a3fd0", "5f2bb0", "4a1f90"
    b = m.part("Body", (-26, 6, -38), (26, 44, 34), (0, 20, 14))
    b.put(b.rbox((0, 13, 0), (22, 2.6, 28), 1), C)
    b.put(b.rbox((0, 22, 1), (20, 7.4, 25.6), .6), PAGE)
    b.paint((b.Y > 15.6) & (np.floor(b.Y) % 3 == 0) & (b.v > 0), PAGE2)
    b.put((b.rbox((0, 24, 27), (22, 13, 4), 3.2)), C2)
    for y in (17, 31):
        b.put(b.rbox((0, y, 28), (23, 1.6, 4.4), 1), GOLD)
    for i in range(7):
        x = -18 + i * 6
        h = (9, 7, 10, 6, 10, 7, 9)[i]
        t = np.clip((29 + h - b.Y) / h, 0, 1)
        b.put((np.abs(b.X - x) < 3.2 * t) & (np.abs(b.Z + 22) < 1.6) & (b.Y > 28), "ffffff")
    for s in (1, -1):
        b.put(rb(b, *side(s, 16, 23), 10, 17, -29, -22, 1), GOLD)
    b.paint(rb(b, -17, 17, 28, 31, -18, 22), "ff7fa0", True)
    b.paint(rb(b, -17, 17, 28, 31, -18, 22) & (np.floor(b.Z + 60) % 5 == 0) & (np.floor(b.X + 60) % 8 > 1), "d94f7a", True)
    h = m.part("Head", (-32, 26, -48), (32, 92, 36), (0, 34, 24), "Body")
    lift = np.floor(36 + (24 - h.Z) * .34)
    on = (h.A < 20) & (h.Z > -25) & (h.Z < 26)
    h.put(on & (h.Y > lift - 1) & (h.Y < lift + 7), PAGE)
    h.paint(np.floor(h.Y - lift) % 3 == 0, PAGE2)
    cover = (h.A < 23) & (h.Z > -29) & (h.Z < 28)
    h.put(cover & (h.Y >= lift + 7) & (h.Y < lift + 11), C)
    edge = cover & ((h.A > 20) | (h.Z < -26) | (h.Z > 25))
    h.paint(edge & (h.Y >= lift + 10), GOLD)
    for s in (1, -1):
        h.put((h.X * s > 16) & (h.X * s < 24) & (h.Z > -30) & (h.Z < -21) & (h.Y >= lift + 5) & (h.Y < lift + 12), GOLD)
    for i in range(6):
        x = -15 + i * 6
        n = (8, 11, 7, 7, 11, 8)[i]
        low = np.floor(36 + (24 + 22) * .34)
        t = np.clip((h.Y - (low - n)) / n, 0, 1)
        h.put((np.abs(h.X - x) < 3.2 * t) & (np.abs(h.Z + 22) < 1.6) & (h.Y < low + 1), "ffffff")
    for s in (1, -1):
        h.put(h.rbox((s * 10.5, 68, -19), (9, 9.6, 9), 4.4), C)
        h.put(h.rbox((s * 10.5, 76, -18), (9.6, 3, 9.6), 2), C2)
        h.put(h.chain([(s * 16, 76, -12), (s * 23, 84, -6)], [2.4, 1]) < 0, GOLD)
    eyes(m, 5, 62, -28, "O", "2a9a5a", "b9ff7a", brow=D)
    star(h, 0, 0, 1, h.A < 0, GOLD)
    a = (np.arctan2(h.X, h.Z - 10) / (2 * math.pi) * 5 + 10.5) % 1 - .5
    d = np.hypot(h.X, h.Z - 10)
    h.put((d < 12 * (1 - 1.15 * np.abs(a))) & (h.Y >= lift + 9) & (h.Y < lift + 13), GOLD)
    j = m.part("Jaw", (-9, 4, -52), (9, 36, -12), (0, 30, -18), "Body")
    j.put(rb(j, -6, 6, 30, 33, -36, -16), RED)
    j.put(rb(j, -6, 6, 14, 33, -38, -35), RED)
    j.cut((j.Z < -34) & (j.Y < 20) & (j.A < 20 - j.Y))
    j.paint(rb(j, -1, 1, 20, 34, -40, -14), "c22f3a")
    for n, z in (("LegF", -15), ("LegB", 16)):
        limb(m, n, (14, 14, z), (15.4, 9, z - 1), (15.4, 3, z), (5.6, 5, 4.4), C2, None, 0, paw=GOLD, toe=3, toes=3, claw=PAGE, wide=5.4)
    pts = smooth([(0, 0, 0), (0, 4, 10), (0, 1, 20), (0, 6, 30), (0, 14, 37)], 16)

    def ribbon(p, t, dist):
        p.v[:] = 0
        for i, (x, y, z) in enumerate(pts):
            p.put(rb(p, -5, 5, y - 1.2, y + 1.2, z - 2, z + 2), RED if i % 6 > 1 else "c22f3a")
        x, y, z = pts[-1]
        for k in range(-2, 3):
            p.put(p.chain([(k * 1.2, y, z), (k * 2.6, y + 8 - abs(k), z + 8)], [1.3, 1]) < 0, GOLD if k % 2 else GOLD2)
    plume(m, pts, [3] * len(pts), RED, (0, 27, 30), ribbon, square=.5, pad=12)
    return done(m)


def blotopus():
    """something lives in the ink pot and has walked off with it"""
    m = model("Blotopus")
    V, V2, V3, GL, G, G2 = "5b2fd6", "4421ac", "8a5cff", "5ff0e0", "2f9fb8", "237f98"
    b = m.part("Body", (-26, 8, -26), (26, 52, 26), (0, 20, 0))
    oct_ = np.maximum(np.maximum(b.A, np.abs(b.Z)), (b.A + np.abs(b.Z)) * .72)
    wide = np.where(b.Y < 32, 21, np.where(b.Y < 37, 21 - (b.Y - 32) * 1.3, 14.4))
    pot = (oct_ < wide) & (b.Y > 11) & (b.Y < 44)
    b.put(pot, G)
    b.paint(pot & (b.Y < 29 + wave(b, 9, 3, "X") + wave(b, 11, 2, "Z")), V2)
    b.paint(pot & (oct_ > wide - 2) & (b.Y < 29) & (hash3(np.floor(b.X / 3), np.floor(b.Y / 3), np.floor(b.Z / 3), 2) > .88), V3)
    b.put((oct_ < 17) & (b.Y > 40) & (b.Y < 46), GOLD)
    b.put((oct_ < 23) & (b.Y > 10) & (b.Y < 14), GOLD)
    b.paint(pot & (b.X > 9) & (b.X < 12) & (b.Y > 17) & (b.Y < 34) & (b.Z < 0), "d8fbff", True)
    lab = pot & (b.Z < -18) & (b.X > -12) & (b.X < 6) & (b.Y > 17) & (b.Y < 29)
    b.paint(lab, PAGE)
    d = np.hypot(b.X + 3, (b.Y - 21.6) * (1 - .2 * (b.Y > 21)))
    b.paint(lab & (d < 3.4) | lab & (np.abs(b.X + 3) < 4.4 - (b.Y - 21) * .6) & (b.Y > 21), V)
    h = m.part("Head", (-30, 38, -34), (30, 98, 28), (0, 46, 0), "Body")
    h.put(blend(h, 4, h.rbox((0, 61, -3), (19, 15, 15), 7), h.chain([(0, 42, 0), (0, 50, 0)], [12, 14])), V)
    h.paint((h.Y > 66 + wave(h, 9, 3, "X")), V2)
    h.paint((hash3(np.floor(h.X / 3), np.floor(h.Y / 3), np.floor(h.Z / 3), 7) > .93) & (h.Z > -12), V3)
    for x, z, n in ((-15, 4, 11), (14, 8, 15), (-9, 13, 8), (17, -6, 7)):
        h.put(h.chain([(x, 54, z), (x * 1.18, 54 - n, z * 1.1)], [4, 2.6]) < 0, V)
        h.put(h.rbox((x * 1.18, 54 - n, z * 1.1), (3, 3, 3), 2), V3)
    h.put((np.hypot(h.X + 3, h.Z - 2) < 11) & (h.Y > 74) & (h.Y < 85), "d49a5c")
    h.paint((h.Y > 74) & (hash3(np.floor(h.X / 2), np.floor(h.Y / 2), np.floor(h.Z / 2), 9) > .8), "b67a3e")
    h.put((np.hypot(h.X + 3, h.Z - 2) < 13) & (h.Y > 83) & (h.Y < 88), "e0aa6c")
    eyes(m, 4, 54, -18, "O", "0e7f9a", GL, brow=V2)
    blush(h, 13, 17, 50, 53, -17, "ff7fe0")
    h.paint(rb(h, -4, 4, 48, 49, -21, -14) | rb2(h, 4, 5, 49, 51, -21, -14), "1a0c50", True)
    for n, z in (("LegF", -12), ("LegB", 12)):
        def suck(p, q):
            p.paint((p.v > 0) & (np.floor(p.Y) % 7 == 2), V3)
            q.paint((q.v > 0) & (q.Y < 3), GL, True)
        limb(m, n, (14, 18, z), (20, 11, z * 1.25), (21, 3, z * 1.45), (5.6, 5, 4.4), V, None, 0, paw=V, toe=5, toes=1, wide=5, extra=suck)
    pts = smooth([(0, 0, 0), (2, -4, 12), (6, 0, 24), (8, 12, 31), (4, 21, 27)], 20)

    def arm(p, t, dist):
        for q in range(3, 18, 3):
            x, y, z = pts[q]
            p.put(p.rbox((x - 3.6, y + 1, z + 1), (1.8, 1.8, 1.8), .8), GL, True)
        x, y, z = pts[-1]
        for i in range(30):
            k = i / 29
            px, py, pz = x - 1 + 9 * k, y + 1 + 22 * k, z - 3 + 9 * k * k
            w = 5.4 * math.sin(max(k - .2, 0) / .82 * math.pi) ** .6 if k > .2 else 0
            p.put(rb(p, px - .8 - w, px + .8 + w, py - .8, py + .8, pz - .9, pz + .9) & (p.v == 0), ("ff6f9a" if k > .62 else "ffb0cc") if w else "ffe3a8")
    plume(m, pts, [5.4 - i * .14 for i in range(len(pts))], V, (0, 24, 17), arm, square=.2, pad=24)
    return done(m)


def snipbeak():
    """pin cushion body, scissors for a beak, a measuring tape for a tail"""
    m = model("Snipbeak")
    F, F2, S, S2, S3 = "18b5a0", "0f9483", "dfe7f4", "aab6cc", "7f8ca8"
    PINS = ("ff5f8f", "ffd23a", "5fa8ff", "ffffff", "ff8a2a", "b07aff")
    b = m.part("Body", (-28, 10, -26), (28, 72, 30), (0, 28, 0))
    ang = np.arctan2(b.Z - 2, b.X)
    lobes = np.abs(np.cos(ang * 4))
    r = np.hypot(b.X, b.Z - 2)
    ball = np.maximum(r - 17.5 - lobes * 3.4, 0) ** 2
    top = np.sqrt(np.clip(r / (20 + lobes * 2), 0, 1) ** 2.6 + np.abs((b.Y - 31) / 15.5) ** 2.6)
    b.put(top < 1, F)
    b.paint((top < 1) & (lobes < .34), F2)
    b.put((r < 5) & (np.abs(b.Y - 46) < 2), GOLD)
    for i in range(13):
        a = i * 2.4
        q = 4 + 13 * math.sqrt(i / 13)
        x, z = math.cos(a) * q, 3 + math.sin(a) * q * .9
        y = 44 - q * .26
        L = 15 + (i * 5) % 7
        ex, ez = x * 1.5, 3 + (z - 3) * 1.5
        b.put(b.chain([(x, y - 4, z), (ex, y + L, ez)], [.95, .95]) < 0, S)
        b.put(b.rbox((ex, y + L + 1, ez), (2.7, 2.7, 2.7), 1.4), PINS[i % 6])
    for s in (1, -1):
        b.paint((b.X * s > 15) & (np.abs(b.Y - 32) + np.abs(b.Z - 4) < 7) & ((np.abs(b.Y - 32) < 1) | (np.abs(b.Z - 4) < 1)), PAGE)
    h = m.part("Head", (-26, 34, -84), (26, 96, 4), (0, 44, -12), "Body")
    h.put(h.chain([(0, 42, -12), (0, 55, -20)], [8, 9]) < 0, F2)
    h.put(h.rbox((0, 63, -24), (15, 13, 12), 5), F)
    h.paint((h.Y > 70) & (np.floor(h.X + 60) % 5 == 0), PAGE)
    for s in (1, -1):
        R = np.hypot((h.Y - 80), (h.Z + 9))
        ring = (R < 11.5) & (R > 6.4) & (np.abs(h.X - s * 9) < 2.8)
        h.put(ring, "ff5f8f")
        h.paint(ring & (R < 7.6), "d93f70")
    h.put(h.rbox((0, 74, -17), (11.4, 2.6, 3), 1), S2)
    for i in range(38):
        z = -35 - i
        top_ = 62 - i * .2
        w = 5.4 * (1 - (i / 39) ** 2.2)
        h.put(rb(h, -w, w, top_ - 7 * (1 - i / 42), top_, z - .6, z + .6), S)
        h.paint(rb(h, -w, w, top_ - 1, top_ + 1, z - .6, z + .6), "ffffff")
        h.paint(rb(h, -w - 1, w + 1, top_ - 8 * (1 - i / 42), top_ - 6 * (1 - i / 42), z - .6, z + .6), S2)
    h.put(h.rbox((0, 58, -36), (7.4, 2.6, 2.6), 1), GOLD)
    eyes(m, 4, 62, -36, "C", "e0481e", "ffe27a", brow=F2)
    j = m.part("Jaw", (-9, 38, -76), (9, 58, -24), (0, 54, -34), "Head")
    for i in range(33):
        z = -35 - i
        y = 54 - i * .02
        w = 4.6 * (1 - (i / 34) ** 2.2)
        j.put(rb(j, -w, w, y - 5 * (1 - i / 40), y, z - .6, z + .6), S2)
        j.paint(rb(j, -w, w, y - 1, y + 1, z - .6, z + .6), S3)
    j.put(j.rbox((0, 52, -33), (5, 2.6, 3), 1), S3)
    for n, z in (("LegF", -6), ("LegB", 13)):
        def pencil(p, q, c="ffb52e"):
            q.paint((q.Y > 6) & (np.floor(q.X + 60) % 3 == 0), mul(c, .86))
        limb(m, n, (10, 22, z), (11, 14, z), (11, 3, z), (4, 3, 2.6), "ffb52e", None, 0, paw="ff8fa4", toe=4, toes=3, claw=INK, wide=5, extra=pencil)
    pts = smooth([(0, 0, 0), (0, 6, 10), (0, -2, 20), (0, 7, 31), (0, 19, 33), (0, 21, 23)], 22)

    def tape(p, t, dist):
        p.v[:] = 0
        for i in range(len(pts) - 1):
            a, b_ = np.array(pts[i]), np.array(pts[i + 1])
            for k in range(5):
                x, y, z = a + (b_ - a) * k / 5
                p.put(rb(p, -4.6, 4.6, y - 1.2, y + 1.2, z - 1.2, z + 1.2), "ffe24a")
            x, y, z = pts[i]
            p.paint(rb(p, -6, 1 if i % 3 else 3, y - 2, y + 2, z - .6, z + .6), INK)
        x, y, z = pts[-1]
        p.put(rb(p, -5.6, 5.6, y - 2, y + 2, z - 4, z), S2)
    plume(m, pts, [3] * len(pts), GOLD, (0, 28, 20), tape, square=.5, pad=5)
    return done(m)


def castlesnail():
    """a slug with a fairy castle for a shell; its horns fly flags"""
    m = model("CastleSnail")
    G, G2, G3, W, W2, R, R2 = "8fe06a", "6fc44c", "c9f5a0", "fff0d6", "e6cfa6", "ff6f91", "d94f74"
    b = m.part("Body", (-26, 2, -26), (26, 100, 40), (0, 20, 0))
    b.put(blend(b, 3, b.rbox((0, 14, 4), (16, 9, 26), 5), b.rbox((0, 18, -14), (12, 10, 9), 4)), G)
    b.paint(b.Y < 9, G3)
    b.paint((b.Y > 9) & (hash3(np.floor(b.X / 3), np.floor(b.Y / 3), np.floor(b.Z / 3), 3) > .86), G2)

    def tower(x, z, r, y0, y1, roof, turn=0, teeth=True):
        d = np.maximum(np.maximum(np.abs(b.X - x), np.abs(b.Z - z)), (np.abs(b.X - x) + np.abs(b.Z - z)) * .74)
        on = (d < r) & (b.Y > y0) & (b.Y < y1)
        b.put(on, W)
        row = np.floor(b.Y / 4)
        b.paint(on & ((np.floor(b.Y) % 4 == 0) | (np.floor((b.X + b.Z + row * 3 + 200)) % 7 == 0)) & (d > r - 2), W2)
        b.put((d < r + 2) & (b.Y > y1 - 2) & (b.Y < y1 + 1), W2)
        b.put((d < r + 2) & (d > r - 1) & (b.Y >= y1 + 1) & (b.Y < y1 + 4) & (np.floor((b.X + b.Z + 200) / 3) % 2 == 0), W)
        if roof:
            n = int(r * 1.7)
            for k in range(n):
                q = (r + .6) * (1 - k / n)
                b.put((d < q) & (b.Y >= y1 + 1 + k) & (b.Y < y1 + 2 + k), R if k % 4 else R2)
            return y1 + n
        return y1
    tower(0, 8, 17, 20, 42, False)
    tower(0, 9, 11, 40, 60, False)
    t = tower(0, 9, 7, 58, 72, True)
    tower(-14, -3, 5.4, 22, 50, True)
    tower(14, 20, 5.4, 22, 54, True)
    b.put(rb(b, -1, 1, t - 2, t + 11, 8, 10), INK2)
    b.put(rb(b, 1, 9, t + 5, t + 11, 8.4, 9.6), GOLD)
    for s in (1, -1):
        b.paint((b.X * s > 13) & (np.abs(b.Z - 8) < 3) & (b.Y > 27) & (b.Y < 36) & (b.v > 0), "5a7fd8")
        b.paint((b.X * s > 8) & (np.abs(b.Z - 9) < 2) & (b.Y > 47) & (b.Y < 55) & (np.abs(b.X) < 12), "ffe36b", True)
    b.paint(rb(b, -6, 6, 22, 35, -12, -6) & ~((b.Y > 31) & (b.A > 4)), "9a5f2e")
    b.paint(rb(b, -6, 6, 22, 35, -12, -6) & (np.floor(b.X + 60) % 4 == 0), "7a4520")
    h = m.part("Head", (-26, 10, -56), (26, 74, -8), (0, 22, -18), "Body")
    h.put(h.rbox((0, 30, -29), (17, 14, 12), 6), G)
    h.paint(h.Y < 24, G3)
    for s in (1, -1):
        h.put(h.chain([(s * 9, 42, -28), (s * 12, 60, -30)], [3, 1.8]) < 0, G2)
        h.put(rb(h, *side(s, 11, 13), 58, 70, -31, -29), INK2)
        h.put(rb(h, *side(s, 12, 21), 63, 70, -30.6, -29.4), (R, "5fa8ff")[int(s > 0)])
        h.cut(rb(h, *side(s, 18, 22), 65, 68, -32, -28))
    eyes(m, 4, 29, -41, "H", "8a4fe0", "d9b0ff", brow=G2)
    blush(h, 12, 16, 24, 27, -41, "ff9aa8")
    h.paint(rb(h, -5, 5, 21, 22, -43, -36) | rb2(h, 5, 6, 22, 24, -43, -36), "3a7a2a", True)
    for k in (-1, 1):
        h.put(rb(h, k * 2 - 1.5, k * 2 + 1.5, 17.4, 21, -42.4, -39), "ffffff", True)
    for n, z in (("LegF", -14), ("LegB", 20)):
        limb(m, n, (12, 12, z), (15, 7, z), (16, 3, z), (5, 4.6, 4.2), G2, None, 0, paw=G3, toe=3, toes=1, wide=5)
    pts = smooth([(0, 0, 0), (0, -2, 10), (0, 1, 20), (0, 8, 28)], 14)

    def tip(p, t_, dist):
        p.paint((p.v > 0) & (p.Y < -2), G3)
        p.paint((p.v > 0) & (np.floor(t_ * 12) % 3 == 0), G2)
        x, y, z = pts[-1]
        p.put(rb(p, -4, 4, y, y + 9, z - 4, z + 4), W)
        p.put(rb(p, -5, 5, y + 7, y + 9, z - 5, z + 5), W2)
        for k in range(9):
            q = 4.6 * (1 - k / 9)
            p.put(rb(p, -q, q, y + 9 + k, y + 10 + k, z - q, z + q), "5fa8ff")
    plume(m, pts, [8 - i * .34 for i in range(len(pts))], G, (0, 15, 27), tip, square=.6, pad=16)
    return done(m)


def moonjester():
    """half a moon wears a jester's cap and carries the night on its back"""
    m = model("MoonJester")
    N, N2, N3, Y, Y2, P = "2a2f86", "1f2368", "4a52c4", "ffdf6a", "f0b93a", "e0489a"
    b = m.part("Body", (-24, 10, -30), (24, 64, 32), (0, 28, 0))
    b.put(blend(b, 3, b.rbox((0, 32, -10), (12, 12, 11), 4.5), b.rbox((0, 30, 11), (11, 11, 11), 4.5)), N)
    left = b.X < 0
    b.paint(left & (b.Z < 2), P)
    b.paint(~left & (b.Z >= 2), N2)
    star_ = hash3(np.floor(b.X / 2), np.floor(b.Y / 2), np.floor(b.Z / 2), 4) > .94
    b.paint(star_ & (b.Z > 2), Y, True)
    for k in range(3):
        b.put(b.rbox((0, 26 + k * 7, -21), (2.2, 2.2, 1.6), 1), Y)
    for k in range(12):
        a = k * math.pi / 6
        x, z = math.cos(a) * 13, -12 + math.sin(a) * 11
        b.put(b.rbox((x, 45 - (k % 2) * 2, z), (4.4, 2, 4.4), 1), (Y, "ffffff")[k % 2])
        b.put(b.rbox((x * 1.34, 42 - (k % 2) * 2, -12 + (z + 12) * 1.34), (1.8, 1.8, 1.8), .8), Y2)
    h = m.part("Head", (-38, 42, -48), (38, 118, 8), (0, 48, -14), "Body")
    d = np.hypot(h.X, h.Y - 68)
    slab = np.abs(h.Z + 20) < 9.6 - np.maximum(d - 17, 0) * .9
    disc = (d < 24) & slab
    h.put(disc, N)
    cres = disc & (np.hypot(h.X - 12, h.Y - 72) > 21)
    h.paint(cres, Y)
    h.paint(cres & (hash3(np.floor(h.X / 3), np.floor(h.Y / 3), np.floor(h.Z / 3), 6) > .87), Y2)
    h.paint(disc & ~cres & (hash3(np.floor(h.X / 2), np.floor(h.Y / 2), np.floor(h.Z / 2), 8) > .93), "ffffff", True)
    h.put(h.rbox((0, 65, -31), (2.6, 3.4, 4), 1.4), Y2)
    h.paint((d > 11) & (np.abs(d - 13.6) < .9) & (h.Y < 62) & (h.A < 11) & (h.Z < -28), N2, True)
    for s, c, c2 in ((1, P, "b82f78"), (-1, N3, "3a40a4")):
        arc = smooth([(s * 4, 88, -18), (s * 15, 100, -16), (s * 27, 97, -15), (s * 31, 85, -15)], 12)
        h.put(h.chain(arc, [9 - i * .55 for i in range(len(arc))]) < 0, c)
        h.paint((h.chain(arc, [9 - i * .55 for i in range(len(arc))]) < 0) & (np.floor(h.X + 200) % 7 < 2), c2)
        h.put(h.rbox((s * 31, 81, -15), (4, 4, 4), 1.8), Y)
    arc = smooth([(0, 90, -17), (0, 104, -12), (0, 112, -4)], 8)
    h.put(h.chain(arc, [8 - i * .6 for i in range(len(arc))]) < 0, Y)
    h.put(h.rbox((0, 112, 0), (4, 4, 4), 1.8), P)
    h.put(h.rbox((0, 87.6, -19), (19, 2.6, 10), 1.4), "ffffff")
    eyes(m, 4, 68, -30, "H", "7a4cf0", "d9c0ff", brow=N2)
    for n, z, c in (("LegF", -10, P), ("LegB", 11, Y)):
        def tights(p, q, c=c):
            for r in (p, q):
                r.paint((r.v > 0) & (np.floor(r.Y + 60) % 8 < 4), c)
            x = 8.5
            q.put(q.chain([(x, 4, z - 9), (x, 8, z - 13), (x, 12, z - 11)], [3, 2.2, 1.6]) < 0, N3)
            q.put(q.rbox((x, 13.4, z - 10), (2.2, 2.2, 2.2), 1), Y)
        limb(m, n, (8.5, 24, z), (8.5, 14, z + (0 if z < 0 else 2)), (8.5, 3, z + (0 if z < 0 else 1)), (5.4, 4.4, 3.8), N2, None, 0, paw=N3, toe=4, toes=1, wide=5, extra=tights)
    pts = smooth([(0, 0, 0), (0, 2, 10), (0, 10, 19), (0, 22, 23)], 14)

    def wand(p, t, dist):
        p.paint((p.v > 0) & (np.floor(t * 10) % 2 == 0), Y)
        x, y, z = pts[-1]
        for lean in (0, 1):
            dx, dy = (p.X if lean == 0 else p.Z - z), p.Y - y - 8
            a = (np.arctan2(dx, dy) / (2 * math.pi) * 5 + 10.5) % 1 - .5
            r = np.hypot(dx, dy)
            on = (r < 13 * (1 - 1.1 * np.abs(a))) & (np.abs(p.Z - z if lean == 0 else p.X) < 2.2)
            p.put(on, Y)
            p.paint(on & (r < 4.4), "fffbe0", True)
    plume(m, pts, [4 - i * .1 for i in range(len(pts))], N3, (0, 34, 20), wand, square=.3, pad=18)
    return done(m)


def lampmoth():
    """the reading lamp that learned to fly"""
    m = model("LampMoth")
    C, C2, C3, SH, SH2, BR = "f4e3c8", "dcc39a", "b98f5c", "1f8f86", "16706a", GOLD
    b = m.part("Body", (-16, 2, -22), (16, 46, 34), (0, 22, 0))
    for i, (y, z, r) in enumerate(((27, -8, 11.4), (24, 2, 10.6), (20, 11, 9.4), (15, 19, 7.8), (10, 26, 6))):
        b.put(b.rbox((0, y, z), (r, r * .9, 6), 4), C if i % 2 == 0 else C2)
    b.paint((hash3(np.floor(b.X / 2), np.floor(b.Y / 2), np.floor(b.Z / 2), 5) > .86), C3)
    for k in range(10):
        a = k * math.pi / 5
        b.put(b.chain([(math.cos(a) * 8, 33 + math.sin(a) * 5, -10), (math.cos(a) * 14, 35 + math.sin(a) * 9, -12)], [3.4, 1.6]) < 0, C if k % 2 else "ffffff")
    h = m.part("Head", (-30, 24, -58), (30, 92, 0), (0, 34, -12), "Body")
    h.put(h.chain([(0, 34, -12), (0, 42, -20)], [4, 4]) < 0, BR)
    bulb = h.rbox((0, 47, -28), (16.4, 14, 12), 4) < 0
    h.put(bulb, "fff2a8")
    h.paint(bulb & (h.Y < 40), "ffe27a")
    R = np.hypot(h.X, (h.Z + 27) * 1.1)
    for k in range(20):
        r = 26 - k * .78
        ring = (R < r) & (h.Y >= 57 + k) & (h.Y < 58 + k)
        h.put(ring, SH if k > 2 else BR)
        h.cut(ring & (R < r - 3) & (k < 2) & (R > 17))
        h.paint(ring & (np.floor((np.arctan2(h.Z + 27, h.X) / math.pi + 1) * 8) % 2 == 0) & (k > 2), SH2)
    h.put((R < 9) & (h.Y > 76) & (h.Y < 81), BR)
    for s in (1, -1):
        h.put(h.chain([(s * 4, 79, -27), (s * 11, 86, -32), (s * 20, 88, -36)], [1.2, 1.1, 1]) < 0, BR)
        h.put(h.rbox((s * 21, 88, -37), (2.8, 2.8, 2.8), 1.4), "ff7a9a")
    eyes(m, 3, 43, -40, "H", "b5541e", "ffe27a", brow=C3)
    blush(h, 11, 14, 38, 41, -39, "ff9a6a")
    h.paint(rb(h, -3, 3, 37, 38, -43, -36), "8a4a14", True)
    WG = ("ff8a4a", "ffb35a", "ffd98a", "fff2cf")

    def wing(w, sx):
        s = 1 if sx(1, 2)[0] > 0 else -1
        x = w.X * s
        top = np.floor(32 + np.clip(x - 8, 0, 60) * .3)
        fore = np.hypot((x - 31) / 24, (w.Z + 10) / 17)
        hind = np.hypot((x - 23) / 17, (w.Z - 15) / 16)
        d = np.minimum(fore, hind)
        on = (d < 1) & (x > 7) & (w.Y < top) & (w.Y > top - 2.4)
        w.put(on, WG[0])
        ring = np.floor(d * 7)
        for k, c in ((5, WG[1]), (4, WG[2]), (2, WG[1]), (1, WG[3])):
            w.paint(on & (ring == k), c)
        w.paint(on & (d > .9), INK2)
        w.paint(on & (np.abs(fore - hind) < .05), INK2)
        e1, e2 = np.hypot(x - 37, w.Z + 11), np.hypot(x - 26, w.Z - 17)
        for e, r in ((e1, 7), (e2, 5.4)):
            w.paint(on & (e < r), INK)
            w.paint(on & (e < r * .72), "3fc0d0")
            w.paint(on & (e < r * .36), "ffffff", True)
    pair(m, ("WingR", "WingL"), (5, 24, -32), (60, 54, 34), (8, 32, -4), "Body", wing)
    pts = smooth([(0, 0, 0), (0, -3, 9), (4, 2, 18), (-2, 9, 24), (0, 17, 32)], 20)

    def plug(p, t, dist):
        p.paint((p.v > 0) & (np.floor(t * 30) % 4 == 0), "e06a3a")
        x, y, z = pts[-1]
        p.put(p.rbox((x, y + 2, z + 4), (5.4, 5.4, 4.6), 1.6), PAGE)
        for s in (1, -1):
            p.put(rb(p, x + s * 2.6 - .9, x + s * 2.6 + .9, y, y + 4, z + 8, z + 14), GOLD)
    plume(m, pts, [2.5] * len(pts), "ff8a4a", (0, 11, 30), plug, square=.2, pad=15)
    return done(m)


def oddle():
    """nobody agrees what this drawing was meant to be: one horn, wrong coloured legs, a huge grin"""
    m = model("Oddle")
    A, B, C, D, K = "ff7ac0", "4fc3ff", "ffd93a", "7ae05a", INK

    def line(p):
        """thick crayon outline: every sharp edge of the part, a little shaky"""
        s = np.pad(p.v > 0, 1)
        n = sum((~np.roll(s, d, ax)).astype(int) for ax in (0, 1, 2) for d in (1, -1))[1:-1, 1:-1, 1:-1]
        p.paint((p.v > 0) & (n >= 2) & (hash3(np.floor(p.X / 2), np.floor(p.Y / 2), np.floor(p.Z / 2), 3) > .16), K)

    def strokes(p, mask, tone, k=6):
        p.paint(mask & (np.floor(p.X * .6 + p.Y + p.Z * .8 + 300) % k < 2), tone)
    b = m.part("Body", (-26, 10, -26), (26, 64, 32), (0, 28, 0))
    b.put(b.rbox((0, 32, 2), (17, 15, 20), 1.6), A)
    strokes(b, b.v > 0, "ff9ad2")
    b.paint((b.Z > 4) & (b.v > 0), B)
    strokes(b, (b.Z > 4) & (b.v > 0), "7ad4ff")
    line(b)
    for z, r, c in ((-8, 5, C), (8, 6, D), (17, 4, "ffffff")):
        for s in (1, -1):
            q = np.hypot(b.Y - 34 - (z == 8) * 4, b.Z - z)
            b.paint((b.X * s > 14) & (q < r), c)
            b.paint((b.X * s > 14) & (q >= r) & (q < r + 1.2), K)
    for i in range(4):
        b.put(b.rbox((0, 50 + (i % 2) * 2, -10 + i * 8), (2.4, 5, 2.8), .6), (C, D, "ff8a3a", "b07aff")[i])
    h = m.part("Head", (-34, 32, -62), (34, 112, -4), (0, 44, -16), "Body")
    h.put(h.rbox((0, 46, -18), (10, 9, 8), 1.2), "ff8a3a")
    h.put(h.rbox((0, 58, -30), (22, 19, 14), 2.2), C)
    strokes(h, h.v > 0, "ffe67a")
    line(h)
    mouth = rb(h, -17, 17, 43, 52, -48, -41) & ~((h.Y < 46) & (h.A > 13))
    h.paint(mouth, "ffffff", True)
    h.paint(mouth & ((np.floor(h.X + 60) % 6 == 0) | (np.abs(h.Y - 47.5) < .6)), K, True)
    h.paint(rb(h, -18, 18, 42, 53, -48, -41) & ~mouth & ((h.Y > 52) | (h.A > 17) | (h.Y < 43)), K, True)
    for i in range(20):
        t = i / 19
        r = 6.4 * (1 - t) + 1
        h.put(h.rbox((9 + t * 5, 76 + t * 24, -28), (r, 1.4, r), .6), (RED, "ffffff")[(i // 3) % 2])
    for k, (dx, dz, n, c) in enumerate(((-15, -30, 12, "b07aff"), (-11, -24, 17, "ff8a3a"), (-7, -32, 14, B), (-3, -26, 18, A), (-13, -36, 9, D))):
        h.put(h.chain([(dx, 74, dz), (dx - 2, 78 + n * .6, dz), (dx - 5 + k, 78 + n, dz + 2)], [2.6, 2.2, 1.8]) < 0, c)
    h.put(h.rbox((-26, 62, -27), (6, 8, 3), 2), D)
    h.put(h.rbox((25, 66, -27), (5, 5, 3), 2), "ff8a3a")
    eyes(m, 5, 56, -44, "H", "2a7ae0", "9ae0ff", brow=K)
    blush(h, 17, 21, 53, 57, -44, "ff8a9a")
    for n, z, c, c2 in (("LegF", -12, D, "ff8a3a"), ("LegB", 15, "b07aff", A)):
        def socks(p, q, c=c, c2=c2):
            strokes(p, p.v > 0, mix(c, "ffffff", .3))
            line(p)
            q.paint((q.Y > 7), c2)
            line(q)
        limb(m, n, (11, 23, z), (11, 14, z), (11, 3, z), (6.4, 5.6, 5), c, None, 0, paw=C if z < 0 else B, toe=4, toes=2, wide=6, extra=socks)

    def spring(p, t, dist):
        p.v[:] = 0
        for i in range(150):
            k = i / 149
            a = k * math.pi * 7
            r = 8 - 3 * k
            p.put(p.rbox((math.cos(a) * r, 2 + math.sin(a) * r + k * 8, 1 + k * 34), (1.9, 1.9, 1.9), .8), TALE[min(int(k * 7), 6)])
        p.put(p.rbox((0, 11, 39), (5, 5, 5), 2), C)
    plume(m, [(0, 0, 0), (0, 4, 20), (0, 10, 38)], [3, 3, 3], K, (0, 34, 21), spring, square=.3, pad=13)
    return done(m)


def unwritten():
    """the last creature of the book: a blank mask, a golden nib, and every other story for its mane"""
    m = model("Unwritten", .26)
    W, W2, G, G2 = "fffdf4", "e9e2d2", "ffcb3d", "d9931e"
    lut = np.array([int(c, 16) + 1 for c in TALE])

    def tale(p, mask, at):
        """coloured in front, still a pencil sketch behind; the colour stops at a torn edge"""
        edge = p.Z + np.round(np.sin(p.Y * .7) * 2 + np.sin(p.Y * .31 + p.X * .4) * 2) < at
        k = np.floor((p.Y * .55 - p.Z * .5 + 200) / 6).astype(int) % 7
        p.paint(mask & edge, lut[k].astype(np.int32))
        rest = mask & ~edge
        u, v = np.floor(p.Z + p.X * .4 + 400), np.floor(p.Y + 400)
        p.paint(rest & ((u % 7 == 0) | (v % 7 == 0)), "bcd6f2")
        p.paint(rest & ((u + v) % 23 == 0), "8a90a4")
    b = m.part("Body", (-24, 12, -38), (24, 78, 36), (0, 34, 0))
    b.put(blend(b, 3, b.rbox((0, 41, -12), (13, 14, 13), 5), b.rbox((0, 38, 14), (11, 12, 12), 4.5), b.rbox((0, 40, 1), (9.6, 10, 13), 4)), W)
    tale(b, b.v > 0, -1)
    for k in range(7):
        for s in (1, -1):
            x0, y0 = s * (2 + k * 1.9), 56 - k * 1.6
            q = b.chain([(x0, y0, -20), (x0 * 1.25, y0 - 10, -26), (x0 * 1.1, y0 - 21 + k, -24)], [3, 2.6, 1.3]) < 0
            b.put(q, TALE[k])
            b.paint(q & (np.floor(b.Y) % 6 == 0), mix(TALE[k], "ffffff", .5))
    gem(b, (0, 42, -29), (0, 52, -31), 3.6, ("ffffff", "bfeaff", "6fc8ff", "e6d0ff", "4a8cf0", "ffe9ff"))
    h = m.part("Head", (-42, 46, -76), (42, 130, 2), (0, 58, -20), "Body")
    h.put(h.chain([(0, 54, -18), (0, 68, -26)], [10, 9]) < 0, W)
    long = np.clip((76 - h.Y) / 24, 0, 1)
    wide = 15 - 7.5 * long ** 1.3
    deep = -40 - 8 * long
    mask = (h.A < wide) & (h.Y > 51) & (h.Y < 90 - np.maximum(h.A - 7, 0)) & (h.Z > deep) & (h.Z < -18)
    h.put(mask, W)
    h.paint(mask & (h.A > wide - 2) & (h.Z < deep + 7), G)
    h.paint(mask & (h.Y > 86 - np.maximum(h.A - 7, 0)) & (h.Z < -34), G)
    h.paint(mask & (h.A < 1) & (h.Y < 66) & (h.Z < deep + 2), G2)
    h.paint(mask & (h.Y < 55) & (h.Z < deep + 2) & (h.A < 4), INK)
    for s in (1, -1):
        h.paint(mask & (np.abs(h.X - s * 9) < 1.2) & (h.Y < 67) & (h.Y > 58) & (h.Z < deep + 3), ("3fb0f0", "ff5f6f")[int(s > 0)], True)
    for i in range(30):
        t = i / 29
        w = 7 * (1 - t) ** .8 + .6 if t > .22 else 4.6 + t * 10
        y, z = 86 + 27 * t, -36 - 9 * t
        h.put(rb(h, -w, w, y - .8, y + .8, z - 2.2 * (1 - t) - .8, z + 2.2 * (1 - t) + .8), G if t > .1 else G2)
        h.paint(rb(h, -.8, .8, y - .8, y + .8, z - 4, z) & (t > .38), INK)
        h.paint(rb(h, -1.8, 1.8, y - .8, y + .8, z - 4, z) & (.3 < t < .42), INK)
    for s in (1, -1):
        for k, (ex, ey, ez, n) in enumerate(((36, 112, -10, 6), (34, 92, -6, 5), (22, 121, -14, 5))):
            a, e = np.array((s * 11, 82, -26.)), np.array((s * ex, ey, ez), float)
            for i in range(40):
                t = i / 39
                x, y, z = a + (e - a) * t
                h.put(rb(h, x - 1, x + 1, y - 1, y + 1, z - 1, z + 1), G)
                if t > .3:
                    w = n * math.sin((t - .3) / .74 * math.pi) ** .6
                    nx, ny = -(e - a)[1], (e - a)[0]
                    L = math.hypot(nx, ny)
                    c = TALE[(k * 2 + int(t > .7)) % 7] if t > .55 else W
                    for q in np.arange(-w, w + .1, 1):
                        cx, cy = x + nx / L * q, y + ny / L * q
                        h.put(rb(h, cx - .7, cx + .7, cy - .7, cy + .7, z - .8, z + .8) & (h.v == 0), c)
    for i in range(11):
        t = i / 10
        y, z = 84 - 30 * t, -18 + 8 * math.sin(t * 3)
        for s in (1, -1):
            h.put(h.chain([(s * 4, y, z - 2), (s * (13 + 3 * math.sin(i * 2)), y - 5, z + 6)], [4.2, 1.6]) < 0, TALE[i % 7])
    eyes(m, 3, 68, -42, "O", "7a4cf0", "ffe27a", brow=G2)
    j = m.part("Jaw", (-9, 44, -62), (9, 60, -26), (0, 55, -34), "Head")
    j.put(j.rbox((0, 50.4, -41), (5, 1.8, 7), 1), W2)

    def wing(w, sx):
        """feathers made of pages, each with its own writing, gold at the shoulder"""
        s = 1 if sx(1, 2)[0] > 0 else -1
        x = w.X * s
        for i in range(8):
            t = i / 7
            ax, ay, az = 12 + 30 * t, 50 + 20 * math.sin(t * 1.9), -12 + 5 * t
            L, lean = 34 - 11 * t + (i % 2) * 3, .16 + .5 * t
            dz = w.Z - az
            cx = ax + dz * lean
            y = ay - dz * .26 - (i % 2) * 1.2
            on = (dz > 0) & (dz < L) & (np.abs(x - cx) < 3.9 * np.clip((L - dz) / 6, .3, 1)) & (np.abs(w.Y - np.floor(y)) < 1.1)
            w.put(on & (w.v == 0), W if i % 2 else W2)
            w.paint(on & (np.floor(dz) % 4 == 2) & (np.abs(x - cx) < 2.8) & (dz > 7), "9aa6c4")
            w.paint(on & (dz > L - 8), TALE[i % 7])
        arm = w.chain([(s * 10, 48, -10), (s * 24, 62, -13), (s * 44, 70, -8)], [4.2, 3.6, 2.2]) < 0
        w.put(arm, G)
        w.paint(arm & (np.floor(x) % 6 == 0), G2)
    pair(m, ("WingR", "WingL"), (7, 32, -22), (66, 78, 34), (11, 48, -6), "Body", wing)
    for n, z, front in (("LegF", -13, True), ("LegB", 15, False)):
        def foot(p, q, front=front):
            for r in (p, q):
                tale(r, r.v > 0, 90 if front else -90)
            q.paint((q.Y < 9 + wave(q, 6, 3)), G if front else W2)
        limb(m, n, (8, 32, z), (8, 18, z + (0 if front else 3)), (8, 3, z + (0 if front else 1)), (6, 4.4, 3.6), W, None, 0, paw=G if front else W2, toe=2, toes=2, wide=4.6, extra=foot)
    pts = smooth([(0, 0, 0), (0, 5, 9), (0, 14, 16), (0, 27, 20), (0, 42, 19)], 20)

    def quill(p, t, dist):
        n = len(pts)
        for i in range(n * 4):
            s = i / (n * 4 - 1)
            k = min(int(s * (n - 1)), n - 2)
            f = s * (n - 1) - k
            x, y, z = np.array(pts[k]) * (1 - f) + np.array(pts[k + 1]) * f
            w = 10 * math.sin(max((s - .2) / .82, 0) * math.pi) ** .55 if s > .2 else 0
            if w > 0:
                c = TALE[int((s - .5) / .505 * 7) % 7] if s > .5 else W if i % 9 else W2
                cut = 2.4 if i % 11 == 0 else 0
                p.put(rb(p, x - w + cut, x + w - cut, y - 1, y + 1, z - 1.2, z + 1.2) & (p.v == 0), c)
        p.paint((p.v > 0) & (dist < 0), G)
    plume(m, pts, [1.9 - .7 * i / (len(pts) - 1) for i in range(len(pts))], G, (0, 42, 23), quill, square=.5, pad=11)
    return done(m)


def teapotamus():
    """a porcelain hippo that is mostly teapot: the spout grows on its nose, the tea bag hangs out behind"""
    m = model("Teapotamus")
    W, W2, B, B2, P, P2 = "fdf6f2", "e9d9dc", "4a86f0", "2f62c8", "ff8fb4", "e0608e"
    b = m.part("Body", (-32, 8, -30), (32, 84, 34), (0, 24, 2))
    r = np.hypot(b.X, b.Z - 2)
    q = np.maximum(np.maximum(b.A, np.abs(b.Z - 2)), (b.A + np.abs(b.Z - 2)) * .72)
    pot = (q / 23) ** 4 + (np.abs(b.Y - 31) / 19) ** 4 < 1
    b.put(pot, W)
    b.paint(pot & (b.Y < 19 + wave(b, 8, 3)), B)
    b.paint(pot & (np.abs(b.Y - 43) < 1.2), GOLD)
    b.paint(pot & (b.Y > 44), P)
    for y, z in ((34, 2),):
        for s in (1, -1):
            on = pot & (b.X * s > 8)
            d = np.hypot(b.Y - y, b.Z - z)
            b.paint(on & (d < 5.6) & (np.minimum(np.abs(b.Y - y), np.abs(b.Z - z)) < 2.6), P2)
            b.paint(on & (d < 2.2), GOLD)
            b.paint(on & (np.abs(b.Y - y + 7) < 1.2) & (np.abs(b.Z - z) < 5), "5fc26a")
    b.put((r < 15) & (b.Y > 47) & (b.Y < 52), GOLD)
    lid = (q / 14.4) ** 3 + (np.clip(b.Y - 51, 0, 99) / 11) ** 2 < 1
    b.put(lid & (b.Y > 50), W)
    b.paint(lid & (b.Y > 51) & (np.floor((np.arctan2(b.Z - 2, b.X) + 4) * 8 / math.pi) % 2 == 0), P)
    b.put(b.rbox((0, 65, 2), (5, 4.4, 5), 2.4), GOLD)
    h = m.part("Head", (-30, 12, -70), (30, 84, -12), (0, 30, -18), "Body")
    d = np.hypot(h.X, h.Y - 33)
    h.put((d < 24 - np.abs(h.Z + 23) * .6) & (np.abs(h.Z + 23) < 2.6), W)
    h.paint((d > 20) & (np.abs(h.Z + 23) < 2.6), GOLD)
    h.paint((d > 15) & (d < 17) & (np.abs(h.Z + 23) < 3), B)
    h.put(h.rbox((0, 41, -35), (16, 14, 12), 6), W)
    h.put(h.rbox((0, 32, -48), (19, 9.6, 11), 5), W)
    h.paint(rb(h, -20, 20, 20, 28, -62, -36), P)
    h.paint((h.Y > 47) & (h.Z > -48) & (np.floor(h.X + 62) % 6 < 2) & (h.Y > 53), B)
    for s in (1, -1):
        R = np.hypot(h.X - s * 15, h.Y - 57)
        h.put((R < 7.6) & (R > 3.6) & (np.abs(h.Z + 32) < 2.4), B)
        h.put(rb(h, *side(s, 5, 10), 18, 25, -58.6, -54), "ffffff")
    arc = smooth([(0, 38, -50), (0, 50, -54), (0, 60, -53), (0, 67, -58), (0, 71, -63)], 16)
    w = [5 - i * .1 for i in range(len(arc))]
    sp = h.chain(arc, w) < 0
    h.put(sp, W)
    h.paint(sp & (h.Y > 45) & (np.floor(h.Y / 3) % 3 == 0), B)
    h.paint(sp & (h.Y > 68), GOLD)
    eyes(m, 6, 42, -47, "O", "2f62c8", "9fd0ff", brow=P2)
    blush(h, 15, 18, 35, 38, -59, "ff9ab8")
    for n, z in (("LegF", -13), ("LegB", 16)):
        limb(m, n, (14, 18, z), (15, 11, z), (15, 3, z), (7.4, 7, 6.6), W, None, 0, paw=GOLD, toe=4, toes=3, claw=W2, wide=7.4)
    pts = smooth([(0, 0, 0), (0, 5, 9), (0, 1, 19), (0, 7, 28), (0, 12, 32)], 18)

    def bag(p, t, dist):
        p.paint((p.v > 0) & (np.floor(t * 18) % 2 == 0), P)
        x, y, z = pts[-1]
        p.put(rb(p, -8, 8, y - 2, y + 15, z - 2, z + 3), "e9c88e")
        p.cut((p.Z > z - 3) & (p.Y > y + 11) & (np.abs(p.X) > 8 - (p.Y - y - 10)) & (p.Y < y + 20))
        p.paint(rb(p, -8, 8, y - 2, y + 7, z - 3, z + 4), "b5713a")
        q = np.hypot(p.X, p.Y - y - 6)
        p.paint((q < 4.4) & (p.Z > z + 1), P2)
    plume(m, pts, [2.8] * len(pts), "ffffff", (0, 30, 25), bag, square=.3, pad=18)
    return done(m)


def beanstalker():
    """a pod on root legs; its neck climbed through a cloud and came back with a face"""
    m = model("Beanstalker")
    G, G2, G3, L, L2, Y, Y2 = "46b84a", "2f8f3c", "9be05a", "7ad84a", "4fae34", "ffd23a", "f0a62a"
    b = m.part("Body", (-26, 8, -34), (26, 62, 44), (0, 24, 0))
    t = np.clip((b.Z + 30) / 66, 0, 1)
    fat = 15 * np.sin(np.pi * np.clip(t, .04, .96)) ** .55
    up = 27 + 5 * (t - .5) ** 2 * 4
    d = np.hypot(b.X, (b.Y - up) * 1.05)
    pod = (d < fat) & (b.Z > -30) & (b.Z < 36)
    b.put(pod, G)
    b.paint(pod & (b.Y < up - 7), G2)
    b.paint(pod & (np.abs(b.A - 9) < 1), G3)
    b.cut(pod & (b.Y > up + 3) & (b.A < fat * .62) & (b.Z > -14) & (b.Z < 29))
    b.paint(pod & (b.Y > up + 1) & (b.A < fat * .8) & (b.v > 0), "d8f59a")
    for i, z in enumerate((-8, 3, 14, 24)):
        r = (6.4, 8, 8, 6.2)[i]
        b.put(b.rbox((0, 35 + (i % 2), z), (r, r, r * .74), r * .6), Y if i != 1 else "ff7ab0")
        b.paint(b.rbox((-r * .4, 38 + r * .5 + (i % 2), z - r * .3), (1.6, 2.4, 1.6), 1) < 0, "fff6c8", True)
    h = m.part("Head", (-40, 24, -64), (40, 130, 14), (0, 30, -20), "Body")
    for turn, c in ((0, G), (math.pi, G3)):
        rope = []
        for i in range(34):
            k = i / 33
            a = k * 9 + turn
            rope.append((math.cos(a) * 4, 28 + 56 * k, -22 - 12 * math.sin(k * 2.4) + math.sin(a) * 4))
        h.put(h.chain(rope, [5.4 - i * .05 for i in range(34)]) < 0, c)
    for x, y, z, r in ((-15, 61, -33, 8), (-5, 60, -46, 8.6), (8, 62, -45, 8), (16, 61, -33, 8.6), (9, 60, -22, 8), (-7, 62, -21, 8)):
        h.put(h.rbox((x, y, z), (r, r * .7, r), r * .5), "ffffff")
        h.paint((h.rbox((x, y - 5, z), (r, 2.4, r), 1) < 0) & (h.Y < 57), "cfe2ff")
    h.put(h.rbox((0, 95, -36), (16, 14, 13), 6), G)
    h.paint((h.Y > 84) & (h.Y > 101 + wave(h, 9, 3, "X")), G2)
    h.put(h.rbox((0, 89, -48), (11, 6, 6), 3), G3)
    h.put(h.rbox((0, 109, -36), (10, 3, 10), 2), Y2)
    for k in range(6):
        a = k * math.pi / 3
        x, z = math.cos(a), math.sin(a)
        h.put(h.chain([(x * 4, 109, -36 + z * 4), (x * 12, 117, -36 + z * 12), (x * 17, 113, -36 + z * 17)], [3, 4.6, 1.4]) < 0, ("ff7ab0", "ffb0d0")[k % 2])
    h.put(h.rbox((0, 113, -36), (4.6, 3.6, 4.6), 2), Y)
    for s in (1, -1):
        leaf = np.hypot((h.X * s - 25) / 13, (h.Y - 99 - (h.X * s - 25) * .25) / 7.4)
        h.put((leaf < 1) & (np.abs(h.Z + 33) < 1.8) & (h.X * s > 10), L)
        h.paint((leaf < 1) & (np.abs(h.Y - 99 - (h.X * s - 25) * .25) < 1), L2)
    eyes(m, 4, 92, -49, "O", "c05a10", "ffe27a", brow=G2)
    blush(h, 12, 15, 88, 91, -50, "ff9ac0")
    for n, z in (("LegF", -14), ("LegB", 18)):
        def root(p, q):
            for r_ in (p, q):
                r_.paint((r_.v > 0) & (np.floor(r_.Y + r_.Z * .6 + 60) % 7 < 2), G3)
        limb(m, n, (11, 22, z), (19, 15, z * 1.2), (18, 3, z * 1.35), (5, 4, 3.4), G2, None, 0, paw="a8703e", toe=5, toes=3, claw="7c4c26", wide=5.4, extra=root)
    pts = smooth([(0, 0, 0), (3, 4, 10), (-3, 2, 20), (2, 10, 29), (0, 22, 30), (0, 27, 22)], 22)

    def vine(p, t_, dist):
        p.paint((p.v > 0) & (np.floor(t_ * 16) % 4 == 0), G3)
        for i, s in ((5, 1), (10, -1), (15, 1)):
            x, y, z = pts[i]
            q = np.hypot((p.X - x - s * 8) / 8, (p.Z - z) / 4.6)
            p.put((q < 1) & (np.abs(p.Y - y - 1) < 1.4), L)
            p.paint((q < 1) & (np.abs(p.Z - z) < .9) & (np.abs(p.Y - y - 1) < 1.4), L2)
        x, y, z = pts[-1]
        egg = ((p.X - x) / 7) ** 2 + ((p.Y - y - 5) / 9) ** 2 + ((p.Z - z) / 7) ** 2 < 1
        p.put(egg, Y)
        p.paint(egg & (p.Y < y + 1), Y2)
    plume(m, pts, [4.4 - i * .1 for i in range(len(pts))], G2, (0, 28, 33), vine, square=.3, pad=16)
    return done(m)


def clockoo():
    """a cuckoo clock that got tired of calling the hours and walked out: the pendulum still swings behind it"""
    m = model("Clockoo")
    W, W2, W3, R, R2, D, L = "a8603a", "86472a", "c98050", "e2483f", "b8332e", "fff3d2", "5fb04a"
    b = m.part("Body", (-30, 8, -24), (30, 74, 32), (0, 24, 0))
    b.put(b.rbox((0, 35, 4), (19, 22, 17), 2), W)
    b.paint((np.floor(b.X + 60) % 6 == 0) & (b.v > 0), W2)
    for y, w in ((14, 23), (56, 22)):
        b.put(b.rbox((0, y, 4), (w, 2.6, 21), 1), W3)
        b.paint(rb(b, -30, 30, y + 1, y + 3, -24, 32), GOLD)
    for s in (1, -1):
        face_ = (b.X * s > 16) & (b.X * s < 21)
        d = np.hypot(b.Y - 36, b.Z - 5)
        b.put(face_ & (d < 15), GOLD)
        b.put((b.X * s > 16) & (b.X * s < 22) & (d < 12.6), D)
        a = np.arctan2(b.Z - 5, b.Y - 36)
        tick = np.abs(((a / (2 * math.pi) * 12 + 24.5) % 1) - .5) < .09
        b.paint((b.X * s > 20) & (d < 12) & (d > 8.6) & tick, INK)
        for end, wide in (((45, 5), 1.1), ((40, 11), 1.3)):
            ln = b.chain([(s * 21.4, 36, 5), (s * 21.4, end[0], end[1])], [wide, wide]) < 0
            b.put(ln & (b.X * s > 20) & (b.X * s < 23), INK)
        b.put(b.rbox((s * 22, 36, 5), (1.6, 2, 2), .6), R)
        for k in range(4):
            b.put(b.chain([(s * 19, 56, -11 + k * 9), (s * 26, 47 - (k % 2) * 7, -11 + k * 9)], [3.4, 1.6]) < 0, (L, "84cc5a")[k % 2])
    b.paint(rb(b, -12, 12, 18, 53, -16, -10) & (b.v > 0), GOLD)
    b.paint(rb(b, -10, 10, 20, 51, -16, -10) & (b.v > 0), D)
    for k in range(4):
        b.put(b.rbox((0, 46 - k * 6, -14), (1.2, 2, 1.4), .6), GOLD2)
    b.put((np.hypot(b.X, b.Y - 25) < 5.4) & (np.abs(b.Z + 14) < 2), GOLD)
    for x, z, r in ((-7, 20, 8), (8, 18, 6.4)):
        g = np.hypot(b.X - x, b.Y - 30 - x * .9)
        a = np.arctan2(b.X - x, b.Y - 30 - x * .9)
        b.put((g < r + (np.cos(a * 8) > 0) * 1.8) & (b.Z > 19) & (b.Z < 25) & (g > 2), GOLD2 if x > 0 else GOLD)
    h = m.part("Head", (-36, 46, -56), (36, 128, 22), (0, 56, -8), "Body")
    h.put(h.rbox((0, 76, -14), (21, 17, 18), 5), W)
    h.cut(h.Y > 97 - h.A * .86)
    h.paint((h.Y < 64) & (h.v > 0), W2)
    for s in (1, -1):
        d = np.hypot(h.X - s * 11, h.Y - 77)
        h.put((d < 11.4) & (h.Z < -30) & (h.Z > -35.6), GOLD)
        h.put((d < 9.6) & (h.Z < -30) & (h.Z > -36.6), D)
        a = np.arctan2(h.X - s * 11, h.Y - 77)
        h.paint((d < 9.6) & (d > 7.4) & (h.Z < -34) & (np.abs(((a / (2 * math.pi) * 8 + 16.5) % 1) - .5) < .13), INK)
    for i in range(14):
        q = 1 - i / 14
        h.put(h.rbox((0, 68 - i * .5, -36 - i), (6 * q + .6, 4.6 * q + .6, 1), .4), "ffb52e" if i < 10 else GOLD2)
    gable = 100 - h.A * .86
    roof = (h.Y > gable - 3) & (h.Y < gable + 4) & (h.Z > -38) & (h.Z < 12) & (h.A < 31)
    h.put((h.Y > 88) & (h.Y < gable) & (h.A < 20) & (h.Z > -31) & (h.Z < 4), W3)
    h.put(roof, R)
    h.paint(roof & (np.floor((h.A + 60) / 5 + np.floor(h.Z / 5 + 20) * .5) % 2 == 0), R2)
    h.paint(roof & (h.Z < -36), "ffffff")
    h.put((np.abs(h.X) < 3) & (h.Y > 99) & (h.Y < 106) & (h.Z > -40) & (h.Z < 14), GOLD)
    h.put(h.rbox((0, 92, -33), (5.4, 6, 3), 1), INK2)
    h.put(h.rbox((0, 91, -37), (3.6, 3.6, 4), 1.6), "5fa8ff")
    h.put(h.rbox((0, 90, -42), (1.4, 1.2, 2.2), .5), "ffb52e")
    for s in (1, -1):
        h.paint(h.rbox((s * 2.4, 93, -40), (1.1, 1.1, 2), 0) < 0, "0c1030", True)
    eyes(m, 6, 72, -37, "O", "9a3a12", "ffd27a", brow=W2)
    for n, z in (("LegF", -9), ("LegB", 18)):
        limb(m, n, (14, 18, z), (17, 11, z - 2), (16, 3, z - 1), (6, 4.6, 4), W3, None, 0, paw=GOLD, toe=4, toes=3, claw=W2, wide=6)
    pts = smooth([(0, 0, 0), (0, -3, 10), (0, 2, 20), (0, 12, 27), (0, 24, 29)], 18)

    def swing(p, t_, dist):
        p.v[:] = 0
        for i in range(len(pts) - 1):
            a, c = np.array(pts[i]), np.array(pts[i + 1])
            for k in range(4):
                x, y, z = a + (c - a) * k / 4
                wide = 2.8 if i % 2 else 1.5
                p.put(rb(p, -wide, wide, y - 1.4, y + 1.4, z - 1.4, z + 1.4), GOLD if i % 2 else GOLD2)
        x, y, z = pts[-1]
        d = np.hypot(p.X, p.Y - y - 9)
        p.put((d < 12) & (np.abs(p.Z - z) < 3), GOLD2)
        p.put((d < 10) & (np.abs(p.Z - z) < 4), GOLD)
        star(p, 0, y + 9, 8, np.abs(p.Z - z) < 5, "fff3b0")
    plume(m, pts, [2] * len(pts), GOLD, (0, 24, 23), swing, square=.5, pad=16)
    return done(m)


ALL = dict(Chapterjaw=chapterjaw, Blotopus=blotopus, Snipbeak=snipbeak, CastleSnail=castlesnail,
           Teapotamus=teapotamus, Beanstalker=beanstalker, Clockoo=clockoo,
           MoonJester=moonjester, LampMoth=lampmoth, Oddle=oddle, Unwritten=unwritten)
