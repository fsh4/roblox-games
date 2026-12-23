"""Version 14: the mini figures that hitch on behind. Four meshes each: Head, Body, Arm, Leg (arm and leg are used on both sides)."""
import numpy as np

from vox import Model

BRICK = .155
INK = "23222c"
WHITE = "ffffff"


def figure(name, draw, skin, coat, legs, shoe, sleeve=None, hand=None):
    def f():
        m = Model("Mini" + name, BRICK)
        h = m.part("Head", (-12, -4, -11), (12, 20, 11))
        b = m.part("Body", (-9, -2, -7), (9, 12, 9))
        a = m.part("Arm", (0, -9, -2), (3, 2, 2), (1.5, 0, 0))
        g = m.part("Leg", (0, -7, -4), (4, 1, 3), (2, 0, 0))
        h.put(h.rbox((0, 5, 0), (6, 5, 5), 1.4), skin)
        b.put(b.rbox((0, 4, 0), (4, 4, 3), .6), coat)
        a.put(a.box(0, 3, -8, 1, -2, 2), sleeve or coat)
        a.paint(a.Y < -6, hand or skin)
        g.put(g.box(0, 4, -6, 0, -2, 2), legs)
        g.put(g.box(0, 4, -6, -4, -4, 2), shoe)
        draw(h, b, a, g)
        for p in (b, a, g):
            p.shade(lo=.9, hi=1.05)
        return m
    return f


def eyes(h, c=INK, y=4, brow=None):
    h.paint(h.box2(2, 4, y, y + 3, -6, -4), c, True)
    h.paint(h.box2(3, 4, y + 2, y + 3, -6, -4), WHITE, True)
    if brow:
        h.put(h.box2(1, 5, y + 4, y + 5, -6, -5), brow)


def mouth(h, w=1, y=2, c="7a2b34"):
    h.paint(h.box(-w, w, y, y + 1, -6, -4), c, True)


def cheeks(h, c="ff9aa0"):
    h.paint(h.box2(4, 6, 2, 3, -6, -4), c, True)


def hair(h, c, front=8, back=1):
    m = h.rbox((0, 5.5, .3), (6.6, 5.6, 5.7), 1.8) < 0
    h.put(m & ((h.Y > front) | ((h.Z > -1) & (h.Y > back))), c)


def cape(b, c, dark):
    b.put(b.box(-5, 5, -2, 8, 3, 4), c)
    b.paint(b.box(-5, 5, -2, -1, 3, 4), dark)
    b.paint((b.Z > 3) & (b.Z < 4) & (np.floor(b.X) % 4 == 0), dark)
    b.put(b.box(-5, 5, 7, 9, -3, 4) & ~b.box(-2, 2, 0, 9, -4, -2), c)


def granny(h, b, a, g):
    hair(h, "e4e6ee", 8, 1)
    h.put(h.ell((0, 12.4, 2.4), (3.4, 3, 3.4)), "d3d6e2")
    h.put(h.box2(1, 5, 3, 7, -6, -5), "ff5f8f", True)
    h.put(h.box2(2, 4, 4, 6, -6, -5), "e9fbff", True)
    h.paint(h.box2(2, 3, 4, 6, -6, -5), INK, True)
    h.put(h.box(-1, 1, 5, 6, -6, -5), "ff5f8f", True)
    mouth(h)
    cheeks(h)
    b.put(b.box(-5, 5, 4, 8, -4, 4), "f3ecff")
    b.paint(b.box(-5, 5, 4, 5, -4, 4), "c9a7f5")
    b.paint((b.Y > 1) & (b.Y < 2), "8a5fd0")
    b.put(b.box(-1, 1, 5, 7, -5, -4), "ffd23c", True)


def chef(h, b, a, g):
    eyes(h, brow="4b2f22")
    h.put(h.box2(0, 4, 2, 3, -6, -5), "4b2f22")
    h.put(h.box2(3, 5, 3, 4, -6, -5), "4b2f22")
    hair(h, "4b2f22", 20, 3)
    h.put(h.box(-6, 6, 9, 12, -5, 6), "ffffff")
    h.paint(h.box(-6, 6, 9, 10, -6, 6), "ff4f5e")
    h.put(h.rbox((0, 14.5, .5), (7.4, 3.4, 6.4), 2.6), "ffffff")
    b.put(b.box(-4, 4, 7, 9, -4, 4), "ff4f5e")
    b.put(b.box(-1, 2, 5, 7, -4, -3), "ff4f5e")
    b.paint(b.box2(1, 2, 1, 6, -4, -2) & (np.floor(b.Y) % 2 == 1), INK, True)
    b.put(b.box(-4, 4, 0, 2, -4, 4), "dfe4ee")
    b.put(b.box(-1, 1, 0, 2, 4, 5), "dfe4ee")


def viking(h, b, a, g):
    eyes(h, brow="d9691e")
    h.put(h.box(-6, 6, -3, 3, -7, -4) & ~h.box(-1, 1, 1, 2, -8, -5), "f08a2c")
    h.put(h.box(-3, 3, -4, -3, -7, -4), "f08a2c")
    h.paint(h.box2(3, 4, -4, 1, -8, -6), "ffd23c", True)
    hair(h, "f08a2c", 20, -1)
    h.put((h.rbox((0, 8, 0), (6.8, 5.4, 6), 2.6) < 0) & (h.Y > 8), "a9b5cb")
    h.put(h.box(-7, 7, 8, 10, -6, 6) & ~h.box(-5, 5, 0, 20, -5, 5), "ffc93a")
    h.put(h.box(-1, 1, 6, 14, -7, -5), "ffc93a")
    h.put(h.box2(7, 10, 9, 12, -2, 2), "fff4d8")
    h.put(h.box2(9, 12, 11, 15, -2, 2), "fff4d8")
    h.put(h.box2(10, 12, 15, 18, -1, 1), "e8d09a")
    b.put(b.box(-5, 5, 6, 9, -4, 4), "c9b08a")
    b.paint(b.box(-5, 5, 1, 2, -4, 4), "4a2f22")
    b.paint(b.box(-1, 1, 1, 2, -4, -2), "ffc93a", True)
    r = np.sqrt(b.X ** 2 + (b.Y - 4) ** 2)
    b.put((r < 6) & (b.Z > 3) & (b.Z < 5), "e23f3f")
    b.paint((r < 6) & (b.Z > 4) & (b.A < 1), WHITE)
    b.paint((r >= 4.9) & (r < 6.2) & (b.Z > 3), "a9b5cb")
    b.put((r < 2) & (b.Z > 4) & (b.Z < 6), "ffc93a")


def cowboy(h, b, a, g):
    eyes(h)
    mouth(h, 2)
    hair(h, "8a4a22", 20, 2)
    r = np.sqrt((h.X / 1.25) ** 2 + h.Z ** 2)
    h.put((r < 8.4) & (h.Y > 9) & (h.Y < 10), "a8632a")
    h.put(h.box2(8, 11, 10, 11, -4, 4), "a8632a")
    h.put(h.rbox((0, 12, 0), (5.4, 3.6, 4.6), 1.6), "bd7434")
    h.cut(h.box(-1, 1, 14, 17, -3, 4))
    h.paint((h.Y > 10) & (h.Y < 11) & (r < 7) & (h.A < 6), "f4d35c")
    b.put(b.box2(1, 5, 1, 8, -4, 4) | b.box(-2, 2, 1, 8, 3, 4), "8a4f28")
    b.paint(b.box(-4, 4, 1, 8, 3, 4), "8a4f28")
    b.paint((r_star(b, 4.5) < 1) & (b.Z > 3), "ffd23c", True)
    b.put(b.box(-4, 4, 7, 9, -4, 4), "ff4f4f")
    b.put(b.box(-2, 2, 6, 7, -5, -4), "ff4f4f")
    b.paint((b.Y < 1), "4a2f22")


def r_star(b, y):
    x, v = b.A, np.abs(b.Y - y)
    return np.minimum(np.maximum(x / 3, v), np.maximum(x, v / 3))


def astronaut(h, b, a, g):
    h.put(h.rbox((0, 5, 0), (7.4, 6.6, 6.6), 2.8), "f4f6fc")
    h.put(h.rbox((0, 5, -5.4), (5.4, 4.4, 2), 1.2), "ffb52c", True)
    h.put(h.rbox((0, 5, -6), (4.6, 3.6, 2), 1), "2b3f86", True)
    h.paint(h.box2(1.9, 4, 3, 6, -9, -6), "8ff0ff", True)
    h.paint(h.box(-1, 1, 2, 3, -9, -6), "8ff0ff", True)
    h.put(h.box2(7, 9, 3, 7, -2, 2), "ff5a4a")
    h.put(h.box(6, 7, 10, 15, 0, 1), "9aa5bd")
    h.put(h.box(5, 8, 15, 17, -1, 2), "ff5a4a", True)
    b.put(b.box(-4, 4, 0, 9, 3, 6), "cfd7e8")
    b.put(b.box2(1, 4, -1, 7, 6, 7), "f4f6fc")
    b.paint(b.box2(1, 4, -1, 0, 6, 7), "ff8a2a", True)
    b.paint(b.box(-3, 3, 3, 6, -4, -2), "3b4a78", True)
    b.paint(b.box(-2, -1, 4, 5, -4, -2), "ff4f5e", True)
    b.paint(b.box(0, 1, 4, 5, -4, -2), "5fe04a", True)
    a.paint((a.Y > -4) & (a.Y < -3), "ff8a2a")
    g.paint((g.Y > -3) & (g.Y < -2), "ff8a2a")


def pirate(h, b, a, g):
    eyes(h)
    h.paint(h.box(1, 5, 3, 7, -6, -4), INK, True)
    h.paint((h.Y > 7) & (h.Y < 8), INK, True)
    mouth(h, 2)
    h.put(h.box(-3, 3, -2, 1, -6, -4), "2f2430")
    hair(h, "2f2430", 20, 0)
    h.put(h.rbox((0, 11, 0), (6, 3, 5), 1.4), "2f2c48")
    h.put((h.A < 10) & (h.Y > 9 + h.A * .2) & (h.Y < 14 - h.A * .2) & (np.abs(h.Z) > 5) & (np.abs(h.Z) < 7), "2f2c48")
    h.put((h.A > 6) & (h.A < 9) & (h.Y > 10) & (h.Y < 12) & (np.abs(h.Z) < 5.5), "2f2c48")
    h.paint((h.A < 10) & (h.Y > 13 - h.A * .2) & (np.abs(h.Z) > 5), "ffc93a")
    for s in (1, -1):
        h.paint(h.box(-2, 2, 10, 13, 6 if s > 0 else -7, 7 if s > 0 else -6), WHITE, True)
        h.paint(h.box2(0, 1, 9, 10, 6 if s > 0 else -7, 7 if s > 0 else -6), WHITE, True)
        h.paint(h.box2(1, 2, 11, 12, 6 if s > 0 else -7, 7 if s > 0 else -6), INK, True)
    b.paint(b.box(-1, 1, 0, 8, -4, -2), "f6f6fa")
    b.paint(b.box2(1, 2, 0, 8, -4, -2), "ffc93a")
    b.put(b.box(-5, 5, 1, 3, -4, 4), "4a2f22")
    b.put(b.box(-1, 1, 1, 3, -5, -4), "ffc93a", True)
    b.put(b.box(-4, 4, -2, 1, 2, 4), "b52a3c")
    b.paint((b.A < 1) & (b.Z > 2) & (b.Y < 1), "8a1f30")


def clown(h, b, a, g):
    h.paint(h.box2(1, 5, 3, 8, -6, -4), "7fd0ff", True)
    eyes(h)
    h.paint(h.box(-3, 3, 1, 2, -6, -4), "ff3d4f", True)
    h.paint(h.box2(3, 4, 2, 3, -6, -4), "ff3d4f", True)
    h.put(h.ell((0, 4, -6), (1.7, 1.7, 1.7)), "ff3d4f", True)
    h.put(h.ell2((7, 8, .6), (4.6, 5, 5)), "ff5fb0")
    h.put(h.ell((0, 8, 4.4), (6, 5, 4)), "ff5fb0")
    for k in range(4):
        h.put((np.sqrt(h.X ** 2 + h.Z ** 2) < 4.4 - k) & (h.Y > 10 + k * 2) & (h.Y < 12 + k * 2), ("4d9bff", "ffd93a")[k % 2])
    h.put(h.ell((0, 18.4, 0), (1.6, 1.6, 1.6)), "ff3d4f")
    r = np.sqrt(b.X ** 2 + b.Z ** 2)
    b.put((r < 6.4) & (b.Y > 7) & (b.Y < 9), "ffffff")
    b.paint((r > 5.2) & (b.Y > 7), "ff5fb0")
    b.paint(b.X > 0, "ff8a2a")
    b.paint((r > 5.2) & (b.Y > 7), "ff5fb0")
    b.paint(b.box(-1, 1, 1, 7, -4, -2) & (np.floor(b.Y) % 3 != 0), "4d9bff", True)


def king(h, b, a, g):
    eyes(h, brow="f4f4fa")
    h.put(h.box(-6, 6, -2, 2, -6, -4) & ~h.box(-1, 1, 1, 2, -8, -5), "f4f4fa")
    h.put(h.box(-3, 3, -4, -2, -6, -4), "f4f4fa")
    hair(h, "f4f4fa", 20, 0)
    ring = (np.maximum(h.A / 6.6, np.abs(h.Z) / 5.8) < 1) & (np.maximum(h.A / 5.6, np.abs(h.Z) / 4.8) > .98)
    h.put(ring & (h.Y > 9) & (h.Y < 12), "ffc51f")
    h.put(ring & (h.Y >= 12) & (h.Y < 15) & ((np.floor(h.X + 1) % 4 < 2) | (np.abs(h.Z) < 1)), "ffd84a")
    h.put(h.rbox((0, 10.4, 0), (5, 2, 4), 1), "d92f4a")
    h.paint(h.box(-1, 1, 10, 12, -7, -5), "ff3f6d", True)
    h.paint(h.box2(3, 5, 10, 12, -7, -5), "4dd8ff", True)
    cape(b, "e0304c", WHITE)
    b.paint((b.Y > 7) & (b.Y < 9), WHITE)
    b.paint((b.Y > 7) & (b.Y < 8) & (np.floor(b.X) % 3 == 0) & (np.abs(b.Z) > 2), INK)
    b.paint(b.box(-4, 4, 1, 2, -4, -2), "ffc51f")


def duck(h, b, a, g):
    h.put(h.rbox((0, 6, .4), (7, 6.4, 6), 3), "ffd93a")
    h.paint(h.ell2((3.2, 6.4, -5), (1.7, 1.9, 2)), INK, True)
    h.paint(h.box2(3, 4, 7, 8, -7, -4), WHITE, True)
    h.put(h.box(-4, 4, 2, 4, -9, -5), "ff8a1f")
    h.put(h.box(-3, 3, 1, 2, -8, -5), "e06a10")
    h.put(h.chain([(0, 11, 1), (0, 15, 2), (0, 16, 5)], (1.4, 1.2, .7)), "ffc51f")
    b.put(b.rbox((0, 3.4, 0), (5, 4.4, 4), 2), "ffd93a")
    b.paint(b.ell((0, 3, -4), (3.4, 3.6, 2)), "fff0a8")
    b.put(b.chain([(0, 1, 3), (0, 3, 6), (0, 6, 7.4)], (2.4, 1.7, .8)), "ffc51f")
    a.paint(a.Y > -20, "ffc51f")


def shark(h, b, a, g):
    h.put(h.rbox((0, 6, .4), (7, 6.6, 6), 2.6), "5b92d6")
    h.cut(h.box(-5, 5, 0, 8, -7, -5))
    h.put(h.box(-5, 5, 0, 8, -5, -4), "f1c39a")
    h.paint(h.box2(2, 4, 3, 6, -6, -4), INK, True)
    h.paint(h.box2(3, 4, 5, 6, -6, -4), WHITE, True)
    mouth(h, 1, 1)
    h.put(h.box(-5, 5, 7, 8, -6, -5) & (np.floor(h.X) % 2 == 0), WHITE, True)
    h.put(h.box(-5, 5, 0, 1, -6, -5) & (np.floor(h.X) % 2 != 0), WHITE, True)
    h.paint(h.box2(4, 6, 9, 11, -7, -5), WHITE, True)
    h.paint(h.box2(4, 5, 9, 10, -7, -5), INK, True)
    h.put((h.A < 1) & (h.Y > 11) & (h.Y < 19) & (h.Z > -4 + (h.Y - 11) * .8) & (h.Z < 5 + (h.Y - 11) * .2), "4377ba")
    b.paint(b.box(-3, 3, 0, 7, -4, -2), "eef4ff")
    b.put((b.A < 1) & (b.Z > 3) & (b.Z < 8) & (np.abs(b.Y - 3) < (b.Z - 1) * .9) & (b.Y > -2), "4377ba")


def robot(h, b, a, g):
    h.put(h.box(-7, 7, 0, 11, -5, 5), "c3cede")
    h.cut(h.box2(6, 7, 0, 11, -5, -4) | h.box2(6, 7, 10, 11, -5, 5))
    h.paint(h.box(-6, 6, 1, 10, -6, -4), "8a97b2")
    h.paint(h.box(-5, 5, 2, 9, -6, -4), "17263c", True)
    h.paint(h.box2(2, 4, 5, 8, -6, -4), "3dffcf", True)
    h.paint(h.box(-2, 2, 3, 4, -6, -4) | h.box2(2, 3, 4, 5, -6, -4), "3dffcf", True)
    h.put(h.box2(7, 9, 3, 8, -2, 2), "ff8a2a")
    h.put(h.box(-1, 1, 11, 15, -1, 1), "8a97b2")
    h.put(h.ell((0, 16.4, 0), (2.2, 2.2, 2.2)), "ff4d5e", True)
    h.paint(h.box2(1, 5, 2, 8, 4, 6) & (np.floor(h.Y) % 2 == 0), "6b7792")
    b.paint(b.box(-3, 3, 3, 7, -4, -2), "17263c", True)
    b.paint(b.box(-2, -1, 4, 6, -4, -2), "ffd23c", True)
    b.paint(b.box(0, 1, 4, 5, -4, -2), "ff4d5e", True)
    b.paint(b.box(1, 2, 5, 6, -4, -2), "3dffcf", True)
    b.put(b.box(-1, 1, 3, 5, 3, 6), "e0a51c")
    b.put(b.box2(1, 4, 2, 6, 5, 7) & ~b.box2(2, 3, 3, 5, 0, 9), "ffc93a")
    a.paint((np.floor(a.Y) % 2 == 0) & (a.Y > -6), "8a97b2")
    a.paint(a.Y < -6, "ff8a2a")
    g.paint((np.floor(g.Y) % 2 == 0) & (g.Y > -4), "8a97b2")


def hero(h, b, a, g):
    h.paint((h.Y > 3) & (h.Y < 8), "ff3f55", True)
    h.paint(h.box2(2, 4, 4, 7, -6, -4), WHITE, True)
    h.paint(h.box2(2, 3, 4, 6, -6, -4), INK, True)
    mouth(h, 2)
    hair(h, "2c2230", 8, 3)
    h.put(h.chain([(-4, 11, -4), (0, 13, -5), (4, 14, -4)], (1.8, 2, 1)), "2c2230")
    h.put(h.box(3, 5, 4, 6, 5, 8), "ff3f55")
    cape(b, "ffcf2e", "e59a14")
    b.paint((r_star(b, 4.6) < 1) & (b.Z < -2), "ffcf2e", True)
    b.paint(b.box(-4, 4, 0, 1, -4, 4) & (b.Z < 3), "ffcf2e")
    a.paint(a.Y < -5, "ff3f55")


ALL = dict(
    Granny=figure("Granny", granny, "f3c7a0", "a678ea", "7a52bd", "ff7fa8"),
    Chef=figure("Chef", chef, "d29a6c", "ffffff", "4b5876", "2c3146"),
    Viking=figure("Viking", viking, "f3c49a", "8a5a34", "5d4130", "3d2a20", hand="f3c49a", sleeve="f3c49a"),
    Cowboy=figure("Cowboy", cowboy, "e2a878", "f4e3c0", "3f74cf", "7a4322"),
    Astronaut=figure("Astronaut", astronaut, "f4f6fc", "f4f6fc", "e3e8f4", "6b7792", hand="ff8a2a"),
    Pirate=figure("Pirate", pirate, "c48a5c", "cf3348", "3a3558", "2a2238"),
    Clown=figure("Clown", clown, "fff1e8", "ffd93a", "4d9bff", "ff3d4f", sleeve="ff5fb0", hand="ffffff"),
    King=figure("King", king, "f1c39a", "7a4fd6", "4b3392", "ffc51f"),
    Duck=figure("Duck", duck, "ffd93a", "ffd93a", "ff8a1f", "ff8a1f", hand="ffd93a"),
    Shark=figure("Shark", shark, "f1c39a", "5b92d6", "4377ba", "355f98", hand="4377ba"),
    Robot=figure("Robot", robot, "c3cede", "aab7cd", "c3cede", "5d6985"),
    Hero=figure("Hero", hero, "c98f63", "2f7ff0", "2560c4", "ff3f55"),
)
ALL = {"Mini" + k: v for k, v in ALL.items()}
