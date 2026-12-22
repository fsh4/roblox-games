"""Jungle herd: Capybara, Crocodile, Gorilla, Tiger."""
import math

import numpy as np

from kit import BLACK, WHITE, curve, eyes, finish, leg, tail
from vox import Model, mix, mul, pack, rgb, smin


def capybara():
    m = Model("Capybara", .3)
    B, B2, B3, D, OR, LF = "b57a45", "9c6538", "c98f58", "4a2f22", "ff9a1f", "4fae3a"
    b = m.part("Body", (-10, 3, -13), (10, 23, 15), (0, 7, 0))
    d = b.ell((0, 12, 1.5), (8.2, 7.6, 11.6))
    d = smin(d, b.ell((0, 12.5, -7), (7, 7, 5)), 3)
    b.put(d, B)
    b.paint(b.Y < 7, B2)
    b.speckle(.05, 2, 3)
    h = m.part("Head", (-9, 7, -28), (9, 34, -8), (0, 15, -11), "Body")
    h.put(h.rbox((0, 16.5, -15), (5.6, 5.2, 5.0), 2.2), B)
    h.put(h.rbox((0, 14.2, -21), (4.8, 3.8, 4.0), 1.8), B3)
    h.paint(h.box2(1, 3, 15, 17, -26, -24), D, True)
    h.paint(h.box2(0, 1, 13, 15, -26, -24) | h.box2(0, 4, 12, 13, -26, -20), D, True)
    for s in (1, -1):
        h.put(h.ell((5 * s, 22, -12.5), (1.7, 1.9, 1.4)), B2)
    h.put(h.ell((0, 24.4, -15.5), (3.2, 3.0, 3.2)), OR)
    h.put(h.box(-1, 1, 27, 28, -17, -15), "5d3a22", True)
    h.put(h.box(1, 4, 27, 28, -17, -15), LF, True)
    eyes(m, 1.99, 18, -20, 3, 3, lid=B2, brow=D)
    leg(m, "LegF", 4.5, -7, 7, 4, 4, B2, D, 2)
    leg(m, "LegB", 4.5, 8, 7, 4, 4, B2, D, 2)

    def nub(q, P, at):
        q.put(q.ell((0, 2.0, 3.2), (2.6, 2.4, 3.0)), B3)
    tail(m, [(0, 0, 0), (0, 1, 2)], (1.8, 2.0), B2, (0, 14, 12), extra=nub, pad=6)
    return finish(m)


def croc():
    m = Model("Crocodile", .36)
    G, G2, G3, CR, D = "58a13e", "437f31", "35682a", "e9e2a6", "22341f"
    b = m.part("Body", (-10, 0, -15), (10, 17, 17), (0, 5, 0))
    d = b.ell((0, 8, 1), (7.8, 5.0, 14))
    b.put(d, G)
    b.paint(b.Y < 5.5, CR)
    for z in range(-10, 14, 4):
        for x in (-3.5, 0, 3.5):
            b.drop(b.box(x - 1, x + 1, 9, 16, z - 1, z + 1), G2, 1 if x else 2)
    b.paint((np.floor(b.Z / 2) % 4 == 0) & (b.Y > 8), G2)
    h = m.part("Head", (-9, 2, -44), (9, 18, -8), (0, 8, -12), "Body")
    h.put(h.rbox((0, 9, -17), (6.4, 4.0, 5.4), 1.8), G)
    h.put(h.rbox((0, 8.6, -29), (4.4, 2.0, 9.0), 1.2), G)
    h.put(h.rbox((0, 9.6, -37), (3.6, 2.2, 2.2), 1.2), G2)
    h.paint(h.box2(1, 2, 11, 13, -40, -36), D, True)
    for s in (1, -1):
        h.put(h.ell((4 * s, 13.5, -17), (2.4, 2.4, 2.8)), G2)
    for z in range(-38, -20, 3):
        h.put(h.box2(3, 4, 5, 7, z, z + 1), WHITE, True)
    j = m.part("Jaw", (-9, 1, -44), (9, 9, -10), (0, 6.5, -18), "Head")
    j.put(j.rbox((0, 5.2, -28), (4.0, 1.6, 9.6), 1.0), G)
    j.paint(j.Y < 5, CR)
    j.paint(j.box2(0, 3, 6, 8, -36, -18), "e2636f", True)
    for z in range(-36, -20, 3):
        j.put(j.box2(3, 4, 6, 8, z, z + 1), WHITE, True)
    eyes(m, 2, 13, -19, 3, 3, lid=G3, brow=D, iris="e6c21c")
    leg(m, "LegF", 7.5, -8, 6, 4, 4, G2, CR, 1, foot=2, foot_colour=G2)
    leg(m, "LegB", 7.5, 9, 6, 4, 4, G2, CR, 1, foot=2, foot_colour=G2)

    def ridges(q, P, at):
        q.paint(q.Y < P[0][1] - 2.0, CR)
        for i in range(1, 11):
            k = P[int(i / 11 * (len(P) - 1))]
            q.drop(q.box(-1, 1, -30, 60, k[2] - 1, k[2] + 1), G3, 2 if i < 8 else 1)
        q.paint((np.floor(q.Z / 2) % 4 == 0) & (q.Y > P[0][1] - 1), G2)
    tail(m, curve("back", 26), (4.6, 1.3), G, (0, 8, 12), extra=ridges, pad=6)
    return finish(m)


def gorilla():
    m = Model("Gorilla", .38)
    K, K2, SV, F, F2 = "3d3b4a", "2f2d3a", "9ba3b3", "6d6675", "57505f"
    b = m.part("Body", (-13, 6, -11), (13, 32, 13), (0, 10, 2))
    d = b.ell((0, 19.5, -2), (9.6, 8.6, 7.4))
    d = smin(d, b.ell((0, 13.5, 5), (7.8, 6.6, 6.6)), 4)
    b.put(d, K)
    b.paint(b.ell((0, 20, 5), (8, 8, 5)) + np.where(b.Z > 1, 0, 9), SV)
    b.paint(b.ell((0, 19, -9), (6, 5, 4)), F2)
    h = m.part("Head", (-9, 16, -21), (9, 41, -2), (0, 25, -7), "Body")
    h.put(h.rbox((0, 28, -11), (5.8, 6.2, 5.2), 2.6), K)
    h.put(h.ell((0, 34, -9), (3.4, 3.4, 4.2)), K)
    h.put(h.rbox((0, 27.6, -15), (4.8, 4.4, 2.4), 1.4), F)
    h.put(h.rbox((0, 24.4, -16.5), (4.4, 2.9, 2.6), 1.4), F)
    h.paint(h.box2(1, 2, 26, 27, -20, -18), "211f2a", True)
    h.paint(h.box2(0, 3, 23, 24, -20, -17), "211f2a", True)
    h.put(h.box2(0, 5, 31, 33, -18, -13), K2)
    for s in (1, -1):
        h.put(h.ell((6.4 * s, 28, -10), (1.3, 1.8, 1.5)), F)
    eyes(m, 1, 28, -17, 3, 3, lid=F2, brow="16151d", iris="a8622c")
    for nm, s in (("LegF", 1),):
        p = m.part("LegF", (4, -1, -14), (17, 29, 2), (9.5, 24, -5), "Body")
        p.put(p.chain([(9.5, 23.5, -5), (10.8, 13, -6), (10.4, 3, -6)], (4.2, 3.4, 3.2)), K)
        p.put(p.rbox((10.4, 2.4, -6.6), (3.2, 2.5, 3.2), 1.2), F2)
        p.cut(p.Y < 0)
    p = m.part("LegB", (1, -1, 0), (11, 14, 13), (5.5, 10, 6), "Body")
    p.put(p.cap((5.5, 9, 6), (5.6, 3, 5.6), 3.6, 3.0), K)
    p.put(p.rbox((5.6, 1.2, 4.4), (3, 1.4, 4), .8), F2)
    p.cut(p.Y < 0)

    def nub(q, P, at):
        q.put(q.ell((0, 2.4, 2.8), (2.8, 2.8, 2.6)), SV)
        q.put(q.ell((0, 5.2, 4.0), (1.6, 2.0, 1.6)), K)
    tail(m, [(0, 0, 0), (0, 2, 2)], (2, 2.2), SV, (0, 15, 10.5), extra=nub, pad=7)
    return finish(m)


def tiger():
    m = Model("Tiger", .34)
    O, O2, W, K = "ff9a35", "ef7f1f", "fff6e8", "2f2430"
    b = m.part("Body", (-9, 5, -14), (9, 25, 16), (0, 9, 0))
    d = b.ell((0, 14, 1), (6.6, 6.0, 12))
    d = smin(d, b.ell((0, 15.4, -8), (6.4, 6.6, 5)), 3)
    d = smin(d, b.ell((0, 14.6, 9), (6.4, 6.2, 5)), 3)
    b.put(d, O)
    b.paint(b.Y < 10, W)
    lim = 11 + 3 * (np.floor(b.Z / 2.0) % 2)
    b.paint((np.floor(b.Z + np.round(np.abs(b.X) * .35)) % 5 < 2) & (b.Y > lim), K)
    h = m.part("Head", (-10, 8, -26), (10, 31, -6), (0, 18, -11), "Body")
    h.put(h.rbox((0, 19, -14.5), (6.4, 5.8, 5.0), 2.4), O)
    h.put(h.rbox2((5, 16, -16), (2.6, 3.0, 3.0), 1.2), W)
    h.put(h.rbox((0, 16.4, -20), (3.6, 2.7, 2.4), 1.2), W)
    h.put(h.box2(0, 2, 18, 20, -24, -21), "e0607a", True)
    h.paint(h.box2(0, 1, 15, 18, -24, -21) | h.box2(0, 3, 14, 15, -24, -20), K, True)
    h.paint(h.box2(0, 1, 22, 26, -21, -8) | (h.box2(2, 3, 23, 26, -21, -8)), K)
    h.paint(h.box2(4, 9, 20, 21, -17, -8) | h.box2(5, 9, 17, 18, -16, -8), K)
    for s in (1, -1):
        h.put(h.ell((5 * s, 25.5, -12), (2.3, 2.5, 1.5)), O)
        h.paint(h.box2(4, 6, 25, 27, -14, -12.6), "f7b6b0", True)
        h.paint(h.box2(3, 8, 27, 30, -14, -10), K)
    eyes(m, 1.99, 19, -20, 3, 3, lid=O2, brow=K, iris="58b23c")
    for nm, z in (("LegF", -8), ("LegB", 9)):
        p = leg(m, nm, 4, z, 9, 4, 4, O, W, 2, foot=1, foot_colour=W)
        p.paint((np.floor(p.Y) % 4 == 0) & (p.Y > 3), K)

    def bands(q, P, at):
        q.paint((np.floor(at * 14) % 2 == 1), K)
        q.paint(at > .93, K)
        q.put(q.ell(tuple(P[-1]), (2.0, 2.2, 2.0)), K)
    tail(m, curve("s", 24), (1.7, 1.5), O, (0, 17, 12.5), extra=bands, pad=5)
    return finish(m)


ALL = dict(Capybara=capybara, Crocodile=croc, Gorilla=gorilla, Tiger=tiger)
