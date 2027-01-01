"""python zoneview.py out.png Zone: one zone alone, with its own sky, without building the other worlds and the lobby"""
import math
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

import chunks
import vox
import world
from chunks import LEN, centre
from world import PIECES
from sheet import TMP, cf, shoot


def main(out, zone):
    os.makedirs(TMP + "/glb", exist_ok=True)
    with Pool(4) as pool:
        rows = pool.map(world.piece, [(zone, p) for p in PIECES])
        names = sorted({i[0] for r in rows for i in r[3]} | {"Ob" + n for n in ()} | {q for q in world.PROPS if q.startswith("Gate" + zone)})
        made = pool.map(world.prop, names)
    vox.write_glb(f"{TMP}/glb/Z_{zone}.glb", [r[2] for r in rows])
    vox.write_glb(f"{TMP}/glb/Z_Props.glb", [g for _, ms, _ in made for g in ms])
    piv = {n if q == "Mesh" else f"{n}_{q}": v["pivot"] for n, _, rig in made for q, v in rig["parts"].items()}
    by = {r[1]: r for r in rows}
    items, parts, x, z = [], [], 0, 0
    for p in ("A1", "B", "D", "C", "A2"):
        _, _, _, deco, w = by[p]
        items.append(dict(glb=f"{TMP}/glb/Z_{zone}.glb", node=f"{zone}_{p}", cf=cf(x, 0, z)))
        for n, px, py, pz, yaw, sc in deco:
            items.append(dict(glb=f"{TMP}/glb/Z_Props.glb", node=n, cf=cf(x + px, py, z + pz, math.radians(yaw)), scale=sc))
        if w:
            c = [int(chunks.BIOMES[zone]["water"][q:q + 2], 16) / 255 for q in (0, 2, 4)]
            parts.append(dict(t="box", s=[float(w["sx"]), 1.0, float(w["sd"])], c=[x + float(w["x"]), float(w["y"]), z - float(w["d"]), 1, 0, 0, 0, 1, 0, 0, 0, 1], k=c, a=.15, sh=False))
        x += float(centre(PIECES[p][0], np.array(200.0)))
        z -= LEN
    day = chunks.DAY[zone]
    cams = [dict(p=[0, 17, 6], t=[4, 5, -60], fov=66), dict(p=[0, 46, 20], t=[10, 0, -150], fov=60), dict(p=[float(centre("B", np.array(120.))), 17, -330], t=[20, 6, -420], fov=66), dict(p=[-60, 34, -60], t=[30, 4, -140], fov=62)]
    shoot([dict(name=f"z{i}", day=day, w=1100, h=620, items=items, parts=parts, cam=c) for i, c in enumerate(cams)], TMP)
    S = Image.new("RGB", (2200, 1240))
    for i in range(4):
        S.paste(Image.open(f"{TMP}/z{i}.png").convert("RGB"), (i % 2 * 1100, i // 2 * 620))
    S.save(out)


if __name__ == "__main__":
    main(*sys.argv[1:3])
