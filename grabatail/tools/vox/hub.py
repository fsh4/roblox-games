"""The lobby field behind the Meadow road (z from 0 to 272): road gate, both shops and the tunnels in the front wall, six pens in one row, a waterfall between them, the fair on the hill."""
import math

import numpy as np

from chunks import BIOMES, canon, snap, tiles
from props4 import BOARD, DEEP, FLOOR, GAP, WIDE
from props3 import PAW
from terrain import Field, fbm
from vox import hash3, mix, mul, pack

SIDE, BACK, HILL = 152, 188, 16
FRONT = 96
STEP = 48
CREEK = (176, 184)
BASIN = (0, 179, 15, 9)
FALL = (0, 8)
CIRCLE = (0, 62, 15)
# pen fronts: centre x, z, yaw; the gate looks along -z. The first pens given out are the ones next to the road
PENS = [(s * (STEP * k + 32), FRONT, 0) for k in range(3) for s in (-1, 1)]
GATES = dict(Savanna=(-86, 25, 180), Jungle=(86, 25, 180), Snow=(-112, 25, 180), Dino=(112, 25, 180), Moon=(-138, 25, 180))
GATE = .72
SHOP = .74
# walk-in frames in front of the counters: x, z, half width, half depth
SPOTS = dict(Gloves=(-56, 46, 8, 5), Trade=(56, 46, 8, 5), Cannon=(132, 58, 6, 4))

LAWN = ("41d01d", "36ba17")
PATH = ("ffe2a0", "f9d68c")
EDGE = "e0a94e"
ROCK = ("a05f43", "8a4f37")
STONES = ("8f96b2", "a2a9c2")
LEAF = ("4fd824", "3fcb1c")
# falling strips: x, width, distance in front of the cliff, colour
FALLS = ((-6.5, 3, .6, "58c2ff"), (-3.5, 3, 1.1, "9fe0ff"), (-.75, 2.5, .7, "2aa8ff"), (2, 3, 1.3, "d6f3ff"), (4.75, 2.5, .8, "58c2ff"), (7, 2, 1.1, "9fe0ff"))


def outside(x, z):
    """distance outside of the walkable field"""
    return np.maximum(np.abs(x) - SIDE, z - BACK)


def hub():
    f = Field(-208, 208, 0, 272)
    X, Z = f.X.astype(float), f.Z.astype(float)
    BX, BZ = np.floor(X / 8) * 8 + 4, np.floor(Z / 8) * 8 + 4
    n1 = fbm(BX, BZ, 40, 3)
    a, ba = np.abs(X), np.abs(BX)
    # sides rise in steps of one square, the hill at the back is flat and carries the fair
    ds, db = ba - SIDE, BZ - BACK
    up = 8 * np.round(n1 * 1.4 - .2)
    side = np.select([a < SIDE, ds < 16, ds < 32], [0, 16, 24], 24 + np.maximum(up, 0) + 8 * (ds > 40))
    back = np.select([Z < BACK, db < 62], [0, HILL], 24 + np.maximum(up, 0))
    H = np.maximum(side, back)
    front = Z < 22
    mouth = np.select([a < 34, a < 40, a < 48], [0, 8, 16], 24)
    H = np.where(front, np.maximum(mouth, np.where(a > SIDE, side, 0)), H)
    H = np.where(Z < 8, np.where(a < 34, 0, np.where(a < 40, 4, snap(canon(np.maximum(ba, 40))))), H)
    bx, bz, br, bd = BASIN
    rb = np.sqrt(((X - bx) / br) ** 2 + ((Z - bz) / bd) ** 2)
    wet = ((Z > CREEK[0]) & (Z < CREEK[1]) & (a < SIDE)) | (rb < 1) & (Z < BACK)
    H = np.where(wet, -2, H)
    spill = (a < FALL[1]) & (Z >= BACK) & (Z < BACK + 26)
    H = np.where(spill, HILL - 2, H)
    lips = (a >= FALL[1]) & (a < FALL[1] + 4) & (Z >= BACK) & (Z < BACK + 28) | (a < FALL[1]) & (Z >= BACK + 26) & (Z < BACK + 28)
    H = np.where(lips, HILL + 2, H)
    H = np.round(H).astype(int)
    f.H = H
    chk = (np.floor(X / 8) + np.floor(Z / 8)) % 2 == 0
    T = np.where(chk, pack(LAWN[0]), pack(LAWN[1]))
    # paving: one street along the front wall, one along the pens, the start circle, a walk to the waterfall
    tile = (np.floor(X / 4) + np.floor(Z / 4)) % 2 == 0
    cd = np.sqrt((X - CIRCLE[0]) ** 2 + (Z - CIRCLE[1]) ** 2)
    ways = [np.maximum(a - 9, np.abs(Z - 58) - 36), np.maximum(a - 146, np.abs(Z - 40) - 8), np.maximum(a - 146, np.abs(Z - 86) - 6), cd - CIRCLE[2], np.maximum(a - 5, np.abs(Z - 130) - 38), np.sqrt(X ** 2 + (Z - 162) ** 2) - 9]
    way = np.minimum.reduce(ways)
    flat = (H == 0) & ~front
    T = np.where(flat & (way < 1.5), pack(EDGE), T)
    T = np.where(flat & (way < 0), np.where(tile, pack(PATH[0]), pack(PATH[1])), T)
    # the start circle: a paw, readable from the road side
    T = np.where(flat & (cd < 14), pack("ffffff"), T)
    T = np.where(flat & (cd < 12.4), pack("ff4fa6"), T)
    u, v = np.floor((X - CIRCLE[0]) / 2) + 5, np.floor((Z - CIRCLE[1]) / 2) + 4
    pad = np.zeros(X.shape, bool)
    for r, row in enumerate(PAW):
        for c, ch in enumerate(row):
            if ch == "X":
                pad |= (u == c) & (v == r)
    T = np.where(flat & pad, pack("ffffff"), T)
    # the road: sand, side lines, a start line of flags
    s = BIOMES["Meadow"]
    r0, r1, re = [pack(c) for c in s["road"]]
    road = (Z < 32) & (a < 30)
    T = np.where(road, re, T)
    T = np.where(road & (a < 28), np.where(fbm(X, Z, 26, 9, 2) > .56, r1, r0), T)
    flag = (Z >= 12) & (Z < 18) & (a < 28)
    T = np.where(flag, np.where((np.floor(X / 2) + np.floor(Z / 2)) % 2 == 0, pack("ffffff"), pack("1d1640")), T)
    shore = (H == 0) & (a < SIDE) & ((np.abs(Z - sum(CREEK) / 2) < 6) | (rb < 1.22) & (Z < BACK))
    T = np.where(shore, pack(s["shore"]), T)
    T = np.where(wet, pack(mul(s["water"], .8)), T)
    T = np.where(H > 0, np.where(chk, pack(LEAF[0]), pack(LEAF[1])), T)
    T = np.where(lips, np.where((np.floor(X / 2) + np.floor(Z / 2)) % 2 == 0, pack(STONES[0]), pack(STONES[1])), T)
    T = np.where(spill, pack(s["water"]), T)
    f.top = T
    step = hash3(np.floor(X / 4), 0, np.floor(Z / 4), 7)
    f.lip = np.where((H >= 8) & ~spill & ~lips, 2 + 2 * np.floor(step * 3).astype(int), np.where(lips, 2, 1))
    f.side = np.where(H > 3, 1, 0)
    dirt = np.array([pack(c) for c in s["dirt"][:2]], np.int64)
    return f, [lambda i, k, ys, hi: dirt[(ys // 2) % 2], tiles(ROCK)]


def split(f, sides):
    """six meshes so that far parts can be culled"""
    out = []
    whole = f.mesh("Ground", sides, rim=(0, 0, 1, 0))
    P = whole["P"].reshape(-1, 4, 3)
    c = P.mean(1)
    N = whole["N"].reshape(-1, 4, 3)
    C = whole["C"].reshape(-1, 4, 3)
    U = whole["U"].reshape(-1, 4, 2)
    q = (c[:, 0] > 0).astype(int) + 2 * np.clip((c[:, 2] // 91).astype(int), 0, 2)
    for k in range(6):
        m = q == k
        n = int(m.sum())
        I = (np.arange(n)[:, None] * 4 + np.array([[0, 1, 2, 0, 2, 3]])).ravel()
        out.append(dict(name=f"Hub{k + 1}", P=P[m].reshape(-1, 3), N=N[m].reshape(-1, 3), C=C[m].reshape(-1, 3), U=U[m].reshape(-1, 2), I=I))
    return out


def boxes(f, top=13):
    """merge equal heights into big invisible boxes: (x0, x1, z0, z1, y)"""
    H = np.minimum(f.H, 40)
    H = np.where(H > top, 40, H)
    used = np.zeros(H.shape, bool)
    out = []
    nx, nz = H.shape
    for i in range(nx):
        for k in range(nz):
            if used[i, k]:
                continue
            h = H[i, k]
            b = k
            while b + 1 < nz and not used[i, b + 1] and H[i, b + 1] == h:
                b += 1
            a = i
            while a + 1 < nx and (H[a + 1, k:b + 1] == h).all() and not used[a + 1, k:b + 1].any():
                a += 1
            used[i:a + 1, k:b + 1] = True
            out.append((f.x0 + i * 2, f.x0 + (a + 1) * 2, f.z0 + k * 2, f.z0 + (b + 1) * 2, int(h)))
    return out


def both(rows):
    """mirror rows over x = 0"""
    return [r for n, x, z, yaw, s in rows for r in ((n, x, z, yaw, s), (n, -x, z, -yaw, s))]


# name, x, z, yaw degrees, scale[, y]; y comes from the ground
PLACES = [
    ("GateMeadow", 0, 6, 0, .85), ("ShopGloves", -56, 31, 180, SHOP), ("ShopTrade", 56, 31, 180, SHOP), *(("Zone", x, z, 0, 1 if n != "Cannon" else .75) for n, (x, z, _, _) in SPOTS.items()),
    ("Cannon", 134, 44, 0, .8), ("Podium", 144, 72, 0, .55),
    ("LedgerBest", -146, 44, -90, .7), ("LedgerLuck", -146, 61, -90, .7), ("LedgerPen", -146, 78, -90, .7),
    *((f"Portal{n}", x, z, yaw, GATE) for n, (x, z, yaw) in GATES.items()),
    ("Windmill", -112, 214, -16, 1.2), ("Barn", -58, 222, -8, 1), ("Hay", -82, 204, 20, .9), ("Hay", -32, 206, 70, .9), ("GiantTree", 0, 236, 0, .62), ("Ferris", 96, 218, 12, .95),
    ("Cherry", -140, 204, 0, .8), ("Autumn", 40, 212, 0, .8), ("Pine", -142, 236, 0, .9), ("Pine", 144, 236, 40, .9), ("Cherry", 142, 206, 0, .8),
    ("Flowers", -96, 196, 0, .9), ("Flowers", 28, 198, 40, .9), ("Bush", 56, 197, 0, .9), ("Bush", -46, 197, 0, .9),
    ("Foam", 0, 185, 0, 1, -2), ("Lily", -34, 180, 0, 1, -1.1), ("Lily", 41, 181, 70, .8, -1.1), ("Lily", -88, 179, 140, 1, -1.1), ("Lily", 91, 181, 210, .9, -1.1), ("Lily", 9, 173.4, 30, .7, -1.1),
    ("Reed", -26, 174.6, 0, 1), ("Reed", 27, 174.4, 90, 1), ("Reed", -72, 174.6, 0, 1), ("Reed", 73, 174.4, 0, 1), ("Reed", -120, 174.6, 0, 1), ("Reed", 121, 174.4, 0, 1),
] + both([
    ("Lantern", 19, 77.6, 0, .7), ("Lantern", 56, 77.6, 0, .7), ("Lantern", 104, 77.6, 0, .7), ("Lantern", 33, 50.6, 180, .7), ("Lantern", 73.5, 30, 180, .7), ("Lantern", 99, 30, 180, .7),
    ("Oak", 104, 62, 0, .7), ("Bench", 64, 65, 90, .8), ("Flowers", 88, 53, 0, .9), ("Bush", 93, 74, 30, .8), ("Rock", 52, 72, 0, .5), ("Flowers", 68, 56, 50, .8), ("Flowers", 48, 62, 20, .8), ("Flowers", 117, 66, 30, .9), ("Bush", 114, 74, 0, .7),
    # the strips between the pens
    ("Lantern", 56, 96, 180, .7), ("Bush", 56, 106, 0, .7), ("Flowers", 56, 115, 20, .7), ("Pine", 56, 126, 0, .62), ("Flowers", 56, 138, 70, .7), ("Bush", 56, 148, 40, .7), ("Pine", 56, 160, 0, .5),
    ("Lantern", 104, 96, 180, .7), ("Bush", 104, 106, 60, .7), ("Flowers", 104, 115, 0, .7), ("Cherry", 104, 127, 0, .5), ("Flowers", 104, 139, 10, .7), ("Bush", 104, 149, 0, .7), ("Pine", 104, 161, 0, .5),
    # the walk to the waterfall
    ("Lantern", 8.4, 104, 90, .7), ("Flowers", 9.6, 114, 0, .6), ("Bush", 9.8, 122, 30, .55), ("Lantern", 8.4, 131, 90, .7), ("Flowers", 9.6, 140, 80, .6), ("Bench", 10.2, 158, 90, .7),
])

FREE = ("Bridge", "GiantTree", "Zone", "Bunting", "Lily", "Reed", "Foam")


def shapes(models):
    """footprint of every placed prop: name -> (x0, x1, y0, y1, z0, z1) at scale 1"""
    out = {}
    for n, m in models.items():
        P = np.concatenate([g["P"] for g in m.mesh()])
        lo, hi = P.min(0), P.max(0)
        out[n] = (lo[0], hi[0], lo[1], hi[1], lo[2], hi[2])
    return out


def corners(b, x, z, yaw, s, shrink=.4):
    c, q = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    pts = [(b[0] * s + shrink, b[4] * s + shrink), (b[1] * s - shrink, b[4] * s + shrink), (b[1] * s - shrink, b[5] * s - shrink), (b[0] * s + shrink, b[5] * s - shrink)]
    return np.array([(x + c * u + q * v, z - q * u + c * v) for u, v in pts])


def clash(A, B):
    for P in (A, B):
        for i in range(4):
            e = P[(i + 1) % 4] - P[i]
            n = np.array((-e[1], e[0]))
            a, b = A @ n, B @ n
            if a.max() <= b.min() or b.max() <= a.min():
                return False
    return True


def audit(f, size):
    """nothing may stand inside something else or inside a cliff"""
    bad = []
    rows = [(*r[:5],) for r in PLACES] + [(f"Pen{len(DEEP)}", *p, 1) for p in PENS]
    rows = [r for r in rows if r[0] not in FREE]
    boxs = [corners(size[n], x, z, yaw, s) for n, x, z, yaw, s in rows]
    for i in range(len(rows)):
        for k in range(i):
            if clash(boxs[i], boxs[k]):
                bad.append((rows[i][:3], rows[k][:3]))
        if rows[i][0][:6] in ("Portal", "GateMe"):
            continue
        level = f.at(rows[i][1], rows[i][2])
        for x, z in boxs[i]:
            if f.at(x, z) != level:
                bad.append((rows[i][:3], "ground", f.at(x, z)))
                break
    return bad


# what stops a player: boxes in the prop's own space (centre x, y, z, size x, y, z); "all" = the whole bounding box
SOLID = dict(
    Oak=[(0, 8, 0, 4, 16, 4)], Cherry=[(0, 8, 0, 4, 16, 4)], Autumn=[(0, 8, 0, 4, 16, 4)], Pine=[(0, 8, 0, 4, 16, 4)], GiantTree=[(0, 20, 0, 16, 40, 16)],
    ShopGloves="all", ShopTrade="all", LedgerPen="all", LedgerBest="all", LedgerLuck="all", Rock="all", Hay="all", Barn="all", Windmill="all", Tent="all", Fence="all", Signpost="all", Bench="all",
    PortalSavanna="all", PortalJungle="all", PortalSnow="all", PortalDino="all", PortalMoon="all", Cannon="all", Lantern=[(0, 7, 0, 2, 14, 2)], Mushroom="all",
    Podium=[(0, .4, 0, 25.6, .8, 25.6), (0, 1.2, 0, 19, 2.4, 19), (0, 2, 0, 15.6, 4, 15.6)], GateMeadow=[(35.4, 14, 0, 8, 28, 8), (-35.4, 14, 0, 8, 28, 8)], Ferris="all",
)


def solids(f, size):
    out = []
    for r in PLACES:
        n, x, z, yaw, s = r[:5]
        rows = SOLID.get(n)
        if not rows:
            continue
        if rows == "all":
            b = size[n]
            rows = [((b[0] + b[1]) / 2, (b[2] + b[3]) / 2, (b[4] + b[5]) / 2, b[1] - b[0], b[3] - b[2], b[5] - b[4])]
        y = r[5] if len(r) > 5 else f.at(x, z)
        c, q = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        for cx, cy, cz, w, h, d in rows:
            out.append([round(x + (c * cx + q * cz) * s, 2), round(y + cy * s, 2), round(z + (-q * cx + c * cz) * s, 2), yaw, round(w * s, 2), round(h * s, 2), round(d * s, 2)])
    return out


def drapes(f):
    """leaves over the inner edges of the cliffs"""
    out = []
    H = f.H
    r = np.random.RandomState(4)
    names = ("DrapeA", "DrapeB", "DrapeC")
    half = dict(DrapeA=8, DrapeB=6, DrapeC=10)

    def run(line, nb, emit):
        i = 0
        n = len(line)
        while i < n:
            if line[i] - nb[i] >= 14 and line[i] > 13:
                k = i
                while k + 1 < n and line[k + 1] == line[i] and line[k + 1] - nb[k + 1] >= 14:
                    k += 1
                a, b = i * 2., (k + 1) * 2.
                at = a + r.uniform(0, 3)
                while at < b - 11:
                    nm = names[r.randint(3)]
                    w = half[nm] * 2
                    if at + w > b:
                        nm, w = "DrapeB", 12
                        if at + w > b:
                            break
                    emit(nm, at + w / 2, int(line[i]))
                    at += w + r.choice([2, 4, 8, 14])
                i = k + 1
            else:
                i += 1
    nx, nz = H.shape
    skip = lambda x: abs(x - FALL[0]) < FALL[1] + 9
    for k in range(12, nz - 1):
        z = f.z0 + (k + 1) * 2
        run(H[:, k + 1], H[:, k], lambda n, c, y: None if skip(f.x0 + c) else out.append((n, round(f.x0 + c, 1), y, z, 0)))
    for k in range(4, 11):
        z = f.z0 + (k + 1) * 2
        run(H[:, k], H[:, k + 1], lambda n, c, y: out.append((n, round(f.x0 + c, 1), y, z, 180)))
    for i in range(nx - 1):
        x = f.x0 + (i + 1) * 2
        lo, hi = H[i], H[i + 1]
        if x > 150:
            run(hi[11:], lo[11:], lambda n, c, y: out.append((n, x, y, round(f.z0 + 22 + c, 1), 90)))
        if x < -150:
            run(lo[11:], hi[11:], lambda n, c, y: out.append((n, x, y, round(f.z0 + 22 + c, 1), -90)))
    return out


def woods(f):
    """trees on the plateau"""
    r = np.random.RandomState(11)
    out = []
    for _ in range(2200):
        x, z = r.uniform(-200, 200), r.uniform(12, 264)
        h = f.at(x, z)
        if h < 14 or (z > BACK and abs(x) < SIDE and h <= HILL + 2) or min(f.at(x + a, z + b) for a in (-4, 4) for b in (-4, 4)) < h:
            continue
        if any((x - a[1]) ** 2 + (z - a[3]) ** 2 < 15 ** 2 for a in out):
            continue
        n = ("Pine", "Oak", "Cherry", "Autumn")[r.choice(4, p=(.42, .34, .14, .1))]
        out.append((n, round(x, 1), h, round(z, 1), int(r.uniform(0, 360)), round(r.uniform(.62, .85), 2)))
    return out


def layout(f):
    """every static prop as (name, x, y, z, yaw, scale)"""
    rows = [(r[0], r[1], r[5] if len(r) > 5 else f.at(r[1], r[2]), r[2], r[3], r[4]) for r in PLACES]
    rows += [(n, x, y, z, yaw, 1) for n, x, y, z, yaw in drapes(f)]
    return rows + woods(f)


if __name__ == "__main__":
    import os
    import sys
    import time
    import props1
    import props2
    import props3
    import props4
    import vox
    from sheet import TMP, cf, shoot
    t = time.time()
    f, sides = hub()
    ms = split(f, sides)
    p = TMP + "/glb/V_Hub.glb"
    vox.write_glb(p, ms)
    b = boxes(f)
    allp = dict(props1.ALL, **props2.ALL)
    allp.update(props3.ALL)
    allp.update(props4.ALL)
    rows = layout(f)
    names = {r[0] for r in rows} | set(props4.ALL) | {"Balloon"}
    models = {n: allp[n]() for n in names}
    size = shapes(models)
    for x in audit(f, size):
        print("CLASH", x)
    print("tris", [len(m["I"]) // 3 for m in ms], "boxes", len(b), "solids", len(solids(f, size)), "props", len(rows), round(time.time() - t, 1))
    for n, m in models.items():
        vox.write_glb(f"{TMP}/glb/V_{n}.glb", m.mesh())
    items = [dict(glb=p, cf=cf())]

    def put(n, x, y, z, yaw, sc):
        items.append(dict(glb=f"{TMP}/glb/V_{n}.glb", cf=cf(x, y, z, math.radians(yaw)), scale=sc, skip=[f"Cabin{k}" for k in range(1, 5)]))
    for r in rows:
        put(*r)
        if r[0] == "Ferris":
            for k in range(8):
                a = k * math.pi / 4 + .2
                o = np.array((math.cos(a) * 24, 36 + math.sin(a) * 24)) * r[5]
                t = math.radians(r[4])
                items.append(dict(glb=f"{TMP}/glb/V_Ferris.glb", node=f"Cabin{k % 4 + 1}", cf=cf(r[1] + math.cos(t) * o[0], r[2] + o[1] - 36 * r[5] * 0, r[3] - math.sin(t) * o[0], t), scale=r[5]))
    for i, (x, z, yaw) in enumerate(PENS):
        put(f"Pen{(int(os.environ.get('LV', 0)) or i % 7 + 1)}", x, 0, z, yaw, 1)
    put("Balloon", 34, 66, 226, 0, .8)
    water = [.16, .66, 1]
    parts = [dict(t="box", s=[SIDE * 2, 1, 8], c=[0, -1.2, 180, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=water), dict(t="box", s=[30, 1, 18], c=[0, -1.2, 179, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=water)]
    for x, w, z, k in FALLS:
        parts.append(dict(t="box", s=[w, HILL + 1.4, 1], c=[x, HILL / 2 - 1.2, BACK - z, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=[int(k[q:q + 2], 16) / 255 for q in (0, 2, 4)]))
    views = [("h1", (0, 14, 84), (0, 6, 20), 70), ("h2", (0, 14, 44), (0, 6, 120), 70), ("h4", (0, 200, -90), (0, 0, 110), 62), ("h3", (-70, 60, 10), (10, 0, 140), 70),
             ("h5", (-90, 12, 70), (-150, 6, 60), 70), ("h6", (40, 10, 74), (70, 6, 34), 70), ("h7", (-32, 12, 74), (-32, 3, 124), 65), ("h8", (100, 12, 78), (138, 5, 56), 65), ("h9", (0, 8, 140), (0, 9, 190), 70), ("h0", (40, 34, 170), (96, 44, 218), 70)]
    if len(sys.argv) > 2:
        views = [v for v in views if v[0] in sys.argv[2:]]
    scenes = [dict(name="hub_" + n, day={}, w=1100, h=640, items=items, parts=parts, cam=dict(p=list(a), t=list(c), fov=v)) for n, a, c, v in views]
    shoot(scenes, TMP)
    from PIL import Image
    S = Image.new("RGB", (2200 if len(views) > 1 else 1100, 640 * ((len(views) + 1) // 2)))
    for i, s in enumerate(scenes):
        S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % 2 * 1100, i // 2 * 640))
    S.save(sys.argv[1])
    print(round(time.time() - t, 1))
