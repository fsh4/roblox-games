"""Player pens: a low fence that grows by one step per level, two sign boards beside the gate, extras along the back."""
import math

import numpy as np

from props1 import one
from props2 import CREAM, NAVY, WOOD2, WOOD3
from props3 import PAW, STONE, stamp
from vox import hash3, mul

# studs: width, gate opening, depth per level
WIDE, GAP = 28, 9
DEEP = (28, 32, 36, 40, 44, 48, 52)
B = .5
BOARD = dict(x=8.4, y=3, w=6, h=3)
TOE = ("X.X.X", "X.X.X", ".XXX.", "XXXXX", "XX.XX")
HUES = ("ff5b5b", "ff9a3c", "ffd23c", "6fdc4a", "3fc8f0", "6d7bff", "c56bff")
STYLE = (
    dict(post="a8713f", post2="96622f", rail="c98f55", cap="7d4f29", trim="8a5a30"),
    dict(post="ffffff", post2="e9eefa", rail="f4f7ff", cap="6fdc4a", trim="58c43a"),
    dict(post="3f8cf2", post2="357dde", rail="8cc4ff", cap="ffffff", trim="3f8cf2"),
    dict(post="8a4fe0", post2="7a41cd", rail="bb8bff", cap="ffd23c", trim="8a4fe0"),
    dict(post="ff5fa2", post2="ffffff", rail="ff9cc7", cap="ffffff", trim="ff5fa2"),
    dict(post="ffc928", post2="f2ae18", rail="ffe27a", cap="ff6a3c", trim="f2ae18"),
    dict(post="ffffff", post2="f0f3ff", rail="ffd23c", cap="ffd23c", trim="ffc928"),
)


def pen(level):
    s = STYLE[level - 1]
    name = f"Pen{level}"

    def f():
        w, d = int(WIDE / B / 2), int(DEEP[level - 1] / B)
        m, p = one(name, B, (-w - 2, 0, -3), (w + 2, 25, d + 2))
        side = (p.A > w - 2) & (p.A < w) & (p.Z > 0) & (p.Z < d)
        back = (p.Z > d - 2) & (p.Z < d) & (p.A < w)
        for y in (2, 5):
            k = (side | back) & (p.Y > y) & (p.Y < y + 2)
            p.put(k, s["rail"])
            p.paint(k & (p.Y < y + 1), mul(s["rail"], .9))
        n = max(4, round(d / 12))
        rows = [(w - 1, z) for z in np.linspace(1, d - 1, n)] + [(x, d - 1) for x in (w * .33, w * .66)] + [(0, d - 1)]
        for i, (x, z) in enumerate(rows):
            for q in ((1, -1) if x else (1,)):
                x0, z0 = math.floor(x * q), math.floor(z)
                k = p.box(x0 - 1.01, x0 + 2.01, 0, 8, z0 - 1.01, z0 + 2.01)
                hue = HUES[i % len(HUES)] if level == 7 else None
                p.put(k, hue or s["post"])
                p.paint(k & (np.floor(p.Y / 2) % 2 == 0), mul(hue, .92) if hue else s["post2"])
                p.put(p.box(x0 - 1.01, x0 + 2.01, 8, 9, z0 - 1.01, z0 + 2.01), s["cap"])
        # two boards: name on the left hand of a visitor (+x), level on the other
        for q in (1, -1):
            c = q * BOARD["x"] / B
            hw = BOARD["w"] / B / 2 + 1
            y0, y1 = (BOARD["y"] - BOARD["h"] / 2) / B - 1, (BOARD["y"] + BOARD["h"] / 2) / B + 1
            u = np.abs(p.X - c)
            for e in (-1, 1):
                k = (np.abs(p.X - c - e * (hw - .5)) < 1.51) & (p.Z > -1) & (p.Z < 3) & (p.Y < y1 + 1)
                p.put(k, s["post"])
                p.paint(k & (np.floor(p.Y / 2) % 2 == 0), s["post2"])
                p.put((np.abs(p.X - c - e * (hw - .5)) < 1.51) & (p.Z > -1) & (p.Z < 3) & (p.Y > y1 + 1) & (p.Y < y1 + 2), s["cap"])
            p.put((u < hw - 1) & (p.Y > y0) & (p.Y < y1) & (p.Z > 0) & (p.Z < 2), s["trim"])
            p.paint((u < hw - 2) & (p.Y > y0 + 1) & (p.Y < y1 - 1) & (p.Z > 0) & (p.Z < 2), "2b2350", True)
        c = BOARD["x"] / B
        top = math.ceil((BOARD["y"] + BOARD["h"] / 2) / B + 1)
        p.put(stamp(p, p.X, p.Y, TOE, c, top) & (p.Z > 0) & (p.Z < 2), s["cap"])
        # extras along the back fence, one more with every level
        if level >= 2:
            k = p.box(-w + 4, -w + 12, 0, 5, d - 9, d - 3) & ~(p.box(-w + 4, -w + 6, 3, 5, d - 9, d - 3))
            p.put(k, "f2c84b")
            p.paint(k & (hash3(p.X, p.Y, p.Z, 5) > .66), "ddac34")
            p.paint(k & (np.floor(p.X) == -w + 7), "c4453c")
        if level >= 3:
            t = p.box(w - 16, w - 4, 0, 3, d - 8, d - 3)
            p.put(t, WOOD2)
            p.paint(t & (np.floor(p.Y) == 1), WOOD3)
            p.put(p.box(w - 15, w - 5, 2, 3, d - 7, d - 4), "4cc8ea", True)
        if level >= 4:
            for q in (1, -1):
                for z in (1, d - 1):
                    x0 = q * (w - 1)
                    x0 = math.floor(x0)
                    p.put(p.box(x0 - .01, x0 + 1.01, 9, 11, z - .01, z + 1.01), NAVY)
                    p.put(p.box(x0 - 1.01, x0 + 2.01, 11, 14, z - 1.01, z + 2.01), "ffe99a", True)
                    p.put(p.box(x0 - 1.01, x0 + 2.01, 14, 15, z - 1.01, z + 2.01), s["trim"])
        if level >= 5:
            for i, x in enumerate((-9, 0, 9)):
                p.put(p.box(x - .01, x + 1.01, 9, 17, d - 1.01, d + .01), CREAM)
                k = (p.X > x + 1) & (p.X < x + 7 - np.abs(p.Y - 14.5)) & (p.Y > 12) & (p.Y < 17) & (p.Z > d - 1.01) & (p.Z < d + .01)
                p.put(k, HUES[(i * 2 + level) % 7])
        if level >= 6:
            k = (np.sqrt((p.X - 0) ** 2 + (p.Z - d + 6) ** 2) < 3.2) & (p.Y < 2)
            p.put(k, STONE[1])
            p.put((np.sqrt(p.X ** 2 + (p.Z - d + 6) ** 2) < 1.6) & (p.Y > 1) & (p.Y < 4), "ffc928")
            p.put(stamp(p, p.X, p.Y, PAW, 0, 4) & (p.Z > d - 7.01) & (p.Z < d - 4.99), "ffd23c")
        return m
    return f


ALL = {f"Pen{i}": pen(i) for i in range(1, 8)}
