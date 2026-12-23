"""python takes.py [names]: public-domain animal takes from cc0/ and the grab, swing, leap and boost effects, written to assets/sounds"""
import os
import subprocess
import sys

import numpy as np

import finish
import synth
from synth import SR, band, chime, env, fade, moving, noise, pluck, sweep, t_, thump

HERE = os.path.dirname(os.path.abspath(__file__))


def take(name, a=0.0, b=None, rate=1.0, lo=90, hi=8000):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{HERE}/cc0/{name}.ogg", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, "f4").astype(float)
    x = x[int(a * SR):None if b is None else int(b * SR)]
    if rate != 1:
        x = np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x)
    return fade(band(x, lo, hi, .4), .003, min(.09, len(x) / SR * .25))


def level(x, rms=.2):
    """brings the loudest quarter second to one level and rounds off what sticks out"""
    e = finish.loud(x, .2).max()
    return np.tanh(x * rms / (e + 1e-9) * 1.1) / 1.1


def lay(d, *parts):
    y = np.zeros(int(d * SR))
    for x, at, k in parts:
        synth.add(y, x, at, k)
    return y


def seam(x, d):
    n = int(d * SR)
    k = np.linspace(0, 1, n)
    y = x[:-n].copy()
    y[:n] = x[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k)
    return y


def unit(x):
    return x / (np.abs(x).max() + 1e-9)


def snore():
    a = unit(take("snore_02", .02, .78, .82, 70, 2600))
    b = unit(moving(.85, 1500, 620, .75, .3))
    c = unit(sweep(560, 330, .7, .7) * env(.7, .16, 1.2))
    return lay(2.7, (a, .05, 1), (b, 1.25, .2), (c, 1.32, .07))


def made():
    tick = lay(.05, (sweep(2300, 1700, .03) * np.exp(-t_(.03) * 150), 0, 1), (band(noise(.02), 2500, 9000) * np.exp(-t_(.02) * 260), 0, .16))
    swing = lay(.34, (unit(take("swish_7", rate=.62, lo=120)), .05, .8), (unit(moving(.32, 260, 950, .6, .5)), 0, .7))
    latch = lay(.34, (unit(band(noise(.05), 700, 6500) * np.exp(-t_(.05) * 95)), 0, .75), (unit(pluck(45, .3, .985, .7)), .004, .55), (thump(210, 70, .16), 0, .95))
    leap = lay(.62, (unit(moving(.55, 320, 2900, .55, .42)), 0, 1), (unit(take("swish_7", rate=.8)), .06, .6), (sweep(240, 620, .3, .8) * env(.3, .05, 1.6), .02, .2))
    note = lay(.6, (chime(synth.hz(72), .6), 0, 1), (chime(synth.hz(84), .4), 0, .28), (band(noise(.02), 1800, 7000) * np.exp(-t_(.02) * 240), 0, .1))
    jet = unit(moving(1.25, 420, 3600, .5, .16))
    boost = lay(1.3, (thump(170, 38, .5), 0, 1), (jet, .02, .85), (unit(band(noise(.09), 300, 5000) * np.exp(-t_(.09) * 45)), 0, .5), (sweep(180, 760, .55, .6) * env(.55, .08, 1.4), .02, .22))
    wind = seam(take("wind_whoosh_loop", .02, 5.9, 1.0, 180, 4200), .6)
    return dict(Hover=(tick, .1), Swing=(swing, .17), Latch=(latch, .2), Swoosh=(leap, .2), Chain=(note, .2), Boost=(boost, .24), Wind=(wind, .15), Snore=(snore(), .17))


def voices():
    return dict(
        Bray=take("donkey_bray", .17, 1.34, 1.12),
        Hoots=take("gorilla_grunt", 0, 1.6, .9, 120),
        Raptor=take("small_dino_raspy_calls", .02, .95, 1.05, 250),
        Rex=take("t-rex_calls", .27, 1.5, .92, 60, 6000),
        Kitty=take("kitten_mew", .03, .92, 1.12),
        Coo=take("cute_05", 0, .45, 1.1),
        Yak=take("yak", .02, .54, .8, 80, 5000),
    )


if __name__ == "__main__":
    only = sys.argv[1:]
    every = made() | {k: (x, .2) for k, x in voices().items()}
    for name, (x, rms) in every.items():
        if only and name not in only:
            continue
        y = level(x, rms)
        print(name, round(synth.save(name, y, min(.92, float(np.abs(y).max())), "112k"), 2), end="  ")
    print()
