"""Shop item icons for the UI: transparent renders of the goods GLBs, cropped, with the HUD icons' dark outline.
python make_icons.py <goods_out_dir> <assets/ui> <blender python> -> assets/ui/item_<id>.png (256 x 256)"""
import os, subprocess, sys
from PIL import Image, ImageFilter

goods, dest, bpy_python = sys.argv[1:4]
here = os.path.dirname(os.path.abspath(__file__))
INK = (40, 22, 12, 255)
for n in ('water', 'feed', 'rope', 'torch', 'bandage', 'shovel', 'padlock', 'bell'):
    glb = os.path.join(goods, 'out_Good_%s' % n, 'Good_%s_rig.glb' % n)
    raw = os.path.join(dest, '_raw_%s.png' % n)
    subprocess.run([bpy_python, os.path.join(here, 'render_glb.py'), raw, glb, '--', 'views=front34', 'size=640',
                    'samples=48', 'transparent=1', 'zoom=0.62'], check=True, capture_output=True)
    im = Image.open(raw).convert('RGBA')
    os.remove(raw)
    im = im.crop(im.getbbox())
    side = int(max(im.size) * 1.12)
    sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2), im)
    a = sq.split()[3].point(lambda v: 255 if v > 40 else 0)
    ring = a.filter(ImageFilter.MaxFilter(13))
    out = Image.new('RGBA', sq.size, (0, 0, 0, 0))
    out.paste(Image.new('RGBA', sq.size, INK), (0, 0), ring)
    out.alpha_composite(sq)
    out.resize((256, 256), Image.LANCZOS).save(os.path.join(dest, 'item_%s.png' % n))
    print('icon', n)
