#!/usr/bin/env bash
# Native rules tests, then a wasm build.
set -euo pipefail
cd "$(dirname "$0")/.."
ODIN=${ODIN:-/home/yermom/ODIN/odin}
mkdir -p build
"$ODIN" test src -define:ODIN_TEST_THREADS=1 -out:build/tests -vet-unused -vet-shadowing
ODIN="$ODIN" tools/build.sh
