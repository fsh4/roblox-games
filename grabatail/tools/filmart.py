"""python filmart.py: the speed lines and the floors of the films, written to assets/images"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/assets/images"


def lines():
    n = 2048
    img = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(img)
    rng = random.Random(4)
    for _ in range(190):
        a = rng.uniform(0, math.tau)
        near, wide = rng.uniform(.3, .43) * n, rng.uniform(.0018, .0075)
        far = n * .75
        tip = (n / 2 + math.cos(a) * near, n / 2 + math.sin(a) * near)
        d.polygon([tip, *((n / 2 + math.cos(a + s * wide) * far, n / 2 + math.sin(a + s * wide) * far) for s in (1, -1))], fill=rng.randint(150, 255))
    img = img.resize((1024, 1024), Image.LANCZOS)
    out = Image.new("RGBA", (1024, 1024), (255, 255, 255, 0))
    out.putalpha(img)
    out.save(OUT + "/Lines.png")


def waves():
    n = 512
    img = Image.new("RGBA", (n, n), (255, 255, 255, 0))
    d = ImageDraw.Draw(img)
    cell = 32
    rng = random.Random(9)
    for y in range(n // cell):
        x = rng.randint(0, 3)
        while x < n // cell:
            w = rng.randint(1, 4)
            tone = rng.choice([(255, 255, 255, 150), (255, 255, 255, 70), (12, 30, 70, 60)])
            for k in range(w):
                gx = (x + k) % (n // cell)
                d.rounded_rectangle((gx * cell + 1, y * cell + 1 + (k % 2) * 4, gx * cell + cell - 2, y * cell + cell - 6 + (k % 2) * 4), 6, fill=tone)
            x += w + rng.randint(2, 6)
    img.save(OUT + "/WaveFloor.png")


def check():
    n = 512
    img = Image.new("RGBA", (n, n), (255, 255, 255, 0))
    d = ImageDraw.Draw(img)
    for y in range(2):
        for x in range(2):
            box = (x * 256 + 5, y * 256 + 5, x * 256 + 251, y * 256 + 251)
            d.rounded_rectangle(box, 22, fill=(255, 255, 255, 235) if (x + y) % 2 else (255, 255, 255, 60))
            for j in range(4):
                for i in range(4):
                    cx, cy = box[0] + 32 + i * 61, box[1] + 32 + j * 61
                    d.ellipse((cx - 17, cy - 15, cx + 17, cy + 19), fill=(0, 0, 0, 26))
                    d.ellipse((cx - 17, cy - 19, cx + 17, cy + 15), fill=(255, 255, 255, 110))
    img.save(OUT + "/CheckFloor.png")


lines()
waves()
check()
