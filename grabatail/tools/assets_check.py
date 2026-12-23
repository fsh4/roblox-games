"""python assets_check.py [fix]: finds every restricted asset the game uses (403; open ones answer 401) and lets the game use them.
A grant does not change the answer, so run it with fix before every publish."""
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor

import cloud

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
where = {}
for row in subprocess.run(["lune", "run", "tools/assets_check.luau"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.splitlines():
    i, kind, f = row.split()
    where.setdefault(int(i), kind + " " + f)
for base, _, files in os.walk(ROOT + "/src"):
    for f in files:
        if f.endswith(".luau"):
            for i in re.findall(r"rbxassetid://(\d+)", open(f"{base}/{f}").read()):
                where.setdefault(int(i), f)


def look(i):
    try:
        with urllib.request.urlopen(f"https://assetdelivery.roblox.com/v2/assetId/{i}", timeout=30) as got:
            errors = json.load(got).get("errors")
        return i, errors[0]["code"] if errors else 200
    except urllib.error.HTTPError as err:
        return i, err.code
    except OSError as err:
        return i, str(err)[:60]


with ThreadPoolExecutor(40) as ex:
    seen = dict(ex.map(look, where))
count = {}
for i, code in seen.items():
    count[code] = count.get(code, 0) + 1
print(len(where), "assets, answers", count)
closed = [i for i, code in seen.items() if code == 403]
kinds = {}
for i in closed:
    kinds.setdefault(where[i], []).append(i)
for name, ids in sorted(kinds.items()):
    print("restricted", name, len(ids), ids[:3])
if closed and "fix" in sys.argv:
    print("left", cloud.grant(closed))
