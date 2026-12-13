# dcss-bot

Bots for playing Dungeon Crawl Stone Soup **offline**, on a local install.
Nothing here connects to the online servers, which ban bots.

## What's here

| Path | What it is |
|---|---|
| `qw/` | The [qw](https://github.com/crawl/qw) bot, ported from DCSS 0.32 to **0.35**. First commit is upstream as imported; the port is the second commit. |
| `mac/` | Launcher and notes for watching qw in the macOS Tiles app. |
| `coach/` | In-game coach for your own play: warnings plus a reviewable record in the morgue Notes. See [coach/README.md](coach/README.md). |
| `tools/` | Headless build, test and packaging scripts (Linux). |

The full list of port changes is in [mac/README.md](mac/README.md#what-was-changed-for-035).

## Watching qw on a Mac

Download `dcss-qw-mac.zip` (built by `tools/build-mac.sh`), unzip it, double-click
`Watch qw.command`, start a game and press Tab. Details in [mac/README.md](mac/README.md).

## Testing headless (Linux)

```bash
sudo apt-get install -y build-essential bison flex libncurses-dev libsqlite3-dev zlib1g-dev pkg-config python3-yaml tmux zip
```

```bash
tools/build-crawl.sh            # clones and builds DCSS 0.35.0 console into work/crawl
```

```bash
tools/run-games.sh 1 5          # play seeds 1-5 one after another
```

```bash
tools/batch.sh 100 3 6          # 3 parallel streams of 6 games (seeds 100-105, 110-115, 120-125)
```

```bash
tools/summarise.py 100 130      # level, place, turns and killer per game
```

```bash
tools/build-mac.sh              # dist/dcss-qw-mac.zip
```

```bash
tools/build-coach.sh            # dist/coach.rc
```

Each game ends as `ended` (death or quit), `LUA_ERROR`, `STALL` (game clock frozen for two
minutes) or `TIMEOUT`. Logs and the last screen go to `work/runs/`; morgue files to
`work/crawl/crawl-ref/source/morgue/`. Games are deterministic per seed, so a problem
seed can be replayed.

## Current results (DCSS 0.35.0, Gargoyle Berserker of Trog)

Over 33 test games: median experience level 7, most deaths on D:4 to D:9, best runs
reaching level 17 in the Lair branches. No Lua errors or stalls in the last 18-game batch.

## Next

- Use the coach in real games and review the morgue files it annotates.
- Tune the coach's thresholds and add checks based on what the reviews show
  (for example fighting in the open, unexplored retreat routes, skill spread).
