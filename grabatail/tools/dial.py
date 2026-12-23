"""python tools/dial.py: draws the start meter (a sleepy face whose mouth is the gauge) into assets/images/Dial.png"""
import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = 3
INK = (14, 12, 22)
SPAN, PERFECT, GOOD, EDGE = 62, .38, .74, 66
R, INNER, PX, PY = 486, 226, 480, 26


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def sector(size, cx, cy, r0, r1, a0, a1, grow=0):
    m = Image.new("L", (size[0] * K, size[1] * K), 0)
    d = ImageDraw.Draw(m)
    pts = []
    n = 60
    pad = grow
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        pts.append((cx + math.sin(a) * r1, cy + math.cos(a) * r1))
    for i in range(n + 1):
        a = math.radians(a1 + (a0 - a1) * i / n)
        pts.append((cx + math.sin(a) * r0, cy + math.cos(a) * r0))
    pts = [(x * K, y * K) for x, y in pts]
    d.polygon(pts, fill=255)
    if pad:
        d.line(pts + pts[:2], fill=255, width=int(pad * 2 * K), joint="curve")
        for x, y in pts:
            d.ellipse([x - pad * K, y - pad * K, x + pad * K, y + pad * K], fill=255)
    return m


def fill(im, mask, color):
    im.paste(Image.new("RGBA", im.size, color + (255,)), (0, 0), mask)


def shade(im, mask, top, low, y0, y1):
    ramp = Image.new("RGB", (1, im.size[1]))
    for y in range(im.size[1]):
        ramp.putpixel((0, y), mix(top, low, min(1, max(0, (y / K - y0) / (y1 - y0)))))
    im.paste(ramp.resize(im.size), (0, 0), mask)


def fan():
    size = (960, 544)
    im = Image.new("RGBA", (size[0] * K, size[1] * K), (0, 0, 0, 0))
    fill(im, sector(size, PX, PY + 10, INNER, R, -EDGE, EDGE, 13), INK)
    fill(im, sector(size, PX, PY, INNER, R, -EDGE, EDGE, 13), INK)
    p, g = SPAN * PERFECT, SPAN * GOOD
    gap = 1.15
    zones = [(-EDGE, -g - gap, "ff7a9f", "e0325f"), (-g + gap, -p - gap, "ffe45c", "ffb01f"), (-p + gap, p - gap, "b6f552", "4fc72e"), (p + gap, g - gap, "ffe45c", "ffb01f"), (g + gap, EDGE, "ff7a9f", "e0325f")]
    for a0, a1, top, low in zones:
        body = sector(size, PX, PY, INNER, R, a0, a1)
        shade(im, body, rgb(top), rgb(low), 120, 500)
        rim = ImageChops.subtract(body, sector(size, PX, PY - 16, INNER, R, a0 - 3, a1 + 3))
        fill(im, rim, mix(rgb(low), INK, .28))
        lit = ImageChops.subtract(body, sector(size, PX, PY + 9, INNER, R + 9, a0, a1, 5))
        light = Image.new("RGBA", im.size, (255, 255, 255, 0))
        light.putalpha(lit.point(lambda v: int(v * .55)))
        im.alpha_composite(light)
        n = max(1, round((a1 - a0) / 15))
        for r in (INNER + 78, INNER + 178):
            for i in range(n):
                a = math.radians(a0 + (a1 - a0) * (i + .5) / n)
                x, y = PX + math.sin(a) * r, PY + math.cos(a) * r
                w = 25
                layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
                d = ImageDraw.Draw(layer)
                d.ellipse([(x - w) * K, (y - w + 6) * K, (x + w) * K, (y + w + 6) * K], fill=mix(rgb(low), INK, .25) + (150,))
                d.ellipse([(x - w) * K, (y - w) * K, (x + w) * K, (y + w) * K], fill=mix(mix(rgb(top), rgb(low), min(1, max(0, (y - 120) / 380))), (255, 255, 255), .2) + (255,))
                layer.putalpha(ImageChops.multiply(layer.getchannel("A"), body))
                im.alpha_composite(layer)
    return im.resize(size, Image.LANCZOS)


def hot():
    size = (448, 336)
    im = Image.new("RGBA", (size[0] * K, size[1] * K), (0, 0, 0, 0))
    p = SPAN * PERFECT - 1.15
    m = sector(size, 224, PY - 196, INNER, R, -p, p)
    glow = sector(size, 224, PY - 196, INNER + 8, R - 8, -p, p).filter(ImageFilter.GaussianBlur(26))
    base = Image.new("RGBA", im.size, (255, 255, 255, 0))
    base.putalpha(ImageChops.lighter(glow.point(lambda v: int(v * .5)), m.point(lambda v: int(v * .42))))
    im.alpha_composite(base)
    return im.resize(size, Image.LANCZOS)


def needle():
    size = (150, 456)
    im = Image.new("RGBA", (size[0] * K, size[1] * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    n = 400
    line = []
    for i in range(n + 1):
        t = i / n
        y = 44 + t * 348
        x = 75 + math.sin(t * math.pi * 1.9) * 15 * (1 - t * .75)
        w = 21 + 7 * (1 - t) if t < .72 else 23 + 27 * math.sin(min(1, (t - .72) / .2) * math.pi / 2) - max(0, t - .93) * 60
        line.append((x, y, w))

    def dots(grow, c, dx=0, dy=0, k=1):
        for x, y, w in line:
            r = w * k + grow
            d.ellipse([(x - r + dx) * K, (y - r + dy) * K, (x + r + dx) * K, (y + r + dy) * K], fill=c + (255,))
    dots(12, INK)
    dots(0, (176, 176, 190))
    dots(0, (255, 255, 255), -4, -5, .86)
    x, y, w = line[-34]
    for a, b, r in ((-.45, -.42, .2), (-.12, -.62, .11)):
        d.ellipse([(x + a * w - r * w) * K, (y + b * w - r * w) * K, (x + a * w + r * w) * K, (y + b * w + r * w) * K], fill=(255, 255, 255, 255))
    return im.resize(size, Image.LANCZOS)


CELL = 128


def eye(kind):
    im = Image.new("RGBA", (CELL * K, CELL * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c, r = 64, 50

    def disc(x, y, a, col):
        d.ellipse([(x - a) * K, (y - a) * K, (x + a) * K, (y + a) * K], fill=col + (255,))
    if kind == "Ball":
        disc(c, c, r + 9, INK)
        disc(c, c, r, (204, 214, 232))
        disc(c, c - 4, r - 3, (255, 255, 255))
    elif kind == "Pupil":
        disc(c, c, 29, INK)
        disc(c + 9, c - 11, 10, (255, 255, 255))
        disc(c - 9, c + 10, 5, (255, 255, 255))
    else:
        cut = {"Shut": 88, "Half": 58, "Wide": 30, "Mad": 44}[kind]
        tilt = 26 if kind == "Mad" else 0
        ball = Image.new("L", im.size, 0)
        ImageDraw.Draw(ball).ellipse([(c - r - 1) * K, (c - r - 1) * K, (c + r + 1) * K, (c + r + 1) * K], fill=255)
        bow = 13 if kind == "Shut" else -4

        def top(extra):
            m = Image.new("L", im.size, 0)
            pts = [(0, 0)]
            pts = [(0, -10), (0, 0)] + [(x, cut + extra + tilt * (x - c) / 64 + bow * (1 - ((x - c) / 58) ** 2)) for x in range(0, 129, 2)] + [(128, -10)]
            ImageDraw.Draw(m).polygon([(x * K, y * K) for x, y in pts], fill=255)
            return ImageChops.multiply(m, ball)
        fill(im, top(9), INK)
        fill(im, top(0), (196, 196, 208))
        fill(im, top(-9), (255, 255, 255))
        if kind == "Shut":
            for a in (-34, 0, 34):
                x = c + a
                y = cut + bow * (1 - (a / 58) ** 2) + 5
                d.line([x * K, y * K, (x + a * .22) * K, (y + 15) * K], fill=INK + (255,), width=8 * K)
                disc(x + a * .22, y + 15, 4, INK)
    return im.resize((CELL, CELL), Image.LANCZOS)


if __name__ == "__main__":
    sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    sheet.paste(fan(), (0, 0))
    sheet.paste(hot(), (0, 560))
    sheet.paste(needle(), (460, 560))
    for i, kind in enumerate(("Ball", "Pupil", "Shut", "Half", "Wide", "Mad")):
        sheet.paste(eye(kind), (628 + i % 3 * 130, 560 + i // 3 * 130))
    sheet.save(ROOT + "/assets/images/Dial.png")
