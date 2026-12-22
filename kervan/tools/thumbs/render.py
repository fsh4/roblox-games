"""Ad thumbnails rendered from the game's own models (Cycles, CPU).
python render.py <scene> <assets dir> <out.png> [width=960] [samples=32]
assets dir: kit.json (export.luau), face_*.png (faces.js), hair.mesh, hair.png, shirt.png, pants.png
All maths is in Roblox space (Y up, front = -Z); Blender only sees the converted result."""
import bpy, bmesh, json, math, os, random, sys
from mathutils import Matrix, Vector

scene, A, OUT = sys.argv[1:4]
opt = dict(a.split('=') for a in sys.argv[4:])
W, SAMPLES = int(opt.get('width', 960)), int(opt.get('samples', 32))
HERE = os.path.dirname(os.path.abspath(__file__))
KIT = json.load(open(A + '/kit.json'))
TO_B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
random.seed(4)

bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
COL = S.collection


def T(x, y, z): return Matrix.Translation((x, y, z))
def R(x=0, y=0, z=0):
    return Matrix.Rotation(math.radians(x), 4, 'X') @ Matrix.Rotation(math.radians(y), 4, 'Y') @ Matrix.Rotation(math.radians(z), 4, 'Z')
def SC(k): return Matrix.Scale(k, 4)
def lin(c): return tuple(((v / 255) / 12.92 if v / 255 <= 0.04045 else ((v / 255 + 0.055) / 1.055) ** 2.4) for v in c) + (1,)
def cframe(c): return Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))


# materials ----------------------------------------------------------------------------------------------------
IMG = {}
def image(path, data=False):
    if path not in IMG:
        IMG[path] = bpy.data.images.load(path)
        if data: IMG[path].colorspace_settings.name = 'Non-Color'
    return IMG[path]

MATS = {}
def mat(color, kind='plastic', studs=False, alpha=1.0):
    key = (tuple(color), kind, studs, alpha)
    if key in MATS: return MATS[key]
    m = bpy.data.materials.new('m'); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes['Principled BSDF']; L = nt.links
    b.inputs['Base Color'].default_value = lin(color)
    b.inputs['Roughness'].default_value = 0.55
    b.inputs['Specular IOR Level'].default_value = 0.35
    if kind == 'neon':
        b.inputs['Emission Color'].default_value = lin(color); b.inputs['Emission Strength'].default_value = 4
    elif kind == 'flame':
        b.inputs['Base Color'].default_value = (0, 0, 0, 1); b.inputs['Emission Color'].default_value = lin(color); b.inputs['Emission Strength'].default_value = 1.15
    elif kind == 'dust':
        b.inputs['Roughness'].default_value = 1; b.inputs['Specular IOR Level'].default_value = 0
        b.inputs['Subsurface Weight'].default_value = 0.6; b.inputs['Subsurface Radius'].default_value = (3, 2, 1.4); b.inputs['Subsurface Scale'].default_value = 1
    elif kind == 'gold':
        b.inputs['Roughness'].default_value = 0.32; b.inputs['Metallic'].default_value = 0.35
    if studs:
        tc = nt.nodes.new('ShaderNodeTexCoord'); im = nt.nodes.new('ShaderNodeTexImage')
        im.image = image(HERE + '/../../assets/stud_tile.png', True); im.projection = 'BOX'; im.projection_blend = 0.0
        mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (studs, studs, studs)
        L.new(tc.outputs['Object'], mp.inputs[0]); L.new(mp.outputs[0], im.inputs[0])
        mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'OVERLAY'
        mu = nt.nodes.new('ShaderNodeMath'); mu.operation = 'MULTIPLY'; mu.inputs[1].default_value = 0.32
        L.new(im.outputs['Alpha'], mu.inputs[0]); L.new(mu.outputs[0], mix.inputs['Factor'])
        mix.inputs[6].default_value = lin(color); L.new(im.outputs['Color'], mix.inputs[7])
        L.new(mix.outputs[2], b.inputs['Base Color'])
    if alpha < 1: b.inputs['Alpha'].default_value = alpha
    MATS[key] = m
    return m

def texmat(path, base=(255, 255, 255), rough=0.6):
    key = (path, tuple(base))
    if key in MATS: return MATS[key]
    m = bpy.data.materials.new('t'); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes['Principled BSDF']; L = nt.links
    im = nt.nodes.new('ShaderNodeTexImage'); im.image = image(path); im.extension = 'EXTEND'
    mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'
    mix.inputs[6].default_value = lin(base)
    L.new(im.outputs['Color'], mix.inputs[7]); L.new(im.outputs['Alpha'], mix.inputs['Factor'])
    L.new(mix.outputs[2], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = rough; b.inputs['Specular IOR Level'].default_value = 0.3
    MATS[key] = m
    return m


# geometry -----------------------------------------------------------------------------------------------------
def add(me, world, mats):
    o = bpy.data.objects.new('o', me)
    for m in mats: me.materials.append(m)
    o.matrix_world = TO_B @ world
    COL.objects.link(o)
    return o

def bevel(bm, r, seg=2):
    if r > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=r, segments=seg, profile=0.5, affect='EDGES', clamp_overlap=True)

def shape(size, sh=0, r=0.05, seg=2):
    bm = bmesh.new(); x, y, z = size
    if sh == 2:
        bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=0.5, radius2=0.5, depth=1, matrix=Matrix.Rotation(math.pi / 2, 4, 'Y'))
        bm.transform(Matrix.Diagonal((x, y, z, 1)))
    elif sh == 3:
        bmesh.ops.create_icosphere(bm, subdivisions=3, radius=0.5); bm.transform(Matrix.Diagonal((x, y, z, 1)))
    elif sh == 1:
        v = [bm.verts.new(p) for p in ((-x/2, -y/2, -z/2), (x/2, -y/2, -z/2), (x/2, -y/2, z/2), (-x/2, -y/2, z/2), (-x/2, y/2, z/2), (x/2, y/2, z/2))]
        for f in ((0, 1, 2, 3), (3, 2, 5, 4), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2)): bm.faces.new([v[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    else:
        bmesh.ops.create_cube(bm, size=1); bm.transform(Matrix.Diagonal((x, y, z, 1)))
        bevel(bm, min(r, min(size) * 0.22), seg)
    me = bpy.data.meshes.new('s'); bm.to_mesh(me); bm.free()
    if sh in (2, 3): me.shade_smooth()
    if sh == 2: me.set_sharp_from_angle(angle=math.radians(40))
    return me

def part(size, world, color, sh=0, r=0.05, **k):
    return add(shape(size, sh, r), world, [mat(color, **k)])

def put(name, world, recolor=None, r=0.05, studs=None, skip=(), drop=None):
    objs = []
    for p in KIT[name]:
        c = tuple(p['c'])
        if p['t'] > 0.6 or c in skip or (drop and drop(p)): continue
        m = p['r']; q = p['p']
        cf = Matrix(((m[0], m[1], m[2], q[0]), (m[3], m[4], m[5], q[1]), (m[6], m[7], m[8], q[2]), (0, 0, 0, 1)))
        c = (recolor or {}).get(c, c)
        st = studs if studs is not None else (1 if p['st'] else False)
        objs.append(add(shape(p['s'], p['sh'], r), world @ cf, [mat(c, 'neon' if p['m'] else 'plastic', st)]))
    return objs

def chest(world, open_=0):
    WOOD, DARK, BR, BL = (134, 82, 44), (92, 56, 30), (226, 170, 56), (250, 206, 84)
    b = world @ T(0, 0.95, 0)
    part((3, 1.6, 2), b, WOOD)
    for y in (-0.27, 0.27): part((3.03, 0.07, 2.03), b @ T(0, y, 0), DARK, r=0)
    for x in (-1.3, 1.3):
        for z in (-0.82, 0.82):
            part((0.4, 0.22, 0.4), b @ T(x, -0.88, z), DARK)
            part((0.46, 1.64, 0.46), b @ T(x * 1.02, 0, z * 1.02), BR, kind='gold')
    for x in (-0.75, 0.75): part((0.26, 1.64, 2.08), b @ T(x, 0, 0), BR, kind='gold')
    part((0.6, 0.7, 0.14), b @ T(0, 0.42, -1.04), BL, kind='gold')
    part((0.12, 0.24, 0.14), b @ T(0, 0.38, -1.07), (40, 24, 12))
    h = b @ T(0, 0.8, 1) @ R(-open_)
    for st in ((0.36, 2.04, 0.18), (0.26, 1.6, 0.49), (0.2, 1.0, 0.71)):
        part((3.04, st[0], st[1]), h @ T(0, st[2], -1), WOOD)
        for x, w in ((-0.75, 0.28), (0.75, 0.28), (-1.4, 0.26), (1.4, 0.26)):
            part((w, st[0] + 0.06, st[1] + 0.06), h @ T(x, st[2], -1), BR, kind='gold')
    part((0.5, 0.45, 0.16), h @ T(0, 0.12, -2.07), BL, kind='gold')
    if open_ > 5:
        for _ in range(60):
            part((0.42, 0.1, 0.42), b @ T(random.uniform(-1.2, 1.2), random.uniform(0.7, 1.15), random.uniform(-0.7, 0.7)) @ R(random.uniform(-50, 50), random.uniform(0, 180), random.uniform(-50, 50)), (255, 200, 50), sh=0, kind='gold')


# character ----------------------------------------------------------------------------------------------------
SKIN = (248, 248, 248)
def uvbox(size, rects, tex, world, r=0.05, base=SKIN):
    """rects: face -> (x, y, w, h) in the 585x559 clothing template"""
    x, y, z = (s / 2 for s in size)
    F = {'F': ((x, y, -z), (-x, y, -z), (-x, -y, -z), (x, -y, -z)), 'B': ((-x, y, z), (x, y, z), (x, -y, z), (-x, -y, z)),
         'R': ((x, y, z), (x, y, -z), (x, -y, -z), (x, -y, z)), 'L': ((-x, y, -z), (-x, y, z), (-x, -y, z), (-x, -y, -z)),
         'U': ((x, y, z), (-x, y, z), (-x, y, -z), (x, y, -z)), 'D': ((x, -y, -z), (-x, -y, -z), (-x, -y, z), (x, -y, z))}
    bm = bmesh.new(); uv = bm.loops.layers.uv.new('uv'); vs = {}
    for k, pts in F.items():
        f = bm.faces.new([vs.setdefault(p, None) or vs.__setitem__(p, bm.verts.new(p)) or vs[p] for p in pts])
        a, b, w, h = rects.get(k, rects['F'])
        for lp, (u, v) in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
            lp[uv].uv = ((a + 1 + u * (w - 2)) / 585, 1 - (b + 1 + v * (h - 2)) / 559)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bevel(bm, r, 3)
    me = bpy.data.meshes.new('u'); bm.to_mesh(me); bm.free()
    return add(me, world, [texmat(tex, base)])

def head(world, face):
    me = shape((1.22, 1.22, 1.22), 0, r=0.24, seg=6)
    me = me.copy(); uv = me.uv_layers.new(name='uv')
    for p in me.polygons:
        front = p.normal.z < -0.6
        p.material_index = 1 if front else 0; p.use_smooth = True
        for li in p.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = (0.5 - c.x / 1.16, 0.5 + c.y / 1.16)
    add(me, world, [mat(SKIN), texmat(A + '/face_%s.png' % face, SKIN)])
    # the Pal Hair mesh, version 1.00 text format (half size)
    n = json.loads('[' + open(A + '/hair.mesh').read().split('\n', 2)[2].strip().replace('][', '],[') + ']')
    bm = bmesh.new(); l = bm.loops.layers.uv.new('uv')
    for i in range(0, len(n) - 8, 9):
        try: f = bm.faces.new([bm.verts.new(Vector(n[i + j * 3]) * 0.5) for j in range(3)])
        except ValueError: continue
        for j, lp in enumerate(f.loops): lp[l].uv = (n[i + j * 3 + 2][0], n[i + j * 3 + 2][1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    me = bpy.data.meshes.new('hair'); bm.to_mesh(me); bm.free(); me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(50))
    # the head's HairAttachment (0, 0.6, 0) meets the hair's own attachment (0, 0.35, 0.25)
    add(me, world @ T(0, 0.25, -0.25) @ SC(1.02), [texmat(A + '/hair.png', (255, 255, 255), 0.45)])

def noob(world, pose, face):
    """world: feet origin of a standing figure; pose: joint -> (x, y, z) degrees; 'Root' turns the body at the hips"""
    P = lambda n: R(*pose.get(n, (0, 0, 0)))
    SH, PA = A + '/shirt.png', A + '/pants.png'
    hip = world @ T(0, pose.get('hip', 2), 0) @ P('Root')
    def torso(m, h, v0, v1):
        y, hh = 74 + v0 * 128, (v1 - v0) * 128
        return uvbox((2, h, 1), {'F': (231, y, 128, hh), 'B': (427, y, 128, hh), 'R': (165, y, 64, hh), 'L': (361, y, 64, hh), 'U': (231, 8, 128, 64), 'D': (231, 204, 128, 64)}, SH, m)
    torso(hip @ T(0, 0.25, 0), 0.6, 0.7, 1)
    chest_ = hip @ T(0, 0.45, 0) @ P('Waist')
    torso(chest_ @ T(0, 0.775, 0), 1.55, 0, 0.775)
    neck = chest_ @ T(0, 1.55, 0) @ P('Neck')
    head(neck @ SC(1.2) @ T(0, 0.58, 0), face)
    def limb(top, elbow, tex, xs, w, hand=None):
        def seg(m, h, v0, v1):
            y, hh = 355 + v0 * 128, (v1 - v0) * 128
            uvbox((w, h, 1 if w > 0.98 else w), {k: (x, y, 64, hh) for k, x in zip('FRLB', xs)} | {'U': (xs[0], 289, 64, 64), 'D': (xs[0], 485, 64, 64)}, tex, m, r=0.07)
        seg(top @ T(0, -0.52, 0), 1.08, 0, 0.52)
        low = top @ T(0, -1.0, 0) @ elbow
        seg(low @ T(0, -0.48, 0), 1.08, 0.48, 1)
        return low @ T(0, -0.85, 0)
    hands = {}
    for s, n in ((1, 'Right'), (-1, 'Left')):
        sh = chest_ @ T(1.0 * s, 1.3, 0) @ P(n + 'Shoulder') @ T(0.5 * s, 0.22, 0)
        hands[n] = limb(sh, P(n + 'Elbow'), SH, (217, 151, 19, 85) if s == 1 else (308, 374, 506, 440), 0.92)
        lg = hip @ T(0.5 * s, 0, 0) @ P(n + 'Hip')
        limb(lg, P(n + 'Knee'), PA, (217, 151, 19, 85) if s == 1 else (308, 374, 506, 440), 0.97)
    return hands


# world --------------------------------------------------------------------------------------------------------
def tube(pts, r, color):
    cu = bpy.data.curves.new('c', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = r; cu.bevel_resolution = 4
    sp = cu.splines.new('NURBS'); sp.points.add(len(pts) - 1); sp.use_endpoint_u = True; sp.order_u = 3
    for a, p in zip(sp.points, pts): a.co = tuple(TO_B @ Vector(p)) + (1,)
    cu.materials.append(mat(color)); COL.objects.link(bpy.data.objects.new('c', cu))

def ground(color, road=None):
    part((900, 1, 900), T(0, -0.5, 0), color, r=0, studs=0.5)
    if road: part((road[0], 0.1, 900), T(road[1], 0.02, 0) if len(road) < 3 else T(road[1], 0.02, 0) @ R(0, road[2], 0), (212, 164, 106), r=0, studs=0.5)

def dunes(z, color, n=9, h=14, spread=240):
    for i in range(n):
        x = (i / (n - 1) - 0.5) * spread + random.uniform(-10, 10); k = random.uniform(0.6, 1.2)
        for j in range(4):
            part((60 * k * (1 - j * 0.2), h * 0.25 * k, 30 * (1 - j * 0.2)), T(x + j * 3, h * 0.25 * k * (j + 0.5), z + i * 3.7), color, r=0.3)

def sky(top, low, strength=1.0, hor=0.0, span=0.5):
    w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; nt = w.node_tree
    tc = nt.nodes.new('ShaderNodeTexCoord'); sx = nt.nodes.new('ShaderNodeSeparateXYZ'); mr = nt.nodes.new('ShaderNodeMapRange'); mx = nt.nodes.new('ShaderNodeMix')
    mx.data_type = 'RGBA'; mx.inputs[6].default_value = lin(low); mx.inputs[7].default_value = lin(top)
    mr.inputs[1].default_value = hor; mr.inputs[2].default_value = span
    nt.links.new(tc.outputs['Generated'], sx.inputs[0]); nt.links.new(sx.outputs[2], mr.inputs[0]); nt.links.new(mr.outputs[0], mx.inputs['Factor'])
    nt.links.new(mx.outputs[2], nt.nodes['Background'].inputs[0]); nt.nodes['Background'].inputs[1].default_value = strength

def light(kind, energy, color, pos, aim=(0, 0, 0), size=1.0):
    d = bpy.data.lights.new('l', kind); d.energy = energy; d.color = lin(color)[:3]
    if kind == 'SUN': d.angle = math.radians(size)
    elif kind == 'AREA': d.size = size
    else: d.shadow_soft_size = size
    o = bpy.data.objects.new('l', d); COL.objects.link(o)
    a, b = (TO_B @ Vector(p) for p in (pos, aim)); o.location = a; o.rotation_euler = (b - a).to_track_quat('-Z', 'Y').to_euler()

def camera(pos, aim, fov, roll=0, focus=None, fstop=4):
    d = bpy.data.cameras.new('c'); d.sensor_fit = 'VERTICAL'; d.angle = math.radians(fov); o = bpy.data.objects.new('c', d); COL.objects.link(o); S.camera = o
    a, b = (TO_B @ Vector(p) for p in (pos, aim)); o.location = a
    o.rotation_euler = ((b - a).to_track_quat('-Z', 'Y').to_matrix() @ Matrix.Rotation(math.radians(roll), 3, 'Z')).to_euler()
    d.clip_end = 3000
    if focus: d.dof.use_dof = True; d.dof.focus_distance = (TO_B @ Vector(focus) - a).length; d.dof.aperture_fstop = fstop

def puff(pos, r, color, squash=0.9):
    """a cartoon dust cloud: a ball grown over with smaller balls"""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=4, radius=r * 0.8)
    for _ in range(30):
        d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1) - 0.8)).normalized()
        bmesh.ops.create_icosphere(bm, subdivisions=3, radius=r * random.uniform(0.2, 0.42), matrix=Matrix.Translation(d * r * 0.74))
    me = bpy.data.meshes.new('p'); bm.to_mesh(me); bm.free(); me.shade_smooth()
    return add(me, T(*pos) @ Matrix.Diagonal((1, squash, 1, 1)), [mat(color, 'dust')])

def camel(name, world, eyes):
    """eyes: 'scared' (wide, small pupils) or 'bored' (heavy lids)"""
    put(name, world, skip=((29, 26, 31), (255, 255, 255)))
    H = cframe(KIT[name + '_head'])
    for p in KIT[name]:
        if tuple(p['c']) != (29, 26, 31): continue
        q = H.inverted() @ Vector(p['p']); s = 1 if q.x > 0 else -1
        e = world @ H @ T(q.x, q.y + 0.04, q.z)
        k = 0.78 if eyes == 'scared' else 0.62
        part((0.16, k, k), e, (250, 250, 250), r=0.04)
        if eyes == 'scared': part((0.2, 0.28, 0.28), e @ T(0, 0.02, -0.08), (20, 18, 22), r=0.03)
        else:
            part((0.2, 0.32, 0.34), e @ T(0, -0.1, -0.08), (20, 18, 22), r=0.03)
            part((0.24, 0.36, k + 0.1), e @ T(0, 0.17, 0), (160, 112, 64), r=0.04)
            part((0.26, 0.12, k + 0.16), e @ T(0, 0.42, 0) @ R(-10, 0, 0), (112, 74, 42), r=0.03)

def beast(world):
    """the jackal after dark: its coat in shadow, eyes lit, jaws open"""
    put('Jackal', world, recolor={(176, 130, 82): (66, 58, 58), (224, 198, 152): (104, 90, 82), (104, 88, 72): (44, 40, 42)}, skip=((255, 214, 120), (224, 198, 152)), drop=lambda p: p['s'][1] > 0.7 and p['s'][2] < 0.2)
    H = world @ T(0, 3.18, -1.81) @ R(-6)
    for x in (-0.25, 0.25):
        ear = H @ T(x * 1.1, 0.52, 0.12) @ R(24, 0, -x * 90)
        part((0.32, 0.5, 0.12), ear, (66, 58, 58), r=0.02); part((0.18, 0.32, 0.06), ear @ T(0, -0.02, -0.06), (128, 96, 88), r=0.02)
        part((0.22, 0.2, 0.08), H @ T(x * 0.96, 0.17, -0.44) @ R(0, 0, x * 80), (255, 206, 40), kind='neon', r=0.03)
        part((0.34, 0.1, 0.16), H @ T(x * 0.96, 0.32, -0.45) @ R(0, 0, x * 100), (44, 40, 42), r=0.02)
    J = H @ T(0, -0.2, -0.3) @ R(-34)
    part((0.4, 0.13, 0.84), J @ T(0, -0.04, -0.42), (52, 46, 48), r=0.03)
    part((0.3, 0.05, 0.74), J @ T(0, 0.045, -0.4), (176, 42, 46), r=0.02)
    part((0.34, 0.06, 0.66), H @ T(0, -0.21, -0.68), (120, 28, 34), r=0.02)
    for x in (-0.16, 0.16):
        for i, h in enumerate((0.2, 0.1, 0.13, 0.1, 0.12)):
            part((0.07, h, 0.08), H @ T(x, -0.22 - h / 2, -0.99 + i * 0.13), (246, 242, 228), r=0.015)
            part((0.07, h * 0.9, 0.08), J @ T(x, 0.03 + h / 2, -0.78 + i * 0.14), (246, 242, 228), r=0.015)
    for x in (-0.06, 0.06): part((0.06, 0.09, 0.06), H @ T(x, -0.25, -1.0), (246, 242, 228), r=0.01)

def backdrop(path, z, w, y):
    """a painted sky plate behind everything, seen as it is"""
    bm = bmesh.new(); uv = bm.loops.layers.uv.new('uv'); h = w * 9 / 16
    f = bm.faces.new([bm.verts.new(p) for p in ((w/2, y - h/2, z), (-w/2, y - h/2, z), (-w/2, y + h/2, z), (w/2, y + h/2, z))])
    for lp, c in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): lp[uv].uv = c
    me = bpy.data.meshes.new('b'); bm.to_mesh(me); bm.free()
    m = bpy.data.materials.new('b'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    im = nt.nodes.new('ShaderNodeTexImage'); im.image = image(path); em = nt.nodes.new('ShaderNodeEmission'); o = nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(im.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], o.inputs[0])
    ob = add(me, Matrix(), [m]); ob.visible_shadow = False; ob.visible_diffuse = False; ob.visible_glossy = False

def dust(size, at, color, scale, density, edge):
    """a wall of real volumetric dust, thinning towards its top; edge = height share where it breaks up"""
    o = part(size, T(*at), (0, 0, 0), r=0); m = bpy.data.materials.new('v'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); L = nt.links
    N = nt.nodes.new; out = N('ShaderNodeOutputMaterial'); pv = N('ShaderNodeVolumePrincipled'); tc = N('ShaderNodeTexCoord')
    n1 = N('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value = scale; n1.inputs['Detail'].default_value = 7; n1.inputs['Roughness'].default_value = 0.55
    sx = N('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Object'], n1.inputs['Vector']); L.new(tc.outputs['Object'], sx.inputs[0])
    def calc(op, a, b):
        c = N('ShaderNodeMath'); c.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)): c.inputs[i].default_value = v
            else: L.new(v, c.inputs[i])
        return c.outputs[0]
    ht = calc('DIVIDE', sx.outputs[1], size[1])                      # -0.5 bottom .. 0.5 top
    side = calc('DIVIDE', sx.outputs[0], size[0])                    # + is the left of the picture
    cut = calc('ADD', calc('ADD', calc('MULTIPLY', ht, 0.45), calc('MULTIPLY', side, 0.42)), calc('ADD', calc('MULTIPLY', calc('DIVIDE', sx.outputs[2], -size[2]), 0.55), edge))
    d = calc('MINIMUM', calc('MULTIPLY', calc('MAXIMUM', calc('SUBTRACT', n1.outputs[0], cut), 0), density * 9), density)
    L.new(d, pv.inputs['Density']); pv.inputs['Color'].default_value = lin(color); pv.inputs['Anisotropy'].default_value = 0.2
    L.new(pv.outputs[0], out.inputs['Volume']); o.data.materials.clear(); o.data.materials.append(m)

def render():
    S.render.engine = 'CYCLES'; S.cycles.device = 'CPU'; S.cycles.samples = SAMPLES; S.cycles.use_denoising = True
    S.cycles.max_bounces = 6; S.cycles.volume_bounces = 3; S.cycles.use_adaptive_sampling = True
    S.render.resolution_x, S.render.resolution_y = W, W * 9 // 16
    S.view_settings.view_transform = 'Standard'; S.view_settings.look = 'None'
    S.view_settings.exposure = float(opt.get('exp', 0))
    S.render.filepath = OUT; S.render.image_settings.file_format = 'PNG'
    bpy.ops.render.render(write_still=True)

exec(open(HERE + '/scenes.py').read())
SCENES[scene]()
render()
