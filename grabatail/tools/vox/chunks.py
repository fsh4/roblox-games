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


def tiles(cols, size=8):
    """checkered cliff, the same squares as on the grass"""
    cs = np.array([pack(c) for c in cols[:2]], np.int64)
    q = size // 2

    def f(i, k, ys, hi):
        return cs[(i // q + k // q + ys // size) % 2]
    return f


def strata(cols, band=4, wob=3):
    cs = np.array([pack(c) for c in cols], np.int64)

    def f(i, k, ys, hi):
        o = int(np.floor(np.sin(i * .21) * wob + np.cos(k * .17) * wob))
        return cs[((ys + o) // band) % len(cs)]
    return f


def covers(paper, cloth, thick=9):
    """a cliff of stacked books: cloth, pages, cloth"""
    ps, cs = np.array([pack(c) for c in paper], np.int64), np.array([pack(c) for c in cloth], np.int64)

    def f(i, k, ys, hi):
        q = ys % thick
        return np.where((q < 1) | (q > thick - 2), cs[(ys // thick) % len(cs)], ps[q % 2])
    return f


BIOMES = dict(
    Meadow=dict(ground=("3fcb1c", "38bf18", "4fd824"), road=("f3c56b", "ecba5c", "d79a43"), dirt=("2fa616", "2a9c13", "34ae1a"), rock=("a05f43", "8a4f37"),
                water="2aa8ff", shore="f7d98c", cap=("4fd824", "3fcb1c"), spots=("62e236", "58d92e", "eaffd8"), lip=2, wall="tiles"),
    Savanna=dict(ground=("f2b632", "e8a927", "fac64a"), road=("e8935a", "de864c", "bd6733"), dirt=("cf8f27", "c48522", "d99a30"), rock=("c9552a", "b54822", "d9673a", "e57d48"),
                 water="22bfc4", shore="ffdc82", cap=("ffb62e", "f7a91f"), spots=("e88f14", "d97f0c", "ffe07a"), lip=2, strata=True),
    Jungle=dict(ground=("14a83a", "109a33", "20b946"), road=("cf9354", "c28646", "9c6230"), dirt=("0d802b", "0b7526", "108a30"), rock=("6f5136", "61452d"),
                water="0fb39a", shore="d8b66a", cap=("109a33", "0c8a2c"), spots=("22c650", "1abb46", "0c8a2c"), lip=3, wall="tiles"),
    Snow=dict(ground=("cfe8ff", "c0deff", "dcf0ff"), road=("8fc1f2", "82b5ea", "6a9fdc"), dirt=("6fa8ea", "619bdf", "7db3f0"), rock=("5aa2f0", "4b93e4"),
              water="3cc8f5", shore="b8dcff", cap=("dcf0ff", "cfe8ff"), spots=("b0d4fb", "eaf6ff", "a4cbf6"), lip=3, wall="tiles"),
    Dino=dict(ground=("6a3fb8", "5f36a8", "774bc6"), road=("c98d78", "bb7f6b", "9c6454"), dirt=("44286e", "3a2160", "4e2f7c"), rock=("4a2c78", "3f2468"),
              water="ff6a10", shore="35204f", cap=("1fb584", "18a375"), spots=("7c50cc", "8558d6", "9a74e0"), lip=2, lava=True, wall="tiles"),
    City=dict(ground=("4ecb3a", "45bf32", "5cd848"), road=("6d7489", "656c81", "b9bfcd"), dirt=("35a326", "309922", "3cad2c"), rock=("c9775a", "b96849"),
              water="3aa8f0", shore="c9cedb", cap=("5cd848", "4ecb3a"), spots=("66de52", "5cd848", "eaffe0"), lip=2, wall="tiles", mark="lane"),
    Reef=dict(ground=("e9cd86", "dfc177", "f2da9a"), road=("d2a862", "c59b57", "2f8fa8"), dirt=("cbae66", "c0a35e", "d5b971"), rock=("2f86a6", "287896"),
              water="1267d8", shore="fbeabb", cap=("ffa0b4", "ff8aa4"), spots=("f7e6b6", "fff3d2", "f7e6b6"), lip=2, wall="tiles", mark="sand"),
    Toy=dict(ground=("f5b647", "ecaa3a", "fcc65f"), road=("4f9de0", "4490d6", "f3ead8"), dirt=("dc9a31", "d1902a", "e4a53d"), rock=("ff8fb8", "4fb6f0"),
             water="ff6fb0", shore="fff2d8", cap=("6fd85a", "60cb4a"), spots=("ffd273", "ffd98a", "ffd273"), lip=2, wall="tiles", mark="mat"),
    Myth=dict(ground=("e3903c", "d98430", "eda04e"), road=("cdb48e", "bfa57f", "b83426"), dirt=("bd7029", "b26724", "c77a31"), rock=("8f4a3c", "7f3f33"),
              water="27c7b4", shore="f7e2b8", cap=("ffb84a", "f5a838"), spots=("f0ab5e", "ffd08a", "f0ab5e"), lip=2, wall="tiles", mark="slab"),
    Rift=dict(ground=("2a7080", "266676", "327f8c"), road=("4b4882", "444179", "35e8d0"), dirt=("235f70", "1f5564", "28697a"), rock=("4a4a86", "403f78"),
              water="35e8d0", shore="7a78c4", cap=("38909c", "2f7f8f"), spots=("45a8b0", "9a6bff", "3a9aa6"), lip=2, wall="tiles", mark="vein"),
    Story=dict(ground=("2b3a9c", "283691", "2f40a8"), road=("e9d3a0", "e3cb94", "f0b428"), dirt=("222d7e", "1f2973", "26328a"), rock=("f4e6c4", "e3d0a2"),
               water="e0489a", shore="ffc93a", cap=("d8323c", "1f9f8c", "7a3fd0", "ff9a2a", "2f86e0"), spots=("ffc93a", "ffe08a", "ffc93a"), lip=1, strata=True, mark="page"),
    Moon=dict(ground=("a9b4e4", "9ca7da", "b7c1ec"), road=("7c88c4", "707cb8", "5b66a2"), dirt=("6a75ae", "5f6aa2", "7681ba"), rock=("7f8ac6", "727db9"),
              water="8a4cff", shore="99a4d6", cap=("b7c1ec", "a9b4e4"), spots=("8d98d0", "d2daf8", "8d98d0"), lip=2, wall="tiles"),
)


# light per world, the same numbers as src/shared/Worlds.luau
DAY = dict(
    Meadow=dict(expo=.5, ambient="#969696", outdoor="#b8d2f4", bright=1.8, haze="#50a0eb", density=.2),
    Savanna=dict(expo=.45, ambient="#a09488", outdoor="#ffe6c8", bright=1.8, haze="#ffb45a", density=.2),
    Jungle=dict(expo=.45, ambient="#8a968c", outdoor="#aef0dc", bright=1.7, haze="#4fd6ac", density=.22),
    Snow=dict(expo=.3, ambient="#9aa2b4", outdoor="#bcdcff", bright=1.6, haze="#8ccaff", density=.2),
    Dino=dict(expo=.55, ambient="#948ab0", outdoor="#d8b4ff", bright=1.8, haze="#a45ae6", density=.22),
    City=dict(expo=.48, ambient="#959aa6", outdoor="#c2d2ee", bright=1.8, haze="#7fb8f0", density=.2),
    Reef=dict(expo=.5, ambient="#7aa0b8", outdoor="#8fe0f4", bright=1.7, haze="#1f9fd0", density=.3),
    Toy=dict(expo=.5, ambient="#a2949c", outdoor="#ffe0cc", bright=1.8, haze="#ffb08a", density=.2),
    Myth=dict(expo=.5, ambient="#a28f8a", outdoor="#ffd2b8", bright=1.8, haze="#ff8a5a", density=.2),
    Rift=dict(expo=.5, ambient="#8f8fc4", outdoor="#a8e6f0", bright=1.6, haze="#3a4fb0", density=.2),
    Story=dict(expo=.3, ambient="#a79cae", outdoor="#ffdcc8", bright=1.6, haze="#ff9f8a", density=.16),
    Moon=dict(expo=.45, ambient="#8c92c0", outdoor="#b0b8ff", bright=1.7, haze="#352c86", density=.12),
)


def paving(mark, T, R, D, r0, r1, re):
    """what is drawn on the road of a world: lanes, ripples, play mat or stone slabs"""
    a = np.abs(R)
    rd = a < WIDE + 20
    edge = (a >= WIDE + 20) & (a < WIDE + 24)
    if mark == "lane":
        T = np.where(edge, re, T)
        T = np.where(rd & (np.abs(a - (WIDE + 17)) < 1), pack("ffd23c"), T)
        T = np.where((np.abs(a - 9) < 1) & (np.floor(D / 8) % 3 < 2), pack("eef1f7"), T)
        T = np.where(rd & (a < WIDE + 15) & (np.abs(D - 172) < 6) & (np.floor((R + 64) / 4) % 2 == 0), pack("eef1f7"), T)
    if mark == "sand":
        T = np.where(rd & (np.sin(D * .52 + np.sin(R * .16) * 2.2) > .55), r1, T)
    if mark == "mat":
        T = np.where(rd, np.where((np.floor((R + 64) / 8) + np.floor(D / 8)) % 2 == 0, r0, r1), T)
        T = np.where(edge, np.where(np.floor(D / 8) % 2 == 0, pack("e8433a"), re), T)
    if mark == "vein":
        T = np.where(edge, np.where(np.floor(D / 4) % 4 == 0, pack("ff74cf"), re), T)
    if mark == "page":
        T = np.where(rd & (np.floor(D) % 12 < 1), pack("8fb0dc"), T)
        T = np.where(rd & (np.abs(a - (WIDE + 14)) < 1), pack("ee7f86"), T)
        T = np.where(edge, re, T)
    if mark == "slab":
        row = np.floor(D / 10)
        joint = (D % 10 < 2) | ((R + 64 + (row % 2) * 8) % 16 < 2)
        T = np.where(rd & joint, pack(mul("bfa57f", .86)), T)
        T = np.where(edge, np.where(np.floor(D / 4) % 5 == 0, pack("ffc93a"), re), T)
    return T


def canon(a):
    """height of the valley side by distance from the road centre, the same at every joint of every biome"""
    a = a - WIDE
    return np.select([a < 25, a < 33, a < 41, a < 49, a < 57, a < 67, a < 79], [0, 1, 2, 4, 7, 16, 26], 34).astype(float)


def snap(h):
    """broad steps: two studs on the banks, three on the cliffs"""
    return np.where(h > 13, np.round(h / 3) * 3, np.round(h / 2) * 2).astype(int)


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
        amp = dict(Meadow=13, Jungle=15, Snow=18, Dino=20, Reef=16, Myth=18, City=8, Toy=10, Rift=17).get(biome, 12)
        custom = ramp + np.where(wide > 58, (cell - .35) * amp + (cell2 - .5) * 3, (n2 - .4) * 2 * np.clip((wide - 24) / 14, 0, 1))
    h = canon(A + WIDE) * (1 - w) + custom * w
    h = np.where(A < 24, 0, np.maximum(h, 0))
    water = None
    road = A < 21
    up = np.where(np.minimum(D, LEN - D) < 3, 0, rise(kind, D))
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
    H = snap(h)
    H = np.where((A > 84 + 8) & (H < 30), 30, H)
    f.H = np.where(A < 24, np.where(pond, H, np.round(up).astype(int)), H)
    g = [pack(c) for c in s["ground"]]
    n3 = fbm(X, D, 26, seed + 9, 2)
    chk = (np.floor(f.X / 8) + np.floor(f.Z / 8)) % 2 == 0
    T = np.where(chk, g[0], np.where(n3 > .56, g[2], g[1]))
    # flower specks and stones
    rnd = np.sin(f.X * 91.7 - f.Z * 47.3 + seed) * 43758.5453
    rnd = rnd - np.floor(rnd)
    field_ = (A > 26) & (f.H < 14) & (n2 > .5)
    for q, c in enumerate(s["spots"]):
        T = np.where(field_ & (rnd > .975 - q * .01) & (rnd <= .985 - q * .01), pack(c), T)
    rock_ = f.H > 13
    f.side = np.where(rock_, 1, 0)
    cap = [pack(c) for c in s["cap"]]
    T = np.where(rock_, np.where(chk, cap[0], cap[1]), T)
    r0, r1, re = [pack(c) for c in s["road"]]
    wob = np.round(np.sin(D * .23 + seed) + np.sin(D * .11 + X * 0)) * .9 * ("mark" not in s)
    rd = A < 20 + wob
    T = np.where(A < 24, np.where((A < 22 + wob) & (A >= 20 + wob), re, T), T)
    T = np.where(rd, np.where(n3 > .56, r1, r0), T)
    for lane in (-1, 1):
        rut = np.abs(R - lane * 10 - np.sin(D * .05) * 1.2) < 1
        T = np.where(rd & rut & (np.floor(D / 6) % 5 != 0), r1, T)
    T = paving(s.get("mark"), T, np.where(A < 24, X - centre(kind, D), 99.), D, r0, r1, re)
    if s.get("mark") == "page":
        # the ground is a book cover: gold leaf diamonds on cloth, every hill top the cover of another book
        u, v = np.abs((f.X + 300) % 22 - 11), np.abs((-f.Z + (np.floor((f.X + 300) / 22) % 2) * 11) % 22 - 11)
        flat = (A > 27) & (f.H < 14)
        T = np.where(flat & (u + v < 3.4), pack("ffc93a"), T)
        T = np.where(flat & (u + v < 1.4), pack("2b3a9c"), T)
        which = (np.floor(f.H / 9).astype(int) + 1) % len(s["cap"])
        T = np.where(rock_, np.array([pack(q) for q in s["cap"]])[which], T)
    shore = pack(s["shore"])
    if kind in "AD":
        T = np.where(bank & (f.H < 12) & (A > 24), shore, T)
        T = np.where(pond, pack(mul(s["water"], .72)), T)
    f.top = T
    # grass hangs over the cliff in steps
    step = np.sin(np.floor(f.X / 4) * 12.98 + np.floor(f.Z / 4) * 78.2 + seed) * 43758.5453
    f.lip = np.where(rock_, s["lip"] + 2 * np.floor((step - np.floor(step)) * 3).astype(int), 1)
    rock = covers(s["rock"], s["cap"]) if s.get("mark") == "page" else strata(s["rock"], 5, 2) if s.get("strata") else tiles(s["rock"])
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
        scenes.append(dict(name="t_" + b, day=DAY.get(b, {}), w=1100, h=620, items=items, parts=parts, cam=dict(p=[0, 22, 26], t=[4, 2, -70], fov=62)))
    shoot(scenes, TMP)
    from PIL import Image
    S = Image.new("RGB", (2200, 620 * ((len(scenes) + 1) // 2)))
    for i, s in enumerate(scenes):
        S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % 2 * 1100, i // 2 * 620))
    S.save(sys.argv[1])
    print("t", round(time.time() - t, 1))
