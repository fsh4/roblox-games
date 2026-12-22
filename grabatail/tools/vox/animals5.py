"""Dino Valley: Raptor, Triceratops, TRex, Dragon. Anywhere, very rare: Unicorn."""
import math

import numpy as np

from kit import BLACK, WHITE, curve, eyes, finish, leg, tail
from vox import Model, mix, mul, pack, rgb, smin


def raptor():
    m = Model("Raptor", .36)
    G, G2, CR, R, D = "39b7a4", "23877f", "f6edc4", "ff6b4a", "173a3c"
    b = m.part("Body", (-8, 8, -13), (8, 29, 13), (0, 12, 1))
    d = b.cap((0, 19.5, -6), (0, 17.5, 6), 5.4, 5.0)
    b.put(d, G)
    b.paint(b.Y < 15.5, CR)
    b.paint((np.floor(b.Z / 2) % 3 == 0) & (b.Y > 19), G2)
    for z in range(-9, 10, 3):
        b.drop(b.box(-1, 1, 18, 30, z - 1, z + 1), R, 2, True)
    h = m.part("Head", (-7, 15, -31), (7, 42, -4), (0, 21, -8), "Body")
    h.put(h.chain([(0, 20, -8), (0, 27, -11.5), (0, 32, -13)], (4.2, 3.4, 3.2)), G)
    h.put(h.rbox((0, 33.5, -14.5), (4.0, 3.4, 4.2), 1.7), G)
    h.put(h.rbox((0, 33.0, -21), (2.9, 1.9, 4.2), 1.2), G)
    h.paint(h.box2(1, 2, 34, 36, -26, -23), D, True)
    h.paint((h.Y < 26) & (h.Z < -11) & (h.Y < 25), CR)
    for i, (y, z) in enumerate(((37, -15), (37, -12), (36, -9.6), (32, -7.6), (28, -6.4))):
        h.put(h.box2(0, 1, y - 1, y + 2.4, z - 1, z + 1), R, True)
    for z in range(-24, -17, 2):
        h.put(h.box2(2, 3, 30, 31.4, z, z + 1), WHITE, True)
    j = m.part("Jaw", (-6, 26, -29), (6, 33, -9), (0, 31, -15), "Head")
    j.put(j.rbox((0, 29.6, -19), (2.7, 1.3, 5.6), .9), CR)
    j.paint(j.box2(0, 2, 30, 32, -24, -14), "e2636f", True)
    eyes(m, 1.99, 33, -18, 3, 3, lid=G2, brow=D, iris="ffcf2e")
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        a = m.part(nm, (2 if s > 0 else -9, 8, -17), (9 if s > 0 else -2, 21, -3), (4.6 * s, 18, -7), "Body")
        a.put(a.chain([(5 * s, 17.5, -7), (5.6 * s, 13.5, -8), (5.2 * s, 13, -12)], (1.5, 1.2, 1.0)), G2)
        a.put(a.box(4 if s > 0 else -7, 7 if s > 0 else -4, 11, 13, -15, -13), CR, True)
    p = m.part("LegB", (0, -1, -8), (9, 20, 12), (4.4, 16, 2), "Body")
    p.put(p.chain([(4.4, 15.5, 2), (4.8, 10, -1), (4.8, 5.4, 4.6), (4.8, 1.5, 1.8)], (3.8, 2.3, 1.6, 1.5)), G)
    p.put(p.box(3, 7, 0, 2, -5, 3), G2)
    p.put(p.box(3, 4, 0, 1.4, -6, -5) | p.box(5, 7, 0, 1.4, -6, -5) | p.box(3, 4, 2, 5, -4, -2), CR, True)
    p.cut(p.Y < 0)

    def bands(q, P, at):
        q.paint((np.floor(at * 12) % 3 == 1) & (q.Y > np.interp(at, np.linspace(0, 1, len(P)), P[:, 1]) - .4), G2)
        q.paint(at > .9, R)
    tail(m, curve("back", 27), (3.6, 1.2), G, (0, 18, 9), extra=bands, pad=4)
    return finish(m)


def trike():
    m = Model("Triceratops", .44)
    P, P2, P3, CR, OR, D = "8a72d8", "6f59bd", "5a479f", "fff2cf", "ff9d5c", "2f2654"
    b = m.part("Body", (-13, 5, -16), (13, 30, 18), (0, 10, 0))
    d = b.ell((0, 16.5, 1), (9.8, 8.8, 13.6))
    d = smin(d, b.ell((0, 16, 9), (8.6, 8, 6)), 3)
    b.put(d, P)
    b.paint(b.Y < 10.5, CR)
    b.paint(b.ell((0, 25, 2), (4.4, 4, 10)), P2)
    for z in range(-6, 12, 4):
        b.drop(b.box(-1, 1, 18, 30, z - 1, z + 1), OR, 2, True)
    h = m.part("Head", (-15, 6, -40), (15, 40, -7), (0, 18, -12), "Body")
    h.put(np.maximum(h.ell((0, 25, -13), (12.4, 11.4, 9)), np.abs(h.Z + 13) - 1.6), P2)
    h.put(np.maximum(h.ell((0, 25, -14), (9.6, 8.8, 7)), np.abs(h.Z + 15) - 1.0), OR)
    for i in range(9):
        a = math.radians(-10 + 25 * i)
        h.put(h.ell((math.cos(a) * 12.4, 25 + math.sin(a) * 11.4, -13), (1.7, 1.7, 1.7)), CR)
    h.put(h.rbox((0, 18.5, -20), (6.0, 5.4, 6.4), 2.4), P)
    h.put(h.rbox((0, 16.2, -27.4), (3.8, 3.8, 3.6), 1.7), P2)
    h.put(h.chain([(0, 15, -29), (0, 13, -32), (0, 11, -32)], (2.8, 1.9, 1.0)), CR)
    h.put(h.chain([(0, 20, -27.5), (0, 24, -28.6)], (1.8, .8)), CR)
    for s in (1, -1):
        h.put(h.chain([(3.6 * s, 23, -20), (4.6 * s, 27, -25), (4.8 * s, 29, -31)], (2.1, 1.6, .8)), CR)
    eyes(m, 2.99, 18, -26, 3, 3, lid=P3, brow=D)
    leg(m, "LegF", 5.5, -8, 10, 5, 5, P, CR, 2)
    leg(m, "LegB", 5.5, 9, 10, 5, 5, P, CR, 2)

    def spikes(q, P_, at):
        q.paint(q.Y < np.interp(q.Z, P_[:, 2], P_[:, 1]) - 2, CR)
        for i in range(1, 7):
            k = P_[int(i / 7 * (len(P_) - 1))]
            q.drop(q.box(-1, 1, -30, 60, k[2] - 1, k[2] + 1), OR, 2, True)
    tail(m, curve("back", 21), (4.4, 1.4), P, (0, 16, 13), extra=spikes, pad=6)
    return finish(m)


def trex():
    m = Model("TRex", .54)
    G, G2, G3, CR, D, R = "d9583f", "b23f2e", "8a2f25", "ffe2b0", "35150f", "ffb347"
    b = m.part("Body", (-10, 9, -14), (10, 36, 14), (0, 14, 1))
    d = b.cap((0, 23.5, -5), (0, 20, 6), 7.4, 7.0)
    b.put(d, G)
    b.paint(b.Y < 18, CR)
    b.paint((np.floor((b.Z + np.abs(b.X) * .5) / 2) % 4 == 0) & (b.Y > 23), G2)
    for z in range(-9, 11, 4):
        b.drop(b.box(-1, 1, 20, 36, z - 1, z + 1), G3, 2)
    h = m.part("Head", (-9, 18, -36), (9, 48, -4), (0, 26, -8), "Body")
    h.put(h.chain([(0, 25, -7), (0, 32, -11)], (6.0, 5.4)), G)
    h.put(h.rbox((0, 37.5, -14.5), (6.2, 5.0, 6.2), 2.2), G)
    h.put(h.rbox((0, 37.2, -24.5), (5.0, 3.6, 6.4), 1.8), G)
    h.paint((h.Y > 40) & (np.floor(h.Z / 2) % 3 == 0), G2)
    h.paint(h.box2(1, 3, 39, 41, -32, -29), D, True)
    for s in (1, -1):
        h.put(h.rbox((3.8 * s, 42.4, -17), (2.0, 1.3, 2.8), .8), G2)
    for z in range(-31, -18, 2):
        h.put(h.box2(4, 5, 31.4, 34, z, z + 1), WHITE, True)
    h.put((h.box2(1, 2, 31.4, 34, -31, -30) | h.box2(3, 4, 31.4, 34, -31, -30)), WHITE, True)
    j = m.part("Jaw", (-8, 24, -34), (8, 36, -8), (0, 32.5, -14), "Head")
    j.put(j.rbox((0, 30.2, -21), (4.7, 2.3, 8.6), 1.4), G2)
    j.paint(j.Y < 29.4, CR)
    j.paint(j.box2(0, 4, 31.6, 34, -29, -13), "d4475a", True)
    for z in range(-28, -18, 2):
        j.put(j.box2(4, 5, 32, 34, z, z + 1), WHITE, True)
    eyes(m, 1.99, 40, -20, 3, 3, lid=G3, brow=D, iris="ffd02e")
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        a = m.part(nm, (3 if s > 0 else -11, 13, -19), (11 if s > 0 else -3, 25, -6), (6.8 * s, 22, -10), "Body")
        a.put(a.chain([(7 * s, 21.5, -10), (7.6 * s, 18, -12), (7 * s, 17.5, -15)], (1.6, 1.3, 1.1)), G2)
        a.put(a.box(6 if s > 0 else -8, 8 if s > 0 else -6, 16, 17.4, -17, -15.4), CR, True)
    p = m.part("LegB", (0, -1, -9), (12, 24, 13), (6, 19, 2), "Body")
    p.put(p.chain([(6, 18.5, 2), (6.6, 11.5, -1.4), (6.6, 6, 4.6), (6.6, 2, 1.4)], (5.4, 3.6, 2.5, 2.4)), G)
    p.put(p.box(4, 9, 0, 3, -5, 4), G2)
    p.put(p.box(4, 5, 0, 1.6, -7, -5) | p.box(6, 7, 0, 1.6, -7, -5) | p.box(8, 9, 0, 1.6, -7, -5), CR, True)
    p.cut(p.Y < 0)

    def ridge(q, P_, at):
        c = np.interp(at, np.linspace(0, 1, len(P_)), P_[:, 1])
        q.paint(q.Y < c - 2.6 + at * 2, CR)
        q.paint((np.floor(at * 12) % 3 == 1) & (q.Y > c), G2)
        for i in range(1, 9):
            k = P_[int(i / 9 * (len(P_) - 1))]
            q.drop(q.box(-1, 1, -30, 60, k[2] - 1, k[2] + 1), G3, 2 if i < 6 else 1)
    tail(m, curve("back", 30), (5.6, 1.4), G, (0, 20, 10), extra=ridge, pad=6)
    return finish(m)


def dragon():
    m = Model("Dragon", .52)
    A, A2, A3, CR, GD, D = "3f6bff", "2c4ed0", "1d328f", "ffe9b8", "ffc53a", "121a44"
    b = m.part("Body", (-12, 7, -16), (12, 33, 17), (0, 12, 0))
    d = b.ell((0, 18.5, 1), (8.6, 7.8, 12.6))
    d = smin(d, b.ell((0, 20.5, -8), (7.4, 7.6, 5.4)), 3)
    b.put(d, A)
    b.paint(b.ell((0, 13, -2), (5.4, 6, 14)), CR)
    b.paint((np.floor(b.Z) % 3 == 0) & (b.ell((0, 13, -2), (5.4, 6, 14)) < 0), mul(CR, .88))
    for z in range(-10, 13, 4):
        b.drop(b.box(-1, 1, 20, 34, z - 1, z + 1), GD, 2, True)
    h = m.part("Head", (-10, 18, -39), (10, 57, -5), (0, 25, -11), "Body")
    h.put(h.chain([(0, 24, -10.5), (0, 33, -16), (0, 40, -17)], (5.4, 4.2, 3.9)), A)
    h.paint((h.Z < -15.5 - (h.Y - 33) * .25) & (h.Y < 38) & (h.A < 3), CR)
    h.put(h.rbox((0, 42.5, -19), (5.4, 4.6, 5.2), 2.0), A)
    h.put(h.rbox((0, 41.0, -27), (4.0, 2.6, 5.2), 1.4), A)
    h.put(h.rbox2((2.4, 44, -30), (1.4, 1.2, 1.4), .6), A2)
    h.paint(h.box2(1.9, 3, 43, 45, -33, -31), D, True)
    for z in range(-31, -22, 2):
        h.put(h.box2(3, 4, 37, 38.6, z, z + 1), WHITE, True)
    for s in (1, -1):
        h.put(h.chain([(3 * s, 46, -17), (4.4 * s, 50, -14), (4.8 * s, 53.5, -9.5)], (1.9, 1.5, .8)), GD)
        h.put(h.chain([(5 * s, 42, -16), (8.4 * s, 43.5, -13)], (1.6, .8)), A2)
    for y, z in ((47.4, -19), (45, -13), (40, -12), (35, -10.6)):
        h.put(h.box2(0, 1, y - 1.5, y + 1.8, z - 1, z + 1), GD, True)
    j = m.part("Jaw", (-7, 32, -36), (7, 41, -12), (0, 39, -19), "Head")
    j.put(j.rbox((0, 36.9, -25), (3.7, 1.7, 7), 1.1), A2)
    j.paint(j.box2(0, 3, 37, 40, -31, -18), "ff5a3c", True)
    eyes(m, 1.99, 42, -24, 3, 3, lid=A3, brow=D, iris="ffcf2e")
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        lo, hi = (4, 34) if s > 0 else (-34, -4)
        w = m.part(nm, (lo, 18, -14), (hi, 48, 20), (6 * s, 25, -3), "Body")
        T = [(6, 25, -3), (17, 40, -5), (31, 37, 1)]
        T = [(x * s, y, z) for x, y, z in T]
        X = w.X * s
        top = np.interp(X, [6, 17, 31], [26, 40.5, 37.5])
        tz = np.interp(X, [6, 17, 31], [-3, -5, 1])
        reach = np.interp(X, [6, 12, 17, 24, 31], [12, 19, 14, 17, 3]) + 1.2 * np.sin(X * .9)
        t = (w.Z - tz)
        plane = top - t * .55
        w.put((np.abs(w.Y - plane) < .95) & (t > -1) & (t < reach) & (X > 5) & (X < 32), GD)
        w.paint((np.abs(w.Y - plane) < .95) & (np.floor(X) % 7 == 3) & (t > 0), "e09a22")
        w.put(w.chain(T, (2.0, 1.7, .9)), A2)
        w.put(w.chain([T[1], (17 * s, 44, -6)], (1.4, .7)), CR)
    leg(m, "LegF", 5, -8, 13, 5, 5, A, GD, 2, foot=1, foot_colour=GD)
    leg(m, "LegB", 5, 9, 13, 5, 5, A, GD, 2, foot=1, foot_colour=GD)

    def spade(q, P_, at):
        c = np.interp(at, np.linspace(0, 1, len(P_)), P_[:, 1])
        q.paint(q.Y < c - 2.2 + at * 1.6, CR)
        for i in range(1, 9):
            k = P_[int(i / 9 * (len(P_) - 1))]
            q.drop(q.box(-1, 1, -30, 60, k[2] - 1, k[2] + 1), GD, 2, True)
        e = P_[-1]
        zz = q.Z - e[2]
        w = np.where(zz < 2, 1 + (zz + 1) * 1.6, 6.2 - (zz - 2) * .95)
        q.put((np.abs(q.Y - e[1] - zz * .35) < 1.1) & (q.A < w) & (zz > -1) & (zz < 8), GD)
    tail(m, curve("back", 32), (4.8, 1.3), A, (0, 19, 12), extra=spade, pad=9)
    return finish(m)


def unicorn():
    m = Model("Unicorn", .34)
    W, W2, HO = "ffffff", "f0e6fb", "ffd257"
    RB = ("ff5f7a", "ffa53a", "ffe14a", "58d66a", "49b7ff", "a06bff")
    b = m.part("Body", (-9, 7, -14), (9, 29, 16), (0, 12, 0))
    d = b.ell((0, 17.5, 1), (6.6, 6.4, 11.6))
    d = smin(d, b.ell((0, 18.5, -8), (6, 7, 5)), 3)
    b.put(d, W)
    b.paint(b.Y < 13.5, W2)
    for i, c in enumerate(RB[:5]):
        b.paint(b.box2(5, 9, 15 + i, 16 + i, 3 + i * 0, 11), c)
    h = m.part("Head", (-9, 12, -29), (9, 50, -2), (0, 21, -10), "Body")
    h.put(h.cap((0, 20, -9.5), (0, 29, -14), 4.4, 3.7), W)
    h.put(h.rbox((0, 31, -16), (4.2, 4.2, 4.6), 1.9), W)
    h.put(h.rbox((0, 28.8, -22), (3.2, 2.9, 3.4), 1.4), W2)
    h.paint(h.box2(1, 2, 29, 30, -27, -25), "b89ad0", True)
    h.paint(h.box2(0, 3, 27, 28, -26, -21), "e58ab0", True)
    for i in range(20):
        t = i / 19
        y, z = 19 + 17 * t, -3.6 - 10.4 * t
        h.put(h.ell((1.4 * math.sin(i * .9), y, z), (2.0, 1.9, 2.2)), RB[(i // 2) % 6])
    h.put(h.chain([(0, 35, -17), (0, 40, -19), (0, 46, -21.4)], (1.8, 1.3, .6)), HO)
    h.paint((np.floor(h.Y - h.X * .5) % 3 == 0) & (h.Y > 36) & (h.Z < -15), "fff0b0")
    for s in (1, -1):
        h.put(h.chain([(2.8 * s, 34, -13.5), (3.4 * s, 38, -13.5)], (1.4, .8)), W)
    eyes(m, 1.99, 31, -20, 3, 4, lid="d9c8f2", brow="8a5fc0", iris="8d5cf0")
    leg(m, "LegF", 4, -8, 12, 3, 3, W, HO, 3)
    leg(m, "LegB", 4, 9, 12, 3, 3, W, HO, 3)

    def flow(q, P_, at):
        q.v[:] = 0
        for k in range(6):
            x = (k - 2.5) * 1.35
            pts = [(x * .4, 0, 0), (x * .8, 5, 5), (x * 1.1, 4, 9), (x * 1.2, -3, 10.4), (x * 1.3, -9 - abs(k - 2.5), 12)]
            q.put(q.chain(pts, (1.3, 1.7, 1.7, 1.5, .8)), RB[k])
    tail(m, [(0, -8, 0), (0, 4, 9)], (2, 2), W, (0, 21, 12), extra=flow, pad=9)
    return finish(m)


ALL = dict(Raptor=raptor, Triceratops=trike, TRex=trex, Dragon=dragon, Unicorn=unicorn)
