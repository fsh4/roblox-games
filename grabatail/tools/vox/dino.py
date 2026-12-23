"""Dino Valley: Raptor, Ankylosaurus, Stegosaurus, Triceratops, T-Rex, Dragon. Anywhere, very rare: Unicorn."""
import math

import numpy as np

from critter import WHITE, blush, curve, face, finish, leg, lift, pom, rb, rb2, tail
from savanna import side
from vox import Model, mul


def ridge(q, P, colour, n, upto, flat=False, big=2):
    for i in range(1, n):
        k = P[int(i / n * (len(P) - 1))]
        z = round(k[2])
        q.drop(rb(q, -1, 1, -30, 60, z - 1, z + 1), colour, big if i < upto else 1, flat)


def under(q, P, at, colour, depth):
    q.paint(q.Y < np.interp(at, np.linspace(0, 1, len(P)), P[:, 1]) - depth, colour)


def raptor():
    m = Model("Raptor", .37)
    G, G2, CR, R, D = "35b09d", "21807a", "f4eac2", "ff6b45", "173a3c"
    b = m.part("Body", (-8, 8, -13), (8, 30, 13), (0, 12, 1))
    b.put(rb(b, -5, 5, 13, 23, -8, 9, 2.2), G)
    b.paint(b.Y < 15, CR)
    b.paint(rb(b, -4, 4, 13, 20, -8, -7), CR)
    for z in range(-5, 9, 4):
        b.paint(rb(b, -6, 6, 18, 25, z, z + 1) | rb(b, -6, 6, 20, 25, z, z + 2), G2)
        b.put(rb(b, -1, 1, 22, 25, z, z + 2), R)
    h = m.part("Head", (-9, 16, -30), (9, 46, -1), (0, 20, -6), "Body")
    h.put(rb(h, -4, 4, 17, 30, -12, -4, 1.4), G)
    h.paint(rb(h, -3, 3, 17, 28, -12, -10), CR)
    h.put(rb(h, -6, 6, 27, 37, -16, -4, 2), G)
    h.put(rb(h, -4, 4, 28, 31, -23, -15, 1), G)
    h.paint(rb2(h, 1, 2, 29, 31, -23, -21), D, True)
    h.paint(rb2(h, 5, 7, 31, 33, -10, -5) | rb2(h, 5, 7, 34, 36, -12, -8), G2)
    for y, z in ((36, -13), (36, -9), (35, -5), (30, -4), (25, -4)):
        h.put(rb(h, -1, 1, y - 1, y + (3 if y > 34 else 2), z - 1, z + 2), R)
    for z in range(-22, -16, 2):
        h.put(rb2(h, 3, 4, 27, 28, z, z + 1), WHITE)
    j = m.part("Jaw", (-7, 23, -28), (7, 31, -8), (0, 27, -14), "Head")
    j.put(rb(j, -4, 4, 25, 27, -22, -12, 0), G2)
    j.paint(rb(j, -5, 5, 25, 26, -23, -12), CR)
    j.put(rb(j, -2, 2, 27, 28, -20, -14), "e2636f")
    face(m, 2, 31, -16, "M", iris="ffc21e", brow=D)
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        a = m.part(nm, (2 if s > 0 else -10, 8, -17), (10 if s > 0 else -2, 22, -2), (5 * s, 18, -6), "Body")
        a.put(rb(a, *side(s, 5, 7), 14, 19, -8, -5), G2)
        a.put(rb(a, *side(s, 5, 7), 13, 16, -13, -6), G2)
        a.put(rb(a, *side(s, 5, 6), 12, 14, -15, -13) | rb(a, *side(s, 6, 7), 13, 15, -14.9, -13), CR)
    p = m.part("LegB", (0, -1, -8), (10, 21, 12), (4.5, 16, 2), "Body")
    p.put(rb(p, 2, 7, 9, 19, -2, 6, 1.6), G)
    p.put(rb(p, 3, 6, 4, 10, 2, 6), G)
    p.put(rb(p, 3, 6, 1, 6, 1, 4), G2)
    p.put(rb(p, 2, 7, 0, 2, -4, 4), G2)
    p.put(rb(p, 2, 3, 0, 1, -5, -4) | rb(p, 4, 5, 0, 1, -5, -4) | rb(p, 6, 7, 0, 1, -5, -4) | rb(p, 2, 3, 2, 5, -4, -3), CR)

    def bands(q, P, at):
        under(q, P, at, CR, 1.6)
        q.paint((np.floor(at * 12) % 3 == 1) & (q.Y > np.interp(at, np.linspace(0, 1, len(P)), P[:, 1]) - .6), G2)
        ridge(q, P, R, 7, 4)
        q.paint(at > .92, R)
    tail(m, curve("back", 26), (3.6, 1.4), G, (0, 18, 7.5), extra=bands, pad=5)
    return finish(m)


def ankylo():
    m = Model("Ankylosaurus", .42)
    B, B2, SH, SH2, CR, D = "c98f4e", "a87137", "7f8f4c", "5f6e35", "f6ebc8", "3a3020"
    b = m.part("Body", (-14, 3, -15), (14, 24, 17), (0, 7, 0))
    b.put(rb(b, -9, 9, 6, 15, -10, 13, 2.4), B)
    b.paint(b.Y < 8, CR)
    b.put(rb(b, -10, 10, 11, 19, -9, 13, 2.6), SH)
    for k, z in enumerate(range(-7, 12, 4)):
        for x in (-6, -2, 2, 6):
            if abs(x) == 6 and k in (0, 4):
                continue
            b.put(rb(b, x - 1, x + 1, 18, 20, z, z + 2), SH2)
        b.put(rb2(b, 9.5, 12, 11, 13, z, z + 2), CR)
        b.put(rb2(b, 11.5, 13, 11, 12, z, z + 1), CR)
    b.paint((np.floor(b.Z + 1) % 4 == 0) & (b.Y > 13), SH2)
    h = m.part("Head", (-12, 4, -30), (12, 26, -6), (0, 11, -10), "Body")
    h.put(rb(h, -7, 7, 6, 17, -20, -8, 2), B)
    h.put(rb(h, -5, 5, 5, 9, -24, -18, 1.4), B2)
    h.paint(rb2(h, 2, 3, 7, 8, -24, -23), D, True)
    h.paint(rb(h, -3, 3, 5, 6, -24, -23), D, True)
    h.put(rb(h, -7, 7, 16, 18, -19, -8, 1), SH)
    for s in (1, -1):
        h.put(rb(h, *side(s, 6, 9), 14, 17, -11, -8), CR)
        h.put(rb(h, *side(s, 8, 11), 16, 18, -10, -8), CR)
        h.put(rb(h, *side(s, 2, 4), 17, 19, -16, -14) | rb(h, *side(s, 2, 4), 17, 19, -12, -10), SH2)
    face(m, 2, 10, -20, "L", iris="d9861e", brow=D)
    for nm, z in (("LegF", -9), ("LegB", 7)):
        p = leg(m, nm, 3, 8, z, z + 5, 7, B2, None)
        p.paint((p.Y < 1) & (p.Z < z + 1) & (np.floor(p.X) % 2 == 1), CR, True)

    def club(q, P, at):
        e = P[-1]
        ridge(q, P, SH2, 8, 8, big=1)
        x, y, z = 0, e[1], e[2]
        q.put(rb(q, -6, 6, round(y) - 3, round(y) + 4, round(z) - 2, round(z) + 7, 2), SH)
        q.put(rb(q, -2, 2, round(y) + 3, round(y) + 5, round(z), round(z) + 5), SH2)
        q.put(rb2(q, 5.5, 8, round(y) - 1, round(y) + 2, round(z), round(z) + 3), CR)
        q.put(rb(q, -2, 2, round(y) - 1, round(y) + 2, round(z) + 6.5, round(z) + 9), CR)
    tail(m, curve("back", 24), (3.6, 2.0), B, (0, 11, 11.5), extra=club, pad=11)
    return finish(m)


def stego():
    m = Model("Stegosaurus", .44)
    G, G2, CR, P, P2, D = "7fb84a", "5c9336", "f3efc4", "ff8a3c", "e25f2a", "26331c"
    b = m.part("Body", (-12, 4, -17), (12, 42, 18), (0, 9, 0))
    b.put(rb(b, -8, 8, 9, 21, -11, 13, 2.8), G)
    b.put(rb(b, -7, 7, 12, 25, -4, 10, 3), G)
    b.paint(b.Y < 11, CR)
    b.paint(rb2(b, 7, 9, 13, 15, -7, -5) | rb2(b, 7, 9, 16, 18, 0, 2) | rb2(b, 7, 9, 12, 14, 7, 9), G2)
    top = lambda z: 25 if -3 < z < 9 else 21
    for k, (z, s) in enumerate(((-8, 3), (-3, 4), (2, 5), (7, 4), (11, 3))):
        x = 2 if k % 2 else -2
        y = top(z) - 2
        for r in range(s + 3):
            w = min(r + 1, s - abs(r - s // 2 - 1) + 1, s)
            if w <= 0:
                continue
            b.put(rb(b, x - 1, x + 1, y + r * 2, y + r * 2 + 2, z - w, z + w), P if r > 1 else P2)
    h = m.part("Head", (-9, 5, -34), (9, 28, -7), (0, 14, -11), "Body")
    h.put(rb(h, -4, 4, 9, 17, -17, -9, 1.6), G)
    h.put(rb(h, -7, 7, 8, 19, -26, -14, 2), G)
    h.put(rb(h, -4, 4, 7, 12, -30, -24, 1.2), CR)
    h.paint(rb2(h, 2, 3, 10, 11, -30, -29), D, True)
    h.paint(rb(h, -2, 2, 8, 9, -30, -29), "d97a6a", True)
    h.put(rb(h, -1, 1, 18, 22, -22, -19) | rb(h, -1, 1, 18, 21, -17, -15), P)
    blush(h, 5, 7, 10, 12, -26)
    face(m, 2, 12, -26, "L", iris="c9661e", brow=D)
    leg(m, "LegF", 2, 7, -9, -4, 10, G2, CR, 1, toe=1, toes=2)
    leg(m, "LegB", 2, 7, 6, 11, 10, G2, CR, 1, toe=1, toes=2)

    def spikes(q, P_, at):
        under(q, P_, at, CR, 1.8)
        for i in (2, 4, 6):
            k = P_[int(i / 9 * (len(P_) - 1))]
            z = round(k[2])
            q.drop(rb(q, -1, 1, -30, 60, z - 1, z + 2), P, 4 - i // 2)
        e = P_[-1]
        for f in (.80, .94):
            k = P_[int(f * (len(P_) - 1))]
            y, z = round(k[1]), round(k[2])
            for s in (1, -1):
                q.put(rb(q, *side(s, 1, 4), y, y + 2, z - 1, z + 1) | rb(q, *side(s, 3, 6), y + 1, y + 4, z - 1, z + 1) | rb(q, *side(s, 5, 7), y + 3, y + 7, z - .5 - .5, z + .5 - .5), CR)
    tail(m, curve("back", 28), (4.6, 1.8), G, (0, 15, 11.5), extra=spikes, pad=10)
    return finish(m)


def trike():
    m = Model("Triceratops", .44)
    P, P2, P3, CR, OR, D = "8f78dc", "715bc0", "5a479f", "fdf0ce", "ff9a55", "2f2654"
    b = m.part("Body", (-13, 5, -16), (13, 30, 18), (0, 10, 0))
    b.put(rb(b, -9, 9, 9, 24, -9, 13, 3), P)
    b.paint(b.Y < 11, CR)
    b.paint(rb2(b, 8, 10, 14, 16, -6, -3) | rb2(b, 8, 10, 18, 20, 0, 2) | rb2(b, 8, 10, 13, 15, 6, 9) | rb2(b, 8, 10, 19, 21, 9, 11), P2)
    for z in range(-7, 12, 4):
        b.put(rb(b, -1, 1, 23, 26, z, z + 2), OR)
    h = m.part("Head", (-17, 4, -42), (17, 46, -5), (0, 17, -10), "Body")
    h.put(rb(h, -13, 13, 14, 38, -13, -10, 4), P2)
    h.paint(rb(h, -10, 10, 16, 35, -13, -12, 3), OR)
    h.put(rb(h, -10, 10, 16, 35, -14, -12, 3) & (h.Y > 21), OR)
    for x, y in ((0, 38), (5, 37.5), (9.5, 35), (12.5, 31), (13, 26), (13, 21)):
        for s in ((1, -1) if x else (1,)):
            pom(h, (round(x) * s, round(y), -11.5), (1.5 if x else 1, 1.5, 1.5), 0, CR)
    h.put(rb(h, -7, 7, 11, 24, -25, -11, 2.4), P)
    h.put(rb(h, -5, 5, 10, 16, -30, -23, 1.6), P2)
    h.put(rb(h, -3, 3, 9, 13, -33, -28, 1), CR)
    h.put(rb(h, -1, 1, 8, 11, -34, -32), CR)
    h.put(rb(h, -1, 1, 15, 19, -30, -27) | rb(h, -1, 1, 18, 21, -30.9, -29), CR)
    for s in (1, -1):
        h.put(rb(h, *side(s, 3, 6), 22, 26, -25, -20, 0), CR)
        h.put(rb(h, *side(s, 3, 6), 25, 28, -29, -23, 0), CR)
        h.put(rb(h, *side(s, 4, 6), 27, 30, -34, -28, 0), CR)
        h.put(rb(h, *side(s, 4, 5), 29, 31, -37, -33), CR)
    blush(h, 5, 7, 14, 16, -25)
    face(m, 3, 16, -25, "M", iris="ffb52a", brow=D)
    for nm, z in (("LegF", -8), ("LegB", 7)):
        p = leg(m, nm, 2, 8, z, z + 5, 10, P, None)
        p.paint((p.Y < 2) & (p.Z < z + 1) & (np.floor(p.X) % 2 == 0), CR, True)

    def spikes(q, P_, at):
        under(q, P_, at, CR, 1.8)
        ridge(q, P_, OR, 7, 5)
    tail(m, curve("back", 21), (4.6, 1.6), P, (0, 16, 12), extra=spikes, pad=6)
    return finish(m)


def trex():
    m = Model("TRex", .54)
    G, G2, G3, CR, D = "dc5b40", "b33f2d", "8a2f25", "ffdfab", "35150f"
    b = m.part("Body", (-11, 9, -14), (11, 38, 14), (0, 14, 1))
    b.put(rb(b, -7, 7, 14, 30, -8, 10, 2.8), G)
    b.paint(b.Y < 17, CR)
    b.paint(rb(b, -5, 5, 14, 27, -8, -7), CR)
    for z in range(-5, 10, 4):
        b.paint(rb(b, -8, 8, 24, 32, z, z + 1) | rb(b, -8, 8, 26, 32, z, z + 2), G2)
        b.put(rb(b, -1, 1, 29, 32, z, z + 2), G3)
    h = m.part("Head", (-11, 20, -38), (11, 58, -1), (0, 28, -6), "Body")
    h.put(rb(h, -6, 6, 24, 37, -13, -4, 2), G)
    h.paint(rb(h, -4, 4, 24, 34, -13, -11), CR)
    h.put(rb(h, -8, 8, 33, 48, -20, -4, 2.6), G)
    h.put(rb(h, -7, 7, 34, 41, -32, -18, 2), G)
    h.paint(rb2(h, 2, 4, 39, 42, -32, -30) & (h.Y > 39), D, True)
    for z in (-30, -26, -22):
        h.paint(rb(h, -4, 4, 40, 42, z, z + 2), G2)
    h.put(rb2(h, 1, 7, 47, 49, -20, -15, 0), G2)
    h.paint(rb2(h, 7, 9, 37, 39, -12, -6) | rb2(h, 7, 9, 42, 44, -14, -9), G2)
    for z in range(-10, -4, 4):
        h.put(rb(h, -1, 1, 47, 50, z, z + 2), G3)
    for z in range(-31, -18, 3):
        h.put(rb2(h, 5, 6, 31, 34.5, z, z + 1) | rb2(h, 5, 6, 32, 34.5, z, z + 2), WHITE)
    h.put(rb2(h, 1, 2, 31, 34.5, -31, -30) | rb2(h, 3, 4, 32, 34.5, -31, -30), WHITE)
    j = m.part("Jaw", (-9, 25, -36), (9, 37, -9), (0, 32, -14), "Head")
    j.put(rb(j, -6, 6, 28, 31, -30, -12, 0) & ~rb2(j, 5, 7, 28, 32, -31, -29), G2)
    j.paint(j.Y < 29, CR)
    j.put(rb(j, -4, 4, 31, 32, -28, -14), "d4475a")
    for z in range(-28, -18, 3):
        j.put(rb2(j, 5, 6, 31, 32.5, z - 1, z), WHITE)
    face(m, 2, 41, -20, "L", iris="ffc21e", brow=D)
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        a = m.part(nm, (4 if s > 0 else -13, 13, -20), (13 if s > 0 else -4, 28, -4), (7 * s, 23, -7), "Body")
        a.put(rb(a, *side(s, 7, 10), 18, 25, -10, -6), G2)
        a.put(rb(a, *side(s, 7, 10), 17, 20, -15, -8), G2)
        a.put(rb(a, *side(s, 7, 8), 16, 18, -17, -15) | rb(a, *side(s, 9, 10), 17, 19, -16.9, -15), CR)
    p = m.part("LegB", (0, -1, -10), (13, 26, 14), (6.5, 20, 2), "Body")
    p.put(rb(p, 3, 10, 10, 24, -4, 7, 2.2), G)
    p.put(rb(p, 4, 9, 5, 12, 1, 7, 1), G)
    p.put(rb(p, 4, 9, 2, 7, 0, 5), G2)
    p.put(rb(p, 3, 10, 0, 3, -6, 5, 1), G2)
    p.put(rb(p, 3, 5, 0, 2, -8, -5) | rb(p, 6, 7, 0, 2, -8, -5) | rb(p, 8, 10, 0, 2, -8, -5), CR)

    def back(q, P_, at):
        under(q, P_, at, CR, 2.4)
        q.paint((np.floor(at * 12) % 3 == 1) & (q.Y > np.interp(at, np.linspace(0, 1, len(P_)), P_[:, 1])), G2)
        ridge(q, P_, G3, 9, 6)
    tail(m, curve("back", 30), (5.8, 1.8), G, (0, 21, 8.5), extra=back, pad=6)
    return finish(m)


def dragon():
    m = Model("Dragon", .5)
    A, A2, A3, CR, GD, GD2, D = "3f6ff5", "2c4fd0", "1d328f", "ffe6b0", "ffc53a", "e59a1e", "121a44"
    b = m.part("Body", (-13, 7, -16), (13, 36, 17), (0, 12, 0))
    b.put(rb(b, -8, 8, 11, 27, -10, 13, 3), A)
    b.paint(rb(b, -5, 5, 10, 24, -11, 14) & ((b.Y < 13) | (b.Z < -9)), CR)
    b.paint(rb(b, -5, 5, 10, 24, -11, 14) & (b.Y < 13) & (np.floor(b.Z) % 3 == 0), mul(CR, .86))
    b.paint(rb2(b, 7, 9, 17, 19, 3, 5) | rb2(b, 7, 9, 14, 16, 7, 9) | rb2(b, 7, 9, 20, 22, 8, 10), A2)
    for z in range(-7, 12, 4):
        b.put(rb(b, -1, 1, 26, 29, z, z + 2), GD)
    h = m.part("Head", (-13, 17, -42), (13, 64, -4), (0, 24, -9), "Body")
    h.put(rb(h, -5, 5, 18, 40, -16, -7, 2), A)
    h.paint(rb(h, -3, 3, 18, 38, -16, -13), CR)
    h.paint(rb(h, -3, 3, 18, 38, -16, -13) & (np.floor(h.Y) % 3 == 0), mul(CR, .86))
    h.put(rb(h, -8, 8, 36, 50, -22, -8, 2.6), A)
    h.put(rb(h, -6, 6, 37, 43, -32, -20, 1.8), A)
    h.put(rb2(h, 1, 5, 42, 45, -32, -28, 0), A2)
    h.paint(rb2(h, 2, 4, 43, 44, -32, -31), D, True)
    for z in range(-31, -21, 3):
        h.put(rb2(h, 4, 5, 35, 37.5, z, z + 1), WHITE)
    for s in (1, -1):
        h.put(rb(h, *side(s, 3, 6), 49, 53, -16, -12), GD)
        h.put(rb(h, *side(s, 4, 7), 52, 57, -13, -9), GD)
        h.put(rb(h, *side(s, 5, 7), 56, 61, -10, -7), GD2)
        h.put(rb(h, *side(s, 8, 11), 41, 45, -13, -11) | rb(h, *side(s, 10, 13), 43, 48, -12, -10), A2)
        h.paint(rb(h, *side(s, 8, 11), 42, 44, -13, -12), GD, True)
    for y, z in ((49, -18), (49, -11), (44, -8), (37, -7), (31, -7), (26, -7)):
        h.put(rb(h, -1, 1, y - 1, y + 2, z - 1, z + 2), GD)
    j = m.part("Jaw", (-8, 30, -38), (8, 41, -14), (0, 36, -18), "Head")
    j.put(rb(j, -5, 5, 32, 35, -30, -16, 1), A2)
    j.put(rb(j, -3, 3, 35, 36, -28, -18), "ff5a3c")
    j.put(rb(j, -1, 1, 29.9, 32, -29, -27), GD)
    face(m, 2, 43, -22, "L", iris="ffc21e", brow=D)
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        lo, hi = (4, 36) if s > 0 else (-36, -4)
        w = m.part(nm, (lo, 14, -14), (hi, 50, 24), (7 * s, 25, -3), "Body")
        X = w.X * s
        i = np.floor(X)
        top = np.floor(np.interp(i, [6, 17, 32], [25, 39, 35]))
        z0 = np.floor(np.interp(i, [6, 17, 32], [-4, -6, 0]))
        scallop = np.array([12, 14, 16, 17, 17, 16, 14, 12, 14, 16, 17, 17, 16, 14, 11, 12, 13, 14, 13, 11, 9, 7, 5, 3, 2, 1, 1, 1])
        reach = scallop[np.clip(i - 6, 0, len(scallop) - 1).astype(int)]
        t = np.floor(w.Z) - z0
        y = top - np.floor(t * .5)
        sheet = (np.floor(w.Y) == y) | (np.floor(w.Y) == y - 1)
        on = sheet & (t >= 0) & (t < reach) & (i >= 6) & (i < 32)
        w.put(on, GD)
        w.paint(on & ((i == 13) | (i == 20) | (i == 26)), A2)
        w.paint(on & (t >= reach - 2), GD2)
        w.put((i >= 6) & (i < 33) & (w.Y > top - 2) & (w.Y < top + 2) & (w.Z > z0 - 2) & (w.Z < z0 + 2), A2)
        w.put(rb(w, *side(s, 16, 18), 40, 45, -7, -5), CR)
    leg(m, "LegF", 2, 8, -9, -4, 13, A, GD, 2, toe=1, toes=3)
    leg(m, "LegB", 2, 8, 6, 11, 13, A, GD, 2, toe=1, toes=3)

    def spade(q, P_, at):
        under(q, P_, at, CR, 2)
        ridge(q, P_, GD, 9, 6)
        e = P_[-1]
        y, z = round(e[1]), round(e[2])
        for k, w in enumerate((2, 4, 6, 7, 6, 5, 4, 3, 2, 1)):
            q.put(rb(q, -w, w, y - 1 + k // 4, y + 1 + k // 4, z + k, z + k + 1), GD if 1 < k < 8 else GD2)
    tail(m, curve("back", 32), (4.8, 1.6), A, (0, 19, 11.5), extra=spade, pad=11)
    return finish(m)


def unicorn():
    m = Model("Unicorn", .34)
    W, W2, HO = "f6f3fb", "ddd3ee", "ffd257"
    RB = ("ff5f7a", "ffa53a", "ffe14a", "58d66a", "49b7ff", "a06bff")
    b = m.part("Body", (-9, 8, -13), (9, 27, 15), (0, 12, 0))
    b.put(rb(b, -6, 6, 11, 22, -8, 11, 2.4), W)
    b.paint(b.Y < 13, W2)
    star = ((3, 0), (3, 1), (3, 2), (2, 2), (4, 2), (1, 2), (5, 2), (2, 1), (4, 1), (3, 3), (2, 0), (4, 0))
    for u, v in star:
        b.paint(rb2(b, 5, 7, 14 + v, 15 + v, 3 + u, 4 + u), RB[(u + v) % 6], True)
    h = m.part("Head", (-9, 14, -28), (9, 56, 2), (0, 18, -8), "Body")
    h.put(rb(h, -4, 4, 14, 27, -13, -5, 1.6), W)
    h.put(rb(h, -7, 7, 25, 36, -18, -7, 2), W)
    h.put(rb(h, -4, 4, 24, 28, -23, -17, 1.2), W2)
    h.paint(rb2(h, 2, 3, 26, 27, -23, -22), "a88fc8", True)
    h.paint(rb(h, -2, 2, 25, 26, -23, -22), "e58ab0", True)
    for k in range(12):
        y = 17 + k * 1.8
        z = -5 if y < 25 else -7
        x = (0, 1, 1, 0, -1, -1)[k % 6]
        pom(h, (x, round(y), z + 1), (2, 1.5, 2), .5, RB[(k // 2) % 6])
    for k in range(4):
        pom(h, (k % 2 * 2 - 1, 36, -8 - k * 2), (2, 1.5, 1.5), .5, RB[k])
    h.put(rb(h, -2, 0, 33, 36, -19, -17) | rb(h, 0, 2, 34, 36, -19, -17), RB[4])
    for k, (r, y) in enumerate(((2, 36), (2, 38), (1, 40), (1, 42), (1, 44))):
        z = -14 - k * .5
        h.put(rb(h, -r, r, y, y + 2, round(z) - r, round(z) + r), HO if k % 2 == 0 else "fff0b0")
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 7), 35, 39, -11, -9), W)
        h.paint(rb(h, *side(s, 5, 6), 35, 38, -11, -10), "ffb0d0", True)
    blush(h, 5, 7, 27, 28, -18)
    face(m, 2, 28, -18, "L", iris="8d5cf0", brow="8a5fc0")
    leg(m, "LegF", 2, 5, -7, -4, 12, W, HO, 3, r=0)
    leg(m, "LegB", 2, 5, 7, 10, 12, W, HO, 3, r=0)

    def flow(q, P_, at):
        q.v[:] = 0
        for k in range(6):
            x = k - 3
            for z0, z1, y0, y1 in ((0, 3, -1, 3), (2, 6, 1, 5), (5, 9, 1, 5), (7, 11, -3, 3), (8, 12, -7, 0), (9, 12, -10 - (k % 3), -5)):
                q.put(rb(q, x, x + 1, y0, y1, z0, z1), RB[k])
    tail(m, [(0, -8, 0), (0, 4, 9)], (2, 2), W, (0, 19, 10), extra=flow, pad=9)
    return finish(m)


ALL = dict(Raptor=raptor, Ankylosaurus=ankylo, Stegosaurus=stego, Triceratops=trike, TRex=trex, Dragon=dragon, Unicorn=unicorn)
