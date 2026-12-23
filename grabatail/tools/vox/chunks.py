"""Road pieces: 200 studs of valley, kinds A straight, B bends right, C bends left, D hill with a bridge over water."""
import numpy as np

from terrain import CELL, Field, fbm, value_noise, voronoi
from vox import mix, mul, pack

LEN = 200
BEND = 32
HILL = 12
WIDE = 8
RIVER = (68, 132)


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def centre(kind, d):
    if kind == "B":
        return BEND * smooth(d / LEN)
    if kind == "C":
        return -BEND * smooth(d / LEN)
    return np.zeros_like(np.asarray(d, float))


def rise(kind, d):
    if kind == "D":
        return HILL * np.sin(np.pi * np.clip(d / LEN, 0, 1)) ** 2
    return np.zeros_like(np.asarray(d, float))


def tones(cols, seed, bx=2, by=3):
    cs = [pack(c) for c in cols]

    def f(i, k, ys, hi):
        v = np.sin(((i // bx) * 3.1 + (k // bx) * 7.7) * 12.9898 + (ys // by) * 78.233 + seed) * 43758.5453
        v = v - np.floor(v)
        return np.array(cs, np.int64)[np.minimum((v * len(cs)).astype(int), len(cs) - 1)]
    return f


def strata(cols, band=4, wob=3):
    cs = np.array([pack(c) for c in cols], np.int64)

    def f(i, k, ys, hi):
        o = int(np.floor(np.sin(i * .21) * wob + np.cos(k * .17) * wob))
        return cs[((ys + o) // band) % len(cs)]
    return f


BIOMES = dict(
    Meadow=dict(ground=("77d653", "6bcb49", "86df5e"), road=("ecca8f", "e2bd7e", "cfa25f"), dirt=("a8744a", "996742", "b58354"), rock=("a4afc0", "94a0b3", "b8c2d0", "8793a7"),
                water="2fc6d8", shore="f2dca4", cap=("6bcb49", "5fbd40"), spots=("ffe05a", "ffffff", "ff8fc0"), lip=1),
    Savanna=dict(ground=("f0c25c", "e8b54e", "f6cd6e"), road=("d9925a", "cf864e", "b56f3d"), dirt=("bf6d3a", "ad5f31", "cc7b45"), rock=("d0693c", "bd5a31", "de7d4a", "e89a5e"),
                 water="3cc4c4", shore="f8dc98", cap=("f0c25c", "e8b54e"), spots=("d99a35", "c9882c", "fbe08e"), lip=1, strata=True),
    Jungle=dict(ground=("3fb457", "36a54d", "4cc263"), road=("b0885a", "a37c4f", "8a653e"), dirt=("7d5a3c", "6f4f35", "8a6545"), rock=("7f9186", "72847a", "8fa195", "64766d"),
                water="1fae9c", shore="c9b27a", cap=("36a54d", "2d9443"), spots=("ff5f8a", "ffd23c", "2d9443"), lip=2),
    Snow=dict(ground=("f6fbff", "e8f1fb", "ffffff"), road=("bfd9ef", "b1cde7", "98b9da"), dirt=("a9c4e2", "9ab7d8", "b8d1ea"), rock=("8fbce6", "7eaedd", "a9cff0", "c4e2f9"),
              water="6fd6f2", shore="dff2ff", cap=("ffffff", "f0f7ff"), spots=("d5e6f6", "ffffff", "c4dbf1"), lip=2),
    Dino=dict(ground=("6a5a80", "5f5075", "77678e"), road=("b79a94", "a98c87", "8d716f"), dirt=("4c3d5c", "433552", "554567"), rock=("4d4263", "433857", "5a4e72", "392f4b"),
              water="ff7a1a", shore="3a2f44", cap=("3fae8c", "35997b"), spots=("48c79f", "ffb03a", "8b7aa6"), lip=1, lava=True),
    Moon=dict(ground=("c9cede", "bcc2d4", "d6dae7"), road=("9ea6c0", "9299b5", "7d85a3"), dirt=("8b92ab", "7f86a0", "979eb6"), rock=("a7aec4", "98a0b8", "b8bed1", "868ea8"),
              water="8a5cff", shore="b8bdd0", cap=("d6dae7", "c9cede"), spots=("aeb5ca", "e4e7f0", "aeb5ca"), lip=1),
)


def canon(a):
    """height of the valley side by distance from the road centre, the same at every joint of every biome"""
    a = a - WIDE
    return np.select([a < 25, a < 33, a < 41, a < 49, a < 57, a < 67, a < 79], [0, 1, 2, 4, 7, 16, 26], 34).astype(float)


def chunk(biome, kind, seed):
    s = BIOMES[biome]
    lo = -96 + (-BEND if kind == "C" else 0)
    hi = 96 + (BEND if kind == "B" else 0)
    f = Field(lo, hi, -LEN, 0)
    X, D = f.X.astype(float), -f.Z.astype(float)
    A0 = np.abs(X - centre(kind, D)) - WIDE
    big = A0 > 30
    huge = A0 > 60
    X = np.where(huge, np.floor(X / 8) * 8 + 4, np.where(big, np.floor(X / 4) * 4 + 2, X))
    D = np.where(huge, np.floor(D / 8) * 8 + 4, np.where(big, np.floor(D / 4) * 4 + 2, D))
    R = X - centre(kind, D)
    A = np.where(A0 < 26, A0, np.maximum(np.abs(R) - WIDE, 26))
    S = np.where(R > 0, 1, -1)
    w = smooth((np.minimum(D, LEN - D) - 4) / 26)
    n1 = fbm(X, D, 46, seed + 1)
    n2 = fbm(X, D, 22, seed + 5)
    cell, edge = voronoi(X, D, 17 if biome not in ("Dino", "Snow") else 12, seed)
    cell2, _ = voronoi(X, D, 9, seed + 3)
    wide = A + (n1 - .5) * 26 * w
    ramp = np.interp(wide, [22, 30, 44, 58, 66, 74, 92, 130], [0, 1.2, 4, 7, 17, 27, 38, 46])
    if s.get("strata"):
        t = np.interp(wide, [22, 34, 50, 60, 61, 72, 73, 86, 87, 130], [0, 1.5, 4, 6, 18, 18, 31, 31, 42, 46])
        custom = t + np.where(wide > 60, np.floor(cell * 3) * 2, 0)
    elif biome == "Moon":
        custom = np.interp(wide, [22, 40, 60, 90, 130], [0, 2, 6, 24, 34]) + cell * 5 * (wide > 50)
        for q in range(5):
            cx = (12 + q * 41 + seed * 7) % LEN
            sx = 1 if (q + seed) % 2 else -1
            px = centre(kind, np.array(cx, float)) + sx * (54 + (q * 17) % 22)
            r = np.sqrt((X - px) ** 2 + (D - cx) ** 2)
            rr = 9 + (q * 5) % 7
            custom = custom + np.where(r < rr, -4, np.where(r < rr + 4, 3, 0)) * (A > 26)
    else:
        amp = dict(Meadow=13, Jungle=15, Snow=18, Dino=20).get(biome, 12)
        custom = ramp + np.where(wide > 58, (cell - .35) * amp + (cell2 - .5) * 3, (n2 - .4) * 2 * np.clip((wide - 24) / 14, 0, 1))
    h = canon(A + WIDE) * (1 - w) + custom * w
    h = np.where(A < 24, 0, np.maximum(h, 0))
    water = None
    road = A < 21
    up = rise(kind, D)
    ease = np.clip(1 - (A - 24) / 40, 0, 1)
    h = h + up * np.where(A < 24, 1, ease)
    pond = np.zeros(X.shape, bool)
    if kind == "A":
        cx, cd = -64 if seed % 2 else 64, 104
        r = np.sqrt(((X - cx) / 22) ** 2 + ((D - cd) / 44) ** 2) + (n2 - .5) * .5
        side = S == np.sign(cx)
        pond = side & (r < 1) & (A > 27)
        bank = side & (r >= 1) & (r < 1.28) & (A > 26)
        h = np.where(bank & (h < 14), np.minimum(h, 1), h)
        h = np.where(pond, -4, h)
        water = dict(x=cx, d=cd, sx=74, sd=110, y=-1.4)
    if kind == "D":
        mid = (RIVER[0] + RIVER[1]) / 2
        bend = 10 * np.sin(X / 34 + seed)
        half = 17 + (n2 - .5) * 6 + np.clip((A - 30) / 30, 0, 1) * 3
        off = np.abs(D - mid - bend * np.clip((A - 22) / 30, 0, 1))
        pond = off < half
        bank = (off >= half) & (off < half + 5) & (A > 24)
        h = np.where(bank & (h < 12), np.minimum(h, 1 + up * .4), h)
        h = np.where(pond, -5, h)
        water = dict(x=0, d=mid, sx=192, sd=78, y=-1.4)
    H = np.where(h > 13, np.round(h / 3) * 3, np.round(h)).astype(int)
    H = np.where((A > 84 + 8) & (H < 30), 30, H)
    f.H = np.where(A < 24, np.where(pond, H, np.round(up).astype(int)), H)
    g = [pack(c) for c in s["ground"]]
    n3 = fbm(X, D, 26, seed + 9, 2)
    T = np.where(n3 < .42, g[1], np.where(n3 > .62, g[2], g[0]))
    # flower specks and stones
    rnd = np.sin(f.X * 91.7 - f.Z * 47.3 + seed) * 43758.5453
    rnd = rnd - np.floor(rnd)
    field_ = (A > 26) & (f.H < 14) & (n2 > .5)
    for q, c in enumerate(s["spots"]):
        T = np.where(field_ & (rnd > .975 - q * .01) & (rnd <= .985 - q * .01), pack(c), T)
    rock_ = f.H > 13
    f.side = np.where(rock_, 1, 0)
    cap = [pack(c) for c in s["cap"]]
    T = np.where(rock_, np.where(cell2 > .5, cap[0], cap[1]), T)
    r0, r1, re = [pack(c) for c in s["road"]]
    wob = np.round(np.sin(D * .23 + seed) + np.sin(D * .11 + X * 0)) * .9
    rd = A < 20 + wob
    T = np.where(A < 24, np.where((A < 22 + wob) & (A >= 20 + wob), re, T), T)
    T = np.where(rd, np.where(n3 > .56, r1, r0), T)
    for lane in (-1, 1):
        rut = np.abs(R - lane * 10 - np.sin(D * .05) * 1.2) < 1
        T = np.where(rd & rut & (np.floor(D / 6) % 5 != 0), r1, T)
    shore = pack(s["shore"])
    if kind in "AD":
        T = np.where(bank & (f.H < 12) & (A > 24), shore, T)
        T = np.where(pond, pack(mul(s["water"], .72)), T)
    f.top = T
    f.lip = np.full(H.shape, s["lip"])
    rock = strata(s["rock"], 5, 2) if s.get("strata") else tones(s["rock"], seed, 4, 6)
    mesh = f.mesh("Ground", [tones(s["dirt"], seed + 2, 4, 2), rock], rim=(1, 1, 1, 1))
    return f, mesh, water


if __name__ == "__main__":
    import json, os, sys, time
    import vox
    from sheet import TMP, cf, shoot
    t = time.time()
    scenes = []
    os.makedirs(TMP + "/glb", exist_ok=True)
    for b in sys.argv[2:] or BIOMES:
        z = 0
        x = 0
        items, parts = [], []
        for i, k in enumerate("ABDC"):
            f, m, wat = chunk(b, k, i + 3)
            p = f"{TMP}/glb/T_{b}_{k}.glb"
            vox.write_glb(p, [m])
            if i == 0 or 1:
                print(b, k, len(m["I"]) // 3, os.path.getsize(p) // 1024)
            items.append(dict(glb=p, cf=cf(x, 0, z)))
            if wat:
                c = [int(BIOMES[b]["water"][q:q + 2], 16) / 255 for q in (0, 2, 4)]
                parts.append(dict(t="box", s=[wat["sx"], 1, wat["sd"]], c=[x + wat["x"], wat["y"], z - wat["d"], 1, 0, 0, 0, 1, 0, 0, 0, 1], k=c, a=.25, sh=False))
            x += float(centre(k, np.array(200.0)))
            z -= LEN
        scenes.append(dict(name="t_" + b, w=1100, h=620, items=items, parts=parts, cam=dict(p=[0, 22, 26], t=[4, 2, -70], fov=62), shadow=160, focus=[0, 0, -90], fog=[250, 900]))
    shoot(scenes, TMP)
    from PIL import Image
    S = Image.new("RGB", (2200, 620 * ((len(scenes) + 1) // 2)))
    for i, s in enumerate(scenes):
        S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % 2 * 1100, i // 2 * 620))
    S.save(sys.argv[1])
    print("t", round(time.time() - t, 1))
