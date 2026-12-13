#!/bin/bash
# Build the macOS watching package: dist/dcss-qw-mac.zip
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/dist/dcss-qw-mac"
rm -rf "$OUT" "$ROOT/dist/dcss-qw-mac.zip"; mkdir -p "$OUT"
(cd "$ROOT/qw" && ./make-qw.sh >/dev/null 2>&1)
cp "$ROOT/qw/qw.lua" "$OUT/qw.lua"
{ cat <<'HDR'
# qw bot, set up for watching in the DCSS 0.35 Tiles app on macOS.
# Keep the bot's saves and scores away from your own games (the morgue folder
# is set by the launcher).
save_dir = ~/qw-dcss/saves/

HDR
  cat "$ROOT/qw/qw.rc"; } > "$OUT/qw.rc"
cp "$ROOT/mac/Watch qw.command" "$ROOT/mac/README.md" "$OUT/"
chmod +x "$OUT/Watch qw.command"
(cd "$ROOT/dist" && zip -qr dcss-qw-mac.zip dcss-qw-mac)
echo "Built dist/dcss-qw-mac.zip"
