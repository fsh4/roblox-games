"""The lobby field behind the Meadow road (z from 0 to 240): the road and the tunnels in front, shops and boards at the sides, eight pens in one row at the back, the fair on the hill behind them."""
import math

import numpy as np

from chunks import BIOMES, canon
from props4 import BOARD, DEEP, GAP, WIDE
from terrain import Field, fbm
from vox import hash3, mix, mul, pack

SIDE, BACK, HILL = 124, 160, 14
CREEK = (150, 158)
FALL = (0, 7)
CIRCLE = (0, 62, 15)
# pen fronts: centre x, z, yaw; the gate looks along -z
PENS = [(x, 96, 0) for x in (-15, 15, -45, 45, -75, 75, -105, 105)]
GATES = dict(Savanna=(-56, 25, 180), Jungle=(56, 25, 180), Snow=(-82, 25, 180), Dino=(82, 25, 180), Moon=(-108, 25, 180))
GATE = .72
# floor rings: standing on one opens its counter
SPOTS = dict(Gloves=(-101, 54), Trade=(101, 54), Cannon=(108, 45))

LAWN = ("7ddb52", "74d349")
YARD = ("a2e566", "99de5d")
PATH = ("f7e6bb", "f0dcab")
EDGE = "d9b980"
ROCK = ("9a8f8a", "8d827f", "a69b94", "948a86")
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
    """distance outside of the walkable field"""
    return np.maximum(np.abs(x) - SIDE, z - BACK)


def hub():
    f = Field(-176, 176, 0, 240)
    X, Z = f.X.astype(float), f.Z.astype(float)
    BX, BZ = np.floor(X / 8) * 8 + 4, np.floor(Z / 8) * 8 + 4
    n1 = fbm(BX, BZ, 40, 3)
    a, ba = np.abs(X), np.abs(BX)
    # sides rise in steps, the hill at the back is flat and carries the fair
    ds, db = ba - SIDE, BZ - BACK
    up = 2 * np.round(n1 * 3)
    side = np.select([a < SIDE, ds < 12, ds < 24, ds < 38], [0, 14, 20 + up, 27 + up], 33 + up)
    back = np.select([Z < BACK, db < 56, db < 66], [0, HILL, 22 + up], 28 + up)
    H = np.maximum(side, back)
    front = Z < 22
    mouth = np.select([a < 34, a < 40], [0, 8], 18 + 2 * np.round(n1 * 2))
    H = np.where(front, np.maximum(mouth, np.where(a > SIDE, side, 0)), H)
    H = np.where(Z < 8, np.where(a < 34, 0, np.where(a < 40, 4, canon(np.maximum(ba, 40)))), H)
    creek = (Z > CREEK[0]) & (Z < CREEK[1]) & (a < SIDE)
    H = np.where(creek, -2, H)
    spill = (a < FALL[1]) & (Z >= BACK) & (Z < BACK + 14)
    H = np.where(spill, HILL - 2, H)
    lips = (a >= FALL[1]) & (a < FALL[1] + 4) & (Z >= BACK) & (Z < BACK + 16) | (a < FALL[1]) & (Z >= BACK + 14) & (Z < BACK + 16)
    H = np.where(lips, HILL + 2, H)
    H = np.round(H).astype(int)
    f.H = H
    chk = (np.floor(X / 8) + np.floor(Z / 8)) % 2 == 0
    T = np.where(chk, pack(LAWN[0]), pack(LAWN[1]))
    # paving: one street along the tunnels, one along the pens, the start circle between them
    tile = (np.floor(X / 4) + np.floor(Z / 4)) % 2 == 0
    cd = np.sqrt((X - CIRCLE[0]) ** 2 + (Z - CIRCLE[1]) ** 2)
    ways = [np.maximum(a - 9, np.abs(Z - 58) - 36), np.maximum(a - 116, np.abs(Z - 39) - 6), np.maximum(a - 116, np.abs(Z - 88) - 5), cd - CIRCLE[2]]
    way = np.minimum.reduce(ways)
    flat = (H == 0) & ~front
    T = np.where(flat & (way < 1.5), pack(EDGE), T)
    T = np.where(flat & (way < 0), np.where(tile, pack(PATH[0]), pack(PATH[1])), T)
    an = np.floor(np.arctan2(Z - CIRCLE[1], X - CIRCLE[0]) / (math.pi / 8)) % 2
    T = np.where(flat & (cd < 13) & (cd > 8), np.where(an == 0, pack("ff8fbd"), pack("fff4dc")), T)
    T = np.where(flat & (cd < 8), pack("fff4dc"), T)
    for x, z, _ in PENS:
        k = (np.abs(X - x) < WIDE / 2) & (Z > z) & (Z < z + DEEP[-1])
        T = np.where(k, np.where(tile, pack(YARD[0]), pack(YARD[1])), T)
    # the road: sand, side lines, a start line of flags
    s = BIOMES["Meadow"]
    r0, r1, re = [pack(c) for c in s["road"]]
    road = (Z < 32) & (a < 30)
    T = np.where(road, re, T)
    T = np.where(road & (a < 28), np.where(fbm(X, Z, 26, 9, 2) > .56, r1, r0), T)
    flag = (Z >= 12) & (Z < 18) & (a < 28)
    T = np.where(flag, np.where((np.floor(X / 2) + np.floor(Z / 2)) % 2 == 0, pack("ffffff"), pack("2b2350")), T)
    T = np.where((H == 0) & (np.abs(Z - (CREEK[0] + CREEK[1]) / 2) < 6) & (a < SIDE), pack(s["shore"]), T)
    T = np.where(creek, pack(mul(s["water"], .8)), T)
    T = np.where(H > 0, np.where((np.floor(X / 8) + np.floor(Z / 8)) % 2 == 0, pack(LEAF[0]), pack(LEAF[1])), T)
    T = np.where(lips, pack(ROCK[2]), T)
    T = np.where(spill, pack(s["water"]), T)
    f.top = T
    f.lip = np.where((H > 13) & ~spill & ~lips, 2, 1)
    f.side = np.where(H > 3, 1, 0)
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
    q = (c[:, 0] > 0).astype(int) + 2 * np.clip((c[:, 2] // 80).astype(int), 0, 2)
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
    ("GateMeadow", 0, 6, 0, .85), ("ShopGloves", -114, 54, -90, .62), ("ShopTrade", 114, 54, 90, .62), *(("Ring", x, z, 0, .62) for x, z in SPOTS.values()),
    ("Cannon", 108, 30, 180, .8), ("LedgerBest", -120, 72, -90, .62), ("LedgerLuck", -120, 88, -90, .62), ("LedgerPen", 120, 72, 90, .62), ("Podium", 114, 88, 0, .5),
    *((f"Portal{n}", x, z, yaw, GATE) for n, (x, z, yaw) in GATES.items()),
    ("Signpost", 13, 46, 0, .75), ("Bush", -119, 33, 0, .8), ("Flowers", 119, 40, 0, .8),
    ("Windmill", -86, 186, -16, 1), ("Barn", -46, 194, -8, .85), ("Hay", -62, 178, 20, .9), ("Hay", -30, 180, 70, .9), ("GiantTree", 0, 198, 0, .5), ("Ferris", 78, 190, 14, .8),
    ("Cherry", -112, 176, 0, .75), ("Autumn", 34, 186, 0, .75), ("Pine", -112, 204, 0, .8), ("Pine", 114, 204, 40, .8), ("Cherry", 114, 178, 0, .75), ("Flowers", -70, 166, 0, .9), ("Flowers", 24, 168, 40, .9), ("Bush", 48, 167, 0, .9),
] + both([
    ("Lantern", 19, 81, 0, .7), ("Lantern", 63, 81, 0, .7), ("Lantern", 36, 47, 180, .7), ("Lantern", 69, 31, 180, .7), ("Lantern", 95, 31, 180, .7),
    ("Oak", 62, 64, 0, .62), ("Bench", 50, 64, 90, .8), ("Flowers", 66, 55, 0, .8), ("Bush", 73, 69, 30, .7), ("Rock", 54, 73, 0, .5), ("Flowers", 88, 72, 50, .8), ("Flowers", 40, 72, 20, .7),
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
    Podium=[(0, .4, 0, 25.6, .8, 25.6), (0, 1.2, 0, 19, 2.4, 19), (0, 2, 0, 15.6, 4, 15.6)], GateMeadow=[(35.4, 14, 0, 8, 28, 8), (-35.4, 14, 0, 8, 28, 8)], Ferris=[(0, 18, 0, 34, 36, 12)],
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
    for k in range(4, 11):
        z = f.z0 + (k + 1) * 2
        run(H[:, k], H[:, k + 1], lambda n, c, y: out.append((n, round(f.x0 + c, 1), y, z, 180)))
    for i in range(nx - 1):
        x = f.x0 + (i + 1) * 2
        lo, hi = H[i], H[i + 1]
        if x > 90:
            run(hi[11:], lo[11:], lambda n, c, y: out.append((n, x, y, round(f.z0 + 22 + c, 1), 90)))
        if x < -90:
            run(lo[11:], hi[11:], lambda n, c, y: out.append((n, x, y, round(f.z0 + 22 + c, 1), -90)))
    return out


def woods(f):
    """trees on the plateau"""
    r = np.random.RandomState(11)
    out = []
    for _ in range(1600):
        x, z = r.uniform(-168, 168), r.uniform(12, 232)
        h = f.at(x, z)
        if h < 14 or (h == HILL and z > BACK and abs(x) < SIDE) or min(f.at(x + a, z + b) for a in (-4, 4) for b in (-4, 4)) < h:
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
        items.append(dict(glb=f"{TMP}/glb/V_{n}.glb", cf=cf(x, y, z, math.radians(yaw)), scale=sc))
    for r in rows:
        put(*r)
    for i, (x, z, yaw) in enumerate(PENS):
        put(f"Pen{i % 7 + 1}", x, 0, z, yaw, 1)
    put("Balloon", 34, 62, 206, 0, .7)
    parts = [dict(t="box", s=[SIDE * 2, 1, 8], c=[0, -1.2, 154, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=[.18, .77, .85], a=.25), dict(t="box", s=[14, 16, 1], c=[FALL[0], 5, BACK - .5, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=[.6, .92, .98])]
    views = [("h1", (0, 14, 84), (0, 6, 20), 70), ("h2", (0, 14, 40), (0, 6, 120), 70), ("h4", (0, 190, -90), (0, 0, 96), 60), ("h3", (-60, 60, 10), (10, 0, 130), 70),
             ("h5", (-60, 12, 70), (-124, 6, 66), 70), ("h6", (40, 10, 70), (110, 8, 40), 70), ("h7", (-15, 12, 76), (-15, 3, 120), 65), ("h8", (45, 11, 78), (60, 3, 120), 65)]
    if len(sys.argv) > 2:
        views = [v for v in views if v[0] in sys.argv[2:]]
    scenes = [dict(name="hub_" + n, w=1100, h=640, items=items, parts=parts, cam=dict(p=list(a), t=list(c), fov=v), shadow=230, focus=[0, 0, 100], fog=[500, 1500]) for n, a, c, v in views]
    shoot(scenes, TMP)
    from PIL import Image
    S = Image.new("RGB", (2200 if len(views) > 1 else 1100, 640 * ((len(views) + 1) // 2)))
    for i, s in enumerate(scenes):
        S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % 2 * 1100, i // 2 * 640))
    S.save(sys.argv[1])
    print(round(time.time() - t, 1))
