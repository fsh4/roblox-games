"""python synth.py: writes the game's interface sounds and both songs to assets/sounds (numpy only, no samples)"""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = ROOT + "/assets/sounds"
rng = np.random.default_rng(7)


def t_(d):
    return np.arange(int(d * SR)) / SR


def hz(n):
    return 440 * 2 ** ((n - 69) / 12)


def fade(x, a=.004, b=.02):
    n, m = int(a * SR), int(b * SR)
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m)
    return x


def band(x, lo, hi, soft=.35):
    """brick-soft band pass in the frequency domain"""
    F = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    g = 1 / (1 + (lo / f) ** (2 / soft)) / (1 + (f / hi) ** (2 / soft))
    return np.fft.irfft(F * g, len(x))


def add(y, x, at, k=1.0):
    i = int(at * SR)
    n = min(len(x), len(y) - i)
    if n > 0:
        y[i:i + n] += x[:n] * k


def bell(f, d=.6, bright=1.0):
    t = t_(d)
    y = np.sin(2 * np.pi * f * t) * np.exp(-t * 5.5 / d)
    y += .42 * bright * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 13 / d)
    y += .16 * bright * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 26 / d)
    return fade(y, .002)


def chime(f, d=1.2):
    """music box with whole-number partials only, so it never rubs against the chords"""
    t = t_(d)
    y = sum(g * np.sin(2 * np.pi * f * k * t) * np.exp(-t * r / d) for k, g, r in ((1, 1, 5), (2, .22, 9), (3, .08, 15), (4, .05, 24)))
    return fade(y, .004)


def sweep(f0, f1, d, shape=1.0):
    t = t_(d)
    f = f0 + (f1 - f0) * (t / d) ** shape
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def env(d, a, p=1.0):
    t = t_(d)
    return np.minimum(t / a, 1) * np.clip(1 - (t - a) / (d - a), 0, 1) ** p


def noise(d):
    return rng.standard_normal(int(d * SR))


def moving(d, f0, f1, q=.6, peak=.45):
    """air rushing past: noise whose band slides from f0 to f1"""
    n = 24
    out = np.zeros(int(d * SR))
    w = len(out) // n * 2
    base = noise(d + .1)
    for i in range(n):
        f = f0 * (f1 / f0) ** (i / (n - 1))
        a = i * w // 2
        seg = base[a:a + w]
        seg = band(seg, f * q, f / q, .3) * np.hanning(len(seg))
        m = min(len(seg), len(out) - a)
        if m > 0:
            out[a:a + m] += seg[:m]
    return out * env(d, d * peak, 1.4)


def thump(f0, f1, d):
    return sweep(f0, f1, d, .5) * np.exp(-t_(d) * 6 / d)


def pluck(note, d, damp=.996, bright=.55, body=None):
    """Karplus-Strong string"""
    f = hz(note)
    n = int(SR / f)
    b = rng.uniform(-1, 1, n)
    b = b * bright + np.convolve(np.concatenate([b[-4:], b]), np.ones(5) / 5, "valid")[:n] * (1 - bright)
    total = int(d * SR)
    out = np.zeros(total + n)
    out[:n] = b
    i = n
    while i < total + n:
        m = min(n, total + n - i)
        prev = out[i - n:i - n + m]
        shift = out[i - n - 1:i - n - 1 + m] if i > n else np.concatenate([[b[-1]], b[:m - 1]])
        out[i:i + m] = damp * .5 * (prev + shift)
        i += m
    y = out[n:n + total]
    if body:
        y = band(y, *body)
    return fade(y / (np.abs(y).max() + 1e-9), .001, .03)


cache = {}


def string(note, d, where=.2, tilt=1.9, ring=1.0):
    """plucked string as a sum of partials: rounder than Karplus-Strong, no buzz"""
    key = (note, d, where, tilt, ring)
    if key not in cache:
        t = t_(d)
        f = hz(note)
        y = np.zeros(len(t))
        for k in range(1, 15):
            fk = f * k * (1 + .00012 * k * k)
            if fk > 5200:
                break
            y += np.sin(np.pi * k * where) / k ** tilt * np.sin(2 * np.pi * fk * t + k) * np.exp(-t * (1.7 + .75 * k + f / 260) / ring)
        y += .05 * band(noise(d), 300, 1800) * np.exp(-t * 90)
        cache[key] = fade(y / np.abs(y).max(), .003, .04)
    return cache[key]


def banjo(note):
    return string(note, .9, .13, 1.25, .8)


def guitar(note, d=1.5):
    return string(note, d, .24, 1.7, 1.5)


def uke(note, d=1.2):
    return string(note, d, .3, 2.1, .9)


def room(y, size=.5, wet=.16):
    """short soft room so nothing sounds bone dry"""
    n = int(size * SR)
    ir = band(rng.standard_normal(n), 250, 3800) * np.exp(-np.arange(n) / SR * 7 / size)
    ir /= np.sqrt((ir ** 2).sum())
    m = len(y) + n
    return y + np.fft.irfft(np.fft.rfft(y, m) * np.fft.rfft(ir, m), m)[:len(y)] * wet


def bass(note, d=.55):
    t = t_(d)
    f = hz(note)
    y = np.sin(2 * np.pi * f * t) + .35 * np.sin(4 * np.pi * f * t) * np.exp(-t * 9) + .12 * np.sin(6 * np.pi * f * t) * np.exp(-t * 14)
    return fade(y * np.exp(-t * 4.4), .006, .05)


def whistle(note, d, slide=0):
    """soft ocarina"""
    t = t_(d)
    f = hz(note) * (1 + .005 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - .16) * 5, 0, 1))
    if slide:
        f *= 2 ** (slide / 12 * np.exp(-t * 26))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) + .13 * np.sin(2 * ph) + .05 * np.sin(3 * ph)
    y += .05 * band(noise(d), hz(note) * .8, hz(note) * 1.6)
    e = np.minimum(t / .05, 1) * np.minimum((d - t) / .09, 1)
    return y * e


def shaker(d=.07, k=1.0):
    return band(noise(d + .02), 5200, 11000) * np.exp(-t_(d + .02) * 60) * k


def chop(notes):
    y = sum(uke(n, .2) for n in notes) * np.exp(-t_(.2) * 24)
    return y


CHORD = dict(G=(55, 59, 62, 67), C=(55, 60, 64, 67), D=(54, 57, 62, 66), Em=(52, 59, 64, 67), Am=(57, 60, 64, 69), F=(53, 57, 60, 65), A=(57, 61, 64, 69))
ROOT_ = dict(G=43, C=36, D=38, Em=40, Am=45, F=41, A=45)


def wrap(y, n):
    """fold the tail onto the start so the loop has no seam"""
    out = y[:n].copy()
    tail = y[n:]
    out[:len(tail)] += tail
    return out


def brush(d=.09, k=1.0):
    return band(noise(d + .03), 1800, 6200) * np.exp(-t_(d + .03) * 38) * k


def ride():
    """easy-going porch tune: picked guitar, round bass, brushes and an ocarina that comes and goes"""
    beat = 60 / 112
    half = beat / 2
    prog = "G G C G Em C D D G G C G Am D G G".split() + "Em Em C G Em Em D D C C G Em Am D G G".split()
    n = int(len(prog) * 4 * beat * SR)
    y = np.zeros(n + SR * 2)
    top = np.zeros_like(y)
    for i, c in enumerate(prog):
        t = i * 4 * beat
        ch = CHORD[c]
        low = ROOT_[c] + (12 if ROOT_[c] < 40 else 0)
        fifth = low + 7 if low < 45 else low - 5
        pick = [(0, low, .75), (1, ch[2], .42), (2, fifth, .6), (3, ch[3], .46), (4, low, .68), (5, ch[2], .42), (6, fifth, .56), (7, ch[1], .4)]
        if i % 4 == 3:
            pick += [(6.5, ch[3], .3), (7.5, ch[2], .3)]
        for k, note, g in pick:
            swing = .045 if k % 1 or k % 2 else 0
            add(y, guitar(note), t + k * half + swing + rng.uniform(0, .008), g * .34)
        add(y, guitar(ch[3] + (0 if i % 2 else 5 if c == "D" else 0)), t + .01, .16)
        add(y, bass(ROOT_[c]), t, .42)
        add(y, bass(ROOT_[c] + 7 if ROOT_[c] < 40 else ROOT_[c] - 5), t + 2 * beat, .34)
        for q in range(4):
            add(top, brush(k=1 if q % 2 else .45), t + q * beat, .05)
            add(top, brush(.05, .4), t + q * beat + half + .045, .05)
    tune = [
        (16, 71, 1.5), (17.5, 74, .5), (18, 76, 1), (19, 74, 1), (20, 72, 2), (22, 67, 2), (24, 69, 1.5), (25.5, 71, .5), (26, 69, 2), (28, 66, 3),
        (32, 71, 1.5), (33.5, 74, .5), (34, 79, 2), (36, 76, 1), (37, 74, 1), (38, 71, 2), (40, 72, 1.5), (41.5, 76, .5), (42, 74, 2), (44, 71, 3),
        (80, 71, 1), (81, 76, 1), (82, 79, 2), (84, 76, 1), (85, 74, 1), (86, 71, 2), (88, 69, 1), (89, 71, 1), (90, 74, 2), (92, 69, 3),
        (96, 72, 1.5), (97.5, 74, .5), (98, 76, 2), (100, 72, 1), (101, 74, 1), (102, 76, 2), (104, 74, 1.5), (105.5, 71, .5), (106, 67, 2), (108, 71, 3),
        (112, 72, 1), (113, 71, 1), (114, 69, 2), (116, 66, 1), (117, 69, 1), (118, 74, 2), (120, 71, 1.5), (121.5, 69, .5), (122, 67, 4),
    ]
    for at, note, d in tune:
        add(y, whistle(note, d * beat * .92, -1 if d >= 1.5 else 0), at * beat, .12)
    y = room(y, .45, .14)
    m = wrap(y, n)
    s = wrap(top, n)
    return np.stack([m + s, m * .97 + np.roll(s, 330)], 1)


def fair():
    """lazy country-fair waltz: ukulele and a music box"""
    beat = 60 / 108
    prog = "G Em C D G Em Am D C G Am Em C G D G".split()
    prog = prog + "Em C G D Em C Am D".split() + prog[8:]
    n = int(len(prog) * 3 * beat * SR)
    y = np.zeros(n + SR * 3)
    for i, c in enumerate(prog):
        t = i * 3 * beat
        ch = CHORD[c]
        add(y, bass(ROOT_[c] + (12 if ROOT_[c] < 40 else 0), .8), t, .42)
        for q in (1, 2):
            for j, note in enumerate(ch[1:]):
                add(y, uke(note + 12 if note < 58 else note), t + q * beat + j * .016, .15 if q == 1 else .12)
    tune = [(0, 74, 2), (2, 79, 1), (3, 78, 1), (4, 76, 2), (6, 76, 2), (8, 79, 1), (9, 78, 1), (10, 74, 2), (12, 71, 2), (14, 74, 1), (15, 79, 3), (18, 76, 1), (19, 72, 1), (20, 69, 1), (21, 74, 3),
            (24, 76, 2), (26, 79, 1), (27, 74, 3), (30, 72, 1), (31, 76, 1), (32, 81, 1), (33, 79, 3), (36, 76, 1), (37, 79, 1), (38, 84, 1), (39, 83, 2), (41, 79, 1), (42, 78, 1), (43, 76, 1), (44, 78, 1), (45, 79, 3)]
    tune += [(48, 71, 1), (49, 76, 1), (50, 79, 1), (51, 76, 3), (54, 74, 1), (55, 79, 1), (56, 83, 1), (57, 81, 3), (60, 79, 1), (61, 76, 1), (62, 71, 1), (63, 72, 3), (66, 76, 1), (67, 74, 1), (68, 72, 1), (69, 74, 3)]
    tune += [(a + 48, b, c) for a, b, c in tune if 24 <= a < 48]
    for at, note, d in tune:
        ch = {x % 12 for x in CHORD[prog[int(at // 3)]]}
        if at % 3 == 0 or d >= 2:
            note = min((note + k for k in (0, -1, 1, -2, 2, -3, 3) if (note + k) % 12 in ch), key=lambda v: abs(v - note))
        add(y, chime(hz(note), 1.5), at * beat, .15)
    y = room(y, .6, .2)
    m = wrap(y, n)
    return np.stack([m, np.roll(m, 260) * .5 + m * .5], 1)


def notes(seq, d=.5, gap=.08, k=.5, bright=1.0):
    y = np.zeros(int((gap * len(seq) + d + .1) * SR))
    for i, n in enumerate(seq):
        add(y, bell(hz(n), d, bright), i * gap, k)
    return y


def fx():
    out = {}
    y = np.zeros(int(.34 * SR))
    add(y, moving(.16, 900, 3400, .6, .7), 0, .7)
    add(y, thump(210, 80, .16), .1, .8)
    add(y, band(noise(.05), 1800, 6000) * np.exp(-t_(.05) * 90), .1, .4)
    out["Grab"] = y

    y = np.zeros(int(.42 * SR))
    add(y, moving(.36, 420, 1900, .55, .35), 0, .9)
    add(y, sweep(430, 940, .24, .8) * env(.24, .03, 1.4), 0, .13)
    out["Leap"] = y

    y = np.zeros(int(.28 * SR))
    add(y, thump(170, 62, .22), 0, .9)
    add(y, band(noise(.1), 300, 1700) * np.exp(-t_(.1) * 42), 0, .3)
    out["Land"] = y

    out["Perfect"] = notes([88, 95], .5, .06, .5, .7)
    out["Coin"] = notes([83, 88], .26, .045, .5, .5)
    out["New"] = notes([79, 83, 86, 91], .7, .085, .45, .7)
    out["Count"] = notes([67, 71, 74, 79], .3, .055, .45, .4)
    out["World"] = np.zeros(int(1.7 * SR))
    for i, n in enumerate((55, 62, 67, 71, 74, 79)):
        add(out["World"], banjo(n + 12), i * .035, .4)
    add(out["World"], notes([79, 83, 86, 91, 95], .9, .09, .36, .6), .16)
    out["Record"] = np.zeros(int(2.1 * SR))
    for at, ch in ((0, (67, 71, 74)), (.16, (67, 71, 74)), (.32, (72, 76, 79)), (.56, (74, 79, 83))):
        for j, n in enumerate(ch):
            add(out["Record"], banjo(n), at + j * .012, .34)
    add(out["Record"], notes([91, 95, 98, 103], .9, .07, .3, .5), .6)

    y = np.zeros(int(.09 * SR))
    add(y, bell(1250, .06, .3), 0, .6)
    add(y, thump(420, 260, .05), 0, .5)
    out["Click"] = y

    y = np.zeros(int(.4 * SR))
    for i, (a, b) in enumerate(((240, 420), (300, 560), (380, 760))):
        add(y, sweep(a, b, .1, 1.6) * env(.1, .02, 1.2), i * .085, .5)
    add(y, bell(hz(91), .3, .4), .2, .18)
    out["Honey"] = y

    t = t_(.34)
    y = np.sin(2 * np.pi * 318 * t) * np.exp(-t * 17) + .6 * np.sin(2 * np.pi * 561 * t) * np.exp(-t * 24) + .25 * np.sin(2 * np.pi * 1015 * t) * np.exp(-t * 40)
    add(y, thump(150, 60, .2), 0, .7)
    add(y, band(noise(.03), 900, 4200) * np.exp(-t_(.03) * 120), 0, .3)
    out["Bonk"] = fade(y, .002)

    y = np.zeros(int(.46 * SR))
    add(y, whistle(83, .16, -3), 0, .4)
    add(y, whistle(88, .24, -4), .17, .4)
    out["Hitch"] = y

    y = np.zeros(int(.26 * SR))
    for i in range(2):
        t = t_(.11)
        add(y, (np.sin(2 * np.pi * 740 * t) + .4 * np.sin(2 * np.pi * 1210 * t)) * np.exp(-t * 48), i * .12, .5)
    out["Warn"] = y

    t = t_(.5)
    f = 262 * 2 ** (-(t / .5) ** 2 * 5 / 12) * (1 + .012 * np.sin(2 * np.pi * 7 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(ph * k) / k ** 1.25 for k in range(1, 9))
    w = .5 + .5 * np.sin(2 * np.pi * 4 * t - 1.2)
    y = band(y, 120, 700) * (1 - w) + band(y, 260, 2600) * w
    out["Mad"] = fade(y * env(.5, .04, .7), .01, .08)

    y = np.zeros(int(1.1 * SR))
    add(y, thump(190, 48, .34), 0, .9)
    add(y, fade(band(noise(.34), 90, 900) * np.exp(-t_(.34) * 11), .012), 0, .55)
    add(y, sweep(430, 1050, .66, .7) * env(.66, .16, 1.2), .15, .15)
    out["Cannon"] = y

    d = .52
    t = t_(d)
    f = 150 + 190 * np.exp(-t * 16) + 60 * np.exp(-t * 7) * np.sin(2 * np.pi * 19 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(ph * k) / k ** 1.3 * np.exp(-t * (4 + 2.2 * k)) for k in range(1, 9))
    y = np.concatenate([np.zeros(int(.05 * SR)), y])
    add(y, moving(.14, 500, 2200, .6, .7), 0, .45)
    out["Yank"] = fade(y, .003, .05)

    y = np.zeros(int(.9 * SR))
    for i in range(6):
        add(y, bell(hz(88 + (0, 5, 3, 8, 7, 12)[i]), .25, .6), i * .042 + rng.uniform(0, .01), .26)
    add(y, bell(hz(91), .6, .9), .28, .4)
    add(y, bell(hz(95), .6, .9), .3, .3)
    out["Buy"] = y
    y = np.zeros(int(.22 * SR))
    add(y, thump(330, 190, .07), 0, .5)
    add(y, moving(.14, 700, 2300, .5, .4), .01, .35)
    add(y, bell(hz(83), .16, .35), .05, .22)
    out["Open"] = y

    y = np.zeros(int(.2 * SR))
    add(y, moving(.12, 2000, 650, .5, .3), 0, .32)
    add(y, thump(270, 150, .08), .06, .55)
    out["Close"] = y

    y = np.zeros(int(.3 * SR))
    for at, f in ((0, 247), (.105, 196)):
        t = t_(.16)
        add(y, (np.sin(2 * np.pi * f * t) + .35 * np.sin(4 * np.pi * f * t) + .12 * np.sin(6 * np.pi * f * t)) * np.exp(-t * 26), at, .6)
        add(y, thump(f * .9, f * .5, .08), at, .35)
    out["No"] = y

    y = np.zeros(int(.34 * SR))
    add(y, moving(.24, 520, 2900, .55, .42), 0, .9)
    add(y, moving(.2, 2100, 700, .6, .3), .09, .4)
    out["Swipe"] = y

    y = np.zeros(int(1.05 * SR))
    for i in range(7):
        add(y, bell(hz((91, 95, 88, 98, 93, 100, 95)[i]) * (1 + rng.uniform(-.004, .004)), .22, .7), .02 + i * .045 + rng.uniform(0, .012), .22)
    add(y, thump(250, 120, .1), 0, .5)
    add(y, bell(hz(88), .7, 1), .34, .42)
    add(y, bell(hz(92), .7, 1), .345, .3)
    out["Sell"] = y

    y = np.zeros(int(1.9 * SR))
    for i, n in enumerate((62, 67, 71, 74, 79, 83)):
        add(y, banjo(n), i * .042, .36)
    add(y, notes([86, 91, 95, 98, 103], 1, .075, .34, .6), .24)
    for i in range(9):
        add(y, bell(hz(98 + (0, 5, 9, 2, 12, 7, 14, 5, 9)[i]), .3, .4), .5 + i * .06 + rng.uniform(0, .02), .07)
    out["Lucky"] = y

    y = np.zeros(int(1.5 * SR))
    for i, n in enumerate((67, 71, 74, 79)):
        add(y, uke(n), i * .05, .4)
    for n in (72, 76, 79, 84):
        add(y, uke(n), .3, .28)
    add(y, bell(hz(91), .7, .7), .32, .24)
    add(y, thump(180, 80, .2), .3, .4)
    out["Safe"] = y

    y = np.zeros(int(.5 * SR))
    add(y, pluck(72, .4), 0, .5)
    add(y, pluck(79, .45), .09, .5)
    add(y, bell(hz(91), .3, .4), .1, .12)
    out["Hello"] = y
    return out


def save(name, y, peak=.7, kbps="96k"):
    y = np.asarray(y, float)
    if y.ndim == 1:
        y = fade(y, .001, .01)
    y = y / (np.abs(y).max() + 1e-9) * peak
    p = f"{OUT}/{name}.wav"
    with wave.open(p, "wb") as w:
        w.setnchannels(1 if y.ndim == 1 else 2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-b:a", kbps, f"{OUT}/{name}.ogg"], check=True)
    os.remove(p)
    return len(y) / SR


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[1:]
    for k, y in fx().items():
        if only and k not in only:
            continue
        print(k, round(save(k, y), 2), end="  ")
    if not only:
        print("Ride", save("Ride", ride(), .8, "128k"), "Fair", save("Fair", fair(), .8, "128k"))
