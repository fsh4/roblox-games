"""Bubble Bath event: the giant rubber duck in its foam ring and the foam piles beside the road. Fronts look to -z"""
import math

import numpy as np

from props1 import one

YELLOW, DARK, BEAK = "ffd02e", "f2ae17", "ff8a2a"
FOAM, SHADE = "ffffff", "e3d8fb"


def suds(p, blobs):
    for x, y, z, r in blobs:
        p.put(p.ell((x, y, z), (r, r * .82, r)), FOAM, True)
    for x, y, z, r in blobs:
        ball = np.sqrt((p.X - x) ** 2 + ((p.Y - y) / .82) ** 2 + (p.Z - z) ** 2) < r + 1
        p.paint(ball & (p.Y < y - r * .34), SHADE, True)


def duck():
    m, p = one("SkyDuck", 1.0, (-32, -12, -32), (32, 40, 34))
    p.put(p.ell((0, 3, 3), (17, 13, 20)), YELLOW)
    tail = p.chain([(0, 8, 18), (0, 15, 25), (0, 19, 28)], (8, 5, 2.4))
    p.put(tail, YELLOW, True)
    for s in (-1, 1):
        wing = p.ell((s * 15.4, 6, 5), (5, 7.6, 11.6))
        p.put(wing, DARK, True)
        p.put(p.ell((s * 17, 7.6, 3), (4.4, 5, 8)), YELLOW, True)
    p.put(p.ell((0, 22, -8), (12.6, 12, 12)), "ffd93f")
    p.put(p.ell((0, 19, -21), (8.4, 2.6, 6.6)), BEAK, True)
    p.put(p.ell((0, 16.6, -19.4), (6.4, 1.8, 5)), "e86a14", True)
    for s in (-1, 1):
        p.put(p.ell((s * 6, 24.6, -17.4), (3.2, 4.2, 2.6)), "2b2440", True)
        p.put(p.ell((s * 5.2, 26.2, -19.6), (1.3, 1.5, 1)), "ffffff", True)
        p.put(p.ell((s * 9.4, 19.6, -16), (2.2, 1.6, 2)), "ff9fb8", True)
    suds(p, [(0, 34, -8, 7), (-6, 32.6, -6, 5), (6, 33, -10, 5), (1, 36.6, -5, 4)])
    ring = []
    r = np.random.RandomState(5)
    for k in range(15):
        t = k * math.pi * 2 / 15
        ring.append((math.cos(t) * 22, -5 + r.uniform(-1, 2), 2 + math.sin(t) * 24, r.uniform(5.6, 8)))
    suds(p, ring)
    return m


def pile(name, blobs):
    def make():
        m, p = one(name, .5, (-11, 0, -9), (11, 12, 9))
        suds(p, blobs)
        p.cut(p.Y < 0)
        return m
    return make


ALL = dict(SkyDuck=duck, FoamA=pile("FoamA", [(-5, 1.6, 0, 4), (4.6, 1.8, 1, 4.4), (0, 3, -1, 5), (.6, 7, 0, 3.4), (-7.4, 1, 3, 2.6), (1, 1, -5.4, 2.8)]), FoamB=pile("FoamB", [(-3.4, 1.8, 1, 4.2), (3, 1.4, 0, 3.6), (-2, 5, 0, 3), (6.6, .8, -2, 2.4)]))
