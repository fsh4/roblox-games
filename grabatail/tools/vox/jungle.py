"""Jungle herd: Capybara, Peacock, Red Panda, Crocodile, Gorilla, Tiger."""
import math

import numpy as np

from critter import WHITE, blush, curve, face, finish, leg, lift, pom, rb, rb2, tail
from savanna import side
from vox import Model, mul


def capybara():
    m = Model("Capybara", .32)
    B, B2, B3, D, OR, LF = "b97f4a", "98633a", "cf9a63", "4a2f22", "ff9a1f", "4fae3a"
    b = m.part("Body", (-10, 2, -12), (10, 22, 15), (0, 6, 0))
    b.put(rb(b, -7, 7, 4, 17, -8, 11, 2.8), B)
    b.paint(b.Y < 7, B2)
    b.paint(rb2(b, 6, 8, 12, 13, -4, -1) | rb2(b, 6, 8, 9, 10, 3, 6) | rb2(b, 6, 8, 13, 14, 7, 9), B2)
    h = m.part("Head", (-10, 5, -26), (10, 34, -4), (0, 12, -8), "Body")
    h.put(rb(h, -6, 6, 8, 20, -17, -6, 2), B)
    h.put(rb(h, -5, 5, 7, 14, -22, -16, 1.6), B3)
    h.paint(rb2(h, 1, 3, 11, 13, -22, -21), D, True)
    h.paint(rb(h, -1, 1, 9, 11, -22, -21) | rb(h, -3, 3, 8, 9, -22, -21), D, True)
    for s in (1, -1):
        x0, x1 = side(s, 4, 7)
        h.put(rb(h, x0, x1, 19, 22, -11, -9), B2)
    pom(h, (0, 22.5, -12), (3, 2.5, 3), 1.4, OR)
    h.put(rb(h, -1, 1, 24.9, 26, -13, -11), "5d3a22")
    h.put(rb(h, 1, 4, 25, 26, -13, -11), LF)
    face(m, 2, 15, -17, "S", iris="6d4326", brow=D)
    leg(m, "LegF", 2, 6, -7, -3, 6, B2, D, 2)
    leg(m, "LegB", 2, 6, 6, 10, 6, B2, D, 2)

    def nub(q, P, at):
        pom(q, (0, 2, 3), (2.5, 2.5, 2.5), 1.2, B3)
    tail(m, [(0, 0, 0), (0, 1, 2)], (1.8, 2.0), B2, (0, 12, 11), extra=nub, pad=6)
    return finish(m)


def peacock():
    m = Model("Peacock", .32)
    A, A2, G, G2, GD, W, D = "2f6fe0", "1f4fb0", "2fae6e", "1f8655", "ffcf3a", "f4efe4", "2b2a38"
    b = m.part("Body", (-8, 6, -11), (8, 24, 13), (0, 9, 0))
    b.put(rb(b, -5, 5, 8, 18, -7, 8, 2.4), A)
    b.put(rb(b, -4, 4, 10, 19, -8, 0, 2), A)
    b.paint((b.Z > 2) & (b.Y > 11), G)
    b.paint(b.Y < 10, A2)
    h = m.part("Head", (-8, 13, -22), (8, 46, 1), (0, 16, -5), "Body")
    h.put(rb(h, -3, 3, 14, 27, -10, -4, 1.2), A)
    h.put(rb(h, -6, 6, 25, 35, -14, -4, 2), A)
    h.paint(rb2(h, 1, 6, 27, 28, -14, -12), W)
    h.put(rb(h, -2, 2, 27, 29, -17, -13), GD)
    h.paint(rb(h, -2, 2, 27, 28, -17, -13), "e69a1f")
    for x, y in ((0, 41), (3, 40), (-3, 40)):
        t = 0 if x == 0 else (1 if x > 0 else -1)
        h.put(rb(h, t - .5 - .5, t + .5 + .5, 34, y - 1, -9, -8), G2)
        h.put(rb(h, x - 1, x + 1, y - 2, y, -10, -7), GD)
        if x:
            h.put(rb(h, min(t, x) - .5, max(t, x) + .5, y - 3, y - 2, -9, -8), G2)
    blush(h, 4, 5, 28, 29, -14, "7fb0ff")
    face(m, 2, 29, -14, "M", iris="35c0c8", brow=D)
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        w = m.part(nm, (4 if s > 0 else -9, 6, -7), (9 if s > 0 else -4, 20, 12), (5 * s, 16, -2), "Body")
        a, c = side(s, 5, 7)
        w.put(rb(w, a, c, 11, 17, -5, 4), "c98a4a")
        w.put(rb(w, a, c, 10, 15, -1, 8), "a86f38")
        w.paint((np.floor(w.Z) % 3 == 0) & (w.Y < 14), W)
    p = leg(m, "LegB", 2, 4, 0, 2, 8, "b9aa98", r=0, over=1)
    p.put(rb(p, 1, 5, 0, 1, -3, 2), "9b8c7c")

    def fan(q, P, at):
        """open wheel of eye feathers, two rows"""
        for row, (L, n, z) in enumerate(((21, 11, 3), (14, 8, 2))):
            for k in range(n):
                a = math.radians(-98 + 196 * k / (n - 1))
                tx, ty = math.sin(a) * L, math.cos(a) * L * .96 + 2
                f = (q.cap((0, 0, z), (tx, ty, z), 1.3, 2.7) < -.1) & (np.abs(q.Z - z) < .6)
                q.put(f, G if (k + row) % 2 else G2)
                r = np.maximum(np.abs(q.X - round(tx) - .0), np.abs(q.Y - round(ty) - .0))
                q.put((r < 2) & (np.abs(q.Z - z) < .6), GD)
                q.put((r < 1.1) & (np.abs(q.Z - z) < 1.6), A2)
        q.put(rb(q, -3, 3, -1, 4, 0, 4, 1), G2)
    tail(m, [(0, 0, 0), (0, 1, 1)], (1.6, 1.6), G2, (0, 15, 7), extra=fan, pad=26)
    return finish(m)


def redpanda():
    m = Model("RedPanda", .3)
    R, R2, K, W, CR = "d9622b", "a84420", "3a2a2c", "fbf2e4", "f3d9b8"
    b = m.part("Body", (-9, 3, -12), (9, 21, 14), (0, 7, 0))
    b.put(rb(b, -6, 6, 6, 17, -8, 9, 2.4), R)
    b.paint(b.Y < 9, K)
    h = m.part("Head", (-11, 6, -22), (11, 31, -3), (0, 12, -7), "Body")
    h.put(rb(h, -7, 7, 8, 20, -16, -6, 2.2), R)
    h.paint(rb2(h, 4, 8, 8, 12, -16, -8), W)
    h.paint(rb2(h, 2, 5, 16, 18, -16, -15), W, True)
    h.paint(rb2(h, 4, 5, 11, 13, -16, -15) | rb2(h, 5, 6, 10, 12, -16, -15), R2, True)
    h.put(rb(h, -3, 3, 8, 12, -18, -15, 1), W)
    h.put(rb(h, -1, 1, 10, 12, -19, -17), K)
    h.paint(rb(h, -1, 1, 8, 10, -18, -17), "8a4a3a", True)
    for s in (1, -1):
        x0, x1 = side(s, 4, 8)
        h.put(rb(h, x0, x1, 19, 23, -12, -9, 0) & ~rb(h, *side(s, 7, 9), 22, 24, -13, -8), W)
        x0, x1 = side(s, 5, 7)
        h.paint(rb(h, x0, x1, 19, 22, -12, -11), K, True)
        h.paint(rb(h, *side(s, 4, 8), 19, 24, -11, -8), R)
    face(m, 2, 12, -16, "M", iris="7a4a22", brow=K)
    for nm, z in (("LegF", -7), ("LegB", 5)):
        leg(m, nm, 2, 5, z, z + 4, 7, K, K, 2, toe=1, toes=3, r=0)

    def rings(q, P, at):
        q.paint((np.floor(at * 9) % 2 == 1), CR)
        q.paint(at > .92, K)
    tail(m, curve("flag", 21), lambda t: 1.8 + 2.6 * math.sin(min(1, t * 1.25) * math.pi * .72), R, (0, 13, 8.5), extra=rings, pad=4)
    return finish(m)


def croc():
    m = Model("Crocodile", .37)
    G, G2, G3, CR, D = "5fae43", "468734", "35682a", "ece4a8", "22341f"
    b = m.part("Body", (-11, 0, -15), (11, 18, 17), (0, 5, 0))
    b.put(rb(b, -8, 8, 3, 12, -10, 13, 2.4), G)
    b.paint(b.Y < 5, CR)
    for z in range(-8, 12, 4):
        b.put(rb(b, -1, 1, 11, 14, z, z + 2), G3)
        b.put(rb2(b, 3, 5, 11, 13, z, z + 2), G2)
    b.paint(rb2(b, 7, 9, 8, 10, -6, -4) | rb2(b, 7, 9, 7, 9, 1, 3) | rb2(b, 7, 9, 8, 10, 8, 10), G2)
    h = m.part("Head", (-10, 2, -40), (10, 22, -6), (0, 8, -9), "Body")
    h.put(rb(h, -7, 7, 5, 13, -19, -8, 2), G)
    h.put(rb(h, -5, 5, 7, 11, -33, -18, 1), G)
    h.put(rb(h, -5, 5, 10, 13, -34, -29, 1), G)
    h.paint(rb2(h, 1, 3, 11, 13, -34, -31) & (h.Y > 11.9), D, True)
    h.paint(rb2(h, 1, 3, 11, 12, -34, -33), D, True)
    h.put(rb2(h, 1, 7, 12, 18, -19, -13, 1), G2)
    for z in range(-32, -20, 3):
        h.put(rb2(h, 4, 5, 5, 7, z, z + 1) | rb2(h, 4, 5, 6, 7, z, z + 2), WHITE)
    h.put(rb2(h, 1, 2, 5, 7, -33, -32), WHITE)
    j = m.part("Jaw", (-9, 1, -38), (9, 9, -8), (0, 6, -14), "Head")
    j.put(rb(j, -5, 5, 3, 5, -33, -13, 0), G)
    j.paint(j.Y < 4, CR)
    j.put(rb(j, -3, 3, 5, 6, -31, -15), "e2636f")
    for z in range(-30, -20, 3):
        j.put(rb2(j, 4, 5, 5, 6, z, z + 1), WHITE)
    face(m, 2, 13, -19, "M", iris="f0c81e", brow=D)
    for nm, z in (("LegF", -8), ("LegB", 7)):
        leg(m, nm, 6, 10, z, z + 4, 5, G2, G2, 1, toe=2, toes=3, claw=CR)

    def ridges(q, P, at):
        q.paint(q.Y < np.interp(at, np.linspace(0, 1, len(P)), P[:, 1]) - 1.6, CR)
        for i in range(1, 10):
            k = P[int(i / 10 * (len(P) - 1))]
            z = round(k[2])
            q.drop(rb(q, -1, 1, -30, 60, z - 1, z + 1), G3, 2 if i < 7 else 1)
    tail(m, curve("back", 25), (4.4, 1.6), G, (0, 8, 11), extra=ridges, pad=6)
    return finish(m)


def gorilla():
    m = Model("Gorilla", .38)
    K, K2, SV, F, F2, D = "454253", "343140", "a4acbc", "7a7283", "625b6b", "1c1a24"
    b = m.part("Body", (-13, 6, -11), (13, 32, 13), (0, 10, 2))
    b.put(rb(b, -9, 9, 14, 28, -8, 4, 2.8), K)
    b.put(rb(b, -7, 7, 8, 20, -4, 10, 2.6), K)
    b.paint((b.Z > 0) & (b.Y > 13) & (b.A < 7), SV)
    b.paint(rb2(b, 0, 5, 16, 23, -8, -7) & ~rb(b, 0, 0, 0, 0, 0, 0), F2)
    b.paint(rb(b, -1, 0, 17, 22, -8, -7), K2)
    h = m.part("Head", (-11, 15, -24), (11, 46, 1), (0, 24, -6), "Body")
    h.put(rb(h, -7, 7, 20, 34, -16, -4, 2.4), K)
    h.put(rb(h, -4, 4, 33, 37, -13, -4, 1.4), K)
    h.put(rb(h, -6, 6, 21, 32, -17, -13, 1), F)
    h.put(rb(h, -5, 5, 19, 25, -20, -15, 1.6), F)
    h.paint(rb2(h, 1, 3, 22, 23, -20, -19), D, True)
    h.paint(rb(h, -3, 3, 20, 21, -20, -19), D, True)
    h.put(rb(h, -6, 6, 31, 33, -18, -13, 0), K2)
    for s in (1, -1):
        x0, x1 = side(s, 7, 9)
        h.put(rb(h, x0, x1, 25, 29, -11, -8), F)
    face(m, 1, 27, -17, "M", iris="c0702a", brow=D, white=True)
    p = m.part("LegF", (6, -1, -14), (17, 30, 3), (10.5, 24, -4), "Body")
    p.put(rb(p, 7, 14, 17, 28, -8, 0, 2), K)
    p.put(rb(p, 8, 14, 4, 19, -8, -1, 1.4), K)
    p.put(rb(p, 7, 14, 0, 6, -10, -2, 1.4), F2)
    p.cut(rb(p, 8.9, 10.1, 0, 2, -10, -9) | rb(p, 11.9, 13.1, 0, 2, -10, -9))
    p = m.part("LegB", (0, -1, -1), (11, 14, 14), (5, 10, 6), "Body")
    p.put(rb(p, 2, 8, 2, 13, 2, 9, 1.4), K)
    p.put(rb(p, 2, 8, 0, 3, 0, 9, 1), F2)

    def nub(q, P, at):
        pom(q, (0, 3, 3), (2.5, 2.5, 2.5), 1.2, SV)
        q.put(rb(q, -1, 1, 5, 8, 3, 5), K)
    tail(m, [(0, 0, 0), (0, 2, 2)], (2, 2.2), SV, (0, 14, 9.5), extra=nub, pad=7)
    return finish(m)


def tiger():
    m = Model("Tiger", .35)
    O, O2, W, K = "f9912f", "e0761d", "fdf4e4", "33262e"
    b = m.part("Body", (-9, 5, -13), (9, 24, 15), (0, 9, 0))
    b.put(rb(b, -6, 6, 8, 19, -9, 11, 2.4), O)
    b.paint(b.Y < 10, W)
    for k, z in enumerate(range(-7, 9, 4)):
        low = 12 + 2 * (k % 2)
        b.paint(rb(b, -9, 9, low, 24, z, z + 1) | (rb(b, -9, 9, low + 3, 24, z, z + 2)), K)
    h = m.part("Head", (-11, 6, -24), (11, 32, -4), (0, 14, -8), "Body")
    h.put(rb(h, -7, 7, 11, 24, -18, -7, 2.2), O)
    h.paint(rb2(h, 4, 8, 11, 15, -18, -10), W)
    h.put(rb(h, -4, 4, 10, 15, -21, -17, 1.2), W)
    h.put(rb(h, -2, 2, 13, 15, -22, -20), "e0607a")
    h.paint(rb(h, -1, 1, 11, 13, -21, -20) | rb(h, -2, 2, 10, 11, -21, -20), K, True)
    h.paint(rb2(h, 2, 3, 12, 13, -21, -20), "c9b59a", True)
    h.paint(rb(h, -1, 1, 21, 26, -19, -8) | rb2(h, 2, 3, 22, 26, -18, -9), K)
    h.paint(rb2(h, 5, 8, 19, 20, -16, -8) | rb2(h, 5, 8, 16, 17, -15, -8) | rb2(h, 6, 8, 13, 14, -15, -9), K)
    for s in (1, -1):
        x0, x1 = side(s, 4, 8)
        h.put(rb(h, x0, x1, 23, 27, -14, -11, 1), O)
        h.paint(rb(h, x0, x1, 26, 28, -14, -11), K)
        x0, x1 = side(s, 5, 7)
        h.paint(rb(h, x0, x1, 24, 26, -14, -13), "f7b6b0", True)
    blush(h, 6, 7, 13, 14, -18)
    face(m, 2, 15, -18, "L", iris="58b23c", brow=K)
    for nm, z in (("LegF", -8), ("LegB", 6)):
        p = leg(m, nm, 1, 6, z, z + 4, 9, O, W, 2, toe=1, toes=3)
        p.paint((np.floor(p.Y) == 4) | (np.floor(p.Y) == 7), K)

    def bands(q, P, at):
        q.paint((np.floor(at * 14) % 2 == 1), K)
        q.paint(at > .92, K)
    tail(m, curve("s", 24), (1.7, 1.7), O, (0, 15, 10.5), extra=bands, pad=5)
    return finish(m)


ALL = dict(Capybara=capybara, Peacock=peacock, RedPanda=redpanda, Crocodile=croc, Gorilla=gorilla, Tiger=tiger)
