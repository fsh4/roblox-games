# Oasis set pieces for the journey map, LihFolk brick pipeline (bld.Grid, R=6 -> 0.42-stud bricks, one stud tile per
# 2x2 bricks, ~0.83 studs, close to the stud ground). Each prop is one GLB standing on y=0, x/z centred, front = -z.
#   Well         the Well Oasis centrepiece: sandstone ring, zellige band, posts, winch, bucket, tiled gable roof, jars
#   Fountain     the Market Oasis centrepiece: tiled basin (its water is a Roblox part), two bowls, brass onion finial
#   Stall_Spice / Stall_Pots / Stall_Cloth / Stall_Fruit   market stalls: plank counter, striped awning with a
#                scalloped valance, back shelf, goods of their own on the counter and the ground
# Run (Blender as a Python module): python oasis_props.py -- render [Name ...]   -> out_<Name>/<Name>_rig.glb
import os, sys, json
import numpy as np

sys.path.insert(0, os.environ.get('LIHFOLK_SCRIPTS', ''))
from bld import Grid, hx

OUT = os.environ.get('OUT', os.path.dirname(os.path.abspath(__file__)))
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
ONLY = [a for a in ARGS if a != 'render']

SAND, SANDL, SANDD, SANDDD = hx('d9a96a'), hx('ecc996'), hx('b8844e'), hx('8e6038')
TEAL, TEALD, COBALT, CREAM = hx('22a6b0'), hx('17707a'), hx('345eb4'), hx('f2ead6')
TERRA, TERRAD, TERRAL = hx('c8553a'), hx('8e3524'), hx('dc7a52')
WOOD, WOODD, WOODL = hx('8a5a36'), hx('5c3a24'), hx('b08050')
IRON, ROPE, BRASS, BRASSD = hx('45454c'), hx('d2ae6c'), hx('d29e3e'), hx('8a5c20')
WATER, WATERL = hx('2a6f9e'), hx('4aa3d0')
MADDER, SAFF, PLUM, PALM = hx('b6382c'), hx('e6a42a'), hx('7c3c8c'), hx('4f9a3c')
BURLAP, BURLAPD = hx('c8a878'), hx('9c7c50')


def octo(X, Z):
    ax, az = np.abs(X), np.abs(Z)
    return np.maximum(np.maximum(ax, az), (ax + az) / 1.4142)


def noise(*a):
    v = np.sin(a[0] * 12.9898 + a[1] * 78.233 + (a[2] if len(a) > 2 else 0) * 37.719) * 43758.5453
    return v - np.floor(v)


def pick(cond, a, b):
    return np.where(np.asarray(cond)[..., None], a, b)


def toned(base, k):
    return base[None, :] * k[..., None]


def stone_ring(X, Y, Z, y0, row_h, blocks, tones=(SAND, SANDL, SANDD)):
    """running-bond stone courses round a ring: one tone per block, darker mortar seams"""
    ang = (np.arctan2(Z, X) + np.pi) / (2 * np.pi)
    row = np.floor((Y - y0) / row_h)
    u = ang * blocks + (row % 2) * .5
    blk = np.floor(u)
    t = noise(blk, row)
    c = pick(t < .4, tones[0], pick(t < .75, tones[1], tones[2]))
    seam = ((u - blk) < .06) | (((Y - y0) % row_h) < 1)
    return c * np.where(seam, .74, 1.0)[..., None]


def wood_grain(X, Y, Z, base, along='y'):
    a = {'x': X, 'y': Y, 'z': Z}[along]
    k = .92 + .1 * noise(np.floor(X / 2), np.floor(Z / 2), np.floor(a / 5))
    return toned(base, k)


def zellige(i, j):
    """a small repeating tile star: cobalt centre, teal ring, cream ground"""
    a, b = i % 6, j % 6
    d = np.abs(a - 2.5) + np.abs(b - 2.5)
    return pick(d < 1.6, COBALT, pick(d < 3.1, TEAL, CREAM))


# --------------------------------------------------------------------------------------------------------- WELL
def well(g):
    def plinth(X, Y, Z): return (Y < 2) & (octo(X, Z) < 18)
    g.fshape(plinth, lambda X, Y, Z: stone_ring(X, Y, Z, 0, 2, 20, (SANDD, SAND, SANDD)) * .92)
    g.fshape(lambda X, Y, Z: (Y >= 2) & (Y < 3) & (octo(X, Z) < 16.5), lambda X, Y, Z: toned(SANDL, .96 + .06 * noise(np.floor(X / 3), np.floor(Z / 3))))
    def wall(X, Y, Z):
        o = octo(X, Z)
        return (Y >= 3) & (Y < 13) & (o >= 10.5) & (o < 14)
    def wall_col(X, Y, Z):
        c = stone_ring(X, Y, Z, 3, 2.5, 22)
        o = octo(X, Z)
        band = (Y >= 7.5) & (Y < 10.5) & (o >= 13)
        ang = (np.arctan2(Z, X) + np.pi) / (2 * np.pi)
        tile = zellige(np.floor(ang * 84), np.floor(Y - 7.5) + 1)
        edge = band & ((Y < 8) | (Y >= 10))
        return pick(band, pick(edge, TEALD, tile), c)
    g.fshape(wall, wall_col)
    def cap(X, Y, Z):
        o = octo(X, Z)
        return (Y >= 13) & (Y < 15) & (o >= 10) & (o < 15)
    g.fshape(cap, lambda X, Y, Z: pick(Y < 14, SANDL * .9, SANDL))
    g.fshape(lambda X, Y, Z: (Y >= 3) & (Y < 10) & (octo(X, Z) < 10.5),
             lambda X, Y, Z: pick(Y >= 9, pick(noise(np.floor(X / 2), np.floor(Z / 2)) > .7, WATERL, WATER * 1.15), WATER * .8))
    for sx in (-1, 1):
        x0 = 11 if sx > 0 else -14
        g.fshape(lambda X, Y, Z, x0=x0: (X >= x0 - 1) & (X < x0 + 4) & (np.abs(Z) < 2.5) & (Y >= 15) & (Y < 17), SANDD)
        g.fshape(lambda X, Y, Z, x0=x0: (X >= x0) & (X < x0 + 3) & (np.abs(Z) < 1.5) & (Y >= 17) & (Y < 37),
                 lambda X, Y, Z: wood_grain(X, Y, Z, WOODD))
        g.fshape(lambda X, Y, Z, x0=x0: (X >= x0 - .5) & (X < x0 + 3.5) & (np.abs(Z) < 2) & (Y >= 33) & (Y < 34), IRON)
    def beam(X, Y, Z): return (np.abs(X) < 15) & ((Y - 30) ** 2 + Z ** 2 < 1.7 ** 2)
    g.fshape(beam, lambda X, Y, Z: pick(np.abs(np.abs(X) - 7) < .6, IRON, WOOD))
    g.fshape(lambda X, Y, Z: (np.abs(X) < 3) & ((Y - 30) ** 2 + Z ** 2 < 2.5 ** 2),
             lambda X, Y, Z: pick(np.floor(X) % 2 == 0, ROPE, ROPE * .82))
    g.fshape(lambda X, Y, Z: (np.abs(X) < .6) & (np.abs(Z) < .6) & (Y >= 19.5) & (Y < 28), ROPE * .9)
    def bucket(X, Y, Z):
        r = 2.4 + (Y - 15) * .12
        return (Y >= 15) & (Y < 19.5) & (X * X + Z * Z < r * r)
    g.fshape(bucket, lambda X, Y, Z: pick((np.abs(Y - 15.5) < .5) | (np.abs(Y - 18.5) < .5), IRON, wood_grain(X, Y, Z, WOODL)))
    g.fshape(lambda X, Y, Z: (Y >= 19.5) & (Y < 21) & (np.abs(Z) < .5) & (np.abs(np.sqrt(X * X + (Y - 19.5) ** 2) - 2.6) < .6), IRON)
    g.fshape(lambda X, Y, Z: (X >= 15) & (X < 16.5) & (np.abs(Z) < .8) & (Y >= 25) & (Y < 31), IRON)
    g.fshape(lambda X, Y, Z: (X >= 16) & (X < 17.5) & (Z > -3.5) & (Z < .8) & (Y >= 25) & (Y < 26.5), WOODD)
    # gable roof, ridge along x: shingle rows step down from the ridge, staggered tabs, dark ridge cap, gable boards
    def ysurf(Z): return 44.5 - np.abs(Z) * (9.5 / 18)
    def roof(X, Y, Z):
        ys = ysurf(Z)
        return (np.abs(X) < 17.5) & (np.abs(Z) < 18) & (Y >= ys - 2.5) & (Y < ys)
    def roof_col(X, Y, Z):
        row = np.floor((18 - np.abs(Z)) / 3)
        within = (18 - np.abs(Z)) - row * 3
        tab = np.floor((X + 17.5 + (row % 2) * 2) / 4)
        t = noise(tab, row)
        c = pick(t < .3, TERRAD * 1.2, pick(t < .8, TERRA, TERRAL))
        return c * np.where(within < 1, .72, 1.0)[..., None] * np.where(((X + 17.5 + (row % 2) * 2) % 4) < .7, .85, 1.0)[..., None]
    g.fshape(roof, roof_col)
    g.fshape(lambda X, Y, Z: (np.abs(X) < 18) & (np.abs(Z) < 2) & (Y >= 43) & (Y < 46), lambda X, Y, Z: pick(np.floor(X / 3) % 2 == 0, TERRAD, TERRAD * 1.15))
    g.fshape(lambda X, Y, Z: (np.abs(np.abs(X) - 16.5) < .5) & (np.abs(Z) < 18) & (Y >= 36) & (Y < ysurf(Z) - 2.5),
             lambda X, Y, Z: pick(np.floor(Z / 2) % 2 == 0, WOOD, WOOD * .85))
    g.fshape(lambda X, Y, Z: (np.abs(np.abs(X) - 16.5) < .8) & (np.abs(Z) < 18) & (Y >= 35) & (Y < 36.2), WOODD)
    g.fshape(lambda X, Y, Z: (np.abs(X) < 1.3) & (np.abs(Z) < 1.3) & (Y >= 46) & (Y < 47.5), BRASS)
    # two clay jars at the foot
    for jx, jz, s, band in ((-17.5, -15, 1.5, TEAL), (-22.5, -9.5, 1.15, COBALT)):
        def jar(X, Y, Z, jx=jx, jz=jz, s=s):
            y = Y / s
            r = np.where(y < 6, 1.2 + 1.5 * np.sin(np.clip(y, 0, 6) / 6 * np.pi * .9 + .15), np.where(y < 7.2, 1.0, 1.5)) * s
            return (Y >= 0) & (y < 7.8) & ((X - jx) ** 2 + (Z - jz) ** 2 < r * r)
        g.fshape(jar, lambda X, Y, Z, s=s, band=band: pick(np.abs(Y / s - 3.6) < .6, band, pick(Y / s >= 7.5, TERRAL, TERRA)))


# ----------------------------------------------------------------------------------------------------- FOUNTAIN
def fountain(g):
    g.fshape(lambda X, Y, Z: (Y < 1) & (octo(X, Z) < 33.5), lambda X, Y, Z: stone_ring(X, Y, Z, 0, 1, 40, (SANDD, SAND, SANDD)) * .9)
    g.fshape(lambda X, Y, Z: (Y >= 1) & (Y < 2) & (octo(X, Z) < 27),
             lambda X, Y, Z: pick((np.floor(X) % 5 == 0) | (np.floor(Z) % 5 == 0), CREAM * .9, TEAL * .95))
    def wall(X, Y, Z):
        o = octo(X, Z)
        return (Y >= 1) & (Y < 7) & (o >= 27) & (o < 30)
    def wall_col(X, Y, Z):
        o = octo(X, Z)
        c = stone_ring(X, Y, Z, 1, 2, 48)
        band = (o >= 29) & (Y >= 2.5) & (Y < 5.5)
        ang = (np.arctan2(Z, X) + np.pi) / (2 * np.pi)
        return pick(band, pick((Y < 3) | (Y >= 5), TEALD, zellige(np.floor(ang * 180), np.floor(Y - 2.5) + 1)), c)
    g.fshape(wall, wall_col)
    g.fshape(lambda X, Y, Z: (Y >= 7) & (Y < 8.5) & (octo(X, Z) >= 26.5) & (octo(X, Z) < 31.5),
             lambda X, Y, Z: pick(Y < 7.5, SANDL * .88, SANDL))
    g.fshape(lambda X, Y, Z: (Y >= 2) & (Y < 4) & (octo(X, Z) < 8.5), lambda X, Y, Z: stone_ring(X, Y, Z, 2, 2, 12))
    def ped(X, Y, Z): return (Y >= 4) & (Y < 13) & (octo(X, Z) < 5.5)
    def ped_col(X, Y, Z):
        ang = (np.arctan2(Z, X) + np.pi) / (2 * np.pi)
        corner = np.abs(np.abs(X) - np.abs(Z)) < 1.2
        return pick(corner, SANDL, zellige(np.floor(ang * 36), np.floor(Y)))
    g.fshape(ped, ped_col)
    def bowl(y0, y1, r0, r1, rim):
        def fn(X, Y, Z):
            t = (Y - y0) / (y1 - y0)
            r = r0 + (r1 - r0) * np.sqrt(np.clip(t, 0, 1))
            d = np.sqrt(X * X + Z * Z)
            return (Y >= y0) & (Y < y1 + 1) & (d < np.where(Y >= y1, r1 + .8, r)) & ~((Y >= y1 - 1.5) & (d < r1 - rim))
        return fn
    g.fshape(bowl(13, 16, 6, 13, 1.6), lambda X, Y, Z: pick(Y >= 16, SANDL, pick(np.floor((np.arctan2(Z, X) + np.pi) * 8) % 2 == 0, SAND, SANDD)))
    g.fshape(lambda X, Y, Z: (Y >= 14.5) & (Y < 15.5) & (X * X + Z * Z < 11.4 ** 2),
             lambda X, Y, Z: pick(noise(np.floor(X / 2), np.floor(Z / 2)) > .7, WATERL, WATER * 1.15))
    g.fshape(lambda X, Y, Z: (Y >= 17) & (Y < 23) & (octo(X, Z) < 2.8),
             lambda X, Y, Z: pick(np.abs(Y - 20) < 1, TEAL, SANDL))
    g.fshape(bowl(23, 25, 2.5, 6, 1.2), lambda X, Y, Z: pick(Y >= 25, SANDL, SAND))
    g.fshape(lambda X, Y, Z: (Y >= 24) & (Y < 24.8) & (X * X + Z * Z < 4.6 ** 2), WATERL)
    def onion(X, Y, Z):
        t = (Y - 26) / 6
        r = np.where(t < .75, .9 + 2.2 * np.sin(np.clip(t / .75, 0, 1) * np.pi * .85), 1.2 * (1 - (t - .75) / .25))
        return (Y >= 26) & (Y < 32) & (X * X + Z * Z < r * r)
    g.fshape(lambda X, Y, Z: (Y >= 25) & (Y < 26) & (X * X + Z * Z < 1.6 ** 2), BRASSD)
    g.fshape(onion, lambda X, Y, Z: pick(np.floor(Y) % 3 == 0, BRASSD * 1.2, BRASS))


# ------------------------------------------------------------------------------------------------------ STALLS
def stall(g, colA, colB, goods):
    for x0 in (-12, 10):
        for z0, top in ((-8, 18), (6, 21.5)):
            g.fshape(lambda X, Y, Z, x0=x0, z0=z0, top=top: (X >= x0) & (X < x0 + 2) & (Z >= z0) & (Z < z0 + 2) & (Y < top),
                     lambda X, Y, Z: wood_grain(X, Y, Z, WOODD))
    def counter(X, Y, Z): return (np.abs(X) < 10.5) & (Z >= -7.5) & (Z < -2) & (Y < 7)
    g.fshape(counter, lambda X, Y, Z: pick(np.floor(X + 10.5) % 3 == 0, WOODD, wood_grain(X, Y, Z, WOOD)))
    g.fshape(lambda X, Y, Z: (np.abs(X) < 12) & (Z >= -8.5) & (Z < -1) & (Y >= 7) & (Y < 8), WOODL)
    def drape(X, Y, Z):
        u = (X + 10.5) % 4
        bottom = 3.2 + np.abs(u - 2) * .9
        return (np.abs(X) < 10.5) & (Z >= -9) & (Z < -7.5) & (Y >= bottom) & (Y < 7)
    g.fshape(drape, lambda X, Y, Z: pick(np.abs(Y - 5.6) < .5, colB, colA))
    def shelf(X, Y, Z):
        frame = ((np.abs(np.abs(X) - 10) < 1) & (Y < 12)) | ((Y >= 0) & (Y < 1)) | (np.abs(Y - 5.5) < .5) | (np.abs(Y - 11) < .5)
        return (np.abs(X) < 11) & (Z >= 3) & (Z < 6.5) & (Y < 12) & frame
    g.fshape(shelf, lambda X, Y, Z: wood_grain(X, Y, Z, WOODD, 'x'))
    g.fshape(lambda X, Y, Z: (np.abs(X) < 11) & (Z >= 6) & (Z < 6.5) & (Y < 12), WOODD * .8)
    def ysurf(Z): return 21.8 + (Z - 8) * (5 / 19)
    def awning(X, Y, Z):
        ys = ysurf(Z)
        return (np.abs(X) < 13.5) & (Z >= -11) & (Z < 8.5) & (Y >= ys - 1.2) & (Y < ys + .3)
    def stripes(X):
        return np.floor((X + 13.5) / 4.5) % 2 == 0
    g.fshape(awning, lambda X, Y, Z: pick(stripes(X), colA, colB) * (.88 + .12 * np.clip((Z + 11) / 19, 0, 1))[..., None])
    def valance(X, Y, Z):
        u = (X + 13.5) % 4.5
        bottom = 13.4 + np.abs(u - 2.25) * .9
        return (np.abs(X) < 13.5) & (Z >= -11.6) & (Z < -10.6) & (Y >= bottom) & (Y < 16.9)
    g.fshape(valance, lambda X, Y, Z: pick(stripes(X), colA, colB) * .92)
    g.fshape(lambda X, Y, Z: (np.abs(X) < 14) & (Z >= -11.8) & (Z < -10.4) & (Y >= 16.5) & (Y < 17.5), WOODD)
    GOODS[goods](g)


def heap(cx, cz, y0, r, h):
    return lambda X, Y, Z: (Y >= y0) & (np.sqrt((X - cx) ** 2 + (Z - cz) ** 2) < r * (1 - (Y - y0) / h)) & (Y < y0 + h)


def sack(g, cx, cz, s, top):
    def body(X, Y, Z):
        y = Y / s
        r = (2.2 + .9 * np.sin(np.clip(y, 0, 6) / 6 * np.pi)) * s
        return (Y >= 0) & (y < 6) & ((X - cx) ** 2 + (Z - cz) ** 2 < r * r)
    g.fshape(body, lambda X, Y, Z: pick(noise(np.floor(X), np.floor(Y), np.floor(Z)) > .8, BURLAPD, BURLAP))
    g.fshape(lambda X, Y, Z: (np.abs(Y - 6 * s) < .6) & (np.abs(np.sqrt((X - cx) ** 2 + (Z - cz) ** 2) - 2.4 * s) < .7), BURLAPD)
    if top is not None:
        g.fshape(heap(cx, cz, 5.5 * s, 2.2 * s, 2.6 * s), top)


def crate(g, x0, z0, w, d, h):
    def box(X, Y, Z): return (X >= x0) & (X < x0 + w) & (Z >= z0) & (Z < z0 + d) & (Y < h)
    def col(X, Y, Z):
        edge = ((X < x0 + 1) | (X >= x0 + w - 1)).astype(int) + ((Z < z0 + 1) | (Z >= z0 + d - 1)).astype(int) + ((Y < 1) | (Y >= h - 1)).astype(int)
        return pick(edge >= 2, WOODD, pick(np.floor(Y) % 2 == 0, WOOD, WOOD * .88))
    g.fshape(box, col)


def goods_spice(g):
    for i, (c, x) in enumerate(((MADDER, -6.5), (SAFF, 0), (hx('9a5a2c'), 6.5))):
        g.fshape(lambda X, Y, Z, x=x: (Y >= 8) & (Y < 9.2) & ((X - x) ** 2 + (Z + 4.7) ** 2 < 3.1 ** 2), WOODL * .9)
        g.fshape(heap(x, -4.7, 9.2, 2.8, 3.6), lambda X, Y, Z, c=c: toned(c, .9 + .2 * noise(np.floor(X), np.floor(Y), np.floor(Z))))
    for i, c in enumerate((MADDER, SAFF, hx('6c8a3c'))):
        x = -7 + i * 7
        g.fshape(lambda X, Y, Z, x=x: (Y >= 6) & (Y < 9.5) & ((X - x) ** 2 + (Z - 4.7) ** 2 < 1.6 ** 2), TERRA)
        g.fshape(lambda X, Y, Z, x=x: (Y >= 9.5) & (Y < 10.2) & ((X - x) ** 2 + (Z - 4.7) ** 2 < 1.1 ** 2), c)
    sack(g, -15, -5, .9, MADDER)
    sack(g, 15.5, -4, 1.0, SAFF)
    for x in (-11, 11):
        g.fshape(lambda X, Y, Z, x=x: (np.abs(X - x) < .5) & (np.abs(Z + 10.2) < .5) & (Y >= 12.5) & (Y < 16),
                 lambda X, Y, Z: pick(np.floor(Y) % 2 == 0, MADDER, MADDER * .75))


def goods_pots(g):
    for i, (band, x) in enumerate(((TEAL, -6.5), (COBALT, 0), (SAFF, 6.5))):
        def pot(X, Y, Z, x=x):
            y = Y - 8
            r = np.where(y < 5, 1.4 + 1.5 * np.sin(np.clip(y, 0, 5) / 5 * np.pi), np.where(y < 6.5, 1.2, 1.8))
            return (y >= 0) & (y < 7) & ((X - x) ** 2 + (Z + 4.7) ** 2 < r * r)
        g.fshape(pot, lambda X, Y, Z, band=band: pick(np.abs(Y - 11) < .6, band, pick(Y >= 14.5, TERRAL, TERRA)))
    for i, x in enumerate((-7, -2.5, 2.5, 7)):
        g.fshape(lambda X, Y, Z, x=x: (Y >= 6) & (Y < 9) & ((X - x) ** 2 + (Z - 4.7) ** 2 < (1.5 - (Y - 6) * .15) ** 2), (TEAL, CREAM, COBALT, TERRAL)[i])
    def amph(X, Y, Z):
        r = np.where(Y < 9, .8 + 2.6 * np.sin(np.clip(Y, 0, 9) / 9 * np.pi), np.where(Y < 11, 1.1, 1.6))
        return (Y >= 0) & (Y < 12) & ((X - 15.5) ** 2 + (Z + 4) ** 2 < r * r)
    g.fshape(amph, lambda X, Y, Z: pick(np.abs(Y - 6) < .6, TEALD, TERRA))
    crate(g, -18, -7.5, 5, 5, 5)


def goods_cloth(g):
    def bolt(x, y, z, c):
        g.fshape(lambda X, Y, Z: (np.abs(X - x) < 3.1) & ((Z - z) ** 2 + (Y - y) ** 2 < 1.7 ** 2),
                 lambda X, Y, Z: pick(np.abs(X - x) > 2.5, c * 1.25, pick(np.floor(X - x + 3) % 2 == 0, c, c * .86)))
    for i, c in enumerate((MADDER, COBALT, SAFF)):
        bolt(-6.6 + i * 6.6, 9.7, -6, c)
    for i, c in enumerate((TEAL, PLUM, MADDER)):
        bolt(-6.6 + i * 6.6, 9.7, -2.8, c)
    for i, c in enumerate((SAFF, TEAL)):
        bolt(-3.3 + i * 6.6, 12.6, -4.4, c)
    def rug(X, Y, Z): return (np.abs(X) < 8.5) & (Z >= 5.2) & (Z < 5.9) & (Y >= 1) & (Y < 18)
    def rug_col(X, Y, Z):
        bord = (np.abs(X) > 7) | (Y < 2.5) | (Y >= 16.5)
        d = np.abs(X) + np.abs(Y - 9.5) * .8
        return pick(bord, COBALT, pick(d < 3, SAFF, pick(d < 5, CREAM, MADDER)))
    g.fshape(rug, rug_col)
    g.fshape(lambda X, Y, Z: (np.abs(X) < 9.5) & (Z >= 4.8) & (Z < 6.3) & (Y >= 18) & (Y < 19), WOODD)
    sack(g, -15, -5, .9, None)
    crate(g, 13, -7, 5, 5, 4)
    g.fshape(lambda X, Y, Z: (np.abs(Z + 4.5) < 2.5) & ((X - 15.5) ** 2 + (Y - 5.6) ** 2 < 1.6 ** 2), PLUM)


def goods_fruit(g):
    fruits = ((hx('f08c34'), hx('e8b030')), (hx('c42a3a'), hx('8e1c2a')), (hx('7cb84a'), hx('5a8e34')))
    for i, (a, b) in enumerate(fruits):
        x = -6.5 + i * 6.5
        def basket(X, Y, Z, x=x):
            d = np.sqrt((X - x) ** 2 + (Z + 4.7) ** 2)
            return (Y >= 8) & (Y < 10.6) & (d < 3 + (Y - 8) * .2) & ~((Y >= 9) & (d < 2.2 + (Y - 8) * .2))
        g.fshape(basket, lambda X, Y, Z: pick((np.floor(X) + np.floor(Y) + np.floor(Z)) % 2 == 0, WOODL, WOOD))
        g.fshape(lambda X, Y, Z, x=x: (Y >= 9) & ((X - x) ** 2 + (Z + 4.7) ** 2 + ((Y - 9) * 1.4) ** 2 < 2.7 ** 2),
                 lambda X, Y, Z, a=a, b=b: pick(noise(np.floor(X / 1.5), np.floor(Y / 1.5), np.floor(Z / 1.5)) > .65, b, a))
    crate(g, -18.5, -7.5, 5.5, 5.5, 5)
    g.fshape(lambda X, Y, Z: (Y >= 5) & ((X + 15.75) ** 2 + (Z + 4.75) ** 2 + ((Y - 5) * 1.5) ** 2 < 2.6 ** 2),
             lambda X, Y, Z: pick(np.floor(X / 2) % 2 == 0, hx('5a8e34'), hx('7cb84a')))
    sack(g, 15.5, -4, 1.0, hx('f08c34'))
    for i, x in enumerate((-7, -2.3, 2.3, 7)):
        g.fshape(lambda X, Y, Z, x=x: (Y >= 6) & (Y < 8.6) & ((X - x) ** 2 + (Z - 4.7) ** 2 < 1.7 ** 2), (hx('f08c34'), hx('c42a3a'), hx('e8b030'), hx('7cb84a'))[i])


GOODS = {'spice': goods_spice, 'pots': goods_pots, 'cloth': goods_cloth, 'fruit': goods_fruit}

PROPS = {
    'Well': (lambda g: well(g), (10, 8, 10)),
    'Fountain': (lambda g: fountain(g), (12, 6, 12)),
    'Stall_Spice': (lambda g: stall(g, MADDER, CREAM, 'spice'), (7, 4, 5)),
    'Stall_Pots': (lambda g: stall(g, TEAL, CREAM, 'pots'), (7, 4, 5)),
    'Stall_Cloth': (lambda g: stall(g, SAFF, COBALT, 'cloth'), (7, 4, 5)),
    'Stall_Fruit': (lambda g: stall(g, PALM, CREAM, 'fruit'), (7, 4, 5)),
}

for name, (fn, size) in PROPS.items():
    if ONLY and name not in ONLY:
        continue
    g = Grid(*size, R=6)
    fn(g)
    g.export(name, OUT)
    # occupied bounds in Roblox model space after the importer (x mirrored, see brick_rig.rb), in studs
    R = g.R
    kind = g.kind.repeat(R, 0).repeat(R, 1).repeat(R, 2)
    N = kind.shape
    fx, fy, fz = np.meshgrid(np.arange(N[0]), np.arange(N[1]), np.arange(N[2]), indexing='ij')
    cxs, czs = N[0] // 2, N[2] // 2
    occ = np.zeros(N, bool)
    for op, s, c, k in g.fine:
        if op == 'shape':
            occ |= s(fx - cxs + .5, fy + .5, fz - czs + .5)
    S = 2.5 / R
    xs, ys, zs = np.nonzero(occ)
    lo = np.array((xs.min() - cxs, ys.min(), zs.min() - czs)) * S
    hi = np.array((xs.max() + 1 - cxs, ys.max() + 1, zs.max() + 1 - czs)) * S
    c = (lo + hi) / 2
    info = dict(name=name, centre=[round(-c[0], 3), round(c[1], 3), round(c[2], 3)], size=[round(v, 3) for v in (hi - lo)])
    json.dump(info, open(os.path.join(OUT, 'out_' + name, name + '_bounds.json'), 'w'))
    print('BOUNDS', json.dumps(info))
