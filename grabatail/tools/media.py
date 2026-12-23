"""python media.py [images] [sounds]: uploads changed files of assets/images and assets/sounds and writes src/client/Assets.luau"""
import hashlib
import json
import os
import re
import sys

import cloud

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STATE = ROOT + "/assets/media.json"
CREATOR = "273225384"
KINDS = {"images": ("Image", {".png": "image/png"}), "sounds": ("Audio", {".ogg": "audio/ogg", ".mp3": "audio/mpeg"})}


def table(state, kind):
    rows = [f'\t\t{n} = "rbxassetid://{v["id"]}",' for n, v in sorted(state.get(kind, {}).items())]
    return "{\n" + "\n".join(rows) + "\n\t} :: { [string]: string }"


def main(kinds):
    state = json.load(open(STATE)) if os.path.exists(STATE) else {}
    for kind in KINDS:
        there = {os.path.splitext(f)[0] for f in os.listdir(f"{ROOT}/assets/{kind}")}
        state[kind] = {n: v for n, v in state.get(kind, {}).items() if n in there}
    for kind in kinds:
        asset_type, mimes = KINDS[kind]
        done = state.setdefault(kind, {})
        for f in sorted(os.listdir(f"{ROOT}/assets/{kind}")):
            name, ext = os.path.splitext(f)
            if ext not in mimes:
                continue
            path = f"{ROOT}/assets/{kind}/{f}"
            h = hashlib.sha1(open(path, "rb").read()).hexdigest()[:16]
            if done.get(name, {}).get("hash") == h:
                continue
            status, body = cloud.upload_asset(path, "GAT " + name, CREATOR, asset_type, mimes[ext])
            got = (body.get("response") or {}) if isinstance(body, dict) else {}
            if not got.get("assetId"):
                print("FAILED", name, status, str(body)[:300], flush=True)
                continue
            done[name] = {"hash": h, "id": int(got["assetId"])}
            mod = got.get("moderationResult", {}).get("moderationState")
            print(name, got["assetId"], mod, flush=True)
            json.dump(state, open(STATE, "w"), indent=1, sort_keys=True)
    with open(ROOT + "/src/client/Assets.luau", "w") as f:
        f.write("--!strict\nreturn {\n\tImages = " + table(state, "images") + ",\n\tSounds = " + table(state, "sounds") + ",\n}\n")
    early = {n: v for n, v in state["images"].items() if n.startswith("Cover") or n in ("Logo", "Puff", "Gloss", "Gloss2")}
    with open(ROOT + "/src/first/Pictures.luau", "w") as f:
        f.write("--!strict\nreturn {\n" + "".join(f'\t{n} = "rbxassetid://{v["id"]}",\n' for n, v in sorted(early.items())) + "}\n")


if __name__ == "__main__":
    main(sys.argv[1:] or ["images", "sounds"])
