"""Myth temple: LittleImp, Basilisk, Nekomata, Griffin, Manticore, JadeLion, Kitsune, Phoenix, Hydra, WorldSerpent."""
import math

import numpy as np

from critter import WHITE, blush, curve, face, finish, leg, pair, pom, rb, rb2, side, tail
from vox import Model, mul


def imp():
    m = Model("LittleImp", .33)
    R, R2, O, K, Y, P = "ea4438", "b82a2c", "ffb03a", "2a1420", "ffe27a", "8a2fd0"
    b = m.part("Body", (-9, 5, -8), (9, 26, 10), (0, 10, 0))
    b.put(rb(b, -5, 5, 8, 20, -4, 5, 2.2), R)
    b.paint(rb(b, -3, 3, 8, 17, -6, -3), O)
    b.put(rb(b, -5, 5, 8, 11, -5, 6, 1), K)
    b.paint(rb(b, -1, 1, 9, 11, -6, -4), Y, True)
    h = m.part("Head", (-14, 16, -17), (14, 46, 8), (0, 19, 0), "Body")
    h.put(rb(h, -8, 8, 18, 32, -9, 5, 2.8), R)
    h.put(rb(h, -2, 2, 22, 24, -11, -8), R2)
    h.paint(rb(h, -4, 4, 20, 21, -10, -8) | rb2(h, 4, 5, 21, 22, -10, -8), K, True)
    h.paint(rb2(h, 2, 3, 19, 21, -10, -8), WHITE, True)
    for s in (1, -1):
        h.put(rb(h, *side(s, 3, 6), 31, 35, -5, -2), Y)
        h.put(rb(h, *side(s, 5, 8), 34, 38, -5, -2), O)
        h.put(rb(h, *side(s, 6, 8), 37, 41, -4, -2), K)
        h.put(rb(h, *side(s, 8, 11), 24, 28, -3, 1), R2)
        h.put(rb(h, *side(s, 10, 13), 26, 30, -2, 0), R2)
        h.paint(rb(h, *side(s, 8, 11), 25, 27, -3, -2), O, True)
    h.put(rb(h, -1, 1, 31, 36, -8, -4) | rb(h, -2, 2, 31, 34, -7, -2), K)
    blush(h, 6, 8, 22, 23, -9, O)
    face(m, 2, 23, -9, "L", iris="ffd23c", brow=K)

    def wing(w, sx):
        for k in range(7):
            w.put(rb(w, *sx(3 + k * 1.6, 5 + k * 1.6), 17 - (k % 3) * 2 + k * .6, 21 + k * .8, 5, 6), P if k % 3 else K)
        w.put(rb(w, *sx(3, 14), 20, 22, 4, 6), K)
    pair(m, ("WingR", "WingL"), (1, 10, 2), (17, 30, 9), (3, 19, 5), "Body", wing)
    leg(m, "LegB", 1, 5, -2, 2, 9, R, K, 3, toe=2, toes=2)

    def arrow(q, P_, at):
        q.paint(np.floor(at * 12) % 3 == 0, R2)
        e = P_[-1]
        y, z = round(e[1]), round(e[2])
        for k in range(6):
            q.put(rb(q, -6 + k, 6 - k, y + k, y + 1 + k, z - 1, z + 1), K if k < 1 else O)
    tail(m, curve("s", 26), (1.3, 1.1), R, (0, 11, 4.5), extra=arrow, pad=8)
    return finish(m)


def basilisk():
    m = Model("Basilisk", .42)
    G, G2, Y, C, R, K = "5fa04a", "3f7434", "ffe03d", "e6eaa0", "e23c3c", "1f2a18"
    b = m.part("Body", (-9, -1, -13), (9, 22, 10), (0, 5, 0))
    b.put(rb(b, -6, 6, 1, 13, -10, 5, 3), G)

    def scale(p, y0, y1):
        p.paint((p.Y > y0) & ((np.floor(p.X + 60) + np.floor(p.Z + 60) * 2) % 6 < 2), G2)
        p.paint(p.Y < y1, C)
        p.paint((p.Y < y1) & (np.floor(p.Z + 60) % 3 == 0), mul(C, .86))
    scale(b, 6, 4)
    for z in range(-7, 5, 3):
        b.put(rb(b, -1, 1, 12, 15, z, z + 2), Y)
    h = m.part("Head", (-14, 4, -30), (14, 45, 0), (0, 9, -7), "Body")
    h.put(rb(h, -4, 4, 6, 24, -15, -6, 2), G)
    h.paint(rb(h, -3, 3, 5, 22, -16, -13), C)
    h.paint(rb(h, -3, 3, 5, 22, -16, -13) & (np.floor(h.Y) % 3 == 0), mul(C, .86))
    h.put(rb(h, -7, 7, 20, 33, -22, -9, 2.6), G)
    h.put(rb(h, -5, 5, 20, 25, -27, -20, 1.6), G)
    h.paint(rb2(h, 2, 3, 23, 24, -28, -26), K, True)
    h.put(rb2(h, 3, 4, 16, 20.5, -26, -24), WHITE)
    h.put(rb(h, -.9, 1, 19, 21, -31, -26) | rb(h, -2, -1, 19, 21, -30, -29) | rb(h, 1, 2, 19, 21, -30, -29), R)
    for k, (y, z) in enumerate(((36, -19), (39, -16), (38, -13), (35, -10))):
        h.put(rb(h, -1, 1, 32, y, z, z + 2), R if k % 2 else mul(R, .8))
    for s in (1, -1):
        for k in range(5):
            h.put(rb(h, *side(s, 5, 13 - k), 21 + k * 3, 23.5 + k * 3, -13 + k % 2, -11 + k % 2), Y if k % 2 else G2)
    face(m, 2, 25, -22, "L", iris=Y, brow=K)
    p = m.part("Hind", (-8, -1, 1), (8, 18, 20), (0, 5, 4), "Body")
    p.put(rb(p, -5, 5, 1, 11, 2, 17, 3), G)
    scale(p, 5, 4)
    for z in range(5, 16, 3):
        p.put(rb(p, -1, 1, 10, 13, z, z + 2), Y)
    q = m.part("Hind2", (-7, -1, 13), (7, 15, 33), (0, 5, 16), "Hind")
    q.put(rb(q, -4, 4, 1, 9, 14, 30, 2.4), G)
    scale(q, 4, 3)
    for z in range(17, 29, 3):
        q.put(rb(q, -1, 1, 8, 10, z, z + 2), Y)

    def rattle(t, P_, at):
        t.paint((np.floor(at * 16) % 3 == 0) & (at < .7), G2)
        t.paint(at > .72, Y)
        t.paint((at > .72) & (np.floor(at * 22) % 2 == 0), "d99a12")
    tail(m, [(0, 0, 0), (0, -.5, 5), (0, 0, 10), (0, 3, 14), (0, 7, 16)], lambda t: 2.8 - 1.2 * t + (.9 if t > .72 and int(t * 22) % 2 else 0), G, (0, 5, 29), extra=rattle, pad=4)
    return finish(m)


def nekomata():
    m = Model("Nekomata", .37)
    K, K2, O, Y, W, P, B = "35304a", "221e33", "ff7a3d", "ffd23c", "f4eefc", "ff9ab8", "5fc8ff"
    b = m.part("Body", (-9, 7, -12), (9, 27, 14), (0, 12, 0))
    b.put(rb(b, -5, 5, 11, 21, -9, 10, 2.4), K)
    b.paint(rb(b, -3, 3, 10, 19, -10, 6) & ((b.Y < 13) | (b.Z < -8)), W)
    b.paint((b.Y > 14) & (np.floor(b.Z + 40) % 5 == 0), O)
    b.put(rb(b, -6, 6, 15, 23, -4, 5, 1.4), "c23a4a")
    b.paint(rb(b, -7, 7, 15, 17, -5, 6), Y)
    b.paint(rb2(b, 5, 7, 18, 21, -1, 2), Y, True)
    h = m.part("Head", (-12, 13, -27), (12, 44, -2), (0, 18, -7), "Body")
    h.put(rb(h, -7, 7, 17, 29, -19, -7, 2.4), K)
    h.put(rb(h, -4, 4, 17, 21, -21, -18, 1.2), W)
    h.put(rb(h, -1, 1, 20, 21, -22, -20), P)
    h.paint(rb2(h, 1, 2, 18, 19, -22, -20) | rb(h, -1, 1, 19, 20, -22, -20), K2, True)
    h.put(rb2(h, 4, 9, 19, 20, -20, -19) | rb2(h, 4, 9, 17, 18, -20, -19), W)
    h.paint(rb(h, -1, 1, 25, 30, -20, -8) | rb2(h, 2, 3, 26, 30, -20, -10), O)
    h.put(rb(h, -1.5, 1.5, 28.5, 31, -20, -16), Y)
    for s in (1, -1):
        h.put(rb(h, *side(s, 2, 7), 28, 31, -14, -11), K)
        h.put(rb(h, *side(s, 4, 7), 31, 35, -14, -11), K)
        h.put(rb(h, *side(s, 5, 7), 34, 37, -13, -11), O)
        h.paint(rb(h, *side(s, 3, 6), 29, 32, -14, -13), P, True)
    h.put(rb(h, -5, 5, 15, 18, -14, -7, 1), Y)
    pom(h, (0, 14, -16), (2, 2, 2), .8, Y)
    face(m, 2, 21, -19, "L", iris=Y, brow=O)
    leg(m, "LegF", 1, 5, -8, -4, 12, K, W, 3, toe=1, toes=2)
    leg(m, "LegB", 1, 5, 5, 9, 12, K, W, 3, toe=1, toes=2)

    def two(q, P_, at):
        q.cut(q.Y > -99)
        for s in (1, -1):
            pts = [(s * (1 + 6 * t ** .8), 24 * t - 3 * t * t, 11 * math.sin(t * 2.2)) for t in np.linspace(0, 1, 12)]
            d = q.chain(pts, [1.5 + .7 * math.sin(math.pi * t) for t in np.linspace(0, 1, 12)])
            q.put(d, K)
            q.paint((d < 0) & (np.floor(q.Y) % 5 < 2) & (q.Y > 4), O)
            e = pts[-1]
            for k in range(5):
                q.put(rb(q, e[0] - 2.4 + k * .45, e[0] + 2.4 - k * .45, e[1] + k * 1.6 - 1, e[1] + k * 1.6 + 1, e[2] - 2.2 + k * .4, e[2] + 2.2 - k * .4), B if k < 3 else WHITE)
    tail(m, [(0, 0, 0), (0, 12, 10), (0, 24, 10)], (1.5, 1.5), K, (0, 18, 9), extra=two, pad=14)
    return finish(m)


def feather(m, tones, pivot, root, span, rise, chord):
    """wing of stepped feather rows: tones = (cover, middle, tip)"""
    def one(w, sx):
        s = 1 if sx(1, 2)[0] > 0 else -1
        X = w.X * s
        i = np.floor(X)
        n = span
        t = (i - root) / n
        top = np.floor(pivot[1] + np.interp(t, [0, .55, 1], [0, rise, rise * .55]))
        z0 = np.floor(pivot[2] + np.interp(t, [0, .5, 1], [-3, -4, 1]))
        reach = np.floor(np.interp(t, [0, .3, .75, 1], [chord * .7, chord, chord * .8, chord * .35]))
        d = np.floor(w.Z) - z0
        y = top - np.floor(d * .35)
        on = ((np.floor(w.Y) == y) | (np.floor(w.Y) == y - 1)) & (d >= 0) & (d < reach + (i.astype(int) % 3 == 0)) & (i >= root) & (i < root + n)
        w.put(on, tones[1])
        w.paint(on & (d < reach * .35), tones[0])
        w.paint(on & (d >= reach * .72), tones[2])
        w.put((i >= root) & (i < root + n) & (np.abs(w.Y - top) < 1.6) & (np.abs(w.Z - z0) < 1.6), tones[0])
    pair(m, ("WingR", "WingL"), (root - 2, pivot[1] - 10, pivot[2] - 8), (root + span + 2, pivot[1] + rise + 5, pivot[2] + chord + 8), pivot, "Body", one)


def griffin():
    m = Model("Griffin", .46)
    G, G2, W, W2, Y, K, B = "e0a94a", "b87f2c", "fffaf0", "e4d8c4", "ffb52a", "33252a", "8a5a30"
    b = m.part("Body", (-10, 8, -14), (10, 32, 16), (0, 14, 0))
    b.put(rb(b, -6, 6, 13, 25, -4, 12, 2.6), G)
    b.put(rb(b, -7, 7, 12, 27, -11, 0, 3), W)
    b.paint((b.Z < 1) & ((np.floor(b.Y) + np.floor(b.A)) % 4 == 0), W2)
    b.paint((b.Y < 15) & (b.Z > 0), mul(G, 1.12))
    h = m.part("Head", (-10, 18, -33), (10, 54, -2), (0, 24, -8), "Body")
    h.put(rb(h, -5, 5, 20, 32, -15, -5, 2), W)
    h.put(rb(h, -7, 7, 28, 41, -21, -7, 2.6), W)
    h.paint((h.Y < 30) & ((np.floor(h.Y) + np.floor(h.A)) % 4 == 0), W2)
    h.put(rb(h, -3, 3, 29, 34, -26, -20, 1), Y)
    h.put(rb(h, -2, 2, 27, 33, -29, -24, .8), Y)
    h.put(rb(h, -1, 1, 25, 29, -29, -27), mul(Y, .8))
    h.paint(rb2(h, 2, 3, 32, 33, -26, -24), K, True)
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 7), 39, 45, -12, -9), W2)
        h.put(rb(h, *side(s, 5, 7), 44, 48, -11, -9), B)
    for k in range(4):
        h.put(rb(h, -1.5, 1.5, 40 - k * 3, 44 - k * 3, -11 + k * 1.6, -7 + k * 1.6), B if k % 2 else W2)
    face(m, 2, 34, -21, "L", iris="ff9a1e", brow=B)
    feather(m, (W, B, G2), (6, 24, -3), 6, 24, 13, 14)
    p = leg(m, "LegF", 2, 6, -9, -5, 14, W, Y, 6, toe=2, toes=3, claw=K)
    leg(m, "LegB", 2, 7, 6, 11, 14, G, G2, 2, toe=1, toes=3, claw=K)

    def tuft(q, P_, at):
        e = P_[-1]
        pom(q, (0, round(e[1]) + 2, round(e[2])), (3, 4.5, 3), 1.4, B)
        q.put(rb(q, -1, 1, e[1] + 6, e[1] + 9, e[2] - 1, e[2] + 1), B)
    tail(m, curve("s", 27), (1.8, 1.3), G, (0, 21, 11), extra=tuft, pad=10)
    return finish(m)


def manticore():
    m = Model("Manticore", .47)
    R, R2, M, M2, C, K, Y, P, S = "c85a34", "9c4024", "7a2430", "5a1824", "ffd9a8", "2a161c", "ffcf4a", "c94fd8", "8a3fae"
    b = m.part("Body", (-10, 8, -14), (10, 31, 16), (0, 14, 0))
    b.put(rb(b, -7, 7, 13, 26, -10, 12, 2.8), R)
    b.paint(b.Y < 15, C)
    b.paint(rb2(b, 6, 8, 17, 25, -4, 12) & (np.floor(b.Z + 40) % 5 < 1), R2)
    h = m.part("Head", (-13, 14, -31), (13, 50, 0), (0, 22, -8), "Body")
    r = np.sqrt(h.X ** 2 + (h.Y - 30) ** 2)
    a = np.arctan2(h.Y - 30, h.X)
    h.put((r < 10.6 + 1.4 * np.sign(np.sin(a * 9))) & (h.Z > -16) & (h.Z < -7), M)
    h.put((r < 9 + 1.4 * np.sign(np.cos(a * 8))) & (h.Z > -18) & (h.Z < -14), M2)
    h.put(rb(h, -7, 7, 23, 36, -22, -10, 2.4), R)
    h.put(rb(h, -4, 4, 23, 28, -26, -21, 1.2), C)
    h.put(rb(h, -2, 2, 27, 29, -27, -24), K)
    h.paint(rb(h, -3, 3, 24, 25, -27, -25), K, True)
    h.put(rb2(h, 2, 3, 21, 25, -26, -24), WHITE)
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 7), 36, 41, -17, -14), Y)
        h.put(rb(h, *side(s, 6, 8), 40, 45, -16, -14), mul(Y, .8))
        h.put(rb(h, *side(s, 6, 10), 33, 37, -18, -15, .8), R)
    face(m, 2, 28, -22, "L", iris="9dff3a", brow=M2)
    feather(m, (M2, P, S), (6, 25, -2), 6, 19, 11, 12)
    leg(m, "LegF", 2, 7, -9, -4, 14, R, R2, 2, toe=1, toes=3, claw=C)
    leg(m, "LegB", 2, 7, 6, 11, 14, R, R2, 2, toe=1, toes=3, claw=C)

    def sting(q, P_, at):
        q.cut(q.Y > -99)
        pts = [(0, 0, 0), (0, 3, 5), (0, 8, 9), (0, 14, 11), (0, 20, 10), (0, 25, 6), (0, 27, 1)]
        q.put(q.chain(pts, [2, 2, 1.9, 1.8, 1.7, 1.6, 1.6]), mul(S, .7))
        for k, p_ in enumerate(pts):
            w = 3 - k * .18
            q.put(q.rbox((0, p_[1], p_[2] + 1), (w, w * .95, w * .95), 1) < -.02, S if k % 2 else mul(S, .78))
            q.put(rb(q, -1, 1, p_[1] - 1, p_[1] + 1, p_[2] + 2, p_[2] + 4.6), P)
        q.put(q.rbox((0, 27, -3), (3.4, 3.2, 3.6), 1.4) < -.02, P)
        q.put(rb(q, -1.5, 1.5, 24, 27, -8, -5) | rb(q, -1, 1, 22, 25, -10, -7), Y)
        q.put(rb(q, -.9, 1, 20.5, 23, -11, -9), WHITE)
    tail(m, [(0, 0, 0), (0, 14, 6), (0, 27, 0)], (2, 2), S, (0, 21, 11), extra=sting, pad=12)
    return finish(m)


def jade():
    m = Model("JadeLion", .48)
    J, J2, J3, Y, Y2, R, K = "4fd0a2", "2f9d7c", "a8f5dc", "ffcf3a", "d99a12", "e2453e", "17332c"
    b = m.part("Body", (-10, 7, -14), (10, 31, 16), (0, 13, 0))
    b.put(rb(b, -7, 7, 12, 26, -11, 12, 3), J)
    b.paint(b.Y < 14, J2)
    for s in (1, -1):
        for y, z in ((19, -3), (19, 6), (23, 1)):
            k = (np.abs(b.Y - y) < 2.1) & (np.abs(b.Z - z) < 2.1) & rb(b, *side(s, 6, 8), 0, 40, -20, 20)
            b.paint(k & ((np.abs(b.Y - y) > 1) | (np.abs(b.Z - z) > 1)), J3)
    b.put(rb(b, -8, 8, 15, 18, -12, -3, 1), R)
    b.paint(rb(b, -9, 9, 16, 17, -13, -2) & (np.floor(b.X + b.Z + 60) % 3 == 0), Y, True)
    b.put(rb(b, -2, 2, 11, 16, -14, -11, .8), Y)
    b.paint(rb(b, -1, 1, 11, 13, -15, -13), K, True)
    h = m.part("Head", (-14, 13, -32), (14, 50, 0), (0, 21, -8), "Body")
    h.put(rb(h, -9, 9, 20, 38, -20, -7, 2.6), J)
    for k in range(5):
        for s in (1, -1):
            pom(h, (s * (9.5 - (k % 2)), 20 + k * 4.4, -12 + (k % 2)), (2.5, 2.4, 3), 1, J2 if k % 2 else J3)
            h.paint((np.abs(h.X - s * 11) < 1) & (np.abs(h.Y - 20 - k * 4.4) < 1) & (np.abs(h.Z + 12) < 1.2), Y)
    for k in range(-2, 3):
        pom(h, (k * 4, 38.5 + (2 - abs(k)) * .8, -11), (2.4, 2.5, 3), 1, J3 if k % 2 else J2)
    h.put(rb(h, -5, 5, 20, 27, -26, -19, 1.6), J)
    h.paint(rb(h, -5, 5, 21, 23, -27, -21), K)
    h.paint(rb(h, -5, 5, 22, 23, -27, -21) & (np.floor(h.X + 40) % 2 == 0), WHITE)
    h.paint(rb(h, -5, 5, 21, 22, -27, -21) & (np.floor(h.X + 40) % 2 == 1), WHITE)
    h.put(rb(h, -3, 3, 25, 28, -28, -24, 1), Y)
    h.put(rb2(h, 2, 6, 33, 35, -22, -19), Y)
    h.put(rb(h, -1.5, 1.5, 32, 38, -22, -19), Y)
    h.put(rb(h, -1, 1, 34, 36, -23, -21), R)
    face(m, 2, 28, -20, "L", iris=Y, brow=J2, white=True)
    for nm, z in (("LegF", -10), ("LegB", 5)):
        p = leg(m, nm, 3, 8, z, z + 5, 13, J, J2, 3, toe=2, toes=3, claw=Y, r=1.2)
        p.paint((p.Y > 6) & (p.Y < 8), Y)

    def flame(q, P_, at):
        q.paint(np.floor(at * 7) % 2 == 0, J2)
        for k in (5, 10, 15):
            if k < len(P_):
                pom(q, tuple(np.array(P_[k]) + (0, 1, 1)), (3, 3, 3), 1.2, J3)
        e = P_[-1]
        for k in range(6):
            w = 3.6 - k * .55
            q.put(rb(q, -w, w, e[1] + k * 1.6, e[1] + k * 1.6 + 2, e[2] - w, e[2] + w), Y if k > 3 else (J if k % 2 else J3))
    tail(m, curve("flag", 21), (2.4, 2.4), J, (0, 21, 11), extra=flame, pad=12)
    return finish(m)


def kitsune():
    m = Model("Kitsune", .44)
    W, W2, O, O2, R, Y, K, B = "fff8f0", "efdcc8", "ff8f45", "e2652a", "e2353e", "ffd23c", "3a1f24", "5fd0ff"
    b = m.part("Body", (-9, 9, -13), (9, 30, 14), (0, 14, 0))
    b.put(rb(b, -5, 5, 13, 23, -9, 10, 2.4), W)
    b.put(rb(b, -6, 6, 12, 25, -11, -3, 2.4), W)
    b.paint(rb2(b, 4, 7, 17, 22, -2, 9) & (np.floor(b.Z - b.Y + 80) % 5 < 2), O)
    b.put(rb(b, -7, 7, 20, 22, -10, -3, 1), R)
    b.put(rb(b, -2, 2, 15, 21, -13, -10, .8), Y)
    b.paint(rb(b, -1, 1, 15, 17, -14, -12), K, True)
    h = m.part("Head", (-11, 15, -30), (11, 52, -2), (0, 21, -7), "Body")
    h.put(rb(h, -7, 7, 21, 34, -19, -7, 2.4), W)
    h.put(rb(h, -3, 3, 21, 25, -25, -18, 1), W)
    h.put(rb(h, -1, 1, 24, 26, -26, -23), K)
    h.paint(rb2(h, 5, 8, 21, 24, -20, -10), O)
    h.paint(rb(h, -1, 1, 30, 35, -20, -9), R)
    h.paint(rb2(h, 1, 2, 31, 33, -20, -18) | rb2(h, 3, 5, 32, 33, -20, -18), R, True)
    h.paint(rb2(h, 6, 8, 26, 27, -16, -10) | rb2(h, 6, 8, 28, 29, -14, -10), R)
    for s in (1, -1):
        for k, (y0, y1, a, c) in enumerate(((32, 36, 2, 7), (35, 39, 3, 7), (38, 42, 4, 7), (41, 45, 5, 7))):
            h.put(rb(h, *side(s, a, c), y0, y1, -13, -10), W if k < 2 else O)
        h.paint(rb(h, *side(s, 4, 6), 33, 40, -13, -12), "ffb0a0", True)
    h.put(rb(h, 7, 9, 29, 37, -17, -9, .6), W)
    h.paint(rb(h, 8, 10, 31, 33, -16, -13) | rb(h, 8, 10, 31, 33, -12, -10), R, True)
    h.paint(rb(h, 8, 10, 34, 36, -15, -11), Y, True)
    blush(h, 5, 7, 25, 26, -19, "ff9a8a")
    face(m, 2, 26, -19, "L", iris=Y, brow=O2)
    leg(m, "LegF", 1, 5, -8, -4, 14, W, O, 4, toe=1, toes=2)
    leg(m, "LegB", 1, 5, 5, 9, 14, W, O, 4, toe=1, toes=2)

    def nine(q, P_, at):
        q.cut(q.Y > -99)
        for n in range(9):
            a = (n - 4) * .36
            L = 25 - abs(n - 4) * 1.1
            pts = [(math.sin(a) * L * t, math.cos(a) * L * t * .92 + 1.5 * math.sin(t * 5 + n), 5 + 6 * math.sin(t * 2.4) + (n % 2) * 2.2 - 4 * (1 - t)) for t in np.linspace(0, 1, 10)]
            rad = [1.1 + 1.9 * math.sin(math.pi * min(.06 + t * .85, 1)) for t in np.linspace(0, 1, 10)]
            d = q.chain(pts, rad)
            q.put(d, W if n % 2 else W2)
            far = np.sqrt(q.X ** 2 + (q.Y) ** 2)
            q.paint((d < 0) & (far > L * .7), O)
            q.paint((d < 0) & (far > L * .87), O2 if n % 2 else R)
        q.put(rb(q, -2, 2, -1, 3, -1, 5, 1), W)
    tail(m, [(0, 0, 0), (0, 14, 8), (0, 27, 8)], (1.5, 1.5), W, (0, 20, 9), extra=nine, pad=26)
    return finish(m)


def phoenix():
    m = Model("Phoenix", .5)
    R, O, Y, W, D, K = "f0432e", "ff8a2a", "ffd83c", "fff6c8", "b8242c", "3a141c"
    b = m.part("Body", (-9, 6, -11), (9, 28, 13), (0, 11, 0))
    b.put(rb(b, -6, 6, 9, 22, -8, 9, 3.2), R)
    b.paint(rb(b, -4, 4, 8, 20, -9, 6) & ((b.Y < 12) | (b.Z < -6)), O)
    b.paint(rb(b, -3, 3, 11, 17, -9, -6) & ((np.floor(b.Y) + np.floor(b.A)) % 2 == 0), Y)
    b.paint((b.Y > 18) & ((np.floor(b.X + 40) + np.floor(b.Z + 40)) % 3 == 0), D)
    h = m.part("Head", (-9, 14, -27), (9, 58, 3), (0, 19, -5), "Body")
    h.put(rb(h, -4, 4, 16, 29, -11, -3, 1.8), R)
    h.paint(rb(h, -3, 3, 16, 27, -12, -9), Y)
    h.put(rb(h, -7, 7, 26, 38, -17, -5, 2.6), R)
    h.paint(rb2(h, 1, 7, 27, 34, -18, -14), O)
    h.put(rb(h, -2, 2, 28, 31, -23, -16, .8), Y)
    h.put(rb(h, -1, 1, 26, 29, -24, -21), mul(Y, .8))
    for k, (x, y, z, c) in enumerate(((0, 50, -13, Y), (0, 47, -9, O), (0, 43, -5, R), (-3, 45, -11, O), (3, 45, -11, O), (-5, 41, -9, R), (5, 41, -9, R))):
        h.put(h.cap((x * .6, 36, z), (x * 1.2, y, z + 5), 1.7, .8) < 0, c)
        h.put(rb(h, x * 1.2 - 1, x * 1.2 + 1, y, y + 2, z + 4, z + 6), W)
    face(m, 2, 31, -17, "L", iris=Y, brow=D)
    feather(m, (R, O, Y), (6, 20, -2), 5, 26, 15, 16)
    p = leg(m, "LegB", 1, 4, 0, 3, 10, Y, r=0)
    p.put(rb(p, 1, 5, 6, 11, -1, 4, 1), O)
    p.put(rb(p, 0, 2, 0, 1, -4, 3) | rb(p, 3, 5, 0, 1, -4, 3), Y)

    def fire(q, P_, at):
        q.cut(q.Y > -99)
        for n, (x, L, up) in enumerate(((0, 34, 6), (-5, 29, 3), (5, 29, 3), (-10, 23, 0), (10, 23, 0))):
            pts = [(x * t ** 1.2, up * math.sin(t * 3) + 5 * t * t, L * t) for t in np.linspace(0, 1, 10)]
            d = q.chain(pts, [1.6 + 1.1 * math.sin(math.pi * t) for t in np.linspace(0, 1, 10)])
            q.put(d, R)
            q.paint((d < 0) & (q.Z > L * .35), O)
            q.paint((d < 0) & (q.Z > L * .65), Y)
            e = pts[-1]
            pom(q, (e[0], e[1] + 1, e[2]), (2.6, 3.4, 2.6), 1.2, O)
            pom(q, (e[0], e[1] + 1, e[2] + .6), (1.5, 2, 2.6), .6, W)
            q.put(rb(q, e[0] - 1, e[0] + 1, e[1] + 3, e[1] + 7, e[2] - 1, e[2] + 1), Y)
    tail(m, [(0, 0, 0), (0, 5, 17), (0, 8, 34)], (2, 2), R, (0, 15, 8), extra=fire, pad=14)
    return finish(m)


def hydra():
    m = Model("Hydra", .6)
    G, G2, L, C, K, Y, T = "45a862", "2f7d48", "b8f56a", "e8f0b0", "17281c", "ffd23c", "2f8f8a"
    b = m.part("Body", (-14, 7, -16), (14, 38, 17), (0, 13, 0))
    b.put(rb(b, -9, 9, 11, 27, -11, 12, 4), G)
    b.paint(b.Y < 14, C)
    b.paint((b.Y > 14) & ((np.floor(b.X + 60) + np.floor(b.Y + 60) * 2 + np.floor(b.Z + 60)) % 7 == 0), G2)
    for z in range(-6, 11, 4):
        b.put(rb(b, -1, 1, 26, 30, z, z + 2), L)

    def neck(p, base, tip, ang, tone):
        pts = [np.array(base) + (np.array(tip) - np.array(base)) * t + np.array((0, 0, 5 * math.sin(t * math.pi))) for t in np.linspace(0, 1, 7)]
        d = p.chain([tuple(q) for q in pts], [4, 3.7, 3.4, 3.2, 3.1, 3.1, 3.1])
        p.put(d, tone)
        p.paint((d < 0) & (np.floor(p.Y) % 4 == 0), mul(tone, .8))
    for s in (1, -1):
        neck(b, (s * 5, 22, -7), (s * 11, 34, -10), 0, T)
    h = m.part("Head", (-10, 18, -38), (10, 66, -2), (0, 24, -9), "Body")
    neck(h, (0, 22, -10), (0, 46, -14), 0, G)
    h.put(rb(h, -7, 7, 43, 56, -23, -10, 2.4), G)
    h.put(rb(h, -5, 5, 43, 49, -32, -21, 1.6), G)
    h.paint(rb(h, -6, 6, 42, 45, -33, -12), C)
    h.paint(rb2(h, 1, 3, 48, 49, -33, -30), K, True)
    for x in (-4, -1, 3):
        h.put(rb(h, x, x + 1, 41, 43.5, -31, -30), WHITE)
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 7), 55, 61, -15, -12), Y)
        h.put(rb(h, *side(s, 7, 10), 47, 53, -14, -12), L)
    for y in (55, 50, 44, 38, 32):
        h.put(rb(h, -1, 1, y, y + 3, -11 + (56 - y) * .02, -8), L)
    face(m, 2, 49, -23, "L", iris=Y, brow=G2)

    def mini(w, sx):
        s = 1 if sx(1, 2)[0] > 0 else -1
        neck(w, (s * 10.5, 31, -10), (s * 14, 42, -15), 0, T)
        w.put(rb(w, *sx(8.9, 20), 40, 51, -24, -13, 2.2), T)
        w.put(rb(w, *sx(10.9, 18), 40, 45, -31, -22, 1.4), T)
        w.paint(rb(w, *sx(8, 21), 39, 42, -32, -14), C)
        for x in (11, 16):
            w.paint(rb(w, *sx(x - .1, x + 2), 45, 49, -25, -22), "1d1a27", True)
            w.paint(rb(w, *sx(x + .9, x + 2), 47, 49, -25, -22), WHITE, True)
            w.paint(rb(w, *sx(x - .1, x + 1), 45, 46, -25, -22), Y, True)
            w.put(rb(w, *sx(x, x + 1), 38, 40.5, -30, -29), WHITE)
            w.put(rb(w, *sx(x, x + 2), 50, 55, -18, -16), Y)
    pair(m, ("WingR", "WingL"), (6, 26, -34), (23, 58, -3), (10, 32, -10), "Body", mini)
    leg(m, "LegF", 4, 10, -10, -4, 14, G, G2, 3, toe=2, toes=3, claw=C)
    leg(m, "LegB", 4, 10, 5, 11, 14, G, G2, 3, toe=2, toes=3, claw=C)

    def split(q, P_, at):
        q.paint(np.floor(at * 12) % 3 == 0, G2)
        for k in range(3, len(P_) - 1, 4):
            q.put(rb(q, -1, 1, P_[k][1] + 2, P_[k][1] + 5.5, P_[k][2] - 1, P_[k][2] + 1), L)
        e = P_[-1]
        for s, up in ((-1, 2), (1, 2), (0, 7)):
            pts = [(s * 7 * t, e[1] + up * t, e[2] + 13 * t) for t in np.linspace(0, 1, 6)]
            d = q.chain(pts, [2.1, 2, 1.8, 1.6, 1.4, 1.2])
            q.put(d, G if s else T)
            pom(q, tuple(np.array(pts[-1]) + (0, 0, 1)), (2.2, 2.2, 3), 1, L)
    tail(m, curve("back", 26), (4.4, 2.3), G, (0, 19, 10.5), extra=split, pad=20)
    return finish(m)


def serpent():
    m = Model("WorldSerpent", .74)
    T, T2, Y, Y2, C, K, V = "2f8c9c", "1f6474", "ffd23c", "d99a12", "d8f5e8", "10262e", "7ff0ff"

    def scale(p, y1):
        p.paint(((np.floor(p.X + 60) + np.floor(p.Z + 60)) % 4 == 0) & (np.floor(p.Y + p.Z + 60) % 2 == 0), T2)
        p.paint((np.floor(p.Z + 60) % 7 == 0), Y)
        p.paint(p.Y < y1, C)
    b = m.part("Body", (-12, -1, -15), (12, 28, 14), (0, 7, 0))
    b.put(rb(b, -8, 8, 1, 17, -12, 8, 4), T)
    scale(b, 4)
    for z in range(-9, 7, 4):
        b.put(rb(b, -1, 1, 16, 21, z, z + 2), Y)
        b.put(rb(b, -1, 1, 20, 23, z + 1, z + 3), V)
    h = m.part("Head", (-17, 6, -42), (17, 62, 0), (0, 12, -9), "Body")
    d = h.chain([(0, 9, -9), (0, 18, -14), (0, 28, -15), (0, 36, -16)], [6.4, 6, 5.4, 5])
    h.put(d, T)
    h.paint((d < 0) & (np.floor(h.Y) % 6 == 0), Y)
    h.paint((d < 0) & (h.Z < -16) & (h.A < 3.1) & (h.Y < 32), C)
    h.put(rb(h, -8, 8, 31, 45, -26, -10, 3), T)
    h.put(rb(h, -6, 6, 31, 38, -37, -24, 2), T)
    h.paint(rb2(h, 2, 4, 36, 38, -38, -34), K)
    h.paint(rb(h, -7, 7, 30, 33, -38, -14), C)
    h.put(rb2(h, 4, 5, 27, 31.5, -36, -34) | rb2(h, 4, 5, 28.5, 31.5, -30, -28), WHITE)
    for s in (1, -1):
        for k in range(4):
            h.put(rb(h, *side(s, 4 + k, 7 + k), 44 + k * 3.4, 48 + k * 3.4, -16 + k * 2, -13 + k * 2), Y if k % 2 else Y2)
        for k in range(4):
            h.put(rb(h, *side(s, 7, 15 - k * 2), 30 + k * 3.6, 32.5 + k * 3.6, -14, -11), V if k % 2 else T2)
        h.put(h.cap((s * 5, 34, -35), (s * 11, 27, -33), 1.3, 1) < 0, Y)
    for y, z in ((44, -20), (45, -16), (41, -10), (35, -10), (28, -9), (21, -7)):
        h.put(rb(h, -1.5, 1.5, y, y + 4, z - 1, z + 2), Y if y % 2 else V)
    h.put(rb(h, -2, 2, 43, 47, -26, -22, .8), V)
    face(m, 3, 38, -26, "L", iris=Y, brow=Y2)
    j = m.part("Jaw", (-8, 20, -37), (8, 34, -14), (0, 31, -18), "Head")
    j.put(rb(j, -5, 5, 26, 29, -34, -17, 1.4), T2)
    j.paint(j.Y < 27.5, C)
    j.put(rb(j, -3, 3, 29, 30, -32, -18), "ff7a8a")
    p = m.part("Hind", (-10, -1, 3), (10, 25, 27), (0, 7, 7), "Body")
    p.put(rb(p, -7, 7, 1, 15, 4, 24, 3.6), T)
    scale(p, 4)
    for z in range(8, 22, 4):
        p.put(rb(p, -1, 1, 14, 19, z, z + 2), Y)
    q = m.part("Hind2", (-9, -1, 20), (9, 22, 45), (0, 7, 23), "Hind")
    q.put(rb(q, -6, 6, 1, 13, 21, 42, 3), T)
    scale(q, 4)
    for z in range(25, 40, 4):
        q.put(rb(q, -1, 1, 12, 16, z, z + 2), Y)

    def orb(t, P_, at):
        t.paint(np.floor(at * 14) % 3 == 0, Y)
        e = P_[-1]
        for k in range(8):
            w = 1.5 + 4 * math.sin(math.pi * (k + 1) / 9)
            t.put(rb(t, -1.5, 1.5, e[1] - w * .4, e[1] + w, e[2] + k - 1, e[2] + k), V if k % 2 else Y)
            t.put(rb(t, -w, w, e[1] - 1, e[1] + 1, e[2] + k - 1, e[2] + k), Y2 if k % 2 else V)
    tail(m, [(0, 0, 0), (0, -1, 7), (0, 0, 14), (0, 4, 20), (0, 9, 24)], (4.6, 1.8), T, (0, 7, 41), extra=orb, pad=11)
    return finish(m)


ALL = dict(LittleImp=imp, Basilisk=basilisk, Nekomata=nekomata, Griffin=griffin, Manticore=manticore, JadeLion=jade, Kitsune=kitsune, Phoenix=phoenix, Hydra=hydra, WorldSerpent=serpent)
