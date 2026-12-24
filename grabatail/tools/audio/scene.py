"""python scene.py: the four sounds of the big catch scenes, written to assets/sounds"""
import numpy as np

import synth
from synth import SR, band, chime, env, hz, moving, noise, room, sweep, t_, thump
from takes import lay, level, unit


def deep():
    a = unit(sweep(150, 46, 1.5, .6) * env(1.5, .05, 1.2))
    b = unit(moving(1.5, 1500, 170, .6, .2))
    bubbles = [(unit(sweep(f, f * 1.7, .09) * env(.09, .01, 1.5)), .35 + i * .13, .12) for i, f in enumerate((420, 610, 500, 760, 560, 880))]
    return lay(1.7, (a, 0, .8), (b, 0, .55), *bubbles)


def rise():
    air = unit(moving(1.3, 300, 4200, .6, .85))
    steps = [(chime(hz(n), .7), i * .115, .26 + i * .03) for i, n in enumerate((55, 59, 62, 67, 71, 74, 79, 83, 86, 91))]
    return room(lay(1.9, (air, 0, .5), *steps), .5, .2)


def breach():
    t = t_(2.4)
    body = unit(band(noise(2.4), 220, 5200) * np.minimum(t / .03, 1) * (np.exp(-t * 2.6) + .16 * np.exp(-t * .9)))
    fizz = unit(band(noise(2.4), 3200, 9000) * np.minimum(t / .2, 1) * np.exp(-t * 1.9))
    drops = [(unit(sweep(f, f * 1.5, .06) * env(.06, .006, 1.6)), .8 + i * .14, .1) for i, f in enumerate((900, 1250, 760, 1420, 1050, 840, 1300))]
    return lay(2.5, (thump(130, 40, .6), 0, 1), (body, 0, .85), (fizz, .05, .3), *drops)


def stars():
    y = np.zeros(int(3.4 * SR))
    t = t_(3.2)
    swell = np.minimum(t / .12, 1) * np.exp(-t * 1.05)
    for n in (43, 55, 62, 67, 71, 74):
        for off in (-.06, .05):
            f = hz(n + off)
            tone = sum(np.sin(2 * np.pi * f * k * t + k) / k ** 1.7 for k in range(1, 7))
            synth.add(y, tone * swell, 0, .15)
    for i, n in enumerate((79, 83, 86, 91, 95, 91, 98)):
        synth.add(y, chime(hz(n), 1.3), .04 + i * .1, .3)
    return room(y, .7, .25)


if __name__ == "__main__":
    for name, make, rms in (("Deep", deep, .2), ("Rise", rise, .17), ("Breach", breach, .23), ("Stars", stars, .2)):
        y = level(make(), rms)
        print(name, round(synth.save(name, y, min(.9, float(np.abs(y).max())), "112k"), 2), end="  ")
    print()
