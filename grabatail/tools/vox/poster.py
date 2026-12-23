"""Store icon and thumbnails, posed from the game's own animals. python poster.py out_dir name [name ...]"""
import importlib
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

import vox
from icons import outline, punch
from kit import eyes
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


def animal(name, root, pose=None, mood="EyesOpen", tail=True, face=None):
    for k in (1, 2, 3, 4, 5):
        made = importlib.import_module(f"animals{k}").ALL
        if name in made:
            m = made[name]()
            break
    if face:
        face(m)
        m.name += "X"
    path = save(m)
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
        out.append(dict(glb=path, node=part, cf=cf(w)))
        if part in ("LegF", "LegB"):
            at = np.array(p.pivot) * b
            other = root @ (move(0, 0, 0) if p.parent is None else np.linalg.inv(root) @ place(p.parent))
            flip = move(-at[0], at[1], at[2]) @ pose.get(part + "2", pose.get(part, np.eye(4))) @ move(*-at)
            out.append(dict(glb=path, node=part, cf=cf(other @ flip)))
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


def hung(model, hand, up, front, pose=None, reach=2.1):
    """the person whose hands are at a point, body pointing along up"""
    up = np.array(up, float) / np.linalg.norm(up)
    return person(model, aim(np.array(hand) - up * reach, up, front), {**HANG, **(pose or {})})


def bow(a, b, sag, n=14):
    a, b = np.array(a, float), np.array(b, float)
    return [a + (b - a) * i / n + np.array((0, -sag * math.sin(math.pi * i / n), 0)) for i in range(n + 1)]


def chase(name, beast, root, pose, hand, up, tone, cam, roll=70, thick=(2.0, .34), body=None, who=None, wide=1024, tall=1024, reach=6, front=(.05, .1, -1), face=None):
    """layers from back to front: the animal, its tail, the person on the end"""
    out, m, tail = animal(beast, root, pose, "EyesMad", tail=False, face=face)
    up = np.array(up) / np.linalg.norm(up)
    a, b, back = tail[:3, 3], np.array(hand, float), tail[:3, 2] / np.linalg.norm(tail[:3, 2])
    pts = [(1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * (a + back * reach) + 3 * (1 - t) * t * t * (b + up * reach) + t ** 3 * (b - up * .7) for t in np.linspace(0, 1, 18)]
    rope = line(pts, np.linspace(thick[0], thick[1], len(pts)), tone, name + "Tail")
    man = hung(who or hero(), hand, up, front, dict(Head=turn(-6, 0, roll) @ size(1.22), **(body or {})))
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


def glare(m):
    for k in ("EyesOpen", "EyesShut", "EyesMad"):
        del m.parts[k]
    eyes(m, .99, 40, -20, 5, 5, brow="35150f")
    e = m.parts["EyesMad"]
    e.paint((e.A < 6) & (e.Y < 44) & (e.Z > -21), "ffffff", True)
    e.paint((e.A < 4) & (e.Y > 40) & (e.Y < 44) & (e.Z > -21), "ffc21c", True)
    e.paint((e.A > 1) & (e.A < 3) & (e.Y > 40) & (e.Y < 43) & (e.Z > -21), "35150f", True)


def stare(m):
    """the angry eyes with a pupil that can be seen from the side"""
    e = m.parts["EyesMad"]
    face = np.isin(e.v, [vox.pack("ffe9e0"), vox.pack("e02a2a")])
    low, wide, bottom = e.A[face].min(), e.A[face].max() - e.A[face].min(), e.Y[face].min()
    e.paint(face, "ffffff", True)
    e.paint((e.A < low + wide + .6) & (e.A > low + wide - 1.4) & (e.Y < bottom + 1.6) & (e.Z < e.Z[face].max() + .1), "231a33", True)


def rex(name="rex", look=126, nod=-24, at=(6, 0, 5), spin=-96, hand=(-4.6, 5.6, -13), up=(.95, .12, .2), cam=((-2.5, 7.5, -31), (-.4, 8.2, 0), 48), big=1.3, mood="EyesMad", **more):
    return chase(name, "TRex", move(*at) @ turn(0, spin, 0) @ size(.78), {**REX, "Head": turn(nod, look, 0) @ size(big), mood: move(0, 0, 0)}, hand, up, RED, cam, face=glare, **more)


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
    for x, y, s, r in ((520, 940, 190, 0), (640, 985, 160, 60), (400, 985, 140, 20)):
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


def thumb(out, name, back, dust, light=(255, 250, 225), shade=(20, 14, 46), seed=1, flip=False):
    art = Image.open(f"{out}/{name}.png")
    im = Image.open(f"{out}/../shots/{back}.png").convert("RGB").resize(art.size, Image.LANCZOS)
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    im = ImageEnhance.Color(im.filter(ImageFilter.GaussianBlur(2.2))).enhance(1.18).point(lambda v: min(255, int(v * 1.08 + 6))).convert("RGBA")
    y, x = np.mgrid[0:art.height, 0:art.width]
    edge = np.clip(np.hypot((x / art.width - .5) * 1.1, np.maximum(y / art.height - .45, 0) * 1.2) - .36, 0, 1) * .9
    dark = Image.new("RGBA", art.size, shade + (0,))
    dark.putalpha(Image.fromarray((np.clip(edge, 0, .55) * 255).astype(np.uint8)))
    im.alpha_composite(dark)
    im.alpha_composite(streaks(*art.size, (.5, .5), seed))
    glow(im, art, 34, light, .7)
    for px, py, s, r in dust:
        puff(im, px, py, s, r, (255, 240, 205))
    im.alpha_composite(art)
    im.convert("RGB").save(f"{out}/{name}_done.png")


RUN = dict(LegF=turn(38, 0, 0), LegF2=turn(20, 0, 0), LegB=turn(-36, 0, 0), LegB2=turn(-18, 0, 0))
WIDE = dict(wide=1920, tall=1080)


def friends(scene, name, hand, up, looks, bend=(0, 0, 0), roll=70, reach=2.1, legs=3.0):
    """more people, each one holding the feet of the one before"""
    up = np.array(up, float) / np.linalg.norm(up)
    feet = np.array(hand, float) - up * (reach + legs)
    out = []
    for i, (hair, shirt, pants, skin, mouth) in enumerate(looks):
        up = up + np.array(bend)
        up /= np.linalg.norm(up)
        out.append(dict(scene, name=f"{name}_{i + 2}", items=hung(hero(f"{name}{i}", mouth, hair, skin, shirt, pants), feet, up, (.05, .1, -1), dict(Head=turn(-6, 0, roll) @ size(1.22)))))
        feet = feet - up * (reach + legs)
    return out


def pig():
    hand, up = (-1.2, 7.4, -9), (.95, .2, .1)
    made = chase("t_pig", "Pig", move(9.6, .4, 2) @ turn(0, -84, 0) @ size(1.9), {**RUN, "Body": turn(5, 0, 0), "Head": turn(-4, 84, 0) @ size(1.2)}, hand, up, ("ff9db0", "ff6f92", 11), ((-1, 9, -33), (-1.4, 7.4, 0), 46), reach=5, thick=(1.0, .34), face=stare, **WIDE)
    return made + friends(made[1], "t_pig", hand, up, [("cap", "ffcf3a", "5b4bd6", "e0a070", "grin"), ("pink", "9b5cff", "2b3350", "ffd9b0", "scream")], (.02, .16, 0))


def lion():
    return chase("t_lion", "Lion", move(8, .4, 4) @ turn(0, -84, 0) @ size(1.72), {**RUN, "Body": turn(5, 0, 0), "Head": turn(-4, 92, 0) @ size(1.15)}, (-5.6, 7.6, -11), (.9, -.3, .1), ("f2b33c", "b9651f", 12), ((-1, 9, -33), (-1, 8, 0), 46), reach=8, thick=(.8, .34), face=stare, **WIDE)


def big():
    return rex("t_rex", 124, nod=-18, spin=-92, at=(8.6, 0, 7), hand=(-4.2, 6.4, -13), up=(.92, .3, .1), reach=9, thick=(2.3, .4), big=1.34, cam=((-1, 9.8, -31), (-.6, 9.4, 0), 42.5), **WIDE)


ALL = dict(
    icon_art=lambda: rex("icon_art", 124, nod=-18, spin=-92, at=(4, 0, 7), hand=(-2.7, 5.6, -14), up=(.86, .48, .2), reach=8.4, thick=(2.3, .4), big=1.34, cam=((-2, 9.8, -31), (-.6, 9.1, 0), 45)),
    t_pig=pig, t_lion=lion, t_rex=big,
)
THUMBS = dict(
    t_pig=dict(back="back1_1", dust=((800, 800, 190, 10), (930, 850, 150, 80), (1035, 890, 110, 30), (440, 830, 150, 60), (540, 860, 100, 0)), seed=3),
    t_lion=dict(back="back2_1", dust=((930, 850, 200, 10), (1075, 900, 150, 80), (1180, 930, 100, 30), (470, 820, 160, 60), (580, 850, 100, 0)), seed=5),
    t_rex=dict(back="back5_1", dust=((790, 850, 200, 10), (930, 900, 150, 80), (1040, 935, 100, 30), (560, 900, 150, 40)), light=(255, 225, 255), seed=8),
)

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    made = [ALL[n]() for n in sys.argv[2:] if n in ALL]
    if made:
        shoot([s for m in made for s in (m if isinstance(m, list) else [m])], out)
    for n, m in zip([n for n in sys.argv[2:] if n in ALL], made):
        if isinstance(m, list):
            stack(out, n, len(m))
    if "icon" in sys.argv:
        icon(out)
    for n in THUMBS:
        if n in sys.argv:
            thumb(out, n, **THUMBS[n])
