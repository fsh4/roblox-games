"""Savanna herd: Ostrich, Zebra, Giraffe, Lion, Rhino, Elephant."""
import math

import numpy as np

from kit import BLACK, WHITE, curve, eyes, finish, leg, tail
from vox import Model, mix, mul, pack, rgb, smin


def ostrich():
    m = Model("Ostrich", .32)
    K, K2, W, SK, SK2, OR = "34303a", "4a4552", "fff7ea", "f0a99a", "d9857a", "f2a03c"
    b = m.part("Body", (-9, 9, -12), (9, 28, 14), (0, 12, 0))
    d = b.ell((0, 18.5, 0), (7.4, 6.4, 9.6))
    d = smin(d, b.ell((0, 20, 6), (5.4, 5.2, 5.0)), 3)
    b.put(d, K)
    b.paint((b.Y < 15) | ((np.floor(b.Z / 2) + np.floor(b.Y / 2)) % 3 == 0), K2)
    h = m.part("Head", (-6, 14, -22), (6, 44, 0), (0, 19, -7), "Body")
    h.put(h.chain([(0, 18, -6.5), (0, 24, -10), (0, 31, -10), (0, 37, -11)], (2.6, 1.9, 1.6, 1.8)), SK)
    h.put(h.ell((0, 19, -7), (3.6, 3.0, 3.0)), W)
    h.put(h.rbox((0, 38.5, -12.5), (3.0, 2.8, 3.2), 1.2), SK)
    h.put(h.box2(0, 2, 36, 38, -19, -15), OR, True)
    h.paint(h.box2(0, 2, 36, 37, -19, -15), "d98325", True)
    h.put(h.box2(0, 2, 41, 42, -13, -9) | h.box(-1, 0, 42, 44, -11, -10) | h.box(1, 2, 42, 43, -12, -11), K, True)
    eyes(m, 0, 38, -15.01 // 1 + 0, 3, 4, lid=SK2, brow=K)
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        w = m.part(nm, (4 if s > 0 else -12, 8, -9), (12 if s > 0 else -4, 25, 12), (6.8 * s, 22, -3), "Body")
        w.put(w.ell((7.9 * s, 18, 1), (1.7, 4.6, 7.2)), K)
        w.paint((w.Y < 16.5) | (w.Z > 5), W)
        w.cut((w.Y < 15) & (np.floor(w.Z / 2) % 2 == 0))
    p = leg(m, "LegB", 3, 1, 13, 2, 2, SK, SK2, 0)
    p.put(p.rbox((3, 12, 1), (1.9, 2.4, 1.9), .8), K2)
    p.put(p.box(2, 4, 5, 7, 0, 3), SK2)
    p.put(p.box(1, 5, 0, 2, -4, 2), SK2, True)

    def plume(q, P, at):
        rng = np.random.RandomState(3)
        for k in range(9):
            a = math.radians(-60 + 15 * k)
            L = 10 + (k % 2) * 1.5
            t = (math.sin(a) * L * .75, math.cos(a) * L * .85, 5 + abs(k - 4) * -.4)
            q.put(q.cap((0, 0, 0), t, 1.2, 2.2), W if k % 2 else "efe3d2")
    tail(m, [(0, 0, 0), (0, 2, 1)], (1.6, 1.6), W, (0, 22, 9.5), extra=plume, pad=14)
    return finish(m)


def stripes(p, base, dark, f, w):
    v = np.floor(f) % w
    p.paint(v < w / 2 - .01, dark)


def zebra():
    m = Model("Zebra", .32)
    W, K, S = "fdfaf4", "2b2831", "5a5562"
    b = m.part("Body", (-9, 7, -14), (9, 29, 16), (0, 12, 0))
    d = b.ell((0, 17.5, 1), (6.8, 6.6, 12))
    d = smin(d, b.ell((0, 18.5, -8), (6, 7, 5)), 3)
    d = smin(d, b.ell((0, 18.5, 9), (6.6, 6.6, 5.4)), 3)
    b.put(d, W)
    wob = np.round(1.2 * np.sin(b.Y * .45))
    b.paint((np.floor(b.Z + wob) % 4 < 2) & (b.Y > 13), K)
    h = m.part("Head", (-8, 12, -27), (8, 43, -3), (0, 21, -10), "Body")
    h.put(h.cap((0, 20, -9.5), (0, 29, -14), 4.4, 3.7), W)
    h.paint(np.floor(h.Y + h.Z * .4) % 4 < 2, K)
    h.put(h.rbox((0, 31, -16), (3.9, 4.0, 4.6), 1.8), W)
    h.paint((np.floor(h.Z) % 4 < 2) & (h.Y > 28) & (h.Z < -12), K)
    h.put(h.rbox((0, 28.8, -22), (3.2, 3.0, 3.6), 1.4), S)
    h.paint(h.box2(1, 2, 29, 31, -27, -25), K, True)
    h.paint(h.box2(0, 3, 27, 28, -26, -21), K, True)
    for i in range(16):
        t = i / 15
        y, z = 21 + 15.5 * t, -4.4 - 9.6 * t
        h.put(h.box2(0, 1, y, y + 3.4, z - 1, z + 1.8), K if (i // 2) % 2 else W)
    for s in (1, -1):
        h.put(h.chain([(2.4 * s, 34, -13.5), (3.0 * s, 38, -13.5)], (1.5, .9)), W)
        h.paint(h.box2(2, 5, 37, 40, -16, -11), K)
    eyes(m, 1.99, 31, -20, 3, 4, lid="d8d2ca", brow=K)
    for nm, z in (("LegF", -8), ("LegB", 9)):
        p = leg(m, nm, 4, z, 12, 3, 3, W, K, 2)
        p.paint((np.floor(p.Y) % 4 < 2) & (p.Y > 2), K)

    def tuft(q, P, at):
        q.paint((np.floor(at * 12) % 2 == 0), K)
        q.put(q.ell(tuple(P[-1] + np.array((0, 1.5, 0))), (2.2, 4, 2.2)), K)
    tail(m, curve("s", 18), (1.25, 1.05), W, (0, 22, 13), extra=tuft, pad=7)
    return finish(m)


def giraffe():
    m = Model("Giraffe", .42)
    Y, B, CR, D, BK = "ffcf5c", "b9682c", "fff0c9", "6a4326", "3a2b26"
    b = m.part("Body", (-9, 14, -13), (9, 38, 13), (0, 18, 0))
    d = b.ell((0, 24, 1), (6.4, 6.4, 10.4))
    d = smin(d, b.ell((0, 26, -7), (5.6, 6.6, 4.8)), 4)
    b.put(d, Y)

    def spots(p, seed):
        rng = np.random.RandomState(seed)
        s = p.solid()
        best = np.full(s.shape, 1e9)
        sec = np.full(s.shape, 1e9)
        lo, hi = p.lo, p.hi
        n = int(np.prod((hi - lo) / 6.2)) + 6
        for c in rng.uniform(lo, hi, (n, 3)):
            q = np.sqrt((p.X - c[0]) ** 2 + (p.Y - c[1]) ** 2 + (p.Z - c[2]) ** 2)
            sec = np.minimum(sec, np.maximum(best, q))
            best = np.minimum(best, q)
        p.paint(sec - best > 1.2, B)
    spots(b, 3)
    b.paint(b.Y < 20, CR)
    h = m.part("Head", (-8, 18, -31), (8, 72, 0), (0, 27, -8), "Body")
    h.put(h.chain([(0, 26, -7), (0, 40, -12), (0, 58, -16)], (4.2, 3.2, 2.7)), Y)
    spots(h, 5)
    for i in range(30):
        t = i / 29
        y, z = 31 + 27 * t, -4.6 - 8.4 * t
        h.put(h.box2(0, 1, y, y + 2, z - 1, z + 1.4), D)
    h.put(h.rbox((0, 60.5, -18), (3.6, 3.6, 4.4), 1.7), Y)
    h.put(h.rbox((0, 58.6, -24), (2.9, 2.7, 3.6), 1.3), CR)
    h.paint(h.box2(1, 2, 59, 60, -29, -26), D, True)
    h.paint(h.box2(0, 3, 57, 58, -28, -23), D, True)
    for s in (1, -1):
        h.put(h.cap((1.8 * s, 63, -17), (1.8 * s, 67.5, -17), .9), Y)
        h.put(h.ell((1.8 * s, 68, -17), (1.5, 1.5, 1.5)), D)
        h.put(h.chain([(3 * s, 62, -15), (7 * s, 63, -14.5)], (1.4, .8)), Y)
    eyes(m, 1, 60, -22, 3, 4, lid="d99a3a", brow=D)
    leg(m, "LegF", 4, -7, 20, 3, 3, Y, BK, 2, sock=CR, sock_h=10)
    leg(m, "LegB", 4, 7, 19, 3, 3, Y, BK, 2, sock=CR, sock_h=10)

    def tuft(q, P, at):
        q.put(q.ell(tuple(P[-1] + np.array((0, 1.2, 0))), (2.0, 3.4, 2.0)), BK)
    tail(m, curve("s", 17), (1.2, .95), Y, (0, 28, 10), extra=tuft, pad=6)
    return finish(m)


def lion():
    m = Model("Lion", .32)
    G, G2, MA, MA2, CR, D = "f6b24a", "e2963a", "a4491f", "83361a", "ffe6b8", "3b2420"
    b = m.part("Body", (-9, 5, -13), (9, 24, 15), (0, 9, 0))
    d = b.ell((0, 14, 1), (6.4, 6.0, 11.6))
    d = smin(d, b.ell((0, 15.4, -8), (6.4, 6.6, 5)), 3)
    b.put(d, G)
    b.paint(b.Y < 10, CR)
    h = m.part("Head", (-14, 5, -26), (14, 36, 0), (0, 18, -10), "Body")
    rng = np.random.RandomState(9)
    for i in range(26):
        a = i / 26 * 2 * math.pi
        r = 8.6 + (i % 2) * 1.0
        h.put(h.ell((math.cos(a) * r, 20 + math.sin(a) * r, -10.5 + (i % 3) * .5), (2.9, 2.9, 3.4)), MA if i % 2 else MA2)
    h.put(h.ell((0, 20, -10), (9.4, 9.4, 4.6)), MA)
    h.put(h.ell((0, 20, -6.5), (7.4, 7.4, 4.6)), MA2)
    h.put(h.rbox((0, 20, -15), (5.6, 5.4, 4.2), 2.2), G)
    h.put(h.rbox((0, 17.4, -20), (3.6, 2.7, 2.4), 1.2), CR)
    h.put(h.box2(0, 2, 19, 21, -24, -21), D, True)
    h.paint(h.box2(0, 1, 16, 19, -23, -21), D, True)
    h.paint(h.box2(0, 3, 15.5, 17, -23, -21) & (h.A > 1), mul(CR, .9), True)
    for s in (1, -1):
        h.put(h.ell((6.2 * s, 27, -12.5), (2.3, 2.3, 1.6)), G)
        h.paint(h.box2(5, 7, 26, 28, -15, -13), CR, True)
    eyes(m, 1.99, 20, -19, 3, 3, lid=G2, brow=MA2, iris="b36b12")
    leg(m, "LegF", 4, -8, 9, 4, 4, G, CR, 2, foot=1, foot_colour=CR)
    leg(m, "LegB", 4, 9, 9, 4, 4, G, CR, 2, foot=1, foot_colour=CR)

    def tuft(q, P, at):
        q.put(q.ell(tuple(P[-1] + np.array((0, 1.6, 0))), (3.2, 4.2, 3.2)), MA)
        q.put(q.ell(tuple(P[-1] + np.array((0, 4.8, 0))), (1.6, 2.4, 1.6)), MA2)
    tail(m, curve("s", 22), (1.4, 1.15), G, (0, 18, 11.5), extra=tuft, pad=8)
    return finish(m)


def rhino():
    m = Model("Rhino", .42)
    G, G2, G3, HO, D = "8e9bb0", "7b889e", "6a768b", "f1e4c6", "3d4452"
    b = m.part("Body", (-11, 4, -16), (11, 27, 17), (0, 9, 0))
    d = b.ell((0, 14.5, 1), (9.0, 7.8, 13.4))
    d = smin(d, b.ell((0, 17, -9), (8.4, 7.8, 6)), 3)
    d = smin(d, b.ell((0, 16, 9), (8.8, 7.6, 6)), 3)
    b.put(d, G)
    for z0, ln in ((-3.5, -.2), (6.5, .22)):
        f = z0 + ln * (b.Y - 14)
        b.paint((np.abs(b.Z - f) < 1.0) & (b.Y > 8), G3)
    b.paint(b.ell((9, 14, 1.5), (3, 4, 3.6)) if False else (b.Y < 9), G2)
    h = m.part("Head", (-9, 5, -34), (9, 38, -7), (0, 16, -12), "Body")
    h.put(h.cap((0, 16.5, -11), (0, 15, -16), 6.6, 5.6), G)
    h.put(h.rbox((0, 14.8, -20), (5.4, 5.2, 6.4), 2.2), G)
    h.put(h.rbox((0, 12.8, -26.5), (4.4, 3.8, 3.2), 1.6), G2)
    h.paint(h.box2(2, 3, 13, 14, -31, -29), D, True)
    h.paint(h.box2(0, 4, 10.5, 12, -31, -25), D, True)
    h.put(h.chain([(0, 16, -27), (0, 21, -29), (0, 26, -29), (0, 30, -27.5)], (3.0, 2.3, 1.5, .7)), HO)
    h.put(h.chain([(0, 19, -21.5), (0, 24, -22.5)], (2.0, .9)), HO)
    for s in (1, -1):
        h.put(h.chain([(4 * s, 19, -14.5), (5.6 * s, 24, -14)], (1.8, 1.2)), G)
        h.paint(h.box2(4, 6, 21, 24, -17, -15), "d59aa0", True)
    eyes(m, 2.99, 15, -26, 3, 3, lid=G3, brow=D)
    leg(m, "LegF", 5, -8, 9, 5, 5, G, HO, 2)
    leg(m, "LegB", 5, 9, 9, 5, 5, G, HO, 2)

    def tuft(q, P, at):
        q.put(q.ell(tuple(P[-1] + np.array((0, 1, 0))), (2.2, 3.2, 2.2)), D)
    tail(m, curve("s", 16), (1.6, 1.1), G2, (0, 19, 14), extra=tuft, pad=6)
    return finish(m)


def elephant():
    m = Model("Elephant", .5)
    G, G2, G3, PK, IV, D = "9fb0c6", "8c9db4", "77879e", "f3a7b5", "fff3da", "4b5668"
    b = m.part("Body", (-12, 6, -15), (12, 32, 16), (0, 11, 0))
    d = b.ell((0, 18.5, 1), (10, 9.4, 13))
    d = smin(d, b.ell((0, 19, 8), (9.2, 8.8, 6)), 3)
    b.put(d, G)
    b.paint(b.Y < 12, G2)
    h = m.part("Head", (-20, 1, -35), (20, 38, -7), (0, 22, -12), "Body")
    h.put(h.ell((0, 23, -15), (7.6, 7.8, 6.8)), G)
    h.put(h.chain([(0, 22, -20), (0, 17, -24), (0, 11, -25), (0, 6, -25), (0, 4, -29), (0, 6.5, -32)], (3.7, 3.1, 2.7, 2.3, 2.1, 1.9)), G)
    h.paint((np.floor(h.Y) % 3 == 0) & (h.Z < -22) & (h.Y < 18), G2)
    h.paint(h.ell((0, 7, -32.4), (1.5, 1.5, 1.2)), PK, True)
    for s in (1, -1):
        h.put(np.maximum(h.ell((13 * s, 22, -12), (7, 9.2, 5)), np.abs(h.Z + 12) - 1), G)
        h.paint(np.maximum(h.ell((13 * s, 21.5, -12), (5, 7, 5)), h.Z + 12), PK)
        h.put(h.chain([(4.4 * s, 17, -20), (5.6 * s, 13, -24), (5.4 * s, 13, -28)], (1.5, 1.3, .8)), IV)
    h.put(h.ell((0, 31, -14), (1.6, 1.6, 2.2)), D)
    eyes(m, 2.99, 22, -21, 3, 4, lid=G3, brow=D)
    for nm, z in (("LegF", -7), ("LegB", 8)):
        p = leg(m, nm, 5.5, z, 12, 7, 7, G, G, 0)
        p.paint(p.box(1.9, 9.1, 0, 2, z - 5, z - 2.4) & (np.floor(p.X * .5) % 2 == 0) & (p.Z < z - 2.9), IV, True)

    def tuft(q, P, at):
        q.put(q.ell(tuple(P[-1] + np.array((0, 1, 0))), (2.2, 3.4, 2.2)), D)
    tail(m, curve("s", 18), (1.6, 1.1), G2, (0, 23, 13), extra=tuft, pad=6)
    return finish(m)


ALL = dict(Ostrich=ostrich, Zebra=zebra, Giraffe=giraffe, Lion=lion, Rhino=rhino, Elephant=elephant)
