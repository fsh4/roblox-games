"""python tools/dial.py: draws the start meter (a studded bar and the glove that slides over it) into assets/images/Dial.png"""
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = 3
INK = (14, 12, 22)
PERFECT, GOOD = .38, .74


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def fill(im, mask, color):
    im.paste(Image.new("RGBA", im.size, color + (255,)), (0, 0), mask)


def shade(im, mask, top, low, y0, y1):
    ramp = Image.new("RGB", (1, im.size[1]))
    for y in range(im.size[1]):
        ramp.putpixel((0, y), mix(top, low, min(1, max(0, (y / K - y0) / (y1 - y0)))))
    im.paste(ramp.resize(im.size), (0, 0), mask)


W, H, MID, HALF = 960, 200, 480, 430


def slab(size, x0, y0, x1, y1, r):
    m = Image.new("L", (size[0] * K, size[1] * K), 0)
    ImageDraw.Draw(m).rounded_rectangle([x0 * K, y0 * K, x1 * K, y1 * K], r * K, fill=255)
    return m


def bar():
    size = (W, H)
    im = Image.new("RGBA", (W * K, H * K), (0, 0, 0, 0))
    fill(im, slab(size, 6, 14, W - 6, H - 2, 44), INK)
    fill(im, slab(size, 6, 4, W - 6, H - 14, 44), INK)
    whole = slab(size, 20, 18, W - 20, H - 30, 32)
    p, g, gap = HALF * PERFECT, HALF * GOOD, 5
    zones = [(-HALF - 30, -g, "ff8f6b", "ee4a3c"), (-g, -p, "ffe45c", "ffb01f"), (-p, p, "b6f552", "4fc72e"), (p, g, "ffe45c", "ffb01f"), (g, HALF + 30, "ff8f6b", "ee4a3c")]
    for x0, x1, top, low in zones:
        body = ImageChops.multiply(whole, slab(size, MID + x0 + gap, 0, MID + x1 - gap, H, 6))
        shade(im, body, rgb(top), rgb(low), 20, H - 40)
        rim = ImageChops.subtract(body, slab(size, 0, 0, W, H - 46, 0))
        fill(im, rim, mix(rgb(low), INK, .28))
        light = Image.new("RGBA", im.size, (255, 255, 255, 0))
        light.putalpha(ImageChops.subtract(body, slab(size, 0, 26, W, H, 0)).point(lambda v: int(v * .55)))
        im.alpha_composite(light)
        n = max(1, round((x1 - x0) / 74))
        for i in range(n):
            x = MID + x0 + (x1 - x0) * (i + .5) / n
            for y in (56, 114):
                w = 19
                layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
                d = ImageDraw.Draw(layer)
                d.ellipse([(x - w) * K, (y - w + 5) * K, (x + w) * K, (y + w + 5) * K], fill=mix(rgb(low), INK, .25) + (150,))
                d.ellipse([(x - w) * K, (y - w) * K, (x + w) * K, (y + w) * K], fill=mix(mix(rgb(top), rgb(low), y / 170), (255, 255, 255), .22) + (255,))
                layer.putalpha(ImageChops.multiply(layer.getchannel("A"), body))
                im.alpha_composite(layer)
    return im.resize(size, Image.LANCZOS)


def hot():
    size = (400, H)
    p = HALF * PERFECT
    im = Image.new("RGBA", (size[0] * K, H * K), (255, 255, 255, 0))
    m = slab(size, 200 - p + 5, 18, 200 + p - 5, H - 30, 6)
    glow = m.filter(ImageFilter.GaussianBlur(24))
    im.putalpha(ImageChops.lighter(glow.point(lambda v: int(v * .6)), m.point(lambda v: int(v * .5))))
    return im.resize(size, Image.LANCZOS)


def glove(shut):
    """a big cartoon glove that hangs over the bar, fingers down; shut: a fist"""
    size = (300, 340)
    im = Image.new("RGBA", (size[0] * K, size[1] * K), (0, 0, 0, 0))

    def limb(x0, y0, x1, y1, r):
        m = Image.new("L", im.size, 0)
        d = ImageDraw.Draw(m)
        d.line([x0 * K, y0 * K, x1 * K, y1 * K], fill=255, width=int(r * 2 * K))
        for x, y in ((x0, y0), (x1, y1)):
            d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=255)
        return m

    def part(m, top, low, y0, y1):
        fill(im, m.filter(ImageFilter.MaxFilter(27)), INK)
        shade(im, m, rgb(top), rgb(low), y0, y1)
        lit = ImageChops.subtract(m, ImageChops.offset(m, 5 * K, 7 * K))
        light = Image.new("RGBA", im.size, (255, 255, 255, 0))
        light.putalpha(lit.point(lambda v: int(v * .7)))
        im.alpha_composite(light)
    white = ("ffffff", "c9d6ff")
    if shut:
        part(slab(size, 70, 92, 230, 236, 54), *white, 90, 270)
        for x in (208, 162, 116):
            part(limb(x, 196, x, 232, 25), *white, 150, 270)
        part(limb(66, 176, 128, 190, 25), *white, 120, 240)
    else:
        whole = slab(size, 70, 92, 230, 222, 52)
        for m in (limb(92, 158, 40, 214, 24), limb(112, 190, 98, 280, 25), limb(154, 190, 154, 296, 25), limb(196, 190, 212, 280, 25)):
            whole = ImageChops.lighter(whole, m)
        part(whole, *white, 92, 330)
        d = ImageDraw.Draw(im)
        for x0, x1 in ((131, 126), (177, 184)):
            d.line([x0 * K, 208 * K, x1 * K, 262 * K], fill=INK + (255,), width=9 * K)
            d.ellipse([(x0 - 4.5) * K, 203.5 * K, (x0 + 4.5) * K, 212.5 * K], fill=INK + (255,))
    part(slab(size, 76, 34, 224, 104, 24), "ff9a3d", "ee6a1c", 34, 104)
    return im.resize(size, Image.LANCZOS)


if __name__ == "__main__":
    sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    sheet.paste(bar(), (0, 0))
    sheet.paste(hot(), (0, 210))
    sheet.paste(glove(False), (0, 420))
    sheet.paste(glove(True), (310, 420))
    sheet.save(ROOT + "/assets/images/Dial.png")
