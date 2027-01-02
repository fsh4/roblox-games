"""Meadow herd: Chicken, Duck, Pig, Sheep, Goat, Cow."""
import math

import numpy as np

from critter import blush, curve, face, finish, layers, leg, pom, rb, rb2, tail, hams, splash, spots, lift
from vox import Model, mul


def chicken():
    m = Model("Chicken", .27)
    W, W2, RED, YEL, OR = "f4efe2", "e2d6bf", "e23a32", "ffb52a", "f08a1c"
    b = m.part("Body", (-9, 2, -10), (9, 20, 12), (0, 5, 0))
    b.put(rb(b, -5, 5, 4, 13, -6, 7, 2.4), W)
    b.put(rb(b, -4, 4, 6, 14, 4, 9, 2), W)
    b.put(rb(b, -4, 4, 6, 14, -7, 0, 2), W)
    b.paint(rb2(b, 0, 3, 4, 10, -8, -6), W2)
    b.paint(b.Y < 5, W2)
    h = m.part("Head", (-7, 9, -16), (7, 30, 3), (0, 12, -4), "Body")
    h.put(rb(h, -4, 4, 9, 14, -8, 0, 2), W)
    h.put(rb(h, -6, 6, 12, 22, -10, 0, 2), W)
    for z0, z1, y1 in ((-8, -6, 25), (-6, -3, 26), (-3, -1, 24)):
        h.put(rb(h, -1, 1, 21, y1, z0, z1), RED)
    h.cut(rb(h, -1, 1, 23, 27, -6.5, -5.5) | rb(h, -1, 1, 23, 27, -3.5, -2.5))
    h.put(rb(h, -2, 2, 14, 16, -13, -9, 0), YEL)
    h.paint(rb(h, -2, 2, 14, 15, -13, -9), OR)
    h.put(rb(h, -1, 1, 11, 14, -12, -10), RED)
    blush(h, 3, 5, 14, 15, -10, "f7a08f")
    face(m, 2, 16, -10, "M", iris="8a4a1c", brow="a32a24")
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        w = m.part(nm, (4 if s > 0 else -9, 3, -7), (9 if s > 0 else -4, 16, 9), (5 * s, 12, -2), "Body")
        a, c = (5, 7) if s > 0 else (-7, -5)
        w.put(rb(w, a, c, 8, 13, -5, 3), W)
        w.put(rb(w, a, c, 6, 11, -3, 5), W)
        w.put(rb(w, a, c, 5, 9, 0, 7), W)
        w.paint((w.Y < 7) | ((w.Y < 9) & (w.Z > 3)), W2)
        w.cut(rb(w, a, c, 4, 6, 2, 3) | rb(w, a, c, 4, 6, 4, 5))
    p = leg(m, "LegB", 2, 4, 0, 2, 5, YEL, over=1, r=0)
    p.put(rb(p, 1, 5, 0, 1, -3, 1) & ~rb(p, 2, 4, 0, 1, -3, -2), OR)
    p.put(rb(p, 2, 4, 0, 1, 1, 3), OR)

    def fan(q, P, at):
        for k, (a, L) in enumerate(((-58, 9), (-30, 12), (0, 13), (30, 12), (58, 9))):
            r = math.radians(a)
            t = (math.sin(r) * L * .72, math.cos(r) * L, 2.5 + L * .22)
            c = ("d8402e", "ff8a2a")[k % 2]
            f = q.cap((0, 0, 0), t, 1.4, 2.4) < -.1
            q.put(f, W if k % 2 else W2)
            q.paint(f & (np.sqrt(q.X ** 2 + q.Y ** 2) > L * .62), c)
    tail(m, [(0, 0, 0), (0, 2, 1)], (1.8, 1.8), W, (0, 12, 8), extra=fan, pad=15)
    return finish(m)


def duck():
    m = Model("Duck", .27)
    Y, Y2, OR, OR2, WI = "ffd23c", "f2ae22", "ff8a2a", "e26a18", "f7bf2c"
    b = m.part("Body", (-9, 1, -9), (9, 18, 12), (0, 4, 0))
    b.put(rb(b, -5, 5, 3, 11, -7, 7, 2.4), Y)
    b.put(rb(b, -6, 6, 4, 11, 0, 9, 2.6), Y)
    b.put(rb(b, -4, 4, 6, 13, 5, 11, 2), Y)
    b.paint(b.Y < 5, "fff0b8")
    b.paint(rb(b, -3, 3, 4, 7, 7, 12), "fff0b8")
    h = m.part("Head", (-7, 8, -18), (7, 29, 2), (0, 11, -4), "Body")
    h.put(rb(h, -3, 3, 8, 13, -8, -1, 1), Y)
    h.put(rb(h, -6, 6, 11, 21, -10, -1, 2), Y)
    h.put(rb(h, -1, 1, 20, 23, -6, -4), OR)
    h.put(rb(h, 0, 2, 22, 25, -5, -3), OR)
    h.put(rb(h, -3, -1, 20, 22, -4, -2), OR)
    h.paint(rb(h, -3, 3, 17, 22, -8, 0), Y2)
    h.put(rb(h, -3, 3, 12, 14, -15, -9, 0), OR)
    h.put(rb(h, -2, 2, 14, 15, -14, -9, 0), OR)
    h.paint(rb(h, -3, 3, 12, 13, -15, -9), OR2)
    h.paint(rb2(h, 1, 2, 14, 15, -12, -11) & (h.Y > 14), "a84a12", True)
    blush(h, 4, 5, 13, 15, -10)
    face(m, 2, 15, -10, "M", iris="35507a", brow="8a5a10")
    for s, nm in ((1, "WingR"), (-1, "WingL")):
        w = m.part(nm, (4 if s > 0 else -9, 2, -7), (9 if s > 0 else -4, 14, 10), (5 * s, 10, -2), "Body")
        a, c = (5, 7) if s > 0 else (-7, -5)
        w.put(rb(w, a, c, 6, 11, -5, 3), WI)
        w.put(rb(w, a, c, 5, 10, -2, 6), WI)
        w.put(rb(w, a, c, 7, 10, 3, 9), WI)
        w.paint((w.Y < 7) | (w.Z > 6), OR)
        w.paint((w.Z > 7) | ((w.Y < 6) & (w.Z > 1)), "fff0b8")
    p = leg(m, "LegB", 2, 4, -1, 1, 3, OR, over=1, r=0)
    p.put(rb(p, 1, 5, 0, 1, -4, 1), OR2)

    def curlup(q, P, at):
        q.put(rb(q, -3, 3, -1, 3, 0, 4, 1), Y)
        q.put(rb(q, -3, 3, 1, 4, 3, 6, 0), Y)
        q.put(rb(q, -2, 2, 3, 6, 5, 8, 0), Y)
        q.put(rb(q, -1, 1, 5, 8, 6, 9), OR)
    tail(m, [(0, 0, 0), (0, 2, 1)], (1.6, 1.6), Y, (0, 9, 9), extra=curlup, pad=10)
    return finish(m)


def pig():
    m = Model("Pig", .3)
    P, P2, SN, D = "f49aab", "e67f95", "ff8ba1", "b84d67"
    b = m.part("Body", (-10, 2, -12), (10, 20, 14), (0, 6, 0))
    b.put(rb(b, -7, 7, 4, 17, -8, 11, 3), P)
    b.put(rb(b, -8, 8, 6, 14, -4, 8, 2.4), P)
    hams(b, 8, 4, 16, 3, 13, P, r=2.8)
    b.paint(rb(b, 1, 7, 14, 18, 0, 7) & ~rb(b, 5, 7, 14, 18, 5, 7), "dc6c86")
    b.paint(rb(b, -9, -6, 9, 15, -5, 1), "dc6c86")
    spots(b, ((3, 7, 9, 13, 9), (4, 6, 8, 14, 9)), "dc6c86")
    splash(b, 6, "8d5f43", 5, 3)
    spots(b, ((-6, -4, 9, 11, 9), (-3, -2, 8, 9, 9)), "8d5f43")
    h = m.part("Head", (-9, 4, -24), (9, 26, -4), (0, 11, -8), "Body")
    h.put(rb(h, -7, 7, 6, 18, -17, -6, 2.4), P)
    h.put(rb(h, -3, 3, 7, 11, -20, -16, 0), SN)
    h.paint(rb2(h, 1, 2, 8, 10, -20, -19), D, True)
    h.paint(rb(h, -3, 3, 10, 11, -20, -16), "ff9db0")
    for s in (1, -1):
        f = lambda a, c: (a, c) if s > 0 else (-c, -a)
        h.put(rb(h, *f(3, 8), 17, 21, -14, -10), P)
        h.put(rb(h, *f(5, 9), 15, 20, -16, -12), P2)
        h.put(rb(h, *f(7, 9), 13, 16, -16, -13), P2)
        h.paint(rb(h, *f(6, 9), 15, 20, -16, -15) & (h.Z < -15), SN)
    blush(h, 5, 7, 8, 10, -17, "ff7590")
    face(m, 3, 11, -17, "M", iris="7a3f4c", brow="9c3c55")
    leg(m, "LegF", 2, 6, -7, -3, 6, "8d5f43", "6e4631", 2)
    leg(m, "LegB", 3, 7, 6, 10, 6, "8d5f43", "6e4631", 2)
    lift(m, "Head", 2)
    tail(m, curve("curl", 13, 40, 1.1), (1.3, 1.0), SN, (0, 13, 11.5), pad=3, square=.3)
    return finish(m)


def sheep():
    m = Model("Sheep", .3)
    W, W2, F, F2 = "f4f0e8", "e3dccf", "5d5468", "7d7288"
    b = m.part("Body", (-11, 3, -13), (11, 24, 15), (0, 7, 0))
    b.put(rb(b, -7, 7, 6, 18, -8, 11, 2.4), W)
    for x, y, z, hx, hy, hz in ((0, 18, -4, 4, 2, 3), (-3, 18.5, 3, 3, 2, 3), (3, 18, 7, 3, 2, 3), (7.5, 13, -4, 1.5, 3, 3), (7.5, 11, 4, 1.5, 3, 3), (7, 15.5, 8.5, 1.5, 2, 2),
                                (-7.5, 11, -5, 1.5, 3, 3), (-7.5, 14, 2, 1.5, 3, 3), (-7.5, 10, 8, 1.5, 3, 2.5), (-4.5, 9.5, 11.5, 3, 3.5, 2), (4.5, 9.5, 11.5, 3, 3.5, 2), (-4, 16, 10.5, 3, 2.5, 2), (4, 16, 10.5, 3, 2.5, 2)):
        pom(b, (x, y, z), (hx, hy, hz), 1.2, W)
    b.paint(b.Y < 8, W2)
    for x, y, z in ((0, 19, -4), (-3, 19.5, 3), (3, 19, 7), (8, 13, -4), (8, 11, 4), (-8, 11, -5), (-8, 14, 2)):
        b.paint(rb(b, x - 1, x + 1, y - 1, y + 1, z - 1, z + 1), "cbbfae")
    spots(b, ((-6, -3, 8, 9, 10), (-6, -5, 8, 11, 10), (3, 6, 8, 9, 10), (5, 6, 8, 11, 10), (-5, -3, 15, 16, 10), (3, 5, 15, 16, 10)), "cbbfae")
    b.put(rb(b, -6, 6, 9, 19, -11, -8, 2), "e8433f")
    b.put(rb(b, -1, 1, 18, 21, -11, -8), "ffcf3a")
    h = m.part("Head", (-11, 7, -24), (11, 30, -4), (0, 13, -8), "Body")
    h.put(rb(h, -5, 5, 8, 19, -17, -7, 2), F)
    h.put(rb(h, -3, 3, 8, 12, -20, -16, 1), F2)
    h.paint(rb2(h, 1, 2, 10, 11, -20, -19), "17141d", True)
    h.paint(rb(h, -2, 2, 8, 9, -20, -19), "c9788a", True)
    for s in (1, -1):
        a, c = (5, 9) if s > 0 else (-9, -5)
        h.put(rb(h, a, c, 13, 16, -13, -11), F)
        h.paint(rb(h, a + (1 if s > 0 else 0), c - (0 if s > 0 else 1), 14, 15, -13, -12), "d58a9c", True)
    for x, y, z, hx, hy, hz in ((0, 20, -12, 5.5, 3, 5), (-3.5, 21.5, -15, 2.5, 2.5, 2.5), (3.5, 22, -11, 3, 2.5, 3), (2.5, 19.5, -17, 2.5, 2.5, 1.5), (-3, 22.5, -9, 2.5, 2, 2.5), (0, 23.5, -13, 2.5, 2, 2.5)):
        pom(h, (x, y, z), (hx, hy, hz), 1.2, W)
    face(m, 1, 12, -17, "M", iris="7a86b8", brow="17141d", white=True)
    m.face["size"] = "M"
    leg(m, "LegF", 2, 5, -7, -4, 7, F, "1b1822", 2)
    leg(m, "LegB", 2, 5, 6, 9, 7, F, "1b1822", 2)

    def puff(q, P_, at):
        pom(q, (0, 4, 4), (3, 3.5, 3), 1.2, W)
        for c, r in (((0, 7.5, 4), (2, 1.5, 2)), ((3, 4, 4.5), (1.5, 2, 2)), ((-3, 5, 4), (1.5, 2, 2)), ((0, 4, 7.5), (2, 2.5, 1.5))):
            pom(q, c, r, 1, W)
        q.paint(q.Y < 1.5, W2)
    tail(m, [(0, 0, 0), (0, 2, 2)], (1.8, 1.8), W, (0, 13, 12), extra=puff, pad=11)
    return finish(m)


def goat():
    m = Model("Goat", .3)
    C, C2, H, HD, BE, D = "ecdfc6", "a97d52", "8b8782", "67635f", "fff7e8", "4b3a30"
    b = m.part("Body", (-9, 5, -12), (9, 24, 14), (0, 9, 0))
    b.put(rb(b, -5, 5, 8, 18, -8, 10, 2), C)
    hams(b, 6, 8, 17, 3, 12, C, r=2)
    b.paint((b.Y > 14) & (b.Z < 9), C2)
    b.paint(rb2(b, 4, 7, 11, 15, 0, 6), C2)
    spots(b, ((1, 5, 10, 15, 9), (-5, -1, 10, 15, 9)), BE)
    b.paint(rb(b, -1, 1, 16, 19, -9, 10), D)
    for z, drop in ((-7, 2), (-4, 3), (-1, 2), (2, 1)):
        b.put(rb2(b, 4, 6, 8 - drop, 12, z, z + 2), BE)
    h = m.part("Head", (-10, 6, -25), (10, 36, -3), (0, 16, -7), "Body")
    h.put(rb(h, -3, 3, 12, 20, -11, -4, 1), C)
    h.put(rb(h, -6, 6, 16, 26, -16, -6, 2), C)
    h.put(rb(h, -3, 3, 15, 19, -20, -15, 1), BE)
    h.paint(rb2(h, 1, 2, 17, 18, -20, -19), D, True)
    h.paint(rb(h, -2, 2, 16, 17, -20, -19), "c98a86", True)
    h.put(rb(h, -2, 2, 12, 16, -18, -15), BE)
    h.put(rb(h, -1, 1, 9, 13, -18, -16), BE)
    h.paint(rb(h, -1, 1, 20, 27, -16, -7), C2)
    for s in (1, -1):
        f = lambda a, c: (a, c) if s > 0 else (-c, -a)
        for k, (a, c, y0, y1, z0, z1) in enumerate(((1, 5, 25, 29, -14, -11), (2, 5, 28, 32, -13, -9), (2, 6, 30, 33, -10, -6), (3, 6, 29, 32, -7, -4), (4, 6, 26, 30, -5, -3))):
            h.put(rb(h, *f(a, c), y0, y1, z0, z1), HD if k % 2 else H)
        x0, x1 = f(6, 10)
        h.put(rb(h, x0, x1, 20, 22, -11, -8), C2)
        x0, x1 = f(8, 10)
        h.put(rb(h, x0, x1, 19, 21, -11, -8), C2)
    blush(h, 4, 5, 17, 19, -16, "f3a593")
    face(m, 2, 19, -16, "M", iris="d9961e", brow="5c3b22")
    for nm, z in (("LegF", -7), ("LegB", 6)):
        leg(m, nm, 1, 4 if nm == "LegF" else 5, z, z + 3, 9, C, D, 2, sock=C2, sock_h=5)

    def tuft(q, P_, at):
        q.put(rb(q, -2, 2, 1, 6, 1, 5, 1), C2)
        q.put(rb(q, -2, 2, 4, 9, 2, 6, 1), BE)
        q.put(rb(q, -1, 1, 8, 11, 3, 5), BE)
    tail(m, [(0, 0, 0), (0, 3, 2)], (1.6, 1.8), C2, (0, 15, 10), extra=tuft, pad=9)
    return finish(m)


def cow():
    m = Model("Cow", .34)
    W, K, PK, PK2, HO, D = "f5f1e8", "35313d", "f3a3aa", "d97a88", "ecdcb4", "4a4048"
    b = m.part("Body", (-11, 5, -14), (11, 26, 16), (0, 9, 0))
    b.put(rb(b, -7, 7, 8, 21, -9, 13, 2.6), W)
    hams(b, 8, 8, 20, 4, 15, W, r=2.6)
    for box in ((3, 9, 13, 22, -7, -1), (-9, -4, 9, 16, -1, 5), (-3, 5, 18, 22, 3, 9), (4, 9, 8, 15, 6, 11), (-9, -3, 17, 22, -8, -4), (-9, -4, 14, 20, 9, 14)):
        x0, x1, y0, y1, z0, z1 = box
        b.paint(rb(b, x0, x1, y0, y1, z0, z1) & ~(((b.X < x0 + 1) | (b.X > x1 - 1)) & ((b.Z < z0 + 1) | (b.Z > z1 - 1))), K)
    spots(b, ((2, 7, 13, 17, 12), (3, 6, 12, 18, 12), (-8, -4, 9, 13, 12), (-7, -5, 8, 14, 12)), K)
    b.put(rb(b, -4, 4, 5, 9, 6, 13, 1.4), PK)
    b.put(rb2(b, 1, 3, 4, 6, 9, 11), PK2)
    b.put(rb(b, -6, 6, 11, 23, -12, -9, 2), "3f8cff")
    b.put(rb(b, -2, 2, 21, 25, -12, -9), "ffcf3a")
    h = m.part("Head", (-13, 8, -26), (13, 34, -5), (0, 16, -9), "Body")
    h.put(rb(h, -6, 6, 11, 24, -18, -7, 2.2), W)
    h.paint(rb(h, -7, -1, 15, 26, -19, -6), K)
    h.put(rb(h, -5, 5, 10, 15, -21, -17, 1.2), PK)
    h.paint(rb2(h, 2, 3, 12, 14, -21, -20), PK2, True)
    h.paint(rb(h, -3, 3, 10, 11, -21, -20), PK2, True)
    for s in (1, -1):
        f = lambda a, c: (a, c) if s > 0 else (-c, -a)
        x0, x1 = f(6, 11)
        h.put(rb(h, x0, x1, 18, 21, -13, -10, 0), W if s > 0 else K)
        x0, x1 = f(7, 10)
        h.paint(rb(h, x0, x1, 19, 20, -13, -12), PK, True)
        x0, x1 = f(3, 6)
        h.put(rb(h, x0, x1, 23, 26, -13, -10), HO)
        x0, x1 = f(5, 7)
        h.put(rb(h, x0, x1, 25, 29, -13, -10), HO)
        h.paint(rb(h, x0, x1, 27, 30, -13, -10), "bfa878")
    h.put(rb(h, -2, 2, 23, 25, -15, -9, 0), W)
    face(m, 2, 16, -18, "M", iris="6d4326", brow=K)
    leg(m, "LegF", 2, 6, -8, -4, 9, W, D, 2, sock=K, sock_h=5)
    leg(m, "LegB", 3, 7, 8, 12, 9, W, D, 2)

    def tuft(q, P_, at):
        e = P_[-1]
        pom(q, (0, e[1] + 1, e[2]), (2, 3, 2), 1, K)
        q.put(rb(q, -1, 1, e[1] + 3, e[1] + 6, e[2] - 1, e[2] + 1), K)
    tail(m, curve("s", 18), (1.3, 1.1), W, (0, 19, 13.5), extra=tuft, pad=7)
    return finish(m)


ALL = dict(Chicken=chicken, Duck=duck, Pig=pig, Sheep=sheep, Goat=goat, Cow=cow)
