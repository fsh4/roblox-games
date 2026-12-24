"""Toy box: WindUpMouse, RockingHorse, ToyTrain, YoYo, BalloonDog, GameConsole, ClawMachine."""
import math

import numpy as np

from critter import WHITE, blush, curve, face, finish, leg, pair, pom, rb, rb2, side, tail
from vox import Model, mul


def mouse():
    m = Model("WindUpMouse", .31)
    S, S2, P, Y, Y2, K, R = "a7b8d6", "7f92b8", "ff9ab0", "ffd23c", "d99a12", "2a2a3a", "ff6a4a"
    b = m.part("Body", (-9, 1, -11), (9, 24, 13), (0, 4, 0))
    b.put(rb(b, -6, 6, 3, 14, -8, 9, 3), S)
    b.put(rb(b, -5, 5, 5, 17, 0, 8, 3), S)
    b.paint(b.Y < 5, S2)
    b.paint(rb(b, -7, 7, 2, 20, 1, 2) | rb(b, -7, 7, 8, 9, -9, 10), S2)
    b.paint(rb2(b, 5, 7, 5, 7, -6, -4) | rb2(b, 5, 7, 5, 7, 5, 7), Y, True)
    b.put(rb2(b, 5, 7, 9, 12, 1, 4), Y2)
    h = m.part("Head", (-13, 3, -23), (13, 33, -2), (0, 9, -6), "Body")
    h.put(rb(h, -7, 7, 5, 18, -16, -5, 2.6), S)
    h.put(rb(h, -3, 3, 6, 10, -20, -15, 1.2), "e6ecf8")
    h.put(rb(h, -1.5, 1.5, 8.9, 11, -22, -19), P)
    h.put(rb2(h, 3, 8, 8, 9, -19, -18) | rb2(h, 3, 8, 6, 7, -19, -18), K)
    h.put(rb(h, -1, 1, 5, 7, -21, -19), WHITE)
    for s in (1, -1):
        h.put(rb(h, *side(s, 4, 12), 15, 24, -10, -8, 1.6), S)
        h.paint(rb(h, *side(s, 6, 10), 17, 22, -10, -9), P, True)
        h.paint(rb(h, *side(s, 6, 8), 13, 14, -12, -11), K)
    blush(h, 5, 7, 9, 10, -16)
    face(m, 2, 10, -16, "L", iris="ff7a2a", brow=S2)
    for nm, z in (("SpinF", -4), ("SpinB", 5)):
        w = m.part("Spin" if nm == "SpinB" else nm, (-8, -1, z - 5), (8, 7, z + 5), (0, 2.8, z), "Body")
        r = np.sqrt((w.Y - 2.8) ** 2 + (w.Z - z) ** 2)
        w.put((w.A > 4.9) & (w.A < 8) & (r < 3), K)
        w.paint((w.A > 6.9) & (r < 1.6), Y)
        w.paint((w.A > 6.9) & (r > 1.6) & (w.Y > 4), R)
    k = m.part("Hind", (4, 6, -4), (16, 20, 9), (7, 10.5, 2.5), "Body")
    k.put(rb(k, 6.9, 12, 9, 12, 1, 4), Y)
    for z in (-3, 4):
        k.put(rb(k, 11, 13, 7, 14, z, z + 4, 1), Y)
        k.cut(rb(k, 10, 14, 9, 12, z + 1.1, z + 3))
    k.put(rb(k, 11, 13, 9, 12, 0, 5), Y2)

    def string(q, P_, at):
        q.paint(np.floor(at * 12) % 2 == 0, P)
        e = P_[-1]
        pom(q, (0, round(e[1]), round(e[2])), (2, 2, 2), .8, R)
    tail(m, curve("s", 22), (1.2, 1.0), "ffc2d0", (0, 8, 8), extra=string, pad=5)
    m.marks["TailPivot"] = (0.0, 8.0, 8.0)
    return finish(m)


def rocker():
    m = Model("RockingHorse", .37)
    W, W2, R, R2, Y, B, C, K, BL = "f0cfa0", "d3a86e", "e2453e", "b8302c", "ffd23c", "3f7fe0", "fff4e0", "3a2620", "2f5fb0"
    b = m.part("Body", (-10, -1, -20), (10, 30, 20), (0, 0, 0))
    for s in (1, -1):
        x0, x1 = side(s, 4, 6)
        for z in range(-17, 17):
            y = round(4.2 * (abs(z + .5) / 17) ** 2)
            b.put(rb(b, x0, x1, y, y + 2, z, z + 1), R if (z // 3) % 2 else R2)
        for z in (-8, 6):
            b.put(rb(b, *side(s, 2.9, 6), 1, 14, z, z + 3), W2)
            b.paint(rb(b, *side(s, 2, 6), 3, 5, z - 1, z + 4), Y)
    b.put(rb(b, -5, 5, 2, 4, -11, -9) | rb(b, -5, 5, 2, 4, 9, 11), Y)
    b.put(rb(b, -6, 6, 12, 23, -10, 10, 2.6), W)
    b.paint((b.Y > 11) & (b.Y < 24) & (np.floor(b.Z + 40) % 7 == 0), W2)
    b.put(rb(b, -7, 7, 16, 24, -3, 4, 1.2), B)
    b.paint(rb2(b, 6, 8, 16, 18, -4, 5), Y)
    b.paint(rb2(b, 6, 8, 19, 21, -1, 1), Y, True)
    b.put(rb(b, -4, 4, 23, 25, -2, 4, 1), R)
    h = m.part("Head", (-10, 17, -30), (10, 49, -4), (0, 21, -8), "Body")
    h.put(rb(h, -4, 4, 18, 31, -14, -6, 1.6), W)
    h.put(rb(h, -7, 7, 27, 39, -19, -8, 2), W)
    h.put(rb(h, -4, 4, 25, 31, -25, -18, 1.2), C)
    h.paint(rb2(h, 2, 3, 28, 29, -26, -24) | rb(h, -2, 2, 26, 27, -26, -24), K, True)
    h.paint(rb2(h, 5, 8, 28, 30, -16, -12), "ff8f8f")
    for k in range(9):
        h.put(rb(h, -1.5, 1.5, 18 + k * 2.4, 21 + k * 2.4, -8 if k < 4 else -9, -4 + k % 2 if k < 4 else -6 + k % 2), R if k % 2 else Y)
    h.put(rb(h, -2, 2, 38, 41, -18, -8, .6), R)
    h.put(rb(h, -1, 1, 34, 40, -20, -18), Y)
    for s in (1, -1):
        h.put(rb(h, *side(s, 3, 6), 38, 43, -12, -10), W)
        h.paint(rb(h, *side(s, 4, 5), 39, 42, -12, -11), "ff8f8f", True)
        h.put(rb(h, *side(s, 7, 11), 33, 35, -13, -11), W2)
        h.paint(rb(h, *side(s, 9, 11), 33, 35, -13, -11), R)
    face(m, 2, 31, -19, "L", iris=B, brow=K)

    def yarn(q, P_, at):
        q.paint(np.floor(q.X + 40) % 3 == 0, Y)
        q.paint((at > .16) & (at < .28), BL)
    tail(m, [(0, 0, 0), (0, 2.5, 3), (0, 2, 7), (0, -2, 10), (0, -7, 11)], lambda t: 1.7 + 1.7 * math.sin(math.pi * min(t * 1.1, 1)), R, (0, 20, 9), extra=yarn, pad=6)
    return finish(m)


def train():
    m = Model("ToyTrain", .38)
    B, B2, R, Y, K, S, G, W = "3f86ea", "2a5fb8", "ff5148", "ffd23c", "2b3044", "c5cfe4", "4fc46a", "fff6e4"
    b = m.part("Body", (-10, 1, -16), (10, 33, 16), (0, 4, 0))
    b.put(rb(b, -7, 7, 5, 8, -13, 13, 1), R)
    b.paint(rb(b, -8, 8, 5, 6, -14, 14), K)
    r = np.sqrt(b.X ** 2 + (b.Y - 13) ** 2)
    b.put((r < 6) & (b.Z > -11) & (b.Z < 3), B)
    b.paint((r < 6) & ((np.floor(b.Z) == -7) | (np.floor(b.Z) == -1)), Y)
    b.put(rb(b, -6, 6, 8, 24, 3, 12, .6), B2)
    b.cut(rb(b, -9, 9, 16, 22, 5, 10))
    b.put(rb(b, -5, 5, 16, 22, 10, 12), B2)
    b.put(rb2(b, 5, 6, 15, 24, 3, 5) | rb2(b, 5, 6, 15, 24, 10, 12), Y)
    b.put(rb(b, -8, 8, 23, 25, 1, 14, 1), R)
    b.put(rb(b, -5, 5, 25, 26, 3, 12, 1), mul(R, .85))
    b.put(rb(b, -2, 2, 18, 22, -2, 1), Y)
    b.put(rb(b, -2, 2, 16, 18, 11, 14.9), K)
    h = m.part("Head", (-9, 2, -23), (9, 38, -4), (0, 12, -10), "Body")
    r = np.sqrt(h.X ** 2 + (h.Y - 13) ** 2)
    h.put(rb(h, -7, 7, 6, 20, -14, -9, 2), S)
    h.paint(rb(h, -6, 6, 7, 19, -15, -12), "e8eefa")
    h.put(rb(h, -3, 3, 17.9, 26, -13, -9, .6), K)
    h.put(rb(h, -4, 4, 25, 28, -14, -8, .6), Y)
    h.put(rb(h, -3, 3, 28, 31, -13, -9, 1), W)
    h.put(rb(h, -2, 3, 31, 34, -12, -8, 1), W)
    h.put(rb(h, 0, 3, 34, 36, -10, -7), W)
    h.put(rb(h, -1.5, 1.5, 9, 11, -16, -13), R)
    for k in range(4):
        h.put(rb(h, -7 + k, 7 - k, 3 + k, 4 + k, -18 + k, -11), Y if k % 2 else R)
    h.paint(rb(h, -2, 2, 8, 9, -15, -13), K, True)
    blush(h, 5, 6, 10, 11, -14)
    face(m, 1, 11, -14, "L", iris="2f6fe8", brow=B2)
    for nm, z, rr in (("SpinF", -7, 3.4), ("Spin", 6, 4.4)):
        w = m.part(nm, (-10, -1, z - 6), (10, 11, z + 6), (0, rr - .4, z), "Body")
        r = np.sqrt((w.Y - rr + .4) ** 2 + (w.Z - z) ** 2)
        on = (w.A > 6.9) & (w.A < 9)
        w.put(on & (r < rr), K)
        w.paint(on & (r < rr - 1), Y)
        w.paint(on & (r < rr - 1) & ((np.abs(w.Y - rr + .4) < .6) | (np.abs(w.Z - z) < .6)), R)

    def wagon(q, P_, at):
        q.paint(at < .4, K)
        q.put(rb(q, -5, 5, -3, 5, 6, 17, .8), G)
        q.paint(rb(q, -6, 6, 3, 6, 5, 18), Y)
        q.cut(rb(q, -3.9, 4, 1, 6, 7, 16))
        for k, c in enumerate((R, "4fd2ff", Y, "ff8fd0", "b06bff", W)):
            q.put(rb(q, -4 + (k % 2) * 4, (k % 2) * 4, 0, 7 + (k * 5) % 3, 7 + (k // 2) * 3, 10 + (k // 2) * 3), c)
        for z in (8, 14):
            q.put(rb2(q, 5, 7, -6, -2, z - 2, z + 2, .8), K)
            q.paint(rb2(q, 6, 7, -5, -3, z - 1, z + 1), Y)
        q.put(rb(q, -1.5, 1.5, -1, 1, 16.9, 21), K)
        pom(q, (0, 0, 22), (2, 2, 2), .8, R)
    tail(m, [(0, 0, 0), (0, 0, 3), (0, 0, 7)], (1.4, 1.2), S, (0, 7, 12.5), extra=wagon, pad=17)
    return finish(m)


def yoyo():
    m = Model("YoYo", .42)
    P, P2, C, Y, K, W = "ff4fa0", "d42f7e", "4fd2ff", "ffd23c", "2a1f36", "fff4fb"
    b = m.part("Body", (-5, 0, -11), (5, 24, 11), (0, 11, 0))
    r = np.sqrt((b.Y - 11) ** 2 + b.Z ** 2)
    b.put((r < 5) & (b.A < 4.9), W)
    b.put((r < 7) & (b.A < 2), Y)
    b.paint((r < 7) & (b.A < 2) & (np.floor(np.arctan2(b.Y - 11, b.Z) * 4 + 40) % 2 == 0), mul(Y, .85))
    w = m.part("Spin", (-12, -1, -13), (12, 24, 13), (0, 11, 0), "Body")
    r = np.sqrt((w.Y - 11) ** 2 + w.Z ** 2)
    a = np.arctan2(w.Y - 11, w.Z)
    dome = 10.6 - np.maximum(0, w.A - 7) ** 1.5
    on = (w.A > 3) & (w.A < 10) & (r < dome)
    w.put(on, P)
    w.paint(on & (np.floor((a + math.pi) / (math.pi / 4)) % 2 == 0), C)
    w.paint(on & (r > 9.4), P2)
    w.paint(on & (w.A < 4), W)
    w.paint(on & (r < 4) & (w.A > 7), Y)
    st = (r < 3.4 + 1.6 * np.cos(5 * a)) & (w.A > 8.9)
    w.paint(st & on, W)
    h = m.part("Head", (-9, 6, -19), (9, 32, -5), (0, 11, -6), "Body")
    h.put(rb(h, -7, 7, 8, 21, -14, -11, 1.6), W)
    h.put(rb(h, -2.5, 2.5, 9, 13, -12, -6), W)
    h.paint(rb(h, -8, 8, 7, 9, -15, -10), P)
    h.paint(rb(h, -2, 2, 11, 12, -15, -13) | rb2(h, 2, 3, 12, 13, -15, -13), K, True)
    h.put(rb(h, -4, 4, 20, 23, -14, -11, .6), P)
    h.put(rb(h, -2, 2, 22, 25, -14, -11), C)
    h.put(rb(h, -1, 1, 24, 27, -13.9, -12), Y)
    blush(h, 5, 7, 12, 13, -14)
    face(m, 2, 13, -14, "L", iris=C, brow=P2)

    def ring(q, P_, at):
        q.paint(np.floor(at * 14) % 3 == 0, C)
        e = P_[-1]
        rr = np.sqrt((q.Y - e[1] - 3) ** 2 + (q.Z - e[2] - 1) ** 2)
        q.put((rr < 4.4) & (rr > 2.4) & (q.A < 1), Y)
    tail(m, curve("s", 26), (1.1, 1.1), W, (0, 14, 5), extra=ring, pad=8)
    return finish(m)


def balloon():
    m = Model("BalloonDog", .38)
    P, P2, L = "ff4fa6", "d9308a", "ffd6ec"

    def blob(p, c, h, r=2.4):
        d = p.rbox(c, h, r) < -.02
        p.put(d, P)
        p.paint(d & (p.Y < c[1] - h[1] * .45), P2)
        p.paint(d & (p.Y > c[1] + h[1] * .35) & (np.abs(p.Z - c[2] + h[2] * .4) < 1.2) & (np.abs(p.A - abs(c[0]) - h[0] * .3) < 1.2), L, True)
    b = m.part("Body", (-9, 7, -12), (9, 27, 13), (0, 13, 0))
    blob(b, (0, 17, 0), (5, 5, 9), 3)
    b.put(rb(b, -2, 2, 15, 19, -11, -8) | rb(b, -2, 2, 15, 19, 8, 11), P2)
    h = m.part("Head", (-13, 14, -34), (13, 52, -4), (0, 20, -9), "Body")
    blob(h, (0, 25, -11), (3.5, 6, 3.5), 2.4)
    blob(h, (0, 35, -13), (7, 6.5, 6.5), 3)
    blob(h, (0, 30.5, -24), (3.5, 2.6, 5), 2)
    h.put(rb(h, -1, 1, 30, 32, -31, -28), P2)
    for s in (1, -1):
        blob(h, (s * 6, 45, -11), (3, 5.5, 3), 2.2)
        h.put(rb(h, *side(s, 4, 8), 40, 42, -13, -9), P2)
    h.paint(rb(h, -2, 2, 28, 29, -30, -28), "8a1f58", True)
    blush(h, 5, 7, 32, 33, -19.5, L)
    m.face = None
    face(m, 2, 33, -19, "L", iris="ff8fd0", brow="8a1f58")
    h.put(rb(h, -6.5, 6.5, 31, 40, -19, -15, 1.4), P)
    h.paint(rb2(h, 5, 6, 38, 40, -20, -18), L, True)

    def limb(nm, z):
        p = m.part(nm, (0, -1, z - 5), (9, 17, z + 5), (4, 13, z), "Body")
        blob(p, (4, 5.5, z), (2.6, 5.5, 2.8), 2)
        blob(p, (4, 13, z), (2, 2.6, 2), 1.2)
    limb("LegF", -7)
    limb("LegB", 7)

    def knot(q, P_, at):
        e = P_[-1]
        q.paint(np.floor(at * 6) % 6 == 2, P2)
        q.paint((q.X > .8) & (q.X < 2.2) & (np.floor(at * 16) % 4 == 1), L)
        q.put(rb(q, -2, 2, e[1], e[1] + 2, e[2] - 1, e[2] + 2) | rb(q, -1, 1, e[1] + 1, e[1] + 4, e[2] - 1, e[2] + 1), P2)
    tail(m, curve("flag", 19), lambda t: 2.2 + 1.5 * abs(math.sin(t * math.pi * 2.2)), P, (0, 19, 8), extra=knot, pad=6)
    return finish(m)


def console():
    m = Model("GameConsole", .44)
    S, S2, K, G, R, B, Y, V = "5a5f7a", "424660", "1f2233", "7dff9a", "ff5148", "3f9bff", "ffd23c", "b06bff"
    b = m.part("Body", (-13, 6, -8), (13, 38, 10), (0, 11, 0))
    b.put(rb(b, -10, 10, 9, 33, -5, 6, 1.6), S)
    b.paint(rb(b, -11, 11, 9, 11, -6, 7) | rb(b, -11, 11, 31, 34, -6, 7), S2)
    b.put(rb2(b, 9, 12, 28, 32, -3, 4, 1), V)
    b.paint(rb2(b, 3, 6, 9, 13, -6, -4) & (np.floor(b.X + b.Y + 60) % 2 == 0), K, True)
    b.put(rb(b, -8, -2, 14, 16, -7, -4) | rb(b, -6, -4, 12, 18, -7, -4), K)
    b.put(rb(b, 5, 8, 15, 18, -7, -4, .6), R)
    b.put(rb(b, 1, 4, 12, 15, -7, -4, .6), B)
    b.put(rb(b, -3, 4, 32, 38, 1, 5), K)
    b.put(rb(b, -4, 5, 33, 38, 0, 6, .6), Y)
    b.paint(rb(b, -2, 3, 34, 37, -1, 1), V)
    b.put(rb(b, -8, 8, 14, 27, 6, 8, .8), S2)
    b.paint(rb(b, -9, 9, 13, 28, 7, 9) & (np.floor(b.Y) % 3 == 0), K)
    h = m.part("Head", (-10, 16, -12), (10, 35, -3), (0, 25, -5), "Body")
    h.put(rb(h, -9, 9, 18, 32, -8, -4, 1), S2)
    h.paint(rb(h, -8, 8, 19, 31, -9, -7), K)
    h.paint(rb(h, -8, 8, 19, 31, -9, -7) & (np.floor(h.Y) % 2 == 0), "252a42")
    h.paint(rb(h, -3, 3, 20, 21, -9, -7) | rb2(h, 3, 4, 21, 22, -9, -7), G, True)
    h.paint(rb2(h, 5, 7, 21, 22, -9, -7), "ff7fb0", True)
    h.paint(rb2(h, 8, 9, 30, 31, -9, -7), R, True)
    face(m, 2, 23, -8, "L", iris=G, brow="8a90b0")

    def arm(w, sx):
        w.put(rb(w, *sx(10, 13), 18, 22, -1, 2), K)
        w.put(rb(w, *sx(11, 14), 13, 19, -2, 2), K)
        w.put(rb(w, *sx(10, 16), 8, 14, -4, 3, 1.4), WHITE)
        w.put(rb(w, *sx(10, 12), 12, 15, -5, -2), WHITE)
    pair(m, ("WingR", "WingL"), (8, 6, -7), (18, 25, 5), (10, 21, 0), "Body", arm)
    p = leg(m, "LegB", 3, 6, -1, 2, 10, K, r=0)
    p.put(rb(p, 2, 8, 0, 4, -5, 4, 1.2), R)
    p.paint(p.Y < 1, WHITE)

    def cable(q, P_, at):
        q.paint(np.floor(at * 16) % 4 == 0, S)
        e = P_[-1]
        y, z = round(e[1]), round(e[2])
        q.put(rb(q, -3, 3, y - 2, y + 2, z - 1, z + 6, .8), S2)
        q.put(rb2(q, 1, 2, y - 1, y + 1, z + 5, z + 9), Y)
        q.paint(rb(q, -4, 4, y + 1, y + 3, z + 1, z + 3), G)
    tail(m, curve("s", 25), (1.3, 1.3), K, (0, 13, 7.5), extra=cable, pad=12)
    return finish(m)


def claw():
    m = Model("ClawMachine", .56)
    P, P2, Y, Y2, G, K, S, W = "ff4fa0", "d02f7c", "ffd23c", "e89a14", "bff2ff", "2a2036", "c5cfe4", "fff6fb"
    b = m.part("Body", (-14, 5, -12), (14, 54, 13), (0, 10, 0))
    b.put(rb(b, -10, 10, 8, 22, -8, 9, 1.6), P)
    b.paint(rb(b, -11, 11, 8, 10, -9, 10) | rb(b, -11, 11, 20, 23, -9, 10), Y)
    b.paint(rb2(b, 9, 11, 12, 18, -4, 5) & ((np.floor(b.Z + b.Y + 60) % 4) < 2), W)
    b.put(rb(b, -10, 10, 21, 24, -8, 9), K)
    for i in range(6):
        for j in range(5):
            c = ("ff5148", "4fd2ff", "ffd23c", "7dff9a", "b06bff", "ff9a3c", "ffffff")[(i * 3 + j * 2) % 7]
            x, z = -9 + i * 3, -7 + j * 3
            b.put(rb(b, x, x + 3, 23, 26 + (i * 5 + j * 3) % 4, z, z + 3, .8), c)
    for x in (-10, 8):
        for z in (-8, 7):
            b.put(rb(b, x, x + 2, 22, 42, z, z + 2), Y)
    b.put(rb(b, -9, 9, 26, 41, 7, 8), G)
    b.put(rb(b, -10, 10, 40, 47, -8, 9, 1.4), P)
    b.paint(rb(b, -11, 11, 40, 42, -9, 10) | rb(b, -11, 11, 45, 48, -9, 10), Y)
    b.paint((rb2(b, 9, 11, 42, 45, -9, 10) | rb(b, -11, 11, 42, 45, 8, 10)) & (np.floor(b.X + b.Z + 60) % 3 == 0), W, True)
    b.put(rb(b, -5, 5, 46, 51, -4, 4, 1.4), Y)
    b.put(rb(b, -3, 3, 50, 53, -2, 2, .8), P2)
    b.put(rb(b, -1, 1, 34, 40.5, -1, 1), S)
    b.put(rb(b, -3, 3, 32, 35, -3, 3, 1), S)
    for x in (-4, 3):
        b.put(rb(b, x, x + 1, 28, 34, -1, 1), S)
    b.put(rb(b, -4, -2, 27, 29, -1, 1) | rb(b, 2, 4, 27, 29, -1, 1), S)
    b.put(rb(b, -2, 2, 26, 30, -2, 2, 1), "9a6a3c")
    h = m.part("Head", (-11, 8, -17), (11, 25, -7), (0, 15, -8), "Body")
    h.put(rb(h, -9, 9, 9, 22, -12, -8, 1.4), W)
    h.paint(rb(h, -10, 10, 8, 10, -13, -7), P2)
    h.paint(rb(h, -4, 4, 10, 12, -13, -10), K, True)
    h.paint(rb(h, -3, 3, 11, 12, -13, -10) & (np.floor(h.X + 40) % 2 == 0), WHITE, True)
    h.put(rb(h, 6, 8, 20, 24, -12, -10) | rb(h, 5, 9, 23, 25, -13, -9), "ff5148")
    blush(h, 7, 9, 13, 14, -12)
    face(m, 3, 14, -12, "L", iris="b06bff", brow=P2)

    def arm(w, sx):
        w.put(rb(w, *sx(10, 13), 17, 21, -2, 2, .6), Y)
        w.put(rb(w, *sx(12, 15), 15, 20, -8, 1, .8), S)
        w.paint(np.floor(w.Z + 40) % 3 == 0, "9aa8c2")
        w.put(rb(w, *sx(11, 16), 14, 21, -12, -7, 1), Y2)
        w.put(rb(w, *sx(10, 12), 15, 20, -18, -11), S)
        w.put(rb(w, *sx(15, 17), 15, 20, -18, -11), S)
        w.put(rb(w, *sx(11, 13), 15, 20, -19, -17) | rb(w, *sx(14, 16), 15, 20, -19, -17), S)
    pair(m, ("WingR", "WingL"), (8, 12, -20), (19, 24, 5), (10, 19, 0), "Body", arm)
    p = leg(m, "LegB", 3, 7, -1, 3, 9, S, r=0)
    p.paint(np.floor(p.Y) % 2 == 0, "9aa8c2")
    p.put(rb(p, 2, 9, 0, 4, -5, 5, 1.4), P2)
    p.paint(p.Y < 1, Y)

    def ball(q, P_, at):
        q.paint(np.floor(at * 12) % 2 == 0, "9aa8c2")
        e = P_[-1]
        y, z = round(e[1]), round(e[2])
        pom(q, (0, y, z + 2), (5, 5, 5), 2.4, P)
        q.paint(q.Y * 1.0 > 0, P2) if False else None
        q.paint((np.abs(q.Y - y) < 1.1) & (q.Z > z - 3), W)
        q.paint((np.abs(q.X) < 1.6) & (np.abs(q.Y - y) < 1.6) & (q.Z > z + 5), Y, True)
        q.paint((q.Y > y + 1) & (q.Z > z - 3), Y)
    tail(m, curve("s", 24), (1.5, 1.5), S, (0, 14, 8.5), extra=ball, pad=10)
    return finish(m)


ALL = dict(WindUpMouse=mouse, RockingHorse=rocker, ToyTrain=train, YoYo=yoyo, BalloonDog=balloon, GameConsole=console, ClawMachine=claw)
