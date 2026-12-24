"""City herd: Cat, Dog, Pigeon, Raccoon, SkaterDog, GoldenPoodle, GarbageKing."""
import math

import numpy as np

from critter import WHITE, blush, curve, face, finish, leg, pair, pom, rb, rb2, side, tail
from vox import Model, mul


def cat():
    m = Model("Cat", .3)
    O, O2, W, P, K, R, Y = "f29b3c", "cf7422", "fffaf0", "ff8fa0", "33232a", "e23b4a", "ffd23c"
    b = m.part("Body", (-8, 5, -11), (8, 24, 12), (0, 10, 0))
    b.put(rb(b, -5, 5, 9, 19, -8, 9, 2.4), O)
    b.paint(rb(b, -4, 4, 8, 17, -9, 8) & ((b.Y < 11) | (b.Z < -7)), W)
    b.paint((b.Y > 12) & (np.floor(b.Z + 40) % 4 == 0), O2)
    h = m.part("Head", (-11, 11, -25), (11, 38, -2), (0, 16, -6), "Body")
    h.put(rb(h, -7, 7, 14, 26, -18, -6, 2.4), O)
    h.put(rb(h, -4, 4, 14, 18, -20, -17, 1.2), W)
    h.put(rb(h, -1, 1, 17, 18, -21, -19), P)
    h.paint(rb(h, -1, 1, 16, 17, -21, -19) | rb2(h, 1, 2, 15, 16, -21, -19), K, True)
    h.put(rb2(h, 4, 9, 16, 17, -19, -18) | rb2(h, 4, 9, 14, 15, -19, -18), WHITE)
    h.paint(rb(h, -1, 1, 23, 27, -18, -7) | rb2(h, 2, 3, 24, 27, -18, -9), O2)
    h.paint(rb2(h, 6, 8, 19, 20, -12, -7) | rb2(h, 6, 8, 22, 23, -12, -7), O2)
    for s in (1, -1):
        h.put(rb(h, *side(s, 2, 7), 25, 28, -13, -10), O)
        h.put(rb(h, *side(s, 4, 7), 28, 31, -13, -10), O)
        h.paint(rb(h, *side(s, 3, 6), 26, 28, -13, -12) | rb(h, *side(s, 5, 6), 28, 30, -13, -12), P, True)
    h.put(rb(h, -5, 5, 12, 15, -14, -6, 1), R)
    h.put(rb(h, -1.5, 1.5, 10, 13, -17, -13), Y)
    h.paint(rb(h, -.5, .5, 10, 12, -18, -16), K, True)
    blush(h, 5, 7, 17, 18, -18)
    face(m, 2, 18, -18, "L", iris="4fc45a", brow=O2)
    leg(m, "LegF", 1, 4, -7, -3, 10, O, W, 2, toe=1, toes=2)
    leg(m, "LegB", 1, 5, 4, 8, 10, O, W, 2, toe=1, toes=2)

    def rings(q, P_, at):
        q.paint(np.floor(at * 11) % 2 == 1, O2)
        q.paint(at > .86, W)
    tail(m, curve("s", 25), (1.5, 1.7), O, (0, 16, 8), extra=rings, pad=4)
    return finish(m)


def ears(m, colour, dark, x, y, z, long, wide=3):
    def one(w, sx):
        w.put(rb(w, *sx(x - 1, x + 2), y - 3, y + 1, z - 2, z + 3, 1), colour)
        w.put(rb(w, *sx(x, x + 2), y - long, y - 1, z - 2, z - 2 + wide + 1, .8), colour)
        w.paint(w.Y < y - long + 3, dark)
    pair(m, ("EarR", "EarL"), (x - 3, y - long - 2, z - 4), (x + 4, y + 3, z + 6), (x, y, z), "Head", one)


def dog():
    m = Model("Dog", .32)
    G, G2, W, K, R, Y, P = "e0a668", "b5793f", "fff4e2", "33252a", "2f8fe8", "ffd23c", "ff7f92"
    b = m.part("Body", (-8, 6, -12), (8, 25, 13), (0, 11, 0))
    b.put(rb(b, -5, 5, 10, 20, -8, 10, 2.4), G)
    b.paint(rb(b, -4, 4, 9, 18, -9, 8) & ((b.Y < 12) | (b.Z < -7)), W)
    b.paint(rb(b, -6, 6, 17, 21, 1, 8), G2)
    h = m.part("Head", (-11, 11, -28), (11, 36, -2), (0, 17, -6), "Body")
    h.put(rb(h, -7, 7, 15, 27, -18, -6, 2.4), G)
    h.put(rb(h, -4, 4, 15, 20, -24, -17, 1.4), W)
    h.put(rb(h, -2, 2, 19, 21, -25, -22), K)
    h.paint(rb(h, -1, 1, 20, 28, -19, -8), W)
    h.paint(rb(h, 1, 8, 19, 25, -19, -14), G2)
    h.put(rb(h, -5, 5, 13, 16, -13, -6, 1), R)
    h.put(rb(h, -1.5, 1.5, 11, 14, -16, -12), Y)
    j = m.part("Jaw", (-5, 8, -26), (5, 17, -12), (0, 15, -16), "Head")
    j.put(rb(j, -3, 3, 13, 15, -23, -15, .8), W)
    j.put(rb(j, -1.5, 1.5, 10, 14.5, -25, -22), P)
    j.put(rb(j, -1.5, 1.5, 14, 15.5, -25, -16), P)
    ears(m, G2, mul(G2, .8), 7, 26, -12, 8)
    face(m, 2, 20, -18, "L", iris="6b3f1c", brow=G2)
    leg(m, "LegF", 1, 5, -7, -3, 11, G, W, 3, toe=1, toes=3)
    leg(m, "LegB", 1, 5, 5, 9, 11, G, W, 3, toe=1, toes=3)

    def tip(q, P_, at):
        q.paint(at > .7, W)
        q.paint(rb(q, -1, 1, -40, 60, -40, 60) & (at < .7), G2)
    tail(m, curve("curl", 19, size=.9), lambda t: 1.6 + 1.1 * math.sin(math.pi * min(.2 + t * .7, 1)), G, (0, 18, 9), extra=tip, pad=4)
    return finish(m)


def pigeon():
    m = Model("Pigeon", .28)
    S, S2, T, V, O, W, K = "8d97ad", "69738a", "3fbf9a", "9a5fd0", "ff8a4a", "f4f4f8", "2c3040"
    b = m.part("Body", (-9, 2, -11), (9, 21, 14), (0, 5, 0))
    b.put(rb(b, -5, 5, 5, 15, -7, 8, 3), S)
    b.put(rb(b, -4, 4, 6, 13, 6, 11, 2), S)
    b.paint(b.Y < 7, W)
    h = m.part("Head", (-8, 8, -19), (8, 33, 2), (0, 12, -4), "Body")
    h.put(rb(h, -4, 4, 10, 19, -9, -2, 1.8), T)
    h.paint((np.floor(h.Y) % 3 == 0), V)
    h.put(rb(h, -6, 6, 17, 28, -13, -2, 2.4), S)
    h.paint(rb2(h, 5, 7, 18, 21, -9, -4), T)
    h.put(rb(h, -2, 2, 19, 21, -17, -12), O)
    h.put(rb(h, -1, 1, 18, 19, -16, -12), mul(O, .8))
    h.put(rb(h, -2, 2, 21, 22, -14, -12), W)
    h.put(rb(h, -1, 0, 27, 31, -7, -6) | rb(h, 1, 2, 27, 30, -6, -5), S2)
    face(m, 2, 21, -13, "M", iris="ff7a2a", brow=S2)

    def wing(w, sx):
        w.put(rb(w, *sx(5, 7), 8, 14, -5, 6, 1), S)
        w.put(rb(w, *sx(5, 7), 7, 12, 2, 10), S)
        w.paint(rb(w, *sx(5, 8), 6, 15, 3, 4) | rb(w, *sx(5, 8), 6, 15, 6, 7), K)
        w.paint(rb(w, *sx(5, 8), 6, 13, 8, 11), S2)
        for k in range(3):
            w.put(rb(w, *sx(5, 6), 7 + k, 8 + k, 9, 12 - k), K)
    pair(m, ("WingR", "WingL"), (3, 4, -8), (9, 17, 14), (5, 13, -2), "Body", wing)
    p = leg(m, "LegB", 1, 3, 0, 2, 5, O, r=0)
    p.put(rb(p, 1, 2, 0, 1, -3, 2) | rb(p, 3, 4, 0, 1, -2, 2) | rb(p, 0, 1, 0, 1, -2, 2), O)

    def fan(q, P_, at):
        e = P_[-1]
        for a in range(-3, 4):
            r = a * .24
            for t in range(4, 13):
                q.put(rb(q, e[0] + math.sin(r) * t - 1, e[0] + math.sin(r) * t + 1, e[1] + (a % 2) * 1 - .5, e[1] + 1.5 + (a % 2), e[2] + math.cos(r) * t - 1, e[2] + math.cos(r) * t + 1), K if t > 10 else (S if a % 2 else S2))
        q.paint(rb(q, -20, 20, -40, 40, e[2] + 8, e[2] + 9), W)
    tail(m, [(0, 0, 0), (0, .5, 1.5), (0, 1, 3)], (2.4, 2), S, (0, 10, 9), extra=fan, pad=15)
    return finish(m)


def raccoon():
    m = Model("Raccoon", .31)
    S, S2, K, W, P, T, T2 = "8b8c9c", "6a6b7c", "272631", "f6f5f2", "2f2a36", "5fae7a", "3f8558"
    b = m.part("Body", (-9, 4, -12), (9, 28, 14), (0, 9, 0))
    b.put(rb(b, -6, 6, 8, 19, -8, 9, 2.8), S)
    b.paint(rb(b, -4, 4, 7, 17, -9, 8) & ((b.Y < 10) | (b.Z < -7)), W)
    b.paint(rb(b, -1, 1, 17, 20, -7, 9), S2)
    b.put(rb(b, -5, 4, 18, 25, 0, 8, 1.6), T)
    b.put(rb(b, -2, 1, 24, 27, 2, 5), T2)
    b.paint(rb(b, -6, 5, 20, 21, -1, 9), T2)
    b.put(rb(b, 2, 5, 24, 26, 1, 4), "ffb52a")
    h = m.part("Head", (-12, 9, -26), (12, 37, -2), (0, 15, -6), "Body")
    h.put(rb(h, -8, 8, 13, 25, -18, -6, 2.6), S)
    h.paint(rb2(h, 3, 9, 12, 16, -19, -8) | rb2(h, 1, 7, 21, 23, -19, -16), W)
    h.paint(rb2(h, 1, 8, 16, 21, -19, -14), K)
    h.paint(rb(h, -1, 1, 18, 26, -19, -8), K)
    h.put(rb(h, -3, 3, 13, 17, -23, -17, 1), W)
    h.put(rb(h, -1.5, 1.5, 16, 18, -25, -22), P)
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 8), 24, 28, -13, -10, .8), S2)
        h.paint(rb(h, *side(s, 5, 7), 25, 27, -13, -12), W, True)
    face(m, 2, 17, -18, "M", iris="ffd23c", brow=W)
    leg(m, "LegF", 2, 5, -7, -3, 9, S2, K, 3, toe=1, toes=2)
    leg(m, "LegB", 2, 6, 4, 8, 9, S2, K, 3, toe=1, toes=2)

    def rings(q, P_, at):
        q.paint(np.floor(at * 9) % 2 == 1, K)
        q.paint(at > .9, K)
    tail(m, curve("s", 24), lambda t: 1.9 + 2.2 * math.sin(math.pi * min(.1 + t * .75, 1)), S, (0, 14, 8), extra=rings, pad=5)
    return finish(m)


def skater():
    m = Model("SkaterDog", .34)
    B, B2, W, K, PK, CY, Y, P = "c98f58", "9a6636", "fff3e0", "2b2430", "ff4f9a", "2fd0e8", "ffd23c", "ff7f92"
    b = m.part("Body", (-10, -1, -17), (10, 30, 18), (0, 0, 0))
    b.put(rb(b, -5, 5, 3, 5, -13, 13, 1), PK)
    b.put(rb(b, -5, 5, 4, 6, -16, -12, .8) | rb(b, -5, 5, 4, 6, 12, 16, .8), PK)
    b.paint((b.Y < 6) & (b.A < 1), Y)
    b.paint((b.Y < 6) & (np.floor(b.Z + 40) % 6 < 1), CY)
    b.put(rb(b, -3, 3, 2, 3, -10, -7) | rb(b, -3, 3, 2, 3, 7, 10), "9aa3b2")
    b.put(rb(b, -5, 5, 13, 24, -6, 7, 2.2), "3a4260")
    b.paint(rb(b, -6, 6, 13, 15, -7, 8) | rb(b, -6, 6, 18, 19, -7, 8), CY)
    b.paint(rb(b, -2, 2, 19, 23, -8, -5), Y, True)
    b.put(rb(b, -4, 4, 11, 14, -5, 6, 1.4), B)
    h = m.part("Head", (-12, 18, -25), (12, 49, 7), (0, 23, -3), "Body")
    h.put(rb(h, -7, 7, 21, 33, -14, -1, 2.4), B)
    h.put(rb(h, -4, 4, 21, 26, -20, -13, 1.4), W)
    h.put(rb(h, -2, 2, 25, 27, -21, -18), K)
    h.paint(rb(h, -1, 1, 26, 34, -15, -4), W)
    h.put(rb(h, -3, 3, 19.5, 22, -18, -12, .8), W)
    h.put(rb(h, 0, 2, 17.8, 21, -20, -17), P)
    h.put(rb(h, -8, 8, 31, 37, -13, 2, 2.4), CY)
    h.paint(rb(h, -1.5, 1.5, 31, 38, -14, 3), Y)
    h.paint(rb(h, -9, 9, 31, 32, -14, 3), K)
    h.put(rb2(h, 2, 5, 32, 34, -15, -12, .6), "20283c")
    h.paint(rb2(h, 3, 4, 33, 34, -15, -14), WHITE, True)
    ears(m, B2, mul(B2, .8), 7, 31, -6, 8)
    face(m, 2, 26, -14, "L", iris="2f9be8", brow=B2)
    leg(m, "LegF", 1, 5, -9, -5, 15, B, W, 8, toe=1, toes=3, over=1)
    leg(m, "LegB", 1, 5, 3, 7, 15, B, W, 8, toe=1, toes=3, over=1)
    for nm in ("LegF", "LegB"):
        p = m.parts[nm]
        p.cut(p.Y < 6)
        p.paint(p.Y < 8, W)
    for nm, z in (("SpinF", -8.5), ("Spin", 8.5)):
        w = m.part(nm, (-6, -1, z - 3), (6, 4, z + 3), (0, 1.5, z), "Body")
        r = np.sqrt((w.Y - 1.5) ** 2 + (w.Z - z) ** 2)
        w.put((w.A > 3) & (w.A < 5) & (np.abs(w.Y - 1.5) < 1.6) & (np.abs(w.Z - z) < 1.6), WHITE)
        w.paint((np.abs(w.Y - 1.5) < .6) & (np.abs(w.Z - z) < .6), PK)
        w.paint((w.Y > 2) & (w.Z > z), "c5cfe4")
        w.put((w.A < 4) & (r < .8), "9aa3b2")

    def tip(q, P_, at):
        q.paint(at > .72, W)
        q.paint((at > .3) & (at < .45), PK)
    tail(m, curve("s", 19), lambda t: 1.5 + 1.2 * math.sin(math.pi * min(.2 + t * .7, 1)), B, (0, 18, 6), extra=tip, pad=4)
    return finish(m)


def poodle():
    m = Model("GoldenPoodle", .34)
    G, G2, G3, W, K, PK, D = "ffd45a", "f0ac24", "fff0a8", "fff8e6", "3a2618", "ff5fa8", "7fe6ff"

    def puff(p, c, h, r=2):
        d = p.rbox(c, h, r) < -.02
        p.put(d, G)
        k = (np.floor(p.X + 60) + np.floor(p.Y + 60) + np.floor(p.Z + 60)) % 3 == 0
        p.paint(d & k, G3)
        p.paint(d & (p.Y < c[1] - h[1] * .4), G2)
    b = m.part("Body", (-10, 8, -14), (10, 32, 14), (0, 14, 0))
    puff(b, (0, 19.5, -4), (7, 7, 6), 2.6)
    b.put(rb(b, -4, 4, 14, 22, 1, 10, 1.8), W)
    b.put(rb(b, -4.9, 5, 16, 21, 2, 4), PK)
    h = m.part("Head", (-14, 16, -30), (14, 58, 2), (0, 23, -7), "Body")
    h.put(rb(h, -3, 3, 20, 30, -13, -6, 1), W)
    h.put(rb(h, -4, 4, 23, 25, -14, -5), PK)
    h.put(rb(h, -1.5, 1.5, 21, 24, -16, -13), D)
    h.put(rb(h, -7, 7, 28, 39, -18, -7, 2.4), W)
    h.put(rb(h, -3, 3, 28, 32, -26, -17, 1), W)
    h.put(rb(h, -1.5, 1.5, 31, 33, -27, -24), K)
    h.paint(rb(h, -1, 1, 29, 30, -27, -25), "d9707a", True)
    puff(h, (0, 42.5, -11), (8, 5.5, 7), 2.6)
    puff(h, (0, 47.5, -10), (5, 3.5, 4.5), 1.8)
    h.put(rb(h, 4, 6, 41, 47, -19, -17), PK)
    h.put(rb(h, 2, 8, 43, 45, -19, -17), PK)
    h.paint(rb(h, 4, 6, 43, 45, -20, -16), D, True)

    def ear(w, sx):
        a, c = sx(7, 11)
        puff(w, ((a + c) / 2, 32.5, -11), (2.4, 6, 3.4), 1.4)
    pair(m, ("EarR", "EarL"), (5, 24, -17), (13, 42, -5), (7, 37, -11), "Head", ear)
    blush(h, 5, 7, 32, 33, -18, "ffb0b8")
    face(m, 2, 33, -18, "L", iris="2fb6e8", brow=G2, lash=K)
    for nm, z in (("LegF", -8), ("LegB", 5)):
        p = leg(m, nm, 2, 5, z, z + 3, 14, W, PK, 1, r=0)
        p2 = p.rbox((3.5, 5, z + 1.5), (2.5, 2.5, 2.5), 1.2) < -.02
        p.put(p2, G)
        p.paint(p2 & ((np.floor(p.X + 60) + np.floor(p.Y + 60) + np.floor(p.Z + 60)) % 3 == 0), G3)

    def pomp(q, P_, at):
        for k, r in ((len(P_) // 2, 2.6), (len(P_) - 1, 4.4)):
            puff(q, tuple(P_[k]), (r, r, r), 1.6)
        e = P_[-1]
        q.put(rb(q, -1, 1, e[1] + 4, e[1] + 6, e[2] - 1, e[2] + 1), D)
    tail(m, curve("flag", 22), (1.2, 1.2), W, (0, 19, 9), extra=pomp, pad=8)
    return finish(m)


def king():
    m = Model("GarbageKing", .52)
    G, G2, K, W, Y, Y2, T, T2, R, C = "6f8a5c", "50683f", "26282c", "f2efe2", "ffcf2e", "d99a12", "9aa3ad", "6f7884", "c23a4a", "8f5fd0"
    b = m.part("Body", (-13, 4, -12), (13, 38, 14), (0, 10, 0))
    b.put(rb(b, -8, 8, 8, 26, -7, 8, 3), G)
    b.paint(rb(b, -5, 5, 9, 22, -9, -5), W)
    b.put(rb(b, -9, 9, 10, 21, -8, 9, 1), T)
    b.paint(rb(b, -10, 10, 9, 22, -9, 10) & (np.floor(b.A + (b.Z + 40) * 0) % 3 == 0) & ((b.Z < -7) | (b.Z > 8)), T2)
    b.paint(rb2(b, 8, 10, 9, 22, -9, 10) & (np.floor(b.Z + 40) % 3 == 0), T2)
    b.put(rb(b, -10, 10, 20, 22, -9, 10, 1), T2)
    b.put(rb(b, -10, 10, 9, 11, -9, 10, 1), T2)
    b.put(rb(b, -3, 3, 13, 18, -10, -8), Y)
    b.paint(rb(b, -1, 1, 14, 17, -10, -9) | rb(b, -2, 2, 15, 16, -10, -9), G2, True)
    for z in range(2):
        b.put(rb(b, -9 + z, 9 - z, 14 - z * 6, 27 - z * 5, 9 + z, 11 + z), R)
    b.paint(rb(b, -9, 9, 8, 11, 10, 13), W)
    b.paint(rb(b, -9, 9, 8, 11, 10, 13) & (np.floor(b.X + 40) % 4 == 0), K)
    b.put(rb(b, -9, 9, 25, 28, -7, 9, 1.4), W)
    b.paint(rb(b, -10, 10, 24, 29, -8, 10) & ((np.floor(b.X + 40) + np.floor(b.Z + 40)) % 5 == 0), K)
    h = m.part("Head", (-15, 23, -24), (15, 63, 8), (0, 27, -2), "Body")
    h.put(rb(h, -10, 10, 26, 41, -14, 2, 3.2), G)
    h.paint(rb2(h, 4, 11, 25, 30, -15, -4) | rb2(h, 1, 9, 36, 38, -15, -12), W)
    h.paint(rb2(h, 1, 9, 30, 36, -15, -10), K)
    h.put(rb(h, -4, 4, 26, 31, -20, -13, 1.2), W)
    h.put(rb(h, -2, 2, 30, 32, -22, -18), K)
    h.put(rb2(h, 2, 3, 24, 27, -20, -18), W)
    h.paint(rb(h, -3, 3, 27, 28, -21, -19), K, True)
    for s in (1, -1):
        h.put(rb(h, *side(s, 7, 12), 38, 44, -8, -4, 1), G2)
        h.paint(rb(h, *side(s, 8, 11), 39, 42, -8, -7), "d9a0a8", True)
    h.put(rb(h, -8, 8, 40, 45, -11, 1, 2), Y)
    h.paint(rb(h, -9, 9, 40, 42, -12, 2), Y2)
    for x, z in ((-6, -10), (0, -10), (6, -10), (-6, 0), (0, 0), (6, 0)):
        h.put(rb(h, x - 2, x + 2, 44, 48, z - 1, z + 1), Y)
        h.put(rb(h, x - 1, x + 1, 47, 51, z - 1, z + 1), (R, C)[abs(x) // 6] if z < 0 else Y2)
    h.paint(rb(h, -1, 1, 42, 44, -12, -10), "4fd2ff", True)
    h.paint(rb2(h, 4, 6, 42, 44, -12, -10), R, True)
    face(m, 2, 31, -14, "L", iris="9dff3a", brow=W)

    def arm(w, sx):
        w.put(rb(w, *sx(8, 13), 13, 27, -4, 4, 2), G)
        w.put(rb(w, *sx(8, 14), 7, 14, -5, 4, 1.6), G2)
        w.paint(rb(w, *sx(7, 15), 13, 15, -6, 6), Y)
        for k in range(3):
            w.put(rb(w, *sx(9 + k * 1.6, 10 + k * 1.6), 6, 8, -6, -3), K)
    pair(m, ("WingR", "WingL"), (6, 3, -9), (17, 30, 7), (9, 25, 0), "Body", arm)
    w = m.parts["WingR"]
    w.put(rb(w, 10, 12, 8, 11, -9, -4), "7a4c2a")
    leg(m, "LegB", 2, 8, -3, 4, 9, G, G2, 3, toe=2, toes=3, claw=K, r=1.4)

    def rings(q, P_, at):
        q.paint(np.floor(at * 9) % 2 == 1, K)
        e = P_[-1]
        pom(q, (0, round(e[1]) + 2, round(e[2])), (4.5, 4.5, 3.5), 1, T)
        q.paint(rb(q, -6, 6, round(e[1]) + 1, round(e[1]) + 2, -40, 80) & (at > .9), T2)
        q.put(rb(q, -5, 5, round(e[1]) + 6, round(e[1]) + 8, round(e[2]) - 4, round(e[2]) + 4, .6), T2)
        q.put(rb(q, -1, 1, round(e[1]) + 7, round(e[1]) + 9, round(e[2]) - 1, round(e[2]) + 1), K)
    tail(m, curve("s", 26), lambda t: 2.4 + 1.6 * math.sin(math.pi * min(.1 + t * .75, 1)), G, (0, 13, 7.5), extra=rings, pad=11)
    return finish(m)


ALL = dict(Cat=cat, Dog=dog, Pigeon=pigeon, Raccoon=raccoon, SkaterDog=skater, GoldenPoodle=poodle, GarbageKing=king)
