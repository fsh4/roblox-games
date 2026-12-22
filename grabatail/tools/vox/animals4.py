"""Snow herd: Penguin, Fox, Moose, PolarBear, Mammoth."""
import math

import numpy as np

from kit import BLACK, WHITE, curve, eyes, finish, leg, tail
from vox import Model, mix, mul, pack, rgb, smin


def penguin():
    m = Model("Penguin", .28)
    K, K2, W, OR, Y = "2f3550", "242840", "fdfbf4", "ff9a2a", "ffd04a"
    b = m.part("Body", (-9, 1, -9), (9, 20, 10), (0, 3, 0))
    b.put(b.ell((0, 10, 0), (7.2, 9.0, 6.6)), K)
    b.paint(b.ell((0, 9, -5), (5.4, 7.6, 4.4)), W)
    b.cut(b.Y < 1)
    h = m.part("Head", (-8, 14, -13), (8, 31, 8), (0, 17, 0), "Body")
    h.put(h.rbox((0, 21.5, -1), (6.0, 5.4, 5.4), 2.8), K)
    h.paint(h.box2(0, 5, 16, 24, -8, -4.0), W)
    h.paint(h.box2(0, 1, 22, 25, -8, -4), K)
    h.put(h.box2(0, 2, 19, 21, -10, -6), OR, True)
    h.paint(h.box2(0, 2, 19, 20, -10, -6), "e07d14", True)
    h.paint(h.box2(4, 7, 17, 20, -4, 3), Y)
    eyes(m, 1, 20.99, -6, 3, 3, lid="d8dbe6", brow=K2)
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        w = m.part(nm, (4 if s > 0 else -13, 2, -5), (13 if s > 0 else -4, 18, 6), (6.6 * s, 15.5, 0), "Body")
        w.put(w.chain([(6.8 * s, 15, 0), (8.6 * s, 10, .5), (9.6 * s, 5, 1)], (1.8, 1.9, 1.0)), K2)
    p = m.part("LegB", (-1, -1, -8), (7, 6, 4), (3, 4, 0), "Body")
    p.put(p.box(1.9, 4.1, 0, 5, -1, 2), OR)
    p.put(p.box(1, 5, 0, 1.5, -5, 2), OR, True)
    p.cut((p.Z < -4) & ((p.X > 1.9) & (p.X < 2.9)))

    def wedge(q, P, at):
        q.put(np.maximum(np.maximum(q.A - 3.4 + q.Z * .16, np.abs(q.Y + q.Z * .28 - .5) - 1.2), np.maximum(-q.Z - .2, q.Z - 11)), K)
        q.paint(q.Z > 8, K2)
    tail(m, [(0, 0, 0), (0, 0, 2)], (1.6, 1.6), K, (0, 5, 5.5), extra=wedge, pad=12)
    return finish(m)


def fox():
    m = Model("ArcticFox", .27)
    W, W2, P, D = "f7fbff", "d9e6f2", "ffb3c0", "39465e"
    b = m.part("Body", (-8, 5, -12), (8, 22, 13), (0, 9, 0))
    d = b.ell((0, 13, 1), (5.6, 5.2, 9.6))
    d = smin(d, b.ell((0, 13.6, -6), (5.6, 6.2, 4.4)), 3)
    b.put(d, W)
    b.paint(b.Y < 10, W2)
    h = m.part("Head", (-9, 9, -26), (9, 35, -5), (0, 17, -9), "Body")
    h.put(h.rbox((0, 19, -12.5), (6.0, 5.2, 4.6), 2.4), W)
    h.put(h.rbox2((5, 16.6, -13), (2.6, 2.8, 2.6), 1.2), W2)
    h.put(h.rbox((0, 16.8, -18), (2.6, 2.2, 3.2), 1.0), W)
    h.put(h.box2(0, 1, 17, 19, -23, -21), D, True)
    h.paint(h.box2(0, 2, 15, 16, -22, -17), D, True)
    for s in (1, -1):
        for i in range(8):
            w = 2.6 * (1 - i / 8.5)
            h.put((np.abs(h.X - (4 + i * .12) * s) < w) & (np.abs(h.Y - 23.5 - i) < .6) & (np.abs(h.Z + 11.5) < 1.1), W if i < 6 else D)
            if 1 < i < 6:
                h.paint((np.abs(h.X - (4 + i * .12) * s) < w - .9) & (np.abs(h.Y - 23.5 - i) < .6) & (h.Z < -11.9) & (h.Z > -13), P, True)
    eyes(m, 1.99, 18, -17, 3, 3, lid=W2, brow=D, iris="3aa0e8")
    leg(m, "LegF", 3.5, -6, 9, 3, 3, W, D, 0, sock=D, sock_h=4)
    leg(m, "LegB", 3.5, 7, 9, 3, 3, W, D, 0, sock=D, sock_h=4)

    def bush(q, P_, at):
        q.put(q.chain([(0, 2, 3), (0, 8, 7), (0, 14, 6.4), (0, 18, 3)], (2.2, 4.4, 3.8, 1.2)), W)
        q.paint(q.Y > 14 + np.round(np.sin(q.X * 1.4)), D)
        q.paint((q.Y < 6), W2)
    tail(m, [(0, 0, 0), (0, 2, 3)], (1.4, 2), W, (0, 14, 9.5), extra=bush, pad=18)
    return finish(m)


def moose():
    m = Model("Moose", .4)
    B, B2, B3, AN, AN2, D = "7d5236", "643f29", "97694a", "e3c18a", "c9a06a", "35241c"
    b = m.part("Body", (-10, 9, -15), (10, 35, 16), (0, 13, 0))
    d = b.ell((0, 20, 1), (7.2, 7.2, 12.4))
    d = smin(d, b.ell((0, 23.5, -8), (7, 8, 5.4)), 3)
    b.put(d, B)
    b.paint(b.Y < 15.5, B2)
    h = m.part("Head", (-23, 13, -31), (23, 50, -6), (0, 25, -11), "Body")
    h.put(h.cap((0, 25, -11), (0, 29, -15), 4.8, 4.0), B)
    h.put(h.rbox((0, 30.5, -17), (4.2, 4.2, 4.6), 1.8), B)
    h.put(h.rbox((0, 27.4, -23), (3.6, 3.6, 4.2), 1.7), B3)
    h.put(h.rbox((0, 26.4, -26.6), (4.2, 3.2, 2.4), 1.6), B3)
    h.paint(h.box2(2, 3, 27, 29, -30, -27), D, True)
    h.paint(h.box2(0, 4, 24.4, 25.4, -30, -24), D, True)
    h.put(h.chain([(0, 25, -21), (0, 20, -20.5), (0, 17, -20)], (1.8, 1.7, 1.0)), B2)
    for s in (1, -1):
        h.put(h.chain([(4 * s, 32, -14.5), (8 * s, 32, -13.5)], (1.5, 1.0)), B2)
        h.put(h.chain([(3 * s, 34, -16), (8 * s, 36, -15)], (1.3, 1.4)), AN2)
        palm = np.maximum(h.ell((13.5 * s, 40, -14), (6.2, 5.4, 6)), np.abs(h.Z + 14.5) - 1)
        h.put(palm, AN)
        for i, x in enumerate((8.5, 12, 15.5, 19)):
            h.put(h.cap((x * s, 41, -14.5), ((x + 1.2 * (i - .5)) * s, 47.5 - i * 1.1, -14.5), 1.1, .7), AN)
        h.put(h.cap((8 * s, 37, -15), (7 * s, 40, -20), 1.2, .7), AN)
    eyes(m, 1.99, 31, -21, 3, 4, lid=B2, brow=D)
    leg(m, "LegF", 4.5, -8, 15, 4, 4, B2, D, 3)
    leg(m, "LegB", 4.5, 9, 15, 4, 4, B2, D, 3)

    def nub(q, P, at):
        q.put(q.chain([(0, 1, 1), (0, 5, 4.5), (0, 8.5, 4.5)], (2.2, 2.8, 1.2)), B3)
        q.paint(q.Z > 5.2, "f4e4cb")
    tail(m, [(0, 0, 0), (0, 2, 2)], (1.8, 2), B, (0, 23, 12.5), extra=nub, pad=11)
    return finish(m)


def bear():
    m = Model("PolarBear", .4)
    W, W2, D = "fbfbf5", "e3e6ea", "2d3340"
    b = m.part("Body", (-12, 4, -15), (12, 28, 17), (0, 9, 0))
    d = b.ell((0, 15, 1), (9.2, 8.2, 13))
    d = smin(d, b.ell((0, 17, -8), (8.4, 8, 5.6)), 3)
    b.put(d, W)
    b.paint(b.Y < 9, W2)
    h = m.part("Head", (-10, 9, -30), (10, 32, -8), (0, 19, -12), "Body")
    h.put(h.rbox((0, 20, -16.5), (6.4, 5.8, 5.4), 2.6), W)
    h.put(h.rbox((0, 17.4, -22.6), (3.8, 2.9, 3.2), 1.3), W2)
    h.put(h.box2(0, 2, 19, 21, -27, -24), D, True)
    h.paint(h.box2(0, 1, 15.5, 19, -27, -23) | h.box2(0, 3, 15, 16, -27, -22), D, True)
    for s in (1, -1):
        h.put(h.ell((5.2 * s, 26, -14), (2.2, 2.2, 1.6)), W)
        h.paint(h.box2(4, 6, 25, 27, -16, -14.8), "f2b8bd", True)
    eyes(m, 1.99, 20, -22, 3, 3, lid=W2, brow=D)
    leg(m, "LegF", 5.5, -8, 10, 5, 5, W, D, 0, foot=1, foot_colour=W2)
    leg(m, "LegB", 5.5, 9, 10, 5, 5, W, D, 0, foot=1, foot_colour=W2)
    for n in ("LegF", "LegB"):
        p = m.parts[n]
        zf = p.pivot[2] - 2.5
        p.paint((p.Y < 1) & (p.Z < zf) & (np.floor(p.X) % 2 == 0), D, True)

    def nub(q, P, at):
        q.put(q.ell((0, 2.6, 3.4), (3.2, 3.2, 3.2)), W)
    tail(m, [(0, 0, 0), (0, 2, 2)], (2, 2.4), W, (0, 18, 13), extra=nub, pad=7)
    return finish(m)


def mammoth():
    m = Model("Mammoth", .52)
    B, B2, B3, IV, SK, D = "8a5230", "6f3f25", "a5683f", "fff0cf", "b98263", "2f1f18"
    b = m.part("Body", (-13, 3, -16), (13, 38, 17), (0, 11, 0))
    d = b.ell((0, 19, 1), (10.2, 9.8, 13))
    d = smin(d, b.ell((0, 25, -8), (9, 9, 6.4)), 4)
    b.put(d, B)
    fr = 9.0 + 2.6 * hash_wave(b.X, b.Z)
    skirt = (b.ell((0, 19, 1), (10.4, 40, 13.2)) < 0) & (b.ell((0, 19, 1), (8.4, 40, 11.2)) > 0) & (b.Y < 19) & (b.Y > fr)
    b.put(skirt, B2)
    b.paint((np.floor(b.X + b.Z) % 4 == 0) & (b.Y < 22), B3)
    h = m.part("Head", (-14, 0, -42), (14, 48, -8), (0, 27, -13), "Body")
    h.put(h.ell((0, 28, -16.5), (7.6, 8.6, 6.6)), B)
    h.put(h.ell((0, 37, -14.5), (5.2, 4.8, 5.0)), B2)
    h.put(h.ell((0, 41.5, -14), (2.6, 2.6, 2.8)), B3)
    h.put(h.chain([(0, 25, -21), (0, 19, -25), (0, 12, -26), (0, 6, -26), (0, 3.6, -30), (0, 6, -33)], (3.7, 3.2, 2.7, 2.3, 2.0, 1.8)), SK)
    h.paint((np.floor(h.Y) % 3 == 0) & (h.Z < -23) & (h.Y < 21), mul(SK, .86))
    for s in (1, -1):
        h.put(np.maximum(h.ell((9.0 * s, 28, -13), (3.6, 5.0, 4)), np.abs(h.Z + 13) - 1), B2)
        h.put(h.chain([(4.6 * s, 21, -21), (8.0 * s, 13, -26), (9.4 * s, 9, -33), (7.4 * s, 12, -38), (4.4 * s, 17, -39)], (1.9, 1.8, 1.6, 1.2, .7)), IV)
    h.put(h.box2(0, 6, 31, 33, -24, -18), B2)
    eyes(m, 2.99, 26.99, -22, 3, 3, lid=B2, brow=D)
    leg(m, "LegF", 5.5, -8, 12, 7, 7, B2, IV, 1)
    leg(m, "LegB", 5.5, 9, 12, 7, 7, B2, IV, 1)

    def tuft(q, P, at):
        q.put(q.ell(tuple(P[-1] + np.array((0, 1, 0))), (2.8, 4.0, 2.8)), B2)
    tail(m, curve("s", 18), (2.0, 1.5), B, (0, 24, 13), extra=tuft, pad=7)
    return finish(m)


def hash_wave(x, z):
    return np.sin(x * 1.3 + z * .7) * .5 + np.sin(z * 1.7 - x * .4) * .5


ALL = dict(Penguin=penguin, ArcticFox=fox, Moose=moose, PolarBear=bear, Mammoth=mammoth)
