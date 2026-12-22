"""python finish.py <folder with raw wav>: trims, levels and encodes recorded effects into assets/sounds"""
import os
import sys
import wave

import numpy as np

import synth

LOOPS = {"Gallop", "Slide"}
LONGEST = dict(Squeak=.42, Moo=1.4, Neigh=1.4, Trumpet=1.2, Roar=1.2)

PITCH = dict(Oink=1.55, Roar=1.45, Grunt=1.5, Trumpet=1.4, Growl=1.35, Squeak=.8, Neigh=1.1)
LOW = dict(Slide=420, Growl=140, Roar=160)
TOP = dict(Slide=2600, Squeak=4200, Trumpet=3000, Roar=3000, Screech=5200)


def read(p):
    with wave.open(p, "rb") as w:
        k, sr, n, ch = w.getsampwidth(), w.getframerate(), w.getnframes(), w.getnchannels()
        raw = np.frombuffer(w.readframes(n), np.uint8).reshape(-1, k)
    v = np.zeros(len(raw), np.int64)
    for i in range(k):
        v |= raw[:, i].astype(np.int64) << (8 * i)
    v = np.where(v >= 1 << (8 * k - 1), v - (1 << (8 * k)), v)
    x = v.reshape(-1, ch).mean(1) / (1 << (8 * k - 1))
    if sr != synth.SR:
        x = np.interp(np.arange(0, len(x) / sr, 1 / synth.SR), np.arange(len(x)) / sr, x)
    return x


def loud(x, win=.05):
    n = int(win * synth.SR)
    return np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same"))


def finish(name, x):
    rate = PITCH.get(name, 1)
    if rate != 1:
        x = np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x)
    x = synth.band(x, LOW.get(name, 70), TOP.get(name, 7500), .4)
    e = loud(x, .02)
    if name in LOOPS:
        n = int(.18 * synth.SR)
        k = np.linspace(0, 1, n)
        body = x[:-n].copy()
        body[:n] = x[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k)
        x = body
        if name == "Slide":
            slow = loud(np.concatenate([x, x, x]), .3)[len(x):2 * len(x)]
            x = x / slow * slow.mean()
    else:
        on = np.nonzero(e > e.max() * .05)[0]
        a, b = max(0, on[0] - int(.004 * synth.SR)), min(len(x), on[-1] + int(.03 * synth.SR))
        b = min(b, a + int(LONGEST.get(name, 1.0) * synth.SR))
        x = synth.fade(x[a:b], .002, min(.12, (b - a) / synth.SR * .3))
    lift = min(.16 / np.percentile(loud(x), 90), .8 / np.abs(x).max())
    return x * lift


if __name__ == "__main__":
    src = sys.argv[1]
    for f in sorted(os.listdir(src)):
        name, ext = os.path.splitext(f)
        if ext != ".wav" or name.startswith("_"):
            continue
        x = finish(name, read(f"{src}/{f}"))
        synth.save(name, np.stack([x], 1)[:, 0] if name not in LOOPS else np.stack([x, x], 1), float(np.abs(x).max()))
        print(name, "len %.2f peak %.2f rms %.3f" % (len(x) / synth.SR, np.abs(x).max(), np.sqrt((x ** 2).mean())))
