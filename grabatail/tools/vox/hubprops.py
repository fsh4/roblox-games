"""python hubprops.py: writes the props and solids of hub.PLACES into Data/World.luau, ground and pens stay as they are"""
import re

import build
import hub
import world

path = build.ROOT + "/src/shared/Data/World.luau"
text = open(path).read()
head = text.index("\n\tHub = {")
f, _ = hub.hub()
size = hub.shapes({n: world.PROPS[n]() for n in {r[0] for r in hub.PLACES} | {f"Pen{len(hub.DEEP)}"}})
bad = hub.audit(f, size)
assert not bad, bad


def line(rows):
    return "{ " + ", ".join("{ " + ", ".join(f'"{v}"' if isinstance(v, str) else f"{round(float(v), 2):g}" for v in r) + " }" for r in rows) + " }"


for key, rows in (("props", hub.layout(f)), ("solids", hub.solids(f, size))):
    found = re.compile(rf"\n\t\t{key} = (\{{.*\}}),\n").search(text, head)
    old = set(re.findall(r"\{ ([^{}]*) \}", found[1]))
    fresh = line(rows)
    new = set(re.findall(r"\{ ([^{}]*) \}", fresh))
    print(key, len(old), "->", len(new), "added", len(new - old), sorted(new - old)[:6], "gone", sorted(old - new)[:60])
    text = text[:found.start(1)] + fresh + text[found.end(1):]
open(path, "w").write(text)
