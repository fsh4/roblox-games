"""python cosmos.py: pictures of the star scenes (night sky, galaxy, light burst, nebula puff, star floor) written to assets/images"""
import os

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "images")
rng = np.random.default_rng(11)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def noise(x, y, seed, octaves=5):
    total, amp, out = 0, 1, 0
    for o in range(octaves):
        r = np.random.default_rng(seed + o)
        table = r.random((257, 257))
        fx, fy = x * 2 ** o, y * 2 ** o
        i, j = np.floor(fx).astype(int), np.floor(fy).astype(int)
        u, v = fx - i, fy - j
        u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        g = lambda a, b: table[a % 257, b % 257]
        out = out + amp * ((g(i, j) * (1 - u) + g(i + 1, j) * u) * (1 - v) + (g(i, j + 1) * (1 - u) + g(i + 1, j + 1) * u) * v)
        total += amp
        amp *= .55
    return out / total


def step(a, b, x):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


def dots(img, spots):
    n = img.shape[0]
    for x, y, r, c, glow in spots:
        R = int(r * 7 + 4)
        x0, x1, y0, y1 = max(0, int(x) - R), min(n, int(x) + R), max(0, int(y) - R), min(n, int(y) + R)
        if x1 <= x0 or y1 <= y0:
            continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        d = np.hypot(xx - x, yy - y)
        a = np.clip(r + .5 - d, 0, 1) + glow * np.exp(-(d / (r * 2.2)) ** 2)
        if r > 2.4:
            a += .5 * np.exp(-np.abs(xx - x) / (r * 2.4)) * np.exp(-np.abs(yy - y) / .9) + .5 * np.exp(-np.abs(yy - y) / (r * 2.4)) * np.exp(-np.abs(xx - x) / .9)
        a = np.clip(a, 0, 1)[..., None]
        img[y0:y1, x0:x1] = img[y0:y1, x0:x1] * (1 - a) + c * a


TONES = [rgb(c) for c in ("ffffff", "ffffff", "cfe8ff", "9fd8ff", "ffe9b0", "ffc9f0")]


def sky(kind, n=1024):
    v, u = np.mgrid[0:n, 0:n]
    u, v = (u + .5) / n * 2 - 1, 1 - (v + .5) / n * 2
    up = kind == "up"
    el = np.degrees(np.arctan2(1, np.hypot(u, v))) if up else np.degrees(np.arctan2(v, np.sqrt(1 + u * u)))
    stops = [(-90, "05031a"), (-6, "0b0733"), (0, "3b1f8f"), (3, "2a1a78"), (14, "150d4e"), (40, "0b0736"), (90, "070427")]
    img = np.stack([np.interp(el, [a for a, _ in stops], [rgb(c)[k] for _, c in stops]) for k in range(3)], -1)
    if not up:
        edge = step(1, .72, np.abs(u))
        high = step(1, 9, el) * step(35, 24, el)
        x = u * 3.1 + 7
        warp = noise(x * 1.3, v * 4 + 3, 5) * 1.6
        band = np.exp(-((el - 15 - 7 * np.sin(u * 2.4)) / 9) ** 2)
        cloud = step(.4, .78, noise(x * 1.6 + warp, v * 5 + warp, 21)) * high * edge
        body = cloud * (.35 + (1.0 if kind == "core" else .55) * band)
        for tone, seed, k in (("4b3cff", 40, .95), ("b23cff", 50, .75), ("ff5fc8", 60, .5), ("37d5ff", 70, .45)):
            m = body * step(.42, .72, noise(x * 2 + warp * .7, v * 6 - warp * .5, seed)) * k * (1.25 if kind == "core" else 1)
            img = img + (rgb(tone) - img * .3) * np.clip(m, 0, 1)[..., None]
        img = img + rgb("7d3cff") * (np.exp(-(el / 2.4) ** 2) * .35)[..., None]
    img = np.clip(img, 0, 255)
    spots = []
    for _ in range(900 if not up else 800):
        x, y = rng.uniform(8, n - 8), rng.uniform(8, n * (1 if up else .52))
        r = rng.choice([.7, 1, 1.5, 2.3, 3.4], p=[.42, .32, .17, .07, .02])
        spots.append((x, y, r, TONES[rng.integers(6)], .35))
    dots(img, spots)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


def galaxy(n=1024):
    v, u = np.mgrid[0:n, 0:n]
    u, v = (u + .5) / n * 2 - 1, (v + .5) / n * 2 - 1
    r, a = np.hypot(u, v), np.arctan2(v, u)
    out = np.zeros((n, n, 3))
    fade = step(1, .55, r)
    turn = a - 3.1 * np.log(r + .06)
    arm = np.cos(turn * 2) * .5 + .5
    rough = noise(u * 6 + 20, v * 6 + 20, 9)
    dens = (arm ** 2.6) * (.45 + 1.1 * rough) * fade
    thin = (np.cos(turn * 2 + 1.3) * .5 + .5) ** 9 * fade * .55
    mix = lambda a_, b_, k: a_ * (1 - k[..., None]) + b_ * k[..., None]
    tone = mix(mix(rgb("fff0c0"), rgb("ff7fd6"), step(.05, .32, r)), rgb("4a7bff"), step(.28, .72, r))
    out += tone * dens[..., None] * 1.15 + rgb("8fe9ff") * thin[..., None]
    core = np.exp(-(r / .13) ** 2) * 1.5 + np.exp(-(r / .3) ** 2) * .55
    out += rgb("fff2cc") * core[..., None]
    spots = []
    while len(spots) < 2600:
        q, b = rng.random() ** .7 * .95, rng.uniform(0, 2 * np.pi)
        if (np.cos((b - 3.1 * np.log(q + .06)) * 2) * .5 + .5) ** 2 > rng.random():
            size = rng.choice([.8, 1.2, 1.9, 3], p=[.5, .32, .14, .04])
            spots.append(((q * np.cos(b) + 1) / 2 * n, (q * np.sin(b) + 1) / 2 * n, size, TONES[rng.integers(6)], .5))
    glow = np.zeros_like(out)
    dots(glow, spots)
    out = np.clip(out + glow, 0, 255)
    alpha = np.clip(out.max(-1) / 215, 0, 1) * step(1, .9, r)
    col = np.clip(out / np.maximum(out.max(-1, keepdims=True), 1) * np.maximum(out.max(-1, keepdims=True), 215), 0, 255)
    return Image.fromarray(np.dstack([col, alpha * 255]).astype(np.uint8), "RGBA")


def burst(n=1024):
    v, u = np.mgrid[0:n, 0:n]
    u, v = (u + .5) / n * 2 - 1, (v + .5) / n * 2 - 1
    r, a = np.hypot(u, v), np.arctan2(v, u)
    out = np.zeros((n, n))
    for _ in range(150):
        b, w = rng.uniform(-np.pi, np.pi), rng.uniform(.004, .016)
        near, far = rng.uniform(.03, .35), rng.uniform(.55, 1)
        gap = np.abs(np.angle(np.exp(1j * (a - b))))
        out = np.maximum(out, np.clip(1.4 - gap / w, 0, 1) * step(near, near + .12, r) * step(far, far - .3, r) * rng.uniform(.5, 1))
    out = np.maximum(out, np.exp(-(r / .16) ** 2) * 1.2 + np.exp(-(r / .42) ** 2) * .35)
    return Image.fromarray(np.dstack([np.full((n, n, 3), 255), np.clip(out * step(1, .93, r), 0, 1) * 255]).astype(np.uint8), "RGBA")


def puff(n=512):
    v, u = np.mgrid[0:n, 0:n]
    u, v = (u + .5) / n * 2 - 1, (v + .5) / n * 2 - 1
    warp = noise(u * 2 + 9, v * 2 + 9, 31) - .5
    r = np.hypot(u, v) + warp * .55
    body = step(.86, .1, r) * (.45 + .75 * step(.3, .75, noise(u * 3 + 30 + warp, v * 3 + 30, 33)))
    light = 190 + 65 * step(.35, .7, noise(u * 3 + 30.2, v * 3 + 29.7, 33))
    a = np.clip(body * step(1, .82, np.hypot(u, v)), 0, 1)
    return Image.fromarray(np.dstack([light, light, light, a * 235]).astype(np.uint8), "RGBA")


def floor(n=1024):
    img = np.zeros((n, n, 3))
    spots = [(rng.uniform(20, n - 20), rng.uniform(20, n - 20), rng.choice([.9, 1.4, 2.2, 3.2], p=[.45, .3, .18, .07]), TONES[rng.integers(6)], .5) for _ in range(420)]
    dots(img, spots)
    a = np.clip(img.max(-1) / 255, 0, 1)
    col = img / np.maximum(a[..., None], .02)
    return Image.fromarray(np.dstack([np.clip(col, 0, 255), a * 235]).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    sky("side").quantize(200, dither=1).save(f"{OUT}/SkyStar.png", optimize=True)
    sky("core").quantize(220, dither=1).save(f"{OUT}/SkyStarSun.png", optimize=True)
    sky("up", 1024).quantize(128, dither=1).save(f"{OUT}/SkyStarUp.png", optimize=True)
    Image.new("RGB", (32, 32), (11, 7, 51)).save(f"{OUT}/SkyStarDn.png")
    galaxy().save(f"{OUT}/Galaxy.png", optimize=True)
    burst().save(f"{OUT}/Burst.png", optimize=True)
    puff().save(f"{OUT}/Nebula.png", optimize=True)
    floor().save(f"{OUT}/StarFloor.png", optimize=True)
