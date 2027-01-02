"""python voices.py: the four moon voices, sung by harmonics under moving formants (no samples)"""
import sys

import numpy as np

import synth
from synth import SR, add, band, bell, env, noise, sweep, t_


def line(points, n):
    x, y = zip(*points)
    k = np.interp(np.linspace(0, 1, n), x, y)
    w = max(3, n // 40)
    return np.convolve(np.pad(k, w, "edge"), np.ones(w) / w, "same")[w:-w]


def sing(d, pitch, formants, level, tilt=1.0, shake=(0, 5), top=7000):
    n = int(d * SR)
    t = np.arange(n) / SR
    f0 = line(pitch, n) * (1 + shake[0] * np.sin(2 * np.pi * shake[1] * t))
    phase = 2 * np.pi * np.cumsum(f0) / SR
    curves = [(line(c, n), w, g) for c, w, g in formants]
    y = np.zeros(n)
    for k in range(1, int(top / f0.min()) + 1):
        f = f0 * k
        gain = sum(g / (1 + ((f - c) / w) ** 2) for c, w, g in curves)
        y += np.sin(phase * k + k * k * .3) * gain * k ** -tilt * np.clip((top - f) / 800, 0, 1)
    return y * line(level, n)


def meow():
    y = sing(.62, [(0, 560), (.18, 760), (.45, 820), (1, 520)],
             [([(0, 420), (.25, 1000), (.6, 950), (1, 480)], 170, 1), ([(0, 2300), (.25, 1900), (.6, 1500), (1, 1000)], 260, .8), ([(0, 3400), (1, 3100)], 400, .25)],
             [(0, 0), (.08, .5), (.3, 1), (.7, .75), (1, 0)], .7, (.012, 9))
    return y / np.abs(y).max() + .02 * band(noise(.62), 1800, 5200)[:len(y)] * env(.62, .2)[:len(y)]


def beep():
    y = np.zeros(int(.52 * SR))
    for at, f0, f1, d, k in ((0, 620, 930, .11, .9), (.13, 930, 760, .1, .8), (.26, 780, 1240, .16, 1)):
        s = sweep(f0, f1, d, .7)
        add(y, np.tanh(s * 1.6) * env(d, .008, .6), at, .5 * k)
        add(y, sweep(f0 * 2, f1 * 2, d, .7) * env(d, .008, 1), at, .12 * k)
    add(y, bell(1860, .2, .4), .3, .1)
    return band(y, 300, 4200)


def howl():
    y = sing(1.35, [(0, 300), (.16, 470), (.3, 560), (.72, 540), (1, 380)],
             [([(0, 420), (.3, 620), (1, 460)], 190, 1), ([(0, 900), (.3, 1050), (1, 800)], 260, .35)],
             [(0, 0), (.1, .6), (.3, 1), (.7, .8), (1, 0)], 1.2, (.009, 5.5), 4200)
    y /= np.abs(y).max()
    out = np.zeros(int(1.6 * SR))
    add(out, y, 0)
    add(out, band(y, 200, 1200), .13, .22)
    add(out, band(y, 200, 900), .24, .1)
    return out


def whale():
    y = sing(1.25, [(0, 190), (.25, 260), (.5, 235), (.8, 390), (1, 340)],
             [([(0, 320), (.5, 520), (1, 760)], 240, 1), ([(0, 1100), (1, 1500)], 300, .2)],
             [(0, 0), (.15, .8), (.45, .7), (.75, 1), (1, 0)], 1.1, (.014, 6), 3800)
    y /= np.abs(y).max()
    out = np.zeros(int(1.6 * SR))
    add(out, y, 0)
    for at, k in ((.12, .3), (.23, .18), (.34, .1)):
        add(out, band(y, 180, 1500), at, k)
    return out


def yahoo():
    """a tiny fish voice: ya-HOO, one octave above a child"""
    ya = sing(.24, [(0, 430), (.5, 560), (1, 600)],
              [([(0, 380), (.3, 700), (.55, 1120), (1, 1000)], 170, 1), ([(0, 3100), (.3, 2500), (.6, 1850), (1, 1700)], 260, .75), ([(0, 4200), (1, 3800)], 420, .25)],
              [(0, 0), (.1, .6), (.5, 1), (.85, .8), (1, 0)], .8)
    hoo = sing(.46, [(0, 760), (.22, 960), (.6, 930), (1, 700)],
               [([(0, 560), (.3, 480), (1, 440)], 230, 1), ([(0, 1400), (.3, 1120), (1, 1000)], 260, .6), ([(0, 3900), (1, 3700)], 420, .12)],
               [(0, .15), (.14, .9), (.3, 1), (.7, .7), (1, 0)], .9, (.012, 7))
    y = np.zeros(int(.82 * SR))
    add(y, ya / np.abs(ya).max(), 0, .85)
    breath = noise(.1)
    add(y, (band(breath, 700, 1900) + .5 * band(breath, 3200, 5200)) * env(.1, .03, 1.2), .21, .35)
    add(y, hoo / np.abs(hoo).max(), .28)
    return y


if __name__ == "__main__":
    only = sys.argv[1:]
    for name, f in dict(Yahoo=yahoo, Meow=meow, Beep=beep, Howl=howl, Whale=whale).items():
        if only and name not in only:
            continue
        y = f()
        e = np.sqrt(np.convolve(y ** 2, np.ones(2205) / 2205, "same"))
        lift = min(.16 / np.percentile(e, 90), .8 / np.abs(y).max())
        print(name, "len %.2f peak %.2f" % (synth.save(name, y, float(np.abs(y).max() * lift)), np.abs(y).max() * lift))
