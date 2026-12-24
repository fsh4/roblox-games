"""Newcomers of the moon: AstroMonkey, MoonRover, JellyAlien, CometFox."""
import math

import numpy as np

from critter import WHITE, blush, curve, face, finish, leg, pair, pom, rb, rb2, side, tail
from vox import Model, mul


def monkey():
    m = Model("AstroMonkey", .34)
    S, S2, O, BR, SK, BL, K, G = "f2f4fb", "c4cde4", "ff7a3d", "8a5530", "f3c79a", "2f8fe8", "2a2230", "8794b3"
    b = m.part("Body", (-9, 5, -9), (9, 28, 14), (0, 10, 0))
    b.put(rb(b, -5, 5, 8, 21, -5, 5, 2), S)
    b.paint(rb(b, -6, 6, 8, 10, -6, 6) | rb(b, -6, 6, 19, 22, -6, 6), S2)
    b.paint(rb(b, -6, 6, 10, 11, -6, 6), O)
    b.put(rb(b, -3, 3, 12, 18, -7, -4), G)
    b.paint(rb(b, -2, -1, 16, 17, -7, -6), "ff5a4a", True)
    b.paint(rb(b, 0, 1, 16, 17, -7, -6), "ffd23c", True)
    b.paint(rb(b, -2, 2, 13, 14, -7, -6), "7dffb0", True)
    b.put(rb(b, -4, 4, 10, 21, 4, 9, 1), S2)
    b.put(rb2(b, 1, 3, 11, 23, 8, 11), O)
    b.paint(rb2(b, 1, 3, 21, 23, 8, 11), G)
    h = m.part("Head", (-13, 17, -17), (13, 46, 10), (0, 20, 0), "Body")
    h.put(rb(h, -5, 5, 19, 22, -5, 5, 1), G)
    h.put(rb(h, -8, 8, 21, 36, -8, 7, 3), S)
    h.paint(rb(h, -7, 7, 22, 34, -9, -3), BR)
    h.put(rb(h, -7, 7, 21.9, 34, -10, -7, 2), BR)
    h.paint(rb(h, -6, 6, 23, 31, -11, -7), SK)
    h.paint(rb(h, -1, 1, 30, 32, -11, -7), BR)
    h.put(rb(h, -3, 3, 23, 27, -13, -9, 1), SK)
    h.paint(rb2(h, 0, 1, 26, 27, -14, -12) | rb(h, -2, 2, 24, 25, -14, -12), K, True)
    h.paint(rb(h, -9, 9, 33, 35, -9, 8) & (h.Z > -6), O)
    for s in (1, -1):
        h.put(rb(h, *side(s, 8, 11), 25, 31, -3, 3, 1), G)
        h.put(rb(h, *side(s, 10, 12), 26, 30, -2, 2), O)
    h.put(rb(h, 5, 6, 35, 41, 1, 2), G)
    h.put(rb(h, 4, 7, 40, 43, 0, 3, .8), "ff5a4a")
    blush(h, 5, 7, 25, 26, -10)
    face(m, 1, 27, -10, "M", iris="6b3f1c", brow=BR)

    def arm(w, sx):
        w.put(rb(w, *sx(5, 8), 11, 20, -2, 2, 1), S)
        w.paint(rb(w, *sx(5, 8), 13, 14, -3, 3), O)
        w.put(rb(w, *sx(4.9, 9), 7, 12, -3, 2, 1), BL)
    pair(m, ("WingR", "WingL"), (3, 4, -6), (12, 23, 5), (6, 18, 0), "Body", arm)
    leg(m, "LegB", 1, 5, -2, 3, 9, S, BL, 3, toe=2, sock=O, sock_h=4)

    def hose(q, P, at):
        k = np.floor(at * 15) % 2 == 0
        q.paint(k, G)
        q.paint(at > .85, O)
        e = P[-1]
        q.put(rb(q, -3, 3, round(e[1]) - 1, round(e[1]) + 2, round(e[2]) - 2, round(e[2]) + 2, .6), O)
        q.put(rb2(q, 1, 2, round(e[1]) + 2, round(e[1]) + 5, round(e[2]) - 1, round(e[2]) + 1), G)
    tail(m, curve("s", 25), lambda t: 1.5 + .5 * (int(t * 15) % 2), S, (0, 12, 8.5), extra=hose, pad=6)
    return finish(m)


def rover():
    m = Model("MoonRover", .38)
    S, S2, K, K2, Y, BL, GO, R = "dfe5f2", "9ba7c2", "343a4e", "4e5670", "ffcf2e", "2f7ff0", "ffb52a", "ff5a4a"
    b = m.part("Body", (-13, 4, -15), (13, 34, 16), (0, 6, 0))
    b.put(rb(b, -7, 7, 8, 15, -11, 11, 1), S)
    b.paint(rb(b, -8, 8, 8, 10, -12, 12), Y)
    b.paint(rb(b, -8, 8, 8, 10, -12, 12) & ((np.floor(b.X + 40) + np.floor(b.Z + 40) + np.floor(b.Y)) % 4 < 2), K)
    b.put(rb(b, -5, 5, 6, 8, -10, 10), K2)
    b.put(rb2(b, 6, 8, 6, 8, -8, -6) | rb2(b, 6, 8, 6, 8, 6, 8), S2)
    b.put(rb(b, -6, 6, 15, 17, -1, 9), GO)
    b.paint(rb(b, -6, 6, 15, 18, -1, 10) & ((np.floor(b.X + 40) % 3 == 0) | (np.floor(b.Z + 40) % 3 == 0)), "d98a10")
    for s in (1, -1):
        b.put(rb(b, *side(s, 4, 13), 14.9, 16, -3, 8), BL)
        b.paint(rb(b, *side(s, 7, 13), 15, 17, -3, 8) & ((np.floor(b.X + 40) % 3 == 0) | (np.floor(b.Z + 40) % 3 == 0)), "8fc4ff")
    b.put(rb(b, 3, 4, 17, 25, 4, 5), S2)
    b.put(rb(b, 0, 7, 24, 26, 1, 8, 1.4), WHITE)
    b.put(rb(b, 1, 6, 26, 27, 2, 7, 1) | rb(b, 3, 4, 26, 30, 4, 5), S)
    b.paint(rb(b, 3, 4, 29, 30, 4, 5), R, True)
    b.put(rb(b, -4, -3, 12, 20, -14, -12) | rb(b, -4, -3, 12, 13, -14, -10), S2)
    b.put(rb2(b, 4, 6, 11, 14, -12, -10), "fff2a0")
    h = m.part("Head", (-10, 13, -20), (10, 41, 3), (0, 16, -6), "Body")
    h.put(rb(h, -2, 2, 15, 24, -8, -4), K2)
    h.paint(np.floor(h.Y) % 2 == 0, S2)
    h.put(rb(h, -8, 8, 23, 34, -13, -2, 1.4), S)
    h.paint(rb(h, -7, 7, 24, 33, -14, -11), K)
    h.paint(rb(h, -9, 9, 31, 35, -10, -8) | rb2(h, 7, 9, 22, 35, -10, -8), Y)
    h.put(rb2(h, 8, 10, 26, 31, -9, -5), BL)
    h.put(rb(h, -1, 1, 34, 37, -7, -5), K2)
    h.put(rb(h, -3, 3, 36, 38, -8, -4), R)
    h.paint(rb(h, -2, 2, 25, 26, -14, -12), "7dffb0", True)
    face(m, 2, 26, -13, "L", iris="39c8ff", brow="5b6480")
    m.face["white"] = False
    for nm, z in (("SpinF", -7), ("Spin", 7)):
        w = m.part(nm, (-14, -1, z - 7), (14, 13, z + 7), (0, 5.5, z), "Body")
        r = np.sqrt((w.Y - 5.5) ** 2 + (w.Z - z) ** 2)
        a = np.arctan2(w.Y - 5.5, w.Z - z)
        on = (w.A > 7) & (w.A < 12)
        w.put(on & (r < 5.4), K)
        w.paint(on & (r > 4.2) & (np.floor((a + math.pi) / (math.pi / 6)) % 2 == 0), K2)
        w.paint((w.A > 11) & (r < 3.4), S)
        w.paint((w.A > 11) & (r < 1.4), Y)
        w.put((w.A < 8) & (r < 1.1), S2)

    def mast(q, P, at):
        q.paint(np.floor(at * 14) % 2 == 0, S2)
        e = P[-1]
        pom(q, (0, round(e[1]) + 1, round(e[2])), (2.5, 2.5, 2.5), 1, R)
        k = P[len(P) * 2 // 3]
        q.put(rb(q, 0, 7, k[1] - 1, k[1] + 4, k[2] - 1, k[2]), Y)
        q.paint(rb(q, 2, 5, k[1], k[1] + 3, k[2] - 1, k[2]), BL)
    tail(m, curve("flag", 24), (1.2, 1.0), WHITE, (0, 13, 10.5), extra=mast, pad=9)
    return finish(m)


def jelly():
    m = Model("JellyAlien", .38)
    G, G2, L, V, V2, K, Y = "6df0a4", "3cc986", "c9ffe0", "b06bff", "7a3fd0", "173a2c", "ffe95a"
    b = m.part("Body", (-13, 0, -13), (13, 24, 14), (0, 3, 0))
    r = np.sqrt(b.X ** 2 + b.Z ** 2)
    a = np.arctan2(b.Z, b.X)
    b.put(rb(b, -9, 9, 5, 18, -9, 9, 3.6), G)
    b.put(rb(b, -10, 10, 3, 8, -10, 10, 3), G)
    drip = 1 + np.floor(2.2 * (np.sin(a * 5) + 1))
    b.put((r < 10.5) & (r > 6.5) & (b.Y > drip) & (b.Y < 5) & rb(b, -10, 10, 0, 8, -10, 10, 3), G2)
    b.put(rb(b, -6, 6, 1, 6, -6, 6, 2), G2)
    b.paint((b.Y > 15), L)
    for x, y, z in ((9, 12, 3), (9, 8, -3), (9, 14, -5), (9, 9, 6)):
        b.paint((np.abs(b.A - x) < 1.6) & (np.abs(b.Y - y) < 1.2) & (np.abs(b.Z - z) < 1.2), V)
    b.paint((np.abs(b.X - 3) < 1.6) & (np.abs(b.Y - 11) < 1.6) & (b.Z > 7), V)
    h = m.part("Head", (-13, 13, -17), (13, 50, 10), (0, 17, -1), "Body")
    h.put(rb(h, -8, 8, 16, 31, -11, 5, 3.4), G)
    h.paint((h.Y > 27) & (h.Z > -9), L)
    h.paint(rb2(h, 7, 9, 19, 21, -4, -2) | rb2(h, 7, 9, 23, 26, 0, 3), V)
    h.paint(rb(h, -3, 3, 18, 19, -12, -10) | rb2(h, 2, 3, 19, 20, -12, -10), K, True)
    h.put(rb2(h, 3, 5, 29, 37, -5, -3), G2)
    h.put(rb2(h, 5, 7, 35, 41, -5, -3), G2)
    h.put(rb2(h, 4, 8, 40, 44, -6, -2, .8), Y)
    h.put(rb(h, -1, 1, 30, 34, -5, -3), V)
    h.put(rb(h, -2, 2, 33, 36, -6, -2, .8), V)
    blush(h, 6, 8, 20, 21, -11, "ff9ad5")
    face(m, 2, 21, -11, "L", iris=V, brow=G2, lash=V2)

    def drops(q, P, at):
        q.paint(np.floor(at * 10) % 3 == 1, V)
        for k in (4, 9, 14):
            if k < len(P):
                q.put(rb(q, -1, 1, P[k][1] - 5, P[k][1], P[k][2] - 1, P[k][2] + 1), G2)
        e = P[-1]
        pom(q, (0, round(e[1]), round(e[2]) + 1), (3, 3, 3), 1.4, V)
        q.paint(rb(q, 0, 2, round(e[1]) + 1, round(e[1]) + 2, 0, 80) & (q.Z > round(e[2]) + 2), WHITE, True)
    tail(m, curve("s", 20), (3.4, 1.6), G, (0, 8, 7.5), extra=drops, pad=6)
    return finish(m)


def comet():
    m = Model("CometFox", .4)
    N, N2, C, C2, W, Y = "2c3a86", "1d2660", "4fd2ff", "2a9be8", "f2fbff", "ffe27a"
    b = m.part("Body", (-9, 8, -13), (9, 28, 15), (0, 13, 0))
    b.put(rb(b, -5, 5, 12, 22, -9, 10, 2.4), N)
    b.paint(rb(b, -4, 4, 11, 21, -10, 8) & ((b.Y < 14) | (b.Z < -8)), W)
    b.paint(rb2(b, 4, 6, 15, 20, -4, 9) & ((np.floor(b.Z + b.Y + 40) % 5) < 2), C)
    b.paint(rb2(b, 4, 6, 19, 20, -6, -5) | rb2(b, 4, 6, 17, 18, 6, 7) | rb2(b, 1, 2, 21, 23, -2, -1) | rb2(b, 2, 3, 21, 23, 5, 6), Y, True)
    for z in range(-8, 9, 3):
        b.put(rb(b, -1, 1, 21, 24 + (z // 3) % 2, z, z + 2), C if z % 2 else C2)
    h = m.part("Head", (-11, 13, -30), (11, 48, -2), (0, 19, -7), "Body")
    h.put(rb(h, -3, 3, 15, 24, -12, -5, 1.4), W)
    h.put(rb(h, -7, 7, 19, 32, -19, -7, 2.4), N)
    h.paint(rb2(h, 3, 9, 18, 24, -20, -8), W)
    h.put(rb2(h, 7, 9, 19, 23, -14, -9), W)
    h.put(rb(h, -3, 3, 19, 23, -25, -18, 1), W)
    h.put(rb(h, -1, 1, 22, 24, -26, -23), N2)
    h.paint(rb(h, -1, 1, 28, 33, -20, -8), C)
    h.put(rb(h, -1, 1, 30, 33, -20, -18), Y)
    h.put(rb(h, -2, 2, 31, 32, -20, -18), Y)
    for s in (1, -1):
        for k, (y0, y1, a, c) in enumerate(((30, 34, 2, 7), (33, 37, 3, 7), (36, 40, 5, 7))):
            h.put(rb(h, *side(s, a, c), y0, y1, -13, -10), N if k < 2 else C)
        h.paint(rb(h, *side(s, 4, 6), 31, 37, -13, -12), C, True)
    h.put(rb(h, -1, 1, 31, 36, -14, -8), C)
    h.put(rb(h, -1, 1, 34, 39, -10, -6), C2)
    blush(h, 5, 7, 23, 24, -19, "9fe6ff")
    face(m, 2, 24, -19, "L", iris="49d6ff", brow=N2)
    leg(m, "LegF", 1, 5, -8, -4, 13, N, C, 2, sock=W, sock_h=5, toe=1, toes=2)
    leg(m, "LegB", 1, 5, 5, 9, 13, N, C, 2, sock=W, sock_h=5, toe=1, toes=2)

    def trail(q, P, at):
        q.paint(at > .35, C2)
        q.paint(at > .6, C)
        q.paint(at > .82, W)
        e = P[-1]
        for k, (x, y, z, L, c) in enumerate(((-3, 2, 0, 7, C), (3, 2, 0, 7, C), (0, 5, 0, 8, W), (-5, -1, -4, 7, C2), (5, -1, -4, 7, C2), (0, -4, -2, 7, C))):
            q.put(q.cap((x * .5, e[1] + y * .5, e[2] + z - 2), (x * 1.3, e[1] + y * 1.6, e[2] + z + L), 1.7, .8) < 0, c)
        q.put(rb(q, -1, 1, e[1] - 1, e[1] + 1, e[2] + 7, e[2] + 9), Y)
    tail(m, curve("back", 24), lambda t: 1.8 + 3 * math.sin(math.pi * min(.1 + t * .6, 1)), N, (0, 18, 9), extra=trail, pad=11)
    return finish(m)


ALL = dict(AstroMonkey=monkey, MoonRover=rover, JellyAlien=jelly, CometFox=comet)
