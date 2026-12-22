"""python psheet.py module out.png [names]: contact sheet of props"""
import importlib
import json
import os
import sys

import numpy as np
from PIL import Image

import vox
from sheet import GROUND, TMP, cf, shoot

mod = importlib.import_module(sys.argv[1])
names = sys.argv[3:] or list(mod.ALL)
os.makedirs(TMP + "/glb", exist_ok=True)
scenes = []
tot = 0
for n in names:
    m = mod.ALL[n]()
    ms = m.mesh()
    p = f"{TMP}/glb/P_{n}.glb"
    vox.write_glb(p, ms)
    P = np.concatenate([q["P"] for q in ms])
    lo, hi = P.min(0), P.max(0)
    t = sum(len(q["I"]) // 3 for q in ms)
    tot += t
    size = float(max(hi - lo))
    print(n, np.round(hi - lo, 1), t)
    mid = [float(v) for v in (lo + hi) / 2]
    d = np.array((-.6, .38, -1.0))
    k = size * 1.75 / np.linalg.norm(d)
    scenes.append(dict(name="_p_" + n, w=300, h=300, items=[dict(glb=p, cf=cf())], parts=[GROUND], cam=dict(p=[mid[i] + float(d[i]) * k for i in range(3)], t=mid, fov=40), shadow=size * 1.6, sky="#a9e2ff"))
shoot(scenes, TMP)
C = 9
S = Image.new("RGB", (C * 300, (len(scenes) + C - 1) // C * 300))
for i, s in enumerate(scenes):
    S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % C * 300, i // C * 300))
S.save(sys.argv[2])
print("total", tot)
