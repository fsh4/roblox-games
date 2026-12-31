"""python one.py module group: builds only that module's props into P_<group>.glb and writes their sizes into Data/World.luau"""
import importlib
import subprocess
import sys

import build
import vox
import world

meshes = []
for name in importlib.import_module(sys.argv[1]).ALL:
    _, ms, _ = world.prop(name)
    meshes += ms
    print(name, [int(sum(len(g["P"]) for g in ms))], [round(float(v), 1) for v in ms[0]["P"].max(0) - ms[0]["P"].min(0)])
vox.write_glb(f"{build.TMP}/P_{sys.argv[2]}.glb", meshes)
subprocess.run([sys.executable, "addprops.py", sys.argv[1]], check=True)
