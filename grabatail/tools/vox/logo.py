"""The game logo as brick letters with a tiger behind them and its tail. python logo.py out.png"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from icons import outline, punch
from poster import animal, cf, line, move, save, size, turn
from sheet import TMP, shoot
from vox import Model

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = TMP + "/FredokaOne.ttf"


def unpack():
    if not os.path.exists(FONT):
        from fontTools.ttLib import TTFont
        font = TTFont(HERE + "/../view/fonts/FredokaOne.woff2")
        font.flavor = None
        font.save(FONT)


def glyph(ch, tall):
    k = 8
    font = ImageFont.truetype(FONT, int(tall * k * 1.42))
    im = Image.new("L", (tall * k * 3, tall * k * 3), 0)
    ImageDraw.Draw(im).text((tall * k, tall * k), ch, fill=255, font=font, anchor="ls", stroke_width=int(k * .35), stroke_fill=255)
    box = im.getbbox()
    im = im.crop(box)
    w, h = max(1, round(im.width / k)), max(1, round(im.height / k))
    return np.asarray(im.resize((w, h), Image.BOX)) > 118


def letter(ch, name, tall, tones, deep=7, brick=.2):
    top, low, lip, side, shine = tones
    g = glyph(ch, tall)[::-1]
    h, w = g.shape
    m = Model(name, brick)
    p = m.part("A", (-w / 2 - 1, -h / 2 - 1, -deep / 2 - 2), (w / 2 + 1, h / 2 + 1, deep / 2 + 2))
    ix = np.clip(np.floor(p.X + w / 2), 0, w - 1).astype(int)
    iy = np.clip(np.floor(p.Y + h / 2), 0, h - 1).astype(int)
    inside = g[iy, ix] & (np.abs(p.X) < w / 2) & (np.abs(p.Y) < h / 2)
    body = inside & (np.abs(p.Z) < deep / 2)
    p.put(body, side)
    front = body & (p.Z > deep / 2 - 1.2)
    half = round(h * .5)
    p.paint(front & (iy >= half), top)
    p.paint(front & (iy < half), low)
    under, over = np.zeros_like(g), np.zeros_like(g)
    under[1:], over[:-1] = g[:-1], g[1:]
    p.paint(front & ~under[iy, ix], lip, True)
    p.paint(front & ~over[iy, ix], shine, True)
    return m, w * brick, h * brick


WHITE = ("ffffff", "bfe4ff", "7fb2ef", "3f62b8", "ffffff")
GOLD = ("ffe14a", "ff9d1c", "e2621a", "a93c12", "fff6b8")
KERN = {"RA": -.45, "AB": -.35, "TA": -1.9, "AI": -.75}
FUR, DARK, CREAM = "ff9a3c", "2f2830", "fff1d6"


def word(text, tall, tones, gap, tag, wave, y, deep, brick):
    out, x = [], 0
    for i, ch in enumerate(text):
        if ch == " ":
            x += tall * brick * .34
            continue
        m, w, h = letter(ch, f"L{tag}{i}", tall, tones, deep, brick)
        tilt, up = wave[i]
        out.append((m, x + w / 2, y + up, tilt, w, h))
        x += w + gap + KERN.get(text[i:i + 2], 0)
    return out, x - gap


def lay(word, wide, shift, z):
    return [dict(glb=save(m), node="A", cf=cf(move(x - wide / 2 + shift, y, z) @ turn(0, 0, tilt))) for m, x, y, tilt, w, h in word]


def paw(at, tilt):
    m = Model("LogoPaw", .15)
    p = m.part("A", (-6, -7, -6), (6, 7, 6))
    p.put(p.rbox((0, 0, 0), (4.6, 5.6, 4.4), 1.6), FUR)
    p.paint(p.Y < -1.6, CREAM)
    p.paint((p.Y > 1) & (p.Y < 2.6), DARK)
    for x in (-1.5, 1.5):
        p.paint((np.abs(p.X - x) < .5) & (p.Y < -2.6) & (p.Z > 2), DARK)
    return dict(glb=save(m), node="A", cf=cf(move(*at) @ turn(0, 0, tilt)))


def tiger(at, scale, yaw, nod, roll):
    root = move(*at) @ turn(nod, 180 + yaw, roll) @ size(scale)
    out, m, tail = animal("Tiger", root, {}, tail=False)
    return [i for i in out if i["node"].startswith(("Head", "Eyes", "Ear", "Jaw"))]


def curve(points, n=34):
    out = []
    for t in np.linspace(0, 1, n):
        q = [np.array(v, float) for v in points]
        while len(q) > 1:
            q = [q[i] * (1 - t) + q[i + 1] * t for i in range(len(q) - 1)]
        out.append(q[0])
    return out


def build():
    a, wa = word("GRAB A", 34, WHITE, .2, "a", [(6, -.35), (2, .1), (-1, .25), (-4, .1), 0, (-5, .25)], 0, 11, .15)
    b, wb = word("TAIL", 50, GOLD, .25, "b", [(5, .1), (-2, .15), (2, .2), (-2, .1)], -6.35, 14, .15)
    items = lay(a, wa, -1.3, 0) + lay(b, wb, -1.2, .6)
    m, x, y, tilt, w, h = b[-1]
    sx, sy = x - wb / 2 - 1.2 + w / 2, y - h / 2
    pts = curve([(sx - .4, sy + .85, .6), (sx + 4.6, sy - .6, .6), (sx + 8.2, sy + 2.6, .6), (sx + 2.6, sy + 7.2, .6), (sx + 6.4, sy + 9.6, .6)])
    items += line(pts, np.linspace(.8, .62, len(pts)), (FUR, CREAM, 13), "LogoTail", brick=.15, tuft=(DARK, .9))
    items += tiger(HEAD[:3], *HEAD[3:])
    items += [paw((sx - 3.1, sy + 2.0, 1.6), 5), paw((sx - .5, sy + 1.9, 1.6), -5)]
    return items


HEAD = (9.6, -11.0, -2.2, 1.0, 10, 4, -5)


def main(out):
    unpack()
    items = build()
    view = dict(name="logo", w=2400, h=1500, items=items, parts=[], clear=True, cam=dict(p=[1.2, -4.6, 40], t=[1.2, -3.4, 0], fov=30), shadow=34, sunDir=[-.4, .9, .9], sunPower=2.0, amb=2.1, ambTop="#ffffff", ambBottom="#d8dcf0")
    shoot([view], TMP)
    im = Image.open(TMP + "/logo.png").convert("RGBA")
    im = outline(outline(punch(im, 1.1, 1.05), 20, (24, 22, 46)), 13, (255, 255, 255))
    im = im.crop(im.getbbox())
    im.save(out)
    print(im.size)


if __name__ == "__main__":
    main(sys.argv[1])
