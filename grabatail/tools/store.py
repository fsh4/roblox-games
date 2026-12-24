"""Create the passes and products named in src/shared/Products.luau that have no id yet, and write the ids back.
python3 tools/store.py icons   draws the icons only
python3 tools/store.py create  creates what is missing"""
import json
import os
import re
import sys
import urllib.error
import urllib.request
import uuid

from PIL import Image, ImageDraw, ImageFilter

import cloud

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
UNIVERSE = 6019046692
SOURCE = os.path.join(ROOT, "src/shared/Products.luau")
OUT = os.path.join(ROOT, "assets/store")
SHEETS = {"Vip": ("Gloss", 6), "Trailer": ("Extra", 5), "Auto": ("Extra", 9), "Night": ("Toy", 11)}
CELLS = {"Grip": 8, "Coins": 9, "Luck": 10, "Chance": 11, "Coins1": 12, "Coins2": 13, "Coins3": 14}
COLORS = {"Vip": "ffc21a", "Trailer": "ff5a5a", "Auto": "5fb4ff", "Night": "b98cff", "Grip": "ff5fa2", "Coins": "5fb4ff", "Luck": "8ee53f", "Chance": "ff5fa2", "Coins1": "5fb4ff", "Coins2": "8ee53f", "Coins3": "b98cff"}


def icon(key, sheet="Gear", columns=4, cell=None, color=None):
    pages = Image.open(os.path.join(ROOT, f"assets/images/{sheet}.png")).convert("RGBA")
    cell = CELLS[key] if cell is None else cell
    size = 1024 // columns
    x, y = cell % columns * size, cell // columns * size
    art = pages.crop((x, y, x + size, y + size))
    art = art.crop(art.getbbox())
    scale = 372 / max(art.size)
    art = art.resize((round(art.width * scale), round(art.height * scale)), Image.LANCZOS)
    tone = tuple(int((color or COLORS[key])[i:i + 2], 16) for i in (0, 2, 4))
    light = tuple(min(255, int(c + (255 - c) * 0.32)) for c in tone)
    card = Image.new("RGBA", (512, 512), tone + (255,))
    draw = ImageDraw.Draw(card)
    for i in range(12):
        if i % 2 == 0:
            draw.pieslice((-300, -300, 812, 812), i * 30, i * 30 + 30, fill=light + (255,))
    at = ((512 - art.width) // 2, (512 - art.height) // 2)
    shade = Image.new("RGBA", card.size, (0, 0, 0, 0))
    shade.paste((43, 35, 80, 120), (at[0], at[1] + 16), art.getchannel("A"))
    card = Image.alpha_composite(card, shade.filter(ImageFilter.GaussianBlur(5)))
    card.alpha_composite(art, at)
    path = os.path.join(OUT, key + ".png")
    card.convert("RGB").save(path)
    return path


def send(url, fields, image, file="imageFile"):
    mark = uuid.uuid4().hex
    body = b""
    for name, value in fields.items():
        body += f'--{mark}\r\nContent-Disposition: form-data; name="{name}"\r\n\r\n{value}\r\n'.encode()
    with open(image, "rb") as handle:
        body += f'--{mark}\r\nContent-Disposition: form-data; name="{file}"; filename="icon.png"\r\nContent-Type: image/png\r\n\r\n'.encode() + handle.read() + b"\r\n"
    body += f"--{mark}--\r\n".encode()
    request = urllib.request.Request(url, data=body, method="POST", headers={"x-api-key": cloud.api_key(), "Content-Type": f"multipart/form-data; boundary={mark}"})
    try:
        with urllib.request.urlopen(request, timeout=60) as reply:
            return reply.status, json.loads(reply.read())
    except urllib.error.HTTPError as problem:
        return problem.code, problem.read().decode()[:400]


def main():
    os.makedirs(OUT, exist_ok=True)
    text = open(SOURCE).read()
    split = text.index("Items = (")
    rows = re.finditer(r'\{ Key = "(\w+)", Id = (\d+), Name = "([^"]+)", Price = (\d+),(?: Coins = \d+,)? Line = "([^"]+)"(?:, Icon = "\w+", Paint = "\w+")? \}', text)
    for row in list(rows):
        key, known, name, price, line = row.groups()
        sheet, cell = SHEETS.get(key, ("Gear", None))
        path = icon(key, sheet, 4, cell)
        if sys.argv[1] != "create" or known != "0":
            continue
        kind = "game-passes/v1/universes/%d/game-passes" if row.start() < split else "developer-products/v2/universes/%d/developer-products"
        status, reply = send("https://apis.roblox.com/" + kind % UNIVERSE, {"name": name, "description": line, "price": price, "isForSale": "true"}, path)
        number = isinstance(reply, dict) and (reply.get("gamePassId") or reply.get("productId") or reply.get("id"))
        print(key, status, number or reply)
        if number:
            text = open(SOURCE).read().replace(f'{{ Key = "{key}", Id = 0,', f'{{ Key = "{key}", Id = {number},')
            open(SOURCE, "w").write(text)


def badges():
    source = os.path.join(ROOT, "src/shared/Badges.luau")
    names = re.findall(r'^\ta\("(\w+)"', open(os.path.join(ROOT, "src/shared/Animals.luau")).read(), re.M)
    os.makedirs(OUT, exist_ok=True)
    for key, known, animal, color, name, line in re.findall(r'Key = "(\w+)", Id = (\d+), Animal = "(\w+)", Color = "(\w+)", Name = "([^"]+)", Line = "([^"]+)"', open(source).read()):
        at = names.index(animal)
        path = icon("Badge" + key, f"AnimalsN{at // 16 + 1}", 4, at % 16, color)
        if sys.argv[1] != "badges" or known != "0":
            continue
        status, reply = send(f"https://apis.roblox.com/legacy-badges/v1/universes/{UNIVERSE}/badges", {"name": name, "description": line, "paymentSourceType": "1", "expectedCost": "0", "isActive": "true"}, path, "files")
        number = isinstance(reply, dict) and reply.get("id")
        print(key, status, number or reply)
        if number:
            text = open(source).read().replace(f'{{ Key = "{key}", Id = 0,', f'{{ Key = "{key}", Id = {number},')
            open(source, "w").write(text)


badges() if sys.argv[1].startswith("badge") else main()
