"""Second icon sheet plus flat interface art. Used by icons.py: python icons.py more|art"""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import vox
from props1 import one

INK = (24, 18, 34)


def new(name="i", r=15, z=6, brick=.3):
    return one(name, brick, (-r, -r, -z), (r, r, z))


def disc(p, x, y, r):
    return np.sqrt((p.X - x) ** 2 + (p.Y - y) ** 2) < r


def oval(p, x, y, rx, ry, turn=0):
    c, s = math.cos(turn), math.sin(turn)
    a, b = p.X - x, p.Y - y
    return ((a * c + b * s) / rx) ** 2 + ((-a * s + b * c) / ry) ** 2 < 1


def slab(p, m, c, z0=-2, z1=2):
    p.put(m & (p.Z > z0) & (p.Z < z1), c, True)


def paw(c="ffffff", low="d9d2ea"):
    def f():
        m, p = new()
        pads = [(-9.4, 1.4, 3.3, 4.2, .35), (-3.7, 7, 3.4, 4.6, .1), (3.7, 7, 3.4, 4.6, -.1), (9.4, 1.4, 3.3, 4.2, -.35)]
        for x, y, a, b, t in pads:
            slab(p, oval(p, x, y, a, b, t), c, -2.6, 2.6)
        big = oval(p, 0, -5.4, 7.6, 5.8) | oval(p, -4.4, -8.6, 4.4, 3.8) | oval(p, 4.4, -8.6, 4.4, 3.8)
        slab(p, big, c, -3, 2.6)
        p.paint((p.Y < -10.4) & (p.v > 0), low, True)
        return m
    return f


def book():
    m, p = new("i", 15, 7)
    p.put(p.box(-10, 10, -13, 13, -4, 4), "2f7ff0", True)
    p.paint(p.box(-10, -6.6, -13, 13, -5, 5), "1f57c4", True)
    p.put(p.box(-9, 11.4, -14.6, -12.4, -3, 3), "fff4dc", True)
    p.paint((p.Y < -12.4) & (p.Y > -13.2) & (p.X > -9) & (p.v > 0), "e4d3b0", True)
    p.put(p.box(-10, 10, -15, -14.4, -4, 4), "2f7ff0", True)
    p.put(p.box(5, 8.4, 3, 14, -5, -3.4), "ff4f6d", True)
    for x, y, a, b in ((1.4, -3.4, 4, 3.2), (-3.4, 1, 1.8, 2.4), (0, 3.8, 1.8, 2.5), (3.4, 2.4, 1.6, 2.2)):
        p.put(oval(p, x, y, a, b) & (p.Z > -5) & (p.Z < -3), "fff4dc", True)
    return m


def clover(c="5fe04a", dark="2f9a45", light="a9ff7a"):
    def f():
        m, p = new("i", 15, 6)
        p.put(p.chain([(0, -1, 0), (2.4, -8, 0), (6.6, -13, 0)], (1.6, 1.6, 1.6)), dark, True)
        for a in range(4):
            t = math.radians(45 + 90 * a)
            cx, cy = math.cos(t) * 6.7, 2 + math.sin(t) * 6.7
            co, s = math.cos(t), math.sin(t)
            x, y = p.X - cx, p.Y - cy
            u, v = x * co + y * s, -x * s + y * co
            k = np.minimum(np.sqrt((u - 1.6) ** 2 + (v - 2.8) ** 2), np.sqrt((u - 1.6) ** 2 + (v + 2.8) ** 2)) < 3.9
            k |= (np.abs(v) < (u + 6.6) * .86) & (u < 2) & (u > -7)
            slab(p, k, c, -2.8, 2.6)
            slab(p, (np.abs(v) < .8) & (u < 2.2) & (u > -6.4), dark, -3.4, 2.6)
            slab(p, k & (np.sqrt((u - 2.6) ** 2 + (v - 3 * (1 if a % 2 == 0 else -1)) ** 2) < 1.5), light, -3.4, -2.8)
        return m
    return f


def cash():
    m, p = new("i", 15, 7)
    r = np.sqrt((p.X + 3) ** 2 + (p.Y + 2) ** 2)
    p.put((r < 11) & (np.abs(p.Z) < 2.6), "ffc928", True)
    p.paint(r > 8.8, "e89c12", True)
    for x, y, q in ((-3, -4.4, 3.8), (-8, 0, 2), (-5, 2.8, 2), (-1, 2.8, 2), (2, 0, 2)):
        p.paint(disc(p, x, y, q) & (p.Z < 0), "fff3b0", True)
    x, y = p.X - 8, p.Y - 3
    slab(p, (np.abs(x) < 6.4 - np.clip(y - 3, 0, 9) * .95) & (y > 2.6) & (y < 10), "63e547", -7, -2.4)
    slab(p, (np.abs(x) < 2.9) & (y > -8) & (y < 4), "63e547", -7, -2.4)
    return m


def bull():
    m, p = new("i", 16, 9)
    p.put(p.rbox((0, 1.5, 0), (8, 7.6, 5), 2.6), "8a5136", True)
    p.put(p.rbox((0, -8, -2), (7, 4.4, 5), 2.2), "e8b48c", True)
    for s in (-1, 1):
        p.put(p.chain([(s * 7, 6, 0), (s * 12.4, 6.4, 0), (s * 14, 11, 0), (s * 11.6, 14.4, 0)], (2.4, 2.3, 1.9, 1)), "fff4dc", True)
        p.put(p.rbox((s * 9.8, 1.6, 1), (3, 1.8, 1.6), 1), "6d3c27", True)
        p.paint((np.abs(p.X - s * 3.4) < 1.5) & (np.abs(p.Y - 2) < 2.4) & (p.Z < -3), "ffffff", True)
        p.paint((np.abs(p.X - s * 3) < .9) & (np.abs(p.Y - 1.4) < 1.6) & (p.Z < -3), "241a2e", True)
        p.paint((np.abs(p.X - s * 3.4) < 2.2) & (np.abs(p.Y - 4.8 - s * 0) < .7) & (p.Z < -3), "4b2a1c", True)
        p.paint((np.abs(p.X - s * 2.8) < 1.1) & (np.abs(p.Y + 7.4) < 1.3) & (p.Z < -4), "a8654c", True)
    p.put(p.ell((0, 9, -1), (4.4, 2.8, 3.8)), "4b2a1c", True)
    return m


def barn():
    m, p = new("i", 15, 9)
    roof = np.minimum(13.4 - p.A * .55, 19 - p.A * 1.3)
    p.put((p.Y < roof - 2.4) & (p.Y > -13) & (p.A < 10.4) & (p.Z > -5) & (p.Z < 7), "e23b3b", True)
    p.put((p.Y < roof) & (p.Y > roof - 3) & (p.A < 13) & (p.Z > -7) & (p.Z < 8), "5a4a63", True)
    d = (p.A < 5.6) & (p.Y < -1) & (p.Y > -13) & (p.Z < 0) & (p.Z > -6)
    p.put(d, "b32a2f", True)
    edge = (p.A > 4.4) | (p.Y > -2.4) | (p.Y < -11.6) | (np.abs(p.A - (p.Y + 7) * .95) < .9) | (np.abs(p.A + (p.Y + 7) * .95) < .9)
    p.paint(d & edge, "ffffff", True)
    p.paint((np.abs(p.Y - 4.4) < 2.4) & (p.A < 2.4) & (p.Z < -4), "ffffff", True)
    p.paint((np.abs(p.Y - 4.4) < 1.4) & (p.A < 1.4) & (p.Z < -4), "3a2540", True)
    return m


def tag():
    m, p = new("i", 15, 5)
    c, s = math.cos(.7), math.sin(.7)
    u, v = p.X * c + p.Y * s, -p.X * s + p.Y * c
    k = (np.abs(v) < 6.6) & (u > -12) & (u < 12 - np.clip(np.abs(v) - 2, 0, 9) * 1.1)
    k &= ~(np.sqrt((u - 7.4) ** 2 + v ** 2) < 1.9)
    slab(p, k, "63e547", -2.4, 2.4)
    slab(p, k & (u < -10), "37b836", -2.4, 2.4)
    slab(p, (np.sqrt((u + 3) ** 2 + v ** 2) < 4.4), "ffc928", -3.4, -2)
    slab(p, (np.sqrt((u + 3) ** 2 + v ** 2) < 2.4), "fff3b0", -4, -3)
    slab(p, np.abs(np.sqrt((u - 10.4) ** 2 + (v - 1) ** 2) - 3.4) < .8, "fff4dc", -1, 1)
    return m


def crate():
    m, p = new("i", 14, 13)
    p.put(p.box(-10.6, 10.6, -12, 8.6, -10, 10), "d99a55", True)
    face = (p.Z < -8.4) | (p.X < -9) | (p.X > 9)
    rim = (p.Y < -9) | (p.Y > 5.6) | ((p.A > 7.6) & (p.Z < -8.4)) | ((np.abs(p.Z) > 7) & (p.A > 9))
    p.paint(face & rim, "a9683a", True)
    p.put(p.box(-11.6, 11.6, 8.6, 11.4, -11, 11), "a9683a", True)
    p.paint((p.Y > 8.6) & (np.abs(p.A - 5) < .7) & (p.Y > 10.4), "7d4826", True)
    rows = ["01110", "10001", "00001", "00110", "00100", "00000", "00100"]
    k = 1.5
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == "1":
                a, b = -3.75 + i * k, 4 - j * k
                p.put((p.X > a) & (p.X < a + k) & (p.Y < b) & (p.Y > b - k) & (p.Z > -11.4) & (p.Z < -9), "fff4dc", True)
    return m


def friends():
    m, p = new("i", 15, 8)
    for x, y, z, k, skin, shirt in ((5.4, 2.4, 3.4, .86, "f0b27a", "ff7a3c"), (-4.4, 0, -2, 1, "ffd23c", "3fa7ff")):
        p.put(p.rbox((x, y + 4 * k, z), (4.8 * k, 4.8 * k, 3.8 * k), 1.6), skin, True)
        p.put(p.rbox((x, y - 7.4 * k, z), (7.6 * k, 5.6 * k, 3.4 * k), 2.2), shirt, True)
        for s in (-1, 1):
            p.paint((np.abs(p.X - x - s * 1.9 * k) < .8) & (np.abs(p.Y - y - 5 * k) < 1.4) & (p.Z < z - 2) & (p.Z > z - 5), "241a2e", True)
        p.paint((np.abs(p.X - x) < 2.4 * k) & (np.abs(p.Y - y - 1.8 * k) < .7) & (p.Z < z - 2) & (p.Z > z - 5), "241a2e", True)
    return m


def cog():
    m, p = new("i", 15, 5)
    r = np.sqrt(p.X ** 2 + p.Y ** 2)
    a = np.arctan2(p.Y, p.X)
    slab(p, ((r < 9.6) | ((r < 13) & (np.cos(a * 8) > .05))) & (r > 4.2), "dfe5f2", -2.6, 2.6)
    p.paint((r < 6.4) & (p.Z < 0), "a9b3ca", True)
    return m


def flag():
    m, p = new("i", 15, 5)
    p.put(p.box(-11, -8.2, -14, 14, -1.4, 1.4), "c98a4b", True)
    y = p.Y - 6 - np.sin((p.X + 8) * .32) * 1.4
    k = (p.X > -8.2) & (p.X < 12.6) & (np.abs(y) < 7.4)
    tiles = (np.floor((p.X + 8.2) / 4.2) + np.floor((y + 7.4) / 3.7)) % 2 == 0
    slab(p, k & tiles, "ffffff", -1.4, 1.4)
    slab(p, k & ~tiles, "2a2338", -1.4, 1.4)
    p.put(p.ell((-9.6, 14, 0), (2.2, 2.2, 2.2)), "ffcf4a", True)
    return m


def fence():
    m, p = new("i", 16, 6)
    for y in (-5, 4):
        p.put(p.box(-15, 15, y - 1.7, y + 1.7, 0, 2.6), "b5713f", True)
    for x in (-10, 0, 10):
        top = 11.4 - np.abs(p.X - x) * .8
        p.put((np.abs(p.X - x) < 3.2) & (p.Y > -13) & (p.Y < top) & (p.Z > -2.4) & (p.Z < 1), "e2a45e", True)
        p.paint((np.abs(p.X - x) < 3.2) & (p.Y > top - 2.2) & (p.Z < 1), "f7c98a", True)
        for y in (-5, 4):
            p.paint((np.abs(p.X - x) < .8) & (np.abs(p.Y - y) < .8) & (p.Z < 0), "6d4526", True)
    return m


def up():
    m, p = new("i", 15, 5)
    slab(p, (p.A < 12 - np.clip(p.Y - .6, 0, 30) * .98) & (p.Y > .4) & (p.Y < 13), "80fd06", -3, 3)
    slab(p, (p.A < 5.2) & (p.Y > -13) & (p.Y < 1), "80fd06", -3, 3)
    return m


def road():
    m, p = new("i", 15, 6)
    p.put(p.rbox((0, -1, 1), (13.4, 12, 3), 4), "5cc443", True)
    w = np.interp(p.Y, [-13, 6], [9.4, 2.4])
    bend = np.sin((p.Y + 13) * .16) * 2
    p.paint((np.abs(p.X - bend) < w) & (p.Y < 6.4) & (p.Z < 0), "e8c07e", True)
    p.paint((np.abs(p.X - bend) < w) & (np.abs(p.X - bend) > w - 1.1) & (p.Y < 6.4) & (p.Z < 0), "b9824a", True)
    p.paint((p.Y > 6.4) & (p.Z < 0), "8fdcff", True)
    p.put(p.ell((7, 9, -1), (3, 3, 2)), "ffe03a", True)
    for y in (-10, -4, 1.4):
        p.paint((np.abs(p.X - bend) < 1) & (np.abs(p.Y - y) < 1.5) & (p.Z < 0), "fff4dc", True)
    return m


def swap():
    m, p = new("i", 15, 5)
    for s, c in ((1, "63e547"), (-1, "3fa7ff")):
        x, y = p.X * s, p.Y * s - 6
        slab(p, (x > -12) & (x < 5) & (np.abs(y) < 2.7), c, -2.6, 2.6)
        slab(p, (x > 3) & (x < 13.6) & (np.abs(y) < (13.6 - x) * .62), c, -2.6, 2.6)
    return m


def spark():
    m, p = new("i", 15, 6)
    for x, y, r in ((-2, -1, 12.4), (9.4, 9.4, 5)):
        a, b = np.abs(p.X - x), np.abs(p.Y - y)
        k = np.sqrt(np.maximum(a, 0)) + np.sqrt(np.maximum(b, 0)) < math.sqrt(r) * 1.12
        k |= (a + b < r * .52)
        slab(p, k, "ffe36b", -2.6, 2.6)
        slab(p, a + b < r * .3, "ffffff", -3.2, 2.6)
    return m


MORE = ["Paw", "Book", "Clover", "Cash", "Bull", "Barn", "Tag", "Crate", "Friends", "Cog", "Flag", "Fence", "Up", "Road", "Swap", "Spark"]
MAKE = dict(Paw=paw(), Book=book, Clover=clover(), Cash=cash, Bull=bull, Barn=barn, Tag=tag, Crate=crate, Friends=friends, Cog=cog, Flag=flag, Fence=fence, Up=up, Road=road, Swap=swap, Spark=spark)


def art(images):
    k = 4

    def canvas(w, h):
        im = Image.new("RGBA", (w * k, h * k), (255, 255, 255, 0))
        return im, ImageDraw.Draw(im)

    def save(im, name):
        im.resize((im.width // k, im.height // k), Image.LANCZOS).save(f"{images}/{name}.png")

    im, d = canvas(64, 64)
    d.rectangle([0, 0, 64 * k, 64 * k], fill=(255, 255, 255, 0))
    d.ellipse([14 * k, 16 * k, 50 * k, 52 * k], fill=(0, 0, 0, 90))
    d.ellipse([14 * k, 13 * k, 50 * k, 49 * k], fill=(255, 255, 255, 70))
    save(im, "Stud")

    n = 512
    y, x = np.mgrid[0:n, 0:n]
    dx, dy = (x - n / 2 + .5) / (n / 2), (y - n / 2 + .5) / (n / 2)
    r, a = np.hypot(dx, dy), np.arctan2(dy, dx)
    beams = np.clip((np.cos(a * 12) + .1) * 6, 0, 1)
    fade = np.clip(1 - r, 0, 1) ** 1.2
    out = np.zeros((n, n, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = (beams * fade * 255).astype(np.uint8)
    Image.fromarray(out).save(f"{images}/Rays.png")
    n = 256
    y, x = np.mgrid[0:n, 0:n]
    r = np.hypot((x - n / 2 + .5) / (n / 2), (y - n / 2 + .5) / (n / 2))
    out = np.zeros((n, n, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = (np.clip(1 - r, 0, 1) ** 1.8 * 255).astype(np.uint8)
    Image.fromarray(out).save(f"{images}/Glow.png")

    im, d = canvas(256, 256)
    d.ellipse([10 * k, 10 * k, 246 * k, 246 * k], outline=(0, 0, 0, 120), width=30 * k)
    d.ellipse([14 * k, 14 * k, 242 * k, 242 * k], outline=(255, 255, 255, 255), width=20 * k)
    save(im, "Hoop")

    im, d = canvas(128, 128)
    pts = [(14, 92), (64, 26), (114, 92), (90, 104), (64, 70), (38, 104)]
    p = [(px * k, py * k) for px, py in pts]
    d.polygon(p, fill=(255, 255, 255, 255))
    d.line(p + p[:2], fill=(255, 255, 255, 255), width=8 * k, joint="curve")
    save(im, "Chevron")

    im, d = canvas(128, 128)
    d.polygon([(64 * k, 10 * k), (112 * k, 64 * k), (64 * k, 118 * k), (16 * k, 64 * k)], fill=(255, 255, 255, 255))
    leaf = im.filter(ImageFilter.GaussianBlur(3 * k))
    save(leaf, "Leaf")


def swish():
    m, p = new("i", 26, 6)
    pts = [(-24, -20, 0), (-12, -21, 0), (0, -18, 0), (8, -10, 0), (10, 0, 0), (12, 9, 0), (18, 15, 0)]
    c = p.chain(pts, (3.4, 4, 4.6, 5, 5.2, 5, 3.6))
    p.put(c, "ff8a3c", True)
    along = np.where(p.X < 4, p.X, 4 + (p.Y + 14) * 1.05)
    p.paint((np.floor((along + 60) / 6.4) % 2 == 0) & (c < 0), "fff0d2", True)
    tip = p.ell((18.6, 16, 0), (5, 5, 4.6))
    p.put(tip, "4a2c2a", True)
    return m


MAKE["Swish"] = swish
