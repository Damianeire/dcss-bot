#!/bin/bash
# Play qw games headless in tmux, one after another, and report how each ended.
# Usage: tools/run-games.sh START_SEED COUNT [TIMEOUT_SECS]
# Status per game: ended (normal death or quit), LUA_ERROR, STALL (game clock
# frozen for 2 minutes) or TIMEOUT. Logs go to work/runs/.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/work/crawl/crawl-ref/source"
QW="$ROOT/qw"
RUNS="$ROOT/work/runs"
start=${1:-1}; count=${2:-1}; tmo=${3:-900}
mkdir -p "$RUNS"
(cd "$QW" && ./make-qw.sh >/dev/null 2>&1)
# Full-speed, auto-starting copy of the rc for unattended testing.
sed 's/^: DELAYED = true/: DELAYED = false/; s/^: AUTO_START = false/: AUTO_START = true/' \
  "$QW/qw.rc" > "$QW/qw-test.rc"
for ((s=start; s<start+count; s++)); do
  sess=qw$s; log=$RUNS/seed$s.log
  rm -f "$SRC/saves/qw$s.cs"
  tmux kill-session -t $sess 2>/dev/null
  tmux new-session -d -s $sess -x 120 -y 40 \
    "cd '$SRC' && ./crawl -lua-max-memory 128 -rc '$QW/qw-test.rc' -rcdir '$QW' -seed $s -name qw$s 2> '$log.stderr'"
  t=0; last=""; still=0; status=ended
  while tmux has-session -t $sess 2>/dev/null; do
    sleep 2; t=$((t+2))
    if [ $t -eq 4 ]; then tmux send-keys -t $sess Enter 2>/dev/null; fi
    screen=$(tmux capture-pane -p -t $sess 2>/dev/null)
    if grep -q "Lua error" <<<"$screen"; then status="LUA_ERROR"; break; fi
    now=$(grep -o "Time: [0-9.]*" <<<"$screen")
    if [ "$now" == "$last" ]; then still=$((still+2)); else still=0; last=$now; fi
    if [ $still -ge 120 ]; then status="STALL"; break; fi
    if [ $t -ge $tmo ]; then status="TIMEOUT"; break; fi
  done
  if tmux has-session -t $sess 2>/dev/null; then
    tmux capture-pane -p -t $sess > "$log.screen"
    tmux send-keys -t $sess Escape; sleep 1; tmux send-keys -t $sess C-p; sleep 1
    tmux capture-pane -p -t $sess > "$log"
    tmux kill-session -t $sess
  fi
  echo "seed $s: $status after ${t}s ($last)"
done
