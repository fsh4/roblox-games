"""python minisheet.py out.png: the mini figures put together, from the front and from behind"""
import math
import sys

import numpy as np
from PIL import Image

import minis
import vox
from sheet import GROUND, TMP, cf, shoot


def turn(x, y, z, pitch, yaw):
    a, b = math.cos(yaw), math.sin(yaw)
    c, s = math.cos(pitch), math.sin(pitch)
    return [x, y, z, a, b * s, b * c, 0, c, -s, -b, a * s, a * c]


scenes, B = [], minis.BRICK
for n, f in minis.ALL.items():
    m = f()
    ms = m.mesh()
    path = f"{TMP}/glb/V_{n}.glb"
    vox.write_glb(path, ms)
    print(n, {g["name"]: len(g["I"]) // 3 for g in ms})
    for tag, yaw in (("a", .5), ("b", math.pi - .5)):
        R = lambda x, y, z: (math.cos(yaw) * x + math.sin(yaw) * z, y, -math.sin(yaw) * x + math.cos(yaw) * z)
        items = []

        def put(node, x, y, z, pitch=0, pivot=(0, 0, 0)):
            r = turn(0, 0, 0, pitch, 0)
            q = [x * B - sum(r[3 + i] * pivot[i] for i in range(3)) * B, y * B - sum(r[6 + i] * pivot[i] for i in range(3)) * B, z * B - sum(r[9 + i] * pivot[i] for i in range(3)) * B]
            items.append(dict(glb=path, node=node, cf=turn(*R(*q), pitch, yaw)))
        put("Body", 0, 6, 0)
        put("Head", 0, 14, 0)
        put("Arm", 5.5, 13, 0, .3, (1.5, 0, 0))
        put("Arm", -5.5, 13, 0, -.3, (1.5, 0, 0))
        put("Leg", 2, 6, 0, -.25, (2, 0, 0))
        put("Leg", -2, 6, 0, .25, (2, 0, 0))
        scenes.append(dict(name=f"_m_{n}_{tag}", w=320, h=360, items=items, parts=[GROUND], cam=dict(p=[0, 4, -9.4], t=[0, 2.4, 0], fov=36), shadow=10, sky="#a9e2ff"))
shoot(scenes, TMP)
S = Image.new("RGB", (6 * 320, 4 * 360))
for i, s in enumerate(scenes):
    k = i // 2
    S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (k % 6 * 320, (k // 6 * 2 + i % 2) * 360))
S.save(sys.argv[1])
