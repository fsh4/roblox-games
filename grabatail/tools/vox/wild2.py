"""Newcomers of the snow and the dino valley: Walrus, Yeti, Spinosaurus, EggThief, Brachiosaurus."""
import math

import numpy as np

from critter import WHITE, blush, curve, dots, face, finish, leg, pair, pom, rb, rb2, side, tail
from vox import Model, mul


def walrus():
    m = Model("Walrus", .42)
    B, B2, C, T, K = "a8735c", "8b5a47", "e8c9ae", "fff6df", "33232a"
    b = m.part("Body", (-11, -1, -14), (11, 27, 12), (0, 6, 0))
    b.put(rb(b, -8, 8, 1, 18, -10, 8, 4), B)
    b.put(rb(b, -7, 7, 6, 20, -11, -1, 3), B)
    b.paint((b.Y < 5) | (rb(b, -5, 5, 0, 14, -12, -8)), C)
    b.paint(rb2(b, 6, 9, 8, 9, -4, 6) | rb2(b, 6, 9, 11, 12, -1, 8) | rb2(b, 6, 9, 14, 15, -6, 3), B2)
    h = m.part("Head", (-12, 6, -30), (12, 36, -3), (0, 15, -7), "Body")
    h.put(rb(h, -7, 7, 14, 28, -19, -5, 3), B)
    h.put(rb2(h, 0, 6, 14, 20, -24, -17, 2), C)
    h.paint(rb2(h, 1, 6, 15, 19, -25, -23) & ((np.floor(h.X + 40) + np.floor(h.Y)) % 2 == 0), mul(C, .72), True)
    h.put(rb(h, -2, 2, 19, 21, -25, -21), K)
    h.put(rb2(h, 2, 4, 5, 15, -23, -21), T)
    h.paint(rb2(h, 2, 4, 5, 7, -23, -21), "e2d2ac")
    h.put(rb2(h, 6, 9, 15, 16, -22, -21) | rb2(h, 6, 9, 17, 18, -22, -21), WHITE)
    h.paint(rb(h, -4, 4, 27, 29, -14, -9) & (np.floor(h.X + 40) % 2 == 0), B2)
    blush(h, 5, 7, 20, 21, -19, "f28a7e")
    face(m, 2, 21, -19, "M", iris="4a6fb0", brow=B2)

    def fin(w, sx):
        w.put(rb(w, *sx(7, 10), 2, 9, -6, 0, 1), B2)
        w.put(rb(w, *sx(8, 14), 0, 2, -7, 2, .6), B2)
        w.paint(rb(w, *sx(12, 14), 0, 2, -8, 3) & (np.floor(w.Z + 40) % 2 == 0), K)
    pair(m, ("WingR", "WingL"), (5, -1, -9), (16, 11, 5), (7, 8, -3), "Body", fin)
    p = m.part("Hind", (-9, -1, 2), (9, 18, 22), (0, 7, 6), "Body")
    p.put(rb(p, -7, 7, 1, 15, 4, 12, 3), B)
    p.put(rb(p, -5, 5, 1, 11, 9, 17, 2.4), B)
    p.paint(p.Y < 4, C)
    p.paint(rb2(p, 5, 8, 8, 9, 7, 13), B2)

    def fluke(q, P, at):
        e = P[-1]
        for k in range(6):
            q.put(rb2(q, max(0, k - 2), 2 + k * 1.6, e[1] - 1, e[1] + 1, e[2] - 1 + k, e[2] + k), B2 if k < 5 else K)
    tail(m, [(0, 0, 0), (0, 0, 3), (0, .5, 6)], (2.8, 1.6), B, (0, 5, 16), extra=fluke, pad=9)
    return finish(m)


def yeti():
    m = Model("Yeti", .5)
    W, W2, BL, BL2, K, H = "f4fbff", "cfe6f7", "6fb7ea", "4a8fd0", "1d2a44", "ffe3b0"
    b = m.part("Body", (-13, 6, -10), (13, 36, 12), (0, 11, 0))
    b.put(rb(b, -8, 8, 9, 28, -6, 8, 3.4), W)
    b.put(rb(b, -10, 10, 18, 29, -6, 7, 3), W)
    b.paint(rb(b, -5, 5, 12, 25, -8, -4), BL)
    b.paint(rb(b, -1, 1, 14, 24, -8, -4) | rb(b, -5, 5, 18, 19, -8, -4) | rb(b, -4, 4, 15, 16, -8, -4), BL2)
    for k in range(-9, 9, 2):
        y = 7 + (k * k) % 3
        b.put(rb(b, k, k + 2, y, 12, -5, -3) | rb(b, k, k + 2, y + 1, 12, 5, 7), W2)
    b.paint(rb(b, -11, 11, 26, 30, -7, 9), W2)
    h = m.part("Head", (-15, 22, -21), (15, 57, 9), (0, 27, -3), "Body")
    h.put(rb(h, -9, 9, 26, 44, -14, 2, 3.2), W)
    h.paint(rb(h, -7, 7, 28, 40, -15, -10), BL)
    h.put(rb(h, -4, 4, 28, 33, -17, -13, 1), BL)
    h.put(rb(h, -2, 2, 32, 34, -18, -15), BL2)
    h.paint(rb(h, -3, 3, 29, 31, -18, -16), K, True)
    h.put(rb2(h, 1, 3, 28, 31, -18, -16), WHITE)
    for k in range(-8, 8, 2):
        h.put(rb(h, k, k + 2, 41 - abs(k + 1) % 3, 45, -16, -13), W if k % 4 else W2)
        h.put(rb(h, k, k + 2, 24 + abs(k) % 3, 28, -13, -10), W2)
    for x, y in ((-2, 47), (0, 49), (2, 46)):
        h.put(rb(h, x - 1, x + 1, 43, y, -7, -4), W)
    for s in (1, -1):
        h.put(rb(h, *side(s, 8, 12), 37, 41, -9, -5, 1), H)
        h.put(rb(h, *side(s, 11, 14), 39, 46, -9, -5, 1), H)
        h.put(rb(h, *side(s, 12, 14), 45, 51, -8, -6), mul(H, .8))
    blush(h, 5, 7, 32, 33, -14, "a9dcff")
    face(m, 2, 34, -14, "L", iris="1fd0ff", brow=BL2)

    def arm(w, sx):
        w.put(rb(w, *sx(9, 14), 12, 28, -5, 3, 2), W)
        w.put(rb(w, *sx(8, 15), 8, 15, -6, 4, 2.2), W)
        for k in range(4):
            w.put(rb(w, *sx(9 + k, 10 + k), 6 - k % 2, 9, -3, 2), W2)
        w.put(rb(w, *sx(9, 14), 4, 9, -5, 2, 1), BL)
        w.paint(rb(w, *sx(9, 15), 3, 6, -6, -3), K)
    pair(m, ("WingR", "WingL"), (6, 1, -9), (18, 31, 7), (10, 25, -1), "Body", arm)
    leg(m, "LegB", 2, 8, -3, 4, 10, W, BL, 3, toe=3, toes=3, claw=K, r=1.4)

    def fluff(q, P, at):
        for k in range(2, len(P), 4):
            for a in range(5):
                r = a * 1.257 + k
                q.put(q.cap(P[k], (P[k][0] + 5 * math.sin(r), P[k][1] + 5 * math.cos(r), P[k][2] + 2), 1.3, .8) < 0, W2 if a % 2 else W)
        q.paint(at > .85, BL)
    tail(m, curve("s", 15), lambda t: 2.4 + 2.4 * math.sin(math.pi * min(.1 + t * .8, 1)), W, (0, 13, 7), extra=fluff, pad=8)
    return finish(m)


def spino():
    m = Model("Spinosaurus", .5)
    T, T2, O, O2, C, K, W = "2f9e8c", "23786c", "ff8a3c", "e0622a", "f4e2b6", "17302c", "fffaf0"
    b = m.part("Body", (-10, 6, -14), (10, 47, 17), (0, 12, 0))
    b.put(rb(b, -6, 6, 11, 25, -9, 12, 3), T)
    b.paint(rb(b, -4, 4, 10, 22, -10, 13) & ((b.Y < 13) | (b.Z < -8)), C)
    b.paint(rb2(b, 5, 7, 15, 22, -6, 12) & (np.floor(b.Z + 40) % 4 < 2) & (b.Y > 16), T2)
    for z in range(-9, 13):
        t = (z + 9) / 21
        top = 25 + round(17 * math.sin(math.pi * (t * .92 + .06)) ** .8)
        b.put(rb(b, -1, 1, 23, top, z, z + 1), O if z % 3 else O2)
        b.paint(rb(b, -1, 1, top - 2, top, z, z + 1), T2)
        b.paint(rb(b, -1, 1, 27, 27 + (top - 27) * .45, z, z + 1) & (z % 3 != 0), "ffc24a")
    for s in (1, -1):
        b.put(rb(b, *side(s, 5, 7), 12, 17, -10, -7), T2)
        b.put(rb(b, *side(s, 5, 7), 11, 13, -13, -8), T2)
        b.put(rb(b, *side(s, 5, 6), 10, 12, -14, -12), W)
    h = m.part("Head", (-9, 17, -42), (9, 46, -4), (0, 22, -8), "Body")
    h.put(rb(h, -4, 4, 18, 33, -14, -6, 1.8), T)
    h.paint(rb(h, -3, 3, 18, 30, -15, -12), C)
    h.put(rb(h, -7, 7, 28, 40, -22, -9, 2.4), T)
    h.put(rb(h, -4, 4, 28, 34, -36, -20, 1.4), T)
    h.put(rb(h, -4, 4, 28, 33, -39, -33, 1.2), T)
    h.put(rb2(h, 1, 3, 33, 35, -35, -32), T2)
    h.paint(rb2(h, 1, 3, 33, 34, -35, -34), K, True)
    h.put(rb(h, -1, 1, 34, 38, -25, -20), O)
    h.put(rb(h, -1, 1, 39, 42, -20, -14), O2)
    h.paint(rb2(h, 6, 8, 33, 38, -14, -9) & (np.floor(h.Y) % 2 == 0), T2)
    for z in range(-38, -23, 3):
        h.put(rb2(h, 3, 4, 26, 28.5, z, z + 1), W)
    j = m.part("Jaw", (-7, 20, -41), (7, 31, -13), (0, 28, -17), "Head")
    j.put(rb(j, -4, 4, 23, 26, -37, -15, 1), T2)
    j.put(rb(j, -3, 3, 26, 27, -34, -17), "ff6a5a")
    for z in range(-36, -22, 4):
        j.put(rb2(j, 3, 4, 26, 28, z, z + 1), W)
    j.paint(j.Y < 24, C)
    face(m, 2, 34, -22, "L", iris="ffd23c", brow=T2)
    p = leg(m, "LegB", 2, 8, -3, 5, 15, T, None, 2, r=1.6)
    p.cut(rb(p, 2, 8, 0, 6, 2, 6) | rb(p, 2, 8, 0, 3, -6, 6))
    p.put(rb(p, 3, 7, 0, 7, -2, 2), T2)
    p.put(rb(p, 2, 8, 0, 2, -5, 3), T2)
    for x in (2, 4, 6):
        p.put(rb(p, x + .5, x + 1.5, 0, 1, -7, -5), W, True)

    def paddle(q, P, at):
        q.paint((np.floor(at * 12) % 3 == 0) & (q.Y > np.interp(at, np.linspace(0, 1, len(P)), P[:, 1])), T2)
        for k in range(3, len(P)):
            hgt = 3 + 5 * math.sin(math.pi * k / (len(P) + 2))
            q.put(rb(q, -1, 1, P[k][1], P[k][1] + hgt, round(P[k][2]) - 1, round(P[k][2]) + 1), O if k % 3 else O2)
            q.put(rb(q, -1, 1, P[k][1] - hgt * .6, P[k][1], round(P[k][2]) - 1, round(P[k][2]) + 1), O2 if k % 3 else O)
    tail(m, curve("back", 34), (4.2, 1.2), T, (0, 18, 10.5), extra=paddle, pad=9)
    return finish(m)


def eggthief():
    m = Model("EggThief", .36)
    P, P2, Y, O, C, K, E = "b45ccf", "8a3fa8", "ffd84a", "ff8a3c", "f3dcff", "2a1836", "fff4da"
    b = m.part("Body", (-9, 7, -16), (9, 28, 13), (0, 13, 0))
    b.put(rb(b, -5, 5, 11, 21, -8, 9, 2.6), P)
    b.paint(rb(b, -3, 3, 10, 18, -9, 6) & ((b.Y < 13) | (b.Z < -7)), C)
    b.paint(rb2(b, 1, 5, 18, 22, -5, 9) & (np.floor(b.Z + 40) % 4 < 2), P2)
    h = m.part("Head", (-10, 14, -27), (10, 46, -2), (0, 18, -6), "Body")
    h.put(rb(h, -3, 3, 15, 28, -11, -4, 1.4), P)
    h.paint(rb(h, -2, 2, 15, 26, -12, -9), C)
    h.put(rb(h, -7, 7, 25, 37, -17, -5, 2.4), P)
    h.put(rb(h, -3, 3, 25, 28, -21, -16, .8), Y)
    h.put(rb(h, -2, 2, 24, 26, -22, -16), O)
    h.paint(rb2(h, 1, 2, 27, 28, -21, -20), K, True)
    h.put(rb(h, -1, 1, 36, 42, -15, -6), Y)
    h.put(rb(h, -1, 1, 41, 44, -11, -6), O)
    h.put(rb(h, -1, 1, 43, 45, -8, -6), O)
    h.paint(rb2(h, 5, 8, 27, 33, -13, -8) & (np.floor(h.Y) % 2 == 0), P2)
    for k in range(4):
        h.put(rb(h, -1, 1, 19 + k * 2, 21 + k * 2, -5, -2 + k % 2), O if k % 2 else Y)
    blush(h, 5, 7, 27, 28, -17)
    face(m, 2, 28, -17, "L", iris="39d08a", brow=P2)

    def wing(w, sx):
        w.put(rb(w, *sx(5, 7), 13, 19, -8, 0, .8), P)
        w.put(rb(w, *sx(5, 7), 10, 14, -13, -5), P)
        for k in range(5):
            w.put(rb(w, *sx(6, 8), 9 + k, 14 + k, -4 + k * 2, -2 + k * 2), (P2, Y, O, Y, P2)[k])
        w.put(rb(w, *sx(4, 7), 10, 12, -15, -12), K)
    pair(m, ("WingR", "WingL"), (3, 5, -18), (11, 23, 10), (5, 17, -4), "Body", wing)
    b.put(rb(b, -3, 3, 10, 18, -15, -7, 2), E)
    b.paint(rb(b, -3, 3, 10, 18, -16, -9) & ((np.floor(b.X + 40) * 3 + np.floor(b.Y) * 5) % 7 == 0), "7fd6c0")
    p = leg(m, "LegB", 1, 5, -2, 4, 13, P, None, 2, r=1.2)
    p.cut(rb(p, 0, 6, 0, 7, -3, 6))
    p.put(rb(p, 2, 4, 0, 8, 0, 2), O)
    p.put(rb(p, 1, 5, 0, 1, -4, 2), O)
    p.put(rb(p, 1, 2, 0, 1, -6, -4) | rb(p, 4, 5, 0, 1, -6, -4), K, True)

    def plume(q, Q, at):
        e = Q[-1]
        for a, L, c in ((-1.1, 8, O), (-.7, 10, Y), (-.35, 11, O), (0, 12, Y), (.35, 11, O), (.7, 10, Y), (1.1, 8, O)):
            q.put(q.cap(tuple(e), (e[0] + math.sin(a) * L, e[1] + 1.5, e[2] + math.cos(a) * L * .8), 1, 1.5) < -.1, c)
        q.paint((at < .9) & (np.floor(at * 9) % 3 == 0), P2)
    tail(m, curve("back", 16), (2.6, 1.4), P, (0, 17, 8), extra=plume, pad=13)
    return finish(m)


def brachio():
    m = Model("Brachiosaurus", .62)
    G, G2, C, S, K, P = "7fb84e", "5f9638", "f0f0c0", "3f6f2c", "1f2a18", "ff9a8a"
    b = m.part("Body", (-13, 10, -16), (13, 41, 18), (0, 16, 0))
    b.put(rb(b, -9, 9, 14, 32, -12, 13, 4), G)
    b.put(rb(b, -7, 7, 28, 35, -9, 8, 3), G)
    b.paint(b.Y < 18, C)
    b.paint((b.Y < 18) & (np.floor(b.Z + 40) % 3 == 0), mul(C, .88))
    for x, y, z, r in ((8, 27, -4, 2), (8, 24, 5, 2.4), (8, 28, 9, 1.6), (8, 22, -8, 1.6), (4, 34, 0, 2), (3, 34, 6, 1.6), (5, 33, -6, 1.6)):
        b.paint((np.abs(b.A - x) < 2.6) & (np.abs(b.Y - y) < r) & (np.abs(b.Z - z) < r), G2)
    for z in range(-9, 13, 3):
        b.put(rb(b, -1, 1, 31, 36 if -8 < z < 8 else 33.5, z, z + 2), S)
    h = m.part("Head", (-10, 22, -40), (10, 82, -4), (0, 28, -9), "Body")
    h.put(rb(h, -5, 5, 23, 36, -19, -7, 2.4), G)
    h.put(rb(h, -4, 4, 32, 50, -22, -13, 2), G)
    h.put(rb(h, -4, 4, 46, 64, -24, -16, 2), G)
    h.paint(rb(h, -3, 3, 22, 60, -25, -14) & (((h.Z < -17) & (h.Y < 36)) | ((h.Z < -20) & (h.Y < 50)) | (h.Z < -22)), C)
    h.paint((np.floor(h.Y) % 4 == 0) & rb(h, -3, 3, 22, 60, -25, -14) & (((h.Z < -17) & (h.Y < 36)) | ((h.Z < -20) & (h.Y < 50)) | (h.Z < -22)), mul(C, .88))
    h.put(rb(h, -7, 7, 60, 72, -29, -15, 2.6), G)
    h.put(rb(h, -5, 5, 60, 65, -36, -27, 1.6), G)
    h.paint(rb(h, -6, 6, 59, 62, -37, -26), C)
    h.paint(rb(h, -5, 5, 62, 63, -37, -30), S)
    h.put(rb(h, -2, 2, 71, 76, -26, -18, 1.2), G)
    h.put(rb2(h, 1, 3, 75, 77, -25, -22), G2)
    h.paint(rb2(h, 1, 3, 64, 65, -36, -33) | rb2(h, 2, 3, 64, 65, -37, -35), K, True)
    for y, z in ((34, -12), (39, -12), (44, -13), (49, -14), (54, -15), (59, -15)):
        h.put(rb(h, -1, 1, y, y + 2, z - 1, z + 1), S)
    h.paint(rb2(h, 3, 5, 38, 41, -19, -15) | rb2(h, 3, 5, 52, 55, -21, -18), G2)
    h.put(rb(h, 3, 9, 61, 62, -36, -34), "4fae3a")
    h.put(rb(h, 6, 10, 62, 64, -37, -33, .6), "6fd04a")
    blush(h, 5, 7, 64, 65, -29, P)
    face(m, 2, 65, -29, "L", iris="6b4a2c", brow=G2)
    leg(m, "LegF", 3, 9, -11, -5, 17, G, G2, 3, toe=1, toes=3, claw=C)
    leg(m, "LegB", 3, 9, 6, 12, 17, G, G2, 3, toe=1, toes=3, claw=C)

    def under(q, Q, at):
        q.paint(q.Y < np.interp(at, np.linspace(0, 1, len(Q)), Q[:, 1]) - 1.6, C)
        q.paint((np.floor(at * 16) % 3 == 0) & (q.Y > np.interp(at, np.linspace(0, 1, len(Q)), Q[:, 1]) + .8), S)
        q.paint(at > .92, S)
    pts = [(0, 6 * math.sin(t * 2.6) - 10 * t * t, 52 * t) for t in np.linspace(0, 1, 22)]
    tail(m, pts, lambda t: 5 * (1 - t) ** .8 + 1.1, G, (0, 25, 11), extra=under, pad=4)
    return finish(m)


ALL = dict(Walrus=walrus, Yeti=yeti, Spinosaurus=spino, EggThief=eggthief, Brachiosaurus=brachio)
