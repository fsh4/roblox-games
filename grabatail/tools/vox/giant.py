"""The map sized Star Whale of the big scene: python giant.py build|sheet <png>. Body in a chain of segments, a mouth that opens, two part fins."""
import math
import sys

import numpy as np

import build
import skins
import vox
from critter import rb, rb2
from vox import Model

V, V2, V3, L, L2, Y, SP, D = "5a55de", "403bb0", "2d2a86", "e4e8ff", "bcc5f5", "ffe27a", "8fe9ff", "1b1950"
NEB, NEB2, TONGUE = "8a4be8", "d65fe0", "e66fb4"
SPINE = ((-70, 6, 8, 3), (-60, 11, 12, 2), (-46, 16, 16, 1), (-30, 19.5, 18.5, 0), (-8, 21, 20, 0), (12, 20, 19, 0), (30, 16.5, 16, 1), (48, 12, 12, 2), (66, 8, 8.5, 3), (84, 5, 6, 3.5), (100, 3.4, 4, 4))


def girth(z):
    zs = [s[0] for s in SPINE]
    return [np.interp(z, zs, [s[i] for s in SPINE]) for i in (1, 2, 3)]


def hull(p, grow=0):
    """squared round section around the spine"""
    rx, ry, y = girth(p.Z)
    dx, dy = np.abs(p.X) / (rx + grow), np.abs(p.Y - y) / (ry + grow)
    return (dx ** 2.7 + dy ** 2.7) ** (1 / 2.7) - 1


def coat(p):
    """night blue back, violet clouds on the flank, pale belly with throat lines, stars"""
    rx, ry, y = girth(p.Z)
    h = (p.Y - y) / ry
    side = np.floor(p.Z / 2)
    wave = np.sin(p.Z * .11) * .1 + np.sin(p.Z * .29 + 1) * .05
    p.skin(h > .42 + wave, V2)
    p.skin(h > .74 + wave, V3)
    cloud = np.sin(p.Z * .13 + np.floor(p.Y / 2) * .5) + np.sin(p.Z * .07 - np.floor(p.Y / 2) * .8 + 2) + np.sin(np.floor(p.Y / 2) * .9 + side * .3)
    band = (h > -.25) & (h < .6)
    p.skin(band & (cloud > 1.15), NEB)
    p.skin(band & (cloud > 1.75), NEB2)
    belly = h < -.36 + wave * .7
    p.skin(belly, L)
    p.skin(belly & (np.floor(np.abs(p.X)) % 4 == 3), L2)
    r = np.random.RandomState(5 + len(p.name))
    cells = np.stack([np.floor(p.X), np.floor(p.Y), np.floor(p.Z)], -1)
    pick = r.rand(*p.v.shape)
    p.skin((h > -.2) & (pick > .991), L, True)
    p.skin((h > -.2) & (pick > .9965), Y, True)
    p.skin((h > -.2) & (pick < .003), SP, True)


def star(p, y, z, big, colour=Y):
    """brick star on both flanks"""
    s = p.surface()
    a, b = np.abs(p.Y - y), np.abs(p.Z - z)
    m = ((a + b * 1.0) < big * .62) | ((a < big * .18) & (b < big)) | ((b < big * .18) & (a < big))
    p.paint(m & s & (p.A > 4), colour, True)


def chain(m, name, z0, z1, pivot, parent, inset=0.0):
    p = m.part(name, (-24, -22, z0 - 2), (24, 26, z1 + 2), pivot, parent)
    cap = lambda z: (p.Z > z0) & (p.Z < z1)
    p.put((hull(p, -inset) < 0) & cap(0), V)
    coat(p)
    return p


def fin(m, s, nm, tip):
    lo, hi = sorted((s * 12, s * 44))
    a = m.part(nm, (lo, -20, -26), (hi, 4, 22), (17 * s, -7, -10), "Body")
    x = a.X * s
    k = (x - 14) / 28
    front, back = -20 + k * 17, -1 + k * 9
    thick = 2.6 - k * 1.1
    a.put((x > 14) & (x < 42) & (a.Z > front) & (a.Z < back) & (np.abs(a.Y + 7 + k * 3) < thick), V2)
    a.paint(a.Y < -7.5 - k * 3, L2)
    a.paint((a.Z < front + 2) & (np.floor(x / 3) % 2 == 0), SP, True)
    lo, hi = sorted((s * 38, s * 66))
    b = m.part(tip, (lo, -20, -10), (hi, 0, 30), (41 * s, -10, 1), nm)
    x = b.X * s
    k = np.clip((x - 40) / 24, 0, 1)
    front, back = -3 + k * 17, 8 + k * 11 - k * k * 4
    b.put((x > 40) & (x < 63) & (b.Z > front) & (b.Z < back) & (np.abs(b.Y + 10 + k * 2) < 1.4), V2)
    b.paint(b.Y < -10.4 - k * 2, L2)
    b.paint(x > 57, Y)
    b.paint((b.Z < front + 2) & (np.floor(x / 3) % 2 == 0) & (x < 57), SP, True)


def whale():
    m = Model("GiantWhale", 1.0)
    b = chain(m, "Body", -26, 22, (0, 0, 0), None)
    star(b, 4, -4, 9)
    star(b, 9, 12, 4, SP)
    h = m.part("Head", (-24, -14, -76), (24, 34, -18), (0, 2, -24), "Body")
    lip = -4 + np.clip((-h.Z - 22) / 46, 0, 1) * 3
    h.put((hull(h, .6) < 0) & (h.Z > -71) & (h.Z < -20) & (h.Y > lip), V)
    coat(h)
    h.v[(h.Y < lip + 1) & (h.v > 0)] = vox.pack(D)
    h.put((hull(h, -1.4) < 0) & (hull(h, -3.4) > 0) & (h.Z > -66) & (h.Z < -30) & (h.Y > lip - 6) & (h.Y <= lip + 1), L)
    h.paint((h.Y <= lip) & (np.floor(h.Z) % 3 == 0), L2)
    for z in range(-64, -30, 6):
        t = (z + 64) / 34
        yy = girth(np.array(float(z)))
        h.put(rb2(h, 3 + t * 3, 5 + t * 3, yy[2] + yy[1] - 4, yy[2] + yy[1] + 1, z, z + 2), SP)
    h.put(rb(h, -4, 4, 16, 21, -38, -28, 1), V2)
    h.put(rb(h, -1.5, 1.5, 20, 22, -35, -31), D)
    star(h, 11, -34, 4.5)
    j = m.part("Jaw", (-26, -26, -78), (26, 4, -16), (0, -4, -24), "Head")
    lip = -4 + np.clip((-j.Z - 22) / 46, 0, 1) * 3
    bowl = (hull(j, 1.4) < 0) & (j.Z > -73) & (j.Z < -20) & (j.Y <= lip)
    j.put(bowl, V)
    coat(j)
    j.skin(j.Y > lip - 2.2, V2)
    j.skin(j.Y < lip - 2.2, L)
    j.skin((j.Y < lip - 2.2) & (np.floor(j.A) % 4 == 3), L2)
    j.cut((hull(j, -2.2) < 0) & (j.Y > -13) & (j.Z > -68))
    inner = (hull(j, -2.2) < .12) & (j.Y > -14.5) & (j.Z > -69) & (hull(j, -1.4) < 0)
    j.paint(inner & (j.Y < lip - .8), "3a1f6e")
    j.put(rb(j, -8, 8, -12.6, -9, -50, -24, 1.5) & (hull(j, -2) < 0), TONGUE)
    for s in (1, -1):
        e = "EyeR" if s > 0 else "EyeL"
        lo, hi = sorted((s * 12, s * 25))
        for tag in ("", "Shut"):
            p = m.part(e + tag, (lo, -8, -54), (hi, 12, -34), (17 * s, 3, -44), "Head")
            x = p.X * s
            face = 18.6
            p.put(rb(p, *sorted((s * 13, s * face)), -2.5, 8.5, -50, -38, 1.6), V2)
            if tag:
                p.put(rb(p, *sorted((s * 14, s * (face + 1))), 1, 2.4, -49, -39), D)
            else:
                at = lambda x, *r: p.put(rb(p, *sorted((s * 14, s * x)), *r), at.c, True)
                for x, c, r in ((1, D, (-2, 8, -49, -39)), (1.6, "4f7dff", (-1, 3, -48, -40)), (2.2, SP, (-1, 1, -47, -41)), (2.6, D, (1, 6, -46, -42)), (3.2, "ffffff", (4, 7, -48, -45)), (3.2, "ffffff", (0, 2, -43, -41))):
                    at.c = c
                    at(face + x, *r)
        fin(m, s, "FinR" if s > 0 else "FinL", "TipR" if s > 0 else "TipL")
    w = chain(m, "Waist", 17, 50, (0, 0, 20), "Body", .7)
    for k in range(8):
        w.put(rb(w, -1.5, 1.5, 12, 19 + k, 30 + k, 32 + k), V3)
    w.put(rb(w, -1.5, 1.5, 24, 28, 38, 41), Y)
    star(w, 4, 34, 5)
    a = chain(m, "TailA", 45, 76, (0, 2, 48), "Waist", 1.2)
    star(a, 4, 60, 3.4, SP)
    chain(m, "TailB", 71, 100, (0, 3, 74), "TailA", 1.7)
    f = m.part("Fluke", (-40, -4, 90), (40, 12, 132), (0, 4, 96), "TailB")
    x = f.A
    front = 95 + (x / 34) ** 1.35 * 24
    back = 112 + 8 * np.sin(np.clip(x / 34, 0, 1) * math.pi * .62) + np.minimum(x * .5, 5) - 5
    f.put((x < 35) & (f.Z > front) & (f.Z < back + 4) & (np.abs(f.Y - 4) < 2.6 - x / 26), V2)
    f.put(rb(f, -3, 3, 1.6, 6.4, 93, 108, 1), V2)
    f.paint(f.Y < 3.4, L2)
    f.paint(x > 28, Y)
    f.paint((f.Z > back + 2) & (x < 28), SP, True)
    for p in m.parts.values():
        s = p.v > 0
        up = np.zeros_like(s)
        up[:, :-1] = s[:, 1:]
        dn = np.zeros_like(s)
        dn[:, 1:] = s[:, :-1]
        k = np.ones(p.v.shape)
        k[s & ~up] = 1.07
        k[s & ~dn] = .88
        p.tint(s & ~p.flat, k)
    m.shift = {}
    return m


def groups():
    m = whale()
    base = m.mesh()
    rig = m.rig(base)
    out = list(base)
    eye = lambda n: n.startswith("Eye")
    for tag, f in build.VARIANTS.items():
        out += [dict(g, name=f"{g['name']}_{tag}", C=f(g["C"], g["P"], g["name"])) for g in base if not eye(g["name"])]
    plain = m.parts
    for tag, paint in skins.PAINT.items():
        m.parts = {k: paint(p, .52) for k, p in plain.items() if not eye(k)}
        out += [dict(g, name=f"{g['name']}_{tag}") for g in m.mesh()]
    return out, rig


if __name__ == "__main__":
    import os
    os.makedirs(build.TMP, exist_ok=True)
    out, rig = groups()
    vox.write_glb(f"{build.TMP}/A_GiantWhale.glb", out)
    build.write_rigs("GiantRigs", {"StarWhale": rig})
    print({k: v["tris"] for k, v in rig["parts"].items()}, max(len(g["I"]) // 3 for g in out), sum(len(g["I"]) // 3 for g in out))
