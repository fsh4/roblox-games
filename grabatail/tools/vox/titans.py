"""Giant versions of the rare animals: the same bricks cut into more joints, twice as fine, with rounded edges and a real mouth.
python titans.py build [Name...] writes A_Titan<Name>.glb and src/shared/Data/TitanRigs.luau"""
import importlib
import os
import pickle
import sys
from multiprocessing import Pool

import numpy as np

import build

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import skins
import vox
from vox import Part

HOME = dict(TRex="dino", Dragon="dino", Unicorn="dino", Mammoth="snow", Reindeer="snow", MoonWolf="moon", Tiger="jungle", Elephant="savanna",
            GoldenPoodle="city", GarbageKing="city", Mermaid="reef", Kraken="reef", Yeti="wild2", Brachiosaurus="wild2", ClawMachine="toys", CometFox="space2", Kitsune="myth", Phoenix="myth", Hydra="myth", WorldSerpent="myth")
STEP = .03


def wide(m, n):
    out = m.copy()
    for _ in range(n):
        g = out.copy()
        for ax in range(3):
            for d in (1, -1):
                nb = np.roll(out, d, axis=ax)
                sl = [slice(None)] * 3
                sl[ax] = 0 if d > 0 else -1
                nb[tuple(sl)] = False
                g |= nb
        out = g
    return out


def split(m, src, name, mask, pivot, parent=None, lap=2):
    """moves the bricks inside the mask into a new joint; both sides keep a hidden stub so a bent joint never shows a hole"""
    p = m.parts[src]
    q = Part(name, (0, 0, 0), p.n, pivot, parent or src)
    q.lo = p.lo
    q.X, q.Y, q.Z, q.A = p.X, p.Y, p.Z, p.A
    solid = p.v > 0
    inner = solid & ~p.surface()
    take = solid & mask
    rest = solid & ~mask
    assert take.any() and rest.any(), (m.name, src, name)
    keep = rest | (take & inner & wide(rest, lap))
    give = take | (rest & inner & wide(take, lap))
    q.v, q.flat = np.where(give, p.v, 0), p.flat & give
    p.v, p.flat = np.where(keep, p.v, 0), p.flat & keep
    m.parts[name] = q
    return q


def mouth(m, name, y, z, x, pivot, teeth=(), inside="c43d55", dark="571627", parent="Head"):
    """cuts a jaw out of the snout"""
    h = m.parts["Head"]
    deep = (h.v > 0) & ~h.surface()
    j = split(m, "Head", name, (h.Y < y) & (h.Z < z) & (h.A < x), pivot, parent, 0)
    j.paint(deep & (j.Y > y - 1), inside, True)
    h.paint(deep & (h.Y > y) & (h.Y < y + 1) & (h.Z < z) & (h.A < x), dark, True)
    return j


def fine(p, solid=None):
    """twice the bricks, sharp edges shaved off"""
    lo = np.round(np.array(p.lo, float) * 2).astype(int)
    q = Part(p.name, lo, lo + p.n * 2, p.pivot * 2, p.parent)
    up = lambda a: a.repeat(2, 0).repeat(2, 1).repeat(2, 2)
    q.v, q.flat = up(p.v), up(p.flat)
    if p.name.startswith(("Eyes", "Tip")) or (p.name.startswith("Wing") and p.n[2] > 20):
        return q
    s = q.v > 0
    if solid is not None:
        s = s | up(solid)
    open_ = np.zeros(s.shape, int)
    for ax in range(3):
        def at(d):
            nb = np.roll(s, d, axis=ax)
            sl = [slice(None)] * 3
            sl[ax] = slice(0, d) if d > 0 else slice(d, None)
            nb[tuple(sl)] = False
            return nb
        for d in (1, -1):
            open_ += ~at(d) & at(-d) & at(-2 * d) & at(-3 * d)
    q.v[(open_ >= 2) & ~q.flat] = 0
    return q


def legs(m, front, back):
    for name, low, cut in (("LegF", "ShinF", front), ("LegB", "ShinB", back)):
        if cut:
            p = m.parts[name]
            split(m, name, low, p.Y < cut, (p.pivot[0], cut + .3, p.pivot[2]))


def tail(m, axis, cuts, parent="Body"):
    """axis y or z: straight cuts; axis d: cuts by the distance from the root, for curled tails"""
    p = m.parts["Tail"]
    at = np.array(m.marks["TailPivot"])
    q = Part("Tail", (0, 0, 0), p.n, at, parent)
    q.v, q.flat = p.v, p.flat
    q.lo = p.lo + at
    for k, a in zip("XYZ", at):
        setattr(q, k, getattr(p, k) + a)
    q.A = np.abs(q.X)
    m.parts["Tail"] = q
    way = dict(y=q.Y - at[1], z=q.Z - at[2], d=np.hypot(q.Y - at[1], q.Z - at[2]))[axis]
    src = "Tail"
    for i, c in enumerate(cuts):
        s = (m.parts[src].v > 0) & (np.abs(way - c) < 1)
        mid = (0, c + at[1] if axis == "y" else q.Y[s].mean(), c + at[2] if axis == "z" else q.Z[s].mean())
        src = split(m, src, f"Tail{i + 2}", way > c, mid).name


def fangs(m, rows, colour="fffdf2"):
    h = m.parts["Head"]
    for x0, x1, y0, y1, z0, z1 in rows:
        h.put((h.A > x0) & (h.A < x1) & (h.Y > y0) & (h.Y < y1) & (h.Z > z0) & (h.Z < z1), colour, True)


def neck(m, mask, pivot, head):
    h = m.parts["Head"]
    n = split(m, "Head", "Neck", mask(h), pivot, "Body")
    h.parent, h.pivot = "Neck", np.array(head, float)
    for k in ("EyesOpen", "EyesShut", "EyesMad"):
        m.parts[k].pivot = h.pivot
    return n


def trex(m):
    neck(m, lambda h: (h.Y < 33) & (h.Z > -14), (0, 27, -5), (0, 35, -9))
    p = m.parts["LegB"]
    split(m, "LegB", "ShinB", p.Y < 10, (6.5, 10.5, 4))
    p = m.parts["ShinB"]
    split(m, "ShinB", "FootB", p.Y < 3, (6.5, 3, 2.5))
    tail(m, "z", (7, 14, 21))


def dragon(m):
    neck(m, lambda h: (h.Y < 36) & (h.Z > -17), (0, 22, -10), (0, 38, -12))
    for s, a, b in ((1, "WingR", "TipR"), (-1, "WingL", "TipL")):
        w = m.parts[a]
        split(m, a, b, w.X * s > 17, (17 * s, 38, -6), lap=1)
    legs(m, 6, 6)
    tail(m, "z", (8, 16, 23))


def unicorn(m):
    mouth(m, "Jaw", 26, -17.9, 5, (0, 26, -16), inside="ff9fc0", dark="8a5fa8")
    neck(m, lambda h: (h.Y < 25) & (h.Z > -14), (0, 17, -8), (0, 26, -10))
    legs(m, 6, 6)
    tail(m, "z", (6,))


def reindeer(m):
    mouth(m, "Jaw", 23, -17.9, 5, (0, 23, -16), inside="e58a86", dark="4d2622")
    neck(m, lambda h: (h.Y < 23) & (h.Z > -17), (0, 20, -8), (0, 24, -11))
    legs(m, 6, 6)
    m.parts["Tail"].pivot = np.zeros(3)
    tail(m, "y", ())


def wolf(m):
    mouth(m, "Jaw", 18, -20.1, 5, (0, 18, -18))
    fangs(m, ((1, 2, 16, 18, -26, -25), (1, 3, 17, 18, -25, -21)))
    neck(m, lambda h: (h.Y < 21) & (h.Z > -9), (0, 15, -5), (0, 19, -10))
    legs(m, 5, 5)
    tail(m, "y", (8, 16))


def tiger(m):
    mouth(m, "Jaw", 12, -18.1, 5, (0, 12, -16))
    fangs(m, ((2, 3, 10, 12, -21, -20), (0, 1, 11, 12, -21, -20), (2, 3, 11, 12, -20, -18)))
    neck(m, lambda h: (h.Y < 22) & (h.Z > -9), (0, 14, -6), (0, 15, -9))
    legs(m, 4.5, 4.5)
    tail(m, "y", (5, 9, 13))


def trunk(m, x, z, tops, pivots):
    h = m.parts["Head"]
    split(m, "Head", "Trunk", (h.A < x) & (h.Z < z) & (h.Y < tops[0]), pivots[0], "Head")
    for i, (mask, piv) in enumerate(zip(tops[1:], pivots[1:])):
        src = "Trunk" if i == 0 else f"Trunk{i + 1}"
        p = m.parts[src]
        split(m, src, f"Trunk{i + 2}", mask(p), piv)
    h.paint((h.A < x - .5) & (h.Z < z + 1) & (h.Y < tops[0] - 3) & (h.Y > tops[0] - 7), "7c2b45", True)


def ears(m, x, z0, z1, y, py):
    for s, n in ((1, "EarR"), (-1, "EarL")):
        h = m.parts["Head"]
        split(m, "Head", n, (h.X * s > x) & (h.Z > z0) & (h.Z < z1) & (h.Y > y), (x * s, py, (z0 + z1) / 2), "Head", 1)


def mammoth(m):
    trunk(m, 3.5, -23, (25, lambda p: p.Y < 12, lambda p: p.Z < -31), ((0, 23, -23), (0, 13, -26.5), (0, 5, -30.5)))
    ears(m, 8, -17, -12, 20, 30)
    legs(m, 6, 6)
    tail(m, "y", (7,))


def elephant(m):
    trunk(m, 3.5, -20, (19, lambda p: p.Y < 9, lambda p: p.Z < -28), ((0, 17, -20), (0, 10, -24), (0, 4.5, -28)))
    ears(m, 8, -14, -9, 12, 24)
    legs(m, 6, 6)
    tail(m, "y", (7,))


def limbs(m, x=None, y=None):
    """cuts both wings (outside x) or both arms (below y) into a second joint"""
    for s, a, b in ((1, "WingR", "TipR"), (-1, "WingL", "TipL")):
        w = m.parts[a]
        near = (w.v > 0) & (np.abs(w.X * s - x) < 1.1 if x else np.abs(w.Y - y) < 1.1)
        spot = (x * s if x else w.X[near].mean(), y or w.Y[near].mean(), w.Z[near].mean())
        split(m, a, b, w.X * s > x if x else w.Y < y, spot, lap=1)


def poodle(m):
    neck(m, lambda h: (h.Y < 28) & (h.Z > -14.1), (0, 21, -7), (0, 29, -9))
    legs(m, 6, 6)
    tail(m, "y", (6,))


def king(m):
    h = m.parts["Head"]
    split(m, "Head", "Crown", (h.Y > 40) & (h.A < 8.1) & (h.Z > -13) & (h.Z < 3), (0, 40, -5), lap=0)
    limbs(m, y=14)
    legs(m, None, 5)
    tail(m, "d", (7, 14, 20))


def mermaid(m):
    limbs(m, y=17)
    tail(m, "z", (5,), "Hind")


def kraken(m):
    tail(m, "d", (6, 12, 18))


def yeti(m):
    limbs(m, y=14)
    legs(m, None, 5)
    tail(m, "d", (7,))


def brachio(m):
    neck(m, lambda h: (h.Y < 59.9) & (h.Z > -25), (0, 28, -9), (0, 60, -20))
    p = m.parts["Neck"]
    split(m, "Neck", "Neck2", p.Y > 44, (0, 44, -18))
    m.parts["Head"].parent = "Neck2"
    legs(m, 8, 8)
    tail(m, "z", (13, 26, 38))


def claw(m):
    b = m.parts["Body"]
    split(m, "Body", "Grab", (b.A < 4.1) & (b.Z > -3.1) & (b.Z < 3.1) & (b.Y > 31.9) & (b.Y < 40), (0, 40, 0), lap=0)
    b = m.parts["Body"]
    for s, n in ((1, "GrabR"), (-1, "GrabL")):
        split(m, "Body", n, (b.X * s > 1.9) & (b.X * s < 4.1) & (b.A < 4.1) & (np.abs(b.Z) < 1.1) & (b.Y > 26.9) & (b.Y < 32), (s * 3, 33, 0), "Grab", 0)
    tail(m, "d", (7, 14))


def comet(m):
    mouth(m, "Jaw", 21, -18.9, 5, (0, 21, -18))
    neck(m, lambda h: (h.Y < 19) & (h.Z > -13), (0, 17, -7), (0, 21, -9))
    legs(m, 6, 6)
    tail(m, "z", (8, 15))


def kitsune(m):
    mouth(m, "Jaw", 23, -18.9, 5, (0, 23, -18), dark="3a1f24")
    legs(m, 6, 6)
    tail(m, "z", ())
    p = m.parts["Tail"]
    at = p.pivot
    x, y = p.X, p.Y - at[1]
    way = np.clip(np.round(np.arctan2(x, y) / .36), -4, 4)
    far = np.hypot(x, y) > 4
    for k in (-4, -3, -2, -1, 1, 2, 3, 4):
        split(m, "Tail", f"Fan{k + 5}", far & (way == k), at, "Body", 1)


def phoenix(m):
    neck(m, lambda h: (h.Y < 26) & (h.Z > -12.1), (0, 19, -5), (0, 27, -8))
    limbs(m, x=18)
    legs(m, None, 5)
    tail(m, "z", (11, 22))


def hydra(m):
    mouth(m, "Jaw", 45, -21.9, 7, (0, 45, -20))
    fangs(m, ((3, 4, 42, 45, -31, -30), (0, 1, 42, 45, -31, -30)))
    neck(m, lambda h: (h.Y < 43) & (h.Z > -20), (0, 24, -9), (0, 44, -13))
    legs(m, 7, 7)
    tail(m, "z", (8, 16))


def serpent(m):
    neck(m, lambda h: (h.Y < 30.9) & (h.Z > -21.5), (0, 12, -9), (0, 32, -15))
    tail(m, "z", (9,), "Hind2")


CUT = dict(GoldenPoodle=poodle, GarbageKing=king, Mermaid=mermaid, Kraken=kraken, Yeti=yeti, Brachiosaurus=brachio, ClawMachine=claw, CometFox=comet, Kitsune=kitsune, Phoenix=phoenix, Hydra=hydra, WorldSerpent=serpent, TRex=trex, Dragon=dragon, Unicorn=unicorn, Reindeer=reindeer, MoonWolf=wolf, Tiger=tiger, Mammoth=mammoth, Elephant=elephant)


def titan(name):
    m = importlib.import_module(HOME[name]).ALL[name]()
    CUT[name](m)
    eyes = m.parts["EyesOpen"]
    head = m.parts["Head"]
    socket = np.zeros(head.v.shape, bool)
    i, j, k = np.nonzero(eyes.v)
    o = np.round(eyes.lo - head.lo).astype(int)
    socket[i + o[0], j + o[1], k + o[2]] = True
    out = {n: fine(p, socket if n == "Head" else None) for n, p in m.parts.items()}
    order = {}
    while len(order) < len(out):
        for n, p in out.items():
            if n not in order and (p.parent is None or p.parent in order):
                order[n] = p
    m.parts = order
    m.brick /= 2
    m.shift = {n: (0, 0, 0) if n == "Body" else tuple(STEP * v for v in ((k * 7) % 5 - 2, (k * 3) % 5 - 2, (k * 11) % 7 - 3)) for k, n in enumerate(order)}
    m.shift.update({n: tuple(np.array(m.shift["Head"]) + (0, 0, -STEP)) for n in order if n.startswith("Eyes")})
    for n, p in m.parts.items():
        if n[:4] not in ("Eyes", "Wing", "TipR", "TipL"):
            p.speckle(.045, 4, 3)
    return m


def groups(name):
    m = titan(name)
    base = m.mesh()
    rig = m.rig(base)
    out = list(base)
    eye = lambda n: n.startswith("Eyes")
    for tag, f in build.VARIANTS.items():
        out += [dict(g, name=f"{g['name']}_{tag}", C=f(g["C"], g["P"], g["name"])) for g in base if not eye(g["name"])]
    plain = m.parts
    for tag, paint in skins.PAINT.items():
        m.parts = {k: paint(p, m.brick * 2) for k, p in plain.items() if not eye(k)}
        out += [dict(g, name=f"{g['name']}_{tag}") for g in m.mesh()]
    return out, rig


def one(name):
    out, rig = groups(name)
    wing = lambda g: g["name"][:4] in ("Wing", "TipR", "TipL")
    if name == "Dragon":
        vox.write_glb(f"{build.TMP}/A_Titan{name}Wing.glb", [g for g in out if wing(g)])
    vox.write_glb(f"{build.TMP}/A_Titan{name}.glb", [g for g in out if name != "Dragon" or not wing(g)])
    print(name, "parts", len(rig["parts"]), "base", sum(v["tris"] for v in rig["parts"].values()), "worst", max((len(g["I"]) // 3, g["name"]) for g in out), flush=True)
    return name, rig


if __name__ == "__main__":
    os.makedirs(build.TMP, exist_ok=True)
    with Pool(4) as pool:
        rigs = dict(pool.map(one, sys.argv[2:] or list(HOME), 1))
    kept = f"{build.TMP}/titanrigs.pkl"
    old = pickle.load(open(kept, "rb")) if os.path.exists(kept) else {}
    old.update(rigs)
    pickle.dump(old, open(kept, "wb"))
    build.write_rigs("TitanRigs", old, keep=True)
