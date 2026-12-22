"""Tileable water textures for the lobby fountain: caustics (still water), stream (falling water), ring (a drop's ring).
   python3 tools/icons/water_fx.py assets/fx"""
import sys
import numpy as np
from PIL import Image

out = sys.argv[1]
rng = np.random.default_rng(7)

def save(name, alpha):
    a = (np.clip(alpha, 0, 1) * 255).astype(np.uint8)
    w = np.full_like(a, 255)
    Image.fromarray(np.dstack([w, w, w, a]), "RGBA").save(f"{out}/{name}.png")

def noise(n, lo, hi, power):
    f = np.fft.fftfreq(n) * n
    r = np.hypot(*np.meshgrid(f, f))
    amp = np.where((r >= lo) & (r <= hi), 1 / np.maximum(r, 1) ** power, 0)
    x = np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * amp).real
    return x / x.std()

n = 256
yy, xx = np.mgrid[0:n, 0:n] / n
xx = xx + noise(n, 1, 5, 1) * 0.018
yy = yy + noise(n, 1, 5, 1) * 0.018
g = 6
cells = [((i + rng.uniform(.15, .85)) / g, (j + rng.uniform(.15, .85)) / g) for i in range(g) for j in range(g)]
d = np.sort([np.hypot((xx - x + .5) % 1 - .5, (yy - y + .5) % 1 - .5) for x, y in cells], axis=0)
edge = (d[1] - d[0]) * g
save("water_caustics", np.exp(-(edge / 0.13) ** 2) * 0.75 + np.exp(-(edge / 0.4) ** 2) * 0.25)

s = noise(128, 2, 20, 0.8)
save("water_stream", 0.42 + s * 0.24)

m = 128
y, x = (np.mgrid[0:m, 0:m] + .5) / m * 2 - 1
q = np.hypot(x, y)
save("water_ring", np.exp(-((q - 0.86) / 0.05) ** 2) + 0.35 * np.exp(-((q - 0.62) / 0.05) ** 2))
