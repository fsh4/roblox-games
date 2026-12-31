"""Heightfield bricks: 2x2 stud cells, heights in whole studs, greedy tops and banded sides."""
import numpy as np

from vox import AO, greedy, pack, unpack

CELL = 2


def value_noise(x, z, scale, seed):
    x, z = x / scale, z / scale
    xi, zi = np.floor(x), np.floor(z)
    fx, fz = x - xi, z - zi
    fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)

    def h(a, b):
        v = np.sin(a * 127.1 + b * 311.7 + seed * 74.7) * 43758.5453
        return v - np.floor(v)
    a = h(xi, zi) * (1 - fx) + h(xi + 1, zi) * fx
    b = h(xi, zi + 1) * (1 - fx) + h(xi + 1, zi + 1) * fx
    return a * (1 - fz) + b * fz


def fbm(x, z, scale, seed, oct=3):
    s, a, t = 0, 1, 0
    for i in range(oct):
        s = s + value_noise(x, z, scale / 2 ** i, seed + i * 13) * a
        t += a
        a *= .5
    return s / t


def voronoi(x, z, size, seed, jitter=.85):
    """returns (cell random value 0..1, distance to the border)"""
    gx, gz = np.floor(x / size), np.floor(z / size)
    best = np.full(x.shape, 1e9)
    second = np.full(x.shape, 1e9)
    val = np.zeros(x.shape)

    def h(a, b, k):
        v = np.sin(a * 269.5 + b * 183.3 + k * 97.1 + seed * 31.7) * 43758.5453
        return v - np.floor(v)
    for dx in (-1, 0, 1):
        for dz in (-1, 0, 1):
            cx, cz = gx + dx, gz + dz
            px = (cx + .5 + (h(cx, cz, 1) - .5) * jitter) * size
            pz = (cz + .5 + (h(cx, cz, 2) - .5) * jitter) * size
            d = np.sqrt((x - px) ** 2 + (z - pz) ** 2)
            v = h(cx, cz, 3)
            w = d < best
            second = np.where(w, best, np.minimum(second, d))
            val = np.where(w, v, val)
            best = np.where(w, d, best)
    return val, second - best


class Field:
    """x index -> world x0 + 2*i, z index -> world z0 + 2*k"""

    def __init__(self, x0, x1, z0, z1):
        self.x0, self.z0 = x0, z0
        self.nx, self.nz = (x1 - x0) // CELL, (z1 - z0) // CELL
        self.X, self.Z = np.meshgrid(x0 + 1 + CELL * np.arange(self.nx), z0 + 1 + CELL * np.arange(self.nz), indexing="ij")
        self.H = np.zeros((self.nx, self.nz), int)
        self.top = np.full((self.nx, self.nz), pack("6fd04a"), np.int64)
        self.lip = np.full((self.nx, self.nz), 1, int)
        self.side = np.zeros((self.nx, self.nz), int)
        self.low = -14

    def at(self, x, z):
        i = int(np.clip((x - self.x0) // CELL, 0, self.nx - 1))
        k = int(np.clip((z - self.z0) // CELL, 0, self.nz - 1))
        return int(self.H[i, k])

    def mesh(self, name, sides, tile=8.0, edges=True, rim=(0, 0, 0, 0)):
        """sides: list of palettes; palette(i, k, y0) -> packed colour of the 2-stud high side brick. rim: skip border walls (x-,x+,z-,z+), or the heights behind them"""
        H, T = self.H, self.top
        out = []
        nx, nz = H.shape
        P = np.pad(H, 1, mode="edge")
        # tops, one pass per height
        for h in np.unique(H):
            m = H == h
            up = sum((np.roll(np.roll(P, a, 0), b, 1)[1:-1, 1:-1] > h).astype(int) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            key = np.where(m, T + (np.minimum(up, 2).astype(np.int64) << 26), 0)
            quads = []
            greedy(key.T, 0, 1, 2, 0, 1, np.array([0, 0, 0]), quads, 1.0)
            for p, n, c, uv in quads:
                q = p.copy()
                q[:, 0] = self.x0 + p[:, 0] * CELL
                q[:, 2] = self.z0 + p[:, 2] * CELL
                q[:, 1] = h
                out.append((q, n, c, np.stack((q[:, 2] / tile, -q[:, 0] / tile), 1)))
        # sides
        for ax, sg in ((0, 1), (0, -1), (1, 1), (1, -1)):
            nb = np.full(H.shape, self.low)
            if ax == 0:
                if sg > 0:
                    nb[:-1] = H[1:]
                    if not isinstance(rim[1], int) or rim[1]:
                        nb[-1] = H[-1] if isinstance(rim[1], int) else rim[1]
                else:
                    nb[1:] = H[:-1]
                    if not isinstance(rim[0], int) or rim[0]:
                        nb[0] = H[0] if isinstance(rim[0], int) else rim[0]
            else:
                if sg > 0:
                    nb[:, :-1] = H[:, 1:]
                    if not isinstance(rim[3], int) or rim[3]:
                        nb[:, -1] = H[:, -1] if isinstance(rim[3], int) else rim[3]
                else:
                    nb[:, 1:] = H[:, :-1]
                    if not isinstance(rim[2], int) or rim[2]:
                        nb[:, 0] = H[:, 0] if isinstance(rim[2], int) else rim[2]
            lines = range(nx) if ax == 0 else range(nz)
            for a in lines:
                h1 = H[a] if ax == 0 else H[:, a]
                h0 = nb[a] if ax == 0 else nb[:, a]
                if not (h1 > h0).any():
                    continue
                y_hi, y_lo = int(h1.max()), int(h0[h1 > h0].min())
                W = len(h1)
                K = np.zeros((W, y_hi - y_lo), np.int64)
                tp = T[a] if ax == 0 else T[:, a]
                lp = self.lip[a] if ax == 0 else self.lip[:, a]
                sd = self.side[a] if ax == 0 else self.side[:, a]
                for b in np.nonzero(h1 > h0)[0]:
                    i, k = (a, b) if ax == 0 else (b, a)
                    lo, hi = int(h0[b]), int(h1[b])
                    ys = np.arange(lo, hi)
                    col = sides[sd[b]](i, k, ys, hi)
                    top = ys >= hi - lp[b]
                    c = np.where(top, tp[b], col)
                    ao = np.where((ys < lo + 2) & (ys < hi - 1), 1, 0)
                    K[b, ys - y_lo] = c + (ao.astype(np.int64) << 26)
                quads = []
                greedy(K, 0, 0, 1, 2, 1, np.array([0, 0, 0]), quads, 1.0)
                for p, _, c, _ in quads:
                    q = np.zeros((4, 3))
                    along, up = p[:, 1] * CELL, p[:, 2] + y_lo
                    n = np.zeros(3)
                    if ax == 0:
                        q[:, 0] = self.x0 + (a + (1 if sg > 0 else 0)) * CELL
                        q[:, 2] = self.z0 + along
                        n[0] = sg
                        uv = np.stack((q[:, 2] / tile, -up / tile), 1)
                    else:
                        q[:, 2] = self.z0 + (a + (1 if sg > 0 else 0)) * CELL
                        q[:, 0] = self.x0 + along
                        n[2] = sg
                        uv = np.stack((q[:, 0] / tile, -up / tile), 1)
                    q[:, 1] = up
                    if np.dot(np.cross(q[1] - q[0], q[2] - q[0]), n) < 0:
                        q, uv = q[::-1], uv[::-1]
                    out.append((q, n, c, uv))
        return pack_quads(name, out)


def pack_quads(name, q):
    P = np.concatenate([a[0] for a in q])
    N = np.repeat(np.array([a[1] for a in q]), 4, 0)
    C = np.repeat(np.array([a[2] for a in q]), 4, 0)
    U = np.concatenate([a[3] for a in q])
    I = (np.arange(len(q))[:, None] * 4 + np.array([[0, 1, 2, 0, 2, 3]])).ravel()
    return dict(name=name, P=P, N=N, C=C, U=U, I=I)
