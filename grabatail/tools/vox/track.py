"""The race track: road, barriers, bridges, tunnel and the land around it. Writes W_Race.glb and Data/RaceLand.luau.
python track.py            build
python track.py shots out  build and render views along the track"""
import math
import os
import sys

import numpy as np

import vox
from chunks import strata, tiles, tones
from terrain import Field, fbm, pack_quads, voronoi
from trackline import GAPS, line
from vox import mix, mul, pack, rgb

HERE = os.path.dirname(os.path.abspath(__file__))
L = line()
RING = 4
N = len(L["S"])
BANDS = 10
WIDE = 34 / BANDS
FINISH = L["Long"] - 190
SEA = -10
LAVA = -4
TUNNEL = (1484, 1848)
LAUNCH = 34

ROAD = dict(
    Meadow=("cf9a56", "c58f4b"), Canyon=("7f86a8", "767d9e"), River=("c08048", "b0723c"), Cave=("7782cc", "6c77c2"),
    Lava=("8c92b0", "8288a6"), Final=("5b86d8", "517ccf"),
)
EDGE = dict(
    Meadow=("ff4d4d", "ffffff"), Canyon=("a9582e", "e8b06a"), River=("b0713a", "8a5529"), Cave=("6a55d8", "35e8d0"),
    Lava=("4a4058", "ff8a2a"), Final=("ff4d4d", "ffffff"),
)
VERGE = dict(Meadow="58d93a", Canyon="f0a93c", River="4fcf6a", Cave="5a4a9a", Lava="5b5068", Final="58d93a")
UNDER = dict(Meadow="b87a45", Canyon="b5532c", River="8a5529", Cave="4a3c86", Lava="4a4058", Final="9aa8c8")


def spot(i):
    i = min(max(int(i), 0), N - 1)
    a = L["A"][i]
    return np.array((L["X"][i], L["Y"][i], L["Z"][i])), np.array((math.cos(a), 0, math.sin(a)))


def gapped(s):
    return any(a <= s < b for a, b in L["Gaps"])


def lifted(s):
    """is the road a bridge here"""
    return 1250 < s < 1392 or 1880 < s < 2868


class Quads:
    def __init__(self):
        self.q = []

    def add(self, p, c, uv=None, n=None):
        p = np.array(p, float)
        k = np.cross(p[1] - p[0], p[2] - p[0])
        k = k / max(np.linalg.norm(k), 1e-9)
        if n is not None and np.dot(k, n) < 0:
            p = p[::-1]
            uv = uv[::-1] if uv is not None else None
            k = -k
        if uv is None:
            ax = int(np.abs(k).argmax())
            u, w = ((2, 1), (0, 2), (0, 1))[ax]
            uv = np.stack((p[:, u] / 8, -p[:, w] / 8), 1)
        self.q.append((p, k, np.array(rgb(c), float), np.array(uv, float)))

    def box(self, lo, hi, c, skip=()):
        x0, y0, z0 = lo
        x1, y1, z1 = hi
        for name, p, n in (("x", [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (1, 0, 0)), ("X", [(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], (-1, 0, 0)),
                           ("y", [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], (0, 1, 0)), ("z", [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1)), ("Z", [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], (0, 0, -1))):
            if name not in skip:
                self.add(p, c if name == "y" else mul(c, .88), n=n)

    def mesh(self, name):
        return pack_quads(name, self.q)


def paint(s, b, look):
    """colour of one tile of the road; b 0..9 from left to right"""
    c = ROAD[look][(b // 2 + s // 8) % 2] if look != "River" else ROAD[look][(s // 4) % 2]
    mid = min(b, 9 - b)
    for a, _ in L["Gaps"]:
        d = a - s
        if 0 < d <= LAUNCH + 16:
            c = "ff8a2a" if ((d // 4) + mid) % 4 < 2 else "ffd23c"
    if 60 <= s < 68 or FINISH <= s < FINISH + 12:
        c = "ffffff" if (b + s // 4) % 2 else "2f2a3a"
    return c


def road(i0, i1, name):
    Q = Quads()
    for i in range(i0, i1, RING):
        if gapped(i):
            continue
        look = L["Look"][min(i, N - 1)]
        P0, R0 = spot(i)
        P1, R1 = spot(i + RING)
        for a, b in L["Gaps"]:
            if i + RING == a:
                P1 = spot(i)[0] * 2 - spot(i - RING)[0]
            if i == b:
                P0 = P0.copy()
                P0[1] = spot(i + RING)[0][1]
        s0, s1 = i / 8, (i + RING) / 8

        def at(u, y, end):
            P, R = (P1, R1) if end else (P0, R0)
            return P + R * u + np.array((0, y, 0))

        def strip(u0, y0, u1, y1, c, n):
            Q.add([at(u0, y0, 0), at(u1, y1, 0), at(u1, y1, 1), at(u0, y0, 1)], c, [(u0 / 8 + y0 / 8, -s0), (u1 / 8 + y1 / 8, -s0), (u1 / 8 + y1 / 8, -s1), (u0 / 8 + y0 / 8, -s1)], n)
        b = 0
        while b < BANDS:
            c = paint(i, b, look)
            e = b + 1
            while e < BANDS and paint(i, e, look) == c:
                e += 1
            strip(-17 + b * WIDE, 0, -17 + e * WIDE, 0, c, (0, 1, 0))
            b = e
        up = lifted(i)
        kerb = ("ff4d4d", "ffffff")[(i // 8) % 2] if look not in ("Cave", "River") else mul(ROAD[look][1], .82)
        edge = EDGE[look][(i // 8) % 2]
        deep = 4.5 if up else 5
        for sg in (-1, 1):
            out = R0 * sg
            strip(sg * 17, 0, sg * 17, .35, kerb, -out)
            strip(sg * 17, .35, sg * 18.6, .35, kerb, (0, 1, 0))
            strip(sg * 18.6, .35, sg * 21, .35, kerb if up else VERGE[look], (0, 1, 0))
            strip(sg * 21, .35, sg * 21, 2.6, mul(edge, .92), -out)
            strip(sg * 21, 2.6, sg * 22.6, 2.6, edge, (0, 1, 0))
            strip(sg * 22.6, 2.6, sg * 22.6, -deep if up else -deep, edge if up else mul(edge, .86), out)
        if up:
            strip(-22.6, -deep, 22.6, -deep, mul(UNDER[look], .7), (0, -1, 0))
        for end, near in ((0, i - RING), (1, i + RING)):
            if gapped(near) or near < 0 or near >= i1 and i1 >= N - 1:
                for lo, hi, c in ((-deep, 0, UNDER[look]),):
                    Q.add([at(-22.6, lo, end), at(22.6, lo, end), at(22.6, hi, end), at(-22.6, hi, end)], c, n=np.array((math.sin(L["A"][i]), 0, -math.cos(L["A"][i]))) * (1 if end else -1))
    return Q.mesh(name)


def columns(land):
    """what carries the bridges: one mesh"""
    Q = Quads()
    out = []
    for i in list(range(1910, 2700, 38)) + []:
        P, R = spot(i)
        for u in (-15, 15):
            p = P + R * u
            low = land(p[0], p[2]) - 2
            top = min(L["Y"][max(i - 8, 0)], L["Y"][min(i + 8, N - 1)], P[1]) - 4.4
            # no column through the road that runs below
            d = np.hypot(L["X"] - p[0], L["Z"] - p[2])
            j = np.where((d < 27) & (np.abs(np.arange(N) - i) > 120) & (L["Y"] < P[1] - 6))[0]
            if len(j):
                continue
            w = 3.2
            look = L["Look"][i]
            c = dict(River="a86a38", Lava="6b5f80", Final="6b5f80").get(look, "8a7a6a")
            Q.box((p[0] - w, low, p[2] - w), (p[0] + w, top - 2, p[2] + w), c, ("y",))
            Q.box((p[0] - w - 1.4, top - 2.4, p[2] - w - 1.4), (p[0] + w + 1.4, top, p[2] + w + 1.4), mul(c, 1.18))
            Q.box((p[0] - w - 1.4, low, p[2] - w - 1.4), (p[0] + w + 1.4, max(low + 5, 1), p[2] + w + 1.4), mul(c, 1.1))
            out.append((p[0], p[2]))
    return Q.mesh("Columns"), out


ARCH = [(-23, 0), (-24.5, 7), (-24, 14), (-20, 21), (-12, 26), (0, 28), (12, 26), (20, 21), (24, 14), (24.5, 7), (23, 0)]


def tunnel(i0, i1, name):
    Q = Quads()
    tone = ("5a479c", "64509f", "523f92", "6c58b4")
    glow = ("35e8d0", "ff74cf", "6fc8ff")
    step = 8
    for i in range(i0, i1, step):
        P0, R0 = spot(i)
        P1, R1 = spot(min(i + step, TUNNEL[1]))
        q = (i - TUNNEL[0]) // step
        puff = 1 + .035 * math.sin(q * 2.1), 1 + .035 * math.sin((q + 1) * 2.1)

        def at(k, end):
            u, y = ARCH[k]
            P, R = (P1, R1) if end else (P0, R0)
            return P + R * u * puff[end] + np.array((0, y * puff[end], 0))
        for k in range(len(ARCH) - 1):
            c = tone[(k * 3 + q * 5 + (k * q) % 3) % 4]
            if q % 5 == 2:
                c = glow[(q // 5) % 3]
            a, b = np.array(ARCH[k]), np.array(ARCH[k + 1])
            m = (a + b) / 2
            n = R0 * -m[0] + np.array((0, 14 - m[1], 0))
            w0 = sum(math.dist(ARCH[j], ARCH[j + 1]) for j in range(k)) / 8
            w1 = w0 + math.dist(a, b) / 8
            Q.add([at(k, 0), at(k + 1, 0), at(k + 1, 1), at(k, 1)], c, [(w0, -i / 8), (w1, -i / 8), (w1, -(i + step) / 8), (w0, -(i + step) / 8)], n)
    return Q.mesh(name)


def mouth(i, side):
    """the mountain wall around a tunnel end, with a stone frame"""
    Q = Quads()
    P, R = spot(i)
    F = np.array((math.sin(L["A"][i]), 0, -math.cos(L["A"][i]))) * side
    top, wide = 50, 44

    def at(u, y, f=0):
        return P + R * u + np.array((0, y, 0)) + F * f
    A = ARCH
    for k in range(len(A) - 1):
        (u0, y0), (u1, y1) = A[k], A[k + 1]
        s0, s1 = 1.16, 1.16
        for (r0, r1, f, c) in ((1, s0, 2, "8f7ad8" if k % 2 else "7c67c8"),):
            Q.add([at(u0 * r0, y0 * r0, f), at(u1 * r0, y1 * r0, f), at(u1 * r1, y1 * r1, f), at(u0 * r1, y0 * r1, f)], c, n=F)
            Q.add([at(u0, y0, 0), at(u1, y1, 0), at(u1, y1, f), at(u0, y0, f)], mul(c, .8), n=R * -(u0 + u1) + np.array((0, 14 - y0, 0)))
            Q.add([at(u0 * s1, y0 * s1, 0), at(u1 * s1, y1 * s1, 0), at(u1 * s1, y1 * s1, f), at(u0 * s1, y0 * s1, f)], mul(c, 1.12), n=R * (u0 + u1) + np.array((0, y0 - 10, 0)))
        o0 = (np.sign(u0) * wide if abs(u0) > 13 else u0 * 1.9, y0 if y0 < 15 else top)
        o1 = (np.sign(u1) * wide if abs(u1) > 13 else u1 * 1.9, y1 if y1 < 15 else top)
        Q.add([at(u0, y0), at(u1, y1), at(*o1), at(*o0)], "5a4a9a" if k % 2 else "544593", n=F)
    for sg in (-1, 1):
        Q.add([at(sg * 23, -5), at(sg * wide, -5), at(sg * wide, 0), at(sg * 23, 0)], "4a3c86", n=F)
    return Q.mesh("Mouth" + ("A" if side < 0 else "B"))


# ------------------------------------------------------------------ land
CELL = 4
LOOKS = ("Meadow", "Canyon", "River", "Cave", "Lava", "Final")
GROUND = dict(
    Meadow=dict(top=("4fcf2c", "47c526", "5edb38"), dirt=("37a51e", "2f9a18", "3fb025"), rock=("b97b4a", "a96c3e"), cap=("5edb38", "4fcf2c"), lip=1),
    Canyon=dict(top=("f6bd4a", "f0b03c", "fccb60"), dirt=("d9763c", "cc6a32", "e38448"), rock=("d9673a", "c9552a", "e8814a", "f0a066"), cap=("ffc65a", "f7b648"), lip=1),
    River=dict(top=("45cc62", "3cc058", "58d973"), dirt=("2fa24c", "289543", "38ae56"), rock=("8d97ad", "7f899f"), cap=("58d973", "45cc62"), lip=1),
    Cave=dict(top=("6a55b4", "614caa", "7762c2"), dirt=("4f3f92", "473888", "57469c"), rock=("5a4a9a", "4f408c"), cap=("7762c2", "6a55b4"), lip=1),
    Lava=dict(top=("5f5470", "564b67", "6b6080"), dirt=("463b55", "3e344c", "50455f"), rock=("4f4460", "453a55"), cap=("7a6d92", "6b6080"), lip=1),
    Final=dict(top=("4fcf2c", "47c526", "5edb38"), dirt=("37a51e", "2f9a18", "3fb025"), rock=("8f9cc4", "8290ba"), cap=("5edb38", "4fcf2c"), lip=1),
)


def near(X, Z):
    """distance, sample and side of the closest road piece for every cell"""
    d = np.full(X.shape, 1e9)
    j = np.zeros(X.shape, int)
    for i in range(0, N, 4):
        q = (X - L["X"][i]) ** 2 + (Z - L["Z"][i]) ** 2
        m = q < d
        d[m] = q[m]
        j[m] = i
    a = L["A"][j]
    side = np.cos(a) * (X - L["X"][j]) + np.sin(a) * (Z - L["Z"][j])
    return np.sqrt(d), j, side


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


class Land:
    def __init__(self):
        m = 120
        q = CELL * 50
        x0, z0 = math.floor((L["X"].min() - m) / q) * q, math.floor((L["Z"].min() - m) / q) * q
        x1, z1 = math.ceil((L["X"].max() + m) / q) * q, math.ceil((L["Z"].max() + m) / q) * q
        self.x0, self.z0 = x0, z0
        self.X, self.Z = np.meshgrid(np.arange(x0 + 2, x1, CELL, float), np.arange(z0 + 2, z1, CELL, float), indexing="ij")
        X, Z = self.X, self.Z
        D, J, U = near(X, Z)
        self.D, self.J, self.U = D, J, U
        S = L["S"][J]
        Y = np.minimum(np.minimum(L["Y"][J], L["Y"][np.maximum(J - 3, 0)]), L["Y"][np.minimum(J + 3, N - 1)])
        look = L["Look"][J]
        n1, n2, n3 = fbm(X, Z, 150, 3), fbm(X, Z, 60, 9), fbm(X, Z, 30, 21)
        cell, _ = voronoi(X, Z, 46, 5)
        flat = Y - 1.2
        out = np.clip((D - 27) / 70, 0, 1)
        H = np.zeros(X.shape)
        # farm hills: rolling, some sides fall away to the sea
        hills = flat + smooth(out * 1.25) * ((n1 - .42) * 110 + 5) + (n2 - .5) * 14 * np.clip((D - 30) / 25, 0, 1)
        # canyon: terraces and table mountains
        step = np.interp(D + (n2 - .5) * 22, [27, 33, 34, 46, 47, 60, 61, 78, 79, 130], [0, 0, 7, 7, 15, 15, 25, 25, 34, 34])
        mesa = flat + step * (.45 + .75 * n1) + np.where(D > 40, np.floor(cell * 4) * 4 - 4, 0)
        gorge = np.abs(X - (L["X"][1330] + (n3 - .5) * 10 + (Z - L["Z"][1330]) * .12)) < 44
        cliff = np.where(gorge, SEA - 4, flat + smooth(out * 1.2) * (18 + (n1 - .3) * 40) + np.where(D > 36, np.floor(cell * 3) * 5, 0))
        rise = np.clip((S - 1440) / 60, 0, 1) * np.clip((1890 - S) / 50, 0, 1)
        cave = flat + np.where(D < 28, 0, smooth((D - 26) / 14) * (24 + rise * 26) + (np.floor(cell * 4) * 5) * np.clip((D - 34) / 10, 0, 1))
        cave = np.where((S > TUNNEL[0] + 2) & (S < TUNNEL[1] - 2) & (D >= 25), np.maximum(cave, flat + 46 + np.floor(cell * 4) * 4 - D * .06), cave)
        # lava lake with rock islands and the volcano inside the loop
        loop = (L["S"] > 2150) & (L["S"] < 2560)
        self.core = (float(L["X"][loop].mean()), float(L["Z"][loop].mean()))
        r = np.hypot(X - self.core[0], Z - self.core[1]) + (n3 - .5) * 12
        isle = np.where(n2 + (n3 - .5) * .5 > .56, 1 + (n2 - .5) * 40, LAVA)
        rim = np.clip((D - 66) / 30, 0, 1)
        isle = np.where((D > 70) & (r > 100), np.maximum(isle, rim * (26 + 34 * n1)), isle)
        cone = np.where(r < 52, 4 + (52 - r) * 1.55, isle)
        cone = np.where(r < 14, 48, cone)
        lava = cone
        yard = flat + np.interp(D, [27, 34, 60, 100], [0, 0, 10, 26]) * (.5 + n1) + (n2 - .5) * 6 * np.clip((D - 34) / 20, 0, 1)
        self.look = np.where((look == "Final") & (S < 2838), "Lava", look)
        self.look = np.where((look == "Lava") & (S < 1876), "Cave", self.look)
        for name, h in dict(Meadow=hills, Canyon=mesa, River=cliff, Cave=cave, Lava=lava, Final=yard).items():
            H = np.where(self.look == name, h, H)
        # soft seams between two kinds of land, away from the road
        H = np.where((D < 27.5) & ~np.vectorize(lifted)(S), flat, H)
        self.hot = (self.look == "Lava") & (H <= LAVA + .5)
        self.hot |= (self.look == "Lava") & (r < 14)
        H = np.maximum(H, SEA - 4)
        H = np.where(D < 27.5, np.floor(H / 2) * 2, np.round(H / 2) * 2)
        H = np.where((D < 40) & (self.look != "Lava") & (self.look != "River") & (H < flat - 10), np.round((flat - 6) / 2) * 2, H)
        self.void = D > 104
        # nothing may stick into the upper road of the loop
        self.H = H.astype(int)
        self.paint(n3)

    def paint(self, n3):
        X, Z, H = self.X, self.Z, self.H
        chk = (np.floor(X / 8) + np.floor(Z / 8)) % 2 == 0
        T = np.zeros(X.shape, np.int64)
        self.side = np.zeros(X.shape, int)
        flat = L["Y"][self.J] - 1.2
        rnd = np.sin(X * 91.7 - Z * 47.3) * 43758.5453
        rnd = rnd - np.floor(rnd)
        for k, name in enumerate(LOOKS):
            g = GROUND[name]
            m = self.look == name
            a, b, c = [pack(v) for v in g["top"]]
            T = np.where(m, np.where(chk, a, np.where(n3 > .56, c, b)), T)
            high = m & (H > flat + 12)
            T = np.where(high, np.where(chk, pack(g["cap"][0]), pack(g["cap"][1])), T)
            tall = np.zeros(H.shape, bool)
            for ax, d in ((0, 1), (0, -1), (1, 1), (1, -1)):
                tall |= H - np.roll(H, d, ax) > 5
            self.side = np.where(m, k * 2 + (tall | (name in ("Canyon", "Cave", "Lava"))).astype(int), self.side)
        spot_ = (H < flat + 10) & (self.D > 30) & (self.look != "Lava") & (self.look != "Cave")
        T = np.where(spot_ & (rnd > .985), pack("ffffff"), T)
        T = np.where(spot_ & (rnd > .97) & (rnd <= .98) & (self.look != "Canyon"), pack("ff7fb0"), T)
        T = np.where((H <= SEA + 2) & ~self.hot, pack("f7dc9a"), T)
        T = np.where(self.hot, np.where(n3 > .55, pack("ffb02e"), pack("ff7a1a")), T)
        T = np.where((self.look == "Lava") & (H > 34) & ~self.hot, np.where(n3 > .66, pack("ff8a2a"), pack("7a6d92")), T)
        self.top = T

    def at(self, x, z):
        i = int(np.clip((x - self.x0) // CELL, 0, self.H.shape[0] - 1))
        k = int(np.clip((z - self.z0) // CELL, 0, self.H.shape[1] - 1))
        return float(self.H[i, k])

    def tiles(self):
        sides = []
        for name in LOOKS:
            g = GROUND[name]
            sides.append(tones(g["dirt"], 3, 8, 4))
            sides.append(strata(g["rock"], 3, 0) if name == "Canyon" else tiles(g["rock"], 4))
        q = 50
        out = []
        H = np.where(self.void, -999, self.H)
        for a in range(0, H.shape[0], q):
            for b in range(0, H.shape[1], q):
                if self.void[a:a + q, b:b + q].all():
                    continue
                f = Field(0, q * 2, 0, q * 2)
                f.x0, f.z0 = 0, 0
                f.H = H[a:a + q, b:b + q] // 2
                f.top = np.where(self.void[a:a + q, b:b + q], 0, self.top[a:a + q, b:b + q])
                f.side = self.side[a:a + q, b:b + q]
                f.lip = np.ones(f.H.shape, int)

                def behind(i, k, own):
                    if 0 <= i < H.shape[0] and 0 <= k < H.shape[1]:
                        return H[i:i + 1, b:b + q][0] // 2 if own == 0 else H[a:a + q, k:k + 1][:, 0] // 2
                    return np.full(q, -500)
                rim = [behind(a - 1, 0, 0), behind(a + q, 0, 0), behind(0, b - 1, 1), behind(0, b + q, 1)]
                own = f.H
                P = np.pad(own, 1)
                P[0, 1:-1], P[-1, 1:-1], P[1:-1, 0], P[1:-1, -1] = rim
                # toward the void the land simply ends: a wall down to the sea
                low = SEA // 2 - 2
                rim = [np.maximum(r, low) for r in rim]
                f.H = np.maximum(own, low)
                m = f.mesh("x", sides, tile=4.0, rim=rim)
                if not len(m["P"]):
                    continue
                m["P"] = m["P"] * 2 + np.array((self.x0 + a * CELL, 0, self.z0 + b * CELL))
                m["name"] = f"Land{len(out) + 1}"
                out.append(m)
        return out


# ------------------------------------------------------------------ props
NEAR = dict(Meadow=(("Flowers", 2), ("Bush", 2), ("Mushroom", 1), ("Hay", 1)), Canyon=(("Cactus", 3), ("RedRock", 2), ("DryGrass", 2)), River=(("Fern", 3), ("BigFlower", 2), ("MossRock", 1)), Final=(("Flowers", 2), ("Bush", 1)))
FAR = dict(Meadow=(("Oak", 7), ("Cherry", 3), ("Pine", 1), ("Hay", 1)), Canyon=(("Acacia", 2), ("Cactus", 4), ("RedRock", 3), ("Termite", 1)), River=(("JungleTree", 4), ("Palm", 4)), Final=(("Cherry", 3), ("Oak", 3), ("Balloon", 1)))
SIZE = dict(Oak=8, Cherry=8, Pine=7, JungleTree=8, Palm=7, Acacia=8, Balloon=9, Barn=16, Windmill=12, Baobab=14, Temple=16, RedRock=5, Cactus=5, Hay=4, RiftTeal=7, RiftViolet=7, RiftSpire=9, Termite=5)
MARKS = (("Barn", 300, 62, 1.2, 0), ("Windmill", 130, -60, 1.25, 0), ("Baobab", 690, 58, 1.3, 0), ("Temple", 1200, -66, 1.2, 0), ("Windmill", 400, -64, 1.1, 0))


def scatter(land, posts):
    r = np.random.RandomState(12)
    out, taken = [], [(x, z, 7) for x, z in posts]

    def free(x, z, rad):
        return all((x - a) ** 2 + (z - b) ** 2 > (rad + c) ** 2 for a, b, c in taken)

    def put(n, x, z, yaw, sc, rad, y=None):
        y = min(land.at(x + a, z + b) for a in (-2, 2) for b in (-2, 2)) if y is None else y
        out.append((n, round(float(x), 1), round(float(y), 1), round(float(z), 1), int(yaw) % 360, round(float(sc), 2)))
        taken.append((x, z, rad))
    # arrows on the outer side of the sharp bends
    s = 90
    while s < FINISH - 40:
        k = L["K"][s]
        if abs(k) > .0125 and not TUNNEL[0] - 20 < s < TUNNEL[1] + 20:
            P, R = spot(s)
            sg = -np.sign(k)
            p = P + R * sg * 21.8
            out.append(("RaceArrow" + ("R" if k > 0 else "L"), round(float(p[0]), 1), round(float(P[1] + 2.4), 2), round(float(p[2]), 1), int(round(-math.degrees(L["A"][s] + k * 24))) % 360, 1))
            taken.append((p[0], p[2], 7))
            s += 22
        else:
            s += 4
    for n, s, u, sc, yaw in MARKS:
        P, R = spot(s)
        p = P + R * u
        put(n, p[0], p[2], -math.degrees(L["A"][s]) - np.sign(u) * 90 + yaw, sc, SIZE[n] * sc)

    def pick(rows):
        w = np.array([q[1] for q in rows], float)
        return rows[r.choice(len(rows), p=w / w.sum())][0]
    for rows, lo, hi, every, scale in ((FAR, 38, 92, 9, (.85, 1.3)), (NEAR, 27, 40, 13, (1.1, 1.7))):
        for s in range(0, N - 40, every):
            look = L["Look"][s]
            if look not in rows or look == "Final" and s < 2850 or gapped(s):
                continue
            for _ in range(6):
                P, R = spot(s)
                u = r.choice((-1, 1)) * r.uniform(lo, hi)
                p = P + R * u
                n = pick(rows[look])
                sc = r.uniform(*scale)
                rad = SIZE.get(n, 2.5) * sc
                d, _, _ = near(np.array([p[0]]), np.array([p[2]]))
                hs = [land.at(p[0] + a, p[2] + b) for a in (-4, 0, 4) for b in (-4, 0, 4)]
                if d[0] < 24.5 + rad * .75 or max(hs) - min(hs) > 3 or hs[4] <= SEA + 2 or not free(p[0], p[2], rad * .9):
                    continue
                put(n, p[0], p[2], r.randint(0, 360), sc, rad)
                break
    for s in range(TUNNEL[0] + 14, TUNNEL[1] - 10, 21):
        P, R = spot(s)
        sg = 1 if (s // 21) % 2 else -1
        p = P + R * sg * 24.4
        out.append((pick((("RiftTeal", 1), ("RiftViolet", 1))), round(float(p[0]), 1), round(float(P[1] + 1), 1), round(float(p[2]), 1), int(r.randint(0, 360)), round(r.uniform(.5, .72), 2)))
    for s in (1450, 1462, 1858, 1868):
        for sg in (-1, 1):
            P, R = spot(s)
            p = P + R * sg * 29
            put("RiftSpire" if s in (1462, 1858) else "RiftViolet", p[0], p[2], r.randint(0, 360), .8, 6)
    return out


def gates():
    out = []
    for n, s in (("RaceStart", 64), ("RaceFinish", FINISH + 4)):
        P, _ = spot(s)
        out.append((n, round(float(P[0]), 1), round(float(P[1]), 2), round(float(P[2]), 1), int(round(-math.degrees(L["A"][s]))) % 360, 1))
    for s in range(FINISH - 78, FINISH + 60, 34):
        for sg in (-1, 1):
            P, R = spot(s)
            p = P + R * sg * 34
            out.append(("RaceStand", round(float(p[0]), 1), round(float(P[1] - 1.2), 1), round(float(p[2]), 1), int(round(-math.degrees(L["A"][s]) + sg * 90)) % 360, 1))
    return out


def build():
    land = Land()
    cols, posts = columns(land.at)
    ms = land.tiles() + [cols]
    cuts = list(range(0, N, 340)) + [N - 1]
    if cuts[-1] - cuts[-2] < 80:
        cuts.pop(-2)
    cuts = [c // RING * RING for c in cuts[:-1]] + [(N - 1) // RING * RING]
    ms += [road(a, b, f"Road{i + 1}") for i, (a, b) in enumerate(zip(cuts[:-1], cuts[1:]))]
    mid = (TUNNEL[0] + 184)
    ms += [tunnel(TUNNEL[0], mid, "Tunnel1"), tunnel(mid, TUNNEL[1], "Tunnel2"), mouth(TUNNEL[0], -1), mouth(TUNNEL[1], 1)]
    props = scatter(land, posts) + gates()
    seats = [(p[1], p[3]) for p in props if p[0] == "RaceStand"]
    props = [p for p in props if p[0].startswith("Race") or all(math.hypot(p[1] - a, p[3] - b) > 26 for a, b in seats)]
    return ms, props, land


def write(ms, props, land, tmp):
    vox.write_glb(f"{tmp}/W_Race.glb", ms)
    rows = []
    for m in ms:
        lo, hi = m["P"].min(0), m["P"].max(0)
        rows.append(f'\t\t{m["name"]} = {{ Size = Vector3.new({", ".join(f"{v:.3f}" for v in hi - lo)}), Centre = Vector3.new({", ".join(f"{v:.3f}" for v in (hi + lo) / 2)}) }},')
    lines = [f'\t\t{{ "{n}", {x:g}, {y:g}, {z:g}, {yaw}, {sc:g} }},' for n, x, y, z, yaw, sc in props]
    with open(HERE + "/../../src/shared/Data/RaceLand.luau", "w") as f:
        f.write("--!strict\nreturn {\n\tParts = {\n" + "\n".join(rows) + "\n\t} :: { [string]: { Size: Vector3, Centre: Vector3 } },\n\tProps = {\n" + "\n".join(lines) + "\n\t} :: { { any } },\n" +
                f"\tSea = {SEA},\n\tLava = {LAVA},\n\tCore = Vector3.new({land.core[0]:.1f}, 48, {land.core[1]:.1f}),\n\tTunnel = {{ {TUNNEL[0]}, {TUNNEL[1]} }},\n}}\n")


def shots(ms, props, land, out, views=None):
    """camera behind the kart at a few places; props drawn from their own files"""
    from PIL import Image
    from sheet import TMP, cf, shoot
    import world
    import props10
    made = {**world.PROPS, **props10.ALL}
    for n in sorted({p[0] for p in props} | {"RaceKart"}):
        path = f"{TMP}/glb/V_{n}.glb"
        if not os.path.exists(path) or n.startswith("Race"):
            vox.write_glb(path, made[n]().mesh())
    base = [dict(glb=f"{TMP}/W_Race.glb", cf=cf())]
    where = [(p, dict(glb=f"{TMP}/glb/V_{p[0]}.glb", cf=cf(p[1], p[2], p[3], math.radians(p[4])), scale=p[5])) for p in props]
    look = dict(expo=.5, ambient="#969696", outdoor="#b8d2f4", bright=1.8, haze="#50a0eb", density=.12)
    sea = dict(t="box", s=[4000, 1, 4000], c=[900, SEA - .5, -200, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=[.16, .66, 1], sh=False)
    scenes = []
    for v in views or (70, 230, 420, 600, 760, 960, 1200, 1300, 1420, 1500, 1660, 1860, 1960, 2150, 2380, 2600, 2700, 2790, 2900, 3140):
        P, R = spot(v)
        F = np.array((R[2], 0, -R[0]))
        q = spot(v + 30)[0]
        eye = P - F * 19 + np.array((0, 11, 0))
        items = base + [i for p, i in where if math.hypot(p[1] - P[0], p[3] - P[2]) < 420]
        items.append(dict(glb=f"{TMP}/glb/V_RaceKart.glb", cf=cf(P[0], P[1] + .1, P[2], -float(L["A"][v])), scale=.88))
        scenes.append(dict(name=f"tr_{v}", day=look, w=800, h=450, items=items, parts=[sea], cam=dict(p=[float(k) for k in eye], t=[float(k) for k in q + np.array((0, 3, 0))], fov=70)))
    if not views:
        scenes.append(dict(name="tr_top", day=look, w=1600, h=900, items=base + [i for _, i in where], parts=[sea], cam=dict(p=[850, 900, 620], t=[850, 0, -190], fov=62)))
    shoot(scenes, TMP)
    n = [s for s in scenes if s["name"] != "tr_top"]
    S = Image.new("RGB", (1600, 450 * ((len(n) + 1) // 2)))
    for i, s in enumerate(n):
        S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % 2 * 800, i // 2 * 450))
    half = 450 * 5
    for k in range(0, S.height, half):
        S.crop((0, k, 1600, min(S.height, k + half))).save(f"{out}_{k // half}.png")
    if not views:
        Image.open(f"{TMP}/tr_top.png").convert("RGB").save(out + "_top.png")


if __name__ == "__main__":
    import json
    import time
    from sheet import TMP
    t = time.time()
    ms, props, land = build()
    write(ms, props, land, TMP)
    tri = {m["name"]: len(m["I"]) // 3 for m in ms}
    print("built", round(time.time() - t, 1), "tris", sum(tri.values()), "worst", max(tri, key=tri.get), max(tri.values()), "parts", len(ms), "props", len(props), "kb", os.path.getsize(TMP + "/W_Race.glb") // 1024)
    if len(sys.argv) > 2:
        shots(ms, props, land, sys.argv[2], [int(v) for v in sys.argv[3:]])
