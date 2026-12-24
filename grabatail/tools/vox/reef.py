"""Coral reef: Turtle, Seahorse, Clownfish, Lobster, Pufferfish, ThresherShark, Mermaid, Kraken. They hover a little above the sand."""
import math

import numpy as np

from critter import WHITE, blush, curve, face, finish, leg, pair, pom, rb, rb2, side, tail
from vox import Model, mul


def vfin(q, rows, colour, dark, x=1):
    """flat upright fin: rows of (z, y0, y1)"""
    for k, (z, y0, y1) in enumerate(rows):
        q.put(rb(q, -x, x, y0, y1, z, z + 1), dark if k % 3 == 2 else colour)


def turtle():
    m = Model("Turtle", .4)
    G, G2, S, S2, C, Y, K = "6cc26a", "459a52", "b07a3e", "7f5226", "f3e2ae", "ffd75a", "23322a"
    b = m.part("Body", (-13, 2, -13), (13, 26, 15), (0, 6, 0))
    b.put(rb(b, -9, 9, 6, 11, -10, 11, 2), C)
    b.put(rb(b, -10, 10, 9, 13, -11, 12, 3), S2)
    b.put(rb(b, -9, 9, 12, 18, -9, 10, 3), S)
    b.put(rb(b, -6, 6, 16, 21, -6, 7, 2.6), S)
    b.paint((b.Y > 12) & ((np.floor(b.X + 42) % 6 == 0) | (np.floor(b.Z + 41) % 6 == 0)), S2)
    b.paint((b.Y > 12) & (np.floor(b.X + 42) % 6 == 3) & (np.floor(b.Z + 41) % 6 == 3), Y)
    b.put(rb(b, 2, 4, 20, 25, 2, 4), "ff6f8f")
    b.put(rb(b, 4, 6, 21, 23, 2, 4) | rb(b, 0, 2, 22, 24, 2, 4), "ff6f8f")
    h = m.part("Head", (-9, 6, -31), (9, 32, -4), (0, 12, -9), "Body")
    h.put(rb(h, -3, 3, 9, 16, -16, -7, 1.4), G)
    h.put(rb(h, -7, 7, 11, 23, -25, -13, 2.6), G)
    h.paint(rb(h, -4, 4, 10, 14, -26, -14), C)
    h.put(rb(h, -3, 3, 11, 15, -28, -24, 1), C)
    h.paint(rb(h, -2, 2, 12, 13, -29, -27), K, True)
    h.paint(rb2(h, 1, 2, 14, 15, -29, -27), K, True)
    h.paint(rb2(h, 1, 3, 21, 24, -22, -20) | rb2(h, 4, 6, 21, 24, -18, -16) | rb2(h, 0, 2, 21, 24, -17, -15), G2)
    blush(h, 5, 7, 14, 15, -25)
    face(m, 2, 15, -25, "L", iris="3f8f4a", brow=G2)

    def fin(w, sx):
        w.put(rb(w, *sx(8, 13), 8, 11, -9, -3, 1), G)
        w.put(rb(w, *sx(12, 18), 8, 10, -7, 0, .8), G)
        w.put(rb(w, *sx(17, 21), 8, 10, -4, 2, .8), G)
        w.paint(((np.floor(w.X + 60) + np.floor(w.Z + 60) * 2) % 5 == 0), G2)
    pair(m, ("WingR", "WingL"), (6, 6, -11), (23, 13, 5), (9, 9, -6), "Body", fin)
    p = m.part("LegB", (5, 5, 6), (15, 11, 17), (7, 9, 8), "Body")
    p.put(rb(p, 6, 11, 7, 10, 7, 14, .8), G)
    p.paint(((np.floor(p.X + 60) + np.floor(p.Z + 60) * 2) % 5 == 0), G2)

    def nub(q, P, at):
        q.paint(np.floor(at * 6) % 2 == 1, G2)
    tail(m, [(0, 0, 0), (0, 0, 3), (0, .5, 6), (0, 1.5, 9)], (2.4, .9), G, (0, 9, 10), extra=nub, pad=3)
    return finish(m)


def seahorse():
    m = Model("Seahorse", .36)
    Y, Y2, C, R, R2, K = "ffb93a", "e88a1c", "fff0b8", "ff6f61", "e04a4a", "4a2a1c"
    b = m.part("Body", (-9, 3, -9), (9, 32, 12), (0, 16, 0))
    b.put(rb(b, -5, 5, 15, 28, -6, 5, 2.4), Y)
    b.put(rb(b, -4, 4, 10, 18, -4, 6, 2), Y)
    b.put(rb(b, -3, 3, 6, 12, -2, 6, 1.4), Y)
    b.paint(rb(b, -3, 3, 5, 28, -8, 1) & (b.Z < -1), C)
    b.paint(np.floor(b.Y) % 3 == 0, Y2)
    vf = [(5, 17, 26), (6, 17, 27), (7, 18, 27), (8, 19, 26), (9, 20, 25)]
    vfin(b, vf, R, R2)
    h = m.part("Head", (-9, 23, -26), (9, 53, 7), (0, 28, -2), "Body")
    h.put(rb(h, -3, 3, 25, 32, -7, 3, 1.4), Y)
    h.put(rb(h, -6, 6, 29, 41, -12, 2, 2.4), Y)
    h.put(rb(h, -2, 2, 29, 33, -21, -11), Y)
    h.put(rb(h, -3, 3, 28.8, 34, -23, -20, .8), Y2)
    h.paint(rb(h, -1, 1, 30, 32, -24, -22), K, True)
    for k, (z, y) in enumerate(((-9, 45), (-6, 47), (-3, 46), (0, 44))):
        h.put(rb(h, -1, 1, 40, y, z, z + 2), R if k % 2 else R2)
    h.put(rb(h, -1, 1, 34, 39, 1, 5) | rb(h, -1, 1, 28, 33, 2, 5), R)
    h.put(rb2(h, 5, 7, 34, 38, -5, -1), R)
    h.paint(rb2(h, 5, 7, 31, 32, -7, -2), Y2)
    blush(h, 4, 6, 31, 32, -12, "ff9a7a")
    face(m, 1, 33, -12, "L", iris="2fb6d8", brow=Y2)

    def fin(w, sx):
        w.put(rb(w, *sx(5, 7), 20, 26, -2, 2, .6), R)
        w.put(rb(w, *sx(5, 6), 19, 27, 1, 5), R)
        w.paint(np.floor(w.Y) % 2 == 0, R2)
    pair(m, ("WingR", "WingL"), (4, 17, -4), (9, 29, 7), (5, 23, 0), "Body", fin)

    def curl(q, P, at):
        q.paint(np.floor(at * 14) % 3 == 0, Y2)
    pts = [(0, 0, 0), (0, -3, 1.5), (0, -5.5, 4)] + [(0, -3.6 - 4.2 * (1 - i / 17) * math.sin(math.pi / 2 - i * .5 + .3), 8.6 - 4.2 * (1 - i / 17) * math.cos(math.pi / 2 - i * .5 + .3)) for i in range(0, 14)]
    tail(m, pts, lambda t: 2.4 - 1.1 * t, Y, (0, 8, 3), extra=curl, pad=4)
    return finish(m)


def clown():
    m = Model("Clownfish", .33)
    O, O2, W, K = "ff8426", "e0611a", "fffdf6", "2a2028"
    b = m.part("Body", (-9, 2, -15), (9, 34, 9), (0, 12, 0))
    b.put(rb(b, -6, 6, 6, 22, -10, 5, 3.2), O)
    b.put(rb(b, -5, 5, 7, 20, 2, 7, 2), O)
    b.paint(rb(b, -8, 8, 0, 40, -4, 0), W)
    b.paint(rb(b, -8, 8, 0, 40, -5, -4) | rb(b, -8, 8, 0, 40, 0, 1), K)
    vfin(b, [(-7 + k, 20, 23 + round(4 * math.sin(math.pi * (k + 1) / 14))) for k in range(13)], O, O2)
    b.paint(rb(b, -1, 1, 25, 34, -8, 9), K)
    vfin(b, [(-2 + k, 4 - k // 2, 8) for k in range(5)], O, O2)
    h = m.part("Head", (-9, 3, -20), (9, 27, -5), (0, 13, -8), "Body")
    h.put(rb(h, -7, 7, 6, 20, -16, -8, 2.8), O)
    h.put(rb(h, -3, 3, 7, 11, -18, -15, 1), O2)
    h.paint(rb(h, -2, 2, 8, 9, -19, -17), K, True)
    h.paint(rb(h, -9, 9, 0, 30, -10, -7), W)
    h.paint(rb(h, -9, 9, 0, 30, -11, -10), K)
    blush(h, 5, 7, 9, 10, -16)
    face(m, 2, 11, -16, "L", iris="2f8fe8", brow=O2)

    def fin(w, sx):
        w.put(rb(w, *sx(6, 9), 8, 13, -3, 1, .6), O)
        w.put(rb(w, *sx(8, 12), 7, 13, -1, 4, .6), O)
        w.paint(w.A > 10.9, K)
        w.paint((np.floor(w.Y) % 2 == 0) & (w.A > 8), O2)
    pair(m, ("WingR", "WingL"), (4, 5, -6), (14, 16, 6), (6, 11, -2), "Body", fin)
    p = m.part("Hind", (-6, 5, 2), (6, 22, 16), (0, 13, 5), "Body")
    p.put(rb(p, -4, 4, 8, 18, 4, 11, 2), O)
    p.put(rb(p, -3, 3, 10, 16, 9, 14, 1), O)
    p.paint(rb(p, -6, 6, 0, 30, 9, 11), W)
    p.paint(rb(p, -6, 6, 0, 30, 8, 9) | rb(p, -6, 6, 0, 30, 11, 12), K)

    def fork(q, P, at):
        e = P[-1]
        for k in range(9):
            t = 2 + k * .9
            q.put(rb(q, -1, 1, e[1] - t, e[1] + t, e[2] + k - 1, e[2] + k), K if k > 6 else (O2 if k % 3 == 2 else O))
        q.cut(rb(q, -1, 1, e[1] - 3, e[1] + 3, e[2] + 6, e[2] + 9))
    tail(m, [(0, 0, 0), (0, 0, 2), (0, 0, 4)], (2.4, 1.6), O, (0, 13, 13), extra=fork, pad=12)
    return finish(m)


def lobster():
    m = Model("Lobster", .38)
    R, R2, O, C, K, W = "e2462f", "b52f24", "ff9a5e", "ffd0a0", "2a1a20", "fff4e6"
    b = m.part("Body", (-10, 2, -13), (10, 24, 9), (0, 8, 0))
    b.put(rb(b, -6, 6, 6, 16, -9, 7, 2.6), R)
    b.paint(b.Y < 8, C)
    b.paint(rb(b, -7, 7, 0, 30, -1, 0) | rb(b, -1, 1, 12, 20, -9, 8), R2)
    b.paint(rb2(b, 2, 4, 14, 18, -5, -3) | rb2(b, 3, 5, 13, 18, 3, 5), O)
    for z in (-6, -2, 2):
        b.put(rb2(b, 6, 9, 6, 8, z, z + 2) | rb2(b, 8, 10, 1, 7, z, z + 2), R2)
        b.paint(rb2(b, 8, 10, 0, 3, z, z + 2), O)
    h = m.part("Head", (-14, 5, -34), (14, 40, -4), (0, 12, -7), "Body")
    h.put(rb(h, -7, 7, 8, 21, -18, -6, 2.6), R)
    h.paint(rb(h, -4, 4, 7, 11, -19, -14), C)
    h.put(rb(h, -1, 1, 20, 24, -17, -8), R2)
    h.put(rb(h, -2, 2, 9, 11, -20, -17), O)
    h.paint(rb(h, -1, 1, 9, 10, -21, -19), K, True)
    for s in (1, -1):
        for k in range(9):
            h.put(rb(h, *side(s, 3 + k * .5, 5 + k * .5), 20 + k * 1.6, 22.4 + k * 1.6, -16 - k, -13.6 - k), O if k % 2 else R2)
        h.put(rb(h, *side(s, 2, 3), 7, 9, -23, -17) | rb(h, *side(s, 4, 5), 7, 9, -22, -17), O)
    blush(h, 5, 7, 11, 12, -18, "ff9a8a")
    face(m, 2, 12, -18, "L", iris="ffb02e", brow=R2)

    def claw(w, sx):
        w.put(rb(w, *sx(6, 11), 9, 13, -8, -4, 1), R2)
        w.put(rb(w, *sx(9, 13), 9, 13, -14, -6, 1), R2)
        w.put(rb(w, *sx(8, 17), 7, 16, -23, -13, 2.4), R)
        w.put(rb(w, *sx(8, 11), 8, 15, -30, -21, 1), R)
        w.put(rb(w, *sx(13, 17), 8, 15, -32, -21, 1.2), R)
        w.paint(rb(w, *sx(10, 11), 7, 16, -31, -22) | rb(w, *sx(13, 14), 7, 16, -33, -22), W)
        w.paint(rb(w, *sx(10, 15), 14, 17, -20, -16), O)
    pair(m, ("WingR", "WingL"), (4, 4, -35), (20, 19, -2), (7, 11, -5), "Body", claw)
    p = m.part("Hind", (-7, 3, 4), (7, 18, 22), (0, 10, 7), "Body")
    for k in range(4):
        p.put(rb(p, -5.5 + k * .5, 5.5 - k * .5, 6 + k * .4, 14 - k * .6, 5 + k * 4, 9.5 + k * 4, 1.4), R if k % 2 else R2)
        p.put(rb2(p, 4.5 - k * .5, 6.5 - k * .5, 5, 8, 6 + k * 4, 8 + k * 4), O)
    p.paint(p.Y < 7, C)

    def fan(q, P, at):
        e = P[-1]
        for a in range(-2, 3):
            r = a * .5
            for t in range(1, 10):
                w = 1.4 if t < 8 else .9
                x, z = math.sin(r) * t, math.cos(r) * t
                q.put(rb(q, x - w, x + w, e[1] - 1 + (a % 2) * .9, e[1] + 1 + (a % 2) * .9, e[2] + z - 1, e[2] + z + 1), O if t > 7 else (R if a % 2 else R2))
    tail(m, [(0, 0, 0), (0, 0, 1.5), (0, 0, 3)], (2.2, 1.8), R2, (0, 9.4, 20.6), extra=fan, pad=12)
    return finish(m)


def puffer():
    m = Model("Pufferfish", .42)
    Y, Y2, B, C, O, K = "ffd84a", "e8b02a", "9a6a2a", "fff8e0", "ff9a3c", "2f2430"
    b = m.part("Body", (-16, 0, -12), (16, 34, 15), (0, 14, 0))
    b.put(rb(b, -10, 10, 4, 25, -8, 10, 5), Y)
    b.paint(b.Y < 11, C)
    n = 0
    for y in (8, 13, 18, 23):
        for z in (-3, 2, 7):
            n += 1
            for s in (1, -1):
                w = 10 if y in (13, 18) else 9
                b.put(rb(b, *side(s, w - 1, w + 2), y - 1, y + 1, z - 1, z + 1), O if n % 2 else B)
                b.put(rb(b, *side(s, w + 1, w + 3), y, y + 1, z, z + 1), WHITE)
    for x in (-6, -2, 2, 6):
        for z in (-4, 1, 6):
            b.put(rb(b, x - 1, x + 1, 24, 26.5, z - 1, z + 1), B if (x + z) % 4 else O)
            b.put(rb(b, x - 1, x, 26, 28, z - 1, z), WHITE)
    b.paint((b.Y > 17) & ((np.floor(b.X / 3 + 40) + np.floor(b.Z / 3 + 40)) % 3 == 0) & (b.A < 9), Y2)
    h = m.part("Head", (-12, 4, -18), (12, 28, -3), (0, 14, -5), "Body")
    h.put(rb(h, -9, 9, 6, 23, -13, -6, 3.4), Y)
    h.paint(h.Y < 11, C)
    h.put(rb(h, -4, 4, 8, 13, -16, -12, 1.4), O)
    h.paint(rb(h, -2, 2, 10, 11, -17, -15), K, True)
    h.put(rb(h, -1, 1, 10, 12, -17, -15), WHITE)
    h.paint(rb2(h, 2, 4, 21, 24, -13, -8) | rb2(h, 6, 8, 20, 24, -12, -9), B)
    blush(h, 6, 8, 11, 12, -13)
    face(m, 3, 13, -13, "L", iris="2fb08a", brow=B)

    def fin(w, sx):
        w.put(rb(w, *sx(9, 12), 11, 17, -3, 2, .6), O)
        w.put(rb(w, *sx(11, 15), 10, 18, -1, 4, .8), O)
        w.paint(np.floor(w.Y) % 2 == 0, mul(O, .85))
    pair(m, ("WingR", "WingL"), (7, 8, -6), (17, 20, 6), (10, 14, -1), "Body", fin)

    def nub(q, P, at):
        e = P[-1]
        for k in range(6):
            q.put(rb(q, -1, 1, e[1] - 2 - k * .6, e[1] + 2 + k * .6, e[2] + k - 1, e[2] + k), mul(O, .85) if k % 3 == 2 else O)
    tail(m, [(0, 0, 0), (0, 0, 2), (0, 0, 4)], (2.6, 1.6), Y, (0, 14, 9.5), extra=nub, pad=9)
    return finish(m)


def shark(name, brick, A, A2, C, tail_fn, trim=None):
    m = Model(name, brick)
    K = "1f2638"
    b = m.part("Body", (-9, 3, -13), (9, 37, 14), (0, 14, 0))
    b.put(rb(b, -6, 6, 7, 22, -10, 8, 3.2), A)
    b.put(rb(b, -5, 5, 8, 21, 4, 11, 2.4), A)
    b.paint(b.Y < 12, C)
    vfin(b, [(-4 + k, 20, 23 + min(k * 1.6, 10)) for k in range(8)] + [(4 + k, 20, 30 - k * 3) for k in range(2)], A, A2)
    b.paint(rb2(b, 5, 7, 12, 17, -8, -7) | rb2(b, 5, 7, 12, 17, -5, -4) | rb2(b, 5, 7, 12, 17, -2, -1), A2)
    h = m.part("Head", (-10, 4, -33), (10, 30, -5), (0, 14, -9), "Body")
    h.put(rb(h, -7, 7, 9, 23, -20, -8, 2.2), A)
    h.put(rb(h, -5, 5, 11.9, 16, -28, -18, 1.4), A)
    h.paint(h.Y < 13, C)
    h.paint(rb2(h, 2, 3, 14, 15, -29, -27), K, True)
    for x in (-4, -2, 0, 2):
        h.put(rb(h, x, x + 1, 11, 13.5, -26, -25), WHITE)
    j = m.part("Jaw", (-7, 4, -29), (7, 12, -12), (0, 11, -15), "Head")
    j.put(rb(j, -5, 5, 7, 10, -25, -13, 1.4), C)
    j.put(rb(j, -3, 3, 9, 10.5, -23, -14), "ff7a7a")
    for x in (-3, -1, 1):
        j.put(rb(j, x, x + 1, 10, 12, -25, -24), WHITE)
    blush(h, 5, 7, 14, 15, -20)
    face(m, 2, 16, -20, "L", iris="39c8ff", brow=A2)

    def fin(w, sx):
        for k in range(5):
            w.put(rb(w, *sx(5 + k * 2.4, 8.5 + k * 2.4), 9 - k * .5, 11 - k * .5, -5 + k * 1.5, 2 + k * 1.2), A if k < 4 else A2)
    pair(m, ("WingR", "WingL"), (3, 4, -7), (20, 14, 10), (6, 10, -2), "Body", fin)
    p = m.part("Hind", (-6, 6, 7), (6, 28, 25), (0, 15, 9), "Body")
    p.put(rb(p, -4, 4, 10, 20, 8, 16, 2), A)
    p.put(rb(p, -3, 3, 12, 18, 14, 22, 1.4), A)
    p.paint(p.Y < 13, C)
    vfin(p, [(14, 17, 21), (15, 17, 22), (16, 17, 21)], A2, A2)
    if trim:
        trim(m, b, h, p)
    tail(m, [(0, 0, 0), (0, 0, 2), (0, 0, 4)], (2.4, 1.6), A, (0, 15, 21), extra=tail_fn, pad=36 if name == "ThresherShark" else 16)
    return finish(m)


def thresher():
    A, A2 = "4f6a9a", "33486f"

    def whip(q, P, at):
        e = P[-1]
        for k in range(31):
            w = 3.2 * (1 - k / 31) + .9
            y, z = e[1] + 26 * math.sin(k / 30 * 1.5), e[2] + 19 * (1 - math.cos(k / 30 * 1.75))
            q.put(rb(q, -1, 1, y - w, y + w, z - w * .7, z + w * .7), A2 if k % 4 == 0 else A)
        for k in range(7):
            q.put(rb(q, -1, 1, e[1] - 2 - k, e[1] + 1 - k, e[2] + k * .6 - 1, e[2] + 2 + k * .6), A)
        q.paint(q.Y > e[1] + 23, "d9e6ff")
    return shark("ThresherShark", .42, A, A2, "eef4ff", whip)


def rubber():
    A, A2, Y, R = "5cc0f0", "2f94d0", "ffd23c", "ff5a6a"

    def fork(q, P, at):
        e = P[-1]
        for k in range(10):
            q.put(rb(q, -1.5, 1.5, e[1] + k * .9 - 1, e[1] + 3 + k * .9, e[2] + k * .7 - 1, e[2] + 2 + k * .7), A2 if k > 7 else A)
            if k < 7:
                q.put(rb(q, -1.5, 1.5, e[1] - 2 - k * .9, e[1] + 1 - k * .9, e[2] + k * .7 - 1, e[2] + 2 + k * .7), A2 if k > 4 else A)

    def trim(m, b, h, p):
        b.paint(rb(b, -9, 9, 13, 14, -20, 20), A2)
        r = np.sqrt((b.X) ** 2 + (b.Y - 14) ** 2)
        b.put((r > 6.4) & (r < 9) & (b.Z > -3) & (b.Z < 2) & (b.Y > 5), Y)
        b.paint((r > 6.4) & (r < 9.1) & (b.Z > -3) & (b.Z < 2) & (np.floor((np.arctan2(b.Y - 14, b.X) + 4) * 2) % 2 == 0), R)
        h.put(rb(h, -3, 3, 21, 24, -17, -10, 1), Y)
        h.put(rb(h, -2, 2, 23, 25, -15, -12), R)
    return shark("RubberShark", .33, A, A2, "ffffff", fork, trim)


def mermaid():
    m = Model("Mermaid", .4)
    SK, H, H2, T, T2, Y, W, V = "f6c7a4", "ff6fae", "d9478c", "1fc4b2", "139a90", "ffd75a", "fff8ec", "9a6bff"
    b = m.part("Body", (-8, 5, -8), (8, 28, 8), (0, 14, 0))
    b.put(rb(b, -4, 4, 14, 25, -3, 3, 1.4), SK)
    b.put(rb(b, -5, 5, 17, 24, -4, 4, 1.4), V)
    b.paint(rb(b, -6, 6, 20, 21, -5, 5), Y)
    b.paint(rb2(b, 1, 4, 21, 24, -5, -3) & (np.floor(b.A) % 2 == 0), mul(V, 1.2))
    b.put(rb(b, -5, 5, 8, 16, -4, 4, 1.8), T)
    b.paint((b.Y < 15) & ((np.floor(b.X + 40) + np.floor(b.Y)) % 3 == 0), T2)
    b.paint(rb(b, -6, 6, 14, 16, -5, 5), Y)
    b.paint(rb(b, -4, 4, 24, 26, -4, 4), SK)
    h = m.part("Head", (-13, 8, -16), (13, 52, 13), (0, 26, 0), "Body")
    h.put(rb(h, -7, 7, 26, 38, -9, 4, 2.6), SK)
    h.put(rb(h, -8, 8, 33, 41, -8, 6, 2.6), H)
    h.put(rb(h, -8, 8, 22, 38, -1, 6, 2), H)
    h.put(rb(h, -6, 6, 11, 26, 3, 7, 1.4), H)
    h.put(rb2(h, 6, 9, 16, 36, -5, 2, 1), H)
    h.put(rb(h, -7, 7, 35, 40, -10, -7), H)
    h.put(rb2(h, 6, 8, 33, 37, -10, -8), H)
    h.paint(((np.floor(h.X + 40) % 3) == 0) & ((h.Z > 2) | (h.Y > 36) | (h.A > 7)) & (h.Y > 10), H2)
    h.put(rb(h, -8, 8, 39, 41, -9, 2, 2), Y)
    for x, y, c in ((-5, 45, "ff8a5a"), (0, 47, "4fd2ff"), (5, 45, "ff8a5a")):
        h.put(rb(h, x - 1, x + 1, 40, y, -9, -7), Y)
        h.put(rb(h, x - 1, x + 1, y - 1, y + 1, -9, -7), c)
    h.put(rb(h, -10, -7, 36, 38, -7, -5) | rb(h, -9, -8, 35, 39, -7, -5), "ff8a5a")
    h.paint(rb(h, -1, 1, 28, 29, -10, -8), "c2566a", True)
    blush(h, 5, 7, 29, 30, -9, "ff9aa0")
    face(m, 2, 30, -9, "L", iris="19b3d8", brow=H2)

    def arm(w, sx):
        w.put(rb(w, *sx(5, 7), 16, 24, -1, 1.9), SK)
        w.put(rb(w, *sx(6, 8), 12, 18, -4, 0), SK)
        w.paint(rb(w, *sx(4, 9), 15, 17, -5, 3), Y)
    pair(m, ("WingR", "WingL"), (3, 9, -7), (11, 27, 4), (5, 23, 0), "Body", arm)
    p = m.part("Hind", (-6, 3, -3), (6, 14, 16), (0, 10, 1), "Body")
    p.put(rb(p, -4, 4, 6, 13, -1, 7, 2), T)
    p.put(rb(p, -3, 3, 5, 11, 5, 13, 1.6), T)
    p.paint((np.floor(p.X + 40) + np.floor(p.Z + 40)) % 3 == 0, T2)

    def fluke(q, P, at):
        e = P[-1]
        for k in range(10):
            a, c = max(0, k * 1.1 - 3), 1.6 + k * 1.15
            q.put(rb2(q, a, c, e[1] - 1 + k * .25, e[1] + 1 + k * .25, e[2] + k - 1, e[2] + k), "ff7ac6" if k > 7 else ("8ff0e0" if k % 3 == 2 else T))
    tail(m, [(0, 0, 0), (0, 0, 2.5), (0, .5, 5), (0, 1.5, 7)], (2.2, 1.3), T, (0, 8, 12.5), extra=fluke, pad=14)
    return finish(m)


def kraken():
    m = Model("Kraken", .56)
    V, V2, P, P2, Y, K, W = "4a349c", "34226f", "ff6fb0", "d9488c", "ffe27a", "1a1236", "f2ecff"
    b = m.part("Body", (-20, -1, -17), (20, 22, 19), (0, 4, 0))
    b.put(rb(b, -9, 9, 4, 14, -8, 9, 3), V)
    for k in range(8):
        a = k * math.pi / 4 + .39
        if abs(math.cos(a)) > .8 and math.cos(a) > 0:
            pass
        x, z = math.sin(a), math.cos(a)
        d = b.chain([(x * 6, 7, z * 6), (x * 11, 3.5, z * 11), (x * 15, 2, z * 14), (x * 18, 4.5, z * 16)], [2.8, 2.4, 1.9, 1.2])
        b.put(d, V)
        b.paint((d < 0) & (b.Y < 2.1), P)
        b.paint((d < 0) & (np.floor(np.sqrt(b.X ** 2 + b.Z ** 2)) % 4 == 0) & (b.Y > 3), V2)
    h = m.part("Head", (-15, 8, -23), (15, 54, 13), (0, 13, 0), "Body")
    h.put(rb(h, -10, 10, 11, 27, -12, 8, 3.6), V)
    h.put(rb(h, -11, 11, 22, 41, -11, 11, 5), V)
    h.put(rb(h, -7, 7, 38, 46, -7, 8, 3), V)
    h.put(rb(h, -3, 3, 45, 50, -3, 4, 1.4), V2)
    for x, y, z, s in ((11, 30, 0, 2), (11, 35, 5, 1.5), (11, 26, 6, 1.5), (7, 40, -4, 1.5)):
        h.paint((np.abs(h.A - x) < 2.2) & (np.abs(h.Y - y) < s) & (np.abs(h.Z - z) < s), P)
    h.paint(rb2(h, 1, 3, 32, 34, -12, -9) | rb2(h, 5, 7, 34, 36, -12, -9) | rb2(h, 3, 4, 37, 38, -12, -8), P)
    h.put(rb2(h, 10, 14, 32, 40, -2, 5, 1), P2)
    h.put(rb2(h, 13, 15, 35, 42, 0, 4), P)
    h.put(rb(h, -3, 3, 11, 15, -17, -11, 1), Y)
    h.put(rb(h, -1, 1, 9.5, 12, -18, -15), Y)
    h.paint(rb(h, -3, 3, 13, 14, -18, -15), mul(Y, .7), True)
    blush(h, 7, 9, 15, 16, -12, P)
    face(m, 3, 16, -12, "L", iris=Y, brow=V2)

    def wing(w, sx):
        x0 = sx(9, 12)
        pts = [(9, 11, -7), (14, 13, -11), (18, 19, -14), (19, 27, -14), (16, 32, -13), (13, 30, -13)]
        s = 1 if x0[0] > 0 else -1
        d = w.chain([(x * s, y, z) for x, y, z in pts], [2.8, 2.5, 2.2, 1.9, 1.6, 1.2])
        w.put(d, V)
        w.paint((d < 0) & (w.Z < -14) & (np.floor(w.Y) % 3 != 0), P)
        w.paint((d < 0) & (np.floor(w.Y) % 6 == 0), V2)
    pair(m, ("WingR", "WingL"), (4, 6, -19), (24, 37, -3), (9, 11, -7), "Body", wing)

    def suck(q, Q, at):
        q.paint(np.floor(at * 10) % 3 == 0, V2)
        q.paint(q.Y < np.interp(at, np.linspace(0, 1, len(Q)), Q[:, 1]) - 1.3, P)
        e = Q[-1]
        pom(q, (0, round(e[1]), round(e[2])), (3, 2, 4), 1.2, V)
        q.paint(rb(q, -2, 2, -60, round(e[1]) - 1, round(e[2]) - 3, round(e[2]) + 3), P)
    tail(m, curve("s", 30), (3.2, 1.5), V, (0, 9, 8), extra=suck, pad=7)
    return finish(m)


ALL = dict(Turtle=turtle, Seahorse=seahorse, Clownfish=clown, Lobster=lobster, Pufferfish=puffer, ThresherShark=thresher, Mermaid=mermaid, Kraken=kraken, RubberShark=rubber)
