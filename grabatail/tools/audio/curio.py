"""python curio.py: sounds of the curious block and the coin thief, written with the tools of synth.py"""
import numpy as np

from synth import SR, add, band, bell, chime, env, fade, hz, moving, noise, pluck, save, t_, thump


def horn(note, d, bend=0.0, wide=1.0):
    t = t_(d)
    f = hz(note) * 2 ** (bend / 12 * np.exp(-t * 26)) * (1 + .006 * np.sin(2 * np.pi * 6.5 * t))
    p = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(p * k) * g for k, g in ((1, 1), (2, .55), (3, .34), (4, .2), (5, .1 * wide), (6, .06 * wide)))
    return y * env(d, .012, 1.3)


def cube():
    y = np.zeros(int(.95 * SR))
    add(y, thump(320, 120, .16), 0, .9)
    add(y, band(noise(.07), 1800, 7000) * env(.07, .002, 2), 0, .5)
    for i, n in enumerate((71, 76, 78, 83, 88, 90)):
        add(y, chime(hz(n), .5), .04 + i * .042, .34 + i * .05)
        add(y, bell(hz(n + 12), .25, .5), .05 + i * .042, .09)
    return y


def reel():
    y = np.zeros(int(.07 * SR))
    add(y, chime(hz(88), .06), 0, .7)
    add(y, thump(900, 420, .035), 0, .8)
    add(y, band(noise(.012), 2500, 8000) * env(.012, .001), 0, .3)
    return y


def grow():
    y = np.zeros(int(1.5 * SR))
    for i, n in enumerate((50, 57, 62, 69)):
        at = i * .18
        add(y, horn(n, .24, -7), at, .5 + i * .07)
        add(y, horn(n + 12, .22, -7), at + .012, .2)
        add(y, thump(70 + i * 14, 150 + i * 40, .17), at, .75)
        add(y, moving(.2, 500 + i * 300, 2200 + i * 900), at, .14)
    for n, k in ((62, .42), (69, .36), (74, .4), (78, .3)):
        add(y, horn(n, .72, -3, .6), .72, k)
    add(y, thump(150, 46, .5), .72, 1.1)
    for i, n in enumerate((86, 90, 93, 98)):
        add(y, chime(hz(n), .5), .78 + i * .05, .2)
    return fade(y, .002, .12)


def sneak():
    y = np.zeros(int(1.25 * SR))
    for at, n in ((0, 52), (.16, 55), (.32, 58), (.48, 57), (.7, 64)):
        add(y, pluck(n, .3, .99, .4), at, .8)
        add(y, pluck(n + 12, .22, .985, .5), at, .34)
    for i in range(7):
        add(y, band(noise(.03), 5000, 12000) * env(.03, .004, 2), i * .08 + .02, .12 + .05 * (i % 2))
    for i in range(3):
        add(y, bell(hz(100 + i * 2), .2, .6), .72 + i * .05, .14)
    return y


def thud():
    y = np.zeros(int(.42 * SR))
    add(y, thump(310, 125, .3), 0, 1)
    add(y, thump(620, 300, .09), 0, .55)
    add(y, pluck(50, .34, .985, .35), 0, .6)
    add(y, band(noise(.05), 700, 3200) * env(.05, .002, 2), 0, .5)
    return fade(y, .001, .05)


def bloom():
    y = np.zeros(int(1.5 * SR))
    add(y, thump(210, 640, .075), 0, .7)
    add(y, thump(330, 95, .42), .06, 1.15)
    add(y, band(noise(.16), 500, 5200) * env(.16, .003, 2.2), .06, .55)
    for n, k in ((50, .4), (57, .32), (62, .34), (66, .28), (69, .22)):
        add(y, horn(n, .8, -2, .5), .075, k)
    for i, n in enumerate((74, 78, 81, 86, 90, 93)):
        add(y, chime(hz(n), .7), .1 + i * .05, .3 - i * .02)
        add(y, bell(hz(n + 12), .3, .5), .11 + i * .05, .07)
    return fade(y, .001, .2)


if __name__ == "__main__":
    for name, fn in dict(Thud=thud, Bloom=bloom, Cube=cube, Reel=reel, Grow=grow, Sneak=sneak).items():
        print(name, round(save(name, fn()), 2))
