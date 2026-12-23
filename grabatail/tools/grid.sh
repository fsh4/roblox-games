#!/bin/bash
# grid.sh out.png width file ... : pictures side by side on green
python3 - "$@" <<'P'
import sys
from PIL import Image
out, w, files = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
ims = [Image.open(f).convert("RGBA") for f in files]
ims = [i.resize((w, round(i.height * w / i.width))) for i in ims]
g = Image.new("RGB", (w * len(ims), max(i.height for i in ims)), (110, 200, 120))
for k, i in enumerate(ims):
    g.paste(i, (k * w, 0), i)
g.save(out)
P
