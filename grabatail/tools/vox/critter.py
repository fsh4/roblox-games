"""Critter kit: big rounded brick boxes, flush eyes that share one socket, light tops, legs, tails."""
import math

import numpy as np

from vox import Model, Part, mix, mul, pack, rgb, smin, unpack

DARK = "1d1a27"
WHITE = "ffffff"

OPEN = dict(
    S=["DDD", "WDI", "DIw"],
    M=["DDD", "WDD", "DDI", "DIw"],
    L=["DDDD", "WWDD", "WWDI", "DDII", "DIIw"],
)
SHUT = dict(
    S=["...", "L.L", ".L."],
    M=["...", "...", "L.L", ".L."],
    L=["....", "....", "L..L", "LLLL", "...."],
)
MAD = dict(
    S=[".BB", "BBR", "RRD"],
    M=["..B", ".BB", "BBR", "RDR"],
    L=["...B", "..BB", "BBBR", "BRDR", ".RDR"],
)


def rb(p, x0, x1, y0, y1, z0, z1, r=0):
    if r <= 0:
        return (p.X > x0) & (p.X < x1) & (p.Y > y0) & (p.Y < y1) & (p.Z > z0) & (p.Z < z1)
    return p.rbox(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), ((x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2), r) < -.02


def rb2(p, x0, x1, y0, y1, z0, z1, r=0):
    """the same box on both sides, x measured outwards"""
    keep = p.X
    p.X = p.A
    d = rb(p, x0, x1, y0, y1, z0, z1, r)
    p.X = keep
    return d


def layers(p, rows, colour, r=1):
    """stack of slabs: (x half, y0, y1, z0, z1)"""
    for x, y0, y1, z0, z1 in rows:
        p.put(rb(p, -x, x, y0, y1, z0, z1, r), colour)


def face(m, x, y, z, size="M", iris="6b4a2c", brow=None, lash=None, parent="Head", white=False):
    """eyes sit in the front plane z of the parent, |x| from x outwards, bottom row at y. Built in finish(), after shading."""
    m.face = dict(x=x, y=y, z=z, size=size, iris=iris, brow=brow or DARK, lash=lash or DARK, parent=parent, white=white)


def carve_eyes(m):
    f = getattr(m, "face", None)
    if not f:
        return
    head = m.parts[f["parent"]]
    rows = len(OPEN[f["size"]])
    cols = len(OPEN[f["size"]][0])
    x0, y0, z = f["x"], f["y"], f["z"]
    lut = dict(D=DARK, W=WHITE, w="dff1ff", I=f["iris"], L=f["lash"], B=f["brow"], R="ff4b3a", K="0f0c1a", i=f.get("glow", f["iris"]))
    if f["white"]:
        lut["D"] = "2a2735"
    lo = (-(x0 + cols + 1), y0 - 1, z - 1)
    hi = (x0 + cols + 1, y0 + rows + 1, z + 2)
    cells = []
    kz = int(z - head.lo[2])
    for sgn in (1, -1):
        for r in range(rows):
            for c in range(cols):
                x = x0 + c if sgn > 0 else -(x0 + c) - 1
                y = y0 + rows - 1 - r
                view = cols - 1 - c if sgn > 0 else c
                cells.append((x, y, r, c, view))
    missing = blocked = 0
    skin = {}
    for x, y, r, c, view in cells:
        i, j = int(x - head.lo[0]), int(y - head.lo[1])
        v = head.v[i, j, kz]
        if v == 0:
            missing += 1
        if head.v[i, j, max(kz - 3, 0):kz].any():
            blocked += 1
        skin[(x, y)] = v
    good = [v for v in skin.values() if v]
    for tag, art in (("EyesOpen", OPEN), ("EyesShut", SHUT), ("EyesMad", MAD)):
        p = m.part(tag, lo, hi, head.pivot, f["parent"])
        rowsart = art[f["size"]]
        for x, y, r, c, view in cells:
            ch = rowsart[r][view if tag == "EyesOpen" else c]
            v = skin[(x, y)] or good[0]
            if ch != ".":
                v = pack(lut[ch])
            i, j, k = int(x - p.lo[0]), int(y - p.lo[1]), int(z - p.lo[2])
            p.v[i, j, k] = v
            p.flat[i, j, k] = ch != "."
    for x, y, r, c, view in cells:
        head.v[int(x - head.lo[0]), int(y - head.lo[1]), kz] = 0
    if missing or blocked:
        print(f"!! {m.name}: eye cells without head {missing}, covered {blocked}")


def tone(p, top=1.09, under=.84, lo=.95, hi=1.02):
    s = p.v > 0
    if not s.any():
        return
    free = ~p.flat
    up = np.zeros_like(s)
    up[:, :-1] = s[:, 1:]
    dn = np.zeros_like(s)
    dn[:, 1:] = s[:, :-1]
    ys = np.nonzero(s.any(axis=(0, 2)))[0]
    t = np.clip((np.arange(s.shape[1]) - ys.min()) / max(ys.max() - ys.min(), 1), 0, 1)
    t = np.round(t * 3) / 3
    k = np.broadcast_to((lo + (hi - lo) * t)[None, :, None], s.shape).copy()
    k[s & ~up] *= top
    k[s & ~dn] *= under
    p.tint(s & free, k)


SHIFT = dict(Body=(0, 0, 0), ShinF=(-1, -1, -1.2), ShinB=(-1, -1, -1.2), Head=(1, 1, -1), Jaw=(-2, -2, -2), EyesOpen=(1, 1, -2.2), EyesShut=(1, 1, -2.2), EyesMad=(1, 1, -2.2),
             LegF=(2, 2, 2), LegB=(2, 2, 2), WingR=(3, 3, 3), WingL=(-3, 3, 3), Tail=(-1, -1, 1),
             Hind=(-3.8, -3.8, .6), Hind2=(4, 4, -.7), Spin=(-3.2, -3, -3), SpinF=(3.8, -3, -3), EarR=(1.6, 2.6, 1.8), EarL=(-1.6, 2.6, 1.8))
STEP = .022


def finish(m, tones=True):
    for p in list(m.parts.values()):
        if tones and not p.name.startswith("Eyes"):
            tone(p)
    carve_eyes(m)
    m.shift = {k: tuple(v * STEP for v in SHIFT[k]) for k in m.parts}
    return m


def blush(h, x0, x1, y0, y1, z, c="ff8fa0"):
    h.paint(rb2(h, x0, x1, y0, y1, z, z + 1), c, True)


def leg(m, name, x0, x1, z0, z1, top, colour, foot=None, foot_h=2, toe=0, toes=0, claw=None, r=1, sock=None, sock_h=0, over=2):
    """box leg on the +x side; the other side is the same mesh"""
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    p = m.part(name, (x0 - 2, -1, z0 - toe - 2), (x1 + 2, top + over + 1, z1 + 2), (cx, top, cz), "Body")
    p.put(rb(p, x0, x1, -1.5, top + over, z0, z1, r) & (p.Y > 0), colour)
    if sock:
        p.paint(p.Y < sock_h, sock)
    if foot:
        p.paint(p.Y < foot_h, foot)
    if toe:
        p.put(rb(p, x0, x1, 0, foot_h, z0 - toe, z0 + 1), foot or colour)
    if toes:
        z = z0 - toe
        w = (x1 - x0) / toes
        for k in range(1, toes):
            xx = x0 + k * w
            p.cut(rb(p, np.floor(xx) - .01, np.floor(xx) + 1.01 if claw is None else np.floor(xx) - .02, 0, 1, z, z + 1))
    if claw:
        z = z0 - toe
        for k in range(toes or 2):
            xx = math.floor(x0 + (k + .5) * (x1 - x0) / (toes or 2))
            p.put(rb(p, xx, xx + 1, 0, 1, z - 1, z), claw, True)
    return p


def curve(kind, length, n=24, size=1.0):
    pts = []
    for i in range(n + 1):
        t = i / n
        if kind == "s":
            pts.append((0, length * (.62 * t + .12 * math.sin(t * math.pi * 1.6)), length * (.55 * math.sin(t * math.pi * .62) - .16 * max(0, t - .7))))
        elif kind == "back":
            pts.append((0, length * (.30 * t * t + .06 * math.sin(t * math.pi)), length * .92 * t))
        elif kind == "curl":
            a = t * math.pi * 3.6
            r = length * .23 * size
            pts.append((r * math.sin(a), r * (1 - math.cos(a)) + length * .06 * t, length * (.08 + .72 * t)))
        elif kind == "flag":
            pts.append((0, length * (.80 * t), length * (.50 * math.sin(t * math.pi * .5) - .10 * t * t)))
    return pts


def tail(m, pts, radii, colour, pivot, bands=None, tip=None, tip_from=1.0, flat_x=1.0, extra=None, pad=4, square=.55):
    """tail part whose origin is the root. square mixes the round section with a box section, so it reads as bricks"""
    n = len(pts) - 1
    rf = radii if callable(radii) else (lambda t: radii[0] + (radii[1] - radii[0]) * t)
    R = max(rf(i / n) for i in range(n + 1)) * max(1, flat_x) + pad
    P = np.array(pts, float)
    p = m.part("Tail", P.min(0) - R, P.max(0) + R, (0, 0, 0), "Body")
    best = np.full(p.v.shape, 1e9)
    at = np.zeros(p.v.shape)
    for i in range(n):
        a, b = P[i], P[i + 1]
        ab = b - a
        t = np.clip(((p.X - a[0]) * ab[0] + (p.Y - a[1]) * ab[1] + (p.Z - a[2]) * ab[2]) / max(ab.dot(ab), 1e-9), 0, 1)
        dx = (p.X - a[0] - ab[0] * t) / flat_x
        dy, dz = p.Y - a[1] - ab[1] * t, p.Z - a[2] - ab[2] * t
        rest = np.sqrt(dy ** 2 + dz ** 2)
        d = np.sqrt(dx ** 2 + rest ** 2) * (1 - square) + np.maximum(np.abs(dx), rest) * square
        dd = d - rf((i + .5) / n)
        w = dd < best
        best = np.where(w, dd, best)
        at = np.where(w, (i + t) / n, at)
    p.put(best < 0, colour)
    for lo, hi, c in bands or ():
        p.paint((at >= lo) & (at < hi), c)
    if tip:
        p.paint(at >= tip_from, tip)
    if extra:
        extra(p, P, at)
    m.mark("TailPivot", pivot)
    return p


def pom(p, c, h, r, colour):
    """rounded brick block around c"""
    p.put(p.rbox(tuple(c), h, r) < -.02, colour)


def lift(m, name, n):
    """moves a finished part up by n bricks, together with the eyes that will be cut into it"""
    p = m.parts[name]
    assert not p.v[:, p.v.shape[1] - n:].any(), name
    p.v = np.roll(p.v, n, axis=1)
    p.flat = np.roll(p.flat, n, axis=1)
    if m.face["parent"] == name:
        m.face["y"] += n


def hams(p, x, y0, y1, z0, z1, colour, gap=1, r=2.4):
    """two round haunches with a crease between them: the side of the animal the player looks at"""
    p.put(rb2(p, gap, x, y0, y1, z0, z1, r), colour)
    p.cut(rb(p, -gap, gap, y0, y1 - 2, z1 - 2, z1 + 1))


def splash(p, y, colour, every=5, deep=3):
    """uneven lower edge, as if it walked through a puddle"""
    k = (np.floor(p.X + 60) * 2 + np.floor(p.Z + 60) * 3) % every
    p.paint(p.Y < y + np.where(k < 1, deep, np.where(k < 3, deep - 2, 0)), colour)


def spots(p, rows, colour):
    """brick spots on the back plane: (x0, x1, y0, y1), painted on everything behind z"""
    for x0, x1, y0, y1, z in rows:
        p.paint(rb(p, x0, x1, y0, y1, z, 60), colour)


def side(s, a, c):
    return (a, c) if s > 0 else (-c, -a)


def pair(m, names, lo, hi, pivot, parent, fn):
    """the same part on both sides, x given outwards; fn(part, sx) paints it with sx(a, c)"""
    for s, nm in ((1, names[0]), (-1, names[1])):
        x0, x1 = side(s, lo[0], hi[0])
        w = m.part(nm, (x0, lo[1], lo[2]), (x1, hi[1], hi[2]), (pivot[0] * s, pivot[1], pivot[2]), parent)
        fn(w, lambda a, c, s=s: side(s, a, c))


def dots(p, mask, colour, every=5, seed=0, size=1.0):
    """regular rows of small square spots"""
    i, j, k = np.floor(p.X + 60), np.floor(p.Y + 60), np.floor(p.Z + 60)
    u, w = k + seed, j + seed * 2
    row = np.floor(w / every)
    a = ((u + row * (every // 2 + 1)) % every < size) & (w % every < size)
    row2 = np.floor(k / every)
    b = ((i + row2 * (every // 2 + 1)) % every < size) & (k % every < size)
    p.paint(mask & (a | (b & (p.Y > 0) & ~p.box2(0, 0, 0, 0, 0, 0))), colour)
