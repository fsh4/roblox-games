"""The loading picture in pieces: an animal that runs, the person it drags, roadside things. python cover.py images_dir [things | road]"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

from icons import outline, punch
from poster import HANG, aim, animal, cf, hero, move, person, size, turn
from sheet import TMP, shoot

INK = (14, 12, 22)
LIGHT = dict(sunPower=2.1, amb=1.9, ambTop="#ffffff", ambBottom="#c9c4e6", shadow=60, sunDir=[.8, .9, -.3])
ROAD = os.path.dirname(os.path.abspath(__file__)) + "/../../build/first.json"
YAW = dict(Barn=90)
CELL, BIG, VIEW, MID, PIX = 512, 1024, 15, 8, 2000
RUNNERS = dict(Pig=1.25, Zebra=1.05, TRex=.86)
EYE = np.array((60, MID + 9, 0.))


def frame(v):
    m = np.eye(4)
    m[:3, 3], m[:3, :3] = v[:3], np.array(v[3:]).reshape(3, 3)
    return m


def pixel(p):
    f = (0, MID, 0) - EYE
    f /= np.linalg.norm(f)
    right = np.array((0, 0, -1.))
    d = np.array(p) - (0, MID, 0)
    return np.array((PIX / 2 + d @ right / VIEW * PIX / 2, PIX / 2 - d @ np.cross(right, f) / VIEW * PIX / 2))


def scene(name, items):
    return dict(name=name, w=PIX, h=PIX, parts=[], clear=True, cam=dict(p=list(EYE), t=[0, MID, 0], fov=30, ortho=VIEW), items=items, **LIGHT)


def take(name):
    return punch(Image.open(f"{TMP}/{name}.png").convert("RGBA"), 1.1, 1.05)


def sheet(names, at, home):
    """four frames in one picture; prints where the given point lies in a cell and how big a cell is in studs"""
    art = [take(n) for n in names]
    boxes = [i.getbbox() for i in art]
    x0, y0, x1, y1 = (f(b[i] for b in boxes) for i, f in enumerate((min, min, max, max)))
    side = max(x1 - x0, y1 - y0) * 1.06
    left, top = (x0 + x1 - side) / 2, (y0 + y1 - side) / 2
    out = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    for i, one in enumerate(art):
        cell = one.crop((round(left), round(top), round(left + side), round(top + side))).resize((CELL, CELL), Image.LANCZOS)
        out.paste(outline(cell, 5, INK), (i % 2 * CELL, i // 2 * CELL))
    out.save(home, optimize=True)
    spot = {k: [round(float(v), 3) for v in (pixel(p) - (left, top)) / side] for k, p in at.items()}
    print(os.path.basename(home), "studs", round(side / PIX * 2 * VIEW, 2), spot)


def runner(name):
    out = []
    for i in range(4):
        a, b = 40 * math.cos(i * math.pi / 2), 40 * math.sin(i * math.pi / 2)
        pose = dict(LegF=turn(a, 0, 0), LegF2=turn(b * .9, 0, 0), LegB=turn(-a, 0, 0), LegB2=turn(-b * .9, 0, 0), Head=turn(-4 + b / 8, -20, 0) @ size(1.1), Jaw=turn(-18, 0, 0))
        items, _, tail = animal(name, turn(0, -30, 0) @ size(RUNNERS[name]), pose, "EyesMad" if name == "TRex" else "EyesOpen", tail=False)
        out.append(scene(f"cr_{name}{i}", items))
    return out, dict(Tail=tail[:3, 3], Foot=(0, 0, 0))


def dragged():
    out = []
    hand, big = np.array((0, 1., -3.3)), 1.5
    for i in range(4):
        k, c = math.sin(i * math.pi / 2), math.cos(i * math.pi / 2)
        up = np.array((-.1, .24 + .05 * k, -1))
        up /= np.linalg.norm(up)
        root = aim(hand - up * 2.1 * big, up, (.35, -1, 0)) @ size(big)
        look = aim((0, 0, 0), (-.12, 1, .12 + .08 * c), (.9, .05, -.42))
        face = np.eye(4)
        face[:3, :3] = np.linalg.inv(root[:3, :3] / big) @ look[:3, :3]
        pose = {**HANG, "ArmR": turn(0, 0, 12) @ turn(72 + 38 * c, 0, 0), "Head": face @ size(1.12), "LegR": turn(-10 + 36 * k, 0, 12 + 5 * c), "LegL": turn(-10 - 36 * k, 0, -12 + 5 * c)}
        out.append(scene(f"cm_{i}", person(hero("Cover"), root, pose)))
    return out, dict(Hand=hand)


THINGS = dict(Oak=("P_1", 1), Cherry=("P_2", 1), Barn=("P_5", 1), Windmill=("P_4", 1), Pine=("P_4", 1), Hay=("P_5", 1))


def things(home):
    """six roadside things on one picture, three across, all standing on the lower edge of their cell"""
    scenes = []
    for n, (path, k) in THINGS.items():
        names = [n] + ([n + "_Sails"] if n == "Windmill" else [])
        parts = [i for s in json.load(open(ROAD)) for i in s["items"] if i["node"] == names[0]][:1]
        base = np.array(parts[0]["cf"], float)
        keep = [next(i for s in json.load(open(ROAD)) for i in s["items"] if i["node"] == m and np.linalg.norm(np.array(i["cf"][:3]) - base[:3]) < 60) for m in names]
        at = frame(base)
        spin = turn(0, YAW.get(n, 60), 0)
        scenes.append(dict(scene("ct_" + n, [dict(glb=i["glb"], node=i["node"], cf=cf(spin @ np.linalg.inv(at) @ frame(i["cf"]))) for i in keep])))
        scenes[-1]["cam"].update(ortho=40, p=[200, 25, 0], t=[0, 20, 0])
    shoot(scenes, TMP)
    out = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    for i, s in enumerate(scenes):
        one = take(s["name"])
        one = one.crop(one.getbbox())
        k = min(320 / one.width, 480 / one.height)
        one = one.resize((round(one.width * k), round(one.height * k)), Image.LANCZOS)
        pad = Image.new("RGBA", (341, 512), (0, 0, 0, 0))
        pad.paste(one, ((341 - one.width) // 2, 502 - one.height))
        out.paste(outline(pad, 4, INK), (i % 3 * 341, i // 3 * 512))
        print(s["name"], "tall", round(one.height / k / PIX * 80, 1), "size", one.size)
    out.save(home + "/CoverSet.png", optimize=True)


def road(home):
    """a grey tile of studded bricks that repeats on every side; the game tints it"""
    k, w, h = 3, 512, 256
    im = Image.new("RGB", (w * k, h * k), (200, 200, 206))
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(4)
    for row in range(4):
        for col in range(-1, 4):
            tone = 226 + int(rng.integers(-9, 10)) if col >= 0 else None
            tone = first if col == 3 and row % 2 else tone
            if col == -1:
                if row % 2 == 0:
                    continue
                first = tone = 226 + int(rng.integers(-9, 10))
            x, y = col * 128 + (64 if row % 2 else 0), row * 64
            d.rounded_rectangle([(x + 1) * k, (y + 1) * k, (x + 126) * k, (y + 62) * k], 5 * k, fill=(tone - 34,) * 3)
            d.rounded_rectangle([(x + 1) * k, (y + 1) * k, (x + 126) * k, (y + 57) * k], 5 * k, fill=(tone,) * 3)
            for i in (0, 1, 2):
                a, b = x + 21 + i * 43, y + 29
                d.ellipse([(a - 14) * k, (b - 9) * k, (a + 14) * k, (b + 15) * k], fill=(tone - 40,) * 3)
                d.ellipse([(a - 14) * k, (b - 13) * k, (a + 14) * k, (b + 11) * k], fill=(min(255, tone + 18),) * 3)
    im.resize((w, h), Image.LANCZOS).save(home + "/CoverRoad.png", optimize=True)


def main(home):
    jobs = {"Man": dragged(), **{n: runner(n) for n in RUNNERS}}
    shoot([s for scenes, _ in jobs.values() for s in scenes], TMP)
    for n, (scenes, at) in jobs.items():
        sheet([s["name"] for s in scenes], at, f"{home}/Cover{n}.png")


if __name__ == "__main__":
    (things if "things" in sys.argv else road if "road" in sys.argv else main)(sys.argv[1])
