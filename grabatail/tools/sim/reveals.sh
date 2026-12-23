#!/bin/bash
# the crate reveal of nine very different animals on PC and phone: tools/sim/reveals.sh <outdir>
cd "$(dirname "$0")/../.." || exit 1
OUT=$1; mkdir -p "$OUT/pc" "$OUT/phone"
(lune run tools/sim/reveals.luau && node tools/view/shoot.js "$PWD/build/reveals.json" "$OUT/pc" 1 > /dev/null 2>&1) &
(lune run tools/sim/reveals.luau phone && node tools/view/shoot.js "$PWD/build/mreveals.json" "$OUT/phone" 1 > /dev/null 2>&1) &
wait
python3 - "$OUT" <<'PY'
import sys
from PIL import Image
b = sys.argv[1]
o = Image.new("RGB", (480 * 5, 270 * 2 + 222 * 2))
for i in range(9):
    o.paste(Image.open(f"{b}/pc/v{i + 1}.png").convert("RGB").resize((480, 270)), ((i % 5) * 480, (i // 5) * 270))
    o.paste(Image.open(f"{b}/phone/v{i + 1}.png").convert("RGB").resize((480, 222)), ((i % 5) * 480, 540 + (i // 5) * 222))
o.save(b + "/grid.png")
PY
