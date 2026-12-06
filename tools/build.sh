#!/usr/bin/env bash
# Builds the wasm game into build/web, ready to serve. OPT=size for a shipping build.
set -euo pipefail
cd "$(dirname "$0")/.."
ODIN=${ODIN:-/home/yermom/ODIN/odin}
OUT=build/web
mkdir -p "$OUT"
"$ODIN" build src -target:js_wasm32 -out:"$OUT/game.wasm" -o:"${OPT:-speed}" -vet-unused -vet-shadowing "$@"
cp web/index.html "$OUT/"
cp "$("$ODIN" root)/core/sys/wasm/js/odin.js" "$OUT/"
cp assets/tileset.png "$OUT/"
cp assets/fonts/dbyte_1x.png "$OUT/"
cp web/lootlocker.js "$OUT/"
mkdir -p "$OUT/sfx"
cp web/sfx/*.wav "$OUT/sfx/"
echo "built $OUT ($(du -sh "$OUT" | cut -f1))"
