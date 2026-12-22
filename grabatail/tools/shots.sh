#!/bin/bash
# run a scenario and render its frames as one contact sheet: tools/shots.sh first "hub ride"
cd "$(dirname "$0")/.." || exit 1
SP=${SP:-/tmp/claude-0/s/948013194697/scratchpad}
OUT=$SP/gat/shots
[ -z "$NOBUILD" ] && tools/build.sh 12 | grep -v "Building\|Built\|WARN\|^hub"
lune run tools/sim/$1.luau ${ARGS} 2>&1 | head -${LINES_MAX:-40}
ONLY="^($(echo $2 | tr ' ' '|'))$" node tools/view/shoot.js $PWD/build/$1.json $OUT ${SCALE:-1} 2>&1 | sort | uniq -c | grep -v smoke_main | head -20
python3 - "$OUT" "$2" <<'P'
import sys
from PIL import Image
out,names=sys.argv[1],sys.argv[2].split()
ims=[Image.open(f"{out}/{n}.png").convert("RGB") for n in names]
if len(ims)>1:
    cols=2 if len(ims)<5 else 3
    w=960 if cols==2 else 640
    cells=[m.resize((w,round(m.height*w/m.width))) for m in ims]
    h=max(c.height for c in cells); rows=-(-len(cells)//cols)
    o=Image.new("RGB",(w*cols,h*rows))
    for i,c in enumerate(cells): o.paste(c,((i%cols)*w,(i//cols)*h))
    o.save(f"{out}/grid.png")
else: ims[0].save(f"{out}/grid.png")
P
