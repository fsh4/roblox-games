"""The two lobby stands. White frame, one strong colour each, big letters; the topper is its own mesh so it can move."""
import numpy as np

from vox import Model, mul, pack

NAVY, WHITE, CREAM = "1d2150", "ffffff", "fff3d6"
SHOPPINK, SELLBLUE, GOLD = "ff3d9a", "2b8cff", "ffc928"
FONT = dict(
    S=(".XXXX", "XX...", "XX...", ".XXX.", "...XX", "...XX", "XXXX."),
    H=("XX.XX", "XX.XX", "XX.XX", "XXXXX", "XX.XX", "XX.XX", "XX.XX"),
    O=(".XXX.", "XX.XX", "XX.XX", "XX.XX", "XX.XX", "XX.XX", ".XXX."),
    P=("XXXX.", "XX.XX", "XX.XX", "XXXX.", "XX...", "XX...", "XX..."),
    E=("XXXXX", "XX...", "XX...", "XXXX.", "XX...", "XX...", "XXXXX"),
    L=("XX...", "XX...", "XX...", "XX...", "XX...", "XX...", "XXXXX"),
)
HAND = ("....XX.XX.....", ".XX.XX.XX.....", ".XX.XX.XX.XX..", ".XX.XX.XX.XX..", ".XX.XX.XX.XX..", ".XXXXXXXXXX.XX", ".XXXXXXXXXX.XX", ".XXXXXXXXXXXXX", ".XXXXXXXXXXXX.", ".XXXXXXXXXXX..", "..XXXXXXXXX...")
MITT = ("..XXXX...", ".XXXXXX..", ".XXXXXX..", ".XXXXXX.X", ".XXXXXXXX", ".XXXXXXXX", ".XXXXXX..")
PAW = ("...XX.XX...", "...XX.XX...", "XX.XX.XX.XX", "XX.......XX", "XX.XXXXX.XX", "..XXXXXXX..", ".XXXXXXXXX.", ".XXXXXXXXX.", "..XXX.XXX..")


def pic(u, v, rows, cx, y0, k=1):
    w, h = len(rows[0]), len(rows)
    a = np.floor((u - cx) / k + w / 2).astype(int)
    b = h - 1 - np.floor((v - y0) / k).astype(int)
    grid = np.array([[c == "X" for c in r] for r in rows])
    return (a >= 0) & (a < w) & (b >= 0) & (b < h) & grid[np.clip(b, 0, h - 1), np.clip(a, 0, w - 1)]


def grow(k):
    """one brick wider in the picture plane"""
    out = k.copy()
    for ax in (0, 1):
        out |= np.roll(k, 1, ax) | np.roll(k, -1, ax)
    return out


def rounded(p, w, y0, y1, r):
    """rounded rectangle seen from the front"""
    x = np.maximum(p.A - (w - r), 0)
    y = np.maximum(np.maximum(y0 + r - p.Y, p.Y - (y1 - r)), 0)
    return (p.A < w) & (p.Y > y0) & (p.Y < y1) & (x * x + y * y < r * r)


def sign(p, word, c):
    """white plate, coloured rim, navy letters: read from the other side of the lobby"""
    front = (p.Z > -21) & (p.Z < -16)
    p.put(rounded(p, 30, 38, 60, 5) & front, mul(c, .72))
    p.put(rounded(p, 29, 39, 59, 4) & front & (p.Z < -17), c)
    p.put(rounded(p, 27, 41, 57, 3) & (p.Z > -22) & (p.Z < -17), WHITE, True)
    k = np.zeros(p.v.shape, bool)
    for i, ch in enumerate(word):
        k |= pic(-p.X, p.Y, FONT[ch], -18 + i * 12, 42, 2)
    p.put(k & (p.Z > -23) & (p.Z < -21), NAVY, True)
    for s in (1, -1):
        p.put(p.box(min(s * 14, s * 17), max(s * 14, s * 17), 34, 42, -17, -12), WHITE)
    p.put(p.box(-5, 5, 34, 61, -14, -6), WHITE)
    p.paint(p.box(-5, 5, 34, 61, -14, -6) & (p.Y > 59), c)


def stand(name, word, c, wall, roof, goods):
    dark, pale = mul(c, .78), "fdf6ff"

    def f():
        m = Model(name, .5)
        p = m.part("Mesh", (-32, 0, -25), (32, 62, 20))
        slab = (p.A < 27) & (np.abs(p.Z) < 18) & (p.A + np.abs(p.Z) < 41)
        p.put(slab & (p.Y < 1), dark)
        p.put(slab & (p.Y < 2) & (p.Y > 1), pale)
        p.paint(slab & (p.Y > 1) & (p.A + np.abs(p.Z) > 38), c)
        # back room
        planks = np.where(np.floor((p.X + 60) / 5) % 2 == 0, pack(wall), pack(mul(wall, .93)))
        p.put(p.box(-23, 23, 2, 36, 14, 17), planks)
        side = np.where(np.floor((p.Z + 60) / 5) % 2 == 0, pack(c), pack(mul(c, .92)))
        for s in (1, -1):
            a, b = min(s * 20, s * 23), max(s * 20, s * 23)
            p.put(p.box(a, b, 2, 36, 0, 14), side)
            p.put(p.box(a, b, 34, 36, 0, 14), WHITE)
            p.put(p.box(a, b, 2, 4, 0, 14), WHITE)
            # front post: white with a spiral
            a, b = min(s * 20, s * 24), max(s * 20, s * 24)
            post = p.box(a, b, 2, 36, -16, -12)
            p.put(post, WHITE)
            p.paint(post & (np.floor((p.Y + p.X * s + p.Z) / 4) % 2 == 0), c)
            p.put(p.box(a - 1, b + 1, 2, 5, -17, -11), dark)
            p.put(p.box(a - 1, b + 1, 33, 36, -17, -11), dark)
        # counter: coloured front, white frame, round badge
        p.put(p.box(-19, 19, 2, 10, -14, -8), c)
        p.paint(p.box(-19, 19, 2, 10, -14, -13) & (np.floor((p.X + 60) / 4) % 2 == 0), mul(c, .9))
        p.put(p.box(-19, 19, 2, 4, -15, -8), WHITE)
        p.put(p.box(-20, 20, 10, 12, -16, -6), WHITE)
        p.paint(p.box(-20, 20, 10, 11, -16, -6), "d8def0")
        roof(p, c)
        goods(p)
        sign(p, word, c)
        return m
    return f


def cloth(p, c, top, w):
    st = np.floor((p.X + 60) / w) % 2
    k = (p.Y < top) & (p.Y > top - 2.5) & (p.A < 28) & (p.Z > -21) & (p.Z < 18)
    p.put(k, np.where(st == 0, pack(c), pack(WHITE)))
    # scallops along the front
    u = np.abs((p.X + 60) % w - w / 2)
    lip = np.floor(top[:, :, :]).min()
    p.put((p.A < 28) & (p.Z > -22) & (p.Z < -20) & (p.Y < lip + 1) & (p.Y > lip - 4 + (u > w / 2 - 1) * 2 + (u > w / 2 - 2) * 1), np.where(st == 0, pack(mul(c, .88)), pack("e9edf8")))


def barrel(p, c):
    z = (np.floor(p.Z) + 2) / 21
    cloth(p, c, 34 + np.floor(9 * np.sqrt(np.clip(1 - z * z, 0, 1))), 8)


def slope(p, c):
    cloth(p, c, 35 + np.floor((np.floor(p.Z) + 21) / 4), 8)


def mitt(p, x, y, c, z0=8, z1=12):
    """a glove on a white cuff"""
    k = (p.Z > z0) & (p.Z < z1)
    p.put(pic(-p.X, p.Y, MITT, -x + .5, y + 2) & k, c)
    p.put((np.abs(p.X - x) < 4) & (p.Y > y) & (p.Y < y + 3) & (p.Z > z0 - 1) & (p.Z < z1 + 1), WHITE)


def gloves(p):
    for s in (1, -1):
        for y in (12, 24):
            p.put(p.box(min(s * 10, s * 20), max(s * 10, s * 20), y - 2, y, 6, 14), WHITE)
    for x, y, c in ((-16, 12, "ff8a1f"), (15, 12, "2fb4ff"), (-16, 24, "7dff2a"), (15, 24, "ffd21f")):
        mitt(p, x, y, c)
    mitt(p, -14, 12, "a64dff", -13, -9)
    mitt(p, 13, 12, "28d9c0", -13, -9)


def stack(p, x, z, h, r=2.6):
    q = np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2)
    k = (q < r) & (p.Y > 12) & (p.Y < 12 + h)
    p.put(k, GOLD, True)
    p.paint(k & (np.floor(p.Y) % 2 == 0), "f0a510", True)


def bag(p, x, y, z, r, c="c98a4b"):
    q = np.sqrt((p.X - x) ** 2 + ((p.Y - y - r * .8) * 1.1) ** 2 + (p.Z - z) ** 2)
    p.put((q < r) & (p.Y > y), c)
    t = np.sqrt((p.X - x) ** 2 + (p.Z - z) ** 2)
    top = y + r * 1.6
    p.put((t < r * .45) & (p.Y > top) & (p.Y < top + 2), "ffd21f")
    p.put((t < r * .7) & (p.Y > top + 2) & (p.Y < top + 4), mul(c, 1.12))


def money(p):
    for x, z, h in ((-16, -11, 5), (-11, -11, 3), (14, -11, 6), (16, -8.6, 2)):
        stack(p, x, z, h)
    for s in (1, -1):
        p.put(p.box(min(s * 10, s * 20), max(s * 10, s * 20), 22, 24, 6, 14), WHITE)
        bag(p, s * 15, 24, 10, 4.6)
    bag(p, 15, 2, 7, 6)
    bag(p, -15, 2, 7, 6)
    for s in (1, -1):
        bag(p, s * 24, 2, -8, 3.4)


def hand():
    """the glove on top of the shop"""
    m = Model("TopHand", .5)
    p = m.part("Mesh", (-18, 0, -6), (18, 34, 6), (0, 0, 0))
    k = pic(-p.X, p.Y, HAND, 0, 7, 2)
    z = np.abs(p.Z) < 4
    fat = grow(grow(k))
    p.put(fat & z & (p.Y > 4), WHITE)
    p.put(k & (np.abs(p.Z) < 5), SHOPPINK)
    p.paint(k & (p.Y < 12), mul(SHOPPINK, .84))
    p.put((np.abs(p.X - 3) < 12) & (p.Y < 7) & (np.abs(p.Z) < 6), WHITE)
    p.paint((np.abs(p.X - 3) < 12) & (p.Y < 4) & (p.Y > 2), "7a3df0")
    return m


def coin():
    """the coin on top of the sell stand"""
    m = Model("TopCoin", .5)
    p = m.part("Mesh", (-16, 0, -5), (16, 32, 5), (0, 0, 0))
    r = np.sqrt(p.X ** 2 + (p.Y - 16) ** 2)
    p.put((r < 15.5) & (np.abs(p.Z) < 3), "f0a510", True)
    p.put((r < 13) & (np.abs(p.Z) < 2), GOLD, True)
    p.cut((r < 13) & (np.abs(p.Z) > 2))
    p.put(pic(p.X, p.Y, PAW, 0, 8, 2) & (np.abs(p.Z) < 3), "fff6c4", True)
    return m


ALL = dict(
    ShopGloves=stand("ShopGloves", "SHOP", SHOPPINK, "7a3df0", barrel, gloves),
    ShopTrade=stand("ShopTrade", "SELL", SELLBLUE, "ffcf4a", slope, money),
    TopHand=hand, TopCoin=coin,
)
