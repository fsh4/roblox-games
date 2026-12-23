"""The lobby valley in front of the Meadow road (z from 0 to 336): eight pens, shops, world tunnels, a lake at the back."""
import math

import numpy as np

from chunks import BIOMES, canon
from terrain import Field, fbm
from vox import hash3, mix, mul, pack

SIDE, BACK = 142, 312
LAKE = (0, 280, 70, 33)
ISLE = (0, 286, 18)
FALL = (-46, 9)
CIRCLE = (0, 118, 32)
# centre x, centre z, yaw; the gate of a pen looks along -z at yaw 0
PENS = [(-100, 80, -90), (100, 80, 90), (-100, 134, -90), (100, 134, 90), (-100, 188, -90), (100, 188, 90), (-46, 216, 0), (46, 216, 0)]
GATES = dict(Savanna=(-75, 26, 180), Jungle=(75, 26, 180), Snow=(-102, 26, 180), Dino=(102, 26, 180), Moon=(-129, 26, 180))

LAWN = ("7ddb52", "70d046")
YARD = ("c4ea72", "b5e063")
PATH = ("f7e6bb", "eed8a4")
EDGE = "d2b077"
ROCK = ("8b93b4", "7d85a8", "9aa2c1", "868eb0")
LEAF = ("5fbf3f", "6fd04a")


def bricks(cols, w=4, h=4):
    """big running bond bricks, one darker course line at the foot of every brick"""
    cs = np.array([pack(c) for c in cols], np.int64)
    dk = np.array([pack(mul(c, .87)) for c in cols], np.int64)

    def f(i, k, ys, hi):
        row = ys // h
        n = (i + k + (row % 2) * (w // 2)) // w
        v = np.sin(n * 41.3 + row * 17.9 + (k if i % 7 == 0 else 0) * 0) * 43758.5453
        v = ((v - np.floor(v)) * len(cs)).astype(int) % len(cs)
        return np.where(ys % h == 0, dk[v], cs[v])
    return f


def outside(x, z):
    """distance outside of the walkable field, corners cut"""
    return np.maximum(np.maximum(np.abs(x) - SIDE, z - BACK), (np.abs(x) + z - (SIDE + BACK - 34)) * .72)


def hub():
    f = Field(-184, 184, 0, 344)
    X, Z = f.X.astype(float), f.Z.astype(float)
    BX, BZ = np.floor(X / 8) * 8 + 4, np.floor(Z / 8) * 8 + 4
    n1 = fbm(BX, BZ, 40, 3)
    n2 = fbm(X, Z, 24, 8)
    r8 = hash3(BX, BZ, 0, 3)
    d = outside(BX, BZ) - np.where(r8 > .66, 8, 0) * (outside(BX, BZ) > 0)
    H = np.zeros(X.shape)
    wall = outside(BX, BZ) > 0
    lev = np.select([d < 8, d < 18, d < 30], [22 + 4 * np.round(n1 * 3), 32 + 4 * np.round(n1 * 3), 40 + 4 * np.round(n1 * 3)], 48 + 4 * np.round(n1 * 3))
    H = np.where(wall, lev, H)
    # front wall with the road mouth in the middle; it meets the road piece at z = 0
    a = np.abs(X)
    ba = np.abs(BX)
    front = Z < 22
    mouth = np.select([a < 34, ba < 40], [0, 8], 24 + 4 * np.round(n1 * 2 + (ba > 90) * 1))
    H = np.where(front, mouth, H)
    H = np.where(Z < 8, np.where(a < 34, 0, np.where(a < 40, 4, canon(np.maximum(ba, 40)))), H)
    H = np.where(wall & (Z >= 8), np.maximum(H, lev), H)
    # lake, isle, waterfall
    ld = np.sqrt(((X - LAKE[0]) / LAKE[2]) ** 2 + ((Z - LAKE[1]) / LAKE[3]) ** 2) + (n2 - .5) * .2
    pond = (ld < 1) & (outside(X, Z) < 0)
    chute = (np.abs(X - FALL[0]) < FALL[1]) & (Z > LAKE[1]) & (Z < BACK + 4)
    pond = pond | chute
    H = np.where(pond, -4, H)
    spill = (np.abs(X - FALL[0]) < FALL[1]) & (Z >= BACK + 4)
    H = np.where(spill, 28, H)
    beside = (np.abs(X - FALL[0]) >= FALL[1]) & (np.abs(X - FALL[0]) < FALL[1] + 6) & (Z >= BACK)
    H = np.where(beside, np.maximum(H, 32), H)
    di = np.sqrt((X - ISLE[0]) ** 2 + (Z - ISLE[1]) ** 2) + (n2 - .5) * 3
    isle = di < ISLE[2]
    H = np.where(isle, np.where(di < ISLE[2] - 4, 2, 1), H)
    pond = pond & ~isle
    H = np.round(H).astype(int)
    f.H = H
    rock = H > 13
    chk = (np.floor(X / 8) + np.floor(Z / 8)) % 2 == 0
    T = np.where(chk, pack(LAWN[0]), pack(LAWN[1]))
    # paving
    tile = (np.floor(X / 4) + np.floor(Z / 4)) % 2 == 0
    cd = np.sqrt((X - CIRCLE[0]) ** 2 + (Z - CIRCLE[1]) ** 2)
    ways = [np.maximum(a - 14, np.abs(Z - 134) - 110), np.maximum(a - 138, np.abs(Z - 44) - 8), np.maximum(np.abs(a - 68) - 7, np.abs(Z - 118) - 74), np.maximum(a - 75, np.abs(Z - 186) - 6),
            np.maximum(a - 74, np.abs(Z - 118) - 8), cd - CIRCLE[2], np.sqrt(X ** 2 + (Z - 166) ** 2) - 24]
    way = np.minimum.reduce(ways)
    flat = (H == 0) & ~front
    T = np.where(flat & (way < 2), pack(EDGE), T)
    T = np.where(flat & (way < 0), np.where(tile, pack(PATH[0]), pack(PATH[1])), T)
    an = np.floor(np.arctan2(Z - CIRCLE[1], X - CIRCLE[0]) / (math.pi / 12)) % 2
    T = np.where(flat & (cd < 28) & (cd > 18), np.where(an == 0, pack("ffb8d2"), pack("fff4dc")), T)
    T = np.where(flat & (cd < 18), pack("fff4dc"), T)
    for x, z, yaw in PENS:
        w, dd = (25, 21) if yaw == 0 else (21, 25)
        k = (np.abs(X - x) < w) & (np.abs(Z - z) < dd)
        T = np.where(k, np.where(tile, pack(YARD[0]), pack(YARD[1])), T)
    # the road: sand, side lines, a start line of flags
    s = BIOMES["Meadow"]
    r0, r1, re = [pack(c) for c in s["road"]]
    road = (Z < 36) & (a < 30)
    T = np.where(road, re, T)
    T = np.where(road & (a < 28), np.where(fbm(X, Z, 26, 9, 2) > .56, r1, r0), T)
    flag = (Z >= 12) & (Z < 18) & (a < 28)
    T = np.where(flag, np.where((np.floor(X / 2) + np.floor(Z / 2)) % 2 == 0, pack("ffffff"), pack("2b2350")), T)
    shore = (ld >= 1) & (ld < 1.1) & (H == 0) & (Z > 240)
    T = np.where(shore & (way > 0), pack(s["shore"]), T)
    T = np.where(pond, pack(mul(s["water"], .72)), T)
    T = np.where(isle, np.where(di > ISLE[2] - 3, pack(s["shore"]), np.where(chk, pack(LAWN[0]), pack(LAWN[1]))), T)
    T = np.where(rock | ((H > 0) & ~isle), np.where((np.floor(X / 8) + np.floor(Z / 8)) % 2 == 0, pack(LEAF[0]), pack(LEAF[1])), T)
    T = np.where(spill, pack(s["water"]), T)
    f.top = T
    f.lip = np.where(rock & ~spill, 2, 1)
    f.side = np.where((H > 3) & ~isle, 1, 0)
    dirt = np.array([pack(c) for c in s["dirt"][:2]], np.int64)
    return f, [lambda i, k, ys, hi: dirt[(ys // 2) % 2], bricks(ROCK)]


def split(f, sides):
    """six meshes so that far parts can be culled"""
    out = []
    whole = f.mesh("Ground", sides, rim=(0, 0, 1, 0))
    P = whole["P"].reshape(-1, 4, 3)
    c = P.mean(1)
    N = whole["N"].reshape(-1, 4, 3)
    C = whole["C"].reshape(-1, 4, 3)
    U = whole["U"].reshape(-1, 4, 2)
    q = (c[:, 0] > 0).astype(int) + 2 * np.clip((c[:, 2] // 115).astype(int), 0, 2)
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
    ("GateMeadow", 0, 6, 0, 1), ("GiantTree", 0, 287, 0, .8), ("Bridge", 0, 256.5, 0, .72), ("Ferris", 106, 274, -24, 1), ("Windmill", -117, 254, 150, 1.15), ("Barn", -91, 288, 160, .9),
    ("ShopGloves", -47, 34, 180, 1), ("ShopTrade", 47, 34, 180, 1), ("Ring", -47, 48, 0, 1), ("Ring", 47, 48, 0, 1), ("Cannon", 129, 34, 180, 1.1), ("Ring", 129, 56, 0, .9),
    ("Podium", 0, 118, 0, 1), ("LedgerPen", 0, 166, 0, 1), ("LedgerBest", -34, 158, 18, 1), ("LedgerLuck", 34, 158, -18, 1),
    ("PortalSavanna", *GATES["Savanna"], 1), ("PortalJungle", *GATES["Jungle"], 1), ("PortalSnow", *GATES["Snow"], 1), ("PortalDino", *GATES["Dino"], 1), ("PortalMoon", *GATES["Moon"], 1),
    ("Signpost", 18, 60, 0, 1), ("Hay", -96, 268, 20, 1.1), ("Hay", -88, 266, 80, 1), ("Fence", -80, 246, 0, 1), ("Fence", -94, 246, 0, 1),
    ("Mushroom", -10, 278, 0, .7), ("Flowers", 11, 290, 0, .8), ("Flowers", -11, 294, 40, .8), ("Cherry", -78, 256, 0, .8),
    ("Autumn", 126, 238, 0, 1), ("Cherry", 70, 251, 0, .8), ("Pine", 82, 304, 0, .9), ("Bush", -132, 60, 0, 1), ("Bench", 88, 250, 0, 1), ("Flowers", 98, 248, 0, 1),
] + both([
    ("Lantern", 17.5, 144, 90, 1), ("Lantern", 17.5, 190, 90, 1), ("Lantern", 17.5, 214, 90, 1), ("Lantern", 17.5, 238, 90, 1), ("Lantern", 57, 100, -90, 1), ("Lantern", 57, 146, -90, 1), ("Lantern", 62, 30, 180, 1),
    ("Oak", 44, 78, 0, 1), ("Bench", 28, 84, -90, 1), ("Bush", 24, 72, 0, 1), ("Flowers", 28, 64, 0, 1), ("Flowers", 54, 94, 30, 1), ("Bush", 46, 62, 40, .8),
    ("Flowers", 54, 132, 60, 1), ("Bush", 40, 138, 20, 1), ("Rock", 56, 162, 30, .8), ("Bench", 38, 176, 0, 1), ("Flowers", 52, 174, 0, 1),
    ("Pine", 132, 107, 0, .8), ("Pine", 132, 161, 50, .85), ("Rock", 131, 134, 0, .9), ("Bush", 128, 184, 10, 1), ("Mushroom", 131, 80, 0, .8), ("Flowers", 131, 196, 0, 1),
    ("Autumn", 86, 226, 0, .9), ("Bush", 104, 222, 70, 1), ("Flowers", 114, 220, 20, 1), ("Bush", 24, 243, 0, .8), ("Flowers", 44, 244, 0, 1),
])

FREE = ("Bridge", "GiantTree", "Ring", "Bunting")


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
    rows = [(*r[:5],) for r in PLACES] + [("PenGold", *p, 1) for p in PENS]
    rows = [r for r in rows if r[0] not in FREE]
    boxs = [corners(size[n], x, z, yaw, s) for n, x, z, yaw, s in rows]
    for i in range(len(rows)):
        for k in range(i):
            if clash(boxs[i], boxs[k]):
                bad.append((rows[i][:3], rows[k][:3]))
        if rows[i][0][:6] in ("Portal", "GateMe"):
            continue
        for x, z in boxs[i]:
            if f.at(x, z) > 3 or f.at(x, z) < 0:
                bad.append((rows[i][:3], "ground", f.at(x, z)))
                break
    return bad


# what stops a player: boxes in the prop's own space (centre x, y, z, size x, y, z); "all" = the whole bounding box
SOLID = dict(
    Oak=[(0, 8, 0, 4, 16, 4)], Cherry=[(0, 8, 0, 4, 16, 4)], Autumn=[(0, 8, 0, 4, 16, 4)], Pine=[(0, 8, 0, 4, 16, 4)], GiantTree=[(0, 20, 0, 16, 40, 16)],
    ShopGloves="all", ShopTrade="all", LedgerPen="all", LedgerBest="all", LedgerLuck="all", Rock="all", Hay="all", Barn="all", Windmill="all", Tent="all", Fence="all", Signpost="all", Bench="all",
    PortalSavanna="all", PortalJungle="all", PortalSnow="all", PortalDino="all", PortalMoon="all", Cannon="all", Lantern=[(0, 7, 0, 2, 14, 2)], Mushroom="all",
    Podium=[(0, .4, 0, 25.6, .8, 25.6), (0, 1.2, 0, 19, 2.4, 19), (0, 2, 0, 15.6, 4, 15.6)], GateMeadow=[(35.4, 14, 0, 8, 28, 8), (-35.4, 14, 0, 8, 28, 8)], Ferris=[(0, 18, 0, 34, 36, 12)],
    Bridge=[(0, y - 1, z, 12, 2, 7.6) for z, y in ((-20, 2.2), (-13, 4.6), (-6.4, 6.6), (0, 7.4), (6.4, 6.6), (13, 4.6), (20, 2.2))],
    PenGold=[(24.6, 5, 0, 1, 10, 43), (-24.6, 5, 0, 1, 10, 43), (0, 5, 21.2, 50, 10, 1), (17, 5, -21.2, 15.6, 10, 1), (-17, 5, -21.2, 15.6, 10, 1)],
)


def solids(f, size):
    out = []
    for r in list(PLACES) + [("PenGold", *p, 1) for p in PENS]:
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
            if line[i] - nb[i] >= 10 and line[i] > 13:
                k = i
                while k + 1 < n and line[k + 1] == line[i] and line[k + 1] - nb[k + 1] >= 10:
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
    skip = lambda x: abs(x - FALL[0]) < FALL[1] + 7
    for k in range(12, nz - 1):
        z = f.z0 + (k + 1) * 2
        run(H[:, k + 1], H[:, k], lambda n, c, y: None if skip(f.x0 + c) else out.append((n, round(f.x0 + c, 1), y, z, 0)))
    for k in range(4, 14):
        z = f.z0 + (k + 1) * 2
        run(H[:, k], H[:, k + 1], lambda n, c, y: out.append((n, round(f.x0 + c, 1), y, z, 180)))
    for i in range(nx - 1):
        x = f.x0 + (i + 1) * 2
        lo, hi = H[i], H[i + 1]
        if x > 100:
            run(hi[11:], lo[11:], lambda n, c, y: out.append((n, x, y, round(f.z0 + 22 + c, 1), 90)))
        if x < -100:
            run(lo[11:], hi[11:], lambda n, c, y: out.append((n, x, y, round(f.z0 + 22 + c, 1), -90)))
    return out


def woods(f):
    """trees on the plateau"""
    r = np.random.RandomState(11)
    out = []
    for _ in range(1600):
        x, z = r.uniform(-174, 174), r.uniform(12, 334)
        h = f.at(x, z)
        if h < 20 or min(f.at(x + a, z + b) for a in (-5, 5) for b in (-5, 5)) < h or abs(x - FALL[0]) < 22 and z > 300:
            continue
        if any((x - a[1]) ** 2 + (z - a[3]) ** 2 < 17 ** 2 for a in out):
            continue
        n = ("Pine", "Pine", "Oak", "Cherry", "Autumn")[r.choice(5, p=(.3, .22, .3, .1, .08))]
        out.append((n, round(x, 1), h, round(z, 1), int(r.uniform(0, 360)), round(r.uniform(.9, 1.25), 2)))
    return out


def layout(f):
    """every static prop as (name, x, y, z, yaw, scale)"""
    rows = [(r[0], r[1], r[5] if len(r) > 5 else f.at(r[1], r[2]), r[2], r[3], r[4]) for r in PLACES]
    rows += [(n, x, y, z, yaw, 1) for n, x, y, z, yaw in drapes(f)]
    return rows + woods(f)


if __name__ == "__main__":
    import sys
    import time
    import props1
    import props2
    import props3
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
    rows = layout(f)
    names = {r[0] for r in rows} | {"PenWood", "PenWhite", "PenGold", "Balloon", "PadOn"}
    models = {n: allp[n]() for n in names}
    size = shapes(models)
    for x in audit(f, size):
        print("CLASH", x)
    print("tris", [len(m["I"]) // 3 for m in ms], "boxes", len(b), "solids", len(solids(f, size)), "props", len(rows), round(time.time() - t, 1))
    for n, m in models.items():
        vox.write_glb(f"{TMP}/glb/V_{n}.glb", m.mesh())
    items = [dict(glb=p, cf=cf())]

    def put(n, x, y, z, yaw, sc):
        items.append(dict(glb=f"{TMP}/glb/V_{n}.glb", cf=cf(x, y, z, math.radians(yaw)), scale=sc))
    for r in rows:
        put(*r)
    for i, (x, z, yaw) in enumerate(PENS):
        put(("PenWood", "PenWhite", "PenGold")[i % 3], x, 0, z, yaw, 1)
    put("Balloon", 30, 58, 236, 0, 1)
    parts = [dict(t="box", s=[146, 1, 76], c=[0, -1.4, 280, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=[.18, .77, .85], a=.25), dict(t="box", s=[18, 30, 1], c=[FALL[0], 13, BACK + 3.4, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=[.6, .92, .98])]
    views = [("h1", (0, 13, 100), (0, 6, 20), 70), ("h2", (0, 40, 60), (0, 0, 200), 70), ("h3", (0, 12, 196), (-6, 16, 290), 70), ("h4", (-150, 190, -60), (0, 0, 150), 60),
             ("h5", (-30, 10, 74), (-90, 4, 100), 70), ("h6", (20, 10, 60), (110, 12, 20), 70)]
    if len(sys.argv) > 2:
        views = [v for v in views if v[0] in sys.argv[2:]]
    scenes = [dict(name="hub_" + n, w=1100, h=640, items=items, parts=parts, cam=dict(p=list(a), t=list(c), fov=v), shadow=300, focus=[0, 0, 150], fog=[500, 1500]) for n, a, c, v in views]
    shoot(scenes, TMP)
    from PIL import Image
    S = Image.new("RGB", (2200 if len(views) > 1 else 1100, 640 * ((len(views) + 1) // 2)))
    for i, s in enumerate(scenes):
        S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % 2 * 1100, i // 2 * 640))
    S.save(sys.argv[1])
    print(round(time.time() - t, 1))
