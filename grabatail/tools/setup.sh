#!/bin/bash
# prepares an empty cloud machine: rojo, lune, luau-lsp, three, fonts
SP=${SP:-/tmp/gatwork}
mkdir -p "$SP/lsp" "$SP/dl" "$SP/viewer" "$SP/r" ~/.cargo/bin
cd "$SP/dl" || exit 1
G=https://github.com
get() { [ -s "$2" ] || curl -sfL -m 120 -o "$2" "$1" || { echo "download failed: $1"; exit 1; }; }
unpack() { python3 -I -c "import sys,zipfile; zipfile.ZipFile(sys.argv[1]).extract(sys.argv[2], sys.argv[3])" "$1" "$2" "$3" && chmod +x "$3/$2"; }
if [ ! -x ~/.cargo/bin/rojo ]; then get $G/rojo-rbx/rojo/releases/download/v7.7.1/rojo-7.7.1-linux-x86_64.zip rojo.zip; unpack rojo.zip rojo ~/.cargo/bin; fi
if [ ! -x ~/.cargo/bin/lune ]; then get $G/lune-org/lune/releases/download/v0.11.2/lune-0.11.2-linux-x86_64.zip lune.zip; unpack lune.zip lune ~/.cargo/bin; fi
if [ ! -x "$SP/lsp/luau-lsp" ]; then get $G/JohnnyMorganz/luau-lsp/releases/download/1.71.0/luau-lsp-linux-x86_64.zip lsp.zip; unpack lsp.zip luau-lsp "$SP/lsp"; fi
get https://luau-lsp.pages.dev/type-definitions/globalTypes.None.d.luau "$SP/lsp/globalTypes.d.luau"
[ -d "$SP/viewer/node_modules/three" ] || (cd "$SP/viewer" && npm install --silent --no-fund --no-audit three@0.169.0 >/dev/null 2>&1)
ln -sf ~/.cargo/bin/lune /usr/local/bin/lune 2>/dev/null
ln -sf ~/.cargo/bin/rojo /usr/local/bin/rojo 2>/dev/null
echo "rojo $(~/.cargo/bin/rojo --version), $(~/.cargo/bin/lune --version), lsp $("$SP/lsp/luau-lsp" --version), three $(ls "$SP/viewer/node_modules" 2>/dev/null | grep -c three)"
