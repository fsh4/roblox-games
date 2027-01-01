"""The lobby field behind the Meadow road (z from 0 to 304): road gate, both shops and the tunnels in the front wall, six pens in one row, a waterfall between them, the fair on the hill."""
import math

import numpy as np

from chunks import BIOMES, canon, snap, tiles
from props4 import BOARD, DEEP, FLOOR, GAP, WIDE
from props3 import PAW
from terrain import CELL, Field, fbm
from vox import hash3, mix, mul, pack

SIDE, BACK, HILL = 216, 220, 16
WIDTH, LONG = 272, 304
FRONT = 120
STEP = 70
LINE = 17
CREEK = (208, 216)
BASIN = (0, 210, 19, 11)
FALL = (0, 10)
CIRCLE = (0, 72, 18)
# pen fronts: centre x, z, yaw; the gate looks along -z. The first pens given out are the ones next to the road
PENS = [(s * (STEP * k + 38), FRONT, 0) for k in range(3) for s in (-1, 1)]
GATES = dict(City=(-93, 25, 180), Savanna=(-120, 25, 180), Jungle=(-147, 25, 180), Reef=(-174, 25, 180), Rift=(-201, 25, 180),
             Snow=(93, 25, 180), Dino=(114.6, 25, 180), Toy=(136.2, 25, 180), Moon=(157.8, 25, 180), Myth=(179.4, 25, 180), Story=(201, 25, 180))
GATE = .72
SHOP = .74
# walk-in frames in front of the counters: x, z, half width, half depth
SPOTS = dict(Gloves=(-62, 42.6, 8, 5), Trade=(62, 42.6, 8, 5))

LAWN = ("41d01d", "36ba17")
PATH = ("ffe2a0", "f9d68c")
EDGE = "e0a94e"
ROCK = ("a05f43", "8a4f37")
STONES = ("8f96b2", "a2a9c2")
LEAF = ("4fd824", "3fcb1c")
# falling strips: x, width, distance in front of the cliff, colour
FALLS = ((-8.6, 2.6, .9, "9fe0ff"), (-6.5, 3, .6, "58c2ff"), (-3.5, 3, 1.1, "9fe0ff"), (-.75, 2.5, .7, "2aa8ff"), (2, 3, 1.3, "d6f3ff"), (4.75, 2.5, .8, "58c2ff"), (7, 2, 1.1, "9fe0ff"), (8.9, 2.2, .7, "58c2ff"))


def outside(x, z):
    """distance outside of the walkable field"""
    return np.maximum(np.abs(x) - SIDE, z - BACK)


def hub():
    f = Field(-WIDTH, WIDTH, 0, LONG)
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
    street = SIDE - 6
    ways = [np.maximum(a - 9, np.abs(Z - 72) - 48), np.maximum(a - street, np.abs(Z - 40) - 8), np.maximum(a - street, np.abs(Z - 110) - 6), cd - CIRCLE[2], np.maximum(a - 6, np.abs(Z - 156) - 44), np.sqrt(X ** 2 + (Z - 192) ** 2) - 11]
    way = np.minimum.reduce(ways)
    flat = (H == 0) & ~front
    T = np.where(flat & (way < 1.5), pack(EDGE), T)
    T = np.where(flat & (way < 0), np.where(tile, pack(PATH[0]), pack(PATH[1])), T)
    # the start circle: a paw, readable from the road side
    T = np.where(flat & (cd < 17), pack("fff1cc"), T)
    T = np.where(flat & (cd < 15.4), pack("f0c878"), T)
    u, v = np.floor((X - CIRCLE[0]) / 2) + 5, np.floor((Z - CIRCLE[1]) / 2) + 4
    pad = np.zeros(X.shape, bool)
    for r, row in enumerate(PAW):
        for c, ch in enumerate(row):
            if ch == "X":
                pad |= (u == c) & (v == r)
    T = np.where(flat & pad, pack("fff1cc"), T)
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
    q = (c[:, 0] > 0).astype(int) + 2 * np.clip((c[:, 2] // 102).astype(int), 0, 2)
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
    ("GateMeadow", 0, 6, 0, .85), ("ShopGloves", -62, 28.8, 180, SHOP), ("ShopTrade", 62, 28.8, 180, SHOP), *(("Zone", x, z, 0, 1) for x, z, _, _ in SPOTS.values()),
    ("Podium", -38, 70, 0, .62),
    ("LedgerBest", -209, 48, -90, .8), ("LedgerLuck", -209, 70, -90, .8), ("LedgerPen", -209, 92, -90, .8),
    ("Ferris", 116, 254, 12, 1.1),
    *((f"Portal{n}", x, z, yaw, GATE) for n, (x, z, yaw) in GATES.items()),
    ("Windmill", -136, 248, -16, 1.35), ("Barn", -72, 256, -8, 1.1), ("Hay", -100, 238, 20, .9), ("Hay", -44, 240, 70, .9), ("GiantTree", 0, 270, 0, .74),
    ("Cherry", -204, 236, 0, .8), ("Oak", 50, 246, 0, .8), ("Pine", -200, 270, 0, .9), ("Pine", 204, 270, 40, .7), ("Cherry", 204, 238, 0, .8), ("Oak", 176, 248, 0, .8), ("Oak", -178, 256, 30, .8),
    ("Flowers", -116, 228, 0, .9), ("Flowers", 34, 230, 40, .9), ("Bush", 66, 229, 0, .9), ("Bush", -56, 229, 0, .9),
    ("Foam", 0, 217, 0, 1.2, -2), ("Lily", -40, 212, 0, 1, -1.1), ("Lily", 47, 213, 70, .8, -1.1), ("Lily", -104, 211, 140, 1, -1.1), ("Lily", 107, 213, 210, .9, -1.1), ("Lily", 11, 204, 30, .7, -1.1),
    ("Reed", -31, 206.6, 0, 1), ("Reed", 32, 206.4, 90, 1), ("Reed", -86, 206.6, 0, 1), ("Reed", 87, 206.4, 0, 1), ("Reed", -146, 206.6, 0, 1), ("Reed", 147, 206.4, 0, 1), ("Reed", -194, 206.6, 0, 1), ("Reed", 193, 206.4, 0, 1), ("Lily", -170, 213, 20, 1, -1.1), ("Lily", 172, 211, 60, .9, -1.1),
    ("Bush", 64, 78, 0, .8), ("Flowers", 60, 56, 30, .9), ("Bench", 40, 54, 180, .8),
    ("Hay", 199.5, 81, 30, .8), ("Hay", 206, 78, 100, .7), ("Oak", 204, 94, 0, .75),
    # the potion corner: the stand itself is Potions.Site
    ("Zone", 191.5, 64, 90, 1), ("Lantern", 195, 53, 90, .7), ("Lantern", 195, 75, 90, .7), ("Oak", 178, 89, 0, .75), ("Oak", -175, 73, 0, .75), ("Bush", 190, 86, 40, .75), ("Bush", -184, 58, -40, .75), ("Flowers", 190, 79, 10, .9), ("Flowers", -188, 72, -10, .9),
] + both([
    ("Lantern", 22, 102, 0, .7), ("Lantern", 58, 102, 0, .7), ("Lantern", 88, 102, 0, .7), ("Lantern", 128, 102, 0, .7), ("Lantern", 158, 102, 0, .7), ("Lantern", 27, 51, 180, .7), ("Lantern", 106.5, 40, 180, .7), ("Lantern", 133.5, 40, 180, .7), ("Lantern", 160.5, 40, 180, .7),
    ("Oak", 122, 64, 0, .8), ("Oak", 76, 82, 0, .7), ("Bench", 70, 64, 90, .8), ("Bench", 98, 74, 0, .8), ("Flowers", 106, 58, 0, .9), ("Bush", 132, 84, 30, .8), ("Rock", 60, 90, 0, .5), ("Flowers", 60, 74, 50, .8), ("Flowers", 142, 62, 30, .9), ("Bush", 146, 76, 0, .7), ("Flowers", 160, 62, 60, .9), ("Rock", 160, 86, 20, .5),
    # the strips between the pens
    *((n, x + d, z + e, yaw, s) for x in (73, 143) for n, d, z, e, yaw, s in (
        ("Lantern", 0, FRONT, 0, 180, .7), ("Bush", -4, FRONT, 12, 0, .75), ("Flowers", 4, FRONT, 14, 20, .8), ("Pine", 0, FRONT, 28, 0, .7), ("Bush", 4, FRONT, 44, 40, .8), ("Oak", 0, FRONT, 58, 0, .6))),
    # the walk to the waterfall
    ("Lantern", 10.4, 130, 90, .7), ("Flowers", 12.2, 142, 0, .7), ("Bush", 12.4, 152, 30, .65), ("Lantern", 10.4, 163, 90, .7), ("Bench", 13.4, 191, 90, .8),
])

FREE = ("Bridge", "GiantTree", "Bunting", "Lily", "Reed", "Foam")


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
    size = dict(size, Gym=(-9.5, 9.5, 0, 9, -9.5, 9.5))
    rows += [("Gym", x, z - 25, yaw, 1) for x, z, yaw in PENS]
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
    PortalSavanna="all", PortalJungle="all", PortalSnow="all", PortalDino="all", PortalMoon="all", PortalCity="all", PortalReef="all", PortalToy="all", PortalMyth="all", PortalRift="all", PortalStory="all", Cannon="all", Lantern=[(0, 7, 0, 2, 14, 2)], Mushroom="all",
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


def craters(f, size, reach=7.5, most=20):
    """bare flat lawn where a meteor may land: no prop, pen, path or slope within reach"""
    lawn = np.isin(f.top, [pack(c) for c in LAWN])
    rows = [(*r[:5],) for r in PLACES if r[0] not in ("Bunting", "Foam")] + [(f"Pen{len(DEEP)}", *p, 1) for p in PENS]
    boxs = [corners(size[n], x, z, yaw, s, 0) for n, x, z, yaw, s in rows] + [corners((-10, 10, 0, 9, -10, 10), x, z - 25, yaw, 1, 0) for x, z, yaw in PENS]
    boxs.append(corners((-26, 26, 0, 9, -26, 26), CIRCLE[0], CIRCLE[1], 0, 1, 0))
    out = []
    cells = [(float(x), float(z)) for x, z in zip(f.X.ravel(), f.Z.ravel())]
    order = np.random.RandomState(5).permutation(len(cells))
    turn = [(math.cos(a) * r, math.sin(a) * r) for r in (3, 6, reach) for a in np.linspace(0, 2 * math.pi, 12, endpoint=False)]
    flat = lawn.ravel()

    def bare(x, z):
        i, k = int((x - f.x0) // CELL), int((z - f.z0) // CELL)
        return 0 <= i < f.nx and 0 <= k < f.nz and bool(lawn[i, k])

    for n in order:
        x, z = cells[n]
        if not flat[n] or len(out) >= most or z < LINE + 14:
            continue
        h = f.at(x, z)
        if any(f.at(x + a, z + b) != h or not bare(x + a, z + b) for a, b in turn):
            continue
        if any((x - a) ** 2 + (z - b) ** 2 < 20 ** 2 for a, _, b in out):
            continue
        me = corners((-reach, reach, 0, 9, -reach, reach), x, z, 0, 1, 0)
        if any(clash(me, b) for b in boxs):
            continue
        out.append([round(x, 1), round(float(h), 2), round(z, 1)])
    hills = 0
    for n in order:
        x, z = cells[n]
        h = f.at(x, z)
        if hills < 24 and h >= 16 and abs(x) < 240 and z > LINE and all(f.at(x + a, z + b) == h for a, b in turn) and not any((x - a) ** 2 + (z - b) ** 2 < 34 ** 2 for a, _, b in out):
            out.append([round(x, 1), round(float(h), 2), round(z, 1)])
            hills += 1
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
        if x > SIDE - 2:
            run(hi[11:], lo[11:], lambda n, c, y: out.append((n, x, y, round(f.z0 + 22 + c, 1), 90)))
        if x < 2 - SIDE:
            run(lo[11:], hi[11:], lambda n, c, y: out.append((n, x, y, round(f.z0 + 22 + c, 1), -90)))
    return out


def woods(f):
    """trees on the plateau"""
    r = np.random.RandomState(11)
    out = []
    for _ in range(3000):
        x, z = r.uniform(8 - WIDTH, WIDTH - 8), r.uniform(12, LONG - 8)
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
    import stands
    import props4
    import props6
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
    allp.update(stands.ALL)
    allp.update(props4.ALL)
    allp.update({k: v for k, v in props6.ALL.items() if k[:6] == 'Portal'})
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
    put("Balloon", 44, 72, 260, 0, .9)
    water = [.16, .66, 1]
    parts = [dict(t="box", s=[SIDE * 2, 1, 8], c=[0, -1.2, 212, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=water), dict(t="box", s=[38, 1, 22], c=[0, -1.2, 210, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=water)]
    for x, w, z, k in FALLS:
        parts.append(dict(t="box", s=[w, HILL + 1.4, 1], c=[x, HILL / 2 - 1.2, BACK - z, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=[int(k[q:q + 2], 16) / 255 for q in (0, 2, 4)]))
    views = [("hg", (0, 60, 130), (0, 6, 24), 100), ("h1", (0, 14, 98), (0, 6, 24), 70), ("h2", (0, 14, 50), (0, 6, 140), 70), ("h4", (0, 235, -100), (0, 0, 128), 62), ("h3", (-84, 66, 8), (12, 0, 164), 70),
             ("h5", (-110, 12, 84), (-180, 6, 68), 70), ("h6", (40, 10, 100), (80, 6, 34), 70), ("h7", (-38, 12, 96), (-38, 3, 148), 65), ("h8", (20, 12, 104), (48, 4, 60), 65), ("h9", (0, 8, 160), (0, 9, 222), 70), ("h0", (40, 34, 200), (116, 44, 254), 70)]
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
