"""python zoosheet.py out.png build/zoo1.json...: four running frames of every animal"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from sheet import TMP, shoot
scenes = [s for f in sys.argv[2:] for s in json.load(open(f))]
W, H = 620, 210
for s in scenes:
    lo, hi = np.array(s.pop("lo")), np.array(s.pop("hi"))
    mid = [float(v) for v in (lo + hi) / 2]
    k = max(float(hi[0] - lo[0]) / 2.6, float(hi[1] - lo[1]) * 1.1) * 3.1
    s.update(w=W, h=H, parts=[], cam=dict(p=[mid[0], mid[1] + k * .25, mid[2] - k * .97], t=mid, fov=20), shadow=float(np.linalg.norm(hi - lo)), sunDir=[-.6, .9, -.55], sunPower=2.0, amb=2.1, ambTop="#ffffff", ambBottom="#cbb7d8")
shoot(scenes, TMP)
cols = 3
S = Image.new("RGB", (W * cols, H * -(-len(scenes) // cols)), "#7fc4f5")
for i, s in enumerate(scenes):
    im = Image.open(f"{TMP}/{s['name']}.png").convert("RGB")
    ImageDraw.Draw(im).text((6, 4), s["name"][4:], fill="#101020")
    S.paste(im, (i % cols * W, i // cols * H))
S.save(sys.argv[1])
