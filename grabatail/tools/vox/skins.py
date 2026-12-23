"""The looks that are painted on the bricks before meshing: rainbow, candy, lava, galaxy"""
import copy

import numpy as np

import vox


def _light(p, steps=6):
    v = p.v - 1
    ch = np.stack([(v >> sh) & 255 for sh in (16, 8, 0)], -1).astype(float)
    L = np.clip(ch @ np.array([.299, .587, .114]) / 255, 0, 1)
    return np.round(L * steps) / steps


def _give(p, rgb):
    out = copy.copy(p)
    c = np.round(np.clip(rgb, 0, 255)).astype(np.int32)
    out.v = np.where(p.v > 0, ((c[..., 0] << 16) | (c[..., 1] << 8) | c[..., 2]) + 1, 0)
    return out


def _col(h):
    return np.array(vox.rgb(h), float)


def _hash(a, b, c, k):
    n = np.sin(a * 12.9898 + b * 78.233 + c * 37.719 + k * 9.13) * 43758.5453
    return n - np.floor(n)


def _grid(p, brick):
    return np.broadcast_arrays(p.X * brick, p.Y * brick, p.Z * brick)


def rainbow(p, brick):
    L = _light(p)
    h = np.floor((p.Z * .075 + p.Y * .045) * brick * 12) / 12 % 1
    s, k = .86 - .34 * L, .84 + .16 * L
    f = lambda n: k - k * s * np.clip(np.minimum((n + h * 6) % 6, 4 - (n + h * 6) % 6), 0, 1)
    return _give(p, np.stack([np.clip(f(n), 0, 1) * 255 for n in (5, 3, 1)], -1))


def candy(p, brick):
    L = _light(p, 4)[..., None]
    x, y, z = _grid(p, brick)
    t = ((z * .75 + y) / max(3.4, brick * 9)) % 1
    t = t[..., None]
    c = np.where(t < .5, _col("ff5fa6"), np.where(t < .58, _col("ffd0e6"), np.where(t < .86, _col("fffaff"), np.where(t < .93, _col("ffd0e6"), _col("7fe9d2")))))
    c = np.where(L < .3, _col("e0408c") * .7 + c * .3, c)
    return _give(p, c * (.86 + .14 * L))


def lava(p, brick):
    L = _light(p, 4)
    x, y, z = _grid(p, brick)
    cell = max(3.4, brick * 9)
    q = np.stack([x, y, z], -1) / cell
    base = np.floor(q)
    d1 = np.full(q.shape[:-1], 9.)
    d2 = d1.copy()
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for k in (-1, 0, 1):
                b = base + (i, j, k)
                o = np.stack([_hash(b[..., 0], b[..., 1], b[..., 2], n) for n in (1, 2, 3)], -1) * .8 + .1
                d = np.sqrt((((b + o) - q) ** 2).sum(-1))
                d2 = np.where(d < d1, d1, np.minimum(d2, d))
                d1 = np.minimum(d1, d)
    e = (d2 - d1) * cell / brick
    rock = _col("3a2632") + (_col("7a5055") - _col("3a2632")) * np.round(L * 4)[..., None] / 4
    c = np.where((e < .6)[..., None], _col("ffd23a"), np.where((e < 1.8)[..., None], _col("ff6a14"), rock))
    return _give(p, c)


def galaxy(p, brick):
    L = _light(p, 3)[..., None]
    x, y, z = _grid(p, brick)
    n = np.sin(x * .9 + z * .55) + np.sin(y * 1.1 - z * .7 + 1.3) + np.sin((x + y + z) * .45 + 2.1)
    n = np.round((n / 6 + .5) * 7) / 7
    stops = [(0, "1b1450"), (.3, "35208c"), (.5, "6a2fd0"), (.7, "b13fe0"), (1, "ff7ad9")]
    xs = [s[0] for s in stops]
    cs = np.array([_col(s[1]) for s in stops])
    c = np.stack([np.interp(n, xs, cs[:, i]) for i in range(3)], -1)
    c = c * (.78 + .3 * L)
    g = [np.floor(a / max(brick, .16)) for a in (x, y, z)]
    star = _hash(*g, 4)
    c = np.where((star > .984)[..., None], _col("ffffff"), np.where((star > .972)[..., None], _col("8fe6ff"), c))
    return _give(p, c)


PAINT = dict(R=rainbow, C=candy, L=lava, X=galaxy)
