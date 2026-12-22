"""Shared pieces for the animals: eyes with three moods, legs, hooves, tails."""
import math

import numpy as np

from vox import Model, mix, mul, pack, rgb, smin

BLACK = "17171f"
WHITE = "ffffff"
LASH = "2a2230"


def eyes(m, x, y, z, w=3, h=4, lid="d9a08c", iris=None, brow=None, parent="Head", pivot=None, gap=0, pupil=2, side=False):
    """x = inner edge of the eye, y = bottom, z = face plane (eye sticks out one brick towards -z). side: eye on the head's side at |x|"""
    pivot = pivot if pivot is not None else m.parts[parent].pivot
    brow = brow or BLACK

    def base(name):
        if side:
            p = m.part(name, (-(x + 2), y - 3, z - w - 2), (x + 2, y + h + 4, z + w + 2), pivot, parent)
        else:
            p = m.part(name, (-(x + w + 3), y - 3, z - 3), (x + w + 3, y + h + 4, z + 2), pivot, parent)
        return p

    def slab(p, a0, a1, b0, b1, d0=0, d1=1):
        """a: across the eye from its inner/front edge, b: up"""
        if side:
            return (p.A > x + d0) & (p.A < x + d1) & (p.Z > z + a0) & (p.Z < z + a1) & (p.Y > y + b0) & (p.Y < y + b1)
        return (p.A > x + a0) & (p.A < x + a1) & (p.Y > y + b0) & (p.Y < y + b1) & (p.Z < z - d0) & (p.Z > z - d1)

    p = base("EyesOpen")
    p.put(slab(p, 0, w, 0, h), WHITE, True)
    ph = max(2, h - 2) if h > 3 else 2
    o = 0
    p.paint(slab(p, o, o + pupil, (h - ph) // 2, (h - ph) // 2 + ph), iris or BLACK, True)
    if iris:
        p.paint(slab(p, o, o + max(1, pupil - 1), (h - ph) // 2, (h - ph) // 2 + ph - 1), BLACK, True)
    p.paint(slab(p, o + pupil - 1, o + pupil, (h - ph) // 2 + ph - 1, (h - ph) // 2 + ph), WHITE, True)

    p = base("EyesShut")
    p.put(slab(p, 0, w, 0, h), lid, True)
    p.paint(slab(p, 0, w, 0, 1), LASH, True)
    p.put(slab(p, w, w + 1, 0, 1), LASH, True)
    p.put(slab(p, w - 1, w, -1, 0), LASH, True)

    p = base("EyesMad")
    p.put(slab(p, 0, w, 0, h), "ffe9e0", True)
    p.paint(slab(p, 0, 1, 0, max(1, h - 2)), "e02a2a", True)
    p.paint(slab(p, 0, 1, 0, max(1, h - 3)), BLACK, True)
    for i in range(w + 1):
        top = h - 2 + round(i * 2.4 / w)
        p.put(slab(p, i - .01 if i else -.01, i + 1, top, top + 2, 0, 2), brow, True)
    if not side:
        p.v[(p.A < x)] = 0


def leg(m, name, x, z, top, w, d, colour, hoof, hoof_h=2, sock=None, sock_h=0, foot=0, foot_colour=None, pivot_y=None):
    """one leg centred on its own hip pivot at (x, top, z); used for left and right"""
    p = m.part(name, (x - w, -1, z - d - foot - 2), (x + w, top + 3, z + d + 2), (x, pivot_y or top, z), "Body")
    p.put(p.rbox((x, top / 2 + .5, z), (w / 2, top / 2 + .5, d / 2), 1.0) - .02, colour)
    if sock:
        p.paint(p.Y < sock_h, sock)
    if hoof_h:
        p.paint(p.Y < hoof_h, hoof)
    if foot:
        p.put(p.box(x - w / 2 - .01, x + w / 2 + .01, 0, max(1, hoof_h), z - d / 2 - foot, z + .5), foot_colour or hoof)
    p.cut(p.Y < 0)
    return p


def curve(kind, length, n=24, size=1.0):
    """tail centre lines, start at (0,0,0), going back (+z) and up"""
    pts = []
    for i in range(n + 1):
        t = i / n
        if kind == "s":
            pts.append((0, length * (.62 * t + .12 * math.sin(t * math.pi * 1.6)), length * (.55 * math.sin(t * math.pi * .62) - .16 * max(0, t - .7))))
        elif kind == "down":
            pts.append((0, length * (.12 * math.sin(t * math.pi) - .55 * t * t), length * .7 * math.sin(t * math.pi / 2)))
        elif kind == "up":
            pts.append((0, length * (.85 * t), length * (.42 * math.sin(t * math.pi * .55))))
        elif kind == "back":
            pts.append((0, length * (.30 * t * t + .06 * math.sin(t * math.pi)), length * .92 * t))
        elif kind == "curl":
            a = t * math.pi * 3.6
            r = length * .23 * size
            pts.append((r * math.sin(a), r * (1 - math.cos(a)) + length * .06 * t, length * (.08 + .72 * t)))
        elif kind == "hook":
            a = t * math.pi * 1.25
            pts.append((0, length * (.45 * t + .28 * math.sin(a * .9)), length * (.55 * math.sin(min(a, math.pi) * .5) - .30 * max(0, t - .6))))
    return pts


def tail(m, pts, radii, colour, pivot, name="Tail", bands=None, tip=None, tip_from=1.0, flat_x=1.0, extra=None, pad=4):
    """tail part whose origin is the tail root. radii: (root, tip) or callable(t)"""
    n = len(pts) - 1
    rf = radii if callable(radii) else (lambda t: radii[0] + (radii[1] - radii[0]) * t)
    R = max(rf(i / n) for i in range(n + 1)) * max(1, flat_x) + pad
    P = np.array(pts)
    p = m.part(name, P.min(0) - R, P.max(0) + R, (0, 0, 0), "Body")
    best = np.full(p.v.shape, 1e9)
    at = np.zeros(p.v.shape)
    for i in range(n):
        a, b = P[i], P[i + 1]
        ab = b - a
        t = np.clip(((p.X - a[0]) * ab[0] + (p.Y - a[1]) * ab[1] + (p.Z - a[2]) * ab[2]) / max(ab.dot(ab), 1e-9), 0, 1)
        dx = (p.X - a[0] - ab[0] * t) / flat_x
        d = np.sqrt(dx ** 2 + (p.Y - a[1] - ab[1] * t) ** 2 + (p.Z - a[2] - ab[2] * t) ** 2)
        tt = (i + t) / n
        r = rf((i + .5) / n)
        dd = d - r
        w = dd < best
        best = np.where(w, dd, best)
        at = np.where(w, tt, at)
    p.put(best < 0, colour)
    if bands:
        for lo, hi, c in bands:
            p.paint((at >= lo) & (at < hi), c)
    if tip:
        p.paint(at >= tip_from, tip)
    if extra:
        extra(p, P, at)
    m.mark("TailPivot", pivot)
    return p


def finish(m, shade=True, speck=.0):
    for p in m.parts.values():
        if p.name.startswith("Eyes"):
            continue
        if shade:
            p.shade(lo=.9, hi=1.05, steps=4)
        if speck:
            p.speckle(speck)
    return m
