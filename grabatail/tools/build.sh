#!/bin/bash
# build the place file and type-check the code
cd "$(dirname "$0")/.." || exit 1
SP=${SP:-/tmp/claude-0/s/948013194697/scratchpad}
mkdir -p build
lune run tools/hub_build.luau || exit 1
~/.cargo/bin/rojo sourcemap default.project.json -o sourcemap.json >/dev/null || exit 1
~/.cargo/bin/rojo build default.project.json -o build/game.rbxl || exit 1
python3 tools/slim.py build/game.rbxl || exit 1
$SP/lsp/luau-lsp analyze --definitions=$SP/lsp/globalTypes.d.luau --sourcemap=sourcemap.json --no-strict-dm-types src 2>&1 | grep -v "^\[INFO\]\|^\[WARN\]\|ProfileStore.luau" | tee build/lint.txt | head -${1:-60}
echo "lint lines: $(wc -l < build/lint.txt)"
