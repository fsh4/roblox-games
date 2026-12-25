"""python coverart.py: draws assets/images/CoverTile.png, the small repeating pattern of the loading screen"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIZE, UP = 256, 4


def paw(turn, scale):
    n = 128 * UP
    im = Image.new("L", (n, n))
    c = n / 2

    def blob(x, y, w, h, tilt=0):
        part = Image.new("L", (n, n))
        ImageDraw.Draw(part).ellipse([c + (x - w / 2) * UP, c + (y - h / 2) * UP, c + (x + w / 2) * UP, c + (y + h / 2) * UP], fill=255)
        part = part.rotate(tilt, center=(c + x * UP, c + y * UP), resample=Image.BICUBIC)
        im.paste(255, (0, 0), part)

    blob(0, 14, 42, 32)
    blob(-11, 21, 22, 22)
    blob(11, 21, 22, 22)
    blob(-27, -4, 15, 21, 20)
    blob(-10, -19, 16, 23, 6)
    blob(10, -19, 16, 23, -6)
    blob(27, -4, 15, 21, -20)
    im = im.rotate(turn, resample=Image.BICUBIC)
    side = int(128 * scale)
    return im.resize((side, side), Image.LANCZOS)


def main():
    mask = Image.new("L", (SIZE, SIZE))
    for x, y, turn, scale in ((64, 64, 18, 0.9), (192, 192, -18, 0.9)):
        p = paw(turn, scale)
        mask.paste(255, (x - p.width // 2, y - p.height // 2), p)
    out = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    out.putalpha(mask)
    out.save(ROOT + "/assets/images/CoverTile.png", optimize=True)


main()
