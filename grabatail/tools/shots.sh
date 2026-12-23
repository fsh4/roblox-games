#!/bin/bash
# play scenarios offline and draw their frames as one sheet
# tools/shots.sh "first:hub ride leap" "panels:shop book"      (PHONE=1 for a phone screen, NOBUILD=1 to skip the build)
cd "$(dirname "$0")/.." || exit 1
SP=${SP:-/tmp/claude-0/s/948013194697/scratchpad}
OUT=$SP/gat/${OUT:-shots}
mkdir -p "$OUT"
ALL=""
[ -z "$NOBUILD" ] && tools/build.sh 12 | grep -v "Building\|Built\|WARN\|^hub"
for job in "$@"; do
  file=${job%%:*}; names=${job#*:}; arg=${file#*,}; [ "$arg" = "$file" ] && arg=""; file=${file%%,*}; ALL="$ALL $names"; json=${PHONE:+m}$file$arg
  (
    lune run tools/sim/$file.luau $arg ${PHONE:+phone} 2>&1 | head -${LINES_MAX:-40}
    ONLY="^($(echo $names | tr ' ' '|'))$" node tools/view/shoot.js $PWD/build/$json.json $OUT ${SCALE:-1} 2>&1 | sort | uniq -c | grep -v "smoke_main\|404" | head -12
  ) &
done
wait
python3 - "$OUT" "$ALL" <<'P'
import sys
from PIL import Image
out,names=sys.argv[1],sys.argv[2].split()
ims=[Image.open(f"{out}/{n}.png").convert("RGB") for n in names]
if len(ims)>1:
    cols=2 if len(ims)<5 else 3
    w=960 if cols==2 else 640
    cells=[m.resize((w,round(m.height*w/m.width)),Image.LANCZOS) for m in ims]
    h=max(c.height for c in cells); rows=-(-len(cells)//cols)
    o=Image.new("RGB",(w*cols,h*rows))
    for i,c in enumerate(cells): o.paste(c,((i%cols)*w,(i//cols)*h))
    o.save(f"{out}/grid.png")
else: ims[0].save(f"{out}/grid.png")
P
