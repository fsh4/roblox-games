"""python addzone.py Story story props15 20: builds only the files of one zone (animals, props, pieces) and writes their
sizes into src/shared/Data without touching the other zones"""
import importlib
import os
import re
import subprocess
import sys
from multiprocessing import Pool

import build
import vox
import world


def pieces(zone, rows):
    path = build.ROOT + "/src/shared/Data/World.luau"
    text = open(path).read()
    out = {}
    for _, p, m, deco, w in rows:
        lo, hi = m["P"].min(0), m["P"].max(0)
        d = dict(kind=world.PIECES[p][0], size=[round(float(v), 2) for v in hi - lo], centre=[round(float(v), 2) for v in (hi + lo) / 2],
                 props=[list(r) for r in deco])
        if w:
            d["water"] = dict(at=[float(w["x"]), float(w["y"]), -float(w["d"])], size=[float(w["sx"]), 1.0, float(w["sd"])])
        out[p] = d
    text = re.sub(r"\n\t\t" + zone + r" = \{\n\t\t\t(?=A1|A2|B|C|D).*?\n\t\t\},", "", text, flags=re.S)
    head = re.search(r"\n\tPieces = \{\n", text).end()
    body = "\n".join("\t" + r for r in build.lua({zone: out})[2:-2].split("\n"))
    open(path, "w").write(text[:head] + body + "\n" + text[head:])


def main(zone, animals, props, group):
    os.makedirs(build.TMP, exist_ok=True)
    with Pool(4) as pool:
        rigs = dict(pool.map(build.build_animal, [(n, animals) for n in importlib.import_module(animals).ALL]))
        build.write_rigs("AnimalRigs", {k[2:]: v for k, v in rigs.items()}, keep=True)
        rows = pool.map(world.piece, [(zone, p) for p in world.PIECES])
        made = pool.map(world.prop, list(importlib.import_module(props).ALL))
    vox.write_glb(f"{build.TMP}/W_{zone}.glb", [r[2] for r in rows])
    vox.write_glb(f"{build.TMP}/P_{group}.glb", [g for _, ms, _ in made for g in ms])
    pieces(zone, rows)
    subprocess.check_call([sys.executable, os.path.join(build.HERE, "addprops.py"), props])


if __name__ == "__main__":
    main(*sys.argv[1:5])
