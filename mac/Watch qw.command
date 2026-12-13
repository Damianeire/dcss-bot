#!/bin/bash
# Double-click to start DCSS Tiles with the qw bot loaded.
# In game: start a new game, then press Tab to start or stop the bot.
DIR="$(cd "$(dirname "$0")" && pwd)"
APP="/Applications/Dungeon Crawl Stone Soup - Tiles.app/Contents/MacOS/Dungeon Crawl Stone Soup - Tiles"
if [ ! -x "$APP" ]; then
  APP="$(ls /Applications/Dungeon\ Crawl\ Stone\ Soup*Tiles*.app/Contents/MacOS/* 2>/dev/null | head -1)"
fi
if [ ! -x "$APP" ]; then
  echo "Couldn't find the DCSS Tiles app in /Applications."; read -n1 -p "Press a key to close."; exit 1
fi
mkdir -p "$HOME/qw-dcss/saves" "$HOME/qw-dcss/morgue"
exec "$APP" -lua-max-memory 128 -rc "$DIR/qw.rc" -rcdir "$DIR" -morgue "$HOME/qw-dcss/morgue"
