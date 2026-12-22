"""Meadow herd: Chicken, Pig, Sheep, Goat, Cow."""
import math

import numpy as np

from kit import BLACK, WHITE, curve, eyes, finish, leg, tail
from vox import Model, mix, mul, pack, rgb, smin


def chicken():
    m = Model("Chicken", .24)
    W, W2, RED, YEL = "fbf6ea", "e9dfca", "e8362f", "ffb01f"
    b = m.part("Body", (-9, 3, -10), (9, 20, 12), (0, 5, 0))
    d = b.ell((0, 10.5, 0), (7.2, 6.2, 8.2))
    d = smin(d, b.ell((0, 12.5, -5), (5.2, 6.0, 4.6)), 3)
    d = smin(d, b.ell((0, 13, 7), (4.6, 4.2, 4.0)), 3)
    b.put(d, W)
    b.paint(b.Y < 7, W2)
    b.paint((np.abs(b.Z - 9.5) < 2) & (b.Y > 14), W2)
    h = m.part("Head", (-6, 13, -14), (6, 32, 1), (0, 16, -5), "Body")
    h.put(smin(h.ell((0, 21.5, -6), (4.8, 5.4, 4.8)), h.cap((0, 14, -4.5), (0, 20, -5.6), 3.9, 3.8), 2), W)
    h.put(h.box2(0, 1, 25, 30, -9, -2) & ((h.Y < 28) | ((h.Z > -8) & (h.Z < -3))), RED, True)
    h.cut(h.box2(0, 1, 27, 31, -7, -6) | h.box2(0, 1, 28, 31, -4, -3))
    h.put(h.box2(0, 2, 18, 21, -14, -10), YEL, True)
    h.paint(h.box2(0, 2, 18, 19, -14, -10), "f08a14", True)
    h.put(h.box2(0, 1, 15, 18, -12, -10), RED, True)
    eyes(m, 1, 21, -10, 3, 3, lid=W2, brow="b7362f")
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        w = m.part(nm, (4 if s > 0 else -11, 4, -7), (11 if s > 0 else -4, 17, 10), (6.6 * s, 13.5, -2), "Body")
        w.put(w.ell((7.7 * s, 10.5, .5), (1.6, 4.0, 6.2)), W2)
        w.paint((w.Y < 9) & (np.floor(w.Z / 2) % 2 == 0), mul(W2, .9))
        w.cut((w.Y < 8) & (np.floor(w.Z / 2) % 2 == 0))
    p = leg(m, "LegB", 3, 0, 6, 2, 2, YEL, "f08a14", 0)
    p.put(p.box(1, 5, 0, 1, -4, 1) & ((np.abs(p.X - 3) > 1) | (p.Z > -3)), "f08a14", True)
    p.put(p.box(2, 4, 0, 1, -5, 2), "f08a14", True)

    def fan(q, P, at):
        for k, a in enumerate((-46, -23, 0, 23, 46)):
            r = math.radians(a)
            L = 12 - abs(a) * .05
            tip_ = (math.sin(r) * L * .8, math.cos(r) * L, 5.5)
            q.put(q.cap((0, 0, 0), tip_, 1.3, 2.3) + np.where(np.abs(q.Z - q.Y * .45) > 1.3, 9, 0), W if k % 2 else W2)
            q.paint(q.ell(tip_, (2.6, 3.0, 4)), RED if k % 2 == 0 else "ff7a2a")
    t = tail(m, [(0, 0, 0), (0, 2, 1)], (1.5, 1.5), W, (0, 14.5, 9), extra=fan, pad=15)
    return finish(m)


def pig():
    m = Model("Pig", .28)
    P, P2, SN, D = "f7a3b0", "ef8b9d", "ff8fa3", "c95f77"
    b = m.part("Body", (-10, 3, -13), (10, 21, 14), (0, 7, 0))
    d = b.ell((0, 11.5, 1), (8.6, 7.4, 11.2))
    d = smin(d, b.ell((0, 12, -7), (7.6, 7.0, 5.6)), 3)
    b.put(d, P)
    b.paint(b.ell((4, 15, 5), (4, 5, 4.4)), P2)
    b.paint(b.Y < 7, mul(P, .93))
    h = m.part("Head", (-10, 5, -24), (10, 24, -7), (0, 12.5, -10), "Body")
    h.put(h.rbox((0, 13, -14), (6.6, 6, 5), 2.6), P)
    h.put(h.rbox((0, 11, -20), (3.4, 2.6, 2.6), 1.0), SN)
    h.paint(h.box2(1, 2, 10, 12, -23, -22), D, True)
    h.paint(h.box2(0, 4, 8, 9, -21, -18), D, True)
    for s in (1, -1):
        h.put(h.chain([(4.5 * s, 18, -13), (6.5 * s, 21, -13.5), (7.6 * s, 19, -16)], (1.9, 1.7, .9)), P2)
        h.paint(h.ell((5 * s, 11, -19), (1.4, 1.4, 1.4)), "ff7f97", True)
    eyes(m, 2, 13, -19, 3, 3, lid=P2, brow="a33f58")
    leg(m, "LegF", 5, -7, 7, 4, 4, P, D, 2)
    leg(m, "LegB", 5, 8, 7, 4, 4, P, D, 2)
    tail(m, curve("curl", 13, 40, 1.15), (1.25, .95), "ff8fa3", (0, 14.5, 12), pad=3)
    return finish(m)


def sheep():
    m = Model("Sheep", .28)
    W, W2, F, F2 = "fffaf0", "f3ebdf", "4b4450", "393340"
    b = m.part("Body", (-13, 4, -14), (13, 26, 16), (0, 8, 0))
    d = b.ell((0, 14, 1), (8.6, 7.4, 10.8))
    b.put(d, W)
    rng = np.random.RandomState(4)
    for i in range(80):
        a, e = rng.uniform(0, 2 * math.pi), rng.uniform(-.55, 1.0)
        c = (8.6 * math.cos(e) * math.cos(a), 14 + 7.2 * math.sin(e), 1 + 10.8 * math.cos(e) * math.sin(a))
        r = rng.uniform(2.0, 3.0)
        b.put(b.ell(c, (r, r, r)), W if i % 3 else W2)
    h = m.part("Head", (-11, 9, -25), (11, 28, -8), (0, 16, -11), "Body")
    h.put(h.rbox((0, 16, -16), (4.6, 5.4, 5.2), 2.2), F)
    h.put(h.rbox((0, 13.5, -21), (3.2, 2.8, 2.0), 1.2), F2)
    h.paint(h.box2(1, 2, 14, 15, -24, -22), "1f1b26", True)
    for s in (1, -1):
        h.put(h.chain([(4.4 * s, 18, -14), (8.8 * s, 16.4, -13.5)], (1.7, 1.2)), F)
    for i in range(26):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0, 4.0)
        h.put(h.ell((r * math.cos(a), 21.5 + rng.uniform(-.6, 1.2), -14 + r * math.sin(a)), (2.1, 2.1, 2.1)), W if i % 3 else W2)
    eyes(m, 1, 16, -21, 3, 3, lid=F2, brow="201c28")
    leg(m, "LegF", 5, -7, 8, 3, 3, F, "1f1b26", 2)
    leg(m, "LegB", 5, 8, 8, 3, 3, F, "1f1b26", 2)

    def puff(q, P_, at):
        for i in range(30):
            v = rng.normal(size=3)
            v = v / np.linalg.norm(v) * np.array((2.6, 2.8, 2.6))
            q.put(q.ell((v[0], v[1] + 4.6, v[2] + 4.6), (1.8, 1.8, 1.8)), W if i % 3 else W2)
        q.put(q.ell((0, 4.6, 4.6), (2.9, 3.1, 2.9)), W)
    tail(m, [(0, 0, 0), (0, 3, 3.4)], (2.2, 2.4), W, (0, 17, 10.5), extra=puff, pad=13)
    return finish(m)


def goat():
    m = Model("Goat", .28)
    C, C2, H, HD, BE = "e9dcc4", "b98f63", "8d8a86", "6b6763", "fff6e2"
    b = m.part("Body", (-9, 6, -13), (9, 26, 15), (0, 10, 0))
    d = b.ell((0, 15, 1), (6.6, 6.2, 11.2))
    d = smin(d, b.ell((0, 16.5, -8), (5.4, 6.4, 4.8)), 3)
    b.put(d, C)
    b.paint(b.ell((0, 20, 2), (5.0, 3.6, 9)), C2)
    b.paint(b.Y < 11, mul(C, .93))
    h = m.part("Head", (-10, 8, -28), (10, 38, -4), (0, 19, -10), "Body")
    h.put(h.cap((0, 17, -9), (0, 24, -13), 4.4, 3.8), C)
    h.put(h.rbox((0, 26, -15), (4.4, 4.4, 4.8), 2.0), C)
    h.put(h.rbox((0, 23.6, -20.5), (2.9, 2.7, 3.2), 1.2), BE)
    h.paint(h.box2(1, 2, 24, 25, -25, -23), "6d4d3c", True)
    h.paint(h.box2(0, 3, 22, 23, -24, -20), "8a6a52", True)
    h.put(h.chain([(0, 21, -20), (0, 17, -20.5), (0, 13.5, -19.5)], (1.8, 1.5, .7)), BE)
    h.paint(h.box2(0, 1.5, 24, 32, -20, -10), C2)
    for s in (1, -1):
        h.put(h.chain([(2.4 * s, 29, -14.5), (3.0 * s, 33.5, -12.5), (3.8 * s, 35, -8.5), (4.6 * s, 33.5, -5.5)], (1.7, 1.5, 1.2, .7)), H)
        h.put(h.chain([(4 * s, 26.5, -12.5), (8.6 * s, 25, -12)], (1.4, .9)), C2)
    h.paint((np.floor((h.Y * .7 + h.Z) / 2) % 2 == 0) & (h.Y > 30.5), HD)
    eyes(m, 1, 25, -20, 3, 3, lid="d2bd97", brow="6b4a30", iris="d99a1e")
    leg(m, "LegF", 4, -7, 10, 3, 3, C, "4d4744", 2, sock=C2, sock_h=5)
    leg(m, "LegB", 4, 8, 10, 3, 3, C, "4d4744", 2, sock=C2, sock_h=5)

    def tuft(q, P_, at):
        q.put(q.chain([(0, 5, 2.4), (0, 11.5, 3.4)], (2.9, .9)), BE)
        q.paint(q.Y > 9, C2)
    tail(m, [(0, 0, 0), (0, 5, 2.4)], (2.3, 2.8), C2, (0, 18, 11), extra=tuft, pad=10)
    return finish(m)


def cow():
    m = Model("Cow", .32)
    W, K, PK, HO, D = "fdf8f0", "2e2b33", "f7a9ad", "f0e2c0", "4a4048"
    b = m.part("Body", (-11, 5, -15), (11, 28, 17), (0, 10, 0))
    d = b.rbox((0, 16.5, 1), (8.4, 7.4, 13.4), 5.6)
    d = smin(d, b.ell((0, 17, -9), (7.6, 7.2, 5.5)), 2)
    b.put(d, W)
    for c, r in (((7, 19, -6), (5, 5.4, 4.6)), ((-8, 16, 3), (4.6, 6, 5.2)), ((2, 24, 7), (6, 4, 4.6)), ((8, 15, 11), (4, 5, 4)), ((-4, 24, -10), (4.4, 4, 3.6)), ((-7, 20, 13), (4, 4, 3))):
        b.paint(b.ell(c, r), K)
    b.put(b.ell((0, 9, 7), (3.4, 2.4, 3.2)), PK)
    h = m.part("Head", (-12, 9, -29), (12, 34, -9), (0, 20, -12), "Body")
    h.put(h.rbox((0, 21, -17), (5.6, 6.2, 5.2), 2.4), W)
    h.paint(h.box(-9, -1.8, 18, 32, -30, -8), K)
    h.put(h.rbox((0, 17.4, -22.5), (4.8, 3.6, 3.0), 1.5), PK)
    h.paint(h.box2(2, 3, 18, 20, -27, -25), "b5656f", True)
    h.paint(h.box2(0, 4, 15, 16, -26, -22), "b5656f", True)
    for s in (1, -1):
        h.put(h.chain([(5 * s, 23, -15), (9.6 * s, 22, -14.6)], (2.0, 1.4)), K if s < 0 else W)
        h.put(h.chain([(3.4 * s, 27, -15.5), (6.2 * s, 28.4, -15.5), (7 * s, 31.5, -15.5)], (1.5, 1.3, .7)), HO)
    h.put(h.ell((0, 28, -16), (2.6, 1.8, 2.4)), W)
    eyes(m, 1.99, 21, -22, 3, 4, lid="d9cfc0", brow=K)
    leg(m, "LegF", 5, -8, 10, 4, 4, W, D, 2, sock=K, sock_h=5)
    leg(m, "LegB", 5, 10, 10, 4, 4, W, D, 2)

    def tuft(q, P_, at):
        q.put(q.ell(tuple(P_[-1] + np.array((0, 1.2, 0))), (2.6, 3.6, 2.6)), K)
    tail(m, curve("s", 19), (1.25, 1.05), W, (0, 22, 14), extra=tuft, pad=6)
    return finish(m)


ALL = dict(Chicken=chicken, Pig=pig, Sheep=sheep, Goat=goat, Cow=cow)
