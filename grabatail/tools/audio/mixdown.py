"""python mixdown.py <folder with the licensed files by id>: mix build/ear.json (tools/sim/ear.luau) with the real files and print how loud each layer is"""
import collections
import json
import os
import re
import subprocess
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
R = 24000
ear = json.load(open(ROOT + "/build/ear.json"))
store = {}
cuts = {m[0]: (float(m[1]), float(m[2])) for m in re.findall(r"Id = (\d+), Loud = [-\d.]+, From = ([\d.]+), Till = ([\d.]+)", open(ROOT + "/src/client/Recordings.luau").read())}


def load(name, uri):
    key = uri if uri.startswith("rbxassetid://") else name
    if key not in store:
        path = f"{sys.argv[1]}/{uri[13:]}" if uri.startswith("rbxassetid://") else f"{ROOT}/assets/sounds/{name}.ogg"
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True).stdout
        store[key] = np.frombuffer(raw, "f4").copy()
        if uri[13:] in cuts:
            a, b = cuts[uri[13:]]
            store[key] = store[key][int(a * R):int(b * R)]
    return store[key]


def speed(a, k):
    return a if abs(k - 1) < 1e-3 else np.interp(np.arange(0, len(a) - 1, k), np.arange(len(a)), a).astype("f4")


end = max([r["t"] for r in ear["loops"]]) + 1
bus = {k: np.zeros(int(end * R) + R * 5, "f4") for k in ("music", "loops", "effects", "voices")}
calls = set(l.strip() for l in open(ROOT + "/src/client/Voices.luau").read().replace('"', " ").split() if l.strip().isalnum())
tally = collections.Counter()
for r in ear["plays"]:
    if r["loop"] or r["t"] < 0 or (r["to"] == 0 and r["id"].startswith("rbxassetid://")):
        continue
    a = load(r["name"], r["id"])
    if r["to"] > 0:
        a = a[int(r["from"] * R):int(r["to"] * R)]
    a = speed(a, r["speed"]) * r["volume"] * (0.45 if r["far"] else 1)
    i = int(r["t"] * R)
    layer = "voices" if r["name"] in calls else "effects"
    a = a[:len(bus[layer]) - i]
    bus[layer][i:i + len(a)] += a
    tally[r["name"]] += 1
rows = collections.defaultdict(list)
for r in ear["loops"]:
    rows[r["name"]].append(r)
for name, list_ in rows.items():
    a = load(name, list_[0]["id"])
    t = np.array([r["t"] for r in list_])
    v = np.array([r["volume"] for r in list_])
    if v.max() < 0.004 or not len(a):
        continue
    x = np.arange(int(end * R))
    env = np.interp(x / R, t, v)
    song = name[-1].isdigit()
    if song:
        first = int(t[np.argmax(v > 0.004)] * R)
        bus["music"][first:len(x)] += (np.resize(a, len(x) - first) * env[first:]).astype("f4")
    else:
        bus["loops"][:len(x)] += np.resize(a, len(x)) * env


def db(a):
    return 10 * np.log10(np.mean(a ** 2) + 1e-9)


def squeeze(a, key, threshold, ratio, attack, release):
    hop = R // 1000
    level = np.abs(key[:len(key) // hop * hop].reshape(-1, hop)).max(1)
    e, out = 0.0, np.empty(len(level))
    up, down = np.exp(-1 / (attack * 1000)), np.exp(-1 / (release * 1000))
    for i, v in enumerate(level):
        e = v + (e - v) * (up if v > e else down)
        out[i] = e
    over = np.maximum(0, 20 * np.log10(out + 1e-9) - threshold)
    gain = 10 ** (-over * (1 - 1 / ratio) / 20)
    return a * np.interp(np.arange(len(a)) / hop, np.arange(len(gain)), gain).astype("f4")


held = [(r["t"], r["name"]) for r in ear["plays"] if r["name"] in calls and not r["far"] and r["t"] >= 0]
raw = sum(bus.values())
print(f"peak before the compressors {20 * np.log10(np.abs(raw).max()):.1f}")
bus["effects"] = squeeze(bus["effects"], bus["voices"], -30, 3, 0.01, 0.25)
hits = bus["effects"] + bus["voices"]
loud = bus["loops"] + hits
bus = {k: squeeze(v, loud, -14, 8, 0.004, 0.12) if k != "music" else squeeze(v, hits, -21, 2, 0.03, 0.4) for k, v in bus.items()}
def phone(a):
    f = np.fft.rfft(a * np.hanning(len(a)))
    f[:int(220 * len(a) / R)] = 0
    return 10 * np.log10(np.mean(np.fft.irfft(f) ** 2) + 1e-9)


over = [(t, n, phone(bus["voices"][int(t * R):int((t + 0.7) * R)]) - phone((sum(bus.values()) - bus["voices"])[int(t * R):int((t + 0.7) * R)])) for t, n in held]
print("held voice over the rest on a phone speaker:", " ".join(f"{t:.0f}s {n} {v:+.0f}" for t, n, v in over[:40]), "median", round(float(np.median([v for *_, v in over])), 1))
print("marks:", " ".join(f"{m['t']:.0f}s {m['name']}" for m in ear["marks"])[:600])
print("sec   " + " ".join(f"{k:>8}" for k in bus) + "     all    peak")
total = sum(bus.values())
for s in range(0, int(end), 3):
    w = slice(s * R, (s + 3) * R)
    print(f"{s:4}  " + " ".join(f"{db(b[w]):8.1f}" for b in bus.values()) + f" {db(total[w]):8.1f} {20 * np.log10(np.abs(total[w]).max() + 1e-9):7.1f}")
print("plays:", dict(tally.most_common(60)))
if len(sys.argv) > 2:
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", sys.argv[2]], input=np.clip(total, -1, 1).tobytes())
