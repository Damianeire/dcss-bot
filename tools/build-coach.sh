#!/bin/bash
# Wrap coach/coach.lua as an rc include: dist/coach.rc
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$ROOT/dist"
{ echo "# DCSS coach. Add 'include = coach.rc' as the LAST line of init.txt."
  echo "<"; cat "$ROOT/coach/coach.lua"; echo ">"; } > "$ROOT/dist/coach.rc"
echo "Built dist/coach.rc"
