"""python titansheet.py out.png Name...: giants in rest pose and in a bent pose, to check the cuts"""
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image

import build
import titans

HERE = os.path.dirname(os.path.abspath(__file__))
BEND = dict(Neck=(.35, 0, 0), Head=(.25, .2, 0), Jaw=(-.7, 0, 0), Trunk=(.9, 0, 0), Trunk2=(.8, 0, 0), Trunk3=(.6, 0, 0), EarR=(0, -.6, 0), EarL=(0, .6, 0), WingR=(0, 0, .5), WingL=(0, 0, -.5), TipR=(0, 0, .6), TipL=(0, 0, -.6),
            LegF=(.7, 0, 0), ShinF=(-.9, 0, 0), LegB=(.6, 0, 0), ShinB=(-.9, 0, 0), FootB=(.4, 0, 0), Tail2=(.3, .2, 0), Tail3=(.3, .3, 0), Tail4=(.3, .3, 0))


def turn(a):
    x, y, z = a
    c, s = np.cos, np.sin
    X = np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]])
    Y = np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]])
    Z = np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]])
    return X @ Y @ Z


def pose(m, name, bend, tag=""):
    out, at = [], {}
    b = m.brick
    for side in (1, -1):
        for n, p in m.parts.items():
            leg = n[:3] in ("Leg", "Shi", "Foo")
            if (side < 0 and not leg) or n in ("EyesShut", "EyesMad" if not bend else "EyesOpen"):
                continue
            flip = np.array([side if leg else 1, 1, 1])
            piv = p.pivot * b * flip
            par = p.parent and (p.parent, side if p.parent[:3] in ("Leg", "Shi") else 1)
            R, T, P0 = at[par] if par else (np.eye(3), np.zeros(3), np.zeros(3))
            t = T + R @ (piv - P0)
            r = R @ turn(BEND.get(n, (0, 0, 0))) if bend else R
            at[(n, side if leg else 1)] = (r, t, piv)
            o = t + r @ (np.array([2 * p.pivot[0] * b * (side < 0) * -1 if leg else 0, 0, 0]) - piv)
            out.append(dict(glb="A_Titan" + name, node=n + (tag if not n.startswith("Eyes") else ""), cf=[*map(float, o), *map(float, r.ravel())]))
    return out


if __name__ == "__main__":
    out, names = sys.argv[1], sys.argv[2:]
    tag = os.environ.get("TAG", "")
    scenes = []
    for n in names:
        m = titans.titan(n)
        size = {"Dragon": 34, "TRex": 32, "Mammoth": 27, "Elephant": 23}.get(n, 18)
        mid = [0, size * .45, 0]
        for k, (d, bend) in enumerate((((-.8, .3, -1), 0), ((-.9, .15, -.8), 1), ((.8, .4, .9), 1))):
            K = size * 1.9 / np.linalg.norm(d)
            scenes.append(dict(name=f"_t{n}{k}", w=560, h=460, items=pose(m, n, bend, tag), cam=dict(p=[mid[i] + d[i] * K for i in range(3)], t=mid, fov=40), shadow=size * 2, sky="#a9e2ff"))
    f = f"{build.TMP}/../titans{os.getpid()}.json"
    json.dump(scenes, open(f, "w"))
    subprocess.run(["node", HERE + "/../view/shoot.js", f, os.path.dirname(f)], check=True)
    os.remove(f)
    S = Image.new("RGB", (3 * 560, len(names) * 460))
    for i, s in enumerate(scenes):
        S.paste(Image.open(f"{os.path.dirname(f)}/{s['name']}.png").convert("RGB"), (i % 3 * 560, i // 3 * 460))
    S.save(out)
