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


PIECES = dict(
    Saturn=saturn, Earth=earth, Moon=moon, Coin=coin, Gem=gem, Candy=candy, Lolly=lolly, Rock=rock,
    StarR=star("ff8a90", "ff4a55"), StarY=star("fff0a0", "ffc91f"), StarB=star("a9e2ff", "3fa9ff"),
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
    S = Image.new("RGB", (6 * 320, 2 * 320))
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
