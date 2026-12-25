"""Builds every GLB of the game and uploads the changed ones: python build.py build|upload [filter]
Asset ids live in assets/ids.json (content hash -> id), rigs in src/shared/Data/*.luau"""
import hashlib
import importlib
import json
import os
import re
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
sys.path.append(os.path.dirname(HERE))
import check
import skins
import vox

TMP = os.environ.get("GAT_TMP", "/tmp/claude-0/s/948013194697/scratchpad/gat") + "/glb"
IDS = ROOT + "/assets/ids.json"
CREATOR = "273225384"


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


VARIANTS = dict(G=gold, D=diamond)


def animals():
    return check.zoo()


def save(name, groups):
    """the first looks stay in A_<name>, the later ones go to B_<name> so old files never change"""
    late = [g for g in groups if g["name"][-2:] in skins.LATE]
    vox.write_glb(f"{TMP}/A_{name}.glb", [g for g in groups if g["name"][-2:] not in skins.LATE])
    vox.write_glb(f"{TMP}/B_{name}.glb", late)


def build_animal(args):
    name, module = args
    m = importlib.import_module(module).ALL[name]()
    base = m.mesh()
    rig = m.rig(base)
    groups = list(base)
    for tag, f in VARIANTS.items():
        for g in base:
            if g["name"].startswith("Eyes"):
                continue
            groups.append(dict(g, name=f"{g['name']}_{tag}", C=f(g["C"], g["P"], g["name"])))
    plain = m.parts
    for tag, paint in skins.PAINT.items():
        m.parts = {k: (p if k.startswith("Eyes") else paint(p, m.brick * (2 if getattr(m, "dense", False) else 1))) for k, p in plain.items()}
        for g in m.mesh():
            if not g["name"].startswith("Eyes"):
                groups.append(dict(g, name=f"{g['name']}_{tag}"))
    save(name, groups)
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


def write_rigs(name, rigs, keep=False):
    d = ROOT + "/src/shared/Data"
    os.makedirs(d, exist_ok=True)
    if keep:
        text = open(f"{d}/{name}.luau").read()
        for n, rig in rigs.items():
            text = re.sub(r"\n\t" + n + r" = \{.*?\n\t\},", "", text, flags=re.S)
            text = text[:text.rindex("\n}")] + "\n" + lua({n: rig})[2:-2] + "\n}" + text[text.rindex("\n}") + 2:]
        open(f"{d}/{name}.luau", "w").write(text)
        return
    with open(f"{d}/{name}.luau", "w") as f:
        f.write("--!nonstrict\nreturn " + lua(rigs) + " :: { [string]: any }\n")


def build(what=None):
    os.makedirs(TMP, exist_ok=True)
    jobs = [(n, k) for k in check.MODULES for n in importlib.import_module(k).ALL]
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
        if not f.endswith(".glb") or f[:2] not in ("A_", "B_", "W_", "P_", "H_"):
            continue
        n = f[:-4]
        if filt and not n.startswith(filt):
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
