"""The ??? pet, admin gift only: a giant floating eye whose skin is a patchwork of every look. python secret.py build|sheet out.png
It has its own file so no list of normal animals ever picks it up. Front looks to -z"""
import math
import os
import sys

import numpy as np

import skins
import vox
from vox import Model

BRICK, R, H = .5, 16, 29
INK, WHITE = "1d1a27", "ffffff"
RING = ("ffcf2e", "6fdcff", "ff7fe0", "ff8fc6", "ff6a1f", "9a6bff", "7dff2a", "ffd21f", "dfe4f2", "c04bff")
QUERY = (".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#..")
SHOUT = ("..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#..")
LOOKS = ("G", "D", "R", "C", "L", "X", "T", "S", "Y", "V")


def shadow(h, k=.72):
    return "%02x%02x%02x" % tuple(int(int(h[i:i + 2], 16) * k) for i in (0, 2, 4))


def polar(p):
    y = p.Y - H
    flat = np.hypot(p.X, y)
    r = np.sqrt(flat ** 2 + p.Z ** 2)
    return r, np.arctan2(flat, -p.Z), np.arctan2(y, p.X), flat


def patch(p, mask):
    """every look owns one twisted slice of the skin, with ink seams between them"""
    import build
    r, front, turn, _ = polar(p)
    p.put(mask, "b9a4e0")
    share = ((turn + front * .9) / (2 * math.pi) * len(LOOKS)) % len(LOOKS)
    plain = p.v.copy()
    light = np.clip(.62 + (p.Y - H) / 60, .4, .95)
    for i, tag in enumerate(LOOKS):
        here = mask & (np.floor(share) == i)
        p.v = plain.copy()
        p.tint(p.v > 0, light)
        if tag in skins.PAINT:
            done = skins.PAINT[tag](p, BRICK * 1.4).v
        else:
            c = np.stack([((p.v[here] - 1) >> s) & 255 for s in (16, 8, 0)], -1).astype(float)
            c = np.round(build.VARIANTS[tag](c, None, None)).astype(np.int32)
            done = p.v.copy()
            done[here] = ((c[:, 0] << 16) | (c[:, 1] << 8) | c[:, 2]) + 1
        plain[here] = done[here]
    p.v = plain
    edge = np.minimum(share % 1, 1 - share % 1) * 2 * math.pi / len(LOOKS) * np.maximum(r * np.sin(front), 1)
    p.paint(mask & (edge < .5), INK)


def glyph(p, art, colour, z0, z1, y=0, wide=1):
    for j, row in enumerate(art):
        for i, ch in enumerate(row):
            if ch == "#":
                x = (len(row) // 2 + 1 - i) * wide
                top = y + (len(art) // 2 + 1 - j) * wide
                p.put(p.box(x - wide, x, top - wide, top, z0, z1), colour, True)


def model():
    m = Model("A_Mystery", BRICK)
    box = ((-24, H - 24, -24), (24, H + 26, 24))
    b = m.part("Body", *box, (0, H, 0))
    r, front, turn, flat = polar(b)
    patch(b, (r < R + 2) & (b.Z > -8))
    lid = np.hypot(front * R - .9 * R, r - R - 1) < 1.9
    b.put(lid, "3a2466")
    b.paint(lid & (b.Y > H + 2), "57389a")
    for k in range(-2, 3):
        t = math.pi / 2 + k * .36
        a = (math.cos(t) * 13.4, H + math.sin(t) * 13.4, -11.5)
        c = (math.cos(t) * 21, H + math.sin(t) * 21 - abs(k) * .4, -14.5)
        b.put(b.chain([a, c], (1.7, .9)), INK, True)
    h = m.part("Head", *box, (0, H, 0), "Body")
    r, front, turn, flat = polar(h)
    h.put((r < R) & (h.Z < -9.5), "fbf7ff")
    vein = (r < R) & (front > .66) & (np.abs(np.sin(turn * 4.5 + np.sin(front * 9) * .5)) < .1 + (front - .66) * .1)
    h.paint(vein, "ff8fa8", True)
    i = m.part("Iris", *box, (0, H, 0), "Head")
    r, front, turn, flat = polar(i)
    ring = (r < R + 1) & (r > R - 1.6) & (flat < 10)
    i.put(ring, INK, True)
    share = np.floor((turn + flat * .11) / (2 * math.pi) * 20) % 20
    for k, colour in enumerate(RING * 2):
        i.paint(ring & (flat < 9) & (share == k), colour, True)
        i.paint(ring & (flat < 9) & (flat > 7.6) & (share == k), shadow(colour), True)
    i.cut(flat < 4)
    for tag, art, colour in (("EyesOpen", QUERY, WHITE), ("EyesMad", SHOUT, "ff4b3a")):
        p = m.part(tag, *box, (0, H, 0), "Head")
        flat = np.hypot(p.X, p.Y - H)
        p.put((flat < 5.6) & (p.Z > -R - 2) & (p.Z < -R + 3), "0b0912", True)
        glyph(p, art, colour, -R - 2, -R, H)
        p.put(p.box(2, 4, H + 4, H + 5, -R - 2, -R), WHITE, True)
    s = m.part("EyesShut", *box, (0, H, 0), "Head")
    r, front, turn, flat = polar(s)
    shut = (r < R + 3) & (r > R + 1.8) & (front < .93)
    s.put(shut, "57389a")
    s.paint(shut & (s.Y < H - 1), "3a2466")
    s.paint(shut & (np.abs(s.Y - H + .5) < 1), INK, True)
    t = m.part("Tail", (-7, -7, -2), (7, 11, 26), (0, 0, 0))
    path = [(0, 0, 0), (0, -2, 6), (0, -1, 12), (0, 4, 18)]
    t.put(t.chain(path, (3.6, 2.8, 2.4, 2.2)), "ff9fb8")
    band = np.floor(t.Z / 2).astype(int) % len(RING)
    for k, colour in enumerate(RING):
        t.paint((t.v > 0) & (band == k), colour)
    t.put(t.ell((0, 6, 20), (4, 4, 4)), INK)
    m.mark("TailPivot", (0, H, R + 1))
    for name, colour in (("QueryA", "ff5ce0"), ("QueryB", "4fd2ff"), ("QueryC", "ffd21f")):
        q = m.part(name, (-7, -9, -3), (7, 9, 3))
        for dx, dy in ((0, 0), (.9, 0), (-.9, 0), (0, .9), (0, -.9)):
            q.X, q.Y = q.X - dx, q.Y - dy
            glyph(q, QUERY, INK, -1, 1, 0, 2)
            q.X, q.Y = q.X + dx, q.Y + dy
        glyph(q, QUERY, colour, -2, 2, 0, 2)
    m.shift = dict(Head=(.03, .03, .06))
    for p in (b, h, t):
        p.shade(lo=.9, hi=1.05, steps=4)
    return m


def write(folder):
    ms = model().mesh()
    print({g["name"]: len(g["I"]) // 3 for g in ms})
    vox.write_glb(f"{folder}/A_Mystery.glb", ms)
    return ms


def sheet(out):
    from PIL import Image
    from sheet import GROUND, TMP, cf, shoot
    ms = write(f"{TMP}/glb")
    rig = model().rig(ms)
    path = f"{TMP}/glb/A_Mystery.glb"
    parts = ["Body", "Head", "Iris", "EyesOpen"]
    views = (((0, 12, -34), parts), ((22, 20, -26), parts), ((26, 16, 22), parts), ((0, 12, -34), ["Body", "Head", "Iris", "EyesShut"]))
    scenes = []
    for k, (eye, names) in enumerate(views):
        its = [dict(glb=path, node=n, cf=cf(0, 0, 0, 0)) for n in names]
        its.append(dict(glb=path, node="Tail", cf=cf(0, H * BRICK, (R + 1) * BRICK, 0)))
        for j, q in enumerate("ABC"):
            its.append(dict(glb=path, node="Query" + q, cf=cf(math.cos(j * 2.1 + 1) * 14, 14 + j, math.sin(j * 2.1 + 1) * 14, 0)))
        scenes.append(dict(name=f"_secret{k}", w=640, h=640, items=its, parts=[GROUND], cam=dict(p=list(eye), t=[0, 13, 0], fov=48), shadow=24, sky="#a9e2ff"))
    shoot(scenes, TMP)
    S = Image.new("RGB", (1280, 1280))
    for k, s in enumerate(scenes):
        S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB").resize((640, 640)), (k % 2 * 640, k // 2 * 640))
    S.save(out)


def icon(out):
    from PIL import Image
    from icons import fit, outline, punch
    from sheet import TMP, cf, shoot
    write(f"{TMP}/glb")
    its = [dict(glb=f"{TMP}/glb/A_Mystery.glb", node=n, cf=cf(0, 0, 0, 0)) for n in ("Body", "Head", "Iris", "EyesOpen")]
    shoot([dict(name="_secret", w=512, h=512, items=its, parts=[], clear=True, cam=dict(p=[-15, 20, -36], t=[0, 15.6, 0], fov=34), shadow=30, sunDir=[-.6, .9, -.55], sunPower=2.0, amb=2.1, ambTop="#ffffff", ambBottom="#cbb7d8")], TMP)
    outline(fit(punch(Image.open(f"{TMP}/_secret.png"), 1.1, 1.05), 512, 28), 13).resize((256, 256), Image.LANCZOS).save(out)


if __name__ == "__main__":
    if sys.argv[1] == "icon":
        icon(sys.argv[2])
    elif sys.argv[1] == "sheet":
        sheet(sys.argv[2])
    else:
        import build
        os.makedirs(build.TMP, exist_ok=True)
        ms = write(build.TMP)
        rig = model().rig(ms)
        rig["parts"] = {k: v for k, v in rig["parts"].items() if not k.startswith("Query")}
        build.write_rigs("AnimalRigs", dict(Mystery=rig), True)
