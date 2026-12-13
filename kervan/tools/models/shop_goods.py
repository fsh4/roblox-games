# The 8 SUPPLIES goods on the stall shelves, LihFolk brick pipeline. Shapes are written in R=16 units (2.5/16 = 0.156
# studs) and built at R=24 (0.104-stud bricks, see Fine).
# Each item is its own GLB (one cell of 16 x 16 x 16 fine bricks = 2.5 studs), x/z centred, standing on y=0,
# front = -z. Shelf slots are 2.08 studs wide and 2.08 studs high, so items stay inside |x|,|z| <= 6 and y <= 12.
# Run: LIHFOLK_SCRIPTS=<skill>/scripts OUT=<dir> python shop_goods.py -- [id ...]
import os, sys
import numpy as np
sys.path.insert(0, os.environ.get('LIHFOLK_SCRIPTS', ''))
from bld import Grid, hx

OUT = os.environ.get('OUT', os.path.dirname(os.path.abspath(__file__)))
ONLY = [a for a in sys.argv[1:] if a != '--']

LEATHER, LEATHERD, LEATHERL = '8c5a34', '5e3a22', 'b07848'
BURLAP, BURLAPD, GRAIN = 'c8a878', '9c7c50', 'e8c870'
ROPE, ROPED = 'd2ae6c', 'a07c44'
WOOD, WOODD = '865838', '5c3a26'
LINEN, LINEND, MADDER = 'f2ead6', 'cfc4aa', 'b6382c'
IRON, IROND, STEEL = '6c6c74', '45454c', 'a8acb4'
BRASS, BRASSL, BRASSD = 'd29e3e', 'f8d47a', '8a5c20'
TEAL, COBALT, SAFF, INK = '22a6b0', '345eb4', 'e6a42a', '281e1c'


def col(c):
    return hx(c) if isinstance(c, str) else np.asarray(c, float)


def paint(fn_or_c):
    if callable(fn_or_c):
        return fn_or_c
    return col(fn_or_c)


def bands(axis_val, step, a, b):
    return np.where((np.floor(axis_val) % step == 0)[..., None], col(a), col(b))


def r2(X, Z, cx=0, cz=0):
    return (X - cx) ** 2 + (Z - cz) ** 2


def water(g):
    def body(X, Y, Z):
        r = 4.6 - .9 * ((Y - 4.5) / 4.5) ** 2
        return (r2(X, Z * 1.25) < r * r) & (Y > 0) & (Y < 9)
    g.fshape(body, lambda X, Y, Z: col(LEATHER) * (.86 + .14 * np.clip(Y / 8, 0, 1))[..., None] + .05 * np.sin(X * 2 + Y)[..., None])
    def seam(X, Y, Z):
        return (np.abs(X) < .6) & (r2(X, Z * 1.25) < 4.7 ** 2) & (Y > .5) & (Y < 8.6) & (Z < -2)
    g.fshape(seam, LEATHERD)
    g.fshape(lambda X, Y, Z: (r2(X, Z) < 1.9 ** 2) & (Y > 8) & (Y < 10.5), LEATHERD)
    g.fshape(lambda X, Y, Z: (r2(X, Z) < 2.3 ** 2) & (Y > 9) & (Y < 10), BRASS)
    g.fshape(lambda X, Y, Z: (r2(X, Z) < 1.4 ** 2) & (Y > 10) & (Y < 12), WOOD)
    def strap(X, Y, Z):
        u = np.sqrt((X) ** 2 + (Y - 6.5) ** 2)
        return (np.abs(u - 5.4) < .6) & (np.abs(Z) < 1) & (Y > 6)
    g.fshape(strap, MADDER)
    g.fshape(lambda X, Y, Z: (np.abs(Y - 3) < .6) & (r2(X, Z * 1.25) < 4.9 ** 2) & (r2(X, Z * 1.25) > 3.8 ** 2), TEAL)


def feed(g):
    def sack(X, Y, Z):
        r = 4.8 + .5 * np.sin(Y * .7) - np.clip(Y - 7, 0, 9) * .7
        return (r2(X, Z * 1.15) < r * r) & (Y > 0) & (Y < 10)
    g.fshape(sack, lambda X, Y, Z: np.where(((np.floor(X) + np.floor(Y)) % 2 == 0)[..., None], col(BURLAP), col(BURLAPD) * 1.1))
    g.fshape(lambda X, Y, Z: (r2(X, Z) < 3.4 ** 2) & (Y > 9) & (Y < 10.5), GRAIN)
    g.fshape(lambda X, Y, Z: (r2(X, Z) < 2.4 ** 2) & (Y > 10) & (Y < 11), lambda X, Y, Z: np.where(((np.floor(X) * 3 + np.floor(Z)) % 4 == 0)[..., None], col('fff0b0'), col(GRAIN)))
    g.fshape(lambda X, Y, Z: (np.abs(Y - 8.2) < .6) & (r2(X, Z * 1.15) < 4.3 ** 2) & (r2(X, Z * 1.15) > 3.2 ** 2), MADDER)
    def stamp(X, Y, Z):
        return (Z < -3.4) & (np.abs(X) + np.abs(Y - 4.5) < 2.2) & (r2(X, Z * 1.15) < 5.6 ** 2)
    g.fshape(stamp, lambda X, Y, Z: np.where((np.abs(X) + np.abs(Y - 4.5) < 1.1)[..., None], col(SAFF), col(COBALT)))
    for (x, z) in ((-5.5, -3), (5, -4), (-4, -5.3)):
        g.fshape(lambda X, Y, Z, x=x, z=z: (r2(X, Z, x, z) < .7) & (Y < 1), GRAIN)


def rope(g):
    def coil(X, Y, Z):
        rr = np.sqrt(r2(X, Z))
        hit = np.zeros(X.shape, bool)
        for i, y in enumerate((.9, 2.5, 4.1, 5.7)):
            big = 3.7 - .25 * i
            hit |= (rr - big) ** 2 + (Y - y) ** 2 < .95 ** 2
        return hit
    def twist(X, Y, Z):
        a = np.arctan2(Z, X)
        k = np.floor(a * 3 + Y * 1.3) % 2
        return np.where((k == 0)[..., None], col(ROPE), col(ROPED)) * (.9 + .1 * np.clip(Y / 6, 0, 1))[..., None]
    g.fshape(coil, twist)
    for a in (.5, 2.6, 4.7):
        g.fshape(lambda X, Y, Z, a=a: (np.abs(((np.arctan2(Z, X) - a + np.pi) % (2 * np.pi)) - np.pi) < .12) & (np.abs(np.sqrt(r2(X, Z)) - 3.4) < 1.5) & (Y > 0) & (Y < 6.8), MADDER)
    def tail(X, Y, Z):
        t = np.clip((X - 2) / 4, 0, 1)
        return (X > 2) & (X < 6) & ((Y - (6 - 5.5 * t)) ** 2 + (Z + 3.2 + .8 * t) ** 2 < .8)
    g.fshape(tail, ROPE)
    g.fshape(lambda X, Y, Z: (r2(X, Z, 6, -4) < 1.0) & (Y < 1.2), ROPED)


def torch(g):
    def handle(X, Y, Z):
        cx = (Y - 6) * .28
        return (r2(X - cx, Z) < 1.0 ** 2) & (Y > 0) & (Y < 8)
    g.fshape(handle, lambda X, Y, Z: bands(Y, 3, WOODD, WOOD))
    def wrap(X, Y, Z):
        cx = (Y - 6) * .28
        return (r2(X - cx, Z) < 1.9 ** 2) & (Y > 6.5) & (Y < 10)
    g.fshape(wrap, lambda X, Y, Z: np.where(((np.floor(Y) + np.floor(X - Z)) % 3 == 0)[..., None], col(LINEND), col('7a6a54')))
    g.fshape(lambda X, Y, Z: (r2(X - (Y - 6) * .28, Z) < 2.1 ** 2) & (np.abs(Y - 7) < .5), IRON)
    def flame(X, Y, Z):
        cx = 1.4 + (Y - 10) * .15
        r = 1.8 * np.clip(1 - (Y - 10) / 5, 0, 1) + .2 * np.sin(Y * 2)
        return (r2(X - cx, Z) < r * r) & (Y > 10) & (Y < 15)
    g.fshape(flame, '000000', 2)
    g.fshape(lambda X, Y, Z: (np.abs(Y - .5) < .5) & (r2(X + 1.6, Z) < 2.4 ** 2), IROND)


def bandage(g):
    def roll(cx, cz, h, r):
        g.fshape(lambda X, Y, Z: (r2(X, Z, cx, cz) < r * r) & (Y > 0) & (Y < h),
                 lambda X, Y, Z: np.where((np.sqrt(r2(X, Z, cx, cz)) < r - .8)[..., None], col(LINEND), col(LINEN)) * (.94 + .06 * np.sin(Y * 3))[..., None])
        g.fshape(lambda X, Y, Z: (r2(X, Z, cx, cz) < .5) & (Y > 0) & (Y < h + .1), '9a8c70')
    def box(X, Y, Z):
        return (np.abs(X) < 5) & (np.abs(Z) < 3.5) & (Y > 0) & (Y < 3)
    g.fshape(box, WOOD)
    g.fshape(lambda X, Y, Z: (np.abs(X) < 4.3) & (np.abs(Z) < 2.8) & (Y > 2) & (Y < 3.1), WOODD)
    g.fshape(lambda X, Y, Z: (np.abs(X) < 1.6) & (np.abs(Y - 1.5) < .5) & (Z < -3.4) & (Z > -3.8), MADDER)
    g.fshape(lambda X, Y, Z: (np.abs(X) < .5) & (np.abs(Y - 1.5) < 1.2) & (Z < -3.4) & (Z > -3.8), MADDER)
    roll(-2, 0, 7, 2.2); roll(2.3, .5, 5.5, 1.9)
    g.fshape(lambda X, Y, Z: (np.abs(X + 2) < 2.3) & (Y > 7) & (Y < 7.6) & (np.abs(Z) < .6), MADDER)


def shovel(g):
    t = -.55                                                              # tilt: leans back over the shelf
    def along(X, Y, Z):
        return X, Y * np.cos(t) - Z * np.sin(t), Y * np.sin(t) + Z * np.cos(t)
    def blade(X, Y, Z):
        x, y, z = along(X, Y, Z)
        w = 3.8 - np.clip(1.6 - y, 0, 9) * 1.4
        return (np.abs(x) < w) & (y > 0) & (y < 6) & (np.abs(z + .2 * (x / 3) ** 2) < .55)
    g.fshape(blade, lambda X, Y, Z: np.where((along(X, Y, Z)[1] < 1.2)[..., None], col(STEEL), col(IRON)))
    def socket(X, Y, Z):
        x, y, z = along(X, Y, Z)
        return (x * x + z * z < 1.0) & (y > 5.5) & (y < 8)
    g.fshape(socket, IROND)
    def shaft(X, Y, Z):
        x, y, z = along(X, Y, Z)
        return (x * x + z * z < .55) & (y > 6) & (y < 13.5)
    g.fshape(shaft, lambda X, Y, Z: bands(along(X, Y, Z)[1], 4, WOODD, WOOD))
    def grip(X, Y, Z):
        x, y, z = along(X, Y, Z)
        return (np.abs(x) < 2.2) & (np.abs(y - 13.8) < .6) & (np.abs(z) < .7)
    g.fshape(grip, WOODD)
    g.fshape(lambda X, Y, Z: (np.abs(along(X, Y, Z)[0]) < 1.1) & (np.abs(along(X, Y, Z)[1] - 9) < .7) & (along(X, Y, Z)[0] ** 2 + along(X, Y, Z)[2] ** 2 < 1.1), MADDER)


def padlock(g):
    def body(X, Y, Z):
        return (np.abs(X) < 3.6) & (Y > 0) & (Y < 6) & (np.abs(Z) < 1.6) & ((np.abs(X) < 3) | (Y > .6) & (Y < 5.4))
    g.fshape(body, lambda X, Y, Z: np.where(((np.abs(X) > 3) | (Y < 1) | (Y > 5))[..., None], col(BRASS), col(IRON)))
    def shackle(X, Y, Z):
        u = np.sqrt(X ** 2 + (Y - 6) ** 2)
        return (np.abs(u - 2.4) < .7) & (Y > 5.5) & (np.abs(Z) < .7)
    g.fshape(shackle, STEEL)
    g.fshape(lambda X, Y, Z: (np.abs(X) < 1.3) & (np.abs(Y - 3) < 1.5) & (Z < -1.5) & (Z > -2.1), BRASSL)
    g.fshape(lambda X, Y, Z: (np.abs(X) < .4) & (Y > 1.8) & (Y < 3.6) & (Z < -1.9) & (Z > -2.3), INK)
    g.fshape(lambda X, Y, Z: (r2(X, Y, 0, 3.6) < .45) & (Z < -1.9) & (Z > -2.3), INK)
    for x in (-2.6, 2.6):
        g.fshape(lambda X, Y, Z, x=x: (r2(X, Y, x, 4.6) < .3) & (Z < -1.5) & (Z > -2), BRASSL)
    def key(X, Y, Z):
        return ((np.abs(Y - .45) < .45) & (X > 3.6) & (X < 7) & (np.abs(Z + 2.5) < .5)) | ((r2(X, Z, 6.8, -2.5) < 1.4) & (r2(X, Z, 6.8, -2.5) > .3) & (Y < .9))
    g.fshape(key, BRASSD)


def bell(g):
    def prof(Y):
        return 1.7 + 2.5 * np.clip(1 - Y / 8, 0, 1) ** 1.6
    def shell(X, Y, Z):
        r = prof(Y)
        return (r2(X, Z) < r * r) & (r2(X, Z) > (r - 1.1) ** 2) & (Y > .6) & (Y < 8)
    g.fshape(shell, lambda X, Y, Z: np.where((np.floor(Y) % 3 == 1)[..., None], col(BRASSD), col(BRASS)) * (.9 + .15 * np.clip((-X - Z) / 5, 0, 1))[..., None])
    g.fshape(lambda X, Y, Z: (r2(X, Z) < 4.6 ** 2) & (r2(X, Z) > 3.3 ** 2) & (Y > 0) & (Y < .9), BRASSL)
    g.fshape(lambda X, Y, Z: (r2(X, Z) < 1.9 ** 2) & (Y > 7.5) & (Y < 8.6), BRASSL)
    g.fshape(lambda X, Y, Z: (r2(X, Z) < .6) & (Y > .5) & (Y < 8), IROND)
    g.fshape(lambda X, Y, Z: (r2(X, Z) + (Y - 1.2) ** 2 < 1.3), IROND)
    def loop(X, Y, Z):
        u = np.sqrt(X ** 2 + (Y - 9) ** 2)
        return (np.abs(u - 1.3) < .5) & (Y > 8.5) & (np.abs(Z) < .7)
    g.fshape(loop, BRASSD)
    def strap(X, Y, Z):
        return (np.abs(X + .3 * (Y - 11)) < 1.3) & (Y > 10) & (Y < 12.8) & (np.abs(Z) < .7)
    g.fshape(strap, lambda X, Y, Z: np.where((np.floor(Y) % 2 == 0)[..., None], col(MADDER), col(SAFF)))
    for a in range(8):
        ang = a * np.pi / 4 + .3
        g.fshape(lambda X, Y, Z, ang=ang: (r2(X, Z, prof(3.2) * np.cos(ang), prof(3.2) * np.sin(ang)) < .5) & (np.abs(Y - 3.2) < .55), TEAL)


ITEMS = {'water': water, 'feed': feed, 'rope': rope, 'torch': torch, 'bandage': bandage,
         'shovel': shovel, 'padlock': padlock, 'bell': bell}

class Fine:
    # shapes are written in R=16 bricks; built at R=16*S so the same item gets S times the bricks per side
    S = 1.5

    def __init__(self):
        self.g = Grid(1, 1, 1, R=int(16 * self.S))

    def fshape(self, fn, c, k=1):
        S = self.S
        cc = (lambda X, Y, Z: c(X / S, Y / S, Z / S)) if callable(c) else c
        self.g.fshape(lambda X, Y, Z: fn(X / S, Y / S, Z / S), cc, k)


for name, fn in ITEMS.items():
    if ONLY and name not in ONLY:
        continue
    f = Fine()
    fn(f)
    g = f.g
    g.export('Good_' + name, OUT, glow={2: hx('ffb04a')})
