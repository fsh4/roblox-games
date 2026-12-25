"""python themes.py [Name...]: painted skies and floors of the animal scenes. Sides tile left to right, so one picture wraps the whole horizon."""
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

from cosmos import OUT, TONES, dots, noise, rgb, step

N = 1024


def around(fn):
    """samples a noise on a circle, so the left edge meets the right edge of the next side"""
    v, u = np.mgrid[0:N, 0:N]
    u, v = (u + .5) / N * 2 - 1, 1 - (v + .5) / N * 2
    el = np.degrees(np.arctan2(v, np.sqrt(1 + u * u)))
    return fn(u, v, el)


def ramp(el, stops):
    return np.stack([np.interp(el, [a for a, _ in stops], [rgb(c)[k] for _, c in stops]) for k in range(3)], -1)


def blend(img, colour, k):
    return img + (rgb(colour) - img) * np.clip(k, 0, 1)[..., None]


def wrap(u, v, sx, sy, seed, octaves=5):
    """tileable in u: mixes the noise with itself one side further"""
    k = step(.55, 1, u) * .5
    q = step(-.55, -1, u) * .5
    a = noise(u * sx + 40, v * sy + 40, seed, octaves)
    b = noise((u - 2) * sx + 40, v * sy + 40, seed, octaves)
    c = noise((u + 2) * sx + 40, v * sy + 40, seed, octaves)
    return a * (1 - k - q) + b * k + c * q


def ridge(img, u, el, seed, base, high, colour, sharp=3, rough=6, step_=None):
    """a row of hills on the horizon"""
    line = np.abs(wrap(u, np.zeros_like(u), rough, 1, seed, 4) - .5) * 2
    top = base + (1 - line) ** sharp * high
    if step_:
        top = np.floor(top / step_) * step_
    return blend(img, colour, (el < top).astype(float))


def stars(img, count, low, seed, big=.02, tones=TONES):
    r = np.random.default_rng(seed)
    spots = [(r.uniform(6, N - 6), r.uniform(6, N * low), r.choice([.7, 1, 1.5, 2.4, 3.4], p=[.42, .33, .17, .06, big]), tones[r.integers(len(tones))], .35) for _ in range(count)]
    dots(img, spots)
    return img


def storm(up):
    def f(u, v, el):
        if up:
            el = np.degrees(np.arctan2(1, np.hypot(u, v)))
        img = ramp(el, [(-90, "2a0508"), (-3, "6d1208"), (0, "ff7a1e"), (3, "d8380f"), (11, "7c1512"), (26, "3a0b14"), (90, "14060f")])
        n = noise(u * 5 + 9, v * 5 + 9, 5) if up else wrap(u, v, 5, 12, 5)
        m = noise(u * 9 + 3, v * 9 + 3, 8) if up else wrap(u, v, 9, 20, 8)
        body = step(.42, .7, n) * step(1, 9, el)
        img = blend(img, "1a0710", body * .85)
        img = blend(img, "ff5a1c", step(.5, .56, n) * step(.66, .58, n) * step(.45, .7, m) * step(60, 8, el) * .55)
        if not up:
            img = ridge(img, u, el, 61, 1.5, 9, "2a0a10", 2.4, 9, .7)
            img = ridge(img, u, el, 71, 0, 5, "12040a", 2, 13, .5)
        return img
    return around(f)


def dawn(up):
    def f(u, v, el):
        if up:
            el = np.degrees(np.arctan2(1, np.hypot(u, v)))
        img = ramp(el, [(-90, "ffd9ef"), (-2, "ffeaf6"), (0, "fff4d8"), (7, "ffc9e4"), (20, "c9b0ff"), (42, "8fc4ff"), (90, "6fb0ff")])
        n = noise(u * 4 + 9, v * 4 + 9, 15) if up else wrap(u, v, 3.4, 9, 15)
        s = noise(u * 4 + 9.12, v * 4 + 8.8, 15) if up else wrap(u - .03, v + .02, 3.4, 9, 15)
        puff = step(.5, .6, n) * step(0, 5, el)
        img = blend(img, "fff7fd", puff * .92)
        img = blend(img, "ff9fcf", step(.02, .12, s - n + .06) * puff * .45)
        img = blend(img, "ffffff", step(3, 0, np.abs(el - 1)) * .5)
        return stars(img, 120, 1 if up else .3, 5, tones=[rgb("ffffff"), rgb("fff2b8")])
    return around(f)


def aurora(up):
    def f(u, v, el):
        if up:
            el = np.degrees(np.arctan2(1, np.hypot(u, v)))
        img = ramp(el, [(-90, "0c1f3c"), (-2, "23507a"), (0, "3f7fa6"), (5, "1f4a7c"), (18, "102858"), (45, "0a1640"), (90, "070f30")])
        if not up:
            for seed, c, lift, k in ((21, "46ffb0", 13, .95), (31, "38d8ff", 20, .7), (41, "b06bff", 27, .7)):
                line = lift + (wrap(u, np.zeros_like(u), 2.2, 1, seed, 3) - .5) * 26
                d = el - line
                veil = np.where(d > 0, np.exp(-d / 13), np.exp(d / 1.6)) * (.45 + .75 * step(.3, .75, wrap(u, np.zeros_like(u), 40, 1, seed + 3, 2)))
                img = blend(img, c, veil * k * step(0, 6, el))
            img = stars(img, 420, .5, 6)
            img = ridge(img, u, el, 62, 1, 9, "c9e4f7", 2.2, 7)
            img = ridge(img, u, el, 72, 0, 5, "173a52", 1.4, 40, .4)
        else:
            img = blend(img, "46ffb0", step(.55, .8, noise(u * 3, v * 9, 9)) * .3)
            img = stars(img, 500, 1, 6)
        return img
    return around(f)


def rain(up):
    def f(u, v, el):
        if up:
            el = np.degrees(np.arctan2(1, np.hypot(u, v)))
        img = ramp(el, [(-90, "0b1c1a"), (-2, "24504a"), (0, "6fae9b"), (6, "437a75"), (20, "23464f"), (90, "0f2229")])
        n = noise(u * 5 + 9, v * 5 + 9, 25) if up else wrap(u, v, 4.4, 11, 25)
        img = blend(img, "0a1a1f", step(.42, .66, n) * step(4, 12, el) * .8)
        img = blend(img, "6fa79a", step(.6, .8, n) * step(4, 12, el) * .3)
        if not up:
            img = ridge(img, u, el, 63, 3, 13, "2e5f59", 3, 5)
            img = ridge(img, u, el, 73, 2, 9, "183a36", 1.3, 34)
            img = ridge(img, u, el, 83, 0, 6, "0c211e", 1.2, 48)
        return img
    return around(f)


def ice(up):
    def f(u, v, el):
        if up:
            el = np.degrees(np.arctan2(1, np.hypot(u, v)))
        img = ramp(el, [(-90, "bcd9ee"), (-2, "dff0fb"), (0, "f4fbff"), (6, "c4e0f5"), (20, "8bb7dd"), (90, "5f8fc4")])
        n = noise(u * 4 + 9, v * 4 + 9, 35) if up else wrap(u, v, 3, 16, 35)
        img = blend(img, "f2f9ff", step(.45, .7, n) * step(2, 9, el) * .7)
        if not up:
            img = ridge(img, u, el, 64, 3, 16, "9cc4e6", 4, 6, .9)
            img = ridge(img, u, el, 74, 1, 9, "d9ecfa", 3, 9, .6)
        return img
    return around(f)


def moonlit(up):
    def f(u, v, el):
        if up:
            el = np.degrees(np.arctan2(1, np.hypot(u, v)))
        img = ramp(el, [(-90, "070a24"), (-2, "1b2a66"), (0, "5a78d8"), (5, "3450ad"), (18, "17245f"), (45, "0b1238"), (90, "070b26")])
        n = noise(u * 5 + 9, v * 5 + 9, 45) if up else wrap(u, v, 3, 14, 45)
        img = blend(img, "7f9bf0", step(.55, .8, n) * step(3, 8, el) * step(34, 20, el) * .5)
        img = stars(img, 620, 1 if up else .5, 7)
        if not up:
            img = ridge(img, u, el, 65, 2, 12, "22316e", 3, 6, .5)
            img = ridge(img, u, el, 75, 0, 6, "0d1538", 1.3, 40)
        return img
    return around(f)


def grove(up):
    def f(u, v, el):
        if up:
            el = np.degrees(np.arctan2(1, np.hypot(u, v)))
        img = ramp(el, [(-90, "04110b"), (-2, "0f3520"), (0, "2f7a45"), (7, "1c5535"), (22, "0d2e22"), (90, "061712")])
        if not up:
            for seed, c, far in ((66, "17452c", 26), (76, "0d2c1d", 18), (86, "061a11", 11)):
                line = wrap(u, np.zeros_like(u), far, 1, seed, 2)
                img = blend(img, c, step(.62, .65, line) * step(-3, 0, el))
                crown = 21 + far * .5 + (wrap(u, v, far * .7, 9, seed + 2, 4) - .5) * 26
                img = blend(img, c, (el > crown).astype(float) * .9)
                img = ridge(img, u, el, seed + 5, 0, 18 - far * .4, c, 1.3, far * 1.4)
            r = np.random.default_rng(4)
            dots(img, [(r.uniform(6, N - 6), r.uniform(N * .3, N * .5), r.uniform(1, 2.6), rgb("e4ff8a"), .8) for _ in range(90)])
        return img
    return around(f)


def sunset(up):
    def f(u, v, el):
        if up:
            el = np.degrees(np.arctan2(1, np.hypot(u, v)))
        img = ramp(el, [(-90, "7a3a16"), (-2, "e88a35"), (0, "ffd36a"), (5, "ffa643"), (15, "f56a3c"), (30, "b23f63"), (55, "5b2d74"), (90, "3a2260")])
        n = noise(u * 5 + 9, v * 5 + 9, 55) if up else wrap(u, v, 2.4, 22, 55)
        img = blend(img, "ffcf8a", step(.52, .6, n) * step(5, 10, el) * step(40, 24, el) * .75)
        img = blend(img, "8c3358", step(.62, .72, n) * step(5, 10, el) * step(40, 24, el) * .6)
        if not up:
            img = ridge(img, u, el, 68, 1, 7, "c4602f", 2.4, 5, .8)
            img = ridge(img, u, el, 78, 0, 3.4, "7c3520", 1.3, 26)
        return img
    return around(f)


SKIES = dict(Storm=storm, Dawn=dawn, Aurora=aurora, Rain=rain, Ice=ice, Night=moonlit, Grove=grove, Sunset=sunset)


def lava():
    v, u = np.mgrid[0:N, 0:N] / N * 8.0
    seeds = np.random.default_rng(3).random((8, 8, 2)) * .8 + .1
    d1, d2 = np.full((N, N), 9.), np.full((N, N), 9.)
    warp = np.stack([np.sin(v * np.pi / 2) * .16 + np.sin(v * np.pi) * .1, np.sin(u * np.pi / 2) * .16 + np.sin(u * np.pi) * .1], -1)
    x, y = u + warp[..., 0], v + warp[..., 1]
    for i in range(-1, 9):
        for j in range(-1, 9):
            o = seeds[i % 8, j % 8]
            d = np.hypot(i + o[0] - x, j + o[1] - y)
            d2 = np.where(d < d1, d1, np.minimum(d2, d))
            d1 = np.minimum(d1, d)
    e = d2 - d1
    img = ramp(e, [(0, "fff2a0"), (.05, "ffc02a"), (.12, "ff6a12"), (.2, "b52208"), (.27, "3a0c10"), (.6, "240a12")])
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


def moon():
    v, u = np.mgrid[0:N, 0:N]
    u, v = (u + .5) / N * 2 - 1, (v + .5) / N * 2 - 1
    r = np.hypot(u, v)
    n = noise(u * 3 + 9, v * 3 + 9, 12)
    img = np.full((N, N, 3), 0.) + rgb("fff6d2")
    img = blend(img, "e6d9b4", step(.45, .62, n) * .9)
    rr = np.random.default_rng(8)
    for _ in range(26):
        a, q, s = rr.uniform(0, 6.3), rr.random() ** .5 * .68, rr.uniform(.02, .1)
        d = np.hypot(u - q * np.cos(a), v - q * np.sin(a)) / s
        img = blend(img, "d2c39a", step(1, .85, d) * .8)
        img = blend(img, "fffdf0", step(1.18, 1.05, d) * step(.92, 1, d) * .7)
    img = blend(img, "c9b98e", step(.45, .8, np.hypot(u + .16, v + .16)) * .55)
    disc = step(.802, .796, r)
    glow = np.exp(-np.maximum(r - .8, 0) / .07) * .55 * step(1, .86, r)
    img = img * disc[..., None] + rgb("dfe6ff") * (1 - disc[..., None])
    return Image.fromarray(np.dstack([img, np.clip(disc + glow, 0, 1) * 255]).astype(np.uint8), "RGBA")


def claws():
    v, u = np.mgrid[0:N, 0:N]
    u, v = (u + .5) / N * 2 - 1, (v + .5) / N * 2 - 1
    out = np.zeros((N, N))
    for k in range(4):
        c = (k - 1.5) * .42 + u * 0
        x = u - (c + .24 * v + .12 * v * v)
        w = .085 * np.clip(1 - np.abs(v / (.93 - .1 * abs(k - 1.5))) ** 2.2, 0, 1)
        out = np.maximum(out, np.clip((w - np.abs(x)) / .008, 0, 1))
    core = np.clip(out, 0, 1)
    return Image.fromarray(np.dstack([np.full((N, N, 3), 255), core * 255]).astype(np.uint8), "RGBA")


def bow():
    v, u = np.mgrid[0:N, 0:N]
    u, v = (u + .5) / N * 2 - 1, 1 - (v + .5) / N
    r = np.hypot(u, v)
    img, a = np.zeros((N, N, 3)), np.zeros((N, N))
    for k, c in enumerate(("a06bff", "49b7ff", "58d66a", "ffe14a", "ffa53a", "ff5f7a")):
        m = (r > .62 + k * .055) & (r < .62 + (k + 1) * .055)
        img[m], a[m] = rgb(c), 1
    return Image.fromarray(np.dstack([img, a * 230 * step(0, .14, v)]).astype(np.uint8), "RGBA")


def blocks():
    r = np.random.default_rng(21)
    a = np.zeros((N, N))
    for cell, k in ((128, .5), (64, .32), (32, .2)):
        a += (r.random((N // cell, N // cell)) ** 2.2 * k).repeat(cell, 0).repeat(cell, 1)
    return Image.fromarray(np.dstack([np.full((N, N, 3), 255), np.clip(a, 0, 1) * 200]).astype(np.uint8), "RGBA").quantize(64)


def drop(n=128):
    v, u = np.mgrid[0:n, 0:n]
    u, v = (u + .5) / n * 2 - 1, (v + .5) / n * 2 - 1
    a = np.clip(1 - np.abs(u) / .05, 0, 1) * np.clip(1 - np.abs(v), 0, 1)
    return Image.fromarray(np.dstack([np.full((n, n, 3), 255), a * 255]).astype(np.uint8), "RGBA")


def rain(n=256, count=20):
    """many falling drops in one picture, so the rain stays dense where the engine cuts particles"""
    rng = np.random.default_rng(7)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    a = np.zeros((n, n))
    for k in range(count):
        cx, long = 14 + (k + rng.uniform(.1, .9)) * (n - 28) / count, rng.uniform(44, 104)
        cy = rng.uniform(long / 2 + 4, n - long / 2 - 4)
        t = (y - cy) / long + .5
        body = np.clip(t, 0, 1) ** .8 * (t < 1) * np.clip((1 - t) / .06, 0, 1)
        a = np.maximum(a, body * np.clip(1.5 - np.abs(x - cx) / rng.uniform(.8, 1.3), 0, 1) * rng.uniform(.5, 1))
    return Image.fromarray(np.dstack([np.full((n, n, 3), 255), a * 255]).astype(np.uint8), "RGBA")


def seam(side, top):
    """one colour along the edge where the sides meet the top, so the corner of the box does not show"""
    v, u = np.mgrid[0:N, 0:N]
    u, v = np.abs((u + .5) / N * 2 - 1), np.abs((v + .5) / N * 2 - 1)
    ring = np.maximum(u, v)
    edge = np.median(np.concatenate([top[ring > .9], side[:40].reshape(-1, 3)]), 0)
    smooth = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1))
    high = 1 - (np.arange(N) + .5) / N * 2
    a = smooth((high - .5) / .46)[:, None, None]
    b = smooth((ring - .55) / .42)[..., None]
    return side + (edge - side) * a, top + (edge - top) * b


def make(name):
    if name in SKIES:
        faces = seam(np.clip(SKIES[name](False), 0, 255), np.clip(SKIES[name](True), 0, 255))
        for up in (False, True):
            img = Image.fromarray(faces[up].astype(np.uint8))
            if up:
                img = img.resize((512, 512), Image.LANCZOS)
            img.quantize(200, dither=1).save(f"{OUT}/Sky{name}{'Up' if up else ''}.png", optimize=True)
    else:
        img = dict(LavaFloor=lava, Moonface=moon, Claws=claws, Bow=bow, Blocks=blocks, Drop=drop, Rain=rain)[name]()
        img.save(f"{OUT}/{name}.png", optimize=True)
    return name


if __name__ == "__main__":
    todo = sys.argv[1:] or [*SKIES, "LavaFloor", "Moonface", "Claws", "Bow", "Blocks", "Drop", "Rain"]
    with Pool(3) as p:
        print(p.map(make, todo, 1))
