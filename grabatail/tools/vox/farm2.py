"""Newcomers of the first worlds: Horse, Squirrel, Skunk, Scarecrow, Cheetah, Hippo, Chameleon, Lemur."""
import math

import numpy as np

from critter import WHITE, blush, curve, face, finish, leg, pair, pom, rb, rb2, side, tail
from vox import Model, mul


def horse():
    m = Model("Horse", .35)
    B, B2, M, C, K, R, Y = "a8622f", "8a4c22", "3a2320", "f6e3c4", "2b2024", "e23b3b", "ffc93a"
    b = m.part("Body", (-10, 9, -13), (10, 30, 16), (0, 13, 0))
    b.put(rb(b, -6, 6, 12, 23, -9, 11, 2.4), B)
    b.paint(b.Y < 14, B2)
    b.put(rb(b, -7, 7, 15, 24, -4, 4, 1), R)
    b.paint(rb2(b, 6, 8, 15, 17, -5, 5), Y)
    b.paint(rb2(b, 6, 8, 18, 21, -2, 2), Y, True)
    b.put(rb(b, -4, 4, 23, 25, -3, 4, 1), "7a4a2c")
    b.put(rb(b, -4, 4, 24, 27, 2, 4), "7a4a2c")
    b.put(rb(b, -1, 1, 24, 27, -4, -2), Y)
    h = m.part("Head", (-10, 15, -31), (10, 50, -2), (0, 20, -7), "Body")
    h.put(rb(h, -4, 4, 16, 32, -14, -5, 1.6), B)
    h.put(rb(h, -7, 7, 27, 39, -20, -8, 2), B)
    h.put(rb(h, -4, 4, 26, 32, -26, -19, 1.2), C)
    h.paint(rb(h, -1, 1, 31, 40, -21, -13), C)
    h.paint(rb2(h, 2, 3, 29, 30, -27, -25), K, True)
    h.paint(rb(h, -3, 3, 27, 28, -27, -25), "b98a70", True)
    h.put(rb2(h, 7, 8, 28, 36, -13, -11), R)
    h.put(rb2(h, 7, 8, 29, 30, -18, -11), R)
    h.paint(rb2(h, 7, 8, 34, 36, -13, -11), Y, True)
    for k in range(10):
        y = 17 + k * 2.4
        z = -6 if y < 27 else -8
        h.put(rb(h, -1.5, 1.5, y, y + 3, z - 1, z + 3 - (k % 2)), M)
    h.put(rb(h, -2, 2, 38, 41, -19, -7, .6), M)
    h.put(rb(h, -2, 1, 36, 40, -21, -18), M)
    h.put(rb(h, -1, 1, 34, 37, -21, -20), M)
    for s in (1, -1):
        h.put(rb(h, *side(s, 3, 6), 38, 42, -12, -10), B)
        h.put(rb(h, *side(s, 4, 6), 41, 44, -12, -10), B2)
        h.paint(rb(h, *side(s, 4, 5), 39, 42, -12, -11), "e9a08e", True)
    face(m, 2, 32, -20, "L", iris="6a3c1c", brow=M)
    leg(m, "LegF", 2, 6, -8, -4, 13, B, K, 2, sock=C, sock_h=5)
    leg(m, "LegB", 2, 6, 6, 10, 13, B, K, 2, sock=C, sock_h=5)

    def hair(q, P, at):
        q.paint((np.floor(q.X * 1.0 + 40) % 3 == 0) & (at > .15), mul(M, 1.5))
        e = P[-1]
        q.put(rb(q, -1, 2, e[1] - 4, e[1], e[2] + 1, e[2] + 4) | rb(q, -2, 1, e[1] - 6, e[1] - 1, e[2], e[2] + 2), M)
    tail(m, [(0, 0, 0), (0, 2.5, 3), (0, 2, 7), (0, -2, 10), (0, -7, 11.5), (0, -11, 11)], lambda t: 1.9 + 1.7 * math.sin(math.pi * min(t * 1.15, 1)), M, (0, 21, 10), extra=hair, pad=6)
    return finish(m)


def squirrel():
    m = Model("Squirrel", .27)
    O, O2, C, K, N = "d9742c", "b85a1c", "fff0d8", "3a2320", "8a5a2c"
    b = m.part("Body", (-9, 3, -11), (9, 22, 12), (0, 7, 0))
    b.put(rb(b, -5, 5, 5, 15, -7, 7, 2.6), O)
    b.put(rb(b, -5, 5, 6, 17, 0, 8, 2.6), O)
    b.paint(rb(b, -3, 3, 4, 14, -9, 5) & ((b.Y < 7) | (b.Z < -6)), C)
    b.paint(rb2(b, 1, 2, 13, 18, -4, 8), O2)
    h = m.part("Head", (-10, 9, -27), (10, 38, -1), (0, 13, -5), "Body")
    h.put(rb(h, -7, 7, 11, 23, -16, -5, 2.4), O)
    h.put(rb(h, -6, 6, 11, 16, -17, -13, 1.6), C)
    h.put(rb(h, -2, 2, 14, 16, -19, -16), K)
    h.put(rb(h, -1, 1, 10, 13, -18, -16), WHITE)
    h.paint(rb(h, -1, 1, 21, 24, -16, -5), O2)
    for s in (1, -1):
        h.put(rb(h, *side(s, 3, 7), 22, 26, -11, -8), O)
        h.put(rb(h, *side(s, 4, 6), 25, 28, -11, -9), O)
        h.put(rb(h, *side(s, 4, 5), 28, 31, -10, -9), O2)
        h.paint(rb(h, *side(s, 4, 6), 23, 26, -11, -10), "f0a08c", True)
    h.put(rb(h, -2, 2, 6, 10, -20, -16, 1), N)
    h.put(rb(h, -3, 3, 9, 11, -21, -15, 1), mul(N, .7))
    h.put(rb2(h, 2, 4, 7, 10, -18, -13), O)
    blush(h, 4, 6, 14, 15, -17)
    face(m, 2, 16, -16, "M", iris="5a3416", brow=O2)
    leg(m, "LegF", 2, 4, -6, -3, 6, O, C, 1, r=0)
    leg(m, "LegB", 2, 6, 2, 7, 6, O, C, 2, toe=2)

    def plume(q, P, at):
        q.paint(rb(q, -2, 2, -40, 60, -20, 40) & (at > .12), O2)
        q.paint(at > .8, C)
        for k in range(3, len(P) - 1, 4):
            q.put(rb(q, -1, 1, P[k][1] - 1, P[k][1] + 1, P[k][2] + 4, P[k][2] + 6.5), O)
    pts = [(0, 0, 0), (0, 2, 4), (0, 7, 7.5), (0, 13, 9), (0, 19, 7.5), (0, 23, 4), (0, 23, 0)]
    fine = [tuple(np.array(pts[i]) + (np.array(pts[i + 1]) - np.array(pts[i])) * t) for i in range(6) for t in (0, .33, .66)] + [pts[-1]]
    tail(m, fine, lambda t: 1.8 + 3.2 * math.sin(math.pi * min(.12 + t * .8, 1)), O, (0, 10, 7), extra=plume, pad=6)
    return finish(m)


def skunk():
    m = Model("Skunk", .29)
    K, K2, W, P = "2b2733", "443e50", "fbf8f2", "f29aa8"
    b = m.part("Body", (-9, 3, -12), (9, 23, 13), (0, 7, 0))
    b.put(rb(b, -5, 5, 6, 16, -8, 8, 2.4), K)
    b.put(rb(b, -6, 6, 6, 14, 0, 8, 2.4), K)
    b.paint(rb2(b, 1, 3, 13, 18, -9, 9), W)
    b.paint(rb2(b, 3, 5, 13, 17, 1, 9), W)
    b.paint(b.Y < 8, K2)
    h = m.part("Head", (-10, 8, -25), (10, 32, -2), (0, 13, -7), "Body")
    h.put(rb(h, -7, 7, 11, 23, -18, -7, 2.4), K)
    h.put(rb(h, -3, 3, 11, 15, -22, -17, 1), W)
    h.put(rb(h, -1, 1, 14, 16, -23, -20), P)
    h.paint(rb(h, -1, 1, 11, 26, -20, -6) & (h.Y > 15), W)
    h.paint(rb(h, -2, 2, 20, 26, -17, -6), W)
    h.paint(rb2(h, 5, 8, 12, 15, -19, -12), K2)
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 8), 21, 25, -13, -10, 1), K)
        h.paint(rb(h, *side(s, 5, 7), 22, 24, -13, -12), P, True)
    blush(h, 5, 7, 14, 15, -18)
    face(m, 2, 15, -18, "L", iris="7a4fd0", brow="14111a")
    leg(m, "LegF", 1, 5, -7, -3, 7, K, K2, 1, toes=2, claw="d8d2c8")
    leg(m, "LegB", 1, 5, 3, 7, 7, K, K2, 1, toes=2, claw="d8d2c8")

    def plume(q, P_, at):
        q.paint(q.A < 1.2, W)
        q.paint((q.A > 3) & (np.floor(q.Y) % 5 < 2), K2)
        q.paint(at > .86, W)
        e = P_[-1]
        q.put(rb(q, -2, 2, e[1] + 2, e[1] + 6, e[2] - 1, e[2] + 2) | rb(q, -4, -2, e[1], e[1] + 4, e[2] - 1, e[2] + 1) | rb(q, 2, 4, e[1], e[1] + 4, e[2] - 1, e[2] + 1), W)
    pts = [(0, 0, 0), (0, 4, 3), (0, 9, 5.5), (0, 15, 6.5), (0, 21, 5), (0, 25, 1.5)]
    fine = [tuple(np.array(pts[i]) + (np.array(pts[i + 1]) - np.array(pts[i])) * t) for i in range(5) for t in (0, .33, .66)] + [pts[-1]]
    tail(m, fine, lambda t: 1.8 + 3.4 * math.sin(math.pi * min(.1 + t * .75, 1)), K, (0, 12, 7), extra=plume, pad=8)
    return finish(m)


def scarecrow():
    m = Model("Scarecrow", .36)
    ST, ST2, SK, RED, RED2, BL, W, K = "f0c34c", "d79f2a", "e9c78e", "c9403a", "a52f2c", "3f6fb8", "7a4c2a", "2a2230"
    b = m.part("Body", (-10, -1, -9), (10, 32, 9), (0, 0, 0))
    b.put(rb(b, -1, 1, 0, 12, -1, 1), W)
    b.put(rb(b, -3, 3, 0, 2, -3, 3, 1), W)
    b.put(rb(b, -5, 5, 9, 16, -4, 4, 1.2), BL)
    b.put(rb(b, -5, 5, 15, 27, -4, 4, 1.4), RED)
    b.paint(rb(b, -6, 6, 15, 28, -6, 6) & ((np.floor(b.X + 40) % 4 == 0) | (np.floor(b.Y) % 4 == 0)), RED2)
    b.put(rb2(b, 2, 4, 14, 26, -5, 5), BL)
    b.paint(rb2(b, 2, 4, 19, 20, -5, -4), "ffd23c", True)
    b.put(rb(b, 0, 4, 10, 13, -5, -3), "ffd23c")
    b.paint((rb(b, 0, 4, 10, 13, -5, -3)) & (np.floor(b.X + b.Y) % 2 == 0), "e2a51c")
    for k in range(-5, 5):
        y = 6 + (k * 7) % 3
        b.put(rb(b, k, k + 1, y, 10, -4, 4) & ((np.floor(b.Z) + k) % 2 == 0) & (b.Z ** 2 > 4), ST)
    b.put(rb(b, -4, 4, 26, 28, -4, 4), ST)
    h = m.part("Head", (-13, 25, -13), (13, 56, 13), (0, 28, 0), "Body")
    h.put(rb(h, -7, 7, 28, 40, -7, 6, 2.2), SK)
    h.put(rb(h, -5, 5, 26.5, 29, -5, 5), ST)
    h.put(rb(h, -1, 1, 32, 34, -9, -6), "ff8a2a")
    h.paint(rb(h, -4, 4, 30, 31, -8, -6) & (np.floor(h.X + 40) % 2 == 0), K, True)
    h.paint(rb(h, -4, 4, 30, 31, -8, -6) & (np.floor(h.X + 40) % 2 == 1), mul(SK, .8), True)
    h.paint(rb(h, 4, 8, 35, 39, -1, 4), "6fae5a")
    h.paint(rb(h, 6, 8, 34, 40, 1, 2), WHITE, True)
    for s in (1, -1):
        for k in range(4):
            h.put(rb(h, *side(s, 6, 8), 33 + k % 2 * 2 - 2, 40, -5 + k * 3, -3 + k * 3), ST if k % 2 else ST2)
    h.put(rb(h, -11, 11, 39, 41, -11, 10, 3), "8a5a30")
    h.put(rb(h, -6, 6, 40, 47, -6, 6, 1.6), "8a5a30")
    h.put(rb(h, -4, 5, 46, 50, -3, 4, 1.2), "7a4c26")
    h.put(rb(h, 0, 5, 49, 52, 0, 4), "6b4020")
    h.paint(rb(h, -7, 7, 41, 43, -7, 7), RED)
    h.put(rb(h, 3, 5, 42, 48, -8, -6), "ffd23c")
    h.put(rb(h, 2, 6, 44, 46, -8, -6), "ffd23c")
    blush(h, 5, 7, 31, 33, -7, "f08a6a")
    face(m, 2, 33, -7, "M", iris="4a2f18", brow="7a4c26")

    def arm(w, sx):
        w.put(rb(w, *sx(4, 13), 20, 25, -3, 3, 1.2), RED)
        w.paint(np.floor(w.A) % 4 == 0, RED2)
        w.paint(rb(w, *sx(11, 13), 19, 26, -4, 4), BL)
        for k in range(6):
            w.put(rb(w, *sx(13, 15 + k % 3), 20 + k % 5, 21 + k % 5, -3 + k, -2 + k), ST if k % 2 else ST2)
    pair(m, ("WingR", "WingL"), (3, 17, -6), (19, 38, 6), (5, 23, 0), "Body", arm)
    w = m.parts["WingL"]
    w.put(rb(w, -11, -7, 25, 29, -2, 4, 1), K)
    w.put(rb(w, -11, -7, 28, 32, -4, 0, 1), K)
    w.put(rb(w, -10, -8, 29, 30, -6, -3), "ffb52a")
    w.paint(rb(w, -12, -6, 30, 31, -3, -2), WHITE, True)
    w.put(rb(w, -10, -8, 27, 28, 3, 6), K)

    def straw(q, P, at):
        for k, (x, y, z, L) in enumerate(((-3, -2, 5, 6), (3, -2, 5, 6), (-2, 1, 6, 7), (2, 1, 6, 7), (0, 3, 6, 8), (0, -4, 5, 7), (-4, 1, 4, 5), (4, 1, 4, 5))):
            e = P[-1]
            q.put(q.cap(tuple(e), (x * 1.3, e[1] + y, e[2] + L), 1.1, .7) < 0, ST if k % 2 else ST2)
        q.paint((at > .55) & (at < .8), RED)
    tail(m, [(0, 0, 0), (0, 1, 3), (0, 2.5, 6), (0, 3, 9)], (1.5, 1.7), ST, (0, 13, 3.5), extra=straw, pad=11)
    return finish(m)


def cheetah():
    m = Model("Cheetah", .32)
    Y, Y2, C, K, P = "f6bf52", "dd9c34", "fff3da", "33241f", "e88a86"
    b = m.part("Body", (-9, 8, -13), (9, 26, 15), (0, 13, 0))
    b.put(rb(b, -5, 5, 12, 21, -10, 0, 2.2), Y)
    b.put(rb(b, -4, 4, 13, 21, -2, 12, 2), Y)
    b.put(rb(b, -5, 5, 12, 21, 5, 12, 2), Y)
    b.paint(b.Y < 14, C)
    i, j, k = np.floor(b.X + 40), np.floor(b.Y + 40), np.floor(b.Z + 40)
    row = np.floor(j / 3)
    b.paint((b.Y > 14) & (j % 3 < 2) & ((k + row * 2) % 5 < 2) & (b.Y < 20), K)
    b.paint((b.Y > 19) & (i % 3 < 1.5) & ((k + np.floor(i / 3) * 2) % 5 < 2), K)
    h = m.part("Head", (-10, 13, -27), (10, 41, -3), (0, 19, -8), "Body")
    h.put(rb(h, -4, 4, 15, 23, -13, -5, 1.4), Y)
    h.put(rb(h, -7, 7, 19, 31, -20, -9, 2.4), Y)
    h.put(rb(h, -4, 4, 19, 23, -23, -19, 1), C)
    h.put(rb(h, -2, 2, 22, 24, -24, -21), K)
    h.paint(rb(h, -1, 1, 20, 22, -24, -22), K, True)
    h.paint(rb2(h, 1, 2, 19, 25, -21, -18) | rb2(h, 4, 5, 19, 22, -21, -19), K)
    h.paint(rb2(h, 5, 8, 19, 22, -21, -10), C)
    i, k, j = np.floor(h.X + 40), np.floor(h.Z + 40), np.floor(h.Y)
    h.paint((h.Y > 30) & (i % 3 == 1) & ((k + np.floor(i / 3)) % 3 == 0), K)
    h.paint(rb2(h, 6, 8, 23, 30, -17, -9) & (j % 3 == 0) & ((k + j) % 4 < 2), K)
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 8), 29, 33, -15, -12, 1), Y)
        h.paint(rb(h, *side(s, 5, 7), 30, 32, -15, -14), P, True)
        h.paint(rb(h, *side(s, 4, 8), 32, 33, -15, -12), K)
    face(m, 2, 23, -20, "L", iris="ff9a1e", brow=K)
    for nm, z in (("LegF", -9), ("LegB", 7)):
        p = leg(m, nm, 1, 4, z, z + 4, 13, Y, C, 1, toe=1, toes=3)
        p.paint((p.Y > 3) & (np.floor(p.Y) % 3 == 0) & ((np.floor(p.Z + 40) + np.floor(p.Y / 3)) % 3 == 0), K)

    def rings(q, P_, at):
        q.paint((at < .6) & (np.floor(at * 18) % 3 == 0) & (np.floor(q.X + 40) % 2 == 0), K)
        q.paint((at > .6) & (np.floor(at * 14) % 2 == 0), K)
        q.paint(at > .93, C)
    tail(m, curve("s", 27), (1.4, 1.8), Y, (0, 18, 11), extra=rings, pad=4)
    return finish(m)


def hippo():
    m = Model("Hippo", .44)
    V, V2, P, P2, K, W = "9a86ac", "7d698f", "eeaab4", "d98b98", "2c2233", "fff6e4"
    b = m.part("Body", (-12, 4, -14), (12, 28, 16), (0, 9, 0))
    b.put(rb(b, -8, 8, 7, 22, -10, 11, 3.6), V)
    b.paint(b.Y < 10, P)
    b.paint(rb2(b, 7, 9, 11, 12, -6, 6) | rb2(b, 7, 9, 14, 15, 3, 8), V2)
    b.paint(rb2(b, 2, 4, 21, 23, -2, 0) | rb2(b, 4, 6, 20, 23, 4, 6) | rb2(b, 0, 2, 21, 23, 7, 8), V2)
    h = m.part("Head", (-13, 6, -34), (13, 36, -5), (0, 14, -8), "Body")
    h.put(rb(h, -8, 8, 11, 25, -21, -7, 2.8), V)
    h.put(rb(h, -9, 9, 13, 20, -30, -18, 2.6), V)
    h.paint(rb(h, -10, 10, 12, 15, -31, -19), P)
    h.put(rb2(h, 3, 7, 19, 21, -29, -25, .6), V)
    h.paint(rb2(h, 4, 6, 20, 22, -29, -26), K)
    h.put(rb2(h, 5, 7, 9.5, 13, -29, -27), W)
    h.put(rb2(h, 1, 3, 11, 13, -29, -28), W)
    for s in (1, -1):
        h.put(rb(h, *side(s, 5, 9), 24, 28, -13, -10, 1), V)
        h.paint(rb(h, *side(s, 6, 8), 25, 27, -13, -12), P2, True)
    j = m.part("Jaw", (-10, 3, -32), (10, 14, -12), (0, 11, -15), "Head")
    j.put(rb(j, -8, 8, 6, 10, -29, -13, 2), V2)
    j.paint(j.Y > 9, P)
    j.put(rb(j, -4, 4, 10, 11, -26, -15), P2)
    j.put(rb2(j, 3, 5, 10, 14, -28, -26), W)
    j.paint(rb(j, -9, 9, 5, 7, -30, -26), V)
    blush(h, 6, 8, 20, 21, -21, "ff94a6")
    face(m, 2, 20, -21, "M", iris="6b3f8c", brow="4a3a5a")
    leg(m, "LegF", 3, 8, -9, -4, 9, V, V2, 2, toe=1, toes=3, claw=P)
    leg(m, "LegB", 3, 8, 5, 10, 9, V, V2, 2, toe=1, toes=3, claw=P)

    def fan(q, P_, at):
        e = P_[-1]
        for a in range(4):
            r = a * math.pi / 2
            q.put(q.cap((0, e[1], e[2]), (4.6 * math.sin(r), e[1] + 4.6 * math.cos(r), e[2] + .5), 1.5, 1.7) < 0, V2 if a % 2 else V)
        q.put(rb(q, -1, 1, e[1] - 1, e[1] + 1, e[2], e[2] + 3), P2)
    tail(m, [(0, 0, 0), (0, .5, 3), (0, 1, 6)], (1.6, 1.2), V, (0, 16, 10.5), extra=fan, pad=7)
    return finish(m)


def chameleon():
    m = Model("Chameleon", .34)
    G, G2, Y, T, R, K = "46c25e", "2c9a4a", "ffd84a", "2fb8c4", "ff5f7a", "1f2f28"
    b = m.part("Body", (-9, 5, -13), (9, 30, 14), (0, 10, 0))
    b.put(rb(b, -4, 4, 9, 20, -9, 9, 2.2), G)
    b.put(rb(b, -5, 5, 10, 18, -6, 6, 2), G)
    for k, z in enumerate(range(-8, 8, 4)):
        b.paint(rb2(b, 2, 6, 10 + k % 2, 20, z, z + 2), T if k % 2 else Y)
    b.paint(b.Y < 11, "b9e86a")
    for k, z in enumerate(range(-8, 9, 2)):
        b.put(rb(b, -1, 1, 19, 22 + k % 2, z, z + 1), Y if k % 2 else R)
    h = m.part("Head", (-13, 8, -30), (13, 41, -4), (0, 15, -7), "Body")
    h.put(rb(h, -6, 6, 13, 25, -19, -7, 2), G)
    h.put(rb(h, -4, 4, 13, 18, -24, -17, 1.2), G)
    h.paint(rb(h, -5, 5, 13, 14, -25, -16), Y)
    h.paint(rb2(h, 1, 2, 17, 18, -25, -23), K, True)
    for k, (z0, z1, y1) in enumerate(((-15, -12, 28), (-12, -9, 31), (-9, -6, 34), (-6, -4, 32))):
        h.put(rb(h, -2, 2, 23, y1, z0, z1), G2 if k % 2 else G)
        h.put(rb(h, -1, 1, y1 - 1, y1 + 1, z0, z1), R)
    h.paint(rb2(h, 5, 7, 14, 17, -15, -8), T)
    h.paint(rb2(h, 5, 7, 20, 22, -13, -8), Y)
    for s in (1, -1):
        h.put(rb(h, *side(s, 5, 9), 17, 24, -18, -12, 1.6), G2)
        h.put(rb(h, *side(s, 8, 10), 19, 22, -17, -14), Y)
        h.paint(rb(h, *side(s, 9, 10), 20, 21, -16, -15), K, True)
    j = m.part("Jaw", (-6, 7, -29), (6, 15, -12), (0, 13, -15), "Head")
    j.put(rb(j, -4, 4, 10, 13, -23, -13, 1), G2)
    j.put(rb(j, -1, 1, 12, 13.5, -27, -15), R)
    j.put(rb(j, -2, 2, 11, 14, -29, -26, .6), R)
    face(m, 1, 18, -19, "M", iris="ff8a1e", brow=G2)
    leg(m, "LegF", 3, 6, -8, -5, 10, G, G2, 2, toe=2, toes=2, claw=Y, r=0)
    leg(m, "LegB", 3, 6, 4, 7, 10, G, G2, 2, toe=2, toes=2, claw=Y, r=0)

    def bands(q, P_, at):
        q.paint(np.floor(at * 15) % 3 == 0, Y)
        q.paint(np.floor(at * 15) % 3 == 1, T)
    pts = [(0, 0, 0), (0, -.5, 3), (0, 0, 6), (0, 2, 9)] + [(0, 6.5 + 4.6 * (1 - i / 16) * math.sin(-math.pi / 2 + i * .52), 9.5 + 4.6 * (1 - i / 16) * math.cos(-math.pi / 2 + i * .52)) for i in range(1, 15)]
    tail(m, pts, lambda t: 2.0 - .8 * t, G, (0, 14, 8), extra=bands, pad=4)
    return finish(m)


def lemur():
    m = Model("Lemur", .28)
    S, S2, W, K, O = "a9a6b4", "85818f", "fbfaf6", "26222c", "ff9a1e"
    b = m.part("Body", (-8, 4, -11), (8, 23, 12), (0, 9, 0))
    b.put(rb(b, -4, 4, 8, 18, -7, 8, 2.2), S)
    b.put(rb(b, -5, 5, 8, 17, 0, 8, 2.2), S)
    b.paint(rb(b, -3, 3, 7, 15, -9, 6) & ((b.Y < 10) | (b.Z < -5)), W)
    b.paint(rb(b, -1, 1, 16, 20, -6, 9), S2)
    h = m.part("Head", (-11, 11, -24), (11, 38, -2), (0, 15, -6), "Body")
    h.put(rb(h, -7, 7, 13, 25, -17, -6, 2.4), W)
    h.paint(rb(h, -8, 8, 22, 26, -18, -5) | rb(h, -8, 8, 12, 26, -11, -5), S)
    h.paint(rb2(h, 1, 7, 16, 22, -18, -15), K)
    h.put(rb(h, -3, 3, 13, 17, -21, -16, 1), W)
    h.put(rb(h, -2, 2, 15, 18, -23, -19), K)
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 9), 23, 28, -13, -10, 1), W)
        h.put(rb(h, *side(s, 5, 8), 27, 30, -13, -11), W)
        h.paint(rb(h, *side(s, 5, 8), 24, 28, -13, -12), S2, True)
    face(m, 2, 17, -17, "M", iris=O, brow=W, white=False)
    leg(m, "LegF", 1, 4, -6, -3, 9, S, K, 2, toe=1, toes=2, r=0)
    leg(m, "LegB", 2, 5, 3, 7, 9, S, K, 2, toe=2, toes=2)

    def rings(q, P_, at):
        k = np.floor(at * 11) % 2 == 0
        q.paint(k, K)
        q.paint(~k, W)
        q.paint(at > .94, K)
    tail(m, curve("s", 33), lambda t: 1.6 + 1.5 * math.sin(math.pi * min(.15 + t * .7, 1)), W, (0, 14, 7), extra=rings, pad=4)
    return finish(m)


ALL = dict(Horse=horse, Squirrel=squirrel, Skunk=skunk, Scarecrow=scarecrow, Cheetah=cheetah, Hippo=hippo, Chameleon=chameleon, Lemur=lemur)
