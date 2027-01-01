"""python addgate.py: writes the portal places of hub.GATES into Data/World.luau (props, gates, solids), nothing else in the lobby changes"""
import re

import build
import hub
import world

path = build.ROOT + "/src/shared/Data/World.luau"
text = open(path).read()
f, _ = hub.hub()
gates = [r for r in hub.PLACES if r[0].startswith("Portal")]
size = hub.shapes({r[0]: world.PROPS[r[0]]() for r in gates})
boxs = [hub.corners(size[r[0]], *r[1:5]) for r in gates]
assert not any(hub.clash(boxs[i], boxs[k]) for i in range(len(boxs)) for k in range(i)), "portals touch"
text = re.sub(r'\{ "Portal\w+", [^{}]*\}, ', "", text)
rows = "".join(f'{{ "{n}", {x:g}, {f.at(x, z):g}, {z:g}, {yaw:g}, {s:g} }}, ' for n, x, z, yaw, s in gates)
at = re.search(r"\n\t\tprops = \{ ", text[text.index("\n\tHub = {"):]).end() + text.index("\n\tHub = {")
text = text[:at] + rows + text[at:]
at = re.search(r"\n\t\tgates = \{\n.*?\n\t\t\},", text, re.S)
text = text[:at.start()] + "\n\t\tgates = " + build.lua({w: dict(x=x, z=z, yaw=yaw) for w, (x, z, yaw) in hub.GATES.items()}, 2) + "," + text[at.end():]
places = hub.PLACES
hub.PLACES = [r for r in places if r[0] in hub.SOLID and not r[0].startswith("Portal")]
keep = re.search(r"\n\t\tsolids = (\{.*\}),\n", text)
old = [r for r in re.findall(r"\{ ([-\d., ]+) \}", keep[1])]
hub.PLACES = gates
new = [", ".join(f"{v:g}" for v in r) for r in hub.solids(f, size)]
tall = {r.split(", ")[5] for r in new}
old = [r for r in old if not (r.split(", ")[2] in {n.split(", ")[2] for n in new} and r.split(", ")[3] == "180" and r.split(", ")[5] in tall)]
text = text[:keep.start(1)] + "{ " + ", ".join("{ " + r + " }" for r in old + new) + " }" + text[keep.end(1):]
open(path, "w").write(text)
print(len(old), "old solids,", len(new), "portals")
