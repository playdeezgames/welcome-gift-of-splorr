#!/usr/bin/env bash
# Builds the GitHub Pages site: tests, a size-optimised web build, copied into docs/. Never commits, never pushes.
# Usage: tools/pages.sh   (then commit docs/ and, when told to, git push)
set -euo pipefail
cd "$(dirname "$0")/.."
ODIN=${ODIN:-/home/yermom/ODIN/odin}
mkdir -p build
"$ODIN" test src -define:ODIN_TEST_THREADS=1 -out:build/tests
ODIN="$ODIN" OPT=size tools/build.sh
rm -rf docs
mkdir docs
cp -r build/web/. docs/
touch docs/.nojekyll
echo "docs/ ready ($(du -sh docs | cut -f1)). Site: https://playdeezgames.github.io/welcome-gift-of-splorr/"
