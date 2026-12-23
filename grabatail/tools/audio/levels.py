"""python levels.py: measures every effect (loudest 400 ms, LUFS) and writes src/client/Loudness.luau"""
import os
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def loudest(p):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-i", p, "-af", "apad=pad_dur=0.5,ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    return max(float(x) for x in re.findall(r" M:\s*(-?[\d.]+)", r))


if __name__ == "__main__":
    names = sorted(f[:-4] for f in os.listdir(ROOT + "/assets/sounds") if f.endswith(".ogg"))
    with ThreadPoolExecutor(4) as ex:
        got = list(ex.map(lambda n: loudest(f"{ROOT}/assets/sounds/{n}.ogg"), names))
    with open(ROOT + "/src/client/Loudness.luau", "w") as f:
        f.write("--!strict\nreturn {\n" + "".join(f"\t{n} = {v:.1f},\n" for n, v in zip(names, got)) + "} :: { [string]: number }\n")
    print(dict(zip(names, got)))
