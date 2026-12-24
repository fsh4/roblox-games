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


def ping():
    return room(lay(.9, (chime(hz(79), .8), 0, .8), (chime(hz(91), .5), .01, .35)), .35, .2)


def boom():
    t = t_(2)
    air = unit(band(noise(2), 60, 900) * np.minimum(t / .008, 1) * np.exp(-t * 3.4))
    tail = unit(sweep(70, 34, 1.9, .5) * env(1.9, .01, 1.5))
    return room(lay(2.1, (thump(150, 36, .7), 0, 1), (air, 0, .5), (tail, .02, .7)), .4, .2)


def veil():
    t = t_(1.5)
    swell = unit(moving(1.5, 140, 2600, .7, .9) * (t / 1.5) ** 1.6)
    low = unit(sweep(60, 130, 1.5, .5) * (t / 1.5) ** 1.2)
    rest = [(chime(hz(n), 1), 1.02 + i * .05, .16) for i, n in enumerate((62, 69, 74, 81))]
    return room(lay(2.2, (swell * np.minimum((1.5 - t) / .09, 1), 0, .75), (low * np.minimum((1.5 - t) / .09, 1), 0, .5), *rest), .4, .22)


def song():
    n = 2.6
    t = t_(n)
    keys = np.interp(t, (0, .35, .9, 1.5, 2.1, 2.6), (41, 50, 47, 57, 52, 43))
    wob = keys + .22 * np.sin(2 * np.pi * 5 * t) * np.minimum(t, 1)
    f = 440 * 2 ** ((wob - 69) / 12)
    ph = 2 * np.pi * np.cumsum(f) / SR
    voice = sum(np.sin(ph * k + k * .7) / k ** 1.35 * (1.35 if k in (3, 4) else 1) for k in range(1, 9))
    low = np.sin(ph / 2) + .5 * np.sin(ph / 2 * 1.006)
    shape = np.minimum(t / .16, 1) * np.minimum((n - t) / .7, 1) * (.72 + .28 * np.sin(np.pi * t / n * 3) ** 2)
    breath = band(noise(n), 500, 1800)
    return room(lay(3.2, (unit(voice * shape), 0, .8), (unit(low * shape), 0, .55), (unit(breath * shape), 0, .07)), .8, .32)


if __name__ == "__main__":
    for name, make, rms in (("Ping", ping, .13), ("Boom", boom, .2), ("Veil", veil, .16), ("Song", song, .2), ("Deep", deep, .2), ("Rise", rise, .17), ("Breach", breach, .23), ("Stars", stars, .2)):
        y = level(make(), rms)
        print(name, round(synth.save(name, y, min(.9, float(np.abs(y).max())), "112k"), 2), end="  ")
    print()
