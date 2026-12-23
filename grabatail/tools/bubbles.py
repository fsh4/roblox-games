"""python bubbles.py: draws the grip bubble badges, one shape and colour per rarity"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
N = 1024
KINDS = [
    ("c8ff8a", "4fd62c", "1f7d1a", 0, 0.0),
    ("a8ecff", "2fa6ff", "1450a8", 6, 0.035),
    ("e6b8ff", "a04bff", "4a18a0", 8, 0.07),
    ("fff3a0", "ffb21a", "b35a00", 12, 0.11),
    ("ffd0f0", "ff4fb4", "8f1260", 10, 0.15),
]


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def badge(top, low, deep, points, amp, rainbow):
    y, x = np.mgrid[0:N, 0:N].astype(float)
    dx, dy = x - N / 2, y - N / 2
    r, a = np.hypot(dx, dy), np.arctan2(dy, dx)
    wave = np.cos(a * points + np.pi / 2 * (points % 4 != 0)) if points else np.zeros_like(a)
    edge = N * 0.42 * (1 - amp + amp * np.sign(wave) * np.abs(wave) ** 0.75)
    out = np.zeros((N, N, 4))

    def lay(mask, color, alpha=1.0):
        m = np.clip(mask, 0, 1)[..., None] * alpha
        out[..., :3] = out[..., :3] * (1 - m) + color * m
        out[..., 3:] = np.maximum(out[..., 3:], m) if alpha == 1.0 else out[..., 3:]

    soft = lambda d: np.clip(0.5 - d / 3, 0, 1)
    lay(soft(r - edge - 40), np.zeros(3))
    lay(soft(r - edge), rgb(deep))
    k = np.clip((dy + N * 0.4) / (N * 0.8), 0, 1)[..., None]
    fill = rgb(top) * (1 - k) + rgb(low) * k
    if rainbow:
        hue = (a / (2 * np.pi) + 0.6) % 1
        keys = np.array([rgb(h) for h in ("ff5a7a", "ffb13c", "ffe95a", "6dff7a", "5ad8ff", "b07bff", "ff5a7a")])
        t = hue * 6
        i = np.clip(t.astype(int), 0, 5)
        f = (t - i)[..., None]
        fill = (keys[i] * (1 - f) + keys[i + 1] * f) * 0.72 + rgb(top) * 0.28
    face = edge - 46
    lay(soft(r - face), fill)
    core = np.minimum(face * 0.82, N * 0.31)
    lay(soft(np.abs(r - core) - 7), np.full(3, 255.0), 0.45)
    lay(soft(r - core), rgb(low) * 0.88 if not rainbow else rgb(low), 0.55)
    gloss = np.maximum(np.hypot(dx / 1.35, dy + N * 0.03) - N * 0.27, -(np.hypot(dx / 1.5, dy - N * 0.13) - N * 0.31))
    lay(soft(np.maximum(gloss, dy + N * 0.09)), np.full(3, 255.0), 0.62)
    lay(soft(np.hypot(dx + N * 0.2, dy + N * 0.19) - N * 0.035), np.full(3, 255.0), 0.95)
    lay(soft(np.hypot(dx - N * 0.2, dy - N * 0.21) - N * 0.022), np.full(3, 255.0), 0.7)
    out[..., 3] *= 255
    return Image.fromarray(out.astype(np.uint8), "RGBA")


sheet = Image.new("RGBA", (1024, 1024))
for i, kind in enumerate(KINDS):
    sheet.paste(badge(*kind, i == 4).resize((256, 256), Image.LANCZOS), (i % 4 * 256, i // 4 * 256))
sheet.save(ROOT + "/assets/images/Bubbles.png")
