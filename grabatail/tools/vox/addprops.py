"""python addprops.py module: writes the sizes of that module's props into Data/World.luau without touching the rest"""
import importlib
import re
import sys

import build
import world

path = build.ROOT + "/src/shared/Data/World.luau"
text = open(path).read()
head = re.search(r"\n\tProps = \{\n", text).end()
for n in importlib.import_module(sys.argv[1]).ALL:
    _, _, rig = world.prop(n)
    for q, v in rig["parts"].items():
        key = n if q == "Mesh" else f"{n}_{q}"
        text = re.sub(r"\n\t\t" + key + r" = \{.*?\n\t\t\},", "", text, flags=re.S)
        row = "".join(f"\t\t\t{k} = {build.lua(v[k])},\n" for k in ("size", "centre", "pivot"))
        text = text[:head] + f"\t\t{key} = {{\n{row}\t\t}},\n" + text[head:]
open(path, "w").write(text)
