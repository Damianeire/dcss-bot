#!/bin/bash
# Build the DCSS console binary used for headless testing.
# Usage: tools/build-crawl.sh [VERSION]   (default 0.35.0)
# Needs: build-essential bison flex libncurses-dev libsqlite3-dev zlib1g-dev
#        pkg-config python3-yaml
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION=${1:-0.35.0}
CRAWL="$ROOT/work/crawl"
if [ ! -d "$CRAWL" ]; then
  git clone --depth 1 --branch "$VERSION" https://github.com/crawl/crawl.git "$CRAWL"
fi
git -C "$CRAWL" submodule update --init --depth 1 crawl-ref/source/contrib/lua
make -C "$CRAWL/crawl-ref/source" -j"$(nproc)" BUILD_LUA=y
"$CRAWL/crawl-ref/source/crawl" -version | head -1
