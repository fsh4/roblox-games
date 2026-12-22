"""The fair valley in front of the Meadow road (z from 0 to 240) and its walk-on boxes."""
import math

import numpy as np

from chunks import BIOMES, canon, smooth, tones
from terrain import Field, fbm, voronoi
from vox import mix, mul, pack

POND = (62, 110, 37, 38)
ISLE = (64, 110, 18)
PLAZA = (0, 68, 27)
GATES = dict(Savanna=(-66, 56, 100), Jungle=(-74, 96, 78), Snow=(-58, 136, 48), Dino=(-20, 160, 14), Moon=(22, 166, -12))


def seg(X, Z, a, b):
    ax, az, bx, bz = *a, *b
    dx, dz = bx - ax, bz - az
    t = np.clip(((X - ax) * dx + (Z - az) * dz) / (dx * dx + dz * dz), 0, 1)
    return np.sqrt((X - ax - dx * t) ** 2 + (Z - az - dz * t) ** 2)


def hub():
    f = Field(-136, 136, 0, 256)
    X0, Z0 = f.X.astype(float), f.Z.astype(float)
    X, Z = X0.copy(), Z0.copy()

    def shape(x, z):
        return (np.abs(x / 104) ** 4 + np.abs((z - 92) / 104) ** 4) ** .25
    e = shape(X, Z)
    far, mid = e > 1.08, (e > .9) | (Z0 < 24)
    X = np.where(far, np.floor(X / 8) * 8 + 4, np.where(mid & (np.abs(X) > 28), np.floor(X / 4) * 4 + 2, X))
    Z = np.where(far, np.floor(Z / 8) * 8 + 4, np.where(mid & (np.abs(X) > 28), np.floor(Z / 4) * 4 + 2, Z))
    e = shape(X, Z)
    n1, n2 = fbm(X, Z, 60, 3), fbm(X, Z, 24, 8)
    cell, _ = voronoi(X, Z, 19, 4)
    cell2, _ = voronoi(X, Z, 9, 6)
    q = e + (n1 - .5) * .16
    ramp = np.interp(q, [0, .84, .92, .97, 1.02, 1.1, 1.25, 1.5], [0, 0, 3, 8, 24, 34, 46, 62])
    back = np.clip((Z - 150) / 90, 0, 1)
    h = ramp + np.where(ramp > 10, (cell - .3) * (16 + 46 * back) + (cell2 - .5) * 4, 0)
    # joint with the road
    A = np.where(np.abs(X0) < 28, np.abs(X0), np.maximum(np.abs(X), 28))
    w = smooth((Z - 6) / 26)
    h = np.where(Z < 34, canon(A) * (1 - w) + np.where(A < 26, 0, np.maximum(h, np.interp(A, [26, 60, 80, 96], [0, 2, 10, 30]))) * w, h)
    # soft lawns
    path = np.minimum.reduce([seg(X0, Z0, (0, 0), (0, 60)) - 12, np.sqrt((X0 - PLAZA[0]) ** 2 + (Z0 - PLAZA[1]) ** 2) - PLAZA[2] + 6] +
                             [seg(X0, Z0, PLAZA[:2], g[:2]) - 1 for g in GATES.values()])
    n4 = fbm(np.floor(X0 / 6) * 6, np.floor(Z0 / 6) * 6, 24, 8)
    lawn = np.clip((path - 12) / 10, 0, 1) * np.where(n4 > .56, 1, 0) + np.clip((path - 16) / 8, 0, 1) * np.where(n4 > .64, 1, 0)
    h = np.where(ramp < 1, np.where(Z0 > 30, np.round(lawn), h), h)
    for x, z, r, k in ((82, 30, 15, 4), (52, 176, 24, 3), (-74, 172, 25, 2)):
        d = np.sqrt((X0 - x) ** 2 + (Z0 - z) ** 2)
        h = np.where(d < r, np.where(h < 14, k, h), np.where(d < r + 4, np.where(h < 14, np.maximum(np.minimum(h, k), k - 1), h), h))
        h = np.where((d >= r + 4) & (d < r + 8) & (h < 14), np.maximum(h, k - 2), h)
    # pond, stream channel and the isle
    pd = np.sqrt(((X0 - POND[0]) / POND[2]) ** 2 + ((Z0 - POND[1]) / POND[3]) ** 2) + (n2 - .5) * .22
    bank = (pd >= 1) & (pd < 1.13)
    h = np.where(bank & (h < 12), 0, h)
    pond = pd < 1
    h = np.where(pond & (h < 14), -4, h)
    fall = (X0 > 92) & (np.abs(Z0 - 110) < 9)
    h = np.where(fall & (X0 < 104), -4, np.where((X0 >= 104) & (np.abs(Z0 - 110) < 7), 30, h))
    pond = pond | (fall & (X0 < 104))
    lip = (X0 >= 104) & (np.abs(Z0 - 110) >= 7) & (np.abs(Z0 - 110) < 15)
    h = np.where(lip, np.maximum(h, 34), h)
    di = np.sqrt((X0 - ISLE[0]) ** 2 + (Z0 - ISLE[1]) ** 2) + (n2 - .5) * 4
    isle = di < ISLE[2]
    h = np.where(isle, np.where(di < ISLE[2] - 5, 2, 1), h)
    pond = pond & ~isle
    H = np.where(h > 13, np.round(h / 3) * 3, np.round(h)).astype(int)
    f.H = H
    s = BIOMES["Meadow"]
    g = [pack(c) for c in s["ground"]]
    n3 = fbm(X0, Z0, 26, 9, 2)
    T = np.where(n3 < .42, g[1], np.where(n3 > .62, g[2], g[0]))
    rnd = np.sin(X0 * 91.7 + Z0 * 47.3) * 43758.5453
    rnd = rnd - np.floor(rnd)
    for i, c in enumerate(s["spots"]):
        T = np.where((path > 16) & (H < 12) & (n2 > .5) & (rnd > .975 - i * .01) & (rnd <= .985 - i * .01), pack(c), T)
    rock = H > 13
    snow = H > 62 + (cell2 - .5) * 10
    T = np.where(rock, np.where(cell2 > .5, pack(s["cap"][0]), pack(s["cap"][1])), T)
    T = np.where(snow, pack("ffffff"), T)
    r0, r1, re = [pack(c) for c in s["road"]]
    wob = np.sin(X0 * .31 + Z0 * .17) * .9
    way = np.minimum.reduce([seg(X0, Z0, PLAZA[:2], v[:2]) - 7 for v in GATES.values()] + [seg(X0, Z0, PLAZA[:2], (18, 108)) - 5]) + wob
    low = (H < 3) & ~pond & ~isle
    T = np.where(low & (way < 1), re, T)
    T = np.where(low & (way < -1), np.where(n3 > .56, r1, r0), T)
    # the road stays 40 wide up to the plaza
    rd = np.where(Z0 < 56, np.abs(X0), 99)
    T = np.where((rd < 22) & (rd >= 20), re, T)
    T = np.where(rd < 20, np.where(n3 > .56, r1, r0), T)
    d = np.sqrt((X0 - PLAZA[0]) ** 2 + (Z0 - PLAZA[1]) ** 2)
    an = np.floor(np.arctan2(Z0 - PLAZA[1], X0 - PLAZA[0]) / (math.pi / 12)) % 2
    T = np.where(d < 27, pack("d9a765"), T)
    T = np.where(d < 25, pack("fbe7bd"), T)
    T = np.where(d < 19, np.where(an == 0, pack("fbe7bd"), pack("ffb3cf")), T)
    T = np.where(d < 12, pack("fbe7bd"), T)
    T = np.where(bank & (H < 12) & ~isle & (way > 1), pack(s["shore"]), T)
    T = np.where(pond, pack(mul(s["water"], .72)), T)
    T = np.where(isle & (di > ISLE[2] - 3), pack(s["shore"]), T)
    T = np.where((X0 >= 104) & (np.abs(Z0 - 110) < 7), pack(s["water"]), T)
    f.top = T
    f.lip = np.where(snow, 3, 1)
    f.side = np.where(rock, 1, 0)
    sides = [tones(s["dirt"], 5, 4, 2), tones(s["rock"], 2, 4, 6)]
    return f, sides


def split(f, sides):
    """four meshes so that far quarters can be culled"""
    out = []
    mx, mz = f.nx // 2, f.nz // 2
    whole = f.mesh("Ground", sides)
    P = whole["P"].reshape(-1, 4, 3)
    c = P.mean(1)
    N = whole["N"].reshape(-1, 4, 3)
    C = whole["C"].reshape(-1, 4, 3)
    U = whole["U"].reshape(-1, 4, 2)
    q = (c[:, 0] > 0).astype(int) + 2 * (c[:, 2] > 116)
    for k in range(4):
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


# name, x, z, yaw degrees, scale; y comes from the ground
PLACES = [
    ("GateMeadow", 0, 3, 0, 1), ("GiantTree", 64, 110, 0, 1), ("Bridge", 30, 108, 90, .8), ("Ferris", 52, 178, -20, 1), ("Tent", -74, 172, 30, 1),
    ("Stall", 35, 19, 112, 1), ("Cannon", -31, 15, 0, 1), ("Board", -36, 40, -112, .9), ("Board", 37, 47, 112, .9), ("Podium", 0, 78, 0, .8), ("Windmill", 82, 30, 35, 1),
    ("Lamp", -23, 30, 0, 1), ("Lamp", 23, 30, 0, 1), ("Lamp", -23, 58, 0, 1), ("Lamp", 23, 58, 0, 1), ("Lamp", -17, 90, 0, 1), ("Lamp", 17, 90, 0, 1),
    ("Bench", -14, 94, 20, 1), ("Bench", 8, 97, -8, 1), ("Bench", 47, 144, 0, 1),
    ("Cherry", -44, 24, 0, 1), ("Oak", -52, 34, 40, .9), ("Autumn", -88, 76, 0, 1), ("Oak", -92, 118, 90, 1), ("Cherry", -40, 150, 0, .9), ("Autumn", 26, 142, 0, .95), ("Oak", 88, 56, 20, 1), ("Cherry", 58, 30, 70, 1),
    ("Autumn", 70, 48, 160, .85), ("Cherry", -42, 84, 0, .8), ("Oak", -46, 112, 0, .85), ("Pine", 90, 160, 0, 1), ("Pine", 84, 168, 60, .85), ("Pine", -92, 138, 0, 1), ("Pine", -46, 176, 0, .9), ("Pine", 14, 186, 0, 1), ("Oak", -4, 186, 0, .9),
    ("Bush", -40, 46, 0, 1), ("Bush", 46, 40, 0, 1), ("Bush", -36, 100, 30, 1), ("Bush", 20, 126, 0, 1), ("Bush", 40, 66, 0, .9), ("Bush", -60, 78, 0, 1),
    ("Rock", 34, 80, 20, .7), ("Rock", 92, 88, 0, 1), ("Rock", 90, 134, 50, 1.1), ("Rock", -84, 40, 0, 1.1), ("Rock", 56, 148, 80, .8),
    ("Flowers", 54, 100, 0, 1), ("Flowers", 74, 98, 90, 1), ("Flowers", 52, 118, 30, 1), ("Flowers", -28, 64, 0, 1), ("Flowers", 29, 64, 90, 1), ("Flowers", -30, 74, 40, 1), ("Flowers", 28, 90, 0, 1), ("Flowers", -26, 118, 0, 1), ("Flowers", 66, 40, 0, 1),
    ("Mushroom", 80, 116, 0, .9), ("Mushroom", 76, 122, 60, .6), ("Mushroom", -86, 60, 0, 1), ("Hay", 74, 44, 20, 1), ("Hay", 30, 33, 70, 1), ("Hay", -26, 8, 15, 1),
    ("Bunting", -23, 44, 90, .61, 13), ("Bunting", 23, 44, 90, .61, 13), ("Bunting", 0, 90, 0, .74, 12.6), ("Fence", 62, 22, 90, 1), ("Fence", 62, 34, 90, 1), ("Fence", -44, 62, 100, 1),
]


if __name__ == "__main__":
    import sys
    import time
    import props1
    import props2
    import vox
    from sheet import TMP, cf, shoot
    t = time.time()
    f, sides = hub()
    ms = split(f, sides)
    p = TMP + "/glb/W_Hub.glb"
    vox.write_glb(p, ms)
    b = boxes(f)
    print("tris", [len(m["I"]) // 3 for m in ms], "boxes", len(b), round(time.time() - t, 1))
    allp = dict(props1.ALL, **props2.ALL)
    items = [dict(glb=p, cf=cf())]
    done = {}

    def put(n, x, z, yaw, sc, y=None):
        if n not in done:
            q = f"{TMP}/glb/P_{n}.glb"
            m = allp[n]()
            vox.write_glb(q, m.mesh())
            done[n] = (q, m)
        q, m = done[n]
        yy = f.at(x, z) if y is None else y
        items.append(dict(glb=q, cf=cf(x, yy, z, math.radians(yaw)), scale=sc))
    for a in PLACES:
        put(*a)
    for w, (x, z, yaw) in GATES.items():
        put("Gate" + w, x, z, yaw, .52)
    put("Balloon", 22, 128, 0, 1, 46)
    parts = [dict(t="box", s=[88, 1, 90], c=[64, -1.5, 110, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=[.18, .77, .85], a=.25), dict(t="box", s=[2, 36, 14], c=[104, 14, 110, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=[.5, .88, .95])]
    views = [("h1", (0, 15, 66), (0, 6, 10), 70), ("h2", (-10, 14, 30), (40, 14, 120), 70), ("h3", (30, 16, 40), (-50, 6, 110), 70), ("h4", (-110, 120, -10), (0, 0, 100), 60)]
    if len(sys.argv) > 2:
        views = [v for v in views if v[0] in sys.argv[2:]]
    scenes = [dict(name="hub_" + n, w=1100, h=640, items=items, parts=parts, cam=dict(p=list(a), t=list(c), fov=v), shadow=230, focus=[0, 0, 90], fog=[300, 1100]) for n, a, c, v in views]
    shoot(scenes, TMP)
    from PIL import Image
    S = Image.new("RGB", (2200 if len(views) > 1 else 1100, 640 * ((len(views) + 1) // 2)))
    for i, s in enumerate(scenes):
        S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % 2 * 1100, i // 2 * 640))
    S.save(sys.argv[1])
    print(round(time.time() - t, 1))
