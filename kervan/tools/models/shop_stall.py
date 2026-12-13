# Lobby SUPPLIES stall, LihFolk brick pipeline (bld.Grid), R=6: one fine brick = 2.5/6 = 0.4167 studs.
# Coordinates in fine bricks: x right, y up, z back, front = -z. The game places anchors from the same numbers
# (src/shared/ShopLayout.luau): floor top y=2, merchant on the step at z=-2 (top y=4), shelves top y=11 and y=17,
# slots x=-7.5/-2.5/2.5/7.5 at z=7.5, station (where the buyer stands) z=-16.
# Run: LIHFOLK_SCRIPTS=<skill>/scripts python shop_stall.py --
import os, sys
import numpy as np
sys.path.insert(0, os.environ.get('LIHFOLK_SCRIPTS', ''))
from bld import Grid, hx

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.environ.get('OUT', HERE)

SAND, SANDL, SANDD = 'e2be86', 'f2d8a8', 'b88a5c'
WOODD, WOODM, WOODL = '5c3a26', '865838', 'b07a50'
TEAL, TEALD, COBALT = '22a6b0', '127080', '345eb4'
MADDER, MADDERD, SAFF, SAFFL = 'b6382c', '7c2220', 'e6a42a', 'f8d06e'
BRASS, BRASSL, BRASSD = 'd29e3e', 'f8d47a', '8a5c20'
CREAM, INK, IRON = 'f2e6cc', '281e1c', '6c6c74'
GLOW = {2: hx('ffb85c')}

g = Grid(10, 8, 8, R=6)                       # 60 x 48 x 48 fine bricks


def shade(c, m):
    return np.clip(hx(c) * m, 0, 1)


def B(x0, x1, y0, y1, z0, z1, c, k=1):
    x0, x1, y0, y1, z0, z1 = (int(np.floor(v)) for v in (x0, x1, y0, y1, z0, z1))
    g.fbox(x0, x1, y0, y1, z0, z1, c if not isinstance(c, str) else hx(c), k)


def shape(fn, c, k=1):
    g.fshape(fn, c, k)


# ---------------- plinth: two sandstone courses, running bond, teal tile band on the front riser
for y in (0, 1):
    for x in range(-15, 15, 4):
        off = 2 if y else 0
        for xs in (x - off, ):
            x0, x1 = max(xs, -15), min(xs + 4, 15)
            if x0 >= x1:
                continue
            m = 1 + .06 * np.sin(x * 1.7 + y * 2.3)
            B(x0, x1, y, y + 1, -12, 12, shade(SAND, m))
            B(x0, x0 + 1, y, y + 1, -12, -11, shade(SANDD, .95))     # vertical mortar seams on the front
    B(-15, 15, y, y + 1, -12, -11, shade(SAND, .97 if y else .9))
for x in range(-15, 15, 2):                    # tile band: alternating teal / cream diamonds read as checks
    B(x, x + 1, 1, 2, -13, -12, TEAL if (x // 2) % 2 else CREAM)
    B(x + 1, x + 2, 1, 2, -13, -12, CREAM if (x // 2) % 2 else TEAL)
B(-15, 15, 0, 1, -13, -12, SANDD)
B(-16, 16, 2, 3, -13, 13, SANDL)               # top lip of the plinth (floor edge)
B(-15, 15, 2, 3, -12, 12, shade(WOODL, .92))   # plank floor
for x in range(-15, 15, 3):
    B(x, x + 1, 2, 3, -12, 12, shade(WOODM, .95))
B(-7, 7, 0, 1, -16, -13, SAND); B(-6, 6, 1, 2, -15, -13, SANDL)   # two front steps
B(-7, 7, 0, 1, -16, -15, SANDD)

# ---------------- carved posts (twisted look), stone bases, brass rings, capitals
def post(px, pz, top=31):
    B(px - 2, px + 2, 3, 4, pz - 2, pz + 2, SANDD)
    for y in range(4, top):
        for i, (dx, dz) in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
            c = WOODM if (y + i) % 4 < 2 else WOODD
            B(px - 1 + dx, px + dx, y, y + 1, pz - 1 + dz, pz + dz, c)
    for y in (11, 21):
        B(px - 2, px + 2, y, y + 1, pz - 2, pz + 2, BRASS)
    B(px - 2, px + 2, top - 1, top, pz - 2, pz + 2, WOODD); B(px - 2, px + 2, top, top + 1, pz - 2, pz + 2, BRASSD)


for px in (-13, 13):
    post(px, -11, 31)
    post(px, 10, 34)

# ---------------- counter: framed panels with tile diamonds, top slab, kilim runner hanging over the front
B(-11, 11, 3, 9, -10, -5, WOODM)
B(-11, 11, 3, 4, -10, -5, WOODD); B(-11, 11, 8, 9, -10, -5, WOODD)
for xc in (-7, 0, 7):
    def dia(X, Y, Z, xc=xc):
        return (np.abs(X - xc) + np.abs(Y - 6) <= 2.6) & (Z > -10) & (Z < -9)
    def diac(X, Y, Z, xc=xc):
        d = np.abs(X - xc) + np.abs(Y - 6)
        return np.where((d < 1.2)[..., None], hx(SAFFL), np.where((d < 2.0)[..., None], hx(TEAL), hx(CREAM)))
    shape(dia, diac)
for x in (-11, -4, 3, 10):
    B(x, x + 1, 3, 9, -11, -10, WOODD)                              # stiles between panels
B(-11, 11, 3, 4, -11, -10, WOODD); B(-11, 11, 8, 9, -11, -10, WOODD)
B(-12, 12, 9, 10, -11, -4, WOODL)                                   # top slab
B(-12, 12, 9, 10, -11, -10, shade(WOODL, .85))
for x in range(-8, 8):                                              # kilim runner on the top and over the edge
    stripe = (x + 8) % 8
    c = MADDER if stripe in (0, 1, 6, 7) else (SAFF if stripe in (2, 5) else COBALT)
    B(x, x + 1, 10, 11, -11, -5, shade(c, 1.0))
    for y in range(5, 10):
        cc = c if (y + x) % 3 else shade(c, .75)
        B(x, x + 1, y, y + 1, -12, -11, cc)
    if x % 2 == 0:
        B(x, x + 1, 4, 5, -12, -11, CREAM)                          # fringe
B(-8, 8, 10, 11, -9, -8, CREAM)                                     # pale band across the runner
# small brass balance scale (right) with two pans, kept low so the shelves stay in view
B(6, 9, 11, 12, -9, -7, BRASSD)
B(7, 8, 12, 15, -8, -7, BRASS)
B(4, 11, 15, 16, -8, -7, BRASSL)
for sx in (4, 10):
    B(sx, sx + 1, 13, 15, -8, -7, IRON)
    B(sx - 1, sx + 2, 12, 13, -9, -6, BRASS)
# coin dish + coin stacks (left)
B(-10, -5, 11, 12, -9, -6, BRASSD); B(-9, -6, 12, 13, -9, -6, BRASSL)
for (cx, h) in ((-4, 3), (-3, 2)):
    B(cx, cx + 1, 11, 11 + h, -8, -7, 'd8d8e0')
# ledger (open book) at the centre
B(-2, 2, 11, 12, -9, -6, CREAM); B(-2, 2, 11, 12, -9, -8, shade(CREAM, .8)); B(0, 1, 11, 12, -9, -6, MADDERD)

# ---------------- merchant step with trap door (he rises out of it)
B(-5, 5, 3, 4, -5, 1, WOODM)
B(-3, 3, 3, 4, -4, 0, INK)
B(-3, 3, 3, 4, -4, -3, WOODD); B(-3, 3, 3, 4, -1, 0, WOODD)

# ---------------- back wall (planks), hanging rug, two shelves on carved brackets
for y in range(3, 31):
    c = shade(WOODM, .78) if y % 3 == 0 else shade(WOODM, 1 + .04 * np.sin(y))
    B(-12, 12, y, y + 1, 10, 11, c)
for y0s in (10, 16):
    B(-12, 12, y0s, y0s + 1, 5, 10, WOODL)
    B(-12, 12, y0s, y0s + 1, 5, 6, shade(WOODL, .82))
    B(-12, 12, y0s + 1, y0s + 2, 5, 6, BRASS)                       # brass lip
    for bx in (-11, 0, 10):
        for i in range(3):
            B(bx, bx + 1, y0s - 1 - i, y0s - i, 7 + i, 10, WOODD)    # stepped bracket
def rug(X, Y, Z):
    return (np.abs(X) < 10) & (Y > 20) & (Y < 30) & (Z > 9) & (Z < 10)
def rugc(X, Y, Z):
    u, v = np.abs(X), np.abs(Y - 25)
    border = (u > 8) | (v > 4)
    medal = (u * .7 + v) < 3.4
    ring = ((u * .7 + v) >= 3.4) & ((u * .7 + v) < 4.4)
    c = np.where(border[..., None], hx(SAFF), hx(MADDER))
    c = np.where(ring[..., None], hx(CREAM), c)
    c = np.where(medal[..., None], hx(COBALT), c)
    c = np.where(((u < 1) & (v < 1))[..., None], hx(SAFFL), c)
    return c
shape(rug, rugc)
for x in range(-9, 10, 2):
    B(x, x + 1, 20, 21, 9, 10, CREAM)                               # rug fringe

# ---------------- side lattice screens (mashrabiya) between the posts
def lattice(X, Y, Z):
    side = (np.abs(X) > 12) & (np.abs(X) < 13)
    inz = (Z > -9) & (Z < 9) & (Y > 3) & (Y < 26)
    holes = ((np.floor(Y) % 3 == 1) & (np.floor(Z) % 3 == 1))
    return side & inz & ~holes
shape(lattice, lambda X, Y, Z: np.where(((np.floor(Y) + np.floor(Z)) % 6 == 0)[..., None], hx(BRASSD), hx(WOODD)))
for sx in (-13, 12):
    B(sx, sx + 1, 3, 4, -9, 9, WOODD); B(sx, sx + 1, 25, 26, -9, 9, WOODD)

# ---------------- beams + striped canopy sloping to the front, scalloped valance with brass tassels
B(-15, 15, 30, 32, -12, -10, WOODD)
B(-15, 15, 33, 35, 9, 11, WOODD)
for z in range(-14, 13):
    y = 32 + int(round((z + 14) * 4 / 26))
    for x in range(-17, 17):
        c = SAFF if ((x + 17) // 3) % 2 == 0 else CREAM
        B(x, x + 1, y, y + 1, z, z + 1, shade(c, .95 if (z % 4 == 0) else 1.0))
for x in range(-17, 17):                                            # valance with scallops
    c = SAFF if ((x + 17) // 3) % 2 == 0 else CREAM
    j = (x + 17) % 3
    low = 28 if j == 1 else 29
    B(x, x + 1, low, 32, -15, -14, shade(c, .92))
for x in range(-17, 18, 3):
    B(x, x + 1, 26, 28, -15, -14, BRASS); B(x, x + 1, 25, 26, -15, -14, MADDER)

# ---------------- sign board over the front (text is drawn in game), brass frame with corner scrolls
B(-9, 9, 34, 41, -14, -13, BRASSD)
B(-8, 8, 35, 40, -15, -14, WOODD)
for (x, y) in ((-10, 34), (9, 34), (-10, 40), (9, 40)):
    B(x, x + 1, y, y + 1, -14, -13, BRASSL)
B(-1, 1, 41, 43, -14, -13, BRASS); B(-2, 2, 43, 44, -14, -13, BRASSL)     # crest knob holder
B(-1, 1, 44, 45, -14, -13, BRASS)

# ---------------- hanging lanterns at the two front posts (cage, cap, glow inside)
def lantern(cx, cz, top):
    B(cx, cx + 1, top - 3, top, cz, cz + 1, IRON)                    # chain
    B(cx - 1, cx + 2, top - 4, top - 3, cz - 1, cz + 2, BRASSD)      # cap
    B(cx - 2, cx + 3, top - 5, top - 4, cz - 2, cz + 3, BRASS)
    for (a, b) in ((cx - 2, cz - 2), (cx + 2, cz - 2), (cx - 2, cz + 2), (cx + 2, cz + 2)):
        B(a, a + 1, top - 9, top - 5, b, b + 1, BRASSD)              # cage bars
    B(cx - 1, cx + 2, top - 9, top - 5, cz - 1, cz + 2, '000000', k=2)
    B(cx - 2, cx + 3, top - 10, top - 9, cz - 2, cz + 3, BRASS)
    B(cx, cx + 1, top - 11, top - 10, cz, cz + 1, BRASSD)
B(-16, -14, 29, 30, -11, -10, WOODD); lantern(-16, -11, 29)
B(14, 16, 29, 30, -11, -10, WOODD); lantern(15, -11, 29)
lantern(0, -1, 33)                                                  # small one inside, over the merchant

# ---------------- goods outside: sacks + amphorae (left), crates + barrel + rope (right), rolled rugs
def sack(cx, cz, r, h, c):
    shape(lambda X, Y, Z: ((X - cx) ** 2 / r ** 2 + (Z - cz) ** 2 / (r * .85) ** 2 + ((Y - h * .45) / (h * .55)) ** 2 < 1 + .12 * np.sin(X * 1.3 + Z)) & (Y > 0),
          lambda X, Y, Z: shade(c, 1) * (0.85 + 0.2 * (Y / h))[..., None])
    B(cx - 1, cx + 1, h, 1 + h, cz - 1, cz + 1, MADDERD)        # tie
    B(cx - 1, cx + 1, 1 + h, 2 + h, cz - 1, cz + 1, SANDL)
sack(-19, -6, 3.2, 6, 'c8a878'); sack(-20, -1, 3.0, 5, 'b89868'); sack(-18.5, 3, 2.6, 4, 'd8b888')
def amphora(cx, cz):
    def fn(X, Y, Z):
        r = np.where(Y < 3, 1.2 + Y * .5, np.where(Y < 7, 2.7 - (Y - 3) * .3, np.where(Y < 9, 1.0, 1.5)))
        return ((X - cx) ** 2 + (Z - cz) ** 2 < r ** 2) & (Y > 0) & (Y < 10)
    shape(fn, lambda X, Y, Z: np.where((np.floor(Y) == 5)[..., None], hx(TEAL), hx('c86c48')))
amphora(-21, 8)
for (cx, cy, cz) in ((19, 0, -7), (19, 0, -1), (19, 6, -4)):        # crates with plank seams + iron corners
    B(cx - 3, cx + 3, cy, cy + 6, cz - 3, cz + 3, WOODL)
    for yy in (cy + 2, cy + 4):
        B(cx - 3, cx + 3, yy, yy + 1, cz - 3, cz + 3, shade(WOODL, .82))
    for (a, b) in ((cx - 3, cz - 3), (cx + 2, cz - 3), (cx - 3, cz + 2), (cx + 2, cz + 2)):
        B(a, a + 1, cy, cy + 6, b, b + 1, WOODD)
def barrel(cx, cz):
    def fn(X, Y, Z):
        r = 2.6 + .5 * np.sin(np.clip(Y / 9, 0, 1) * np.pi)
        return ((X - cx) ** 2 + (Z - cz) ** 2 < r ** 2) & (Y > 0) & (Y < 9)
    shape(fn, lambda X, Y, Z: np.where(np.isin(np.floor(Y), (1, 7))[..., None], hx(IRON), shade(WOODM, 1) * (0.9 + .1 * np.sin(np.arctan2(Z - cz, X - cx) * 6))[..., None]))
barrel(20, 6)
def coil(cx, cy, cz):
    def fn(X, Y, Z):
        rr = np.sqrt((X - cx) ** 2 + (Z - cz) ** 2)
        return (np.abs(rr - 2) < .9) & (Y > cy) & (Y < cy + 2)
    shape(fn, lambda X, Y, Z: np.where(((np.floor(np.arctan2(Z - cz, X - cx) * 3) + np.floor(Y)) % 2 == 0)[..., None], hx(SAFFL), hx('c8a060')))
coil(19, 12, -4)
def roll(x0, x1, cy, cz, c):
    def fn(X, Y, Z):
        return ((Y - cy) ** 2 + (Z - cz) ** 2 < 1.6 ** 2) & (X > x0) & (X < x1)
    def cf(X, Y, Z):
        ring = np.sqrt((Y - cy) ** 2 + (Z - cz) ** 2)
        end = (X < x0 + 1) | (X > x1 - 1)
        band = (np.floor(X) % 4 == 0)
        out = np.where(band[..., None], hx(SAFF), hx(c))
        return np.where(end[..., None], np.where((ring < .8)[..., None], hx(INK), hx(CREAM)), out)
    shape(fn, cf)
roll(8, 16, 1.5, -15, MADDER); roll(9, 15, 1.5, -18, COBALT); roll(10, 16, 4, -16.5, TEALD)
for y in range(4, 33):                                              # back wall frame: vertical battens
    for x in (-12, -4, 4, 11):
        B(x, x + 1, y, y + 1, 11, 12, WOODD)
for y in (8, 20, 30):
    B(-12, 12, y, y + 1, 11, 12, WOODD)
g.export('ShopStall', OUT, glow=GLOW)
