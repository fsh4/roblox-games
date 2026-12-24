"""Store icon and thumbnails, posed from the game's own animals. python poster.py out_dir name [name ...]"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

import check
import crates
import eggs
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
        dark, light = dict(bacon=("6a3018", "b5673a"), blonde=("d99a1e", "ffd95a"), pink=("d13f92", "ff8cc8"), fox=("a8481a", "ff9a3c"))[hair]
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


def grab(name, beast, root, pose, hand, up, tone, cam, roll=-38, thick=(2.8, .9), reach=10, bulk=2.7, long=1.7, meet=24, skin="", mood="EyesOpen", wide=1920, tall=1080, head=1.18, who=None):
    """the animal with its tail, then a big person whose hands close around the end of that tail"""
    out, m, tail = animal(beast, root, pose, mood, tail=False, skin=skin)
    up, b = np.array(up, float) / np.linalg.norm(up), np.array(hand, float)
    a, back = tail[:3, 3], tail[:3, 2] / np.linalg.norm(tail[:3, 2])
    pts = [(1 - k) ** 3 * a + 3 * (1 - k) ** 2 * k * (a + back * reach) + 3 * (1 - k) * k * k * (b + up * reach * .7) + k ** 3 * (b - up * 1.3) for k in np.linspace(0, 1, 18)]
    rope = line(pts, np.linspace(thick[0], thick[1], len(pts)), tone, name + "Tail")
    arm = turn(184, 0, 0) @ np.diag([1.05, long, 1.05, 1])
    hold = dict(ArmR=turn(0, 0, meet) @ arm, ArmL=turn(0, 0, -meet) @ arm, LegR=turn(-28, 0, 14), LegL=turn(34, 0, -12), Head=turn(-6, 0, roll) @ size(head))
    man = person(who or hero("Fox", "scream", "fox"), aim(b - up * (.55 + 1.6 * long) * bulk, up, (.05, .1, -1)) @ size(bulk), hold)
    return [dict(VIEW, name=f"{name}_{i}", items=part, w=wide, h=tall, cam=dict(p=list(cam[0]), t=list(cam[1]), fov=cam[2])) for i, part in enumerate((out + rope, man))]


VIEW = dict(w=1920, h=1080, parts=[], clear=True, shadow=50, sunDir=[-.5, .9, -.75], **SUN)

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


def rainbow(w, h, at, colours, turned=0.0):
    """fat rays in every colour, a white heart and darker corners"""
    k, n = 2, len(colours)
    y, x = np.mgrid[0:h * k, 0:w * k]
    dx, dy = x - at[0] * w * k, y - at[1] * h * k
    d = np.hypot(dx, dy) / math.hypot(w * k, h * k)
    slot = ((np.arctan2(dy, dx) / (2 * math.pi) + turned) % 1) * n * 2
    table = np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in colours], float)
    base = table[slot.astype(int) % n] * np.where(slot.astype(int) % 2, .92, 1)[..., None]
    heart = np.clip(1 - d * 3.1, 0, 1)[..., None] ** 1.4
    base = base * (1 - heart) + np.array((255, 250, 222)) * heart
    base *= (1 - np.clip(d - .38, 0, 1) * .5)[..., None]
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).resize((w, h), Image.LANCZOS).convert("RGBA")


def spark(im, x, y, size, colour=(255, 255, 255)):
    """a four pointed twinkle with the dark line of the rest of the art"""
    pad = Image.new("RGBA", (size * 2, size * 2), (0, 0, 0, 0))
    ring = [(size + math.cos(i * math.pi / 4) * size * (.82 if i % 2 == 0 else .22), size + math.sin(i * math.pi / 4) * size * (.82 if i % 2 == 0 else .22)) for i in range(8)]
    ImageDraw.Draw(pad).polygon(ring, fill=colour + (255,))
    pad = outline(pad, max(3, size // 14))
    im.alpha_composite(pad, (int(x - pad.width / 2), int(y - pad.height / 2)))


def burst(out, name, colours, at, sparks, turned=0.0):
    """the art in front of a sunburst, for pictures without a place"""
    art = Image.open(f"{out}/{name}.png")
    im = rainbow(*art.size, at, colours, turned)
    glow(im, art, 46, (255, 252, 228), .9)
    for x, y, size in sparks:
        spark(im, x, y, size)
    im.alpha_composite(art)
    for x, y, size in sparks[:2]:
        spark(im, x, y, size)
    return im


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


def beam(im, foot, wide, top, colours, power=.62):
    """light that comes out of an open crate, a soft fan of colours"""
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    pen, n = ImageDraw.Draw(lay), len(colours)
    for i, colour in enumerate(colours):
        a, b = i / n - .5, (i + 1) / n - .5
        pen.polygon([(foot[0] + a * wide, foot[1]), (foot[0] + b * wide, foot[1]), (foot[0] + b * top, -20), (foot[0] + a * top, -20)], fill=colour)
    fade = Image.linear_gradient("L").resize(im.size).point(lambda v: int(min(255, 70 + v * 1.1) * power))
    lay = lay.filter(ImageFilter.GaussianBlur(14))
    lay.putalpha(ImageChops.multiply(lay.getchannel("A"), fade))
    im.alpha_composite(lay)


def thumb(out, name, dust=(), ray=None, light=(255, 250, 225), shade=(20, 14, 46), seed=1, lines=True, stars=0):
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
    if ray:
        beam(im, *ray)
    glow(im, art, 34, light, .7)
    for px, py, s, r in dust:
        puff(im, px, py, s, r, (255, 240, 205))
    im.alpha_composite(art)
    return im


def tag(im, text, x, y, tall, colour, thick=.16):
    font = ImageFont.truetype(TMP + "/FredokaOne.ttf", tall)
    ImageDraw.Draw(im).text((x, y), text, font=font, fill=colour, anchor="mm", stroke_width=round(tall * thick), stroke_fill="#1c1430")


FLY = dict(Body=turn(-6, 0, 0), Jaw=turn(-24, 0, 0), LegF=turn(-50, 0, 0), LegF2=turn(-40, 0, 0), LegB=turn(-50, 0, 0), LegB2=turn(-38, 0, 0), WingR=turn(0, 0, 35), WingL=turn(0, 0, -35))
BLUE = ("3f6fe8", "f2b233", 11)
SHOCK = dict(ArmR=turn(-166, 0, -20), ArmL=turn(-166, 0, 20), LegR=turn(6, 0, 7), LegL=turn(-6, 0, -7))


def dragon(name, at, yaw, scale, look, nod, hand, up, cam, **more):
    return grab(name, "Dragon", move(*at) @ turn(0, yaw, 0) @ size(scale), {**FLY, "Head": turn(nod, look, 0) @ size(1.15)}, hand, up, BLUE, cam, **more)


def thing(module, name, root, pose=None):
    """an egg or a crate of the game, one item for each of its parts"""
    m = module.ALL[name]()
    path, out = save(m), []
    for part, p in m.parts.items():
        at = np.array(p.pivot) * m.brick
        out.append(dict(glb=path, node=part, cf=cf(root @ move(*at) @ (pose or {}).get(part, np.eye(4)) @ move(*-at))))
    return out


def layers(name, parts, cam, wide=1920, tall=1080):
    return [dict(VIEW, name=f"{name}_{i}", items=part, w=wide, h=tall, cam=dict(p=list(cam[0]), t=list(cam[1]), fov=cam[2])) for i, part in enumerate(parts)]


def hug():
    """a whole rainbow egg as big as the person, one arm around it"""
    man = person(hero("Fox", "scream", "fox"), move(-4.6, 6.6, 2) @ turn(0, -10, 9) @ size(3.5), dict(Head=turn(-6, -6, 10) @ size(1.36), ArmR=turn(74, 0, 0) @ turn(0, -26, 0) @ size(1.15), ArmL=turn(-168, 0, 24) @ size(1.15)))
    egg = thing(eggs, "EggRainbow", move(7.2, -2.4, -3) @ turn(0, -12, 11) @ size(1.24))
    arm = [i for i in man if i["node"] == "ArmR"]
    return layers("t_egg", ([i for i in man if i not in arm], egg, arm), ((0, 9, -36), (0, 8.8, 0), 36))


def opened():
    """the crate bursts, the animal comes out, the owner cannot believe it"""
    beast = animal("Unicorn", move(-7.4, -1.2, 3) @ turn(14, 30, -4) @ size(1.5), dict(Head=turn(-20, -14, 0) @ size(1.35), LegF=turn(-70, 0, 0), LegF2=turn(-40, 0, 0), LegB=turn(28, 0, 0), LegB2=turn(12, 0, 0)))[0]
    crate = thing(crates, "CrateMeadow", move(-7.2, -2.4, -2) @ turn(0, 16, 0) @ size(1.6), dict(Lid=turn(-112, 0, 0)))
    man = person(hero("Fox", "scream", "fox"), move(8.6, 5.2, -9) @ turn(0, -14, 0) @ size(3.1), {**SHOCK, "Head": turn(-4, 0, 6) @ size(1.3)})
    return layers("t_crate", (beast, crate, man), ((0, 11, -40), (0, 10.4, 0), 40))


def kraken():
    return grab("t_kraken", "Kraken", move(-10, -9, 26) @ turn(0, 14, 4) @ size(1.6), {}, (2, 13.2, -10), (-.72, .62, .25), ("5a35c8", "ff7ab8", 11), ((0, 8, -38), (0, 9.6, 0), 44))


ALL = dict(
    icon_art=lambda: dragon("icon_art", (2, -19, 26), 26, 1.6, -18, -16, (1.6, 11.4, -10), (-.56, .8, .25), ((1, 9.4, -36), (1, 9.4, 0), 41), wide=1024, tall=1024, bulk=2.65, roll=-30, head=1.36, reach=7),
    t_dragon=lambda: dragon("t_dragon", (-12, -12, 24), 36, 1.45, -30, -14, (1.2, 13.2, -10), (-.74, .6, .25), ((-.6, 9.6, -38), (-.6, 9.8, 0), 40)),
    t_egg=hug, t_crate=opened, t_kraken=kraken,
)
BACKS = dict(
    t_dragon=lambda: backdrop("t_dragon_back", "worlds10", "w10ride", (-14, 9, -59230), (-10, 13, -59330), 50),
    t_kraken=lambda: backdrop("t_kraken_back", "worlds5", "w5ride", (0, 9, -16700), (0, 13, -16800), 50),
    t_crate=lambda: backdrop("t_crate_back", "eggs", "egg_home", (-73, 9, 134), (-120, 9.6, 134), 42),
)
THUMBS = dict(t_dragon=dict(light=(255, 225, 255), seed=8), t_kraken=dict(light=(215, 240, 255), seed=5), t_crate=dict(lines=False, ray=((1310, 700), 620, 1700, ("#ff5d6c", "#ff9a3c", "#ffd84a", "#7be35a", "#4fc3ff", "#a479ff"))))
BURSTS = dict(t_egg=dict(colours=("ff4f64", "ff9a2e", "ffd93b", "58d65c", "35b8f5", "9a68ff"), at=(.5, .5), turned=.02, sparks=((560, 250, 96), (1440, 860, 84), (250, 560, 62), (1700, 300, 74), (1600, 620, 46), (330, 900, 50), (960, 90, 44))))
WORDS = {}


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    names = [n for n in sys.argv[2:] if n in ALL]
    made = {n: ALL[n]() for n in names}
    scenes = [s for m in made.values() for s in m] + [BACKS[n]() for n in names if n in BACKS]
    if scenes:
        shoot(scenes, out)
    for n, m in made.items():
        stack(out, n, len(m), 9)
    if "icon_art" in names:
        icon(out)
    for n in [n for n in names if n in BURSTS]:
        burst(out, n, **BURSTS[n]).convert("RGB").save(f"{out}/{n}_done.png")
    for n in names:
        if n in THUMBS:
            im = thumb(out, n, **THUMBS[n])
            for row in WORDS.get(n, ()):
                tag(im, *row)
            im.convert("RGB").save(f"{out}/{n}_done.png")
