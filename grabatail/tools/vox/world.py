"""Road pieces with their scenery, the hub, all props: GLB files and the layout data the game reads."""
import math
import os
import sys

import numpy as np

import chunks
import hub
import minis
import crates
import eggs
import props1
import props2
import props3
import props4
import props5
import props6
import props7
import props8
import props15
import props9
import props10
import props11
import props12
import props13
import props14
import stands
import track
import vox
from chunks import BIOMES, LEN, WIDE, centre, chunk, rise

PROPS = {**props1.ALL, **props2.ALL, **props3.ALL, **props4.ALL, **props5.ALL, **props6.ALL, **props7.ALL, **props8.ALL, **props9.ALL, **props10.ALL, **props11.ALL, **props12.ALL, **props13.ALL, **props14.ALL, **props15.ALL, **stands.ALL, **minis.ALL, **crates.ALL, **eggs.ALL}
PIECES = dict(A1=("A", 3), A2=("A", 8), B=("B", 4), C=("C", 6), D=("D", 5))
# near the road / in the fields / on the cliffs / one landmark: name -> weight, scale range
DECO = dict(
    Meadow=dict(near=dict(Flowers=2, Bush=3, Rock=2, Mushroom=1), mid=dict(Oak=8, Cherry=1, Hay=1, Rock=1, Bush=2), top=dict(Pine=4, Oak=2), mark=dict(A1=("Barn", 1.1), A2=("Windmill", 1.1), B=("Barn", 1), C=("Windmill", 1), D=("Oak", 1.5)), fence="Fence"),
    Savanna=dict(near=dict(DryGrass=6, RedRock=1, Cactus=1), mid=dict(Acacia=4, Termite=2, RedRock=2, Cactus=2, DryGrass=2), top=dict(Cactus=2, Acacia=1), mark=dict(A1=("Baobab", 1.1), A2=("Hut", 1.2), B=("Baobab", 1.2), C=("Hut", 1.3), D=("Baobab", 1))),
    Jungle=dict(near=dict(Fern=5, BigFlower=2, MossRock=1), mid=dict(JungleTree=4, Palm=4, BigFlower=1, Fern=1, MossRock=1), top=dict(JungleTree=2, Palm=3), mark=dict(A1=("Temple", 1.3), A2=("Temple", 1), B=("JungleTree", 1.3), C=("Temple", 1.4), D=("Palm", 1.4))),
    Snow=dict(near=dict(SnowRock=2, IceSpike=1), mid=dict(SnowPine=6, IceSpike=2, SnowRock=2, Snowman=1), top=dict(SnowPine=4), mark=dict(A1=("Igloo", 1.2), A2=("Snowman", 1.8), B=("Igloo", 1), C=("Snowman", 1.4), D=("IceSpike", 1.8))),
    Dino=dict(near=dict(DarkFern=4, DarkRock=1, Crystal=1), mid=dict(FernTree=5, Crystal=2, DarkRock=2, DarkFern=2, Nest=1), top=dict(FernTree=3, Crystal=1), mark=dict(A1=("Nest", 1.6), A2=("Crystal", 2.4), B=("Nest", 1.4), C=("Crystal", 2), D=("FernTree", 1.4)), ribs="Ribs"),
    City=dict(near=dict(StreetLamp=3, CityTree=2, Mailbox=1), mid=dict(TowerA=2, TowerB=2, TowerC=1, CityTree=3, Snackcart=1), top=dict(GlassTower=2, TowerC=1, CityTree=2), mark=dict(A1=("Cafe", 1.15), A2=("GlassTower", 1.1), B=("Bus", 1.1), C=("Cafe", 1.1), D=("TowerA", 1.1))),
    Reef=dict(near=dict(CoralPink=3, Shell=1, Kelp=2), mid=dict(TubeCoral=1, CoralPink=4, BrainCoral=1, Kelp=4, SeaRock=3), top=dict(Kelp=3, TubeCoral=1, SeaRock=1), mark=dict(A1=("Shipwreck", 1.1), A2=("SeaRuin", 1.3), B=("Shipwreck", 1), C=("SeaRuin", 1.2), D=("TubeCoral", 1.8))),
    Toy=dict(near=dict(Marbles=1, CrayonRed=1, ToyBlock=2), mid=dict(ToyBlocks=2, StackRings=1, Dice=3, Pencil=3, CrayonRed=1), top=dict(Pencil=2, ToyBlocks=1, StackRings=1), mark=dict(A1=("ToyCastle", 1.15), A2=("ToyDuck", 1.3), B=("ToyCastle", 1), C=("ToyDuck", 1.5), D=("StackRings", 1.4))),
    Myth=dict(near=dict(StoneLantern=3, Urn=1, LionStatue=1), mid=dict(MapleRed=6, MapleGold=1, MythPillar=2, Torii=1, StoneLantern=1), top=dict(MapleRed=4, MythPillar=1), mark=dict(A1=("Shrine", 1.1), A2=("Torii", 1.5), B=("Shrine", 1), C=("LionStatue", 1.9), D=("Torii", 1.2))),
    Rift=dict(near=dict(RiftFern=3, RiftGold=2, RiftRock=2, RiftShroom=1), mid=dict(RiftTeal=4, RiftViolet=4, RiftShroom=3, RiftRock=2, RiftGeode=1), top=dict(RiftSpire=4, RiftViolet=1), mark=dict(A1=("RiftArch", 1.1), A2=("RiftHeart", 1.1), B=("RiftGeode", 1.7), C=("RiftHeart", 1), D=("RiftArch", 1))),
    Story=dict(near=dict(StoryCurl=5, StoryRubber=1, StoryBoat=1), mid=dict(StoryQuill=4, StoryQuill2=3, StoryPinwheel=3, StoryPinwheel2=2, StoryPencils=3, StoryBooks=2, StoryInk=1), top=dict(StoryQuill=2, StoryPinwheel2=1, StoryMoon=2, StoryCloud=1), mark=dict(A1=("StoryCastle", 1.05), A2=("StoryLamp", 1), B=("StoryBooks", 1.8), C=("StoryCastle", .95), D=("StoryInk", 1.6))),
    Moon=dict(near=dict(MoonRock=3, MoonCrystal=1), mid=dict(MoonRock=4, MoonCrystal=4, Flag=1), top=dict(MoonCrystal=1, MoonRock=1), mark=dict(A1=("Rocket", 1.2), A2=("Ufo", 1.3), B=("Rocket", 1), C=("Ufo", 1), D=("Rocket", .9))),
)
BIG = dict(StoryCastle=27, StoryLamp=18, StoryPencils=8, StoryQuill=9, StoryQuill2=9, StoryPinwheel=8, StoryPinwheel2=8, StoryBooks=11, StoryInk=9, StoryBoat=9, StoryRubber=7, StoryCurl=4, StoryMoon=6, StoryCloud=6, RiftArch=20, RiftHeart=12, RiftGeode=9, RiftSpire=9, RiftTeal=6, RiftViolet=6, RiftShroom=7, RiftRock=5, RiftGold=4, RiftFern=5, TowerA=15, TowerB=15, TowerC=15, GlassTower=13, Cafe=19, Bus=17, CityTree=6, Snackcart=8, Shipwreck=21, SeaRuin=14, TubeCoral=6, SeaRock=9, BrainCoral=7, Kelp=4, ToyBlocks=13, StackRings=9, Dice=9, Pencil=6, ToyCastle=22, ToyDuck=14, ToyBlock=7, Shrine=23, Torii=16, MapleRed=9, MapleGold=9, MythPillar=6, LionStatue=8, Barn=20, Windmill=15, Baobab=16, JungleTree=13, Temple=14, Igloo=14, Rocket=9, Ufo=12, Oak=9, Cherry=9, Autumn=9, Acacia=13, Palm=10, FernTree=11, Pine=8, SnowPine=8, Ribs=20, Nest=8, Crystal=7, MoonCrystal=7, IceSpike=7, Hut=9)


def pick(r, w):
    ks = list(w)
    p = np.array([w[k] for k in ks], float)
    return ks[r.choice(len(ks), p=p / p.sum())]


def lay(biome, piece, f, water):
    kind, seed = PIECES[piece]
    d = DECO[biome]
    r = np.random.RandomState(seed * 31 + sum(map(ord, biome)))
    out = []
    taken = []

    def ok(x, z, rad):
        return all((x - a) ** 2 + (z - b) ** 2 > (rad + c) ** 2 for a, b, c in taken)

    def put(n, x, z, yaw, sc, rad=None):
        y = min(f.at(x, z), f.at(x + 1.5, z), f.at(x - 1.5, z), f.at(x, z + 1.5), f.at(x, z - 1.5))
        out.append((n, round(float(x), 1), int(y), round(float(z), 1), int(yaw), round(float(sc), 2)))
        taken.append((x, z, (rad if rad is not None else BIG.get(n, 4) * sc) * .95))

    def spot(lo, hi, rad, hmin=-1, hmax=12, side=None, tries=40):
        for _ in range(tries):
            dd = r.uniform(8, LEN - 8)
            s = side or (1 if r.rand() < .5 else -1)
            a = r.uniform(lo, hi)
            x = float(centre(kind, np.array(dd))) + s * (a + WIDE)
            z = -dd
            if a - rad * .8 < 23.5:
                continue
            h = f.at(x, z)
            if hmin <= h <= hmax and h >= 0 and ok(x, z, rad * .95) and abs(f.at(x + 3, z) - h) < 6 and abs(f.at(x - 3, z) - h) < 6:
                return x, z
        return None
    n, sc = d["mark"][piece]
    p = spot(24 + BIG.get(n, 6) * sc, 62, BIG.get(n, 6) * sc, -1, 11, tries=300)
    if p:
        s = np.sign(p[0] - float(centre(kind, np.array(-p[1]))))
        put(n, p[0], p[1], s * (115 + r.uniform(-20, 20)), sc)
        if n == "Ufo":
            out[-1] = out[-1][:2] + (out[-1][2] + 6,) + out[-1][3:]
    if d.get("ribs") and piece in ("A1", "D"):
        q = 40 if piece == "A1" else 24
        out.append((d["ribs"], round(float(centre(kind, np.array(float(q)))), 1), int(rise(kind, np.array(float(q)))), -q, 0, 2.7))
    if d.get("fence") and piece in ("A1", "A2", "B", "C"):
        for s in (1, -1):
            a = r.randint(8, 60)
            for i in range(r.randint(4, 8)):
                dd = a + i * 11.4 + 5.7
                if dd < LEN - 8:
                    x0, x1 = float(centre(kind, np.array(dd - 5.7))), float(centre(kind, np.array(dd + 5.7)))
                    yaw = 90 + math.degrees(math.atan2(-(x1 - x0), 11.4)) * 1
                    out.append(("Fence", round((x0 + x1) / 2 + s * (23.6 + WIDE), 1), 0, round(-dd, 1), int(round(yaw)), .95))
    for zone, count, lo, hi, hm, hx in (("mid", 13, 32, 62, -1, 11), ("near", 11, 26, 40, -1, 6), ("top", 6, 62, 84, 13, 60)):
        for _ in range(count):
            n = pick(r, d[zone])
            sc = r.uniform(.8, 1.2)
            rad = BIG.get(n, 4) * sc * (.8 if zone != "near" else 1)
            p = spot(lo, hi, rad, hm, hx)
            if p:
                put(n, p[0], p[1], r.randint(0, 360), sc)
    if kind == "D":
        out.append(("RoadBridge" + biome, 0, 0.1, -100, 0, 1))
    return out


def piece(args):
    b, p = args
    kind, seed = PIECES[p]
    f, m, w = chunk(b, kind, seed)
    m["name"] = f"{b}_{p}"
    return b, p, m, lay(b, p, f, w), w


def prop(n):
    m = PROPS[n]()
    ms = m.mesh()
    rig = m.rig(ms)
    for g in ms:
        g["name"] = n if g["name"] == "Mesh" else f"{n}_{g['name']}"
        g.pop("part", None)
    return n, ms, rig


GROUPS = 5


def build(pool, tmp, write_rigs):
    jobs = [(b, p) for b in BIOMES for p in PIECES]
    data = dict(Pieces={}, Props={}, Hub={})
    by = {}
    for b, p, m, l, w in pool.map(piece, jobs):
        by.setdefault(b, []).append(m)
        d = dict(kind=PIECES[p][0], size=[round(float(v), 2) for v in (m["P"].max(0) - m["P"].min(0))], centre=[round(float(v), 2) for v in (m["P"].max(0) + m["P"].min(0)) / 2], props=[list(x) for x in l])
        if w:
            d["water"] = dict(at=[float(w["x"]), float(w["y"]), -float(w["d"])], size=[float(w["sx"]), 1.0, float(w["sd"])])
        data["Pieces"].setdefault(b, {})[p] = d
    for b, ms in by.items():
        vox.write_glb(f"{tmp}/W_{b}.glb", ms)
    groups = [[] for _ in range(GROUPS + 15)]
    size = [0] * GROUPS
    late = {n: GROUPS + 2 + i % 2 for i, n in enumerate(props6.ALL)}
    for n, ms, rig in pool.map(prop, list(PROPS)):
        k = GROUPS + 14 if n in props15.ALL else GROUPS + 13 if n in props14.ALL else GROUPS + 12 if n in props13.ALL else GROUPS + 11 if n in props12.ALL else GROUPS + 10 if n in props11.ALL else GROUPS + 9 if n in props10.ALL else GROUPS + 8 if n in props9.ALL else GROUPS + 7 if n in props8.ALL else GROUPS + 6 if n in props7.ALL else GROUPS + 4 if n in crates.ALL else GROUPS + 5 if n in eggs.ALL else late[n] if n in late else GROUPS if n in props5.ALL else GROUPS + 1 if n in minis.ALL else int(np.argmin(size))
        if k < GROUPS:
            size[k] += sum(len(g["P"]) for g in ms)
        groups[k] += ms
        for q, v in rig["parts"].items():
            data["Props"][n if q == "Mesh" else f"{n}_{q}"] = dict(size=v["size"], centre=v["centre"], pivot=v["pivot"])
    for k, g in enumerate(groups):
        vox.write_glb(f"{tmp}/P_{k + 1}.glb", g)
    track.write(*track.build(), tmp)
    f, sides = hub.hub()
    ms = hub.split(f, sides)
    vox.write_glb(f"{tmp}/H_Hub.glb", ms)
    data["Hub"]["parts"] = {m["name"]: dict(size=[round(float(v), 2) for v in (m["P"].max(0) - m["P"].min(0))], centre=[round(float(v), 2) for v in (m["P"].max(0) + m["P"].min(0)) / 2]) for m in ms}
    size = hub.shapes({n: PROPS[n]() for n in {r[0] for r in hub.PLACES} | {f"Pen{len(hub.DEEP)}"}})
    clash = hub.audit(f, size)
    if clash:
        raise SystemExit(f"props inside each other: {clash}")
    data["Hub"]["props"] = [list(r) for r in hub.layout(f)]
    data["Hub"]["gates"] = {w: dict(x=x, z=z, yaw=yaw) for w, (x, z, yaw) in hub.GATES.items()}
    data["Hub"]["pens"] = [dict(x=x, z=z, yaw=yaw) for x, z, yaw in hub.PENS]
    data["Hub"]["yard"] = dict(house=[[b["hw"] * .5, b["d"] * .5 + 1.5, b["h"] * .5] for b in props4.BARNS], wide=hub.WIDE, gap=hub.GAP, floor=hub.FLOOR, deep=list(hub.DEEP), board=dict(hub.BOARD))
    data["Hub"]["spots"] = {n: dict(x=x, z=z, w=w, d=d) for n, (x, z, w, d) in hub.SPOTS.items()}
    data["Hub"]["fall"] = dict(x=hub.FALL[0], w=hub.FALL[1] * 2, z=hub.BACK, y=hub.HILL)
    data["Hub"]["strips"] = [list(r) for r in hub.FALLS]
    data["Hub"]["creek"] = dict(z=sum(hub.CREEK) / 2, w=hub.SIDE, d=hub.CREEK[1] - hub.CREEK[0])
    data["Hub"]["line"] = hub.LINE
    data["Hub"]["basin"] = dict(x=hub.BASIN[0], z=hub.BASIN[1], w=hub.BASIN[2] * 2, d=hub.BASIN[3] * 2)
    data["Hub"]["boxes"] = [list(b) for b in hub.boxes(f)]
    data["Hub"]["solids"] = hub.solids(f, size)
    data["Hub"]["craters"] = hub.craters(f, size)
    write_rigs("World", data)
    return data


if __name__ == "__main__":
    import time
    from multiprocessing import Pool
    from build import TMP, write_rigs
    from sheet import cf, shoot
    t = time.time()
    with Pool(4) as p:
        data = build(p, TMP, write_rigs)
    print("built", round(time.time() - t, 1), [os.path.getsize(f"{TMP}/{x}") // 1024 for x in sorted(os.listdir(TMP)) if x[:2] in ("P_", "W_", "H_") and x[2:-4] in ("1", "2", "3", "4", "Hub", *BIOMES)], "boxes", len(data["Hub"]["boxes"]))
    where = {}
    for k in range(GROUPS):
        import json
        import struct
        b = open(f"{TMP}/P_{k + 1}.glb", "rb").read()
        n = struct.unpack("<I", b[12:16])[0]
        for q in json.loads(b[20:20 + n])["nodes"]:
            where[q["name"]] = f"{TMP}/P_{k + 1}.glb"
    scenes = []
    seq = ("A1", "B", "D", "C", "A2")
    want = sys.argv[2:] or list(BIOMES)
    for b in want:
        x = z = 0
        items, parts = [], []
        for p in seq:
            d = data["Pieces"][b][p]
            items.append(dict(glb=f"{TMP}/W_{b}.glb", node=f"{b}_{p}", cf=cf(x, 0, z)))
            for n, px, py, pz, yaw, sc in d["props"]:
                for q in (n, n + "_Sails"):
                    if q in where:
                        pv = data["Props"][q]["pivot"]
                        items.append(dict(glb=where[q], node=q, cf=cf(x + px, py, z + pz, math.radians(yaw)), scale=sc))
            if d.get("water"):
                w = d["water"]
                c = [int(BIOMES[b]["water"][q:q + 2], 16) / 255 for q in (0, 2, 4)]
                parts.append(dict(t="box", s=w["size"], c=[x + w["at"][0], w["at"][1], z + w["at"][2], 1, 0, 0, 0, 1, 0, 0, 0, 1], k=c, a=.25, sh=False))
            x += float(centre(PIECES[p][0], np.array(200.0)))
            z -= LEN
        scenes.append(dict(name="w_" + b, day=chunks.DAY[b], w=1100, h=620, items=items, parts=parts, cam=dict(p=[0, 17, 6], t=[4, 5, -60], fov=66)))
    shoot(scenes, os.path.dirname(TMP))
    from PIL import Image
    S = Image.new("RGB", (2200, 620 * ((len(scenes) + 1) // 2)))
    for i, s in enumerate(scenes):
        S.paste(Image.open(f"{os.path.dirname(TMP)}/{s['name']}.png").convert("RGB"), (i % 2 * 1100, i // 2 * 620))
    S.save(sys.argv[1])
    print(round(time.time() - t, 1))
