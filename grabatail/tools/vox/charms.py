"""The small models that float around animals with a special skin: planets, gems, coins, sweets, lava rocks and stars.
python charms.py build writes A_Charms.glb, python charms.py sheet out.png renders them"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vox
from vox import Model, hash3, mix, pack

BRICK = .1
R = 11


def ball(p, r):
    return np.sqrt(p.X ** 2 + p.Y ** 2 + p.Z ** 2) - r


def lumps(p, scale, seed):
    """smooth noise, 0 to 1"""
    out = 0
    for k, w in ((1, .6), (2, .4)):
        x, y, z = (a / scale * k + seed * 7.3 for a in (p.X, p.Y, p.Z))
        ix, iy, iz = np.floor(x), np.floor(y), np.floor(z)
        fx, fy, fz = ((v - i) ** 2 * (3 - 2 * (v - i)) for v, i in ((x, ix), (y, iy), (z, iz)))
        v = 0
        for a in (0, 1):
            for b in (0, 1):
                for c in (0, 1):
                    v = v + hash3(ix + a, iy + b, iz + c, seed) * (fx if a else 1 - fx) * (fy if b else 1 - fy) * (fz if c else 1 - fz)
        out = out + v * w
    return out


def saturn(p):
    p.put(ball(p, 6.6), "ffb35c")
    for y, h, c in ((4.6, 1.2, "e8843a"), (1.4, 1, "ffd79a"), (-1.6, 1.1, "f0924a"), (-4.4, 1, "ffcf8a")):
        p.paint(np.abs(p.Y - y) < h, c)
    flat = np.sqrt(p.X ** 2 + p.Z ** 2)
    p.put((np.abs(p.Y) < 1) & (flat > 7.8) & (flat < 9.2) & (p.Y > 0), "c98a5a")
    p.put((np.abs(p.Y) < 1) & (flat > 9.2) & (flat < 10.9) & (p.Y > 0), "ffe9bf")


def earth(p):
    p.put(ball(p, 6.6), "2f8dff")
    p.paint(lumps(p, 5.2, 3) > .52, "46c257")
    p.paint(lumps(p, 5.2, 3) > .66, "8fe06a")
    p.paint(np.abs(p.Y) > 5.4, "f4fbff")


def moon(p):
    p.put(ball(p, 6), "cfc6f2")
    p.paint(lumps(p, 5, 9) > .58, "b7abe6")
    for c, r in (((3, 3, -5), 2.2), ((-4, -1, -4), 1.8), ((4, -3, 3), 2.2), ((-2, 4, 4), 2), ((0, -5, -2), 1.8), ((5, 1, 0), 1.6)):
        p.cut(np.sqrt((p.X - c[0]) ** 2 + (p.Y - c[1]) ** 2 + (p.Z - c[2]) ** 2) - r * .8)
        p.paint(np.sqrt((p.X - c[0]) ** 2 + (p.Y - c[1]) ** 2 + (p.Z - c[2]) ** 2) - r * 1.25, "8f81c9")


def coin(p):
    flat = np.sqrt(p.X ** 2 + p.Y ** 2)
    p.put((flat < 7.6) & (np.abs(p.Z) < 1), "ffb81f")
    p.put((flat < 7.6) & (flat > 5.8) & (np.abs(p.Z) < 2), "ffd84a")
    pad = np.hypot(p.X, (p.Y + 1.6) * 1.2) < 2.7
    toe = np.zeros(p.v.shape, bool)
    for x, y in ((-3.4, 1), (-1.3, 3.2), (1.3, 3.2), (3.4, 1)):
        toe |= np.hypot(p.X - x, p.Y - y) < 1.25
    p.put((pad | toe) & (np.abs(p.Z) < 2), "fff0a0")


def gem(p):
    side = np.maximum(np.maximum(p.A, np.abs(p.Z)), (p.A + np.abs(p.Z)) * .74)
    wide = np.where(p.Y > 2, 7.4 - (p.Y - 2) * 1.05, 7.4 - np.maximum(0, 1 - p.Y) * .86)
    p.put((side < wide) & (p.Y < 5) & (p.Y > -7), "59cdf7")
    p.paint(p.Y > 4, "e9fcff")
    p.paint((p.Y > 2) & (p.Y < 4), "a5ecff")
    p.paint((p.Y < 0) & ((p.X > 0) ^ (np.abs(p.Z) > p.A)), "35a6ea")
    p.paint((p.Y < 0) & (p.A < 1), "bff3ff")


def candy(p):
    p.put(ball(p, 5), "ff5fae")
    turn = np.floor((np.arctan2(p.Y, p.Z) / math.pi * 3) + p.X * .16) % 2 == 0
    p.paint(turn, "ffffff")
    fan = np.hypot(p.Y, p.Z)
    for k, c in ((0, "ff8fc9"), (1, "ffd3ea")):
        p.put((p.A > 4.6) & (p.A < 9.4) & (fan < 1 + (p.A - 4.6) * .85) & (np.abs(p.Z) < 1.1) & (np.floor(p.Y / 1.6) % 2 == k), c)


def lolly(p):
    y = p.Y - 2.6
    flat = np.hypot(p.X, y)
    p.put((flat < 6.6) & (np.abs(p.Z) < 2), "5fd0ff")
    p.put((flat < 5.4) & (np.abs(p.Z) < 3), "5fd0ff")
    swirl = np.floor(np.arctan2(y, p.X) / math.pi * 2.5 + flat * .36)
    p.paint(swirl % 3 == 1, "ffffff")
    p.paint(swirl % 3 == 2, "ff7fc0")
    p.put((p.A < 1) & (np.abs(p.Z) < 1) & (p.Y < -3) & (p.Y > -10), "fff4e0")


def rock(p):
    d = ball(p, 6.4) + (lumps(p, 5, 5) - .5) * 6 + np.maximum(0, np.abs(p.Y) - 4) * .5
    p.put(d, "3c2a30")
    p.paint(lumps(p, 3, 6) > .6, "52383c")
    crack = np.abs(lumps(p, 5.6, 8) - .5)
    p.paint(crack < .055, "ff6a1a", True)
    p.paint(crack < .024, "ffd23c", True)


def star(face, edge):
    def make(p):
        a = np.arctan2(p.X, p.Y)
        k = np.abs((a / (2 * math.pi / 5)) % 1 - .5) * 2
        far = np.hypot(p.X, p.Y) / (4.1 + 4.6 * k ** 1.5)
        p.put((far < 1) & (np.abs(p.Z) < 1.6), edge)
        p.put((far < .66) & (np.abs(p.Z) < 2.6), face)
    return make


def flask(p):
    """a round bottle of green goo with a cork"""
    y = p.Y + 2.4
    r = np.sqrt(p.X ** 2 + y ** 2 + p.Z ** 2)
    p.put(r < 6.4, "2fbf3a")
    p.paint((r < 6.6) & (y > 1.2), "d9fff0")
    p.paint((r < 6.6) & (y > .2) & (y < 1.3), "eaff8a", True)
    p.paint((y < .3), "7dff2a", True)
    for x, a, z, k in ((-2.6, -2.2, -5, 1.5), (2.4, -3.4, -4.4, 1.2), (.4, -.8, -6, 1)):
        p.paint(np.sqrt((p.X - x) ** 2 + (y - a) ** 2 + (p.Z - z) ** 2) < k, "e4ff7a", True)
    neck = np.hypot(p.X, p.Z)
    p.put((neck < 2.4) & (p.Y > 2) & (p.Y < 6.6), "d9fff0")
    p.put((neck < 3.2) & (p.Y > 5.6) & (p.Y < 7), "a9e6d8")
    p.put((neck < 2.2) & (p.Y > 6.8) & (p.Y < 9.4), "b0703a")


def goo(p):
    p.put(ball(p, 4.6), "6fe02a")
    for x, y, z, r in ((2.8, 2.4, -1.4, 2.6), (-3, 1.2, 1.4, 2.4), (.4, -3.2, -1.6, 2.8), (-1, 3.4, -1, 1.8)):
        p.put(np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2 + (p.Z - z) ** 2) < r, "8dff3a")
    p.paint(lumps(p, 3.4, 3) > .62, "d8ff5a", True)
    p.paint(lumps(p, 3.4, 9) > .7, "3aa02a")


def bolt(p):
    """a chunky lightning sign"""
    pts = ((-1.5, 10.4), (-7.6, -1.6), (-1.6, -1.6), (-4.4, -10.4), (8, 3), (2.4, 3), (6.6, 10.4))
    inside = np.zeros(p.v.shape, bool)
    for k in range(len(pts)):
        (x0, y0), (x1, y1) = pts[k], pts[k - 1]
        cross = (y0 > p.Y) != (y1 > p.Y)
        with np.errstate(divide="ignore", invalid="ignore"):
            at = (x1 - x0) * (p.Y - y0) / (y1 - y0 if y1 != y0 else 1e-9) + x0
        inside ^= cross & (p.X < at)
    p.put(inside & (np.abs(p.Z) < 3), "ffd21f", True)
    p.paint(inside & (np.abs(p.Z) > 2), "fff27a", True)
    p.paint(inside & (np.roll(inside, 1, 0) & np.roll(inside, -1, 0) & np.roll(inside, 1, 1) & np.roll(inside, -1, 1) == False), "ff9d14")


def yang(p):
    """the round sign, cut as a thick disc"""
    flat = np.hypot(p.X, p.Y)
    up, low = np.hypot(p.X, p.Y - 3.9), np.hypot(p.X, p.Y + 3.9)
    dark = ((p.X > 0) & (low > 3.9)) | (up < 3.9)
    dark = np.where(up < 1.5, False, np.where(low < 1.5, True, dark))
    p.put((flat < 7.8) & (np.abs(p.Z) < 2), "ffffff")
    p.paint(dark, "16182a")
    p.put((flat < 9.2) & (flat >= 7.8) & (np.abs(p.Z) < 3), "e8b93a")


def pearl(low, high):
    def make(p):
        p.put(ball(p, 6), low)
        p.paint(np.sqrt((p.X + 2) ** 2 + (p.Y - 3) ** 2 + (p.Z + 3) ** 2) < 3.4, high, True)
        ring = np.abs(p.Y + p.X * .3)
        p.paint((ring < .8), "e8b93a")
    return make


def hole(p):
    """a small black hole: dark core, flat bright ring"""
    flat = np.hypot(p.X, p.Z)
    turn = np.arctan2(p.Z, p.X) + flat * .3
    ring = (flat > 5.6) & (flat < 10.4) & (np.abs(p.Y) < 1)
    p.put(ring, "7a22dc", True)
    p.paint(ring & (flat < 7.4), "ff5ce0", True)
    p.paint(ring & (np.floor(turn / math.pi * 3) % 3 == 0), "ffd0f6", True)
    p.put(ball(p, 4.7), "05030c")
    p.paint((ball(p, 4.7) < 0) & (np.abs(p.Y) < 1), "2a0d5a")


def shard(p):
    side = p.A * .9 + np.abs(p.Z) * .9
    p.put((side < 4.6 - np.maximum(0, np.abs(p.Y + 1) - 2) * .62), "1a0b38")
    p.paint((p.X > 0) ^ (p.Z > 0), "35107a")
    p.paint((p.A < 1) | (np.abs(p.Z) < 1), "b04bff", True)


PIECES = dict(
    Saturn=saturn, Earth=earth, Moon=moon, Coin=coin, Gem=gem, Candy=candy, Lolly=lolly, Rock=rock,
    StarR=star("ff8a90", "ff4a55"), StarY=star("fff0a0", "ffc91f"), StarB=star("a9e2ff", "3fa9ff"),
    Flask=flask, Goo=goo, Bolt=bolt, Yang=yang, PearlW=pearl("eef0fa", "ffffff"), PearlB=pearl("1b1d2c", "565c80"), Hole=hole, Shard=shard,
)


def model():
    m = Model("A_Charms", BRICK)
    for name, fn in PIECES.items():
        p = m.part(name, (-R, -R, -R), (R, R, R))
        fn(p)
    return m


def sheet(out):
    from PIL import Image
    from sheet import GROUND, TMP, cf, shoot
    path = f"{TMP}/glb/A_Charms.glb"
    os.makedirs(os.path.dirname(path), exist_ok=True)
    ms = model().mesh()
    vox.write_glb(path, ms)
    print({g["name"]: len(g["I"]) // 3 for g in ms})
    scenes = []
    for n in PIECES:
        its = [dict(glb=path, node=n, cf=cf(0, 1.6, 0, .5))]
        scenes.append(dict(name=f"_c_{n}", w=320, h=320, items=its, parts=[GROUND], cam=dict(p=[0, 2.6, -4.6], t=[0, 1.5, 0], fov=36), shadow=6, sky="#a9e2ff"))
    shoot(scenes, TMP)
    S = Image.new("RGB", (6 * 320, -(-len(PIECES) // 6) * 320))
    for i, s in enumerate(scenes):
        S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % 6 * 320, i // 6 * 320))
    S.save(out)


if __name__ == "__main__":
    if sys.argv[1] == "sheet":
        sheet(sys.argv[2])
    else:
        import build
        os.makedirs(build.TMP, exist_ok=True)
        vox.write_glb(f"{build.TMP}/A_Charms.glb", model().mesh())
