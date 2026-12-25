"""Trees built from a few big clean clumps: light on phones and easy to read from far away"""
import numpy as np

from vox import Model

BRICK = 1.25
BARK, BARK2 = "8a5a38", "6f4529"


def one(name, brick, lo, hi):
    m = Model(name, brick)
    return m, m.part("Mesh", lo, hi)


def puff(p, c, r, cols, power=2.7):
    """one smooth clump: the same step on all sides, no loose bricks"""
    q = sum((np.abs(a - k) / s) ** power for a, k, s in ((p.X, c[0], r[0]), (p.Y, c[1], r[1]), (p.Z, c[2], r[2])))
    k = q < 1
    t = (p.Y - c[1]) / r[1]
    p.put(k, cols[1])
    p.paint(k & (t < -.45), cols[0])
    p.paint(k & (t > .55), cols[2])


def stem(p, h, w, cols):
    a, b = np.abs(p.X), np.abs(p.Z)
    p.put((a < w) & (b < w) & (p.Y < h), cols[0])
    p.paint((np.floor(p.Y) % 4 == 2) & (p.Y < h), cols[1])
    for y, k in ((0, 2), (1, 1)):
        p.put((np.floor(p.Y) == y) & (((a < w + k) & (b < w - 1)) | ((b < w + k) & (a < w - 1))), cols[1])


def tree(name, cols, clumps, h=9, bark=(BARK, BARK2), w=2):
    def f():
        m, p = one(name, BRICK, (-14, 0, -14), (14, 30, 14))
        m.tile = 8 * .85 / BRICK
        stem(p, h + 2, w, bark)
        for c, r in clumps:
            puff(p, c, r, cols)
        return m
    return f


def pine(name, cols, snow=None, bark=(BARK, BARK2)):
    def f():
        m, p = one(name, BRICK, (-10, 0, -10), (10, 32, 10))
        m.tile = 8 * .85 / BRICK
        stem(p, 7, 2, bark)
        a, b = np.abs(p.X), np.abs(p.Z)
        for y, steps in ((5, (8, 8, 7, 6, 5, 4)), (11, (7, 7, 6, 5, 4, 3)), (17, (5, 5, 4, 3, 3)), (22, (4, 4, 3, 2, 2, 1, 1))):
            for i, w in enumerate(steps):
                cut = 2 if w > 5 else 1 if w > 2 else 0
                k = (a < w) & (b < w) & (np.floor(p.Y) == y + i) & ~((a > w - cut) & (b > w - cut))
                p.put(k, cols[0] if i == 0 else cols[1])
                if i >= len(steps) - (3 if snow else 2):
                    p.paint(k, snow or cols[2])
        return m
    return f


OAK = (((0, 13, 0), (8, 5, 8)), ((5.5, 11.5, 4), (5, 3.6, 5)), ((-6, 12, -3), (5, 4, 5)), ((-2, 12, 6), (5, 3.4, 4)), ((0, 19, 0), (5.5, 3.6, 5.5)))
ROUND = (((0, 13, 0), (6.6, 5, 6.6)), ((-6, 11.5, 3), (5, 3.6, 5)), ((6, 13, -2), (5, 3.6, 5)), ((1, 11, 6.5), (4.6, 3, 4)), ((1, 19, 1), (4.6, 3, 4.6)))
LOW = (((0, 12, 0), (8, 4, 7)), ((-4, 16, 1), (5, 3.4, 5)), ((4.6, 17, -1), (5, 4, 5)), ((1, 11, 5), (5, 3, 4)))
ALL = dict(
    Oak=tree("Oak", ("279a22", "44c42e", "7be84f"), OAK),
    Cherry=tree("Cherry", ("ec5a9c", "ff86bd", "ffbfdf"), ROUND),
    Autumn=tree("Autumn", ("e3540f", "ff8a24", "ffbb48"), LOW, 8),
    Pine=pine("Pine", ("12783c", "1d9d50", "35bd6b")),
    SnowPine=pine("SnowPine", ("1b7f84", "2a9d9e", "46b9b6"), "f2f9ff"),
    MapleRed=tree("MapleRed", ("c22a2a", "ee4336", "ff7a55"), ROUND, 9, ("6a3f38", "5a342f")),
    MapleGold=tree("MapleGold", ("e08a10", "ffb52a", "ffdb62"), LOW, 9, ("6a3f38", "5a342f")),
)
