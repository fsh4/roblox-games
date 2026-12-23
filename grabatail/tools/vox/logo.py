"""The game logo as brick letters with a striped tail. python logo.py out.png"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from icons import outline, punch
from poster import cf, line, move, save, size, turn
from sheet import TMP, shoot
from vox import Model

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = TMP + "/FredokaOne.ttf"
INK = "231a33"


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


WHITE = ("f4fbff", "cfe6ff", "8fb6e6", "5a7fc0", "ffffff")
GOLD = ("ffd83c", "ff9a1f", "d9601a", "b64512", "fff2a0")


KERN = {"TA": -1.7, "AI": -.7, "RA": -.35, "AB": -.3}


def word(text, tall, tones, gap, tag, wave, y):
    out, x = [], 0
    for i, ch in enumerate(text):
        if ch == " ":
            x += tall * .2 * .2
            continue
        m, w, h = letter(ch, f"L{tag}{i}", tall, tones)
        tilt, up = wave[i]
        out.append((m, x + w / 2, y + up, tilt, w, h))
        x += w + gap + KERN.get(text[i:i + 2], 0)
    return out, x - gap


def build():
    a, wa = word("GRAB A", 24, WHITE, .35, "a", [(5, 0), (-3, .25), (3, .1), (-4, .3), 0, (4, .15)], 0)
    b, wb = word("TAIL", 34, GOLD, .45, "b", [(4, 0), (-3, .1), (3, .05), (-2, 0)], -6.5)
    items = []
    shift = (wa - wb) / 2
    for m, x, y, tilt, w, h in a:
        items.append(dict(glb=save(m), node="A", cf=cf(move(x - wa / 2, y, 0) @ turn(0, 0, tilt))))
    last = None
    for m, x, y, tilt, w, h in b:
        items.append(dict(glb=save(m), node="A", cf=cf(move(x + shift - wa / 2, y, -1.2) @ turn(0, 0, tilt))))
        last = (x + shift - wa / 2 + w / 2, y - h / 2)
    sx, sy = last
    pts = []
    for t in np.linspace(0, 1, 26):
        p = ((sx - .1, sy + .8), (sx + 3.4, sy - .2), (sx + 5.6, sy + 3.4), (sx + 3.3, sy + 6.2), (sx + 6.2, sy + 8.4))
        q = [np.array(v, float) for v in p]
        while len(q) > 1:
            q = [q[i] * (1 - t) + q[i + 1] * t for i in range(len(q) - 1)]
        pts.append((q[0][0], q[0][1], -1.2))
    items += line(pts, np.linspace(.62, .5, 26), ("ff8a2a", "fff1d6", 13), "LogoTail", brick=.2, tuft=("4a2a22", .9))
    return items


def main(out):
    unpack()
    items = build()
    view = dict(name="logo", w=1600, h=1000, items=items, parts=[], clear=True, cam=dict(p=[1.2, -1.6, 37], t=[1.6, -3.6, 0], fov=33), shadow=30, sunDir=[-.4, .9, .9], sunPower=2.0, amb=2.1, ambTop="#ffffff", ambBottom="#d8dcf0")
    shoot([view], TMP)
    im = Image.open(TMP + "/logo.png").convert("RGBA")
    im = outline(punch(im, 1.08, 1.04), 13)
    im = im.crop(im.getbbox())
    im.save(out)
    print(im.size)


if __name__ == "__main__":
    main(sys.argv[1])
