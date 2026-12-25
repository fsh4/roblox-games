"""Scenery, obstacles, crate and gates of the Crystal Rift: studded crystals with facets"""
import math

import numpy as np

from dense import gem
from props1 import one
from props2 import arch, roadbridge
from props3 import portal
from vox import Model, hash3, mix, mul

TEAL, PINK, SKY, VIOLET, GOLD = "35e8d0", "ff74cf", "6fc8ff", "a584ff", "ffcf4a"
ICE = ("b4fff2", "52eedb", "1ccfbc", "84f6e7", "0d958e", "f2fffd")
ROSE = ("ffc4ec", "ff83d8", "ff4dbf", "ffa2e2", "bb2c8e", "fff2fb")
AMETHYST = ("d8c8ff", "a680ff", "8656ff", "c2a8ff", "5633c4", "f7f2ff")
BLUE = ("c0eaff", "74c6ff", "359fff", "9cdcff", "1c69c8", "f2faff")
AMBER = ("fffbe0", "ffe487", "ffc53a", "fff0ae", "e08a18", "ffffff")
STONE, DEEP, PALE = "57549c", "403d7a", "7672c2"


def stone(p, c, r, seed=1, top=None, under=0.0):
    """chunky rock: boxes of different size pushed together, flat ledges"""
    g = np.random.RandomState(seed)
    for i in range(7):
        a = i * 2.4 + seed
        q = .5 * math.sqrt(i / 7)
        x, z = c[0] + math.cos(a) * r[0] * q, c[2] + math.sin(a) * r[2] * q
        h = r[1] * g.uniform(.55, 1)
        d = p.rbox((round(x), c[1] + h / 2, round(z)), (r[0] * g.uniform(.45, .7), h / 2 + .5, r[2] * g.uniform(.45, .7)), 1.4)
        p.put((d < 0) & (p.Y > under), (STONE, DEEP, PALE)[i % 3] if i % 3 != 2 else mix(STONE, PALE, .4))
    n = hash3(np.floor(p.X / 3), np.floor(p.Y / 3), np.floor(p.Z / 3), seed)
    p.tint((p.v > 0) & (n > .7), .9)
    if top:
        p.drop((np.hypot((p.X - c[0]) / r[0], (p.Z - c[2]) / r[2]) < .55), top)


def crown(p, c, n, spread, tall, fat, sets, seed, lean=.5):
    """crystals around a taller middle one"""
    g = np.random.RandomState(seed)
    for i in range(n - 1, -1, -1):
        a = i * 2.4 + seed
        q = 0 if i == 0 else spread * (.5 + .5 * g.rand())
        h = tall if i == 0 else tall * g.uniform(.34, .68)
        x, z = c[0] + math.cos(a) * q, c[2] + math.sin(a) * q
        gem(p, (x, c[1], z), (x + math.cos(a) * h * lean * (i > 0) + (1.5 if i == 0 else 0), c[1] + h, z + math.sin(a) * h * lean * (i > 0)), fat if i == 0 else fat * g.uniform(.5, .78), sets[i % len(sets)], turn=i * .4)


def bloom(name, sets, tall, fat, n, spread, seed, brick=.6):
    def f():
        t, w = tall / brick, spread / brick
        R = w * 1.6 + t * .42 + 4
        m, p = one(name, brick, (-R, -1, -R), (R, t + 4, R))
        stone(p, (0, 0, 0), (w * 1.35, 5, w * 1.2), seed)
        crown(p, (0, 1, 0), n, w * .8, t, fat / brick, sets, seed, .42)
        p.cut(p.Y < 0)
        return m
    return f


def geode():
    m, p = one("RiftGeode", .7, (-15, -1, -13), (15, 24, 13))
    d = p.rbox((0, 9, 1), (13, 11, 10), 6)
    g = hash3(np.floor(p.X / 4), np.floor(p.Y / 4), np.floor(p.Z / 4), 5)
    p.put((d + (g > .6) * 1.0) < 0, STONE)
    p.paint(g > .75, DEEP)
    p.paint((g < .2) & (p.Y > 10), PALE)
    hole = p.ell((0, 10, -9), (9, 8.4, 9))
    p.paint(hole < 2.6, "efe6ff")
    p.paint(hole < 1.4, "ffb0ea")
    p.cut(hole < 0)
    p.paint(hole < 1.3, "b04fd8")
    r = np.random.RandomState(4)
    for i in range(15):
        a, b = i * 2.4, .15 + 1.0 * math.sqrt(i / 15)
        e = np.array((math.sin(b) * math.cos(a), math.sin(b) * math.sin(a), math.cos(b)))
        at = np.array((0, 10, -9)) + e * (8.6, 8, 8.6)
        gem(p, at, at - e * r.uniform(4, 7.5), r.uniform(1.4, 2.2), (AMETHYST, ROSE, ICE)[i % 3], turn=i)
    gem(p, (7, 16, 4), (12, 25, 6), 2.4, AMETHYST)
    gem(p, (-6, 18, 3), (-9, 24, 5), 1.9, ROSE)
    p.cut(p.Y < 0)
    return m


def shroom():
    m, p = one("RiftShroom", .55, (-14, -1, -12), (14, 30, 12))
    stone(p, (0, 0, 0), (9, 3.4, 8), 6)
    for x, z, h, r, sets in ((0, 0, 21, 9, (TEAL, "1fb8a8", "d8fff6")), (-8, -3, 11, 5, (PINK, "d048a4", "ffe0f6")), (7, -4, 8.5, 4, (SKY, "3b8fdc", "e8f8ff"))):
        p.put(p.cap((x * .7, 0, z * .7), (x, h - 3, z), r * .28 + .6, r * .2 + .5) < 0, "e6ddff")
        p.paint((np.abs(p.Y - h * .4) < 1) & (np.hypot(p.X - x, p.Z - z) < r * .6), "b8a6f0")
        q = np.maximum(np.hypot(p.X - x, p.Z - z), np.maximum(np.abs(p.X - x), np.abs(p.Z - z)) * 1.05)
        for k in range(5):
            y = math.floor(h - 3) + k
            w = r * (1, 1, .86, .64, .34)[k]
            p.put((q < w) & (p.Y > y) & (p.Y < y + 1), sets[1] if k == 0 else sets[0])
        p.paint((q < r - 1) & (np.floor(p.Y) == math.floor(h - 3)) & (np.floor(np.arctan2(p.X - x, p.Z - z) * 5) % 2 == 0), "f6ecff", True)
        for i in range(7):
            a = i * 2.4
            d = r * .62 * math.sqrt((i + .4) / 7)
            cx, cz = x + math.cos(a) * d, z + math.sin(a) * d
            p.paint((np.abs(p.X - cx) < 1.1) & (np.abs(p.Z - cz) < 1.1) & (p.Y > h - 2) & p.surface(), sets[2], True)
    p.cut(p.Y < 0)
    return m


def rocks():
    m, p = one("RiftRock", .7, (-11, -1, -10), (11, 14, 10))
    stone(p, (0, 0, 0), (9, 8, 7.5), 11, "2fb5a8")
    gem(p, (3, 5, -2), (6, 12, -4), 1.8, ICE)
    gem(p, (-4, 3, -4), (-7, 9, -7), 1.6, AMETHYST)
    p.cut(p.Y < 0)
    return m


def fern():
    m, p = one("RiftFern", .4, (-10, -1, -10), (10, 14, 10))
    for i in range(9):
        a = i * 2.4
        L = 8 + (i % 3) * 1.6
        pts = [(math.cos(a) * L * t * .8, 11 * math.sin(t * 2.1) * (1 - i * .03), math.sin(a) * L * t * .8) for t in np.linspace(0, 1, 7)]
        d = p.chain(pts, [1.3, 1.3, 1.2, 1.1, 1, .8, .6]) < 0
        p.put(d, ("2fb5a8", "249a92", "3fd0be")[i % 3])
        p.paint(d & (np.hypot(p.X, p.Z) > L * .62), "a8fff0", True)
    p.put(p.box(-1, 1, 0, 8, -1, 1), "249a92")
    gem(p, (0, 6, 0), (0, 13.6, 0), 1.8, ROSE)
    p.cut(p.Y < 0)
    return m


def gatearch():
    m, p = one("RiftArch", 1.0, (-24, -1, -9), (24, 44, 9))
    for s in (1, -1):
        stone(p, (s * 15, 0, 0), (7, 8, 6.4), 3 + s)
        for i in range(9):
            t = i / 8
            a = t * 1.42
            x, y = s * (16 * math.cos(a)), 6 + 27 * math.sin(a)
            n = np.array((math.cos(a) * 1.0, math.sin(a) * .9 + .2, 0))
            gem(p, (x, y - 3, 0), (x + s * n[0] * 6.5, y + n[1] * 8, (i % 2 - .5) * 4), 3 - t * .7, (ICE, BLUE, AMETHYST, ROSE)[i % 4], turn=i)
            p.put(p.rbox((round(x), round(y), 0), (3.2, 3.2, 3.2), 1) < 0, STONE if i % 2 else DEEP)
    gem(p, (0, 30, 0), (0, 43, 0), 3.4, ROSE)
    p.cut(p.Y < 0)
    return m


def heart():
    m, p = one("RiftHeart", .8, (-13, -1, -13), (13, 32, 13))
    q = np.maximum(p.A, np.abs(p.Z))
    k = np.maximum(q, (p.A + np.abs(p.Z)) * .74)
    for y0, y1, w, c in ((0, 2, 11, DEEP), (2, 4, 9.4, STONE), (4, 5, 9.9, GOLD), (5, 8, 7.4, STONE), (8, 9, 8, GOLD)):
        p.put((k < w) & (p.Y > y0) & (p.Y < y1), c)
    p.paint((k > 6) & (p.Y > 5) & (p.Y < 8) & (np.floor((p.X + p.Z) / 2 + 40) % 3 == 0), TEAL, True)
    gem(p, (0, 20, 0), (0, 31, 0), 6.2, ICE, tip=.8)
    gem(p, (0, 20, 0), (0, 9, 0), 6.2, ICE, tip=.8)
    for i in range(6):
        a = i * math.pi / 3
        x, z = 9 * math.cos(a), 9 * math.sin(a)
        gem(p, (x, 6, z), (x * 1.22, 14 + (i % 2) * 3, z * 1.22), 1.9, (ROSE, AMETHYST)[i % 2])
    p.cut(p.Y < 0)
    return m


def shard():
    """one lane of low crystals"""
    m, p = one("ObShard", .5, (-15, -1, -8), (15, 18, 8))
    stone(p, (0, 0, 0), (12.6, 3.2, 5.4), 3)
    p.put(p.rbox((0, 1, 0), (12.6, 1.8, 4.6), 1.2) < 0, DEEP)
    for i, (x, h, r) in enumerate(((-9.6, 8.6, 2.4), (-5, 12.6, 2.8), (0, 15.4, 3.3), (5.2, 12, 2.8), (9.8, 9, 2.3))):
        gem(p, (x * .92, 0, 0), (x * 1.18, h, (i % 2 - .5) * 3), r, (ROSE, AMETHYST)[i % 2], turn=i * .5)
        gem(p, (x + 2, 0, -3), (x * 1.1 + 3, h * .45, -5.6), 1.5, ROSE, turn=i)
    p.cut(p.Y < 0)
    return m


def obgeode():
    m, p = one("ObGeode", .5, (-10, -1, -9), (10, 18, 9))
    d = p.rbox((0, 7, 1), (9, 8.6, 7), 4.6)
    g = hash3(np.floor(p.X / 3), np.floor(p.Y / 3), np.floor(p.Z / 3), 8)
    p.put((d + (g > .7)) < 0, STONE)
    p.paint(g > .75, DEEP)
    hole = p.ell((0, 7.6, -7), (6.2, 6, 6.6))
    p.paint(hole < 2.2, "efe6ff")
    p.cut(hole < 0)
    p.paint(hole < 1.4, "e08a18")
    for i in range(10):
        a, b = i * 2.4, .1 + 1.0 * math.sqrt(i / 10)
        e = np.array((math.sin(b) * math.cos(a), math.sin(b) * math.sin(a), math.cos(b)))
        at = np.array((0, 7.6, -7)) + e * (6, 5.8, 6.2)
        gem(p, at, at - e * 5, 1.5, AMBER, turn=i)
    p.cut(p.Y < 0)
    return m


def spire():
    m, p = one("ObSpire", .55, (-10, -1, -8), (10, 23, 8))
    stone(p, (0, 0, 0), (7, 4.4, 6), 8)
    gem(p, (0, 0, 0), (1, 21, 0), 3.7, ROSE)
    gem(p, (-3, 0, -1), (-6.6, 11, -2), 2.4, AMETHYST)
    gem(p, (3, 0, 1), (6.8, 13, 1), 2.5, ROSE)
    gem(p, (0, 0, -3), (1, 8, -6), 1.9, AMETHYST)
    p.cut(p.Y < 0)
    return m


def ball():
    m, p = one("RollRift", .5, (-13, -13, -13), (13, 13, 13))
    p.put(p.rbox((0, 0, 0), (8, 8, 8), 5.6) < 0, STONE)
    p.paint(hash3(np.floor(p.X / 3), np.floor(p.Y / 3), np.floor(p.Z / 3), 2) > .66, DEEP)
    n = 18
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        a = i * 2.39996
        d = np.array((math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)))
        gem(p, d * 6.4, d * 12.2, 2.1, (ROSE, AMBER, BLUE)[i % 3], turn=i)
    return m


def wall(name, sets, seed):
    """one block of the closing crystal wall: 10 wide, stands on the road"""
    def f():
        m, p = one(name, .6, (-11, -2, -8), (11, 26, 8))
        g = np.random.RandomState(seed)
        for i, x in enumerate((-6.4, -2.2, 2.2, 6.4)):
            h = (17, 23, 20.6, 15.4)[(i + seed) % 4]
            gem(p, (x * .94, -1, g.uniform(-1, 1)), (x * 1.1, h, g.uniform(-2, 2)), 3.2, sets[i % len(sets)], turn=i * .4)
        for i, x in enumerate((-7, -.4, 6.8)):
            gem(p, (x * .95, -1, -3), (x * 1.08, 8.6 + i % 2 * 2.6, -5.4), 2.1, sets[(i + 1) % len(sets)], turn=i)
        p.cut(p.Y < 0)
        return m
    return f


def crate():
    """a geode that opens like a lid, crystals inside"""
    m = Model("CrateRift", .5)
    p = m.part("Mesh", (-18, 0, -17), (18, 22, 17))
    d = m.part("Lid", (-18, 9, -17), (18, 38, 17), (0, 12, 9))
    cut = lambda q: 12 + np.where(np.floor((np.arctan2(q.X, q.Z) / math.pi * 9 + 40)) % 2 == 0, 1, -1)
    for q, low in ((p, True), (d, False)):
        body = q.rbox((0, 11, 0), (13.4, 11, 11.6), 6)
        g = hash3(np.floor(q.X / 3), np.floor(q.Y / 3), np.floor(q.Z / 3), 5)
        on = (body + (g > .72) * 1.0) < 0
        on &= (q.Y < cut(q)) & (q.Y > 0) if low else q.Y > cut(q)
        q.put(on, STONE if low else mix(STONE, PALE, .5))
        q.paint(on & (g > .74), DEEP if low else STONE)
        q.paint(on & (np.abs(q.Y - cut(q)) < 1.6), TEAL, True)
        hole = q.rbox((0, 12, 0), (10, 8, 8.4), 4)
        q.paint(hole < 1.2, "7d5cf0")
        q.cut(hole < 0)
        if low:
            q.paint(on & (q.Y < 2), DEEP)
    for i in range(10):
        a, r = i * 2.4, 6.4 * math.sqrt(i / 10)
        gem(p, (math.cos(a) * r, 4, math.sin(a) * r * .8), (math.cos(a) * r * 1.1, 12.4 - i * .5, math.sin(a) * r * .9), 1.7, (ICE, ROSE, BLUE, AMETHYST)[i % 4], turn=i)
    for x, y, z, n, r, sets in ((-8, 18, -4, 7, 2.2, ICE), (8, 18, -3, 8, 2.3, ROSE), (0, 20, 3, 9, 2.7, BLUE), (-5, 20, 5, 6, 1.9, AMETHYST), (3, 20, -5, 6, 1.8, AMBER)):
        e = np.array((x, (y - 9) * 1.1, z), float)
        e /= np.linalg.norm(e)
        gem(d, np.array((x, y, z)) - e * 1.4, np.array((x, y, z)) + e * n, r, sets, turn=x)
    for s in (1, -1):
        gem(p, (s * 11, 5, -5), (s * 17, 9, -8), 2.1, ICE if s > 0 else ROSE)
    p.put(p.rbox((0, 9, -12), (3.4, 3.4, 1.6), 1) < 0, GOLD)
    p.paint((p.A < 1) & (p.Y > 7) & (p.Y < 11) & (p.Z < -12.5), "7a4a10", True)
    return m


def top_rift(p):
    for x in (-29.5, 29.5):
        for dx, h, w, sets in ((-3, 30, 2.2, AMETHYST), (3, 30.8, 2.2, ROSE), (0, 35, 2.9, ICE)):
            gem(p, (x + dx * .5, 22, .5), (x + dx * 1.3, h, .5), w, sets)


def c_rift(p):
    for x, h, w, sets in ((-8, 28, 2, BLUE), (8, 28, 2, BLUE), (-4, 31, 2.4, AMETHYST), (4, 31, 2.4, ROSE), (0, 35, 3.2, ICE)):
        gem(p, (x * .8, 22, 0), (x * 1.1, h, 0), w, sets)


ALL = dict(
    RiftTeal=bloom("RiftTeal", (ICE, BLUE), 15, 2.2, 7, 3.4, 3), RiftViolet=bloom("RiftViolet", (AMETHYST, ROSE), 12, 2, 8, 3.8, 9), RiftGold=bloom("RiftGold", (AMBER,), 8, 1.5, 6, 2.4, 14, .5),
    RiftSpire=bloom("RiftSpire", (BLUE, AMETHYST, ICE), 30, 3.6, 5, 4.2, 17, .9), RiftGeode=geode, RiftShroom=shroom, RiftRock=rocks, RiftFern=fern, RiftArch=gatearch, RiftHeart=heart,
    ObShard=shard, ObGeode=obgeode, ObSpire=spire, RollRift=ball, WallTeal=wall("WallTeal", (ICE, BLUE), 0), WallPink=wall("WallPink", (ROSE, AMETHYST), 2),
    CrateRift=crate, GateRift=arch("GateRift", ("5a57a6", "4c4a92", TEAL), top_rift), PortalRift=portal("PortalRift", ("5a57a6", "4c4a92", "2b2a5c"), TEAL, c_rift), RoadBridgeRift=roadbridge("RoadBridgeRift", "5a57a6", "4c4a92", TEAL),
)
