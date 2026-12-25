"""python pack.py [filter]: opens uploaded models in a cloud session, flattens them and saves assets/models/<name>.rbxm"""
import base64
import json
import os
import sys

import cloud

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = ROOT + "/assets/models"
STATE = OUT + "/packed.json"

LUAU = """
local LIST = { %s }
local out = {}
for _, a in LIST do
	local root = game:GetService("InsertService"):LoadAsset(a[1])
	local folder = Instance.new("Folder")
	folder.Name = a[2]
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("MeshPart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, false
			d.Massless = true
			d.EnableFluidForces = false
			pcall(function() d.CollisionFidelity = Enum.CollisionFidelity.Box end)
			if a[3] then pcall(function() d.RenderFidelity = Enum.RenderFidelity.Precise end) end
			d.Parent = folder
			n += 1
		end
	end
	local bytes = game:GetService("SerializationService"):SerializeInstancesAsync({ folder })
	table.insert(out, a[2] .. "|" .. n .. "|" .. buffer.tostring(game:GetService("EncodingService"):Base64Encode(bytes)))
end
return table.concat(out, "#")
"""


def batch(items):
    rows = ", ".join('{ %d, "%s", %s }' % (i["id"], n, "true" if n[0] in "WH" or n[1:] == "_GiantWhale" or n[1:].startswith("_Titan") else "false") for n, i in items)
    task, lines = cloud.run_luau(LUAU % rows, None, 200)
    out = {}
    if task["state"] != "COMPLETE":
        print("failed", task.get("error"), lines)
        return out
    for row in task["output"]["results"][0].split("#"):
        n, k, b = row.split("|", 2)
        with open(f"{OUT}/{n}.rbxm", "wb") as f:
            f.write(base64.b64decode(b))
        out[n] = int(k)
    return out


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    ids = json.load(open(ROOT + "/assets/ids.json"))
    st = json.load(open(STATE)) if os.path.exists(STATE) else {}
    filt = sys.argv[1] if len(sys.argv) > 1 else ""
    todo = [(n, i) for n, i in sorted(ids.items()) if filt in n and (st.get(n) != i["hash"] or not os.path.exists(f"{OUT}/{n}.rbxm"))]
    print(len(todo), "to pack")
    for k in range(0, len(todo), 6):
        part = todo[k:k + 6]
        got = batch(part)
        for n, i in part:
            print(n, got.get(n), flush=True)
            if n in got:
                st[n] = i["hash"]
        json.dump(st, open(STATE, "w"), indent=1, sort_keys=True)
