"""Moon herd: Moon Bunny, Space Cat, Robo Dog, Axolotl, Moon Wolf, Star Whale."""
import math

import numpy as np

from critter import WHITE, blush, curve, face, finish, leg, pom, rb, rb2, tail
from savanna import side
from vox import Model, mul


def plus(p, x0, x1, y, z, colour):
    """five brick star on both flanks, centre at y, z"""
    p.paint(rb2(p, x0, x1, y - 1, y + 2, z, z + 1) | rb2(p, x0, x1, y, y + 1, z - 1, z + 2), colour, True)


def bunny():
    m = Model("MoonBunny", .32)
    W, W2, C, P, GD = "f3f0fc", "d3cbee", "b7abdf", "ff9cc4", "ffd257"
    b = m.part("Body", (-10, 1, -12), (10, 20, 13), (0, 5, 0))
    b.put(rb(b, -5, 5, 4, 14, -7, 7, 2.4), W)
    b.put(rb2(b, 3, 7, 3, 11, 0, 7, 1.6), W)
    b.put(rb(b, -3, 3, 5, 11, -9, -6, 1), WHITE)
    b.paint(b.Y < 5, W2)
    b.paint(rb2(b, 6, 8, 6, 9, 2, 5), C)
    b.paint(rb(b, -3, 0, 13, 15, 1, 4) | rb(b, 1, 3, 13, 15, -3, -1), C)
    h = m.part("Head", (-13, 8, -23), (13, 40, -2), (0, 12, -6), "Body")
    h.put(rb(h, -7, 7, 10, 22, -16, -5, 2.4), W)
    h.put(rb(h, -3, 3, 11, 15, -18, -15, 1), WHITE)
    h.put(rb(h, -1, 1, 14, 16, -19, -17), P)
    h.put(rb(h, -1, 1, 9, 12, -17, -15), WHITE)
    h.paint(rb(h, -1, 1, 12, 14, -18, -17), C, True)
    h.paint(rb2(h, 1, 2, 12, 13, -18, -17), C, True)
    h.put(rb(h, *side(1, 1, 5), 20, 34, -11, -8), W)
    h.paint(rb(h, *side(1, 2, 4), 22, 32, -11, -10), P, True)
    h.paint(rb(h, *side(1, 1, 5), 32, 34, -11, -8), C)
    h.put(rb(h, *side(-1, 1, 5), 20, 31, -11, -8), W)
    h.put(rb(h, *side(-1, 5, 10), 27, 31, -11, -8), W)
    h.put(rb(h, *side(-1, 8, 11), 24, 28, -11, -8), C)
    h.paint(rb(h, *side(-1, 2, 4), 22, 30, -11, -10) | rb(h, *side(-1, 4, 9), 28, 30, -11, -10), P, True)
    h.paint(rb(h, 3, 6, 21, 23, -8, -5), C)
    blush(h, 5, 7, 13, 14, -16)
    face(m, 2, 15, -16, "L", iris="8a63f0", brow="6b5a96")
    leg(m, "LegF", 1, 4, -6, -3, 5, W, W2, 1, toe=1, toes=0)
    leg(m, "LegB", 3, 6, 2, 5, 5, W, W2, 2, toe=5)

    def puff(q, P_, at):
        q.v[:] = 0
        pom(q, (0, 4, 4), (4, 4, 4), 1.6, WHITE)
        for c, r in (((0, 8, 4), (2.5, 1.5, 2.5)), ((4, 4, 4.5), (1.5, 2, 2)), ((-4, 5, 4), (1.5, 2, 2)), ((0, 4, 8), (2, 2.5, 1.5))):
            pom(q, c, r, 1, W)
        q.paint(q.Y < 1.5, W2)
        q.put(rb(q, -1, 1, 9, 13, 3, 5) | rb(q, -2, 2, 10, 12, 3, 5), GD)
    tail(m, [(0, 0, 0), (0, 2, 2)], (1.8, 1.8), W, (0, 8, 6.5), extra=puff, pad=13)
    return finish(m)


def cat():
    m = Model("SpaceCat", .32)
    O, O2, CR, S, S2, G, BL, P, D = "f9a343", "d6722a", "fff1dd", "eff3fc", "c5cfe4", "8794b3", "3f8cf5", "f58a9e", "3a2c33"
    b = m.part("Body", (-10, 5, -13), (10, 30, 14), (0, 9, 0))
    b.put(rb(b, -5, 5, 8, 18, -8, 8, 2), S)
    b.paint(b.Y < 10, S2)
    b.paint(rb(b, -6, 6, 7, 19, -4, -2), BL)
    b.put(rb(b, -3, 3, 10, 15, -9, -7), G)
    b.paint(rb(b, 1, 2, 13, 14, -9, -8), "ff5a4a", True)
    b.paint(rb(b, -1, 0, 13, 14, -9, -8), "ffd23c", True)
    b.paint(rb(b, -2, 2, 11, 12, -9, -8), "7dffb0", True)
    b.put(rb(b, -4, 4, 17, 23, -1, 6), S2)
    b.put(rb2(b, 1, 4, 18, 25, 2, 7), "ff7a3c")
    b.paint(rb2(b, 1, 4, 23, 25, 2, 7), S)
    b.paint(rb(b, -3, 3, 19, 21, -1, 0), G, True)
    plus(b, 4, 6, 13, 4, "ffd23c")
    h = m.part("Head", (-13, 10, -26), (13, 37, -3), (0, 15, -7), "Body")
    h.put(rb(h, -5, 5, 13, 17, -13, -5, 1), G)
    h.put(rb(h, -7, 7, 15, 27, -18, -7, 2.4), O)
    h.put(rb(h, -3, 3, 15, 19, -20, -17, 1), CR)
    h.put(rb(h, -1, 1, 17, 19, -21, -19), P)
    h.paint(rb(h, -1, 1, 16, 17, -20, -19) | rb2(h, 1, 2, 15, 16, -20, -19), D, True)
    h.paint(rb(h, -1, 1, 24, 28, -18, -8) | rb2(h, 3, 4, 25, 28, -18, -9), O2)
    h.paint(rb2(h, 6, 8, 20, 21, -11, -7) | rb2(h, 6, 8, 23, 24, -11, -7), O2)
    for s in (1, -1):
        h.put(rb(h, *side(s, 2, 7), 26, 29, -14, -11), O)
        h.put(rb(h, *side(s, 4, 7), 29, 32, -14, -11), O)
        h.paint(rb(h, *side(s, 3, 6), 27, 29, -14, -13) | rb(h, *side(s, 5, 6), 29, 31, -14, -13), P, True)
        h.put(rb(h, *side(s, 7, 9), 16, 22, -15, -10), S)
        h.paint(rb(h, *side(s, 8, 9), 18, 20, -13, -12), BL, True)
    h.put(rb(h, *side(-1, 7, 9), 15, 17, -20, -14), S)
    h.put(rb(h, *side(-1, 5, 8), 15, 17, -21, -19), D)
    blush(h, 5, 7, 18, 19, -18)
    face(m, 2, 19, -18, "L", iris="39c46b", brow="8a4a1c")
    leg(m, "LegF", 1, 5, -7, -3, 8, S, BL, 3)
    leg(m, "LegB", 1, 5, 4, 8, 8, S, BL, 3)

    def rings(q, P_, at):
        q.paint((np.floor(at * 9) % 2 == 1), O2)
        q.paint(at > .86, CR)
    tail(m, curve("s", 24), (1.7, 1.9), O, (0, 14, 7.5), extra=rings, pad=4)
    return finish(m)


def robot():
    m = Model("RoboDog", .33)
    S, S2, K, CY, R, Y = "d3dceb", "9aa8c2", "4a5672", "4fe3ff", "ff5a4a", "ffc93a"
    b = m.part("Body", (-10, 5, -13), (10, 26, 14), (0, 9, 0))
    b.put(rb(b, -6, 6, 9, 18, -8, 9, 1), S)
    b.paint(b.Y < 10, S2)
    b.paint(rb(b, -7, 7, 8, 19, 0, 1), S2)
    b.paint(rb2(b, 5, 7, 12, 16, 3, 8) & (np.floor(b.Z) % 2 == 1), K, True)
    b.paint(rb2(b, 5, 7, 12, 15, -6, -3), R)
    b.paint(rb2(b, 5, 7, 13, 14, -5, -4), WHITE, True)
    b.put(rb(b, -4, 4, 17, 19, -5, 7), S2)
    b.put(rb(b, -1, 1, 18, 20, -4, 6), CY)
    b.paint(rb2(b, 3, 4, 18, 19, -5, -4) | rb2(b, 3, 4, 18, 19, 6, 7), K, True)
    h = m.part("Head", (-12, 10, -27), (12, 41, -3), (0, 15, -7), "Body")
    h.put(rb(h, -3, 3, 12, 18, -12, -4), K)
    h.put(rb(h, -4, 4, 13, 15, -13, -4), R)
    h.put(rb(h, -1, 1, 11, 14, -14, -12), Y)
    h.put(rb(h, -7, 7, 16, 28, -18, -7, 1), S)
    h.paint(rb(h, -8, 8, 15, 29, -11, -10), S2)
    h.put(rb(h, -4, 4, 16, 20, -22, -17), S2)
    h.put(rb(h, -2, 2, 19, 21, -23, -20), K)
    h.paint(rb(h, -3, 3, 17, 18, -22, -21) & (np.floor(h.X) % 2 == 0), K, True)
    for s in (1, -1):
        h.put(rb(h, *side(s, 7, 9), 24, 27, -14, -10), K)
        h.put(rb(h, *side(s, 7, 10), 17, 25, -15, -9), S2)
        h.paint(rb(h, *side(s, 7, 10), 17, 19, -15, -9), CY)
    h.put(rb(h, -2, 2, 27, 29, -14, -10), S2)
    h.put(rb(h, -1, 1, 28, 34, -13, -11), K)
    h.put(rb(h, -2, 2, 33, 37, -14, -10, 1), R)
    blush(h, 5, 7, 18, 19, -18, CY)
    face(m, 2, 20, -18, "L", iris="1fb4e8", brow=K)
    leg(m, "LegF", 2, 6, -7, -3, 9, S2, K, 3, sock=S, sock_h=6, r=0)
    leg(m, "LegB", 2, 6, 4, 8, 9, S2, K, 3, sock=S, sock_h=6, r=0)

    def coil(q, P_, at):
        k = np.floor(at * 11) % 2 == 1
        q.paint(k, S)
        q.paint(~k, K)
        e = P_[-1]
        pom(q, (0, round(e[1]) + 1, round(e[2])), (3, 3, 3), 1.2, R)
        q.paint(rb(q, 1, 2, round(e[1]) + 2, round(e[1]) + 3, -40, 60) & (q.Z > e[2] + 1), "ffb0a4", True)
    tail(m, curve("flag", 23), lambda t: 2.5 if int(t * 11) % 2 else 1.6, S, (0, 15, 8.5), extra=coil, pad=6)
    return finish(m)


def axolotl():
    m = Model("Axolotl", .38)
    A, A2, B, G, G2, D = "ffa8c6", "f583ad", "ffdbe7", "d1489a", "ff5fb0", "5c1f45"
    b = m.part("Body", (-10, 1, -14), (10, 20, 16), (0, 6, 0))
    b.put(rb(b, -6, 6, 3, 13, -9, 11, 2.4), A)
    b.paint(b.Y < 5, B)
    for z, n in ((-5, 1), (-3, 2), (-1, 2), (1, 3), (3, 3), (5, 3), (7, 3), (9, 3)):
        b.put(rb(b, -1, 1, 12, 13 + n, z, z + 2), G if n > 1 else A2)
    b.paint(rb2(b, 5, 7, 8, 9, -4, -3) | rb2(b, 5, 7, 6, 7, 0, 1) | rb2(b, 5, 7, 9, 11, 3, 5) | rb2(b, 5, 7, 7, 8, 7, 8) | rb2(b, 3, 4, 12, 14, -6, -5) | rb2(b, 2, 4, 12, 14, 1, 2), A2)
    h = m.part("Head", (-19, 1, -28), (19, 27, -4), (0, 8, -8), "Body")
    h.put(rb(h, -9, 9, 5, 18, -21, -8, 2.8), A)
    h.paint(h.Y < 8, B)
    h.put(rb(h, -6, 6, 5, 10, -23, -20, 1), B)
    h.paint(rb(h, -4, 4, 7, 8, -23, -22) | rb2(h, 4, 5, 8, 9, -23, -22), D, True)
    h.paint(rb2(h, 1, 2, 9, 10, -23, -22), G, True)
    h.paint(rb2(h, 2, 4, 17, 19, -14, -12) | rb2(h, 6, 7, 17, 19, -17, -16) | rb(h, -1, 1, 17, 19, -18, -16), A2)
    for s in (1, -1):
        for y, x1, up in ((14, 14, 5), (10, 15, 2), (6, 13, -2)):
            h.put(rb(h, *side(s, 8, x1), y, y + 2, -12, -10), G)
            y0, y1 = (y, y + up) if up > 0 else (y + up, y + 2)
            h.put(rb(h, *side(s, x1 - 1, x1 + 2), y0, y1 + 1, -12, -10), G2)
            for x in range(10, x1 - 1, 2):
                h.put(rb(h, *side(s, x, x + 1), y + 2, y + 3, -12, -10), G2)
    blush(h, 7, 8, 10, 11, -21, "ff6fa3")
    face(m, 3, 11, -21, "M", iris="b23a8c", brow=D)
    for nm, z in (("LegF", -7), ("LegB", 6)):
        leg(m, nm, 5, 9, z, z + 4, 5, A2, A2, 1, toe=2, toes=3, claw=G)

    def fin(q, P_, at):
        q.paint(q.Y < np.interp(at, np.linspace(0, 1, len(P_)), P_[:, 1]) - 1.4, B)
        for i in range(1, 11):
            k = P_[int(i / 11 * (len(P_) - 1))]
            z = round(k[2])
            q.drop(rb(q, -1, 1, -30, 60, z - 1, z + 1), G if i % 3 else G2, 3 if 2 < i < 9 else 2)
        e = P_[-1]
        y, z = round(e[1]), round(e[2])
        q.put(rb(q, -1, 1, y - 2, y + 4, z - 1, z + 3), G)
        q.put(rb(q, -1, 1, y - 1, y + 2, z + 2, z + 5), G2)
    tail(m, curve("back", 22), (3.6, 1.6), A, (0, 8, 10), extra=fin, pad=7)
    return finish(m)


def wolf():
    m = Model("MoonWolf", .38)
    N, N2, S, S2, Y, D = "56619c", "3c4577", "e2e8fb", "b3bfe6", "ffe27a", "1d2140"
    b = m.part("Body", (-10, 6, -16), (10, 28, 14), (0, 10, 0))
    b.put(rb(b, -6, 6, 9, 20, -8, 9, 2.2), N)
    b.put(rb(b, -5, 5, 9, 18, -11, -6, 1.6), S)
    b.put(rb(b, -3, 3, 9, 14, -13, -10, 1), S)
    b.paint(b.Y < 11, S2)
    b.paint((b.Y > 17 + (np.floor(b.X) % 2)) & (b.Z > -8), N2)
    plus(b, 5, 7, 14, 1, Y)
    b.paint(rb2(b, 5, 7, 12, 13, 5, 6) | rb2(b, 5, 7, 16, 17, -3, -2) | rb2(b, 5, 7, 16, 17, 6, 7), S, True)
    h = m.part("Head", (-12, 11, -31), (12, 43, -4), (0, 17, -8), "Body")
    h.put(rb(h, -5, 5, 15, 23, -13, -5, 1.6), N)
    h.put(rb(h, -7, 7, 18, 31, -20, -8, 2.4), N)
    h.put(rb2(h, 6, 9, 18, 24, -17, -11), S)
    h.put(rb2(h, 6, 8, 16, 19, -16, -12), S)
    h.paint(rb(h, -6, 6, 18, 21, -20, -18), S)
    h.put(rb(h, -3, 3, 16, 21, -26, -19, 1), S)
    h.paint(rb(h, -2, 2, 20, 22, -26, -19), N)
    h.put(rb(h, -2, 2, 19, 21.9, -27, -25), D)
    h.paint(rb(h, -1, 1, 17, 19, -26, -25) | rb(h, -2, 2, 16, 17, -26, -25), D, True)
    for s in (1, -1):
        for a, c, y0, y1 in ((2, 7, 30, 33), (3, 7, 33, 36), (4, 6, 36, 39)):
            h.put(rb(h, *side(s, a, c), y0, y1, -15, -11), N)
        h.paint(rb(h, *side(s, 3, 6), 31, 33, -15, -14) | rb(h, *side(s, 4, 6), 33, 36, -15, -14), S2, True)
        h.paint(rb(h, *side(s, 4, 6), 37, 39, -15, -11), Y)
    for x, y in ((0, 29), (-1, 29), (-2, 29), (1, 28), (0, 28), (1, 27), (0, 27), (0, 26), (-1, 26), (-2, 26)):
        h.paint(rb(h, x, x + 1, y, y + 1, -20, -19), Y, True)
    blush(h, 6, 7, 20, 21, -20)
    face(m, 2, 21, -20, "L", iris="ffc83a", brow=D)
    leg(m, "LegF", 1, 5, -7, -3, 10, N, S, 2, toe=1, toes=3, sock=S, sock_h=5)
    leg(m, "LegB", 1, 5, 4, 8, 10, N, S, 2, toe=1, toes=3, sock=S, sock_h=5)

    def bush(q, P_, at):
        q.v[:] = 0
        q.put(rb(q, -2, 2, 0, 4, 0, 6, 1), N)
        q.put(rb(q, -4, 4, 2, 9, 4, 12, 1.8), N)
        q.put(rb(q, -5, 5, 7, 17, 5, 14, 2.2), N)
        q.put(rb(q, -4, 4, 15, 22, 5, 13, 1.8), N)
        q.put(rb(q, -2, 2, 21, 26, 6, 11, 1), Y)
        q.paint(q.Y > 14 + (np.floor(q.X) % 2) + (np.floor(q.Z) % 2), S)
        q.paint(q.Y > 20 + (np.floor(q.X) % 2) + (np.floor(q.Z) % 2), Y)
        q.paint(q.Y < 4, N2)
        for x, y in ((-2, 9), (2, 11), (-1, 13)):
            q.paint(rb(q, x, x + 1, y, y + 1, 12, 15), Y, True)
        q.paint(rb2(q, 4, 6, 9, 10, 8, 9) | rb2(q, 4, 6, 12, 13, 11, 12), Y, True)
    tail(m, [(0, 0, 0), (0, 2, 3)], (1.4, 2), N, (0, 15.5, 8), extra=bush, pad=25)
    return finish(m)


def whale():
    m = Model("StarWhale", .52)
    V, V2, L, L2, Y, SP, D = "5a55de", "403bb0", "e4e8ff", "bcc5f5", "ffe27a", "8fe9ff", "1b1950"
    b = m.part("Body", (-13, 5, -12), (13, 38, 22), (0, 17, 0))
    b.put(rb(b, -9, 9, 9, 26, -9, 10, 4), V)
    b.put(rb(b, -7, 7, 11, 25, 7, 16, 3), V)
    b.paint(b.Y < 13, L)
    b.paint((b.Y < 13) & (np.floor(b.A) % 3 == 2), L2)
    b.put(rb(b, -1, 1, 25, 30, 3, 9), V2)
    b.put(rb(b, -1, 1, 29, 33, 6, 10), V2)
    plus(b, 8, 10, 19, 1, Y)
    b.paint(rb2(b, 8, 10, 22, 23, -4, -3) | rb2(b, 8, 10, 16, 17, 5, 6) | rb2(b, 6, 8, 20, 21, 12, 13) | rb2(b, 4, 5, 25, 27, 0, 1) | rb2(b, 2, 3, 25, 27, -5, -4), L, True)
    h = m.part("Head", (-14, 4, -32), (14, 42, -5), (0, 17, -8), "Body")
    h.put(rb(h, -10, 10, 8, 27, -27, -7, 4), V)
    h.paint(h.Y < 15, L)
    h.paint((h.Y < 15) & (np.floor(h.A) % 3 == 2), L2)
    h.paint(rb(h, -11, 11, 15, 16, -28, -13) | rb2(h, 7, 11, 16, 17, -22, -15), D)
    h.paint(rb2(h, 9, 11, 22, 23, -14, -13) | rb2(h, 9, 11, 19, 20, -10, -9) | rb2(h, 5, 6, 26, 28, -19, -18) | rb2(h, 7, 8, 26, 28, -12, -11), L, True)
    h.paint(rb2(h, 3, 4, 25, 28, -14, -13), Y, True)
    h.put(rb(h, -2, 2, 26, 28, -17, -13), V2)
    h.put(rb(h, -1, 1, 27, 33, -16, -14), SP)
    h.put(rb2(h, 1, 4, 32, 34, -16, -14) | rb2(h, 3, 5, 30, 33, -16, -14), SP)
    h.put(rb2(h, 4, 6, 28, 31, -16, -14), WHITE)
    h.put(rb(h, -1, 1, 33, 38, -16, -14) | rb(h, -2, 2, 34, 37, -16, -14) | rb(h, -3, 3, 35, 36, -16, -14), Y)
    blush(h, 6, 8, 16, 17, -27)
    face(m, 2, 17, -27, "L", iris="6b8bff", brow=D)
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        lo, hi = (6, 26) if s > 0 else (-26, -6)
        w = m.part(nm, (lo, 7, -11), (hi, 20, 11), (8 * s, 14, -2), "Body")
        w.put(rb(w, *side(s, 7, 13), 12, 15, -6, 2), V2)
        w.put(rb(w, *side(s, 12, 18), 12, 14, -4, 4), V2)
        w.put(rb(w, *side(s, 17, 21), 11, 13, -1, 5), V2)
        w.paint(w.Y < 12.9, L2)
        w.paint(rb(w, *side(s, 14, 15), 13, 14, 0, 1) | rb(w, *side(s, 10, 11), 14, 15, -3, -2), Y, True)
    p = m.part("LegB", (2, 4, 6), (10, 17, 18), (6, 13, 11), "Body")
    p.put(rb(p, 4, 7, 9, 14, 9, 13), V2)
    p.put(rb(p, 5, 7, 7, 10, 11, 16), V2)

    def fluke(q, P_, at):
        q.paint(q.Y < np.interp(at, np.linspace(0, 1, len(P_)), P_[:, 1]) - 2.2, L)
        e = P_[-1]
        y, z = round(e[1]), round(e[2])
        for k, (a, c) in enumerate(((0, 3), (0, 5), (0, 8), (0, 10), (0, 11), (1, 12), (3, 12), (5, 12), (8, 12))):
            q.put(rb2(q, a, c, y - 1 + k // 4, y + 1 + k // 4, z - 2 + k, z - 1 + k), V2 if k < 7 else Y)
        for i, x in ((3, 0), (5, 2), (8, -1)):
            k = P_[int(i / 11 * (len(P_) - 1))]
            r = round(k[2])
            q.paint(rb(q, x, x + 1, k[1], 60, r, r + 1), Y, True)
    tail(m, curve("back", 26), (4.6, 2.2), V, (0, 18, 14), extra=fluke, pad=14)
    return finish(m)


ALL = dict(MoonBunny=bunny, SpaceCat=cat, RoboDog=robot, Axolotl=axolotl, MoonWolf=wolf, StarWhale=whale)
