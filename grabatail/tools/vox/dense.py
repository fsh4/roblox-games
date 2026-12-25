"""Dense kit: animals with bricks half the usual size. Big painted eyes, sculpted anatomy, two piece legs, crystals."""
import math

import numpy as np

import critter
from critter import DARK, face, finish, pair, rb, rb2, side
from vox import Model, mix, mul, pack, smin

BRICK = .22

critter.OPEN.update(
    H=[".DDDDDD.", "DDDDDDDD", "DWWWKKKD", "DWWWKKKD", "DWWKKKKD", "DIKKKKWD", "DIIKKIID", "DDIiiiID", ".DDIiiD.", "..DDDD.."],
    C=["DDDDDDDD", "DDDDDDDD", "DWWIKIID", "DWWIKIID", "DIIKKKID", "DiIKKKwD", "DiiIKiiD", ".DiiKiD.", "..DDDD.."],
    O=["..DDDDDD..", ".DDDDDDDD.", "DDWWWKKKDD", "DWWWWKKKKD", "DWWWKKKKKD", "DIWKKKKKKD", "DIIKKKKWWD", "DIIiKKiWWD", "DDIiiiiIDD", ".DDIiiIDD.", "..DDDDDD.."],
    Z=["LLLLLLLL", "LLLLLLLL", "LLLLLLLL", "DDDDDDDD", "DWWKKKID", "DWWKKKID", "DIIKKiID", ".DIiiID.", "..DDDD.."],
)
critter.SHUT.update(
    H=["........", "........", "........", "........", "L......L", "LL....LL", ".LLLLLL.", "..LLLL..", "L..LL..L", "........"],
    C=["........", "........", "........", "........", "L......L", "LLL..LLL", ".LLLLLL.", "L..LL..L", "........"],
    O=["..........", "..........", "..........", "..........", "..........", "L........L", "LL......LL", ".LLLLLLLL.", "..LLLLLL..", ".L..LL..L.", ".........."],
    Z=["LLLLLLLL", "LLLLLLLL", "LLLLLLLL", "LLLLLLLL", "........", "D......D", "DDDDDDDD", ".DDDDDD.", "........"],
)
critter.MAD.update(
    H=["......BB", "....BBBB", "..BBBBBB", "BBBBBBRD", "DBBRRRRD", "DRRRWWRD", "DRRRWKRD", "DDRRRRDD", ".DDDDDD.", "........"],
    C=["......BB", "....BBBB", "..BBBBBB", "BBBBBRRD", "DBRRWKRD", "DRRRWKRD", "DDRRRRDD", ".DDDDDD.", "........"],
    O=["........BB", "......BBBB", "....BBBBBB", "..BBBBBBRD", "BBBBBRRRRD", "DBRRRRRRRD", "DRRRRWWRRD", "DRRRRWKRRD", "DDRRRRRRDD", ".DDDDDDDD.", ".........."],
    Z=["......BB", "....BBBB", "..BBBBBB", "BBBBBBRD", "DBRRRRRD", "DRRRWKRD", "DRRRRRRD", ".DDDDDD.", "........"],
)


def model(name, brick=BRICK):
    m = Model(name, brick)
    m.tile = 16.0
    m.dense = True
    return m


def eyes(m, x, y, z, art="H", deep="2b4fc0", glow="6fe0ff", brow=DARK, lash=DARK, parent="Head"):
    h = m.parts[parent]
    rows, cols = len(critter.OPEN[art]), len(critter.OPEN[art][0])
    j0, j1 = y - h.lo[1], y - h.lo[1] + rows
    spans = [(x - h.lo[0], x + cols - h.lo[0]), (-x - cols - h.lo[0], -x - h.lo[0])]
    first = [np.argmax(h.v[a:c, j0:j1] > 0, axis=2) for a, c in spans]
    k = int(np.median(np.concatenate([f.ravel() for f in first])))
    for a, c in spans:
        near = h.v[(a + c) // 2, (j0 + j1) // 2, k]
        block = h.v[a:c, j0:j1]
        block[:, :, max(k - 4, 0):k] = 0
        block[:, :, k:k + 2][block[:, :, k:k + 2] == 0] = near
    z = int(h.lo[2] + k)
    face(m, x, y, z, art, iris=deep, brow=brow, lash=lash, parent=parent)
    m.face["glow"] = glow


def crumbs(p):
    """drops bricks that do not touch the main body of a part"""
    s = p.v > 0
    left = s.copy()
    best = None
    while left.any():
        seed = np.zeros_like(s)
        seed[tuple(np.argwhere(left)[0])] = True
        while True:
            g = seed.copy()
            for ax in range(3):
                a, c = [slice(None)] * 3, [slice(None)] * 3
                a[ax], c[ax] = slice(1, None), slice(None, -1)
                g[tuple(a)] |= seed[tuple(c)]
                g[tuple(c)] |= seed[tuple(a)]
            g &= s
            if g.sum() == seed.sum():
                break
            seed = g
        left &= ~seed
        if best is None or seed.sum() > best.sum():
            best = seed
        if best.sum() > left.sum():
            break
    p.v[~best] = 0


def done(m):
    for p in m.parts.values():
        crumbs(p)
    return finish(m)


def blend(p, k, *forms):
    d = None
    for f in forms:
        d = f if d is None else smin(d, f, k)
    return d


def teeth(p, xs, y0, y1, z0, z1, colour="fffdf2"):
    for x in xs:
        p.put(rb2(p, x, x + 2, y0, y1, z0, z1), colour, True)


def wave(p, period=6, high=3, axis="ring"):
    """saw edge for socks, masks and bands: 0..high"""
    u = p.X + p.Z if axis == "ring" else getattr(p, axis)
    t = np.abs(((np.floor(u) + 600) % period) / period * 2 - 1)
    return np.round(t * high)


def gem(p, a, b, r, colours, sides=6, tip=.34, turn=0.0):
    """faceted crystal from a to b: a straight prism with a pointed end, every facet its own shade"""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    L = np.linalg.norm(d)
    d /= L
    u = np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (0, 1, 0))
    u /= np.linalg.norm(u)
    w = np.cross(d, u)
    q = np.stack((p.X - a[0], p.Y - a[1], p.Z - a[2]), -1)
    t, x, y = q @ d, q @ u, q @ w
    ang = np.arctan2(y, x) + turn
    k = np.floor(ang / (2 * math.pi / sides)) % sides
    mid = (k + .5) * 2 * math.pi / sides
    reach = np.cos(ang - mid) * np.hypot(x, y)
    s = t / L
    rad = r * np.where(s > 1 - tip, np.clip((1 - s) / tip, 0, 1), .86 + .14 * np.clip(s / (1 - tip), 0, 1))
    m = (reach < rad) & (s > -.02) & (s < 1)
    m |= (np.abs(t - L * .5) < L * .5) & (np.hypot(x, y) < .71)
    n = len(colours)
    for i in range(sides):
        p.put(m & (k == i), colours[(i * 2 + (1 if i > 2 else 0)) % n], False)
    p.paint(m & (reach > rad - 1.0) & (np.abs(ang - mid) > math.pi / sides * .72) & (s < 1 - tip), colours[0], True)
    return m


def cluster(p, at, spec, colours):
    for (dx, dy, dz), r in spec:
        gem(p, at, (at[0] + dx, at[1] + dy, at[2] + dz), r, colours, turn=dx * .3 + dz * .2)


def limb(m, name, hip, knee, foot, r, colour, sock=None, sock_h=0, paw=None, toe=3, toes=3, claw=None, wide=None, back=False, over=4, extra=None):
    """two piece leg on the +x side. hip, knee and foot are (x, y, z), r the three radii"""
    low = name.replace("Leg", "Shin")
    R = max(r) + 4
    p = m.part(name, (hip[0] - R, knee[1] - 5, min(hip[2], knee[2]) - R), (hip[0] + R, hip[1] + over + R, max(hip[2], knee[2]) + R), hip, "Body")
    d = p.chain([(hip[0], hip[1] + over, hip[2]), hip, knee], [r[0], r[0], r[1]])
    dx, dz = np.abs(p.X - hip[0]), np.abs(p.Z - (hip[2] + (knee[2] - hip[2]) * np.clip((hip[1] - p.Y) / max(hip[1] - knee[1], 1), 0, 1)))
    rr = r[0] + (r[1] - r[0]) * np.clip((hip[1] - p.Y) / max(hip[1] - knee[1], 1), 0, 1)
    square = np.maximum(dx, dz) - rr
    p.put(np.maximum(d * .55 + square * .45, p.Y * 0 + knee[1] - 2 - p.Y) < 0, colour)
    w = wide or r[2] + 1
    q = m.part(low, (foot[0] - w - 4, -1, min(knee[2], foot[2]) - w - toe - 6), (foot[0] + w + 4, knee[1] + 5, max(knee[2], foot[2]) + w + 5), knee, name)
    d = q.chain([(knee[0], knee[1] + 1, knee[2]), foot], [r[1], r[2]])
    t = np.clip((knee[1] - q.Y) / max(knee[1] - foot[1], 1), 0, 1)
    cz = knee[2] + (foot[2] - knee[2]) * t
    square = np.maximum(np.abs(q.X - foot[0]), np.abs(q.Z - cz)) - (r[1] + (r[2] - r[1]) * t)
    q.put((np.maximum(d * .4 + square * .6, -q.Y) < 0) & (q.Y < knee[1] + 2), colour)
    if sock:
        q.paint(q.Y < sock_h + wave(q, 6, 3), sock)
    pc = paw or sock or colour
    fz = foot[2]
    q.put(rb(q, foot[0] - w, foot[0] + w, -2, 5, fz - w - toe, fz + w, 1.8) & (q.Y > 0), pc)
    q.put(rb(q, foot[0] - w + 1, foot[0] + w - 1, 3, 7, fz - w - toe + 2, fz + w - 1, 1.6), pc)
    step = 2 * w / toes
    for k in range(1, toes):
        xx = math.floor(foot[0] - w + k * step)
        q.cut(rb(q, xx - .01, xx + 1.01, -1, 4, fz - w - toe - 1, fz - w - toe + 2))
        q.paint(rb(q, xx - .01, xx + 1.01, -1, 5, fz - w - toe - 1, fz - w - toe + 4), mul(pc, .62) if isinstance(pc, str) else pc)
    if claw:
        for k in range(toes):
            xx = round(foot[0] - w + (k + .5) * step)
            q.put(rb(q, xx - 1, xx + 1, -1, 2, fz - w - toe - 2, fz - w - toe) & (q.Y > 0), claw, True)
    if extra:
        extra(p, q)
    return p, q


def ears(m, at, tip, width, thick, colour, inner, rows=None, top=None, top_from=.75, parent="Head", lean=0.0, base=1.0):
    """tall ear on each side, drawn row by row, with a sunk inside"""
    H = tip[1] - at[1]

    def one(q, sx):
        for y in range(int(at[1]) - 2, int(tip[1])):
            t = max((y - at[1]) / H, 0)
            cx = at[0] + (tip[0] - at[0]) * t
            cz = at[2] + (tip[2] - at[2]) * t + lean * math.sin(t * math.pi)
            half = width * (rows(t) if rows else (base if t < .35 else base * (1 - (t - .35) / .72)))
            half = max(half, .8)
            a, c = sx(round(cx - half), round(cx + half))
            q.put(rb(q, a, c, y, y + 1, round(cz - thick / 2), round(cz + thick / 2)), top if top and t > top_from else colour)
            if t < .8 and half > 2.2:
                a, c = sx(round(cx - half) + 2, round(cx + half) - 2)
                q.cut(rb(q, a, c, y, y + 1, round(cz - thick / 2) - 1, round(cz - thick / 2) + 1))
                q.paint(rb(q, a, c, y, y + 1, round(cz - thick / 2) + 1, round(cz - thick / 2) + 2), inner if t < .55 else mix(inner, "ffffff", .25), True)
    x0 = min(at[0], tip[0]) - width - 2
    x1 = max(at[0], tip[0]) + width + 2
    z0, z1 = min(at[2], tip[2]) - thick - 4 + min(lean, 0), max(at[2], tip[2]) + thick + 4 + max(lean, 0)
    pair(m, ("EarR", "EarL"), (x0, at[1] - 3, z0), (x1, tip[1] + 1, z1), at, parent, one)


def plume(m, pts, radii, colour, pivot, paint=None, square=.35, pad=5, name="Tail", parent="Body", tiers=0, step=1.6):
    """thick tail along a curve; paint(part, t, dist) colours it, tiers makes it widen and step back like layered fur"""
    P = np.array(pts, float)
    n = len(P) - 1
    R = max(radii) + pad
    p = m.part(name, P.min(0) - R, P.max(0) + R, (0, 0, 0), parent)
    best, at = np.full(p.v.shape, 1e9), np.zeros(p.v.shape)
    for i in range(n):
        a, ab = P[i], P[i + 1] - P[i]
        t = np.clip(((p.X - a[0]) * ab[0] + (p.Y - a[1]) * ab[1] + (p.Z - a[2]) * ab[2]) / max(ab.dot(ab), 1e-9), 0, 1)
        dx, dy, dz = p.X - a[0] - ab[0] * t, p.Y - a[1] - ab[1] * t, p.Z - a[2] - ab[2] * t
        rest = np.hypot(dy, dz)
        d = np.hypot(dx, rest) * (1 - square) + np.maximum(np.abs(dx), rest) * square - (radii[i] + (radii[i + 1] - radii[i]) * t)
        w = d < best
        best, at = np.where(w, d, best), np.where(w, (i + t) / n, at)
    if tiers:
        best = best - step * (((at * tiers) % 1) - .4) * (at < .97)
    p.put(best < 0, colour)
    if paint:
        paint(p, at, best)
    m.mark("TailPivot", pivot)
    return p


def smooth(pts, n=16):
    """catmull-rom through the given points"""
    P = [np.array(v, float) for v in pts]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        for k in range(n // (len(P) - 3) + 1):
            t = k / (n // (len(P) - 3) + 1)
            a, b, c, d = P[i - 1], P[i], P[i + 1], P[i + 2]
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(P[-2])
    return out


def swell(n, lo, hi, end=.5, peak=.55):
    """radius profile of a bushy tail"""
    out = []
    for i in range(n):
        t = i / (n - 1)
        out.append(lo + (hi - lo) * math.sin(min(t / peak, 1) * math.pi / 2) if t < peak else hi + (end - hi) * ((t - peak) / (1 - peak)) ** 1.7)
    return out
