#!/bin/bash
# Run several streams of games in parallel.
# Usage: tools/batch.sh FIRST_SEED STREAMS GAMES_PER_STREAM [TIMEOUT_SECS]
# Stream i plays seeds FIRST_SEED + 10*i onwards.
DIR="$(cd "$(dirname "$0")" && pwd)"
for ((i=0; i<$2; i++)); do
  "$DIR/run-games.sh" $(( $1 + 10*i )) "$3" "${4:-1500}" &
done
wait
echo "BATCH DONE"
