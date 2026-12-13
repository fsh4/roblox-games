"""Render brick-pipeline GLBs with Cycles on the CPU (no GPU here): several views into one sheet.
python render_glb.py out.png a.glb [b.glb@x,y,z ...] -- views=front34,front,side,top,close  size=700 [transparent=1 zoom=0.8]
GLB units are studs, Y up; the importer gives Blender Z up, front = -Y."""
import bpy, math, os, sys
from mathutils import Vector

args = sys.argv[1:]
if '--' in args:
    args = args[args.index('--') + 1:] if args[0] == '--' else args
opts = dict(a.split('=', 1) for a in args if '=' in a and not a.endswith('.glb') and '@' not in a)
files = [a for a in args if a.endswith('.glb') or '.glb@' in a]
out = [a for a in args if a.endswith('.png')][0]
views = opts.get('views', 'front34,front,side,back34').split(',')
size = int(opts.get('size', '700'))
samples = int(opts.get('samples', '24'))
transparent = opts.get('transparent') == '1'
zoom = float(opts.get('zoom', '0.8'))

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
objs = []
for f in files:
    path, _, off = f.partition('@')
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    if off:
        x, y, z = (float(v) for v in off.split(','))
        for o in new:
            if o.parent is None:
                o.location += Vector((x, -z, y))
    objs += [o for o in new if o.type == 'MESH']
bpy.context.view_layer.update()
for o in bpy.data.objects:
    if o.type == 'MESH' and o not in objs:
        o.hide_render = True
pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
mn = Vector([min(p[i] for p in pts) for i in range(3)]); mx = Vector([max(p[i] for p in pts) for i in range(3)])
cen = (mn + mx) / 2; ext = (mx - mn).length

sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = samples
sc.cycles.use_denoising = True
sc.render.resolution_x = sc.render.resolution_y = size
sc.view_settings.view_transform = 'Standard'
sc.render.film_transparent = transparent
w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.78, 0.72, 0.62, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.9
for nm, e, rot in (('Sun', 3.2, (48, 8, -30)), ('Fill', 0.9, (65, 0, 140))):
    L = bpy.data.objects.new(nm, bpy.data.lights.new(nm, 'SUN')); sc.collection.objects.link(L)
    L.data.energy = e; L.rotation_euler = tuple(math.radians(v) for v in rot); L.data.angle = math.radians(4)
# emissive pieces (glow) keep their emission; make sure vertex colour reaches the base colour
for m in bpy.data.materials:
    if not m.use_nodes:
        continue
    nt = m.node_tree
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is not None:
        bsdf.inputs['Roughness'].default_value = 0.8

cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.clip_end = ext * 20
VIEWS = {'front34': (-35, 16), 'front': (0, 8), 'side': (-90, 8), 'back34': (150, 20), 'top': (-20, 70), 'low': (-25, 2)}
shots = []
tmp = out[:-4]
for v in views:
    if v.startswith('close'):
        # close:x,y,z,dist (studs, Roblox axes) looking from the front
        p = [float(t) for t in v.split(':')[1].split('/')]
        tgt = Vector((p[0], -p[2], p[1])); d = p[3]
        cam.data.type = 'PERSP'; cam.data.lens = 35
        cam.location = tgt + Vector((d * 0.25, -d, d * 0.18))
    else:
        az, el = (math.radians(a) for a in VIEWS[v])
        cam.data.type = 'ORTHO'; cam.data.ortho_scale = ext * zoom
        tgt = cen
        cam.location = cen + Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * ext * 2
    cam.rotation_euler = (tgt - cam.location).to_track_quat('-Z', 'Y').to_euler()
    fp = '%s_%d.png' % (tmp, len(shots)); sc.render.filepath = fp
    bpy.ops.render.render(write_still=True); shots.append(fp)
from PIL import Image
ims = [Image.open(f) for f in shots]
mode = 'RGBA' if transparent else 'RGB'
sheet = Image.new(mode, (size * len(ims), size), (0, 0, 0, 0) if transparent else 'white')
for i, im in enumerate(ims):
    sheet.paste(im.convert(mode), (i * size, 0))
sheet.save(out)
for f in shots:
    os.remove(f)
print('SHEET', out, mn, mx)
