"""Builds animals to GLB and renders contact sheets: python sheet.py out.png Chicken Pig ..."""
import json
import os
import subprocess
import sys

import vox

HERE = os.path.dirname(os.path.abspath(__file__))
TMP = os.environ.get("GAT_TMP", "/tmp/claude-0/s/948013194697/scratchpad/gat")
sys.path.insert(0, HERE)


def cf(x=0, y=0, z=0, yaw=0):
    import math
    c, s = math.cos(yaw), math.sin(yaw)
    return [x, y, z, c, 0, s, 0, 1, 0, -s, 0, c]


def build(name, fn):
    m = fn()
    meshes = m.mesh()
    os.makedirs(TMP + "/glb", exist_ok=True)
    path = f"{TMP}/glb/{name}.glb"
    vox.write_glb(path, meshes)
    return m, meshes, path


def items(m, path, x=0, z=0, yaw=0, mood="EyesOpen", scale=1):
    import math
    out = []
    b = m.brick
    c, s = math.cos(yaw), math.sin(yaw)

    def at(px, py, pz):
        return cf(x + c * px + s * pz, py, z - s * px + c * pz, yaw)
    for n, p in m.parts.items():
        if n.startswith("Eyes") and n != mood:
            continue
        if n == "Tail":
            t = m.marks["TailPivot"]
            out.append(dict(glb=path, node=n, cf=at(t[0] * b, t[1] * b, t[2] * b)))
        elif n in ("LegF", "LegB"):
            out.append(dict(glb=path, node=n, cf=at(0, 0, 0)))
            out.append(dict(glb=path, node=n, cf=at(-2 * p.pivot[0] * b, 0, 0)))
        else:
            out.append(dict(glb=path, node=n, cf=at(0, 0, 0)))
    return out


def shoot(scenes, out):
    f = f"{TMP}/scene{os.getpid()}.json"
    json.dump(scenes, open(f, "w"))
    subprocess.run(["node", HERE + "/../view/shoot.js", f, out], check=True)
    os.remove(f)


GROUND = dict(t="box", s=[400, 2, 400], c=[0, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1], k=[.42, .74, .32])

if __name__ == "__main__":
    import importlib
    from PIL import Image
    allf = {}
    for k in (1, 2, 3, 4, 5):
        try:
            allf.update(importlib.import_module(f"animals{k}").ALL)
        except ModuleNotFoundError as e:
            if f"animals{k}" not in str(e):
                raise
    out, names = sys.argv[1], sys.argv[2:] or list(allf)
    scenes = []
    for n in names:
        m, meshes, path = build(n, allf[n])
        tris = {q["name"]: len(q["I"]) // 3 for q in meshes}
        import numpy as np
        P = np.concatenate([q["P"] for q in meshes if q["name"] != "Tail"])
        lo, hi = P.min(0), P.max(0)
        size = float(max(hi[1] - lo[1], (hi[2] - lo[2]) * .8, 3))
        print(n, "size", np.round(hi - lo, 1), "tris", sum(tris.values()), tris)
        mid = [0, float(hi[1]) * .5, float(lo[2] + hi[2]) / 2 + size * .08]
        for tag, d, mood in (("a", (-.75, .42, -1), "EyesOpen"), ("b", (1, .16, 0.0), "EyesMad"), ("c", (.62, .5, 1), "EyesShut")):
            k = size * 1.75 / np.linalg.norm(d)
            scenes.append(dict(name=f"_{n}_{tag}", w=460, h=400, items=items(m, path, mood=mood), parts=[GROUND], cam=dict(p=[mid[i] + d[i] * k for i in range(3)], t=mid, fov=40), shadow=size * 2, sky="#a9e2ff"))
    shoot(scenes, TMP)
    cols = 6 if len(names) > 2 else 3
    rows = (len(scenes) + cols - 1) // cols
    S = Image.new("RGB", (cols * 460, rows * 400))
    for i, s in enumerate(scenes):
        S.paste(Image.open(f"{TMP}/{s['name']}.png").convert("RGB"), (i % cols * 460, i // cols * 400))
    S.save(out)
