"""python psheet.py module[,module] out.png [names]: contact sheet of props; W=tile size, C=columns"""
import importlib
import json
import os
import sys

import numpy as np
from PIL import Image

import vox
from sheet import GROUND, TMP, cf, shoot

ALL = {}
for k in sys.argv[1].split(","):
    ALL.update(importlib.import_module(k).ALL)
names = sys.argv[3:] or list(ALL)
W, C = int(os.environ.get("W", 300)), int(os.environ.get("C", 9))
os.makedirs(TMP + "/glb", exist_ok=True)
scenes = []
tot = 0
for n in names:
    m = ALL[n]()
    ms = m.mesh()
    p = f"{TMP}/glb/V_{n}.glb"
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
    scenes.append(dict(name="_p_" + n, w=W, h=W, items=[dict(glb=p, cf=cf())], parts=[] if os.environ.get('AIR') else [GROUND], cam=dict(p=[mid[i] + float(d[i]) * k for i in range(3)], t=mid, fov=40), shadow=size * 1.6, sky="#a9e2ff"))
shoot(scenes, TMP)
C = min(C, len(scenes))
S = Image.new("RGB", (C * W, (len(scenes) + C - 1) // C * W))
for i, s in enumerate(scenes):
    S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % C * W, i // C * W))
S.save(sys.argv[2])
print("total", tot)
