"""Builds every GLB of the game and uploads the changed ones: python build.py build|upload [filter]
Asset ids live in assets/ids.json (content hash -> id), rigs in src/shared/Data/*.luau"""
import copy
import hashlib
import importlib
import json
import os
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import vox

TMP = os.environ.get("GAT_TMP", "/tmp/claude-0/s/948013194697/scratchpad/gat") + "/glb"
IDS = ROOT + "/assets/ids.json"
CREATOR = "232083112"


def lum(C):
    return (C @ np.array([.299, .587, .114])) / 255


def ramp(t, stops):
    xs = [s[0] for s in stops]
    cs = np.array([vox.rgb(s[1]) for s in stops], float)
    return np.stack([np.interp(t, xs, cs[:, i]) for i in range(3)], 1)


def gold(C, P, name):
    return ramp(lum(C), [(0, "7a3f05"), (.25, "b86a08"), (.5, "f0a510"), (.75, "ffc928"), (1, "fff0a0")])


def diamond(C, P, name):
    return ramp(lum(C), [(0, "1f5fa8"), (.25, "2c93d8"), (.5, "4fc6f2"), (.75, "a4ecff"), (1, "f2feff")])


def rainbow(p, brick):
    """bricks get their hue before meshing, so the stripes stay clean on merged faces"""
    v = p.v - 1
    ch = np.stack([(v >> sh) & 255 for sh in (16, 8, 0)], -1).astype(float)
    L = np.clip(ch @ np.array([.299, .587, .114]) / 255, 0, 1)
    L = np.round(L * 6) / 6
    h = np.floor((p.Z * .075 + p.Y * .045) * brick * 12) / 12 % 1
    s, k = .86 - .34 * L, .84 + .16 * L
    f = lambda n: k - k * s * np.clip(np.minimum((n + h * 6) % 6, 4 - (n + h * 6) % 6), 0, 1)
    r, g, b = (np.round(np.clip(f(n), 0, 1) * 255).astype(np.int32) for n in (5, 3, 1))
    out = copy.copy(p)
    out.v = np.where(p.v > 0, ((r << 16) | (g << 8) | b) + 1, 0)
    return out


VARIANTS = dict(G=gold, D=diamond)


def animals():
    out = {}
    for k in range(1, 6):
        out.update(importlib.import_module(f"animals{k}").ALL)
    return out


def build_animal(args):
    name, k = args
    fn = importlib.import_module(f"animals{k}").ALL[name]
    m = fn()
    base = m.mesh()
    rig = m.rig(base)
    groups = list(base)
    for tag, f in VARIANTS.items():
        for g in base:
            if g["name"].startswith("Eyes"):
                continue
            groups.append(dict(g, name=f"{g['name']}_{tag}", C=f(g["C"], g["P"], g["name"])))
    m.parts = {k: (p if k.startswith("Eyes") else rainbow(p, m.brick)) for k, p in m.parts.items()}
    for g in m.mesh():
        if not g["name"].startswith("Eyes"):
            groups.append(dict(g, name=g["name"] + "_R"))
    path = f"{TMP}/A_{name}.glb"
    vox.write_glb(path, groups)
    return "A_" + name, rig


def lua(v, ind=0):
    pad = "\t" * (ind + 1)
    if isinstance(v, dict):
        if not v:
            return "{}"
        rows = []
        for k, x in v.items():
            key = k if k.isidentifier() else f'["{k}"]'
            rows.append(f"{pad}{key} = {lua(x, ind + 1)},")
        return "{\n" + "\n".join(rows) + "\n" + "\t" * ind + "}"
    if isinstance(v, (list, tuple)):
        if len(v) == 3 and all(isinstance(x, (int, float)) for x in v):
            return "Vector3.new(" + ", ".join(f"{x:g}" for x in v) + ")"
        return "{ " + ", ".join(lua(x, ind) for x in v) + " }"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return '"' + v + '"'
    if v is None:
        return "nil"
    return f"{v:g}"


def write_rigs(name, rigs):
    d = ROOT + "/src/shared/Data"
    os.makedirs(d, exist_ok=True)
    with open(f"{d}/{name}.luau", "w") as f:
        f.write("--!strict\nreturn " + lua(rigs) + " :: { [string]: any }\n")


def build(what=None):
    os.makedirs(TMP, exist_ok=True)
    jobs = [(n, k) for k in range(1, 6) for n in importlib.import_module(f"animals{k}").ALL]
    from multiprocessing import Pool
    with Pool(4) as p:
        if not what or what == "animals":
            rigs = dict(p.map(build_animal, jobs))
            write_rigs("AnimalRigs", {k[2:]: {a: b for a, b in v.items()} for k, v in rigs.items()})
        if not what or what == "world":
            try:
                world = importlib.import_module("world")
            except ModuleNotFoundError:
                return
            world.build(p, TMP, write_rigs)


def digest(path):
    return hashlib.sha1(open(path, "rb").read()).hexdigest()[:16]


def upload(filt=None):
    import cloud
    ids = json.load(open(IDS)) if os.path.exists(IDS) else {}
    todo = []
    for f in sorted(os.listdir(TMP)):
        if not f.endswith(".glb") or not (f[:2] in ("A_", "W_", "P_", "H_")):
            continue
        n = f[:-4]
        if filt and filt not in n:
            continue
        h = digest(f"{TMP}/{f}")
        if ids.get(n, {}).get("hash") != h:
            todo.append((n, h))
    print(len(todo), "to upload")

    def one(a):
        n, h = a
        for t in range(5):
            st, body = cloud.upload_asset(f"{TMP}/{n}.glb", "GAT " + n, CREATOR, "Model", "model/gltf-binary", "Grab a Tail model")
            aid = (body.get("response") or {}).get("assetId")
            if aid:
                return n, h, aid
            print(n, st, json.dumps(body)[:300])
            import time
            time.sleep(8 * (t + 1))
        return n, h, None
    os.makedirs(os.path.dirname(IDS), exist_ok=True)
    with ThreadPoolExecutor(4) as ex:
        for n, h, aid in ex.map(one, todo):
            if aid:
                ids[n] = dict(id=int(aid), hash=h)
                json.dump(ids, open(IDS, "w"), indent=1, sort_keys=True)
            print(n, aid, flush=True)


if __name__ == "__main__":
    cmd = sys.argv[1]
    arg = sys.argv[2] if len(sys.argv) > 2 else None
    dict(build=build, upload=upload)[cmd](arg)
