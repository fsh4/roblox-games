"""Crystal Rift animals, made with the dense kit: x right, y up, z back, half size bricks"""
import math

import numpy as np

from critter import blush, pair, rb, rb2, side
from dense import blend, cluster, done, ears, eyes, gem, limb, model, plume, smooth, swell, teeth, wave
from vox import hash3, mix, mul


def muzzle(h, y, z, half, high, long, colour, nose, dark="2a1526", smile=True):
    """snout block with a raised bridge, wet nose and a smile line"""
    h.put(rb(h, -half, half, y, y + high, z - long, z + 3, 2.6), colour)
    n = max(round(half * .42), 2)
    h.put(rb(h, -n, n, y + high - 3, y + high + 1, z - long - 2, z - long + 2, 1.1), nose)
    h.paint(rb(h, -n + 1, -n + 2, y + high - 1, y + high, z - long - 3, z - long + 1), "ffffff", True)
    if smile:
        h.paint(rb(h, -1, 1, y + 1, y + high - 3, z - long - 1, z - long + 1), dark, True)


def prism_fox():
    m = model("PrismFox")
    M, M2, M3, W, W2, K, N = "ff5f9e", "e23f86", "b42a70", "fff3fa", "f3d6ea", "3a1540", "2a1026"
    C = ("a8fbff", "4fe0f5", "22a9dc", "7cf0ff", "2f7fd0", "e6ffff")
    BANDS = ("ff5f9e", "ff8f5a", "ffd257", "7ff0a0", "4fe0f5", "8f8bff", "fff3fa")
    b = m.part("Body", (-20, 12, -28), (20, 62, 30), (0, 28, 0))
    d = blend(b, 3, b.rbox((0, 34, -10), (10.5, 12, 11), 4), b.rbox((0, 33, 12), (10, 10.5, 11), 4), b.rbox((0, 33, 2), (8.5, 9.5, 12), 3))
    b.put(d, M)
    b.paint((b.Y < 27 + wave(b, 6, 2, "Z")) | (b.Y < 30) & (b.A < 6), W)
    for k, (y, r, z) in enumerate(((44, 12, -15), (40, 10.6, -19), (35, 8.6, -21), (30, 6, -20))):
        b.put(b.rbox((0, y - 3, z), (r, 4.5, 6), 2.4) < 0, W if k % 2 == 0 else W2)
        b.cut(rb2(b, r - 2, r + 1, y - 9, y - 5, z - 8, z + 8))
        for x in range(0, int(r), 4):
            b.put(rb2(b, x, x + 2, y - 10, y - 6, z - 6.5, z - 3), W if k % 2 == 0 else W2)
    b.paint((b.Y > 40) & (np.floor(b.Z + b.A * .7 + 60) % 9 < 3) & (b.Z > -6), M2)
    b.paint(rb2(b, 8, 14, 32, 42, 6, 18) & ((np.floor(b.Y + b.Z) % 7) < 2), M3)
    for z, r, L in ((-4, 2.4, 9), (4, 2.9, 12), (12, 2.3, 9)):
        gem(b, (0, 41, z), (0, 43 + L, z + 4), r, C)
    h = m.part("Head", (-24, 36, -64), (24, 84, -8), (0, 46, -16), "Body")
    h.put(h.rbox((0, 56, -27.4), (15.5, 13.5, 12.7), 5.5), M)
    h.put(h.rbox2((13, 49, -27), (5, 6, 7), 2.6), W)
    for k in range(3):
        h.put(rb2(h, 15, 19 - k, 44 + k * 4 - 2, 48 + k * 4 - 2, -31 + k, -22 + k), W if k % 2 else W2)
    h.paint((h.Y < 53 - np.floor(h.A * .35) + 3) & (h.Z < -25), W)
    h.paint((h.A > 12) & (h.Y < 57) & (h.Z < -22), W)
    h.put(rb2(h, 2, 11, 66, 69, -41, -34, .8), M2)
    muzzle(h, 45, -39, 5.5, 7, 9, W, N)
    h.put(rb(h, -3, 3, 51, 54, -45, -38, 1.2), W)
    h.paint(rb(h, -2, 2, 62, 71, -41, -24), "ffffff")
    gem(h, (0, 64, -38), (0, 74, -42), 3.2, C)
    for k in range(5):
        h.put(rb(h, -6 + k, 6 - k, 64 - k * 5, 69 - k * 5, -17 + k * .6, -11.5 + k), M2 if k % 2 else M)
        h.put(rb2(h, 7, 12 - k, 62 - k * 5, 67 - k * 5, -17, -13), M if k % 2 else M2)
    for k in range(3):
        h.put(rb(h, -4 + k * 3, -1 + k * 3, 68, 73 + (k % 2) * 3, -34 + k * 3, -28 + k * 3), M2 if k % 2 else M)
    h.paint(rb2(h, 14, 17, 58, 60, -34, -22) | rb2(h, 14, 17, 62, 64, -32, -24), M3)
    blush(h, 10, 14, 50, 52, -40, "ff9ac0")
    eyes(m, 2, 54, -40, "H", "1c6fd0", "7ff4ff", brow=M3)
    j = m.part("Jaw", (-9, 38, -52), (9, 50, -28), (0, 46, -34), "Head")
    j.put(j.rbox((0, 43.5, -39), (5.5, 2.6, 9.4), 1.6), W)
    j.paint(rb(j, -4, 4, 45, 47, -48, -30), "c83a62", True)
    j.put(rb(j, -2, 2, 46, 47, -46, -34), "ff7f9c", True)
    teeth(h, (3,), 43, 46, -49, -47)
    ears(m, (9, 66, -25), (15, 88, -22), 6.5, 6, M, "ffb3d4", rows=lambda t: 1 - max(t - .25, 0) / .82, top="4fe0f5", top_from=.72, lean=-2)

    def cuff(p, q):
        q.paint((q.Y > 11) & (q.Y < 12.1 + wave(q, 6, 1)) & (q.Y < 13), "7cf0ff")
    limb(m, "LegF", (6, 27, -13), (6, 15, -12), (6, 3, -13), (5.2, 3.9, 3.4), M, K, 10, toe=3, toes=3, claw="ffe1f0", extra=cuff)
    limb(m, "LegB", (6.5, 27, 13), (7, 15, 10), (7, 3, 15), (6.4, 4.4, 3.5), M, K, 10, toe=4, toes=3, claw="ffe1f0", extra=cuff)
    pts = smooth([(0, 0, 0), (0, 4, 12), (0, 15, 24), (0, 31, 27), (0, 46, 21), (0, 55, 26)], 24)

    def bands(p, t, dist):
        k = np.clip(np.floor(t * 7), 0, 6).astype(int)
        lut = np.array([int(c, 16) + 1 for c in BANDS])
        p.paint(p.v > 0, lut[k])
        p.tint((p.v > 0) & (t * 7 % 1 > .72), .86)
        p.tint((p.v > 0) & (t * 7 % 1 < .22), 1.08)
    plume(m, pts, swell(len(pts), 3.4, 11, .8, .6), M, (0, 38, 21), bands, square=.45, tiers=7, step=2)
    return done(m)


def quartz_hare():
    m = model("QuartzHare")
    W, W2, L, P, K, V = "f6f0ff", "ded2f7", "b9a6f0", "ff9ec4", "2a1838", "8f7be0"
    C = ("ffe3f4", "ffb0dc", "f07fc4", "ffd0ec", "c95fb0", "fff6fd")
    b = m.part("Body", (-20, 2, -24), (20, 50, 28), (0, 18, 2))
    b.put(blend(b, 3, b.rbox((0, 21, 6), (13, 11.5, 12.5), 6), b.rbox((0, 26, -6), (10.5, 11, 9), 4)), W)
    b.paint((b.Y > 25 + wave(b, 8, 3, "Z")) & (b.Z > -6), L)
    b.paint((b.Y > 30) & (np.floor(b.Z + b.A + 40) % 8 < 2) & (b.Z > -4), V)
    for k, (y, r, z) in enumerate(((36, 11, -9), (32, 9.6, -13), (27.5, 7.4, -15), (23, 5, -14))):
        b.put(b.rbox((0, y, z), (r, 3.6, 5), 2) < 0, W if k % 2 == 0 else W2)
        for x in range(0, int(r), 4):
            b.put(rb2(b, x, x + 2, y - 6, y - 2, z - 5.2, z - 2), W if k % 2 == 0 else W2)
    cluster(b, (0, 29, 7), (((0, 13, 3), 2.8), ((-6, 9, 1), 2.1), ((6, 8, 5), 2.1), ((1, 8, 10), 2)), C)
    h = m.part("Head", (-24, 28, -46), (24, 78, 8), (0, 36, -10), "Body")
    h.put(h.rbox((0, 48, -13.6), (15.5, 13, 12.5), 6), W)
    h.paint((h.Y > 54 + wave(h, 8, 3, "X")) | (h.Z > -9) & (h.Y > 46), L)
    h.paint(rb(h, -2, 2, 52, 62, -28, -10), W)
    for k in range(3):
        h.put(rb2(h, 14, 19 - k, 37 + k * 4, 41 + k * 4, -18 + k, -9 + k), W2 if k % 2 else W)
    for k in range(4):
        h.put(rb(h, -7 + k, 7 - k, 54 - k * 5, 59 - k * 5, -3 + k * .5, 2.4 + k), V if k % 2 else L)
    h.put(h.rbox2((4, 41, -27), (4.6, 4.2, 5), 2.2), W)
    h.put(rb(h, -3, 3, 43, 46, -33, -28, 1), P)
    h.paint(rb(h, -2, -1, 45, 46, -34, -30), "ffffff", True)
    h.paint(rb(h, -1, 1, 38, 43, -34, -31), K, True)
    h.put(rb2(h, 0, 3, 33, 39, -31.5, -29), "fffdf2", True)
    h.paint(rb(h, -1, 0, 33, 39, -32, -30), "cfc4e0", True)
    for y, L_ in ((42, 5), (40, 6)):
        h.put(rb2(h, 8, 8 + L_, y, y + 1, -28, -27), "ffffff", True)
    blush(h, 11, 15, 42, 44, -27)
    eyes(m, 2, 45, -27, "O", "9a3fd0", "ffb0f0", brow=V)
    j = m.part("Jaw", (-8, 30, -36), (8, 41, -14), (0, 37, -20), "Head")
    j.put(j.rbox((0, 35.4, -23), (4.6, 2.4, 6.6), 1.6), W2)
    j.paint(rb(j, -3, 3, 36, 39, -34, -18), "c83a62", True)
    ears(m, (7, 58, -12), (12, 104, -6), 6, 5, W, P, rows=lambda t: .72 + .5 * math.sin(min(t * 1.25, 1) * math.pi) if t < .8 else max(1.15 - (t - .8) * 5, .2), top="ff9edb", top_from=.8, lean=3)
    limb(m, "LegF", (6, 18, -9), (6, 11, -11), (6, 3, -10), (3.8, 3.4, 3), W, L, 7, paw=W, toe=2, toes=3, claw=None)
    limb(m, "LegB", (10, 20, 10), (11, 13, 2), (11, 3, 10), (7.5, 5, 3.6), L, W, 9, paw=W, toe=9, toes=3, wide=5)

    def puff(p, t, dist):
        p.tint((p.v > 0) & ((np.floor(p.X / 3) + np.floor(p.Y / 3) + np.floor(p.Z / 3)) % 2 == 0), .93)
        cluster(p, (0, 3, 7), (((0, 9, 8), 2.4), ((-6, 5, 6), 1.8), ((6, 5, 6), 1.8), ((0, -2, 11), 1.8)), C)
    plume(m, [(0, 0, 0), (0, 2, 4), (0, 3, 8)], [5, 7.6, 6], W, (0, 22, 17), puff, square=.3, pad=9)
    return done(m)


def gem_gecko():
    m = model("GemGecko")
    T, T2, T3, Y, K, O = "2fd6b0", "17ab94", "0d7f78", "f4f7a8", "123038", "ff8a4a"
    C = ("ffd0f2", "ff7fd0", "e0409c", "ffa6e0", "b02a80", "fff0fa")
    b = m.part("Body", (-18, 0, -26), (18, 40, 30), (0, 14, 0))
    b.put(blend(b, 3, b.rbox((0, 15, -8), (10.5, 8, 12), 4), b.rbox((0, 14, 12), (9, 7, 13), 4)), T)
    b.paint((b.Y < 12 + wave(b, 6, 2, "Z")), Y)
    b.paint((b.Y < 12) & (np.floor(b.Z + 60) % 5 == 0), "d6dc7a")
    b.paint((b.Y > 17) & (np.floor(b.Z + b.A * .8 + 60) % 10 < 3), T2)
    b.paint(rb2(b, 6, 14, 15, 19, -20, 26) & (np.floor(b.Z + 60) % 7 < 3), O)
    for z, r, H in ((-14, 2.2, 7), (-6, 3, 11), (3, 3.2, 12), (12, 2.7, 10), (20, 2, 7)):
        gem(b, (0, 20, z), (0, 21 + H, z + 5), r, C)
        gem(b, (5, 20, z + 3), (8, 20 + H * .55, z + 6), r * .6, C)
        gem(b, (-5, 20, z + 3), (-8, 20 + H * .55, z + 6), r * .6, C)
    h = m.part("Head", (-26, 8, -62), (26, 56, -12), (0, 19, -18), "Body")
    h.put(rb(h, -8, 8, 13, 25, -26, -13, 3), T)
    h.put(h.rbox((0, 25, -36), (18, 7.5, 14.5), 4.5), T)
    h.put(h.rbox((0, 23, -47), (13, 5.5, 7), 3.2), T)
    h.put(h.rbox2((9, 34, -36.5), (7.6, 9.4, 9.5), 4), T)
    h.paint((h.Y < 21) | rb2(h, 0, 13, 17, 23, -56, -48), Y)
    h.paint(rb2(h, 0, 19, 20, 21, -56, -30), K, True)
    h.paint(rb2(h, 1, 3, 26, 28, -56, -52), K, True)
    h.paint((h.Y > 30) & (h.Z > -40) & (np.floor(h.Z + 60) % 6 < 2), T2)
    h.paint(rb2(h, 13, 20, 23, 28, -44, -26) & (np.floor(h.Z + 60) % 6 < 3), O)
    for x in (4, 7, 10):
        h.put(rb2(h, x, x + 1.6, 18, 20, -53.6 + x * .1, -52), "fffdf2", True)
    gem(h, (0, 31, -30), (0, 40, -25), 2.6, C)
    gem(h, (0, 31, -37), (0, 37, -34), 1.8, C)
    blush(h, 13, 17, 24, 26, -51, "ff9ac0")
    eyes(m, 4, 29, -46, "O", "e0701c", "ffe066", brow=T3)
    j = m.part("Jaw", (-20, 9, -58), (20, 24, -22), (0, 18, -28), "Head")
    j.put(j.rbox((0, 15.6, -37), (15.5, 2.9, 13.5), 2.4), Y)
    j.paint(rb(j, -13, 13, 17, 20, -50, -26), "b8325c", True)
    j.put(rb(j, -3, 3, 18, 19.5, -53, -30), "ff7f9c", True)
    j.put(rb(j, -3, 3, 13, 19, -54.5, -52.6), "ff7f9c", True)
    j.paint(rb(j, -1, 0, 13, 19, -56, -52), "e0567c", True)

    def splay(name, z, out, way):
        p = m.part(name, (4, 0, z - 9), (24, 24, z + 9), (9, 14, z), "Body")
        p.put(p.chain([(6, 14, z), (14, 13, z + way)], [5, 4]) < 0, T)
        p.paint(p.Y > 15, T2)
        q = m.part(name.replace("Leg", "Shin"), (8, -1, z - 18), (30, 20, z + 12), (14, 12, z + way), name)
        q.put(q.chain([(14, 12, z + way), (17, 3, z)], [4, 3]) < 0, T)
        q.paint(q.Y < 7, T3)
        for a in (-.75, -.25, .25, .75):
            x, zz = 17 + 8 * math.sin(a), z - 8 * math.cos(a)
            q.put((q.cap((17, 1.6, z), (x, 1.2, zz), 1.6, 1.3) < 0) & (q.Y > 0), T3)
            q.put(rb(q, round(x) - 2, round(x) + 2, 0, 2, round(zz) - 2, round(zz) + 2), Y)
    splay("LegF", -10, 1, 2)
    splay("LegB", 16, 1, -2)
    pts = smooth([(0, 0, 0), (0, 0, 14), (3, 2, 28), (9, 6, 38), (9, 13, 43), (2, 17, 41), (0, 14, 36)], 24)

    def ring(p, t, dist):
        p.paint(np.floor(t * 11) % 2 == 1, T2)
        p.paint(np.floor(t * 11) % 4 == 2, O)
        p.paint((p.Y < -1) & (t < .5), Y)
        for k in range(1, 5):
            x, y, z = pts[k * 4]
            gem(p, (x, y + 3, z), (x, y + 10 - k, z + 3), 2.3 - k * .3, C)
    plume(m, pts, [7 - 5.2 * (i / (len(pts) - 1)) for i in range(len(pts))], T, (0, 14, 22), ring, square=.4, pad=9)
    return done(m)


def glow_ram():
    m = model("GlowRam")
    N, N2, N3, F, F2, K, G = "e9e2ff", "cfc3fb", "a392e6", "4a3a86", "372a68", "1d1440", "ffd45a"
    C = ("c8fff4", "6ff7e0", "22cfc0", "a0ffee", "1796a8", "efffff")

    def wool(p, c, r, seed, step=6.4):
        """fleece: rows of round curls over an ellipsoid"""
        n = 0
        for a in range(-2, 3):
            lat = a * .55
            count = max(int(9 * math.cos(lat)), 4)
            for k in range(count):
                th = 2 * math.pi * (k + (a % 2) * .5) / count
                q = (c[0] + r[0] * math.cos(lat) * math.sin(th), c[1] + r[1] * math.sin(lat), c[2] + r[2] * math.cos(lat) * math.cos(th))
                tone_ = (N, N2, N)[(k + a + seed) % 3]
                d = p.rbox(tuple(np.round(q)), (4.6, 4.2, 4.6), 2.6)
                p.put(d, tone_)
                p.paint((d < 0) & (d > -1.3) & (p.Y < round(q[1]) - 2), N3)
                n += 1
        p.put(p.ell(c, (r[0] + 1, r[1] + 1, r[2] + 1)), N2)
    b = m.part("Body", (-26, 8, -32), (26, 66, 34), (0, 24, 0))
    wool(b, (0, 35, 0), (13, 12, 17), 0)
    for x, y, z, L, r in ((0, 48, -8, 10, 2.6), (6, 47, 0, 8, 2.1), (-6, 47, 2, 9, 2.2), (0, 47, 10, 9, 2.4), (13, 42, -4, 7, 1.9), (-13, 42, -2, 7, 1.9), (13, 41, 10, 7, 1.8), (-13, 41, 11, 7, 1.8)):
        gem(b, (x * .8, y - 5, z), (x * 1.5, y + L, z + 2), r, C)
    h = m.part("Head", (-32, 30, -64), (32, 78, -8), (0, 42, -17), "Body")
    h.put(h.rbox((0, 53, -30.6), (11, 12, 13.5), 4.5), F)
    h.put(h.rbox((0, 45.5, -45), (6.6, 5.6, 8), 2.6), F)
    h.paint(rb(h, -2, 2, 48, 70, -60, -30), "8f7be0")
    h.paint((h.Y < 44) & (h.Z < -36), F2)
    h.put(rb(h, -3, 3, 47, 51, -54.5, -50, 1), K)
    h.paint(rb(h, -2, -1, 49, 50, -56, -52), "ffffff", True)
    h.paint(rb(h, -1, 1, 42, 47, -54, -50), K, True)
    h.paint(rb2(h, 1, 5, 42, 43, -55, -46), K, True)
    for x, y, z in ((0, 67, -38), (-6, 66, -34), (6, 66, -34), (0, 69, -30), (0, 68, -24), (-8, 63, -23), (8, 63, -23), (0, 64, -18), (-9, 55, -19), (9, 55, -19), (0, 56, -16), (-5, 48, -17), (5, 48, -17)):
        d = h.rbox((x, y, z), (4.6, 4.2, 4.6), 2.6)
        h.put(d, N if (x + y) % 2 else N2)
        h.paint((d < 0) & (d > -1.2) & (h.Y < y - 2), N3)
    for s in (1, -1):
        pts, rad = [], []
        for k in range(30):
            t = k / 29
            a = -.35 - t * 5.7
            R = 13.5 * (1 - t * .52)
            pts.append((s * (9 + 12 * min(t * 2.2, 1) + 4 * t), 55 + R * math.cos(a), -30 - R * math.sin(a) * 1.0))
            rad.append(5 * (1 - t * .66))
        P = np.array(pts)
        best, at = np.full(h.v.shape, 1e9), np.zeros(h.v.shape)
        for i in range(29):
            d = h.cap(P[i], P[i + 1], rad[i], rad[i + 1]) + (1.1 if i * 15 // 29 % 3 == 2 else 0)
            w = d < best
            best, at = np.where(w, d, best), np.where(w, i / 29, at)
        k = np.floor(at * 15) % 3
        h.put(best < 0, np.where(k == 0, int("22cfc0", 16) + 1, np.where(k == 1, int("7ff5e2", 16) + 1, int("139aa0", 16) + 1)).astype(np.int32))
    eyes(m, 2, 52, -44, "Z", "12b8a8", "b8fff4", brow=N2, lash=F2)
    j = m.part("Jaw", (-9, 28, -56), (9, 45, -30), (0, 42, -36), "Head")
    j.put(j.rbox((0, 38.6, -43), (5, 2.7, 7.4), 2), F2)
    j.paint(rb(j, -4, 4, 40, 43, -52, -34), "a83058", True)
    j.put(rb(j, -3, 3, 31, 38, -46, -41, 1), N)
    j.put(rb(j, -2, 2, 29, 33, -45, -42), N2)
    pair(m, ("EarR", "EarL"), (9, 44, -33), (28, 57, -20), (11, 47, -26), "Head", lambda q, sx: (
        q.put(rb(q, *sx(11, 22), 45, 49, -29, -23, 1.4), F2), q.paint(rb(q, *sx(12, 21), 45, 48, -31, -28), "ff9ac4")))
    for n, z in (("LegF", -11), ("LegB", 12)):
        def hoof(p, q, z=z):
            q.paint(q.Y < 5, K)
            q.cut(rb(q, 6, 8, -1, 3, z - 9, z - 3))
            q.paint((q.Y > 5) & (q.Y < 7), G)
        limb(m, n, (7, 25, z), (7, 14, z), (7, 3, z), (5, 3.6, 3.2), F, None, 0, paw=K, toe=1, toes=1, wide=4.4, extra=hoof)

    def tuft(p, t, dist):
        p.tint((p.v > 0) & ((np.floor(p.X / 3) + np.floor(p.Y / 3)) % 2 == 0), .9)
        gem(p, (0, 4, 7), (0, 11, 13), 2.2, C)
    plume(m, [(0, 0, 0), (0, 3, 5), (0, 4, 9)], [4.4, 6, 4.4], N, (0, 38, 20), tuft, square=.3, pad=8)
    return done(m)


def opal(p, m_, seed=0):
    """opal cells: small patches of shifting colour with a pale rim"""
    lut = np.array([int(c, 16) + 1 for c in ("7ff0e8", "ff9adf", "9a8bff", "ffe08a", "6fb8ff", "b8ffb0")])
    k = (np.floor(p.X / 2 + p.Y / 3 + seed) + np.floor(p.Z / 2 - p.Y / 2)).astype(int) % 6
    p.paint(m_, lut[k].astype(np.int32), True)


def opal_panther():
    m = model("OpalPanther")
    B, B2, B3, W, K, G = "3a3560", "2b2750", "1d1a3a", "cfc6f0", "100d20", "ffd45a"
    C = ("f2fffb", "a8f5ec", "ff9adf", "c9b8ff", "6fb8ff", "ffe08a")
    b = m.part("Body", (-20, 10, -32), (20, 60, 34), (0, 28, 0))
    b.put(blend(b, 3, b.rbox((0, 35, -13), (11, 12, 11), 4.5), b.rbox((0, 34, 14), (10.5, 11, 11), 4.5), b.rbox((0, 35, 2), (9, 9, 14), 3.5)), B)
    b.paint(b.Y < 28, B2)

    def rosette(p, spots):
        for x, y, z, r in spots:
            d = np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2 + (p.Z - z) ** 2)
            opal(p, (d < r) & (p.v > 0), x)
            p.paint((d < r) & (d > r - 1.1), B3)
    rosette(b, [(s * 10, y, z, r) for s in (1, -1) for y, z, r in ((40, -14, 4.2), (33, -6, 3.4), (41, -3, 3.6), (34, 5, 3.6), (42, 8, 3.8), (36, 16, 4.4), (28, 11, 2.8), (43, 19, 3.2))])
    b.put(rb(b, -10, 10, 38, 43, -26, -10, 2), G)
    gem(b, (0, 41, -24), (0, 32, -27), 3.2, C)
    for z, r, L in ((-14, 2.8, 11), (-7, 2.4, 9), (0, 2, 7)):
        gem(b, (0, 44, z), (0, 45 + L, z + 5), r, C)
    h = m.part("Head", (-24, 34, -66), (24, 82, -8), (0, 46, -17), "Body")
    h.put(h.rbox((0, 56, -29.6), (15.5, 13, 12.5), 5), B)
    h.put(h.rbox2((14, 49, -30), (3.8, 5, 7), 2.4), B2)
    h.put(rb2(h, 2, 12, 65, 68, -44, -36, .8), B2)
    h.put(h.rbox2((4, 48, -44), (4.4, 4.4, 6.6), 2.2), W)
    h.put(rb(h, -3, 3, 51, 55, -50, -42, 1), W)
    h.put(rb(h, -3, 3, 51, 54, -52, -48, 1), "ff7fb8")
    h.paint(rb(h, -2, -1, 53, 54, -53, -49), "ffffff", True)
    h.paint(rb(h, -1, 1, 45, 51, -52, -48), K, True)
    h.paint(rb2(h, 3, 4, 47, 48, -52, -48) | rb2(h, 6, 7, 47, 48, -52, -48) | rb2(h, 5, 6, 49, 50, -52, -48), B3, True)
    teeth(h, (4,), 39, 45, -48, -46)
    h.put(rb2(h, 4, 5, 38, 39, -48, -47), "e6dcc4", True)
    rosette(h, [(s * 15, y, z, r) for s in (1, -1) for y, z, r in ((60, -30, 3.2), (54, -22, 3), (63, -21, 2.8))])
    opal(h, rb(h, -2, 2, 64, 71, -44, -28))
    for k in range(4):
        h.put(rb(h, -8 + k, 8 - k, 62 - k * 5, 67 - k * 5, -19 + k * .6, -14 + k), B2 if k % 2 else B)
    blush(h, 11, 15, 49, 51, -42, "c07fe0")
    eyes(m, 2, 54, -42, "C", "3fbf4a", "eaff7a", brow=K)
    j = m.part("Jaw", (-9, 36, -56), (9, 50, -30), (0, 46, -36), "Head")
    j.put(j.rbox((0, 42, -42.5), (5.4, 2.7, 6.8), 1.6), W)
    j.paint(rb(j, -4, 4, 43.4, 47, -52, -34), "b8325c", True)
    j.put(rb(j, -2, 2, 44, 45.6, -48, -38), "ff7f9c", True)
    ears(m, (10, 65, -29), (13, 79, -27), 6, 6, B, "e88fc8", rows=lambda t: 1 if t < .45 else 1 - (t - .45) * 1.3)

    def arm(p, q):
        opal(p, (np.abs(p.Y - 23) < 1.6) & (p.X > 8))
        q.paint((q.Y > 9) & (q.Y < 11), G)
    limb(m, "LegF", (7, 28, -14), (7, 16, -13), (7, 3, -14), (5.8, 4.6, 4.2), B, B2, 9, paw=B2, toe=3, toes=3, claw="fff0c8", extra=arm)
    limb(m, "LegB", (7, 28, 15), (7.5, 16, 12), (7.5, 3, 17), (7, 4.8, 4), B, B2, 9, paw=B2, toe=4, toes=3, claw="fff0c8", extra=arm)
    pts = smooth([(0, 0, 0), (0, -3, 12), (0, 2, 26), (0, 16, 34), (0, 30, 32), (0, 38, 38)], 24)

    def tip(p, t, dist):
        for k in (.2, .38, .56, .74):
            opal(p, np.abs(t - k) < .035)
        x, y, z = pts[-1]
        cluster(p, (x, y - 2, z - 1), (((0, 13, 5), 3), ((0, 7, 10), 2.4), ((5, 7, 3), 2), ((-5, 7, 3), 2)), C)
    plume(m, pts, [3.8] * (len(pts) - 1) + [3], B, (0, 38, 24), tip, square=.45, pad=15)
    return done(m)


def aurora_ray():
    m = model("AuroraRay")
    B, B2, B3, W, W2, K = "2c4a9e", "223a80", "182a5e", "eafcff", "bfe4f2", "0d1734"
    A = ("2c4a9e", "2f7fc4", "22c9b4", "7cf59a", "d6ff8a", "c78bff", "ff8fe0")
    C = ("eaffff", "9ffbe8", "3fdcc8", "c8fff0", "8f8bff", "ffffff")
    lut = np.array([int(c, 16) + 1 for c in A])
    b = m.part("Body", (-20, 6, -26), (20, 44, 40), (0, 22, 0))
    b.put(blend(b, 3, b.rbox((0, 23, 0), (14, 6.5, 17), 5), b.rbox((0, 23, 18), (8, 5, 13), 4)), B)
    b.paint(b.Y < 21, W)
    b.paint((b.Y < 21) & rb2(b, 5, 10, 0, 40, -10, 8) & (np.floor(b.Z + 40) % 4 == 0), W2)
    b.paint((b.Y > 25) & (np.abs(b.A - 7 + b.Z * .12) < 1.2), "22c9b4")
    b.paint((b.Y > 25) & (np.abs(b.A - 4 + b.Z * .1) < .9), "7cf59a")
    for z, r, L in ((-8, 2.4, 6), (0, 3, 9), (8, 2.6, 8), (16, 2.1, 6)):
        gem(b, (0, 27, z), (0, 29 + L, z + 6), r, C)
    h = m.part("Head", (-24, 6, -58), (24, 46, -8), (0, 22, -14), "Body")
    h.put(h.rbox((0, 25, -26), (15.5, 11, 13), 5), B)
    h.paint(h.Y < 21 + wave(h, 8, 2, "X"), W)
    h.paint((h.Y > 33) & (np.abs(h.A - 6) < 1.3), "22c9b4")
    h.paint((h.Y > 33) & (h.A < 2), "7cf59a")
    for s in (1, -1):
        for k in range(9):
            t = k / 8
            y, z, x = 19 + 1.5 * math.sin(t * 3), -34 - 14 * t, s * (13 + 2 * math.sin(t * 2.6) - 3 * t)
            h.put(h.rbox((x, y, z), (2.4 - .8 * t, 4.4 - 2 * t, 1.6), 1), B if k % 2 else B2)
        h.put(h.rbox((s * 10.4, 20, -49), (1.6, 2.4, 1.6), .9), "c78bff")
    h.paint(rb2(h, 0, 8, 18, 19, -41, -36), K, True)
    h.paint(rb2(h, 8, 9, 19, 20, -41, -34), K, True)
    h.paint(rb2(h, 1, 2, 23, 24, -41, -36), K, True)
    h.put(rb2(h, 5, 7, 16, 18, -39.6, -37), "ffffff", True)
    blush(h, 11, 14, 21, 23, -39, "ff9ad0")
    gem(h, (0, 34, -30), (0, 44, -26), 2.8, C)
    eyes(m, 2, 24, -39, "H", "1f8f9e", "9fffe0", brow=B3)
    j = m.part("Jaw", (-12, 6, -46), (12, 22, -12), (0, 18, -18), "Head")
    j.put(j.rbox((0, 14.4, -28), (9.5, 2.4, 10.4), 2), W)
    j.paint(rb(j, -7, 7, 15.4, 18, -42, -16), "b8325c", True)
    j.put(rb(j, -3, 3, 16, 17.6, -36, -22), "ff7f9c", True)

    def wing(w, sx):
        s = 1 if sx(1, 2)[0] > 0 else -1
        x = w.X * s
        t = np.clip((x - 11) / 40, 0, 1)
        front = -14 + 15 * t ** 1.4
        back = 16 - 10 * t ** .7 + 3.2 * np.sin(np.floor(x / 4) * 1.7) * (t > .15)
        top = np.floor(24 + 9 * np.sin(t * 2.5) - 2 * t)
        thick = np.where(t < .35, 3, 2)
        on = (x > 10) & (x < 51) & (w.Z > front) & (w.Z < back) & (w.Y < top) & (w.Y > top - thick)
        edge = np.clip((w.Z - front) / np.maximum(back - front, 1), 0, 1)
        k = np.clip(np.floor(edge * 4.2 + t * 3.4 + .35 * np.sin(np.floor(x / 3) * 1.1)), 0, 6).astype(int)
        w.put(on, lut[k].astype(np.int32))
        w.paint(on & (w.Y < top - thick + 1), W)
        w.paint(on & (edge < .1), B3)
        w.paint(on & (np.floor(x) % 9 == 0) & (edge > .3), "eaffff")
        tipx = 48
        gem(w, (s * tipx, 24, 0), (s * (tipx + 8), 27, 8), 2, C)
    pair(m, ("WingR", "WingL"), (9, 12, -22), (60, 42, 30), (12, 23, 0), "Body", wing)
    pts = smooth([(0, 0, 0), (0, 2, 14), (0, 0, 28), (0, 4, 42), (0, 11, 54)], 20)

    def ribbon(p, t, dist):
        p.paint(p.v > 0, lut[np.clip(np.floor(t * 7), 0, 6).astype(int)].astype(np.int32))
        x, y, z = pts[-1]
        cluster(p, (x, y - 1, z - 2), (((0, 8, 8), 3), ((0, 1, 12), 2.4), ((6, 4, 6), 2), ((-6, 4, 6), 2)), C)
        for q in (8, 13):
            x, y, z = pts[q]
            p.put(rb2(p, 0, 7, y, y + 1, z - 3, z + 3), A[4 if q == 8 else 5])
    plume(m, pts, [4 - 2.4 * (i / (len(pts) - 1)) for i in range(len(pts))], B, (0, 23, 28), ribbon, square=.45, pad=13)
    return done(m)


def amber_raptor():
    m = model("AmberRaptor", .24)
    P, P2, P3, O, O2, BN, BN2, K = "5b2f6e", "472256", "2f1540", "ff8a2a", "d9601a", "fff0cf", "dcc39a", "1c0c22"
    C = ("fff3b0", "ffc83a", "f08a12", "ffdc6a", "c05f0a", "fffbe0")
    b = m.part("Body", (-18, 14, -34), (18, 70, 28), (0, 34, 4))
    b.put(blend(b, 4, b.rbox((0, 40, 6), (9.5, 11, 12), 4.5), b.rbox((0, 41, -9), (9.5, 11.5, 11), 4.5), b.rbox((0, 50, -19), (6.5, 9, 7), 3), b.rbox((0, 58, -21), (6, 8, 6.4), 3)), P)
    belly = (b.Z < -8) & (b.A < 5.4) & (b.Y < 56 - (b.Z + 30) * .9) | (b.Y < 33) & (b.A < 5)
    b.paint(belly, BN)
    b.paint(belly & (np.floor(b.Y * .8 - b.Z * .5 + 60) % 4 == 0), BN2)
    stripe = (np.floor(b.Z + b.A * .5 - b.Y * .25 + 80) % 9 < 3) & (b.Y > 37) & ~belly
    b.paint(stripe, O)
    b.paint(stripe & (b.Y < 42), O2)
    for z, y, r, L in ((-20, 60, 2.2, 8), (-13, 51, 2.6, 11), (-5, 50, 3, 13), (4, 49, 2.8, 11), (12, 47, 2.3, 8)):
        gem(b, (0, y, z), (0, y + L, z + 6), r, C)
    h = m.part("Head", (-22, 48, -66), (22, 98, -6), (0, 62, -20), "Body")
    h.put(h.rbox((0, 72, -26.5), (12.5, 11.5, 11.5), 4.5), P)
    h.put(h.rbox((0, 65.6, -44), (8.2, 4.4, 10), 2.4), P)
    h.put(rb(h, -10, 10, 74, 84, -39, -32, 2.4), BN)
    h.put(rb2(h, 8, 13.6, 66, 82, -37, -24, 1.6), BN)
    h.put(rb(h, -6, 6, 67, 71, -54.4, -36, 1.4), BN)
    h.paint(rb2(h, 2, 4, 68, 70, -56, -52), K, True)
    h.paint(rb(h, -1, 1, 67, 72, -52, -38), BN2)
    h.paint(rb(h, -1, 1, 76, 86, -42, -30), BN2)
    for y0, z0, z1 in ((68, -34, -29), (71, -32, -26), (76, -31, -25)):
        h.paint(rb2(h, 12, 15, y0, y0 + 1, z0, z1), K, True)
    h.paint(rb2(h, 7, 15, 63, 66, -36, -24), O)
    h.paint((h.Z > -20) & (np.floor(h.Y + 60) % 7 < 2), O)
    for x, y, z, tx, ty, tz, r in ((0, 82, -28, 0, 95, -18, 3.2), (6, 81, -26, 9, 91, -16, 2.5), (-6, 81, -26, -9, 91, -16, 2.5), (0, 79, -19, 0, 88, -9, 2.6), (11, 74, -22, 18, 80, -14, 2.1), (-11, 74, -22, -18, 80, -14, 2.1)):
        gem(h, (x, y, z), (tx, ty, tz), r, C)
    for x, z, L in ((7, -52, 3), (7.4, -48, 5), (7.8, -44, 3), (8, -40, 4), (8, -36, 3)):
        h.put(rb2(h, x - 1.4, x + .6, 62 - L, 63, z, z + 2), "fffdf2", True)
    h.put(rb2(h, 2, 4, 58, 63, -54, -52), "fffdf2", True)
    eyes(m, 1, 71, -39, "C", "e06a00", "fff07a", brow=K)
    j = m.part("Jaw", (-12, 48, -60), (12, 66, -22), (0, 62, -29), "Head")
    j.put(j.rbox((0, 58, -40), (7.4, 3, 12.6), 2), P2)
    j.paint(j.Y < 57, BN)
    j.paint(rb(j, -6, 6, 60, 62, -54, -28), "a02848", True)
    j.put(rb(j, -3, 3, 60.6, 62, -50, -32), "ff7f9c", True)
    for z in (-50, -45, -40, -35):
        j.put(rb2(j, 5, 7, 60, 63, z, z + 2), "fffdf2", True)

    def arm(w, sx):
        s = 1 if sx(1, 2)[0] > 0 else -1
        w.put(w.chain([(s * 9, 44, -14), (s * 13, 37, -16), (s * 12, 34, -24)], [3.4, 2.8, 2.4]) < 0, P)
        w.paint(w.Y < 37, P3)
        w.paint((w.Y > 38) & (np.floor(w.Y) % 4 < 2), O)
        for dx in (-3, 0, 3):
            x = round(s * 12 + dx)
            w.put(rb(w, x - 1, x + 1, 31, 34, -28, -24) | rb(w, x - 1, x + 1, 29, 32, -31, -27), BN, True)
    pair(m, ("WingR", "WingL"), (5, 24, -36), (20, 52, -6), (9, 43, -14), "Body", arm)

    def thigh(p, q):
        p.paint((np.floor(p.Y + p.Z * .4 + 60) % 8 < 3) & (p.X > 9), O)
        q.put((q.cap((6, 5, 4), (5, 9, -4), 1.6, .7) < 0), BN, True)
        q.paint((q.Y > 7) & (np.floor(q.Y) % 5 == 0), P3)
    limb(m, "LegB", (8, 33, 6), (9.5, 19, 1), (9, 3, 8), (7.4, 5, 3), P, P3, 9, paw=P3, toe=8, toes=3, claw=BN, wide=5, extra=thigh)
    pts = smooth([(0, 0, 0), (0, 1, 15), (0, 5, 30), (0, 13, 43), (0, 22, 53)], 22)

    def spikes(p, t, dist):
        p.paint((p.Y < -1) & (t < .5), BN)
        p.paint((np.floor(t * 16) % 2 == 1) & (p.Y > -2 + t * 20), O)
        for k in range(1, 5):
            x, y, z = pts[k * 4]
            gem(p, (x, y + 3, z), (x, y + 13 - k * 1.4, z + 5), 2.5 - k * .22, C)
        x, y, z = pts[-1]
        cluster(p, (x, y - 1, z - 2), (((0, 13, 8), 3.2), ((0, 4, 12), 2.4), ((6, 7, 5), 2), ((-6, 7, 5), 2)), C)
    plume(m, pts, [8 - 5.6 * (i / (len(pts) - 1)) for i in range(len(pts))], P, (0, 41, 14), spikes, square=.4, pad=14)
    return done(m)


def star_stag():
    m = model("StarStag", .25)
    W, W2, N, N2, G, G2, K, P = "fffaff", "ddd6f6", "2a2a78", "1c1c58", "ffd45a", "e0a52c", "1b1440", "ffa9d6"
    C = ("ffffff", "cfeaff", "8fc2ff", "e6d0ff", "6f8cf0", "ffe9ff")

    def night(p, mask, seed):
        p.paint(mask, N)
        p.paint(mask & (np.floor(p.X + p.Z * .5 + p.Y + 90) % 13 < 4), "3a35a0")
        r = hash3(np.floor(p.X), np.floor(p.Y), np.floor(p.Z), seed)
        p.paint(mask & (r > .966), "ffffff", True)
        p.paint(mask & (r > .95) & (r <= .966), "ffe48a", True)
    b = m.part("Body", (-20, 14, -32), (20, 76, 32), (0, 32, 0))
    b.put(blend(b, 3, b.rbox((0, 39, -11), (10.5, 12, 11), 4.5), b.rbox((0, 38, 12), (10, 11, 11), 4.5), b.rbox((0, 39, 1), (8.5, 9.5, 13), 3.5), b.rbox((0, 54, -19), (6.5, 11, 6.5), 3)), W)
    night(b, (b.v > 0) & (b.Y > 41 + wave(b, 8, 4, "Z") - (b.Z < -12) * 0) & (b.Z > -15), 3)
    night(b, (b.v > 0) & (b.Z > -16) & (b.Y > 48), 5)
    b.paint((b.Y < 29), W2)
    for k, (y, r, z) in enumerate(((56, 9.4, -21), (50, 10.4, -22), (44, 9.4, -23), (38, 7, -22))):
        b.put(b.rbox((0, y, z), (r, 4, 5.6), 2.2) < 0, W if k % 2 == 0 else W2)
        for x in range(0, int(r), 4):
            b.put(rb2(b, x, x + 2, y - 7, y - 3, z - 6, z - 2), W if k % 2 == 0 else W2)
    b.put(rb(b, -4, 4, 52, 60, -30, -25, 1.4), G)
    gem(b, (0, 52, -28), (0, 61, -30), 2.8, C)
    h = m.part("Head", (-32, 52, -60), (32, 118, -4), (0, 64, -20), "Body")
    h.put(h.rbox((0, 72, -27), (12.5, 12, 12), 4.6), W)
    h.put(h.rbox((0, 66, -41), (7, 5.6, 8), 2.6), W)
    h.paint((h.Y < 64), W2)
    h.put(rb(h, -3, 3, 68, 72, -50.5, -46, 1), K)
    h.paint(rb(h, -2, -1, 70, 71, -52, -47), "ffffff", True)
    h.paint(rb(h, -1, 1, 63, 68, -51, -46), K, True)
    h.paint(rb2(h, 1, 4, 63, 64, -51, -44), K, True)
    night(h, (h.v > 0) & (h.Y > 80 + wave(h, 6, 2, "X")) | (h.v > 0) & (h.Z > -21) & (h.Y > 60), 9)
    star = rb(h, -1, 1, 74, 86, -40, -30) | rb(h, -3, 3, 79, 81, -40, -30)
    h.paint(star, G, True)
    for s in (1, -1):
        def branch(a, c, r):
            gem(h, (s * a[0], a[1], a[2]), (s * c[0], c[1], c[2]), r, C, sides=5, tip=.45)
        branch((5, 81, -24), (13, 97, -19), 2.9)
        branch((12, 94, -20), (24, 104, -14), 2.6)
        branch((12, 94, -20), (11, 112, -22), 2.6)
        branch((9, 89, -21), (17, 92, -32), 2)
        branch((20, 101, -16), (22, 114, -18), 2)
        branch((11, 102, -21), (4, 110, -26), 1.8)
        branch((21, 102, -15), (30, 103, -10), 1.7)
        h.put(rb(h, *side(s, 3, 8), 81, 85, -27, -21, 1.2), G2)
    blush(h, 9, 12, 66, 68, -39, P)
    eyes(m, 2, 69, -39, "H", "4a3fd8", "ffd86a", brow=N)
    j = m.part("Jaw", (-9, 52, -52), (9, 66, -26), (0, 63, -32), "Head")
    j.put(j.rbox((0, 59.6, -39), (5.2, 2.5, 7.6), 1.8), W2)
    j.paint(rb(j, -4, 4, 61, 63, -48, -30), "b8325c", True)
    pair(m, ("EarR", "EarL"), (11, 66, -30), (32, 86, -16), (12, 76, -23), "Head", lambda q, sx: [
        (q.put(rb(q, *sx(12 + k * 4, 17 + k * 4), 73 + k * 2, 80 + k * 1.4 - (k == 3) * 2, -25, -20, 1), W if k < 3 else N), q.paint(rb(q, *sx(13 + k * 4, 17 + k * 4), 75 + k * 2, 78 + k * 1.4, -26, -24), P)) for k in range(4)])
    for n, z, back in (("LegF", -12, 0), ("LegB", 13, 1)):
        def hoof(p, q, z=z):
            q.paint(q.Y < 6, G)
            q.cut(rb(q, 6, 7, -1, 4, z - 9, z - 2))
            q.paint((q.Y > 6) & (q.Y < 8), G2)
            q.paint((q.Y > 8) & (q.Y < 14 + wave(q, 5, 3)), N)
        limb(m, n, (6.5, 31, z), (6.5, 17, z - back * 1), (6.5, 3, z + back * 3), (5.6 if back else 4.8, 3.6, 2.9), W, None, 0, paw=G, toe=1, toes=1, wide=3.6, extra=hoof)

    def flag(p, t, dist):
        night(p, (p.v > 0) & (p.Y > 2 + t * 9), 7)
        cluster(p, (0, 11, 11), (((0, 12, 6), 2.6), ((-5, 8, 5), 1.9), ((5, 8, 5), 1.9)), C)
    plume(m, [(0, 0, 0), (0, 5, 5), (0, 12, 10)], [4.4, 6, 4], W, (0, 43, 20), flag, square=.4, pad=11)
    return done(m)


ALL = dict(PrismFox=prism_fox, QuartzHare=quartz_hare, GemGecko=gem_gecko, GlowRam=glow_ram, OpalPanther=opal_panther,
           AuroraRay=aurora_ray, AmberRaptor=amber_raptor, StarStag=star_stag)
