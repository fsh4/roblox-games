"""python sky.py: paints the sky boxes (one side image per world, repeated four times, plus one with the sun or a planet), the water tiles and the soft foot shadow into assets/images."""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "images")
CELL = 1.25
# colour stops by height in degrees, cloud tones (top, middle, foot), clouds per quarter, stars
WORLDS = dict(
    Meadow=dict(sky=((-90, "7cc4ff"), (0, "8fd0ff"), (10, "4fa9ff"), (32, "1c7df2"), (90, "0a5fdc")), cloud=("ffffff", "eef8ff", "c6e4ff"), n=7),
    Savanna=dict(sky=((-90, "ffc56b"), (0, "ffd27a"), (9, "ffb24d"), (26, "ff8f3d"), (55, "f2643c"), (90, "d94a45")), cloud=("fff3d1", "ffe0a8", "ffb877"), n=5, sun=("fff6c4", "ffe169", 24, 15, 8)),
    Jungle=dict(sky=((-90, "9ff0c4"), (0, "b4f7d2"), (10, "62dcb4"), (34, "1fb0b4"), (90, "128aa8")), cloud=("ffffff", "e4fff2", "aeeed6"), n=6),
    Snow=dict(sky=((-90, "d5eeff"), (0, "e3f5ff"), (12, "a6dcff"), (36, "5fb4fa"), (90, "3a90ea")), cloud=("ffffff", "f4fbff", "d3eaff"), n=8, sun=("ffffff", "f2fbff", 60, 20, 5)),
    Dino=dict(sky=((-90, "e58bd8"), (0, "ff9ec4"), (9, "d06be0"), (28, "8a3fd6"), (60, "5a24ac"), (90, "43188e")), cloud=("ffd3ec", "f0a4e2", "b468dc"), n=5, sun=("ffe9a6", "ffc65a", 28, 17, 11)),
    City=dict(sky=((-90, "a9dcff"), (0, "bfe6ff"), (10, "74c0ff"), (34, "3a94f0"), (90, "1f74dc")), cloud=("ffffff", "f2f8ff", "cfe4fb"), n=6),
    Reef=dict(sky=((-90, "0a5fae"), (0, "1f9fd0"), (12, "1b8fd0"), (36, "2fb6e4"), (62, "7fe4f7"), (90, "d2fbff")), cloud=("6fdcf2", "4cc4e6", "35add8"), n=5, sun=("ffffff", "c9fbff", 60, 24, 7)),
    Toy=dict(sky=((-90, "ffd0a8"), (0, "ffd9b4"), (10, "ffb9a0"), (32, "ff93b0"), (62, "d680d8"), (90, "a86fe6")), cloud=("ffffff", "fff0e8", "ffd6d0"), n=7, sun=("fff3b8", "ffd84a", 28, 19, 8)),
    Myth=dict(sky=((-90, "ffb27a"), (0, "ffc78a"), (9, "ff9a5c"), (26, "f56a48"), (55, "c23f56"), (90, "7a2a5e")), cloud=("ffe9c4", "ffc99a", "f59a72"), n=6, sun=("fff0b0", "ffb83c", 26, 16, 12)),
    Story=dict(sky=((-90, "f3dfae"), (0, "ffd98c"), (7, "ff9f8a"), (18, "b45aa8"), (36, "4a3a9c"), (62, "262a78"), (90, "1a1e5c")), cloud=("ffd978", "5a4fb4", "3f3a96"), n=5, stars=70, foil="ffd978"),
    Rift=dict(sky=((-90, "35d8d0"), (0, "4fe0dc"), (9, "2fa8d8"), (28, "3f5fd0"), (58, "4a36b4"), (90, "2c1f86")), cloud=("b8fff4", "6fd8ea", "4f8fe0"), n=5, stars=60, sun=("ffd0f4", "ff8fdc", 44, 22, 10)),
    Moon=dict(sky=((-90, "4a3cae"), (0, "4f40b8"), (12, "352a92"), (40, "1f1868"), (90, "140f4a")), cloud=("6a5ad6", "5a4bc4", "4a3cae"), n=2, stars=150, sun=("7fe3ff", "3fa8ff", 58, 27, 10)),
)


def bath(up, size=1024, n=12):
    """a bathroom wall: straight glossy tiles, pink low and aqua high, with a bank of foam on the floor line"""
    v, u = np.mgrid[0:size, 0:size]
    u, v = (u + .5) / size * 2 - 1, 1 - (v + .5) / size * 2
    high = 2 - np.maximum(np.abs(u), np.abs(v)) if up else v
    xs, cs = (-1, 0, .22, .55, 1, 2), [rgb(c) for c in ("ffb4dc", "ffc6e6", "ffa9da", "c9b0ff", "86d3ff", "5cc0f7")]
    img = np.stack([np.interp(high, xs, [c[k] for c in cs]) for k in range(3)], -1)
    a, b = (u + 1) / 2 * n, (v + 1) / 2 * n
    i, j, fa, fb = np.floor(a).astype(int), np.floor(b).astype(int), a % 1, b % 1
    tone = np.random.RandomState(8).uniform(-1, 1, (n + 1, n + 1))[np.clip(i, 0, n), np.clip(j, 0, n)]
    img = img + tone[..., None] * 7
    edge = np.minimum(np.minimum(fa, 1 - fa), np.minimum(fb, 1 - fb))
    img[(fb < .16) | (fa > .9)] -= 14
    shine = (fb > .62) & (fb < .84) & (fa > .14) & (fa < .3) | (fb > .7) & (fb < .84) & (fa >= .3) & (fa < .46)
    img[shine] = img[shine] * .45 + 255 * .55
    img[edge < .045] = img[edge < .045] * .3 + rgb("fff4fc") * .7
    if not up:
        r = np.random.RandomState(12)
        q = 2 / 96
        qu, qv = np.floor(u / q) * q + q / 2, np.floor(v / q) * q + q / 2
        for tone, lift, k in (("e3cdf6", .09, 15), ("f3e6ff", .05, 17), ("ffffff", 0, 19)):
            for x in range(k):
                cx, cy, rr = -1 + (x + r.uniform(.2, .8)) * 2 / k, r.uniform(-.05, .02) + lift, r.uniform(.07, .13)
                for w in (-2, 0, 2):
                    img[(qu - cx - w) ** 2 + (qv - cy) ** 2 < rr ** 2] = rgb(tone)
            img[qv < lift - .02] = rgb(tone)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


def soap():
    """one soap bubble: clear middle, coloured rim, two highlights"""
    n = 512
    y, x = np.mgrid[0:n, 0:n]
    x, y = (x + .5) / n * 2 - 1, 1 - (y + .5) / n * 2
    r, t = np.sqrt(x * x + y * y), np.arctan2(y, x)
    rim = np.clip((r - .55) / .37, 0, 1) ** 2.2
    tones = np.stack([rgb(c) for c in ("ff9ad8", "c9a4ff", "7fe0ff", "b8ffd9", "fff0a4", "ff9ad8")])
    k = (t / (2 * math.pi) + .5 + r * .16) % 1 * 5
    f = np.floor(k).astype(int)
    img = tones[f] * (1 - (k - f))[..., None] + tones[np.minimum(f + 1, 5)] * (k - f)[..., None]
    a = .1 + rim * .72
    edge = r > .86
    img[edge] = img[edge] * .35 + 255 * .65
    a = np.where(edge, .95, a)
    for (cx, cy, w, h, turn) in ((-.42, .46, .25, .11, .78), (-.62, .16, .07, .07, 0), (.44, -.5, .16, .05, .78)):
        c, s = math.cos(turn), math.sin(turn)
        p, q = (x - cx) * c + (y - cy) * s, -(x - cx) * s + (y - cy) * c
        m = (p / w) ** 2 + (q / h) ** 2 < 1
        img[m], a = 255, np.where(m, .96, a)
    a = np.where(r > .93, 0, a)
    return Image.fromarray(np.dstack([np.clip(img, 0, 255), a * 255]).astype(np.uint8), "RGBA").resize((256, 256), Image.LANCZOS)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def grid(name, spec):
    """clouds as a pixel map over a quarter turn: azimuth x height"""
    w, h = int(90 / CELL), int(60 / CELL)
    out = np.zeros((h, w), int)
    r = np.random.RandomState(sum(map(ord, name)))
    n = spec["n"]
    for i in range(n):
        cx = int((i + r.uniform(.2, .8)) / n * w)
        y0 = int((r.uniform(5, 11) if i % 2 else r.uniform(15, 27)) / CELL)
        half = r.randint(3, 7) + (2 if i % 2 == 0 else 0)
        rows = [half, half - 1]
        while rows[-1] > 2 and len(rows) < 5:
            rows.append(rows[-1] - r.randint(1, 3))
        shift = 0
        for k, q in enumerate(rows):
            if k > 1:
                shift += r.randint(-1, 2)
            for x in range(cx - q + shift, cx + q + shift + 1):
                if y0 + k < h:
                    out[y0 + k, x % w] = 3 if k == 0 else 2 if k == 1 or k < len(rows) - 2 else 1
    return out


def foil(img, az, el, up, special, gold):
    """gold leaf drawings: star signs joined by thin lines, and one big sleeping moon in front"""
    def flat(a, b):
        return ((az - a + 180) % 360 - 180) * np.cos(np.radians(b)), el - b

    def sign(a, b, pts):
        x, y = flat(a, b)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            dx, dy = x1 - x0, y1 - y0
            t = np.clip(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy), 0, 1)
            img[np.hypot(x - x0 - dx * t, y - y0 - dy * t) < .16] = gold * .8
        for px, py in pts:
            u, v = np.abs(x - px), np.abs(y - py)
            img[np.sqrt(u) + np.sqrt(v) < 1.15] = gold
    fish = [(-7, 0), (-3, 3), (2, 3), (6, 0), (2, -3), (-3, -3), (-7, 0), (-10, 3), (-10, -3), (-7, 0)]
    cat = [(-6, -4), (-6, 3), (-4, 1), (0, 1), (2, 3), (2, -4), (-6, -4)]
    crown = [(-6, -3), (-7, 3), (-3, 0), (0, 5), (3, 0), (7, 3), (6, -3), (-6, -3)]
    if up:
        sign(40, 62, crown)
        sign(-140, 64, fish)
        return
    sign(14, 31, cat if not special else fish)
    sign(76, 29, crown)
    if special:
        x, y = flat(47, 27)
        d, e = np.hypot(x, y), np.hypot(x - 4.6, y - 1.6)
        img[(d < 15) & (d >= 11.6)] = img[(d < 15) & (d >= 11.6)] * .72 + gold * .28
        moon = (d < 11) & (e > 8.6)
        img[moon] = gold
        img[moon & (d < 9.8) & (e > 9.8)] = rgb("fff0b4")
        lid = (np.abs(np.hypot(x + 6.4, y - 2.6) - 1.5) < .3) & (y < 2.6)
        img[moon & lid] = rgb("b4761e")


def face(name, spec, size, up, special):
    v, u = np.mgrid[0:size, 0:size]
    u, v = (u + .5) / size * 2 - 1, 1 - (v + .5) / size * 2
    if up:
        el = np.degrees(np.arctan2(1, np.sqrt(u * u + v * v)))
        az = np.degrees(np.arctan2(u, v))
    else:
        el = np.degrees(np.arctan2(v, np.sqrt(1 + u * u)))
        az = np.degrees(np.arctan(u)) + 45
    stops = spec["sky"]
    # wide bands instead of a smooth gradient would show steps on phones, so the gradient stays smooth
    xs = [a for a, _ in stops]
    cs = np.array([rgb(c) for _, c in stops])
    img = np.stack([np.interp(el, xs, cs[:, k]) for k in range(3)], -1)
    if spec.get("stars"):
        r = np.random.RandomState(3)
        for _ in range(spec["stars"]):
            a, b, s = r.uniform(0, 90) - (45 if up else 0), r.uniform(4, 88), r.choice([.18, .28, .42])
            if up:
                a = r.uniform(-180, 180)
            k = (np.abs((az - a) * np.cos(np.radians(el))) + np.abs(el - b)) < s * 1.6
            img[k] = rgb(("ffffff", "bfe6ff", "ffe9a6")[r.randint(3)])
    if special and spec.get("sun"):
        a, b, sa, se, rad = spec["sun"]
        x, y = (az - sa) * np.cos(np.radians(se)), el - se
        q = .8
        qx, qy = np.floor(x / q) * q + q / 2, np.floor(y / q) * q + q / 2
        d = np.sqrt(qx ** 2 + qy ** 2)
        img = np.where((d < rad * 1.5)[..., None], img * .75 + rgb(b) * .25, img)
        img[d < rad] = rgb(b)
        img[d < rad * .8] = rgb(a)
        if name == "Moon":
            for ox, oy, rr in ((-.35, .3, .4), (.3, -.2, .34), (-.1, -.55, .22)):
                img[(np.sqrt((qx - ox * rad) ** 2 + (qy - oy * rad) ** 2) < rr * rad) & (d < rad)] = rgb("46d66a")
    if up and spec.get("foil"):
        foil(img, az, el, up, special, rgb(spec["foil"]))
    if not up:
        g = grid(name, spec)
        i, j = np.floor(el / CELL).astype(int), np.floor(az / CELL).astype(int) % g.shape[1]
        k = np.where((i >= 0) & (i < g.shape[0]), g[np.clip(i, 0, g.shape[0] - 1), j], 0)
        for t in (1, 2, 3):
            img[k == t] = rgb(spec["cloud"][t - 1])
        if spec.get("foil"):
            foil(img, az, el, up, special, rgb(spec["foil"]))
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


def water():
    """a tile of light dashes; it wraps on both axes"""
    n, k = 512, 4
    im = Image.new("RGBA", (n * k, n * k), (255, 255, 255, 0))
    d = ImageDraw.Draw(im)
    r = np.random.RandomState(4)
    lanes = 8
    for lane in range(lanes):
        c = (lane + .5) * n / lanes
        t = r.uniform(0, n)
        for i in range(1 + lane % 2):
            size, fat = r.uniform(90, 170), n / lanes * .26
            tone = ((255, 255, 255, 215), (255, 255, 255, 130), (190, 232, 255, 190))[r.randint(3)]
            for a in (0, -n, n):
                d.rounded_rectangle([v * k for v in (t + a, c - fat / 2, t + a + size, c + fat / 2)], radius=fat * k * .3, fill=tone)
            t += size + r.uniform(60, 130)
    return im.resize((n, n), Image.LANCZOS)


def shade():
    im = Image.new("L", (256, 256), 0)
    ImageDraw.Draw(im).ellipse((26, 26, 230, 230), fill=255)
    a = im.filter(ImageFilter.GaussianBlur(9))
    out = Image.new("RGBA", (256, 256), (10, 20, 60, 0))
    out.putalpha(a)
    return out


if __name__ == "__main__":
    import sys
    for name, spec in WORLDS.items():
        if sys.argv[1:] and name not in sys.argv[1:]:
            continue
        face(name, spec, 1024, False, False).quantize(128, dither=0).save(f"{OUT}/Sky{name}.png", optimize=True)
        face(name, spec, 512, True, False).save(f"{OUT}/Sky{name}Up.png", optimize=True)
        Image.new("RGB", (32, 32), tuple(int(v) for v in rgb(spec["sky"][0][1]))).save(f"{OUT}/Sky{name}Dn.png")
        if spec.get("sun") or spec.get("foil"):
            face(name, spec, 1024, False, True).quantize(128, dither=0).save(f"{OUT}/Sky{name}Sun.png", optimize=True)
    if not sys.argv[1:] or "Bath" in sys.argv[1:]:
        bath(False).quantize(160, dither=0).save(f"{OUT}/SkyBath.png", optimize=True)
        bath(True, 512).save(f"{OUT}/SkyBathUp.png", optimize=True)
        soap().save(f"{OUT}/Soap.png")
    if sys.argv[1:]:
        raise SystemExit
    water().save(f"{OUT}/Flow.png")
    shade().save(f"{OUT}/Shade.png")
