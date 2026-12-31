"""Centre line of the race track: segments -> samples every STEP studs. Used for the meshes and for the data the game reads."""
import math

import numpy as np

STEP = 4.0
FINE = 1.0
HALF = 17.0
# length, turn in degrees (right is positive), height at the end, look
PLAN = [
    (190, 0, 0, "Meadow"),
    (100, 62, 4, "Meadow"),
    (150, -112, 13, "Meadow"),
    (120, 78, 16, "Meadow"),
    (50, 0, 20, "Canyon"),
    (172, 172, 22, "Canyon"),
    (54, 0, 26, "Canyon"),
    (172, -172, 28, "Canyon"),
    (54, 0, 30, "Canyon"),
    (110, 64, 24, "Canyon"),
    (76, 0, 20, "River"),
    (44, 0, 31, "River"),
    (76, 0, 22, "River"),
    (80, 0, 16, "River"),
    (140, 100, 10, "Cave"),
    (150, -108, 4, "Cave"),
    (130, 84, 4, "Cave"),
    (90, 0, 8, "Lava"),
    (100, -66, 10, "Lava"),
    (60, 0, 11, "Lava"),
    (500, 372, 48, "Lava"),
    (50, 0, 50, "Final"),
    (44, 0, 61, "Final"),
    (130, 0, 26, "Final"),
    (90, 0, 14, "Final"),
    (110, -50, 14, "Final"),
    (90, 50, 14, "Final"),
    (270, 0, 14, "Final"),
]
GAPS = [12, 23]


def smooth(v, r):
    k = np.hanning(2 * r + 1)
    k /= k.sum()
    return np.convolve(np.pad(v, r, mode="edge"), k, mode="valid")


def line():
    turn, high, look, s0 = [], [], [], 0
    y = 0.0
    marks = []
    for long, deg, top, kind in PLAN:
        n = int(long / FINE)
        marks.append((s0, s0 + long))
        turn += [math.radians(deg) / long] * n
        high += list(y + (top - y) * np.arange(1, n + 1) / n)
        look += [kind] * n
        y = top
        s0 += long
    k = smooth(np.array(turn), 16)
    ang = np.concatenate(([0], np.cumsum(k) * FINE))[:-1]
    raw = np.array(high)
    cuts = [0] + [m for g in GAPS for m in marks[g]] + [len(raw)]
    h = np.concatenate([smooth(raw[a:b], 12) for a, b in zip(cuts[:-1], cuts[1:])])
    for g in GAPS:
        a = marks[g][0]
        h[a - 30:a] = np.linspace(h[a - 30], h[a - 30] + 30 * .27, 30)
    x = np.concatenate(([0], np.cumsum(np.sin(ang)) * FINE))[:-1]
    z = np.concatenate(([0], np.cumsum(-np.cos(ang)) * FINE))[:-1]
    return dict(S=np.arange(len(k)) * FINE, X=x, Z=z, Y=h, A=ang, K=k, Look=np.array(look), Marks=marks, Long=s0, Gaps=[marks[g] for g in GAPS])


def data():
    """the same line for the game: one row every STEP studs"""
    t = line()
    pick = np.arange(0, len(t["S"]), int(STEP / FINE))
    rows = {k: ",".join(f"{v:.{n}f}".rstrip("0").rstrip(".") if n else str(int(v)) for v in t[a][pick]) for k, a, n in (("X", "X", 2), ("Y", "Y", 3), ("Z", "Z", 2), ("A", "A", 4), ("K", "K", 5))}
    looks = []
    for i, (s0, s1) in enumerate(t["Marks"]):
        if not looks or looks[-1][0] != PLAN[i][3]:
            looks.append([PLAN[i][3], s0, s1])
        looks[-1][2] = s1
    out = ["--!strict", "return {", f"\tStep = {int(STEP)},", f"\tLong = {int(t['Long'])},"]
    out += [f"\t{k} = {{ {v} }}," for k, v in rows.items()]
    out.append("\tGaps = { " + ", ".join(f"{{ {a}, {b} }}" for a, b in t["Gaps"]) + " },")
    out.append("\tLooks = { " + ", ".join(f'{{ "{n}", {a}, {b} }}' for n, a, b in looks) + " } :: { { any } },")
    out.append("}")
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    import sys
    from PIL import Image, ImageDraw
    t = line()
    print("long", t["Long"], "x", t["X"].min(), t["X"].max(), "z", t["Z"].min(), t["Z"].max(), "radius", round(1 / np.abs(t["K"]).max(), 1))
    P = np.stack((t["X"], t["Z"]), 1)
    worst = 1e9
    for i in range(0, len(P), 4):
        far = np.abs(np.arange(len(P)) - i) > 130
        d = np.hypot(*(P[far] - P[i]).T)
        j = d.min()
        if j < 60:
            q = int(np.nonzero(far)[0][d.argmin()])
            print("near", i, q, round(j), "high", round(t["Y"][q] - t["Y"][i], 1))
    lo = P.min(0) - 60
    im = Image.new("RGB", tuple(int(v) for v in (P.max(0) + 60 - lo)), "white")
    d = ImageDraw.Draw(im)
    hue = dict(Meadow="green", Canyon="orange", River="blue", Cave="purple", Lava="red", Final="black")
    for i in range(0, len(P) - 4, 4):
        d.line([tuple(P[i] - lo), tuple(P[i + 4] - lo)], fill=hue[t["Look"][i]], width=34)
        if i % 200 == 0:
            d.text(tuple(P[i] - lo), str(i), fill="white")
    im.save(sys.argv[1])
    import os
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../src/shared/Data/RaceMap.luau"), "w").write(data())
