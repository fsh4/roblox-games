"""python gloss.py <catalog dir>: assets/images/Gloss.png and Gloss2.png from the catalog icons and the svg drawings in assets/icons"""
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL, ROOM = 256, 244
INK = (14, 18, 46)
SHEETS = {
    "Gloss": ["ShopBasket_Glossy", "Book_Glossy_v2", "PetPaw_Glossy", "Gift_Glossy", "Settings_Glossy", "Trophy_Glossy", "Crown_Glossy", "Luck_2x_Glossy", "Cash_Glossy", "Trade_Glossy_v2", "Sound_Glossy", "Music_Glossy", "Energy_Glossy", "Target_Glossy", "Stats_Glossy", "Rocket_Glossy"],
    "Gloss2": ["Check_Bold", "Cross_Bold", "Cursor_Hand_Bold", "Arrow_Forward_Bold", "*coin", "*mute:Sound_Glossy", "*mute:Music_Glossy", "@Barn", "@Road", "@Lock", "@Up", "@Fence", "Arrow_Back_Bold", "@Tails", "*pink:Energy_Glossy", "@Bull"],
}


def fit(image):
    image = image.crop(image.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox())
    k = ROOM / max(image.size)
    image = image.resize((max(1, round(image.width * k)), max(1, round(image.height * k))), Image.LANCZOS)
    cell = Image.new("RGBA", (CELL, CELL))
    cell.alpha_composite(image, ((CELL - image.width) // 2, (CELL - image.height) // 2))
    return cell


def navy(image):
    a = np.asarray(image).astype(float)
    dark = np.clip(1 - a[..., :3].max(-1) / 46, 0, 1)[..., None]
    a[..., :3] = a[..., :3] * (1 - dark) + np.array(INK) * dark
    return Image.fromarray(a.astype("uint8"), "RGBA")


def outline(image, width):
    size = image.width + width * 6
    big = Image.new("RGBA", (size, size))
    big.alpha_composite(image, (width * 3, width * 3))
    alpha = big.getchannel("A")
    fat = alpha
    for _ in range(width):
        fat = fat.filter(ImageFilter.MaxFilter(3)) if _ % 2 else ImageChops.lighter(fat, ImageChops.lighter(ImageChops.lighter(ImageChops.offset(fat, 1, 0), ImageChops.offset(fat, -1, 0)), ImageChops.lighter(ImageChops.offset(fat, 0, 1), ImageChops.offset(fat, 0, -1))))
    fat = fat.filter(ImageFilter.GaussianBlur(3)).point(lambda v: max(0, min(255, int((v - 90) * 4))))
    back = Image.new("RGBA", big.size, INK + (0,))
    back.putalpha(fat)
    back.alpha_composite(big)
    return back


def drawings(names, out):
    script = "const{chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:512,height:512}});const fs=require('fs');for(const n of process.argv[2].split(',')){await p.setContent('<style>body{margin:0}</style>'+fs.readFileSync(process.argv[1]+'/'+n+'.svg','utf8'));await p.screenshot({path:process.argv[3]+'/'+n+'.png',omitBackground:true})}await b.close()})()"
    subprocess.run(["node", "-e", script, ROOT + "/assets/icons", ",".join(names), out], check=True)


def coin(folder):
    image = Image.open(folder + "/Coin_Bold.png").convert("RGBA")
    w = image.width
    draw = ImageDraw.Draw(image)
    c = w / 2
    a = np.asarray(image)
    face = tuple(int(v) for v in a[int(c * 0.62), int(c)][:3])
    r = w * 0.225
    draw.ellipse((c - r, c - r, c + r, c + r), fill=face + (255,))
    paw = Image.new("L", (w * 2, w * 2))
    d = ImageDraw.Draw(paw)
    for x, y, rx, ry in ((0, 0.075, 0.105, 0.085), (-0.14, -0.035, 0.044, 0.058), (-0.052, -0.115, 0.046, 0.062), (0.052, -0.115, 0.046, 0.062), (0.14, -0.035, 0.044, 0.058)):
        d.ellipse([(c + (x - rx) * w) * 2, (c + (y - ry) * w) * 2, (c + (x + rx) * w) * 2, (c + (y + ry) * w) * 2], fill=255)
    paw = paw.resize((w, w), Image.LANCZOS)
    image.paste(Image.new("RGBA", image.size, (255, 236, 130, 255)), (0, int(w * 0.012)), paw)
    image.paste(Image.new("RGBA", image.size, (214, 112, 10, 255)), (0, 0), paw)
    return image


def pink(folder, name):
    image = Image.open(f"{folder}/{name}.png").convert("RGBA")
    h, s, v = image.convert("RGB").convert("HSV").split()
    warm = np.asarray(h).astype(int)
    turned = np.where(warm < 60, (232 - (warm - 28) * .3), warm).astype("uint8")
    out = Image.merge("HSV", (Image.fromarray(turned, "L"), s.point(lambda x: int(x * .72)), v)).convert("RGBA")
    out.putalpha(image.getchannel("A"))
    return out


def mute(folder, name):
    image = Image.open(f"{folder}/{name}.png").convert("RGBA")
    grey = image.convert("L").point(lambda v: int(v * 0.75 + 40)).convert("RGB")
    grey = Image.blend(image.convert("RGB"), grey, 0.85)
    grey.putalpha(image.getchannel("A"))
    cell = fit(navy(grey))
    cross = Image.open(folder + "/Cross_Bold.png").convert("RGBA").resize((150, 150), Image.LANCZOS)
    cell.alpha_composite(navy(cross), (CELL - 146, CELL - 146))
    return cell


def main(folder):
    out = os.environ["SP"] + "/gat/svg"
    os.makedirs(out, exist_ok=True)
    drawings([n[1:] for names in SHEETS.values() for n in names if n[0] == "@"], out)
    for sheet, names in SHEETS.items():
        page = Image.new("RGBA", (CELL * 4, CELL * 4))
        for i, name in enumerate(names):
            if name[0] == "@":
                cell = fit(outline(Image.open(f"{out}/{name[1:]}.png").convert("RGBA"), 19))
            elif name == "*coin":
                cell = fit(navy(coin(folder)))
            elif name.startswith("*pink:"):
                cell = fit(navy(pink(folder, name[6:])))
            elif name.startswith("*mute:"):
                cell = mute(folder, name[6:])
            else:
                cell = fit(navy(Image.open(f"{folder}/{name}.png").convert("RGBA")))
            page.alpha_composite(cell, (i % 4 * CELL, i // 4 * CELL))
        page.save(f"{ROOT}/assets/images/{sheet}.png")


main(sys.argv[1])
