#!/bin/bash
# puts the parked Storybook zone into the game: run from anywhere in a clean repo, with SP (work folder) and RBX_KEY_FILE set
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE/../../.."
test -z "$(git status --porcelain)" || { echo "commit your changes first"; exit 1; }
: "${SP:?}" "${RBX_KEY_FILE:?}"
export GAT_TMP="${GAT_TMP:-$SP/gat}"
git apply --3way --directory="$(git rev-parse --show-prefix)" "$HERE/storybook.patch"
python3 tools/vox/addzone.py Story story props15 20
python3 tools/vox/addgate.py
PETS="Chapterjaw Blotopus Snipbeak CastleSnail Teapotamus Beanstalker Clockoo MoonJester LampMoth Oddle Unwritten"
NAMES="W_Story P_20"
for pet in $PETS; do NAMES="$NAMES A_$pet B_$pet"; done
for name in $NAMES; do python3 tools/vox/build.py upload "$name"; done
for name in $NAMES; do python3 tools/pack.py "$name"; done
cp "$HERE"/images/Animals?7.png assets/images/
python3 tools/media.py images
bash tools/build.sh
echo "now: bash tools/run/all.sh, tools/assets_check.py fix, cloud.py save, cloudtest, publish"
