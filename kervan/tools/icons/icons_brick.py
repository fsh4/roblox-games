# KERVAN UI icons as stud-brick models (LihFolk brick pipeline: bld.Grid + brick_rig), rendered for the HUD.
#   python3 icons_brick.py <SKILL_DIR> <OUT_DIR> [Name ...]
import os, sys, math
import numpy as np
SKILL, OUT = sys.argv[1], sys.argv[2]
sys.path.insert(0, os.path.join(SKILL, 'scripts'))
from bld import Grid, hx
names = sys.argv[3:]

INK = hx('1a0d05')
def tone(c, k): return np.clip(hx(c) * k, 0, 1)

def prism(mask2d, depth, cfn):
    """extrude a 2D mask fn(X,Y)->bool, depth |Z|<depth, bevel: edge cells one shallower."""
    def fn(X, Y, Z):
        m = mask2d(X, Y)
        e = m & mask2d(X + 1, Y) & mask2d(X - 1, Y) & mask2d(X, Y + 1) & mask2d(X, Y - 1)
        return m & (np.abs(Z) < np.where(e, depth, depth - 1))
    return fn, cfn

def lathe(prof):
    """solid of revolution: prof(Y) -> radius (0 = empty)."""
    return lambda X, Y, Z: X * X + Z * Z < prof(Y) ** 2

# ---------- icons (fine units, X/Z centred, Y up) ----------
def heart(g):
    def m(X, Y):
        x, y = X / 13.0, (Y - 15) / 13.0
        return (x * x + y * y - 1) ** 3 - x * x * y ** 3 < 0
    def fn(X, Y, Z):
        ins = m(X, Y)
        # puffy: depth shrinks toward the silhouette
        d = 6.0 * np.ones_like(X)
        for k in (1.5, 3, 4.5):
            d -= 1.0 * ~(m(X + k, Y) & m(X - k, Y) & m(X, Y + k) & m(X, Y - k))
        return ins & (np.abs(Z) < d)
    def col(X, Y, Z):
        hi = ((X + 6) ** 2 + (Y - 21) ** 2 < 14) & (Z < -2.5)
        return np.where(hi[:, None], tone('ff9c86', 1), np.where((Y > 13)[:, None], tone('d8382c', 1), tone('b02a22', 1)))
    g.fshape(fn, col)

def bolt(g):
    P = np.array([(4, 30), (-8, 13), (0, 13), (-5, 0), (10, 18), (2, 18), (9, 30)], float)
    def m(X, Y):
        X = np.asarray(X, float); Y = np.asarray(Y, float); ins = np.zeros(X.shape, bool)
        for i in range(len(P)):
            (x1, y1), (x2, y2) = P[i], P[i - 1]
            c = ((y1 > Y) != (y2 > Y)) & (X < (x2 - x1) * (Y - y1) / (y2 - y1 + 1e-9) + x1)
            ins ^= c
        return ins
    fn, _ = prism(m, 4, None)
    g.fshape(fn, lambda X, Y, Z: np.where((Z < -2)[:, None], tone('ffd23f', 1), tone('d99a16', 1)))

def jug(g):
    def prof(Y):
        r = np.zeros_like(Y)
        r = np.where((Y >= 0) & (Y < 3), 6 + Y, r)                 # foot
        t = (Y - 3) / 17.0
        r = np.where((Y >= 3) & (Y < 20), 9 + 4.5 * np.sin(np.clip(t, 0, 1) * math.pi) - 2 * t, r)   # belly
        r = np.where((Y >= 20) & (Y < 27), 4.2, r)                 # neck
        r = np.where((Y >= 27) & (Y < 30), 6, r)                   # lip
        return r
    body = lathe(prof)
    hollow = lambda X, Y, Z: (Y >= 26) & (X * X + Z * Z < 3.2 ** 2)
    g.fshape(lambda X, Y, Z: body(X, Y, Z) & ~hollow(X, Y, Z),
             lambda X, Y, Z: np.where(((Y > 11) & (Y < 13))[:, None], tone('d9a443', 1),
                             np.where(((Y < 3) | (Y >= 27))[:, None], tone('b8692f', 1),
                             np.where((Y >= 20)[:, None], tone('1f8a8a', 1), tone('2aa6a8', 1)))))
    # handle: ring in the XY plane on the +X side
    def h(X, Y, Z):
        d = np.sqrt((X - 11) ** 2 + (Y - 18) ** 2)
        return (d > 4.5) & (d < 7.5) & (X > 9) & (np.abs(Z) < 1.6)
    g.fshape(h, tone('1f8a8a', 1))
    g.fshape(lambda X, Y, Z: (Y >= 28) & (X * X + Z * Z < 3.2 ** 2) & (Y < 29), tone('0d3f44', 1))  # water inside

def bread(g):
    def fn(X, Y, Z):
        d = (X / 15.0) ** 2 + ((Y - 2) / 11.0) ** 2 + (Z / 10.0) ** 2
        return (Y >= 0) & (d < 1)
    def col(X, Y, Z):
        score = (np.abs(((X + Z * .6) % 9) - 4.5) < 1.0) & (Y > 8)
        return np.where(score[:, None], tone('f6d58a', 1), np.where((Y > 7)[:, None], tone('c9792c', 1), tone('a8601f', 1)))
    g.fshape(fn, col)

def coin(g):
    for i in range(3):
        y0 = i * 3; x, z = (-5 + (i % 2), 2)
        g.fshape(lambda X, Y, Z, y0=y0, x=x, z=z: (Y >= y0) & (Y < y0 + 3) & ((X - x) ** 2 + (Z - z) ** 2 < 8.5 ** 2),
                 lambda X, Y, Z, y0=y0: np.where((Y > y0 + 2)[:, None], tone('eef2f6', 1), np.where((Y < y0 + 1)[:, None], tone('7d858e', 1), tone('aab2bb', 1))))
    cx, cy = 5, 14
    r_ = lambda X, Y: np.hypot(X - cx, Y - cy)
    def star(X, Y):
        a = np.arctan2(Y - cy, X - cx) + math.pi / 2; k = np.abs(((a / (math.pi / 4)) % 1) - .5) * 2
        return r_(X, Y) < 3.2 + 3.6 * k
    g.fshape(lambda X, Y, Z: (r_(X, Y) < 11.5) & (np.abs(Z + 2) < 2.5),
             lambda X, Y, Z: np.where((r_(X, Y) > 9.5)[:, None], tone('9aa3ad', 1), tone('d7dde3', 1)))
    g.fshape(lambda X, Y, Z: (r_(X, Y) < 9.6) & (r_(X, Y) > 8.4) & (Z >= -6) & (Z < -4.5), tone('f7f9fb', 1))   # raised rim
    g.fshape(lambda X, Y, Z: star(X, Y) & (Z >= -6) & (Z < -4.5), tone('ffffff', 1))                         # embossed star

def medal(g):
    cy = 15
    def st(X, Y, R=15.5, r=8.5):
        a = np.arctan2(Y - cy, X) + math.pi / 2; rr = np.hypot(X, Y - cy)
        k = np.abs(((a / (2 * math.pi / 8)) % 1) - .5) * 2
        return rr < r + (R - r) * k ** 1.4
    fn, _ = prism(st, 3, None)
    g.fshape(fn, lambda X, Y, Z: np.where((np.hypot(X, Y - cy) < 7.5)[:, None], tone('b2342b', 1),
                                 np.where((Z < -1)[:, None], tone('f2b844', 1), tone('c08a26', 1))))
    g.fshape(lambda X, Y, Z: (np.hypot(X, Y - cy) < 4) & (Z >= -5) & (Z < -2), tone('ffd978', 1))

def gear(g):
    cy = 15
    def m(X, Y):
        a = np.arctan2(Y - cy, X); r = np.hypot(X, Y - cy)
        tooth = np.cos(8 * a) > .3
        return ((r < 11) | ((r < 14.5) & tooth)) & (r > 4.5)
    fn, _ = prism(m, 3, None)
    g.fshape(fn, lambda X, Y, Z: np.where((Z < -1)[:, None], tone('e8ac3c', 1), tone('b07a22', 1)))
    g.fshape(lambda X, Y, Z: (np.hypot(X, Y - cy) < 4.5) & (np.hypot(X, Y - cy) > 2.2) & (np.abs(Z) < 2), tone('4a2a14', 1))

def satchel(g):
    L, LD, LL = tone('9a5528', 1), tone('6a3818', 1), tone('c27c3e', 1)
    def body(X, Y):   # rounded bottom corners
        return (np.abs(X) < 13) & (Y >= 0) & (Y < 19) & ~((Y < 6) & ((np.abs(X) - 7) ** 2 + (Y - 6) ** 2 > 36) & (np.abs(X) > 7))
    g.fshape(lambda X, Y, Z: body(X, Y) & (np.abs(Z) < 6), lambda X, Y, Z: np.where((Y < 2)[:, None], LD, L))
    def flap(X, Y):   # flap with a rounded lower edge
        return (np.abs(X) < 13.5) & (Y < 20) & (Y > 5 + (X / 13.5) ** 2 * 6)
    g.fshape(lambda X, Y, Z: flap(X, Y) & (Z >= -7) & (Z < -5), lambda X, Y, Z: np.where((Y < 8 + (X / 13.5) ** 2 * 6)[:, None], LD, LL))
    g.fshape(lambda X, Y, Z: (np.abs(X) < 13.5) & (Y >= 19) & (Y < 21) & (np.abs(Z) < 7), LL)
    g.fbox(-2, 2, 8, 20, -8, -7, LD)                                        # strap down the flap
    g.fbox(-3, 3, 5, 10, -9, -8, tone('e8ac3c', 1)); g.fbox(-1, 1, 6, 9, -10, -9, tone('4a2a14', 1))   # buckle
    def strap(X, Y, Z):
        d = np.sqrt(X ** 2 + ((Y - 20) * 1.3) ** 2)
        return (d > 9.5) & (d < 12) & (Y > 20) & (np.abs(Z) < 1.5)
    g.fshape(strap, LD)

ICONS = {'Health': heart, 'Stamina': bolt, 'Water': jug, 'Food': bread, 'Silver': coin, 'Merit': medal, 'Gear': gear, 'Pack': satchel}

def render_icon(glb, png, size=256):
    import bpy
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb)
    sc = bpy.context.scene
    meshes = [o for o in sc.objects if o.type == 'MESH']
    for o in sc.objects:
        if o.type == 'MESH' and not any(m.type == 'ARMATURE' for m in o.modifiers) and o.name.lower().startswith(('icosphere', 'sphere')): o.hide_render = True
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 48; sc.cycles.use_denoising = True
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = size * 2
    sc.view_settings.view_transform = 'Standard'
    sc.world = bpy.data.worlds.new('W'); sc.world.color = (.55, .5, .45)
    for nm, e, rot in (('Key', 3.2, (40, 0, -30)), ('Fill', 1.0, (65, 0, 130)), ('Rim', 1.5, (110, 0, 180))):
        L = bpy.data.objects.new(nm, bpy.data.lights.new(nm, 'SUN')); sc.collection.objects.link(L)
        L.data.energy = e; L.rotation_euler = tuple(math.radians(v) for v in rot)
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    mn = Vector([min(p[i] for p in pts) for i in range(3)]); mx = Vector([max(p[i] for p in pts) for i in range(3)])
    cen = (mn + mx) / 2; ext = (mx - mn).length
    cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = ext * .92; cam.data.clip_end = ext * 10
    az, el = (math.radians(0), math.radians(0)) if os.environ.get('ICON_FLAT') == '1' else (math.radians(-28), math.radians(20))
    cam.location = cen + Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * ext * 2
    cam.rotation_euler = (cen - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = png; bpy.ops.render.render(write_still=True)

def post(png, size=256, ring=7):
    from PIL import Image, ImageFilter, ImageChops
    im = Image.open(png).convert('RGBA')
    a = im.getchannel('A').point(lambda v: 255 if v > 100 else 0)
    bb = a.getbbox(); pad = ring + 6
    w = max(bb[2] - bb[0], bb[3] - bb[1]) + 2 * pad
    cx, cy = (bb[0] + bb[2]) // 2, (bb[1] + bb[3]) // 2
    im = im.crop((cx - w // 2, cy - w // 2, cx - w // 2 + w, cy - w // 2 + w)); a = im.getchannel('A').point(lambda v: 255 if v > 100 else 0)
    outer = a.filter(ImageFilter.MaxFilter(ring * 2 + 1))
    base = Image.new('RGBA', im.size, (26, 13, 5, 0)); base.putalpha(outer)
    shadow = Image.new('RGBA', im.size, (26, 13, 5, 0)); shadow.putalpha(outer.point(lambda v: v * 0.55))
    canvas = Image.new('RGBA', (im.width, im.height + ring), (0, 0, 0, 0))
    canvas.alpha_composite(shadow, (0, ring)); canvas.alpha_composite(base, (0, 0)); canvas.alpha_composite(im, (0, 0))
    canvas = canvas.resize((size, size), Image.LANCZOS)
    canvas.save(png)

import brick_rig
os.makedirs(OUT, exist_ok=True)
for name in (names or list(ICONS)):
    g = Grid(10, 10, 10, R=4)
    ICONS[name](g)
    g.export(name, OUT)                     # writes out_<name>/<name>_rig.glb (render off: no '--' args)
    glb = os.path.join(OUT, 'out_' + name, name + '_rig.glb')
    png = os.path.join(OUT, name + '.png')
    render_icon(glb, png); post(png)
    print('ICON_OK', name)
