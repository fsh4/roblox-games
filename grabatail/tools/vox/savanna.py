"""Savanna herd: Ostrich, Zebra, Giraffe, Lion, Rhino, Elephant."""
import math

import numpy as np

from critter import blush, curve, face, finish, leg, lift, pom, rb, rb2, tail
from vox import Model, mul


def side(s, a, c):
    return (a, c) if s > 0 else (-c, -a)


def ostrich():
    m = Model("Ostrich", .34)
    K, K2, W, SK, SK2, OR = "38343f", "524c5b", "f6efe2", "f2a797", "d77f73", "f4a236"
    b = m.part("Body", (-9, 9, -11), (9, 28, 14), (0, 12, 0))
    b.put(rb(b, -6, 6, 12, 23, -8, 9, 2.6), K)
    b.put(rb(b, -5, 5, 15, 25, -5, 7, 2), K)
    b.paint((np.floor(b.Z / 2) + np.floor(b.Y / 2)) % 4 == 0, K2)
    b.paint(b.Y < 14, K2)
    h = m.part("Head", (-8, 14, -24), (8, 48, 1), (0, 18, -6), "Body")
    h.put(rb(h, -4, 4, 16, 20, -10, -4, 1.4), W)
    h.put(rb(h, -2, 2, 19, 34, -11, -7), SK)
    h.paint(rb(h, -2, 2, 23, 24, -11, -7) | rb(h, -2, 2, 28, 29, -11, -7), SK2)
    h.put(rb(h, -5, 5, 33, 42, -15, -5, 2), SK)
    h.put(rb(h, -3, 3, 34, 36, -20, -14), OR)
    h.put(rb(h, -2, 2, 36, 37, -19, -14), OR)
    h.paint(rb(h, -3, 3, 34, 35, -20, -14), "d9821c")
    h.paint(rb2(h, 1, 2, 36, 37, -19, -18), "7a3d10", True)
    h.put(rb(h, -3, 3, 41, 43, -12, -6), K)
    h.put(rb(h, -1, 0, 42, 46, -10, -9) | rb(h, 1, 2, 42, 45, -9, -8) | rb(h, -3, -2, 42, 45, -8, -7), K)
    face(m, 1, 37, -15, "M", iris="6b3f8c", brow=K)
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        w = m.part(nm, (5 if s > 0 else -11, 8, -9), (11 if s > 0 else -5, 26, 13), (6 * s, 21, -3), "Body")
        a, c = side(s, 6, 8)
        w.put(rb(w, a, c, 15, 22, -6, 4), K)
        w.put(rb(w, a, c, 14, 20, 0, 8), K)
        for k in range(4):
            w.put(rb(w, a, c, 12 + k % 2, 16, -4 + 3 * k, -2 + 3 * k), W)
        w.put(rb(w, a, c, 15, 19, 8, 11), W)
    p = leg(m, "LegB", 2, 4, 0, 2, 12, SK, r=0)
    p.put(rb(p, 1, 5, 9, 14, -2, 4, 1), K2)
    p.put(rb(p, 1, 5, 5, 7, -1, 3), SK2)
    p.put(rb(p, 1, 3, 0, 2, -4, 2) | rb(p, 4, 5, 0, 2, -2, 2), SK2)

    def plume(q, P, at):
        for k, (a, L, z) in enumerate(((-70, 8, 0), (-42, 11, 1), (-14, 13, 2), (14, 13, 2), (42, 11, 1), (70, 8, 0), (-28, 10, 4), (0, 11, 5), (28, 10, 4))):
            r = math.radians(a)
            t = (math.sin(r) * L * .8, math.cos(r) * L * .85, 3 + z)
            q.put(q.cap((0, 0, 1), t, 1.4, 2.5) < -.1, W if k % 2 else "e4d8c6")
    tail(m, [(0, 0, 0), (0, 2, 1)], (1.8, 1.8), W, (0, 20, 9), extra=plume, pad=15)
    return finish(m)


def zebra():
    m = Model("Zebra", .33)
    W, K, S = "f5f1ea", "2d2a35", "5c5666"
    b = m.part("Body", (-9, 8, -13), (9, 27, 15), (0, 12, 0))
    b.put(rb(b, -6, 6, 11, 22, -8, 11, 2.4), W)
    b.paint((np.floor(b.Z + 40) % 4 < 2) & (b.Y > 13 + (np.floor((b.Z + 40) / 4) % 2)), K)
    h = m.part("Head", (-8, 14, -28), (8, 44, -2), (0, 18, -8), "Body")
    h.put(rb(h, -4, 4, 14, 27, -13, -5, 1.6), W)
    h.paint((np.floor(h.Y) % 4 < 2) & (h.Y < 27), K)
    h.put(rb(h, -7, 7, 25, 36, -18, -7, 2), W)
    h.paint(rb2(h, 4, 8, 26, 28, -14, -6) | rb2(h, 4, 8, 30, 32, -15, -6) | rb2(h, 1, 8, 34, 37, -13, -11) | rb2(h, 2, 8, 34, 37, -17, -15), K)
    h.put(rb(h, -4, 4, 24, 28, -24, -17, 1.2), S)
    h.paint(rb2(h, 2, 3, 26, 27, -24, -23), "17141c", True)
    h.paint(rb(h, -2, 2, 25, 26, -24, -23), "a8606c", True)
    for k in range(9):
        y = 17 + k * 2
        z = -5 if y < 25 else -7
        h.put(rb(h, -1, 1, y, y + 2, z - 1, z + 2), K if k % 2 else W)
    h.put(rb(h, -1, 1, 35, 39, -13, -6) | rb(h, -1, 1, 35, 38, -15, -12), K)
    for s in (1, -1):
        x0, x1 = side(s, 3, 6)
        h.put(rb(h, x0, x1, 35, 40, -11, -9), W)
        h.paint(rb(h, x0, x1, 38, 41, -11, -9), K)
        x0, x1 = side(s, 4, 5)
        h.paint(rb(h, x0, x1, 36, 38, -11, -10), "f0a6a6", True)
    face(m, 2, 28, -18, "L", iris="6d4326", brow=K)
    for nm, z in (("LegF", -7), ("LegB", 7)):
        p = leg(m, nm, 2, 5, z, z + 3, 12, W, K, 2, r=0)
        p.paint((np.floor(p.Y) % 4 < 2) & (p.Y > 2) & (p.Y < 12), K)

    def tuft(q, P, at):
        q.paint((np.floor(at * 12) % 2 == 0), K)
        e = P[-1]
        pom(q, (0, e[1] + 1.5, e[2]), (2, 3.5, 2), 1, K)
        q.put(rb(q, -1, 1, e[1] + 4, e[1] + 7, e[2] - 1, e[2] + 1), K)
    tail(m, curve("s", 17), (1.4, 1.2), W, (0, 18, 10.5), extra=tuft, pad=8)
    return finish(m)


SPOTS = ((0, 0, 3, 3), (4, 1, 3, 2), (8, -1, 2, 3), (1, 5, 2, 3), (5, 5, 3, 3), (9, 4, 3, 2), (0, 9, 3, 2), (4, 10, 2, 2), (8, 8, 2, 3), (3, 13, 3, 2), (7, 13, 3, 3))


def spots(p, colour, m=None, sx=0):
    """rounded square patches on every side of a part"""
    out = np.zeros(p.v.shape, bool)
    for U, V in ((p.Z, p.Y), (p.X, p.Y), (p.Z, p.X)):
        for u, v, w, h in SPOTS:
            uu, vv = (U + 48 + sx) % 12, (V + 48) % 16
            face_ = (uu >= u) & (uu < u + w) & (vv >= v) & (vv < v + h)
            ax = 0 if U is p.Z and V is p.Y else (2 if U is p.X else 1)
            s = p.v > 0
            edge = np.zeros_like(s)
            sl = [slice(None)] * 3
            for d in (1, -1):
                nb = np.roll(s, d, axis=ax)
                sl[ax] = 0 if d > 0 else -1
                nb[tuple(sl)] = False
                edge |= s & ~nb
            out |= face_ & edge
    if m is not None:
        out &= m
    p.paint(out, colour)


def giraffe():
    m = Model("Giraffe", .42)
    Y, B, CR, D, BK = "ffcc58", "b8672e", "fdeec6", "6e4527", "3d2d27"
    b = m.part("Body", (-9, 14, -12), (9, 34, 12), (0, 18, 0))
    b.put(rb(b, -6, 6, 17, 29, -8, 9, 2.4), Y)
    spots(b, B, b.Y > 19)
    b.paint(b.Y < 19, CR)
    h = m.part("Head", (-12, 20, -29), (12, 74, 0), (0, 25, -6), "Body")
    h.put(rb(h, -4, 4, 21, 30, -11, -3, 1.4), Y)
    h.put(rb(h, -3, 3, 28, 50, -11, -5), Y)
    spots(h, B, None, 5)
    h.put(rb(h, -7, 7, 48, 59, -16, -4, 2), Y)
    h.paint(rb2(h, 4, 8, 50, 52, -9, -6) | rb2(h, 4, 8, 54, 56, -12, -9) | rb2(h, 2, 5, 58, 60, -9, -6), B)
    for y in range(28, 49, 2):
        h.put(rb(h, -1, 1, y, y + 2, -5, -3 - (y // 2) % 2), D)
    h.put(rb(h, -4, 4, 47, 52, -22, -15, 1.4), CR)
    h.paint(rb2(h, 2, 3, 50, 51, -22, -21), D, True)
    h.paint(rb(h, -2, 2, 48, 49, -22, -21), "c0705e", True)
    for s in (1, -1):
        x0, x1 = side(s, 2, 4)
        h.put(rb(h, x0, x1, 58, 62, -11, -9), Y)
        x0, x1 = side(s, 1, 5)
        h.put(rb(h, x0, x1, 62, 65, -12, -8, 1), D)
        x0, x1 = side(s, 7, 11)
        h.put(rb(h, x0, x1, 54, 57, -9, -7), Y)
        x0, x1 = side(s, 8, 10)
        h.paint(rb(h, x0, x1, 55, 56, -9, -8), "f0a08c", True)
    blush(h, 5, 6, 50, 52, -16)
    face(m, 2, 52, -16, "L", iris="6d4326", brow=D)
    leg(m, "LegF", 2, 5, -7, -4, 18, Y, BK, 2, sock=CR, sock_h=9)
    leg(m, "LegB", 2, 5, 5, 8, 18, Y, BK, 2, sock=CR, sock_h=9)

    def tuft(q, P, at):
        e = P[-1]
        pom(q, (0, e[1] + 1.5, e[2]), (2, 3.5, 2), 1, BK)
    tail(m, curve("s", 16), (1.4, 1.1), Y, (0, 25, 8.5), extra=tuft, pad=7)
    return finish(m)


def lion():
    m = Model("Lion", .34)
    G, G2, MA, MA2, CR, D = "f4ae46", "dd9034", "a84c20", "7f3417", "fde3b4", "3b2420"
    b = m.part("Body", (-9, 5, -12), (9, 24, 15), (0, 9, 0))
    b.put(rb(b, -6, 6, 8, 19, -8, 11, 2.4), G)
    b.paint(b.Y < 10, CR)
    h = m.part("Head", (-15, 1, -24), (15, 44, 1), (0, 17, -8), "Body")
    h.put(rb(h, -11, 11, 6, 29, -13, -6, 3), MA)
    h.put(rb(h, -9, 9, 8, 27, -7, -2, 3), MA2)
    for a in range(12):
        t = math.radians(a * 30 + 15)
        x, y = math.cos(t) * 11, 17.5 + math.sin(t) * 11.5
        pom(h, (round(x), round(y), -9.5), (2.5, 2.5, 3.5), 1, MA2 if a % 2 else MA)
    h.put(rb(h, -7, 7, 11, 24, -18, -10, 2.2), G)
    h.put(rb(h, -4, 4, 10, 15, -21, -17, 1.2), CR)
    h.put(rb(h, -2, 2, 13, 15, -22, -20), D)
    h.paint(rb(h, -1, 1, 11, 13, -21, -20) | rb(h, -2, 2, 10, 11, -21, -20), D, True)
    h.paint(rb2(h, 2, 3, 12, 13, -21, -20), mul(CR, .8), True)
    for s in (1, -1):
        x0, x1 = side(s, 5, 9)
        h.put(rb(h, x0, x1, 23, 27, -15, -12, 1), G)
        x0, x1 = side(s, 6, 8)
        h.paint(rb(h, x0, x1, 24, 26, -15, -14), "f2a49a", True)
    blush(h, 5, 7, 13, 14, -18, "f58f63")
    face(m, 2, 15, -18, "L", iris="c97a12", brow=MA2)
    lift(m, "Head", 4)
    for nm, z in (("LegF", -7), ("LegB", 7)):
        leg(m, nm, 1, 6, z, z + 4, 9, G, CR, 2, toe=1, toes=3)

    def tuft(q, P, at):
        e = P[-1]
        pom(q, (0, e[1] + 1.5, e[2]), (3, 3.5, 3), 1.4, MA)
        pom(q, (0, e[1] + 5, e[2]), (2, 2, 2), 1, MA2)
    tail(m, curve("s", 21), (1.5, 1.3), G, (0, 15, 10.5), extra=tuft, pad=9)
    return finish(m)


def rhino():
    m = Model("Rhino", .42)
    G, G2, G3, HO, D = "93a0b4", "7d8a9f", "657185", "f3e6c8", "3d4452"
    b = m.part("Body", (-12, 4, -15), (12, 28, 17), (0, 9, 0))
    b.put(rb(b, -8, 8, 7, 22, -9, 13, 2.6), G)
    b.put(rb(b, -9, 9, 9, 24, -10, -3, 2.4), G)
    b.put(rb(b, -9, 9, 9, 23, 5, 13, 2.4), G)
    b.paint(rb(b, -9, 9, 8, 24, -3, -2) | rb(b, -9, 9, 8, 24, 4, 5), G3)
    b.paint(rb2(b, 7, 9, 13, 14, -8, -5) | rb2(b, 7, 9, 17, 18, 7, 10) | rb2(b, 7, 9, 12, 13, 8, 11), G2)
    b.paint(b.Y < 9, G2)
    h = m.part("Head", (-11, 5, -34), (11, 40, -6), (0, 15, -9), "Body")
    h.put(rb(h, -7, 7, 8, 21, -20, -7, 2.4), G)
    h.put(rb(h, -5, 5, 7, 13, -26, -18, 1.6), G2)
    h.paint(rb2(h, 3, 4, 10, 11, -26, -25), D, True)
    h.paint(rb(h, -3, 3, 8, 9, -26, -25), D, True)
    h.put(rb(h, -2, 2, 12, 16, -25, -21), HO)
    h.put(rb(h, -1, 1, 15, 20, -25, -22) | rb(h, -1, 1, 19, 24, -24, -22), HO)
    h.put(rb(h, -1, 1, 12, 15, -21, -20), HO)
    h.put(rb(h, -1, 1, 20, 24, -17, -15), HO)
    for s in (1, -1):
        x0, x1 = side(s, 4, 7)
        h.put(rb(h, x0, x1, 20, 25, -12, -10, 0), G)
        x0, x1 = side(s, 5, 6)
        h.paint(rb(h, x0, x1, 21, 24, -12, -11), "e0a0a6", True)
    blush(h, 5, 7, 11, 13, -20, "c98fa0")
    face(m, 3, 14, -20, "M", iris="4f6f9c", brow=D)
    for nm, z in (("LegF", -8), ("LegB", 7)):
        p = leg(m, nm, 2, 8, z, z + 5, 9, G, None)
        p.paint(rb(p, 2, 8, 0, 2, z - 1, z + 1) & (np.floor(p.X) % 2 == 0), HO, True)

    def tuft(q, P, at):
        e = P[-1]
        pom(q, (0, e[1] + 1, e[2]), (2, 3, 2), 1, D)
    tail(m, curve("s", 16), (1.8, 1.3), G2, (0, 18, 12.5), extra=tuft, pad=7)
    return finish(m)


def elephant():
    m = Model("Elephant", .5)
    G, G2, G3, PK, IV, D = "a3b3c9", "8d9db4", "75849b", "f2a6b4", "fff4dc", "4b5668"
    b = m.part("Body", (-12, 6, -14), (12, 32, 16), (0, 11, 0))
    b.put(rb(b, -9, 9, 9, 27, -9, 13, 3), G)
    b.paint(b.Y < 12, G2)
    b.paint(rb2(b, 8, 10, 15, 16, 1, 4) | rb2(b, 8, 10, 20, 21, 7, 10) | rb2(b, 8, 10, 18, 19, -4, -1), G2)
    h = m.part("Head", (-21, 0, -35), (21, 40, -5), (0, 20, -9), "Body")
    h.put(rb(h, -8, 8, 13, 31, -20, -7, 3), G)
    h.put(rb(h, -5, 5, 30, 33, -17, -9, 1), G)
    T = ((-3, 3, 11, 19, -25, -18), (-3, 3, 7, 14, -27, -21), (-2, 2, 3, 9, -28, -23), (-2, 2, 2, 6, -32, -25), (-2, 2, 4, 8, -34, -30))
    for x0, x1, y0, y1, z0, z1 in T:
        h.put(rb(h, x0, x1, y0, y1, z0, z1, 1), G)
    h.paint((np.floor(h.Y) % 3 == 0) & (h.Z < -20.1) & (h.Y < 18) & (h.A < 4) & (h.Z > -30), G2)
    h.paint(rb(h, -1, 1, 7, 8, -33, -31) | rb(h, -1, 1, 5, 7, -34, -33), PK, True)
    for s in (1, -1):
        x0, x1 = side(s, 7, 18)
        h.put(rb(h, x0, x1, 13, 31, -13, -10, 3) & ~rb(h, *side(s, 14, 19), 12, 16, -14, -9), G)
        x0, x1 = side(s, 9, 16)
        h.paint(rb(h, x0, x1, 16, 29, -13, -12) & ~rb(h, *side(s, 13, 17), 15, 18, -14, -9), PK)
        x0, x1 = side(s, 4, 6)
        h.put(rb(h, x0, x1, 11, 15, -23, -19) | rb(h, x0, x1, 10, 13, -27, -22), IV)
        h.put(rb(h, x0, x1, 11, 14, -29, -26), IV)
    h.put(rb(h, -1, 1, 33, 36, -14, -12) | rb(h, 1, 2, 33, 35, -13, -11) | rb(h, -2, -1, 33, 35, -15, -13), D)
    blush(h, 5, 7, 17, 19, -20, "e39bab")
    face(m, 3, 20, -20, "L", iris="3f6fb0", brow=D)
    for nm, z in (("LegF", -8), ("LegB", 6)):
        p = leg(m, nm, 2, 9, z, z + 6, 12, G, None)
        p.paint((p.Y < 2) & (p.Z < z + 1) & (np.floor(p.X) % 3 != 1), IV, True)
        p.paint((p.Y < 5) & (p.Y > 4), G2)

    def tuft(q, P, at):
        e = P[-1]
        pom(q, (0, e[1] + 1, e[2]), (2, 3.5, 2), 1, D)
    tail(m, curve("s", 18), (1.8, 1.3), G2, (0, 21, 12.5), extra=tuft, pad=7)
    return finish(m)


ALL = dict(Ostrich=ostrich, Zebra=zebra, Giraffe=giraffe, Lion=lion, Rhino=rhino, Elephant=elephant)
