#!/bin/bash
# rebuild every preview model into $SP/gat/glb (only needed for renders, the game uses uploaded ids)
export SP=${SP:-/tmp/gatwork}
cd "$(dirname "$0")/../vox" || exit 1
mkdir -p "$SP/gat/glb" "$SP/r"
cp -r ../../src/shared/Data "$SP/r/data_before"
python3 build.py build >"$SP/r/m_build.txt" 2>&1
python3 charms.py build >"$SP/r/m_charms.txt" 2>&1 &
python3 giant.py build >"$SP/r/m_giant.txt" 2>&1 &
wait
python3 titans.py build >"$SP/r/m_titans.txt" 2>&1
echo "models: $(ls "$SP/gat/glb"/*.glb | wc -l)"
cp "$SP/r/data_before/"* ../../src/shared/Data/ && rm -r "$SP/r/data_before"
