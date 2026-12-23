"""The loading picture: a stampede that runs at the player. python cover.py work_dir logo.png images_dir"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

from icons import outline, punch
from poster import HANG, aim, animal, hero, line, move, person, size, turn
from sheet import TMP, shoot

LIGHT = dict(sunPower=2.1, amb=1.9, ambTop="#ffffff", ambBottom="#c9c4e6", shadow=60, sunDir=[.45, .75, -1])
CAM = dict(p=[0, 7, -52], t=[0, 10.9, 0], fov=33.4)
W, H = 2340, 1080
ROAD = os.path.dirname(os.path.abspath(__file__)) + "/../../build/first.json"


def run(step, nod=0, look=0, big=1.0):
    a, b = 34 * step, -34 * step
    return dict(LegF=turn(a, 0, 0), LegF2=turn(b * .8, 0, 0), LegB=turn(b, 0, 0), LegB2=turn(a * .8, 0, 0), Head=turn(nod, look, 0) @ size(big))


HERD = [
    ("TRex", (-23.5, 0, 15), -13, .92, dict(LegF=turn(-26, 0, 0), LegF2=turn(26, 0, 0), LegB=turn(-28, 0, 0), LegB2=turn(28, 0, 0), Jaw=turn(-24, 0, 0), Head=turn(4, 0, 0) @ size(1.1)), "EyesMad"),
    ("Giraffe", (22.5, 0, 14), 12, 1.05, run(1, 4), "EyesOpen"),
    ("Elephant", (8.5, 0, 26), 4, .9, run(-1), "EyesMad"),
    ("Lion", (12.2, .2, 2), 9, 1.1, run(-.9, -4, 4, 1.1), "EyesOpen"),
    ("Cow", (-13.4, .3, 1), -9, 1.25, run(1, -4, -4, 1.08), "EyesOpen"),
    ("Zebra", (32, 0, 7), 14, 1.05, run(1, 0, 6), "EyesOpen"),
    ("Raptor", (-31.5, 0, 6), -16, 1.1, {}, "EyesOpen"),
    ("Penguin", (21.5, .3, -5), 14, 1.25, {}, "EyesOpen"),
    ("Duck", (-21, .3, -6), -14, 1.35, run(.8), "EyesOpen"),
]


FEET = [(1095, 947, 178, 24), (758, 908, 122, 19), (1621, 909, 131, 19), (369, 938, 141, 19), (1996, 949, 122, 19), (557, 844, 103, 13), (1822, 855, 159, 17)]


def art(out):
    view = dict(w=W, h=H, parts=[], clear=True, cam=CAM, **LIGHT)
    far, near = [], []
    for name, at, yaw, scale, pose, mood in HERD:
        got = animal(name, move(*at) @ turn(0, yaw, 0) @ size(scale), pose, mood)[0]
        (far if at[2] > 15 else near).append((name, got))
    pig, model, tail = animal("Pig", move(1.6, .5, -8) @ turn(0, -6, 0) @ size(1.5), {**run(1, -8, 0, 1.12), "Body": turn(6, 0, 0)}, "EyesOpen", tail=False)
    a, b = tail[:3, 3], np.array((-4.6, 11.0, -3))
    up = np.array((.9, -.3, -.18))
    up /= np.linalg.norm(up)
    pts = [(1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * (a + np.array((0, 1, 6))) + 3 * (1 - t) * t * t * (b + up * 4) + t ** 3 * (b - up * .6) for t in np.linspace(0, 1, 18)]
    rope = line(pts, np.linspace(.62, .32, 18), ("ff9db0", "ff6f92", 11), "CoverTail")
    pose = {**HANG, "Head": turn(-4, 0, 104) @ size(1.2), "LegR": turn(-24, 0, 16), "LegL": turn(26, 0, -14)}
    man = person(hero("Cover"), aim(b - up * 2.1 * 1.55, up, (0, .1, -1)) @ size(1.55), pose)
    scenes = [dict(view, name=f"cv_{n}", items=got) for n, got in far + near] + [dict(view, name="cv_rope", items=rope), dict(view, name="cv_man", items=man), dict(view, name="cv_pig", items=pig)]
    shoot(scenes, TMP)
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for x, y, w, h in FEET:
        spot = Image.new("L", (W, H), 0)
        ImageDraw.Draw(spot).ellipse((x - w, y - h, x + w, y + h), fill=150)
        shade = Image.new("RGBA", (W, H), (70, 44, 40, 0))
        shade.putalpha(spot.filter(ImageFilter.GaussianBlur(9)))
        im.alpha_composite(shade)
    for scene in scenes:
        one = Image.open(f"{TMP}/{scene['name']}.png").convert("RGBA")
        im.alpha_composite(outline(punch(one, 1.1, 1.05), 5 if scene["name"][3:] in ("TRex", "Giraffe", "Elephant", "Zebra", "Raptor") else 7))
    im.save(out + "/cover_art.png")
    return im


DROP = ("Coin", "Ob", "Hay", "Honey", "Hat")


def look(eye, to):
    eye, to = np.array(eye, float), np.array(to, float)
    z = (eye - to) / np.linalg.norm(eye - to)
    x = np.cross((0, 1, 0), z)
    x /= np.linalg.norm(x)
    y = np.cross(z, x)
    return list(eye) + [float(v) for v in np.stack([x, y, z], 1).ravel()]


def back(out):
    road = next(s for s in json.load(open(ROAD)) if s["name"] == "ride")
    items = [i for i in road["items"] if i["glb"].split("/")[-1][:2] in ("P_", "W_") and not i["node"].startswith(DROP)]
    scene = {**road, "name": "cv_back", "w": W, "h": H, "items": items, "decals": [], "puffs": [], "plates": [], "boards": [], "screens": None, "gui": None, "cam": dict(cf=look([0, 7, -140], [0, 10.9, -192]), fov=33.4, t=[0, 0, -230])}
    shoot([scene], TMP)
    im = Image.open(TMP + "/cv_back.png").convert("RGB").filter(ImageFilter.GaussianBlur(1.6))
    im = ImageEnhance.Color(im).enhance(1.22).point(lambda v: min(255, int(v * 1.04 + 4)))
    im.save(out + "/cover_back.png")


def tiles(out, logo, home):
    art = Image.open(out + "/cover_art.png")
    for name, x in (("CoverL", 0), ("CoverR", W // 2)):
        art.crop((x, 0, x + W // 2, H)).resize((1024, 1024), Image.LANCZOS).save(f"{home}/{name}.png", optimize=True)
    Image.open(out + "/cover_back.png").resize((1024, 472), Image.LANCZOS).save(home + "/CoverBack.png", optimize=True)
    sign = Image.open(logo).convert("RGBA")
    sign.resize((1024, round(1024 * sign.height / sign.width)), Image.LANCZOS).save(home + "/Logo.png", optimize=True)
    look = Image.open(out + "/cover_back.png").convert("RGBA")
    look.alpha_composite(art)
    look.save(out + "/look.png")


if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    back(sys.argv[1])
    art(sys.argv[1])
    tiles(*sys.argv[1:4])
