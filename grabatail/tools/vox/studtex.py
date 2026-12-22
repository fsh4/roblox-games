"""Draws the one stud texture used by every mesh: 4x4 rounded-square studs, light edge top-left, soft shadow bottom-right."""
import os
import numpy as np
from PIL import Image

N, K = 256, 4
SS = 4
n = N * SS
c = n // K
y, x = np.mgrid[0:n, 0:n] + .5
u, v = (x % c) / c - .5, (y % c) / c - .5


def rsq(u, v, h, r):
    qx, qy = np.abs(u) - (h - r), np.abs(v) - (h - r)
    return np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2) + np.minimum(np.maximum(qx, qy), 0) - r


img = np.full((n, n), .955)
d = rsq(u, v, .27, .08)
sh = rsq(u - .035, v - .045, .285, .09)
img = np.where(sh < .02, .955 - .17 * np.clip(1 - (sh + .02) / .04, 0, 1), img)
img = np.where(d < 0, .985, img)
edge = (d < 0) & (d > -.035)
lit = np.clip((-u - v) * 1.6, -1, 1)
img = np.where(edge, np.where(lit > 0, 1.0, .985 - .12 * np.clip(-lit * 1.4, 0, 1)), img)
seam = np.minimum(.5 - np.abs(u), .5 - np.abs(v))
out = np.asarray(Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).resize((N, N), Image.LANCZOS)).astype(float)
out[:2, :2] = 245
rgb = np.repeat(out[..., None], 3, 2)
Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "stud.png"))
