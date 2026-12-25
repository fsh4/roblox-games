"""The looks that are painted on the bricks before meshing: rainbow, candy, lava, galaxy, toxic, shocked, yin yang, void"""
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


def _ramp(L, stops):
    xs = [s[0] for s in stops]
    cs = np.array([_col(s[1]) for s in stops])
    return np.stack([np.interp(L, xs, cs[:, i]) for i in range(3)], -1)


def _edges(p):
    """how many directions a brick shows a face in, and whether it shows its top"""
    s = p.v > 0
    count = np.zeros(s.shape, int)
    lid = np.zeros_like(s)
    for ax in range(3):
        open_ = np.zeros_like(s)
        for d in (1, -1):
            nb = np.roll(s, d, axis=ax)
            sl = [slice(None)] * 3
            sl[ax] = 0 if d > 0 else -1
            nb[tuple(sl)] = False
            open_ |= s & ~nb
            if ax == 1 and d < 0:
                lid = s & ~nb
        count += open_
    return count, lid


def toxic(p, brick):
    L = _light(p, 4)
    s = p.v > 0
    c = _ramp(L, [(0, "0d3b22"), (.35, "17692c"), (.7, "2aa03a"), (1, "5ccb4a")])
    n = s.shape[1]
    row = np.arange(n)[None, :, None]
    top = np.where(s.any(1), n - 1 - np.argmax(s[:, ::-1, :], axis=1), -1)[:, None, :]
    wide = max(1.6, 3.2 * .16 / brick)
    cx, cz = np.floor(p.X / wide), np.floor(p.Z / wide)
    tall = max(4, s.any((0, 2)).sum())
    run = np.round((.04 + .46 * _hash(cx, 0, cz, 5) ** 2.4) * tall) + 1
    deep = top - row
    goo = deep < run
    tip = (deep >= run - 2) & goo & (run > .3 * tall)
    c = np.where(goo[..., None], _col("9dff2e"), c)
    c = np.where((goo & (deep < 1) & (_hash(cx, 1, cz, 6) > .55))[..., None], _col("e4ff7a"), c)
    c = np.where(tip[..., None], _col("d8ff4a"), c)
    x, y, z = (np.floor(a / wide) for a in (p.X, p.Y, p.Z))
    spot = ~goo & (_hash(x, y, z, 7) > .9)
    c = np.where(spot[..., None], _col("8a3df0"), c)
    return _give(p, c)


def shocked(p, brick):
    L = _light(p, 4)
    c = _ramp(L, [(0, "141a44"), (.4, "22307a"), (.75, "3350b8"), (1, "5c86e8")])
    x, y, z = _grid(p, brick)
    step = max(1.5, brick * 7)
    f = z / step
    k = np.floor(f)
    a, b = _hash(k, 0, 0, 1) - .5, _hash(k + 1, 0, 0, 1) - .5
    line = (a + (b - a) * (f - k)) * step * 1.5
    gap = max(2.3, brick * 11)
    d = np.abs((y + x * .35 - line + 90 * gap) % gap - gap / 2) / brick
    f2 = (y + 40) / step
    k2 = np.floor(f2)
    a2, b2 = _hash(k2, 3, 0, 2) - .5, _hash(k2 + 1, 3, 0, 2) - .5
    d2 = np.abs((z + x * .3 - (a2 + (b2 - a2) * (f2 - k2)) * step * 1.3 + 90 * gap * 1.6) % (gap * 1.6) - gap * .8) / brick
    d = np.minimum(d, d2 + .35)
    c = np.where((d < 1.25)[..., None], _col("ffb31a"), c)
    c = np.where((d < .65)[..., None], _col("fff27a"), c)
    return _give(p, c)


def yinyang(p, brick):
    L = _light(p, 4)
    white = _ramp(L, [(0, "b9bfd4"), (.5, "e8ebf6"), (1, "ffffff")])
    black = _ramp(L, [(0, "0c0d16"), (.5, "1b1d2c"), (1, "363a54")])
    x, y, z = _grid(p, brick)
    s = p.v > 0
    if abs(p.pivot[0]) > .5 and p.name[:3] in ("Leg", "Arm", "Win", "Fin", "Ear"):
        low = np.nonzero(s.any((0, 2)))[0]
        t = (np.arange(s.shape[1]) - low.min()) / max(1, low.max() - low.min()) if len(low) else np.zeros(s.shape[1])
        side = np.broadcast_to((t > .34)[None, :, None], s.shape)
        if p.name.endswith("B"):
            side = ~side
        return _give(p, np.where(side[..., None], white, black))
    span = max(4.4, brick * 22)
    wave = np.sin((z + y * .5) / span * 2 * np.pi)
    half = max(.6, np.abs(x[s]).max()) if s.any() else 1
    light = x > wave * half * .45
    c = np.where(light[..., None], white, black)
    k = np.floor((z + y * .5) / span + .25)
    mid = (k + 0) * span
    for sign, tone in ((1, "13141f"), (-1, "ffffff")):
        r = np.sqrt((z + y * .5 - mid - span * .25 * sign) ** 2 + (np.abs(x) - half) ** 2 * .2 + ((y - y[s].mean() if s.any() else y) * .8) ** 2)
        c = np.where(((r < max(.5, half * .34)) & (light == (sign > 0)))[..., None], _col(tone), c)
    return _give(p, c)


def void(p, brick):
    L = _light(p, 4)
    c = _ramp(L, [(0, "06030f"), (.5, "0f0820"), (1, "1f1238")])
    x, y, z = _grid(p, brick)
    e, lid = _edges(p)
    n = np.sin(x * .6 + z * .45 + np.sin(y * .7)) + np.sin(y * .7 - z * .4 + 1.7)
    dx, dy, dz = np.gradient(n, brick)
    steep = np.where(lid, np.hypot(dx, dz), np.hypot(dy, dz))
    band = np.where(steep > .32, np.abs(n) / np.maximum(steep, .32), 9) / brick
    c = np.where((band < 1.05)[..., None], _col("2b0d62"), c)
    c = np.where((band < .5)[..., None], _col("7a22dc"), c)
    c = np.where((e >= 2)[..., None], _col("1d0a40"), c)
    c = np.where(((e >= 2) & lid)[..., None], _col("8f2cf5"), c)
    c = np.where((e >= 3)[..., None], _col("ff5ce0"), c)
    g = [np.floor(a / max(brick, .16)) for a in (x, y, z)]
    c = np.where(((_hash(*g, 9) > .988) & (e < 2))[..., None], _col("ffffff"), c)
    return _give(p, c)


PAINT = dict(R=rainbow, C=candy, L=lava, X=galaxy, T=toxic, S=shocked, Y=yinyang, V=void)
LATE = ("_T", "_S", "_Y", "_V")
