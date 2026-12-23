"""Brick voxel modeller: paint bricks into named parts, get greedy-merged studded meshes in one GLB.

Axes: x right, y up, z back (an animal looks along -z). Units inside a part are bricks; a Model has a brick size in studs.
"""
import json
import math
import os
import struct

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
STUD = os.path.join(HERE, "stud.png")


def rgb(h):
    if isinstance(h, str):
        h = h.lstrip("#")
        return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(int(round(v)) for v in h)


def pack(c):
    r, g, b = rgb(c)
    return ((r << 16) | (g << 8) | b) + 1


def unpack(v):
    v = v - 1
    return (v >> 16) & 255, (v >> 8) & 255, v & 255


def mul(c, k):
    return tuple(max(0, min(255, int(round(v * k)))) for v in rgb(c))


def mix(a, b, t):
    a, b = rgb(a), rgb(b)
    return tuple(int(round(x + (y - x) * t)) for x, y in zip(a, b))


def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def hash3(x, y, z, seed=0):
    v = np.sin(x * 12.9898 + y * 78.233 + z * 37.719 + seed * 4.1414) * 43758.5453
    return v - np.floor(v)


class Part:
    def __init__(self, name, lo, hi, pivot=(0, 0, 0), parent=None):
        self.name = name
        self.lo = np.floor(np.array(lo, float)).astype(int)
        self.hi = np.ceil(np.array(hi, float)).astype(int)
        self.n = self.hi - self.lo
        self.v = np.zeros(tuple(self.n), np.int32)
        self.flat = np.zeros(tuple(self.n), bool)
        self.pivot = np.array(pivot, float)
        self.parent = parent
        ax = [self.lo[i] + .5 + np.arange(self.n[i]) for i in range(3)]
        self.X, self.Y, self.Z = np.meshgrid(*ax, indexing="ij")
        self.A = np.abs(self.X)

    def ell(self, c, r):
        px, py, pz = (self.X - c[0]) / r[0], (self.Y - c[1]) / r[1], (self.Z - c[2]) / r[2]
        k0 = np.sqrt(px * px + py * py + pz * pz)
        k1 = np.sqrt((px / r[0]) ** 2 + (py / r[1]) ** 2 + (pz / r[2]) ** 2) + 1e-9
        return k0 * (k0 - 1) / k1

    def ell2(self, c, r):
        a = self.ell(c, r)
        return np.minimum(a, self.ell((-c[0], c[1], c[2]), r))

    def rbox(self, c, h, r):
        q = [np.abs(p - c[i]) - (h[i] - r) for i, p in enumerate((self.X, self.Y, self.Z))]
        o = np.sqrt(sum(np.maximum(k, 0) ** 2 for k in q))
        return o + np.minimum(np.maximum(q[0], np.maximum(q[1], q[2])), 0) - r

    def rbox2(self, c, h, r):
        return np.minimum(self.rbox(c, h, r), self.rbox((-c[0], c[1], c[2]), h, r))

    def cap(self, a, b, ra, rb=None):
        rb = ra if rb is None else rb
        a, b = np.array(a, float), np.array(b, float)
        ab = b - a
        t = np.clip(((self.X - a[0]) * ab[0] + (self.Y - a[1]) * ab[1] + (self.Z - a[2]) * ab[2]) / max(ab.dot(ab), 1e-9), 0, 1)
        d = np.sqrt((self.X - a[0] - ab[0] * t) ** 2 + (self.Y - a[1] - ab[1] * t) ** 2 + (self.Z - a[2] - ab[2] * t) ** 2)
        return d - (ra + (rb - ra) * t)

    def chain(self, pts, radii):
        d = None
        for i in range(len(pts) - 1):
            c = self.cap(pts[i], pts[i + 1], radii[i], radii[i + 1])
            d = c if d is None else np.minimum(d, c)
        return d

    def both(self, fn):
        keep = self.X
        d = fn(1)
        e = fn(-1)
        self.X = keep
        return np.minimum(d, e)

    def box(self, x0, x1, y0, y1, z0, z1):
        return (self.X > x0) & (self.X < x1) & (self.Y > y0) & (self.Y < y1) & (self.Z > z0) & (self.Z < z1)

    def box2(self, x0, x1, y0, y1, z0, z1):
        return (self.A > x0) & (self.A < x1) & (self.Y > y0) & (self.Y < y1) & (self.Z > z0) & (self.Z < z1)

    def mask(self, d):
        return d if d.dtype == bool else d < 0

    def put(self, d, c, flat=False):
        m = self.mask(d)
        if callable(c):
            c = c(self.X, self.Y, self.Z)
        if isinstance(c, np.ndarray) and c.shape == self.v.shape:
            self.v[m] = c[m]
        else:
            self.v[m] = pack(c)
        self.flat[m] = flat
        return self

    def paint(self, d, c, flat=None):
        m = self.mask(d) & (self.v > 0)
        if isinstance(c, np.ndarray) and c.shape == self.v.shape:
            self.v[m] = c[m]
        else:
            self.v[m] = pack(c)
        if flat is not None:
            self.flat[m] = flat
        return self

    def cut(self, d):
        self.v[self.mask(d)] = 0
        return self

    def skin(self, d, c, flat=None):
        """paint only bricks that touch air inside the mask"""
        m = self.mask(d) & (self.v > 0) & self.surface()
        self.v[m] = c[m] if isinstance(c, np.ndarray) else pack(c)
        if flat is not None:
            self.flat[m] = flat
        return self

    def surface(self):
        s = self.v > 0
        o = np.zeros_like(s)
        for ax in range(3):
            for d in (1, -1):
                nb = np.roll(s, d, axis=ax)
                sl = [slice(None)] * 3
                sl[ax] = 0 if d > 0 else -1
                nb[tuple(sl)] = False
                o |= s & ~nb
        return o

    def drop(self, d, c, up=1, flat=False):
        """put a layer of bricks on top of the existing surface inside the mask (x,z columns)"""
        m2 = self.mask(d).any(axis=1) if d.ndim == 3 else d
        s = self.v > 0
        for i, k in zip(*np.nonzero(m2)):
            col = np.nonzero(s[i, :, k])[0]
            if len(col):
                t = col.max()
                self.v[i, t + 1:t + 1 + up, k] = pack(c)
                self.flat[i, t + 1:t + 1 + up, k] = flat
        return self

    def shade(self, y0=None, y1=None, lo=.86, hi=1.06, steps=5):
        s = self.v > 0
        if not s.any():
            return self
        ys = np.nonzero(s.any(axis=(0, 2)))[0]
        a = self.lo[1] + ys.min() if y0 is None else y0
        b = self.lo[1] + ys.max() + 1 if y1 is None else y1
        t = np.clip((self.Y - a) / max(b - a, 1), 0, 1)
        q = np.minimum((t * steps).astype(int), steps - 1) / max(steps - 1, 1)
        k = lo + (hi - lo) * q
        return self.tint(s & ~self.flat, k)

    def tint(self, m, k):
        v = self.v[m] - 1
        kk = k[m] if isinstance(k, np.ndarray) else k
        ch = [np.clip(np.round(((v >> sh) & 255) * kk), 0, 255).astype(np.int32) for sh in (16, 8, 0)]
        self.v[m] = ((ch[0] << 16) | (ch[1] << 8) | ch[2]) + 1
        return self

    def speckle(self, amount=.05, scale=2, seed=1):
        s = (self.v > 0) & ~self.flat
        h = hash3(np.floor(self.X / scale), np.floor(self.Y / scale), np.floor(self.Z / scale), seed)
        k = 1 + (np.round(h * 2) / 2 - .5) * 2 * amount
        return self.tint(s, k)

    def solid(self):
        return self.v > 0


def lin(c):
    c = np.asarray(c, float) / 255
    return np.where(c > .04045, ((c + .055) / 1.055) ** 2.4, c / 12.92)


AXES = ((2, 1), (0, 2), (0, 1))


def quads(part, ao=True, ground=None, tile=8.0):
    """greedy faces -> list of (corners(4x3 in bricks), normal, colour, uv)"""
    v = part.v
    s = v > 0
    pad = np.zeros(tuple(np.array(v.shape) + 2), bool)
    pad[1:-1, 1:-1, 1:-1] = s
    out = []
    for ax in range(3):
        u, w = AXES[ax]
        order = (ax, u, w)
        vt = np.transpose(v, order)
        pt = np.transpose(pad, order)
        ft = np.transpose(part.flat, order)
        for sg in (1, -1):
            if ground is not None and ax == 1 and sg < 0:
                skip = int(ground - part.lo[1])
            else:
                skip = None
            for i in range(vt.shape[0]):
                if skip is not None and i <= skip:
                    continue
                sl = vt[i]
                if not sl.any():
                    continue
                front = pt[i + 1 + sg]
                m = (sl > 0) & ~front[1:-1, 1:-1]
                if not m.any():
                    continue
                key = np.where(m, sl.astype(np.int64), 0)
                if ao:
                    e = (front[:-2, 1:-1].astype(int) + front[2:, 1:-1] + front[1:-1, :-2] + front[1:-1, 2:])
                    q = np.minimum(e, 2)
                    key = np.where(m, key + (q.astype(np.int64) << 26), 0)
                key = np.where(m & ft[i], key + (1 << 30), key)
                greedy(key, i, ax, u, w, sg, part.lo, out, tile)
    return out


AO = (1.0, .9, .82)


def greedy(key, i, ax, u, w, sg, lo, out, tile):
    H, W = key.shape
    runs = {}
    done = []
    for a in range(H):
        row = key[a]
        nz = np.flatnonzero(row)
        cur = {}
        if len(nz):
            br = np.flatnonzero((np.diff(row[nz]) != 0) | (np.diff(nz) != 1))
            st = np.r_[0, br + 1]
            en = np.r_[br, len(nz) - 1]
            for p, q in zip(st, en):
                cur[(int(nz[p]), int(nz[q]) + 1, int(row[nz[p]]))] = a
        nxt = {}
        for k, a0 in cur.items():
            nxt[k] = runs.pop(k, a0)
        for k, a0 in runs.items():
            done.append((a0, a, k))
        runs = nxt
    for k, a0 in runs.items():
        done.append((a0, H, k))
    lv = lo[ax] + i + (1 if sg > 0 else 0)
    for a0, a1, (b0, b1, kk) in done:
        flat = (kk >> 30) & 1
        lvl = (kk >> 26) & 15
        c = np.array(unpack(int(kk & ((1 << 26) - 1)))) * AO[lvl]
        p = np.zeros((4, 3))
        ua0, ua1, wb0, wb1 = lo[u] + a0, lo[u] + a1, lo[w] + b0, lo[w] + b1
        p[:, ax] = lv
        p[:, u] = (ua0, ua1, ua1, ua0)
        p[:, w] = (wb0, wb0, wb1, wb1)
        n = np.zeros(3)
        n[ax] = sg
        if np.dot(np.cross(p[1] - p[0], p[2] - p[0]), n) < 0:
            p = p[::-1]
        if flat:
            uv = np.full((4, 2), .5 / 256)
        else:
            uv = np.stack((p[:, u] / tile, -p[:, w] / tile), 1)
        out.append((p, n, np.clip(c, 0, 255), uv))


class Model:
    def __init__(self, name, brick):
        self.name = name
        self.brick = brick
        self.parts = {}
        self.marks = {}
        self.tile = 8.0

    def part(self, name, lo, hi, pivot=(0, 0, 0), parent=None):
        p = Part(name, lo, hi, pivot, parent)
        self.parts[name] = p
        return p

    def mark(self, name, pos):
        self.marks[name] = tuple(float(v) for v in pos)

    def mesh(self, recolour=None, ao=True, ground=None):
        out = []
        for p in self.parts.values():
            q = quads(p, ao, ground, self.tile)
            if not q:
                continue
            P = np.concatenate([a[0] for a in q]) * self.brick + np.array(getattr(self, "shift", {}).get(p.name, (0, 0, 0)))
            N = np.repeat(np.array([a[1] for a in q]), 4, 0)
            C = np.repeat(np.array([a[2] for a in q]), 4, 0)
            U = np.concatenate([a[3] for a in q])
            if recolour:
                C = recolour(C, P, p.name)
            base = np.arange(len(q))[:, None] * 4
            I = (base + np.array([[0, 1, 2, 0, 2, 3]])).ravel()
            out.append(dict(name=p.name, P=P, N=N, C=C, U=U, I=I, part=p))
        return out

    def rig(self, meshes=None):
        meshes = meshes or self.mesh()
        info = dict(brick=self.brick, parts={}, marks={k: [round(v * self.brick, 4) for v in m] for k, m in self.marks.items()})
        for m in meshes:
            lo, hi = m["P"].min(0), m["P"].max(0)
            piv = m["part"].pivot * self.brick
            info["parts"][m["name"]] = dict(size=[round(float(v), 4) for v in hi - lo],
                                            centre=[round(float(v), 4) for v in (lo + hi) / 2 - piv],
                                            pivot=[round(float(v), 4) for v in piv],
                                            parent=m["part"].parent, tris=len(m["I"]) // 3)
        return info


TURN = np.array([-1.0, 1.0, -1.0])


def write_glb(path, groups, stud=STUD):
    """groups: list of mesh dicts (name must be unique in the file). The Roblox importer turns models half a turn, so we undo it here."""
    blob = bytearray()
    views, accs, meshes, nodes = [], [], [], []

    def add(arr, target):
        while len(blob) % 4:
            blob.append(0)
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=arr.nbytes, target=target))
        blob.extend(arr.tobytes())
        return len(views) - 1

    for g in groups:
        P = (g["P"] * TURN).astype("<f4")
        N = (g["N"] * TURN).astype("<f4")
        U = g["U"].astype("<f4")
        L = np.concatenate((lin(g["C"]), np.ones((len(P), 1))), 1)
        C = np.round(L * 65535).astype("<u2")
        big = len(P) > 65000
        I = g["I"].astype("<u4" if big else "<u2")
        at = {}
        for key, arr, ct, ty in (("POSITION", P, 5126, "VEC3"), ("NORMAL", N, 5126, "VEC3"), ("TEXCOORD_0", U, 5126, "VEC2"), ("COLOR_0", C, 5123, "VEC4")):
            a = dict(bufferView=add(arr, 34962), componentType=ct, count=len(P), type=ty)
            if key == "POSITION":
                a["min"] = [float(v) for v in P.min(0)]
                a["max"] = [float(v) for v in P.max(0)]
            if key == "COLOR_0":
                a["normalized"] = True
            accs.append(a)
            at[key] = len(accs) - 1
        accs.append(dict(bufferView=add(I, 34963), componentType=5125 if big else 5123, count=len(I), type="SCALAR"))
        meshes.append(dict(name=g["name"], primitives=[dict(attributes=at, indices=len(accs) - 1, material=0)]))
        nodes.append(dict(name=g["name"], mesh=len(meshes) - 1))
    png = open(stud, "rb").read()
    while len(blob) % 4:
        blob.append(0)
    views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(png)))
    blob.extend(png)
    while len(blob) % 4:
        blob.append(0)
    js = dict(asset=dict(version="2.0", generator="grabatail-vox"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes,
              materials=[dict(name="Stud", pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicFactor=0, roughnessFactor=.8))],
              textures=[dict(sampler=0, source=0)], images=[dict(bufferView=len(views) - 1, mimeType="image/png", name="stud")],
              samplers=[dict(magFilter=9729, minFilter=9987, wrapS=10497, wrapT=10497)], accessors=accs, bufferViews=views,
              buffers=[dict(byteLength=len(blob))])
    j = json.dumps(js, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(j) + 8 + len(blob)))
        f.write(struct.pack("<I4s", len(j), b"JSON") + j)
        f.write(struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
