"""Snow herd: Penguin, Arctic Fox, Moose, Polar Bear, Snow Leopard, Mammoth."""
import math

import numpy as np

from critter import WHITE, blush, curve, face, finish, leg, lift, pom, rb, rb2, tail
from savanna import side
from vox import Model, mul


def penguin():
    m = Model("Penguin", .3)
    K, K2, W, OR, OR2, Y = "34406b", "273154", "f6f6fa", "ff9a2a", "e07a14", "ffc83a"
    b = m.part("Body", (-9, 0, -8), (9, 18, 9), (0, 3, 0))
    b.put(rb(b, -6, 6, 1, 14, -5, 6, 2.4), K)
    b.put(rb(b, -4, 4, 2, 12, -6, -4, 1), W)
    b.paint(rb(b, -4, 4, 2, 13, -6, -4), W)
    b.paint(b.Y < 3, "d9dced")
    b.paint((b.Y < 3) & (b.Z > -4), K2)
    h = m.part("Head", (-9, 11, -14), (9, 33, 9), (0, 14, 0), "Body")
    h.put(rb(h, -7, 7, 13, 25, -7, 6, 2.4), K)
    h.put(rb(h, -5, 5, 24, 26, -5, 4, 1), K)
    h.put(rb(h, -1, 1, 25, 28, -3, -1) | rb(h, 0, 2, 27, 29, -2, 0), K2)
    h.paint(rb2(h, 1, 6, 15, 23, -7, -6) | rb(h, -2, 2, 14, 19, -7, -6) | rb2(h, 1, 5, 14, 24, -7, -6), W)
    h.put(rb(h, -2, 2, 15, 17, -10, -6), OR)
    h.paint(rb(h, -2, 2, 15, 16, -10, -6), OR2)
    h.paint(rb2(h, 6, 8, 16, 21, -3, 3) & ~rb2(h, 6, 8, 20, 21, 2, 3) & ~rb2(h, 6, 8, 16, 17, -3, -2), Y)
    blush(h, 4, 6, 15, 17, -7)
    face(m, 2, 18, -7, "M", iris="4a6fd0", brow=K2)
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        w = m.part(nm, (4 if s > 0 else -13, 1, -6), (13 if s > 0 else -4, 17, 7), (6 * s, 12, 0), "Body")
        w.put(rb(w, *side(s, 6, 8), 8, 13, -3, 3), K2)
        w.put(rb(w, *side(s, 7, 9), 5, 10, -3, 3), K2)
        w.put(rb(w, *side(s, 8, 10), 3, 7, -2, 3), K2)
    p = m.part("LegB", (-1, -1, -8), (8, 5, 4), (3, 2, 0), "Body")
    p.put(rb(p, 1, 5, 0, 1, -6, 2) & ~rb(p, 2, 4, 0, 1, -6, -5), OR)
    p.put(rb(p, 2, 4, 0, 2, -2, 2), OR2)

    def wedge(q, P, at):
        for k in range(5):
            q.put(rb(q, -3 + k * .5, 3 - k * .5, 0 - k * .4, 2 - k * .4, k * 2, k * 2 + 3), K if k < 3 else K2)
    tail(m, [(0, 0, 0), (0, 0, 1)], (1.2, 1.2), K, (0, 3.6, 5), extra=wedge, pad=12)
    return finish(m)


def fox():
    m = Model("ArcticFox", .3)
    W, W2, P, D, IC = "eef4fb", "cfdcec", "ff9db4", "3b475f", "9fc4ea"
    b = m.part("Body", (-9, 4, -12), (9, 22, 14), (0, 8, 0))
    b.put(rb(b, -5, 5, 7, 16, -8, 8, 2.2), W)
    b.paint(b.Y < 9, W2)
    b.put(rb(b, -4, 4, 8, 14, -10, -6, 1.4), W)
    h = m.part("Head", (-10, 7, -24), (10, 36, -3), (0, 13, -7), "Body")
    h.put(rb(h, -6, 6, 10, 21, -16, -6, 2), W)
    h.put(rb2(h, 5, 8, 10, 14, -14, -9, 0), W2)
    h.put(rb(h, -3, 3, 10, 14, -19, -15, 1), W)
    h.put(rb(h, -1, 1, 13, 14.9, -20.5, -18), D)
    h.paint(rb(h, -1, 1, 10, 12, -19, -18), D, True)
    for s in (1, -1):
        for k, (a, c, y0, y1) in enumerate(((2, 7, 20, 23), (3, 7, 23, 26), (4, 7, 26, 28))):
            h.put(rb(h, *side(s, a, c), y0, y1, -12, -9), W)
        h.paint(rb(h, *side(s, 4, 7), 27, 28, -12, -9), D)
        h.paint(rb(h, *side(s, 3, 6), 21, 23, -12, -11) | rb(h, *side(s, 4, 6), 23, 26, -12, -11), P, True)
    h.put(rb(h, -1, 1, 20, 22, -13, -9), IC)
    blush(h, 5, 6, 12, 14, -16)
    face(m, 2, 14, -16, "M", iris="3a86e8", brow=D)
    leg(m, "LegF", 1, 4, -7, -4, 8, W, D, 1, sock=D, sock_h=3)
    leg(m, "LegB", 1, 4, 4, 7, 8, W, D, 1, sock=D, sock_h=3)

    def bush(q, P_, at):
        q.v[:] = 0
        q.put(rb(q, -2, 2, 0, 4, 0, 5, 1), W)
        q.put(rb(q, -4, 4, 2, 9, 3, 10, 1.8), W)
        q.put(rb(q, -5, 5, 7, 16, 3, 11, 2.2), W)
        q.put(rb(q, -4, 4, 14, 20, 2, 9, 1.8), W)
        q.put(rb(q, -2, 2, 19, 23, 1, 6, 1), IC)
        q.paint(q.Y > 17 + (np.floor(q.X) % 2) + (np.floor(q.Z) % 2), IC)
        q.paint(q.Y < 4, W2)
    tail(m, [(0, 0, 0), (0, 2, 3)], (1.4, 2), W, (0, 12.5, 7), extra=bush, pad=22)
    return finish(m)


def moose():
    m = Model("Moose", .4)
    B, B2, B3, AN, AN2, D = "865a3c", "66432e", "a5764f", "e8c993", "c9a06a", "35241c"
    b = m.part("Body", (-11, 9, -14), (11, 34, 16), (0, 13, 0))
    b.put(rb(b, -7, 7, 13, 26, -9, 12, 2.6), B)
    b.put(rb(b, -7, 7, 15, 29, -10, -1, 2.6), B)
    b.paint(b.Y < 16, B2)
    b.put(rb(b, -3, 3, 28, 30, -8, -2, 0), B2)
    h = m.part("Head", (-24, 12, -32), (24, 54, -3), (0, 22, -9), "Body")
    h.put(rb(h, -5, 5, 18, 28, -13, -5, 1.8), B)
    h.put(rb(h, -7, 7, 24, 35, -20, -8, 2), B)
    h.put(rb(h, -5, 5, 21, 27, -26, -18, 1.8), B3)
    h.paint(rb2(h, 2, 4, 24, 25, -26, -25), D, True)
    h.paint(rb(h, -3, 3, 22, 23, -26, -25), D, True)
    h.put(rb(h, -2, 2, 16, 22, -20, -16, 0), B2)
    h.put(rb(h, -1, 1, 14, 17, -19, -17), B2)
    for s in (1, -1):
        h.put(rb(h, *side(s, 7, 11), 29, 32, -13, -11), B2)
        h.paint(rb(h, *side(s, 8, 10), 30, 31, -13, -12), "d99a86", True)
        h.put(rb(h, *side(s, 4, 9), 34, 37, -14, -12), AN2)
        h.put(rb(h, *side(s, 8, 19), 36, 41, -14, -12, 0), AN)
        for a, y1 in ((8, 46), (11, 48), (14, 47), (17, 45)):
            h.put(rb(h, *side(s, a, a + 2), 40, y1, -14, -12), AN)
            h.paint(rb(h, *side(s, a, a + 2), y1 - 2, y1, -14, -12), AN2)
        h.put(rb(h, *side(s, 18, 21), 37, 39, -14, -12), AN)
        h.put(rb(h, *side(s, 9, 11), 37, 39, -18, -14), AN)
    face(m, 2, 27, -20, "L", iris="6d4326", brow=D)
    leg(m, "LegF", 2, 6, -8, -4, 14, B2, D, 3)
    leg(m, "LegB", 2, 6, 7, 11, 14, B2, D, 3)

    def flag(q, P, at):
        q.put(rb(q, -2, 2, 0, 5, 1, 5, 1), B)
        q.put(rb(q, -2, 2, 3, 9, 3, 6, 1), B3)
        q.paint((q.Z > 4) | (q.Y > 7), "f4e4cb")
    tail(m, [(0, 0, 0), (0, 2, 2)], (1.8, 2), B, (0, 22, 11), extra=flag, pad=9)
    return finish(m)


def bear():
    m = Model("PolarBear", .4)
    W, W2, D = "f0f2f5", "d5dce6", "2d3340"
    b = m.part("Body", (-13, 4, -15), (13, 29, 17), (0, 9, 0))
    b.put(rb(b, -9, 9, 8, 23, -9, 13, 3), W)
    b.put(rb(b, -8, 8, 10, 25, -9, 1, 3), W)
    b.paint(b.Y < 10, W2)
    h = m.part("Head", (-11, 7, -30), (11, 34, -5), (0, 16, -9), "Body")
    h.put(rb(h, -7, 7, 12, 25, -20, -7, 2.4), W)
    h.put(rb(h, -4, 4, 11, 16, -24, -19, 1.2), W2)
    h.put(rb(h, -2, 2, 14, 16, -25, -23), D)
    h.paint(rb(h, -1, 1, 12, 14, -24, -23) | rb(h, -2, 2, 11, 12, -24, -23), D, True)
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 8), 24, 28, -15, -12, 1), W)
        h.paint(rb(h, *side(s, 5, 7), 25, 27, -15, -14), "f2b0b8", True)
    blush(h, 6, 7, 14, 15, -20)
    face(m, 2, 16, -20, "L", iris="3f78b8", brow=D)
    for nm, z in (("LegF", -8), ("LegB", 7)):
        leg(m, nm, 2, 8, z, z + 5, 10, W, W2, 2, toe=1, toes=3, claw=D)

    def nub(q, P, at):
        pom(q, (0, 3, 3.5), (3, 3, 2.5), 1.4, W)
    tail(m, [(0, 0, 0), (0, 2, 2)], (2, 2.4), W, (0, 17, 12.5), extra=nub, pad=7)
    return finish(m)


def rosettes(p, dark, mid, where=None):
    s = p.v > 0
    out = np.zeros(s.shape, bool)
    core = np.zeros(s.shape, bool)
    for U, V, ax in ((p.Z, p.Y, 0), (p.X, p.Y, 2), (p.Z, p.X, 1)):
        edge = np.zeros_like(s)
        sl = [slice(None)] * 3
        for d in (1, -1):
            nb = np.roll(s, d, axis=ax)
            sl[ax] = 0 if d > 0 else -1
            nb[tuple(sl)] = False
            edge |= s & ~nb
        row = np.floor((V + 40) / 4)
        uu, vv = (U + 40 + (row % 2) * 2.0) % 4, (V + 40) % 4
        out |= edge & (uu < 3) & (vv < 3) & ~((uu < 1) & (vv > 2)) & ~((uu > 2) & (vv < 1))
        core |= edge & (uu > 1) & (uu < 2) & (vv > 1) & (vv < 2)
    if where is not None:
        out &= where
        core &= where
    p.paint(out, dark)
    p.paint(core, mid)


def leopard():
    m = Model("SnowLeopard", .34)
    W, W2, K, G = "e4e8ee", "c3cad6", "4b5262", "8c94a5"
    b = m.part("Body", (-9, 5, -13), (9, 24, 15), (0, 9, 0))
    b.put(rb(b, -6, 6, 8, 19, -9, 11, 2.4), W)
    rosettes(b, K, G, b.Y > 11)
    b.paint(b.Y < 10, "f6f8fb")
    h = m.part("Head", (-11, 6, -24), (11, 32, -4), (0, 14, -8), "Body")
    h.put(rb(h, -7, 7, 11, 24, -18, -7, 2.2), W)
    rosettes(h, K, G, (h.Z > -15) & (h.Y > 15))
    h.paint(rb2(h, 1, 2, 21, 23, -18, -16) | rb2(h, 3, 5, 22, 24, -18, -16), K)
    h.put(rb(h, -4, 4, 10, 15, -21, -17, 1.2), "f8fafc")
    h.put(rb(h, -2, 2, 13, 15, -22, -20), "d9788c")
    h.paint(rb(h, -1, 1, 11, 13, -21, -20) | rb(h, -2, 2, 10, 11, -21, -20), K, True)
    h.paint(rb2(h, 2, 3, 12, 13, -21, -20), G, True)
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 8), 23, 26, -14, -11, 0), W2)
        h.paint(rb(h, *side(s, 4, 8), 25, 27, -14, -11), K)
        h.paint(rb(h, *side(s, 5, 7), 23, 25, -14, -13), "f0b4bd", True)
    blush(h, 6, 7, 13, 14, -18)
    face(m, 2, 15, -18, "L", iris="59c7d8", brow=K)
    for nm, z in (("LegF", -8), ("LegB", 6)):
        p = leg(m, nm, 1, 6, z, z + 4, 9, W, "f6f8fb", 2, toe=1, toes=3)
        rosettes(p, K, G, (p.Y > 3) & (p.Y < 9))

    def rings(q, P, at):
        q.paint((np.floor(at * 10) % 2 == 1), K)
        q.paint(at > .9, K)
    tail(m, curve("flag", 28), lambda t: 2.0 + 1.9 * math.sin(min(1, t * 1.15) * math.pi * .7), W, (0, 15, 10.5), extra=rings, pad=4)
    return finish(m)


def mammoth():
    m = Model("Mammoth", .5)
    B, B2, B3, IV, SK, D = "93592f", "744324", "b0713f", "fdeccb", "c08a68", "2f1f18"
    b = m.part("Body", (-14, 1, -16), (14, 40, 17), (0, 11, 0))
    b.put(rb(b, -10, 10, 9, 28, -10, 14, 3), B)
    b.put(rb(b, -9, 9, 14, 33, -11, 0, 3), B)
    for k in range(-10, 14):
        d = 3 + int((k * 7) % 5)
        b.put(rb2(b, 8.9, 11, d + 2, 18 + (k % 3), k, k + 1), B2 if k % 2 else B3)
    for k in range(-10, 10):
        d = 4 + int((k * 5) % 4)
        b.put(rb(b, k, k + 1, d + 2, 18 + (k % 3), 13.9, 15), B2 if k % 2 else B3)
        b.put(rb(b, k, k + 1, d + 3, 18, -11, -9.9), B2 if k % 2 else B3)
    b.paint((b.Y > 26) & (np.floor(b.X) % 3 == 0) & (np.floor(b.Z / 2) % 3 == 0), B3)
    h = m.part("Head", (-16, -1, -42), (16, 54, -6), (0, 25, -10), "Body")
    h.put(rb(h, -8, 8, 19, 36, -23, -8, 3), B)
    h.put(rb(h, -6, 6, 34, 41, -20, -9, 2), B2)
    h.put(rb(h, -4, 4, 40, 45, -18, -11, 1.4), B3)
    h.put(rb(h, -7, 7, 33, 35, -24, -20, 0), B2)
    for k in range(-6, 6):
        h.put(rb(h, k, k + 1, 31 + (k * 5) % 3, 34, -24, -22), B2 if k % 2 else B3)
    T = ((-3, 3, 15, 25, -28, -21), (-3, 3, 9, 17, -30, -24), (-2, 2, 4, 11, -31, -26), (-2, 2, 3, 7, -35, -28), (-2, 2, 5, 9, -37, -33))
    for x0, x1, y0, y1, z0, z1 in T:
        h.put(rb(h, x0, x1, y0, y1, z0, z1, 1), SK)
    h.paint((np.floor(h.Y) % 3 == 0) & (h.Z < -23.1) & (h.Y < 23) & (h.A < 4) & (h.Z > -33), mul(SK, .85))
    for s in (1, -1):
        h.put(rb(h, *side(s, 8, 14), 21, 32, -16, -13, 1), B2)
        h.paint(rb(h, *side(s, 9, 12), 23, 30, -16, -15), SK)
        for a, c, y0, y1, z0, z1 in ((4, 7, 15, 21, -26, -21), (5, 8, 11, 16, -30, -25), (7, 10, 9, 13, -35, -29), (7, 9, 10, 15, -38, -34), (5, 7, 13, 19, -39, -37)):
            h.put(rb(h, *side(s, a, c), y0, y1, z0, z1, 0), IV)
    face(m, 3, 25, -23, "L", iris="7a4a1c", brow=D)
    for nm, z in (("LegF", -8), ("LegB", 7)):
        p = leg(m, nm, 2, 9, z, z + 6, 12, B2, None)
        p.paint((p.Y < 2) & (p.Z < z + 1) & (np.floor(p.X) % 3 != 1), IV, True)
        p.paint((p.Y > 3) & (np.floor(p.X + p.Z) % 4 == 0), B3)

    def tuft(q, P, at):
        e = P[-1]
        pom(q, (0, e[1] + 1, e[2]), (3, 4, 3), 1.4, B2)
        q.put(rb(q, -1, 1, e[1] + 4, e[1] + 7, e[2] - 1, e[2] + 1), B3)
    tail(m, curve("s", 18), (2.0, 1.6), B, (0, 23, 13.5), extra=tuft, pad=9)
    return finish(m)


def reindeer():
    m = Model("Reindeer", .4)
    B, B2, CR, AN, AN2, D, RED, RED2, GO = "a9713f", "7d4d2b", "f6e6cb", "e2bd8a", "b98a55", "35241c", "e0303c", "a81c2c", "ffc93a"
    b = m.part("Body", (-10, 8, -14), (10, 32, 15), (0, 12, 0))
    b.put(rb(b, -5, 5, 12, 22, -9, 10, 2.2), B)
    b.paint((b.Y < 14) | ((b.Z > 7) & (b.Y < 19)), CR)
    b.put(rb(b, -6, 6, 13, 24, -11, -5, 2), CR)
    b.put(rb(b, -4, 4, 10, 14, -11, -7, 1.2), CR)
    b.put(rb(b, -6, 6, 15, 23, -2, 5, 1.6), RED)
    b.paint(rb(b, -9, 9, 10, 17, -3, -1) | rb(b, -9, 9, 10, 17, 4, 6), GO)
    b.paint((b.Z > -2) & (b.Z < 5) & (b.Y > 14) & (b.Y < 16) & (b.A > 4), GO)
    h = m.part("Head", (-18, 14, -30), (18, 50, -4), (0, 22, -9), "Body")
    h.put(rb(h, -3, 3, 18, 27, -13, -7, 1.4), CR)
    h.put(rb(h, -7, 7, 23, 35, -20, -8, 2), B)
    h.put(rb(h, -4, 4, 21, 27, -23, -17, 1.6), CR)
    h.put(rb(h, -2, 2, 24, 28, -26, -22, 1.2), RED)
    h.paint(rb(h, -1, 0, 26, 27, -26, -25), "ffb3b0", True)
    h.paint(rb(h, -2, 2, 22, 23, -23, -22), D, True)
    h.put(rb(h, -5, 5, 18, 20, -14, -6), RED)
    h.paint(rb(h, -5, 5, 18, 19, -14, -6), RED2)
    h.put(rb(h, -1.5, 1.5, 15.5, 18.5, -16, -13), GO)
    for s in (1, -1):
        h.put(rb(h, *side(s, 7, 12), 28, 31, -12, -10), B)
        h.paint(rb(h, *side(s, 8, 11), 29, 30, -12, -11), "f2a79a", True)
        h.put(rb(h, *side(s, 2, 4), 34, 40, -12, -10), AN)
        h.put(rb(h, *side(s, 4, 9), 37, 39, -12, -10), AN)
        h.put(rb(h, *side(s, 8, 10), 38, 47, -12, -10), AN)
        h.put(rb(h, *side(s, 10, 14), 42, 44, -12, -10), AN)
        h.put(rb(h, *side(s, 13, 15), 43, 48, -12, -10), AN)
        h.put(rb(h, *side(s, 5, 7), 39, 43, -12, -10), AN)
        h.put(rb(h, *side(s, 2, 4), 36, 38, -17, -12), AN)
        h.paint(rb(h, *side(s, 8, 10), 45, 47, -12, -10) | rb(h, *side(s, 13, 15), 46, 48, -12, -10) | rb(h, *side(s, 5, 7), 41, 43, -12, -10), AN2)
    blush(h, 5, 7, 25, 27, -20)
    face(m, 2, 27, -20, "L", iris="5b3420", brow=D)
    leg(m, "LegF", 1, 5, -8, -4, 13, CR, D, 3)
    leg(m, "LegB", 1, 5, 6, 10, 13, B, D, 3, sock=CR, sock_h=7)

    def puff(q, P_, at):
        q.v[:] = 0
        q.put(rb(q, -2, 2, 0, 4, 0, 4, 1), B)
        pom(q, (0, 5, 4), (3.2, 4, 3), 1.8, CR)
        pom(q, (0, 9, 4.5), (2.2, 2, 2.2), 1.2, B)
        q.put(rb(q, -3, 3, 1, 3, 1, 5), RED)
        q.put(rb(q, -1, 1, 0, 2, 4, 6), GO)
    tail(m, [(0, 0, 0), (0, 2, 2)], (1.6, 1.8), B, (0, 20, 9), extra=puff, pad=10)
    return finish(m)


ALL = dict(Penguin=penguin, ArcticFox=fox, Moose=moose, PolarBear=bear, SnowLeopard=leopard, Mammoth=mammoth, Reindeer=reindeer)
