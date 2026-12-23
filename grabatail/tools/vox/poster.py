"""Store icon and thumbnails, posed from the game's own animals. python poster.py out_dir name [name ...]"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

import check
import vox
from icons import outline, punch
from sheet import TMP, shoot
from vox import Model

HERE = os.path.dirname(os.path.abspath(__file__))


def move(x, y, z):
    m = np.eye(4)
    m[:3, 3] = (x, y, z)
    return m


def turn(x=0, y=0, z=0):
    x, y, z = (math.radians(v) for v in (x, y, z))
    a = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    b = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    c = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    m = np.eye(4)
    m[:3, :3] = b @ a @ c
    return m


def size(k):
    return np.diag([k, k, k, 1.0])


def cf(m):
    return [float(v) for v in m[:3, 3]] + [float(v) for v in m[:3, :3].ravel()]


def save(model):
    os.makedirs(TMP + "/glb", exist_ok=True)
    path = f"{TMP}/glb/X_{model.name}.glb"
    vox.write_glb(path, model.mesh())
    return path


def animal(name, root, pose=None, mood="EyesOpen", tail=True, skin=""):
    m = check.zoo()[name]()
    path = "A_" + name
    b, pose, world, out = m.brick, pose or {}, {}, []

    def place(part):
        if part in world:
            return world[part]
        p = m.parts[part]
        above = place(p.parent) if p.parent else root
        at = np.array(m.marks["TailPivot"] if part == "Tail" else p.pivot) * b
        spin = above @ move(*at) @ pose.get(part, np.eye(4))
        world[part] = spin if part == "Tail" else spin @ move(*-at)
        return world[part]
    for part, p in m.parts.items():
        if part.startswith("Eyes") and part != mood or part == "Tail" and not tail:
            continue
        w = place(part)
        node = part if part.startswith("Eyes") else part + skin
        out.append(dict(glb=path, node=node, cf=cf(w)))
        if part in ("LegF", "LegB"):
            at = np.array(p.pivot) * b
            other = root @ (move(0, 0, 0) if p.parent is None else np.linalg.inv(root) @ place(p.parent))
            flip = move(-at[0], at[1], at[2]) @ pose.get(part + "2", pose.get(part, np.eye(4))) @ move(*-at)
            out.append(dict(glb=path, node=node, cf=cf(other @ flip)))
    return out, m, place("Body") @ move(*np.array(m.marks["TailPivot"]) * b)


def line(points, radius, colours, name, brick=.2, tuft=None):
    """a stretched tail along world points, striped"""
    m = Model(name, brick)
    P = np.array(points) / brick
    r = [v / brick for v in radius]
    p = m.part("Tail", P.min(0) - max(r) - 3, P.max(0) + max(r) + 3)
    best, at = np.full(p.v.shape, 1e9), np.zeros(p.v.shape)
    n = len(P) - 1
    for i in range(n):
        a, ab = P[i], P[i + 1] - P[i]
        t = np.clip(((p.X - a[0]) * ab[0] + (p.Y - a[1]) * ab[1] + (p.Z - a[2]) * ab[2]) / ab.dot(ab), 0, 1)
        d = np.sqrt((p.X - a[0] - ab[0] * t) ** 2 + (p.Y - a[1] - ab[1] * t) ** 2 + (p.Z - a[2] - ab[2] * t) ** 2)
        d = d - (r[i] + (r[i + 1] - r[i]) * t)
        w = d < best
        best, at = np.where(w, d, best), np.where(w, (i + t) / n, at)
    p.put(best < 0, colours[0])
    if len(colours) > 1:
        p.paint(np.floor(at * colours[2]) % 2 == 1, colours[1])
    if tuft:
        p.paint(at > tuft[1], tuft[0])
    return [dict(glb=save(m), cf=cf(np.eye(4)))]


SKIN, SHIRT, PANTS = "ffcf9d", "2f8fff", "3fae4a"


def hero(name="Bacon", mouth="scream", hair="bacon", skin=SKIN, shirt=SHIRT, pants=PANTS):
    k = 3
    m = Model("H_" + name, .1 / k)

    def part(key, lo, hi, pivot=(0, 0, 0), parent=None):
        p = m.part(key, np.array(lo) * k, np.array(hi) * k, np.array(pivot) * k, parent)
        p.X, p.Y, p.Z = p.X / k, p.Y / k, p.Z / k
        return p
    body = part("Torso", (-11, -11, -6), (11, 11, 6))
    body.put(body.box(-10, 10, -10, 10, -5, 5), shirt, True)
    body.paint(body.box(-10, 10, -10, -8, -9, 9), "24356b", True)
    body.paint((np.hypot(body.X, body.Y - 11) < 4) & (body.Z < 0), skin, True)
    head = part("Head", (-13, 4, -13), (13, 34, 16), (0, 10, 0), "Torso")
    head.put(head.rbox((0, 16.5, 0), (7, 6.5, 7), 2.4), skin, True)
    ink, front = "2b1a2c", head.Z < -4
    for s in (-1, 1):
        x = head.X * s
        eye = np.hypot((x - 3.2) / 2.5, (head.Y - 17.6) / 3)
        head.paint((eye < 1.2) & front, ink, True)
        head.paint((eye < 1) & front, "ffffff", True)
        head.paint((np.hypot(x - 2.5, head.Y - 17.4) < 1.15) & front, ink, True)
        head.paint((np.abs(head.Y - 22 + x * .4) < .7) & (x > 1) & (x < 5.4) & front, "5a2f1c", True)
    if mouth == "scream":
        gap = np.hypot(head.X / 3.3, (head.Y - 12.4) / 2.1)
        head.paint((gap < 1.2) & front, ink, True)
        head.paint((gap < 1) & front, "7d1a34", True)
        head.paint((gap < 1) & (head.Y > 13.4) & front, "ffffff", True)
        head.paint((gap < 1) & (np.hypot(head.X / 2.2, (head.Y - 10.9) / 1.1) < 1) & front, "ff6f86", True)
    else:
        gap = np.where(head.Y < 14.4, np.hypot(head.X / 4.2, (head.Y - 14.4) / 3.2), 9)
        head.paint((np.hypot(head.X / 4.7, (head.Y - 14.6) / 3.9) < 1) & (head.Y < 14.9) & front, ink, True)
        head.paint((gap < 1) & front, "7d1a34", True)
        head.paint((gap < 1) & (head.Y > 13.2) & front, "ffffff", True)
        head.paint((gap < 1) & (np.hypot(head.X / 2.4, (head.Y - 11.4) / 1.1) < 1) & front, "ff6f86", True)
    if hair == "cap":
        head.put((head.rbox((0, 21.6, .4), (7.8, 4.4, 7.8), 2.6) < 0) & (head.Y > 20.4), "ff4d5e", True)
        head.put(head.box(-6, 6, 20.4, 21.8, -12.4, -6), "d9303f", True)
        head.paint((np.hypot(head.X, head.Y - 23) < 1.8) & (head.Z < -6), "ffffff", True)
    else:
        dark, light = dict(bacon=("6a3018", "b5673a"), blonde=("d99a1e", "ffd95a"), pink=("d13f92", "ff8cc8"))[hair]
        cap = head.rbox((0, 20, 1.4), (8.4, 6.4, 8), 3)
        head.put((cap < 0) & ((head.Y > 21.6) | (head.Z > 1.5)) & (head.Y > 11), dark, True)
        for i, (x, zz, top, low) in enumerate([(-8.6, -4.4, 25, 12), (-8.8, 0, 25, 9), (-8.4, 4.6, 25, 8), (8.6, -4.4, 25, 12), (8.8, 0, 25, 9), (8.4, 4.6, 25, 8), (-4.6, 9.4, 26, 7), (0, 9.8, 26, 6), (4.6, 9.4, 26, 7)]):
            wave = np.sin((head.Y + i * 2) * .75) * 1.1
            lock = (np.abs(head.X - x - (wave if abs(x) > 7 else 0)) < 1.9) & (np.abs(head.Z - zz - (0 if abs(x) > 7 else wave)) < 2) & (head.Y > low) & (head.Y < top)
            head.put(lock, dark, True)
            head.paint(lock & (np.abs((head.Z - zz if abs(x) > 7 else head.X - x)) < .8), light, True)
        for i, x in enumerate((-6, -2.2, 1.8, 5.8)):
            wave = np.sin((head.Y + i * 2) * .9) * .8
            lock = (np.abs(head.X - x - wave) < 2) & (head.Z < -5.4) & (head.Z > -9) & (head.Y > 20.6 + (i % 2) * .9) & (head.Y < 27)
            head.put(lock, dark, True)
            head.paint(lock & (np.abs(head.X - x - wave) < .8), light, True)
        for i, x in enumerate((-5.4, -1.8, 1.8, 5.4)):
            wave = np.sin(head.Z * .7 + i) * .8
            head.paint((np.abs(head.X - x - wave) < .8) & (head.Y > 25) & (head.Z > -7), light, True)
    for s, side in ((1, "R"), (-1, "L")):
        arm = part("Arm" + side, (min(s * 9, s * 21), -11, -6), (max(s * 9, s * 21), 11, 6), (s * 15, 6, 0), "Torso")
        arm.put(arm.box(min(s * 10, s * 20), max(s * 10, s * 20), -10, 10, -5, 5), skin, True)
        arm.paint(arm.Y > 2, shirt, True)
        leg = part("Leg" + side, (min(0, s * 11), -31, -6), (max(0, s * 11), -9, 6), (s * 5, -10, 0), "Torso")
        leg.put(leg.box(min(s * .2, s * 9.8), max(s * .2, s * 9.8), -30, -10, -5, 5), pants, True)
        leg.paint(leg.Y < -26, "3a3f55", True)
    return m


def person(model, root, pose):
    path, out, world = save(model), [], {}
    for part, p in model.parts.items():
        at = np.array(p.pivot) * model.brick
        w = root if part == "Torso" else world["Torso"] @ move(*at) @ pose.get(part, np.eye(4)) @ move(*-at)
        world[part] = w
        out.append(dict(glb=path, node=part, cf=cf(w)))
    return out


def aim(at, up, front):
    """a frame at a point whose y axis is up and whose -z looks as much as possible to front"""
    y = np.array(up, float) / np.linalg.norm(up)
    z = -np.array(front, float)
    z -= y * z.dot(y)
    z /= np.linalg.norm(z)
    m = np.eye(4)
    m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = np.cross(y, z), y, z, at
    return m


HANG = dict(ArmR=turn(0, 0, 17) @ turn(184, 0, 0), ArmL=turn(0, 0, -17) @ turn(184, 0, 0), LegR=turn(-28, 0, 14), LegL=turn(34, 0, -12))
SUN = dict(sunPower=2.0, amb=2.1, ambTop="#ffffff", ambBottom="#cbb7d8")


def hero_sheet():
    m = hero()
    out = []
    for i, yaw in enumerate((0, 40, 180, 90)):
        out += person(m, move(i * 6 - 9, 3, 0) @ turn(0, yaw, 0), {} if i else HANG)
    return dict(name="hero", w=1280, h=560, items=out, parts=[], sky="#9fdcf7", cam=dict(p=[0, 5, -22], t=[0, 3, 0], fov=32), shadow=30, sunDir=[-.5, .9, -.75], **SUN)


def hung(model, hand, up, front, pose=None, reach=2.1, bulk=1.0):
    """the person whose hands are at a point, body pointing along up"""
    up = np.array(up, float) / np.linalg.norm(up)
    return person(model, aim(np.array(hand) - up * reach * bulk, up, front) @ size(bulk), {**HANG, **(pose or {})})


def bow(a, b, sag, n=14):
    a, b = np.array(a, float), np.array(b, float)
    return [a + (b - a) * i / n + np.array((0, -sag * math.sin(math.pi * i / n), 0)) for i in range(n + 1)]


def chase(name, beast, root, pose, hand, up, tone, cam, roll=70, thick=(2.0, .34), body=None, who=None, wide=1024, tall=1024, reach=6, front=(.05, .1, -1), mood="EyesOpen", skin="", bulk=1.0):
    """layers from back to front: the animal, its tail, the person on the end"""
    out, m, tail = animal(beast, root, pose, mood, tail=False, skin=skin)
    up = np.array(up) / np.linalg.norm(up)
    a, b, back = tail[:3, 3], np.array(hand, float), tail[:3, 2] / np.linalg.norm(tail[:3, 2])
    pts = [(1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * (a + back * reach) + 3 * (1 - t) * t * t * (b + up * reach) + t ** 3 * (b - up * .7) for t in np.linspace(0, 1, 18)]
    rope = line(pts, np.linspace(thick[0], thick[1], len(pts)), tone, name + "Tail")
    man = hung(who or hero(), hand, up, front, dict(Head=turn(-6, 0, roll) @ size(1.22), **(body or {})), bulk=bulk)
    view = dict(w=wide, h=tall, parts=[], clear=True, cam=dict(p=list(cam[0]), t=list(cam[1]), fov=cam[2]), shadow=40, sunDir=[-.5, .9, -.75], **SUN)
    return [dict(name=f"{name}_{i}", items=part, **view) for i, part in enumerate((out + rope, man))]


def stack(out, name, count=2, width=9):
    """outline every layer on its own, so the tail reads against the body"""
    im = None
    for i in range(count):
        one = outline(punch(Image.open(f"{out}/{name}_{i}.png"), 1.12, 1.07), width)
        if im is None:
            im = one
        else:
            im.alpha_composite(one)
    im.save(f"{out}/{name}.png")
    return im


REX = dict(Body=turn(-4, 0, 0), Jaw=turn(-26, 0, 0), LegF=turn(-30, 0, 0), LegF2=turn(28, 0, 0), LegB=turn(-34, 0, 0), LegB2=turn(30, 0, 0))
RED = ("ff7a52", "a82f22", 15)


def rays(w, h, at, inner, outer, light, count=22, power=.3):
    k = 2
    im = Image.new("RGB", (w * k, h * k))
    y, x = np.mgrid[0:h * k, 0:w * k]
    d = np.hypot(x - at[0] * w * k, y - at[1] * h * k) / math.hypot(w * k, h * k)
    turnings = (np.arctan2(y - at[1] * h * k, x - at[0] * w * k) / (2 * math.pi) * count) % 1
    a, b, c = (np.array([int(v[i:i + 2], 16) for i in (0, 2, 4)], float) for v in (inner, outer, light))
    t = np.clip(d * 1.5, 0, 1)[..., None]
    base = a * (1 - t) + b * t
    ray = ((turnings < .5) * power * np.clip(d * 3, 0, 1))[..., None]
    out = base * (1 - ray) + c * ray
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).resize((w, h), Image.LANCZOS).convert("RGBA")


def puff(im, x, y, size, turned=0, colour=(255, 255, 255), alpha=1.0):
    art = Image.open(HERE + "/../../assets/images/Puff.png").convert("RGBA").resize((size, size), Image.LANCZOS).rotate(turned, Image.BICUBIC)
    v = np.asarray(art).astype(float)
    v[..., :3] *= np.array(colour) / 255
    v[..., 3] *= alpha
    pad = Image.new("RGBA", (size + 40, size + 40), (0, 0, 0, 0))
    pad.paste(Image.fromarray(v.astype(np.uint8)), (20, 20))
    pad = outline(pad, max(3, size // 26))
    im.alpha_composite(pad, (max(0, int(x - pad.width / 2)), max(0, int(y - pad.height / 2)))) if x - pad.width / 2 >= 0 and y - pad.height / 2 >= 0 else im.paste(pad, (int(x - pad.width / 2), int(y - pad.height / 2)), pad)


def glow(im, art, size=26, colour=(255, 255, 255), power=.8):
    a = art.getchannel("A").filter(ImageFilter.GaussianBlur(size)).point(lambda v: int(min(255, v * 1.6) * power))
    lay = Image.new("RGBA", im.size, colour + (0,))
    lay.putalpha(a)
    im.alpha_composite(lay)


def icon(out):
    art = Image.open(out + "/icon_art.png")
    im = rays(1024, 1024, (.42, .4), "d9ff6a", "35b84a", "f4ffb0", 20, .42)
    glow(im, art, 30, (255, 255, 230), .75)
    for x, y, s, r in ((250, 830, 190, 0), (130, 870, 140, 60), (390, 870, 130, 20)):
        puff(im, x, y, s, r, (255, 240, 205))
    im.alpha_composite(art)
    im.convert("RGB").save(out + "/icon.png")


def streaks(w, h, at, seed, count=70, alpha=170, start=.4):
    """white speed lines that leave the middle of the picture free"""
    k, rng = 2, np.random.default_rng(seed)
    im = Image.new("L", (w * k, h * k))
    d = ImageDraw.Draw(im)
    far = math.hypot(w, h) * k
    for i in range(count):
        a = (i + rng.random() * .8) / count * 2 * math.pi
        r, half = far * (start + rng.random() * .14), .004 + rng.random() * .009
        c = (at[0] * w * k, at[1] * h * k)
        d.polygon([(c[0] + math.cos(a) * r, c[1] + math.sin(a) * r)] + [(c[0] + math.cos(a + s) * far * 1.2, c[1] + math.sin(a + s) * far * 1.2) for s in (-half, half)], fill=alpha)
    out = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    out.putalpha(im.resize((w, h), Image.LANCZOS))
    return out


def gaze(eye, to):
    eye, to = np.array(eye, float), np.array(to, float)
    z = (eye - to) / np.linalg.norm(eye - to)
    x = np.cross((0, 1, 0), z)
    x /= np.linalg.norm(x)
    y = np.cross(z, x)
    return list(eye) + [float(v) for v in np.stack([x, y, z], 1).ravel()]


DROP = ("Coin", "Ob", "Hay", "Honey", "Hat")


def backdrop(name, file, shot, eye, to, fov=40, w=1920, h=1080):
    """an empty view of the real map, out of a frame that the offline game saved"""
    road = next(s for s in json.load(open(f"{HERE}/../../build/{file}.json")) if s["name"] == shot)
    items = [i for i in road["items"] if i["glb"][:2] in ("P_", "W_", "H_") and not i["node"].startswith(DROP)]
    return {**road, "name": name, "w": w, "h": h, "items": items, "parts": [], "decals": [], "puffs": [], "plates": [], "boards": [], "beams": [], "screens": None, "gui": None, "cam": dict(cf=gaze(eye, to), fov=fov)}


def thumb(out, name, dust=(), light=(255, 250, 225), shade=(20, 14, 46), seed=1, lines=True, stars=0):
    art = Image.open(f"{out}/{name}.png")
    im = Image.open(f"{out}/{name}_back.png").convert("RGB").resize(art.size, Image.LANCZOS)
    im = ImageEnhance.Color(im.filter(ImageFilter.GaussianBlur(2.4))).enhance(1.2).point(lambda v: min(255, int(v * 1.1 + 6))).convert("RGBA")
    rng, night = np.random.default_rng(seed), im.getpixel((900, 8))
    for _ in range(stars):
        sx, sy, k = int(rng.integers(10, art.width - 10)), int(rng.integers(6, art.height // 2)), int(rng.choice((2, 2, 3, 3, 5)))
        if max(abs(a - b) for a, b in zip(im.getpixel((sx, sy))[:3], night)) < 26:
            ImageDraw.Draw(im).rectangle((sx - k, sy - k, sx + k, sy + k), fill=(255, 250, 215, 255))
    y, x = np.mgrid[0:art.height, 0:art.width]
    edge = np.clip(np.hypot((x / art.width - .5) * 1.1, np.maximum(y / art.height - .45, 0) * 1.2) - .36, 0, 1) * .9
    dark = Image.new("RGBA", art.size, shade + (0,))
    dark.putalpha(Image.fromarray((np.clip(edge, 0, .55) * 255).astype(np.uint8)))
    im.alpha_composite(dark)
    if lines:
        im.alpha_composite(streaks(*art.size, (.5, .5), seed))
    glow(im, art, 34, light, .7)
    for px, py, s, r in dust:
        puff(im, px, py, s, r, (255, 240, 205))
    im.alpha_composite(art)
    return im


def tag(im, text, x, y, tall, colour, thick=.16):
    font = ImageFont.truetype(TMP + "/FredokaOne.ttf", tall)
    ImageDraw.Draw(im).text((x, y), text, font=font, fill=colour, anchor="mm", stroke_width=round(tall * thick), stroke_fill="#1c1430")


RUN = dict(LegF=turn(38, 0, 0), LegF2=turn(20, 0, 0), LegB=turn(-36, 0, 0), LegB2=turn(-18, 0, 0))
WIDE = dict(wide=1920, tall=1080)


def friends(scene, name, hand, up, looks, bend=(0, 0, 0), roll=70, reach=2.1, legs=3.0, bulk=1.0):
    """more people, each one holding the feet of the one before"""
    up = np.array(up, float) / np.linalg.norm(up)
    feet = np.array(hand, float) - up * (reach + legs) * bulk
    out = []
    for i, (hair, shirt, pants, skin, mouth) in enumerate(looks):
        up = up + np.array(bend)
        up /= np.linalg.norm(up)
        out.append(dict(scene, name=f"{name}_{i + 2}", items=hung(hero(f"{name}{i}", mouth, hair, skin, shirt, pants), feet, up, (.05, .1, -1), dict(Head=turn(-6, 0, roll) @ size(1.22)), bulk=bulk)))
        feet = feet - up * (reach + legs) * bulk
    return out


def rex(name, at, hand, up, cam, look=112, nod=-18, big=1.3, scale=.78, **more):
    return chase(name, "TRex", move(*at) @ turn(0, -92, 0) @ size(scale), {**REX, "Head": turn(nod, look, 0) @ size(big)}, hand, up, RED, cam, thick=(2.0, .5), **more)


def moon():
    hand, up = (-1.6, 9.0, -9), (.95, .28, .1)
    sky = ("4a43c9", "7d78ff", 9)
    made = chase("t_moon", "StarWhale", move(9.6, 6.6, 5) @ turn(-3, -27, 7) @ size(.86), {}, hand, up, sky, ((-1, 9.6, -33), (-1.2, 9.4, 0), 46), reach=5, thick=(.9, .4), bulk=1.12, **WIDE)
    return made + friends(made[1], "t_moon", hand, up, [("cap", "ffcf3a", "5b4bd6", "e0a070", "grin"), ("pink", "9b5cff", "2b3350", "ffd9b0", "scream")], (.02, .14, 0), bulk=1.12)


PROUD = dict(ArmR=turn(-168, 0, -22), ArmL=turn(-168, 0, 22), LegR=turn(6, 0, 7), LegL=turn(-6, 0, -7), Head=turn(6, 0, 0) @ size(1.3))
PEN = [
    ("TRex", "_R", (7.4, 0, 9), 10, .84, dict(Jaw=turn(-20, 0, 0), Head=turn(-2, 0, 0) @ size(1.12))),
        ("StarWhale", "", (-19, 8.4, 12), -24, .74, {}),
    ("Lion", "_G", (-7.6, 0, 1), -9, 1.1, dict(Head=turn(0, 0, 0) @ size(1.08))),
    ("Unicorn", "_D", (19, 0, 4), 18, 1.12, {}),
    ("Axolotl", "", (-17.4, 0, -4), -30, .95, {}),
    ("Pig", "_G", (11.2, 0, -5), 12, 1.05, {}),
]


def pen():
    view = dict(w=1920, h=1080, parts=[], clear=True, cam=dict(p=[0, 8.6, -54], t=[0, 9.4, 0], fov=31), shadow=50, sunDir=[.45, .8, -1], **SUN)
    layers = [animal(name, move(*at) @ turn(0, yaw, 0) @ size(k), pose, skin=skin)[0] for name, skin, at, yaw, k, pose in PEN]
    man = person(hero("Proud", "grin"), move(1.4, 5.2, -10) @ size(1.7), PROUD)
    return [dict(view, name=f"t_pen_{i}", items=part) for i, part in enumerate(layers + [man])]


ALL = dict(
    icon_art=lambda: rex("icon_art", (4.4, 0, 6), (-5.2, 6.4, -13), (.62, .78, .1), ((-1.6, 9.4, -33), (-.6, 8.6, 0), 48), bulk=1.45, roll=60, reach=8),
    t_rex=lambda: rex("t_rex", (9.4, 0, 7), (-4.4, 7.2, -12), (.9, .4, .1), ((-1, 9.6, -33), (-1, 8.6, 0), 45), reach=10, bulk=1.35, **WIDE),
    t_moon=moon, t_pen=pen,
)
BACKS = dict(
    t_rex=lambda: backdrop("t_rex_back", "worlds5", "w5ride", (-22, 9, -22185), (-24, 12, -22275), 46),
    t_moon=lambda: backdrop("t_moon_back", "worlds6", "w6ride", (-70, 9, -33172), (-72, 15, -33262), 50),
    t_pen=lambda: backdrop("t_pen_back", "tour", "t_pen", (-73, 9, 134), (-120, 9.6, 134), 42),
)
THUMBS = dict(
    t_rex=dict(dust=((590, 850, 190, 10), (470, 880, 130, 40), (790, 840, 170, 80), (900, 880, 120, 30)), light=(255, 225, 255), seed=8),
    t_moon=dict(light=(210, 215, 255), seed=5, stars=130),
    t_pen=dict(lines=False),
)
WORDS = dict(t_pen=((("1 in 3.3M", 1200, 92, 118, "#ffd23c")), ("$4.5M/s", 1200, 196, 78, "#7dff4a")))


def home(out):
    """the picture of the loading screen, with the logo"""
    im = Image.open(out + "/../cover/cover_back.png").convert("RGBA").resize((2340, 1080), Image.LANCZOS).crop((210, 0, 2130, 1080))
    art = Image.open(out + "/../cover/cover_art.png").convert("RGBA")
    art = art.resize((2050, round(1080 * 2050 / 2340)), Image.LANCZOS)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    lay.paste(art, (-65, 1080 - art.height + 26))
    glow(im, lay, 30, (255, 250, 225), .55)
    im.alpha_composite(lay)
    logo = Image.open(out + "/../logo_a.png").convert("RGBA")
    logo = logo.resize((690, round(690 * logo.height / logo.width)), Image.LANCZOS)
    glow(im, Image.new("RGBA", im.size, (0, 0, 0, 0)), 4)
    im.alpha_composite(logo, (610, 26))
    im.convert("RGB").save(out + "/t_home_done.png")


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    names = [n for n in sys.argv[2:] if n in ALL]
    made = {n: ALL[n]() for n in names}
    scenes = [s for m in made.values() for s in m] + [BACKS[n]() for n in names if n in BACKS]
    if scenes:
        shoot(scenes, out)
    for n, m in made.items():
        stack(out, n, len(m), 7 if n == "t_pen" else 9)
    if "icon_art" in names:
        icon(out)
    if "home" in sys.argv:
        home(out)
    for n in names:
        if n in THUMBS:
            im = thumb(out, n, **THUMBS[n])
            for row in WORDS.get(n, ()):
                tag(im, *row)
            im.convert("RGB").save(f"{out}/{n}_done.png")
