"""python discs.py [sheet out.png]: flat pictures that lie on the ground under a mutated animal"""
import math
import os
import sys

import numpy as np
from PIL import Image

IMAGES = os.path.dirname(os.path.abspath(__file__)) + "/../../assets/images"
N, K = 512, 2


def grid():
    n = N * K
    y, x = np.mgrid[0:n, 0:n]
    dx, dy = (x - n / 2 + .5) / (n / 2), (y - n / 2 + .5) / (n / 2)
    return dx, dy, np.hypot(dx, dy), np.arctan2(dy, dx)


def paint(layers):
    rgb = np.zeros((N * K, N * K, 3))
    a = np.zeros((N * K, N * K))
    for mask, color, clear in layers:
        m = np.clip(mask, 0, 1) * clear
        c = np.array([int(color[i:i + 2], 16) for i in (0, 2, 4)], float)
        whole = m + a * (1 - m)
        rgb = np.where(whole[..., None] > 0, (c * m[..., None] + rgb * (a * (1 - m))[..., None]) / np.maximum(whole, 1e-6)[..., None], c)
        a = whole
    out = np.dstack([rgb, a * 255]).clip(0, 255).astype(np.uint8)
    return Image.fromarray(out).resize((N, N), Image.LANCZOS)


def edge(d, soft=.006):
    return np.clip(.5 - d / soft, 0, 1)


def goo():
    x, y, r, a = grid()
    rim = .68 + .05 * np.sin(a * 5 + 1) + .045 * np.sin(a * 8 + 2.4) + .025 * np.sin(a * 13)
    blob = r - rim
    for k in range(9):
        t = k / 9 * math.tau + .5 * math.sin(k * 7)
        far, big = .84 + .06 * math.sin(k * 5), .05 + .035 * abs(math.sin(k * 3 + 1))
        blob = np.minimum(blob, np.hypot(x - math.cos(t) * far, y - math.sin(t) * far) - big)
    layers = [(edge(blob), "1f7a2c", 1), (edge(blob + .045), "5fdc22", 1), (edge(blob + .14), "8dff3a", 1)]
    for k in range(7):
        t, far, big = k * 2.4, .16 + .055 * k, .035 + .02 * (k % 3)
        d = np.hypot(x - math.cos(t) * far, y - math.sin(t) * far)
        layers += [(edge(d - big), "2fae2c", 1), (edge(d - big * .68), "d8ff5a", 1)]
    return paint(layers)


def zap():
    x, y, r, a = grid()
    layers = []
    for far, wide, seed in ((.8, .034, 1), (.52, .026, 4)):
        saw = lambda t: np.abs(t % 1 - .5) * 4 - 1
        turns = a / math.tau
        line = far + .075 * saw(turns * 11 + seed) + .05 * saw(turns * 17 + seed * .37)
        d = np.abs(r - line)
        gap = np.clip((np.cos(a * 3 + seed) + .82) * 9, 0, 1)
        layers += [(edge(d - wide * 1.9) * gap, "ff9d14", 1), (edge(d - wide) * gap, "ffe04a", 1), (edge(d - wide * .4) * gap, "ffffff", 1)]
    return paint(layers)


def yin():
    x, y, r, a = grid()
    up, low = np.hypot(x, y + .4), np.hypot(x, y - .4)
    dark = np.where(up < .4, 1, np.where(low < .4, 0, x > 0)).astype(float)
    disc = edge(r - .8)
    layers = [(edge(r - .94), "2a2c3e", 1), (edge(r - .91), "ffffff", 1), (edge(r - .84), "2a2c3e", 1), (disc, "ffffff", 1), (disc * dark, "191b2b", 1), (edge(up - .12), "ffffff", 1), (edge(low - .12), "191b2b", 1)]
    return paint(layers)


def void():
    x, y, r, a = grid()
    layers = [(np.clip((1 - r) * 3.2, 0, 1), "14062e", .92)]
    for arms, color, twist, thin in ((3, "7a22dc", 5.2, .1), (3, "ff5ce0", 5.2, .035), (5, "b04bff", 6.6, .03)):
        t = ((a + np.log(np.maximum(r, .02)) * twist) / math.tau * arms) % 1
        band = np.abs(t - .5) * 2 / arms
        layers.append((np.clip((thin - band) / .02, 0, 1) * np.clip((.96 - r) * 6, 0, 1) * np.clip((r - .24) * 9, 0, 1), color, 1))
    layers += [(edge(np.abs(r - .27) - .03), "ffb8f2", 1), (edge(r - .25), "030108", 1)]
    return paint(layers)


def ball():
    x, y, r, a = grid()
    shine = np.hypot(x + .32, y + .34)
    return paint([(edge(r - .92, .02), "ffffff", .34), (edge(np.abs(r - .83) - .09, .02), "ffffff", 1), (edge(shine - .17, .02), "ffffff", 1)]).resize((128, 128), Image.LANCZOS)


MAKE = dict(Ball=ball, DiscGoo=goo, DiscZap=zap, DiscYin=yin, DiscVoid=void)

if __name__ == "__main__":
    made = {n: f() for n, f in MAKE.items()}
    if len(sys.argv) > 2:
        S = Image.new("RGB", (N * 5, N), "#74c653")
        for i, im in enumerate(made.values()):
            S.paste(im, (i * N, 0), im)
        S.save(sys.argv[2])
    else:
        for n, im in made.items():
            im.save(f"{IMAGES}/{n}.png")
