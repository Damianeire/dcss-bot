# dcss-bot: instructions for Claude

Bots and tools for Dungeon Crawl Stone Soup (DCSS), played **offline only**. The owner
plays the DCSS **0.35 Tiles app on macOS**. He is technically literate (scripting,
automation, Lua-adjacent), so explain in full and skip the hand-holding. Write any
prose he'll read without em dashes, with minimal bold.

## Hard rules

1. **Never touch the online servers.** No connecting to WebTiles, CDO, CAO, CUE or any
   other public DCSS server, no scripts aimed at them, no accounts. Bots are banned
   there. Everything runs against a local build or the owner's local app.
2. **Test before every push.** For any change to `qw/source/` or `qw/qw.rc`:
   `tools/batch.sh <seed> 3 5` (15 games) must finish with every game `ended`: no
   `LUA_ERROR`, `STALL` or `TIMEOUT`. Use fresh seeds, not ones already used to tune.
   If a fix can't be made solid, keep it on a branch (`wip/<topic>`), not `main`.
3. **The Mac package must keep working.** After changing `qw/`, `mac/` or
   `tools/build-mac.sh`, rebuild with `tools/build-mac.sh`, check `dist/dcss-qw-mac/`,
   and tell the owner when he needs to download a new zip.
4. **Keep the port reviewable.** Commit 2 (`Port qw to DCSS 0.35`) against commit 1
   (upstream import) is the port. New changes go in separate, clearly described commits.
   Mark version-port changes in code with a `-- DCSS 0.35:` comment.
5. **Lua 5.4.** DCSS 0.35 embeds Lua 5.4 (0.32 used 5.1). No implicit `arg`, no
   `unpack` (use `table.unpack`), no `math.pow` (use `^`), no `setfenv`/`loadstring`.

## Layout

```
qw/                 qw bot (upstream crawl/qw, ported to 0.35)
  source/*.lua      bot logic; make-qw.sh concatenates it into qw/qw.lua
  qw.rc             rc file: crawl options plus `: LUA = ...` config lines
mac/                macOS launcher (Watch qw.command) and user README
tools/
  build-crawl.sh    clone + build DCSS 0.35.0 console into work/crawl (~20 min)
  run-games.sh      play seeds headless in tmux, report ended/LUA_ERROR/STALL/TIMEOUT
  batch.sh          parallel streams of run-games.sh
  summarise.py      XL, place, turns, killer per game from the crawl logfile
  build-mac.sh      dist/dcss-qw-mac.zip for the owner
work/               build and run output (gitignored)
dist/               built packages (gitignored)
```

## Setup (fresh cloud session)

```bash
sudo apt-get install -y build-essential bison flex libncurses-dev libsqlite3-dev zlib1g-dev pkg-config python3-yaml tmux zip
tools/build-crawl.sh
```

`tools/build-crawl.sh` takes a while; run it in the background. Bundled Lua comes from
the crawl `contrib/lua` submodule; no other submodules are needed for the console build.

## Testing and debugging

- Games are **deterministic per seed**: replay a problem seed with
  `tools/run-games.sh <seed> 1`.
- `run-games.sh` writes a full-speed, auto-start copy of the rc (`qw/qw-test.rc`); the
  committed `qw.rc` stays at watching speed with Tab to start.
- On `LUA_ERROR`, the error and line number are in `work/runs/seed<N>.log` (line numbers
  refer to the generated `qw/qw.lua`). On `STALL`, `seed<N>.log.screen` shows the screen
  before Escape was pressed (often an unanswered prompt) and `seed<N>.log` the message
  history.
- Morgue files: `work/crawl/crawl-ref/source/morgue/`. The Notes section keeps every
  `|||` line qw says, so it shows the bot's decisions leading up to a death.
- For a "busy but going nowhere" loop, replay with `: DEBUG_MODE = true` and
  `: DEBUG_CHANNELS = { "plans" }` in a copy of the rc to see which plan runs each turn.
  `crawl.take_note(...)` is handy for logging state that survives into the morgue.
- When the bot answers a prompt wrongly or not at all, the prompt text lives in the
  crawl source (`yesno(`, `confirm_prompt(`); handle it in `c_answer_prompt` in
  `qw/source/io.lua`.
- For an infinite Lua loop (STALL with crawl at 100% CPU), clua has no `debug`
  library, so no traceback. Build a test-only binary with it: add
  `{LUA_DBLIBNAME, luaopen_debug},` to `lua_core_libs` in `clua.cc`, build, copy to
  `crawl-luadebug`, restore the normal binary and source. Then patch the generated
  `qw/qw.lua` (not the source) to set `debug.sethook(qw.update_coroutine, f, "",
  1000000)` before the resume in `run_qw`, where `f` errors with
  `debug.traceback()` after a few hundred calls. That found the distance-map hang.
- Lua API reference: the `l-*.cc` files in `work/crawl/crawl-ref/source/`. When
  something qw calls is missing, search crawl history for its replacement
  (`git log -S'name' -- crawl-ref/source/l-*.cc` in a blobless clone).

## 0.35 changes already handled

ability_table/abilities -> `you.ability_info()`; `spells.path` -> `view.beam_path`;
single-value stats; `monster:range()` instead of `has_known_ranged_attack()`;
`item.is_identified`; split gear/consumable inventory (52 gear slots, consumables at
inv index 52+, letters overlap between the two); `item.drop()` refuses equipped
items; renamed mutations ("renounce potions/scrolls"); "Really equip" prompts; quit
confirms with the word "quit"; the -Move status (`you.status("immotile")`). See
commit 2 and `mac/README.md` for the full list.

## Mac package details

- The launcher runs the app binary directly:
  `/Applications/Dungeon Crawl Stone Soup - Tiles.app/Contents/MacOS/Dungeon Crawl Stone Soup - Tiles`
  with `-lua-max-memory 128 -rc <qw.rc> -rcdir <folder> -morgue ~/qw-dcss/morgue`.
- `save_dir = ~/qw-dcss/saves/` in the rc keeps the bot's saves and scores separate from
  the owner's. `morgue_dir` in an rc does **not** expand `~`, hence the `-morgue` flag.
- The package has never been run on a real Mac by Claude; only the owner can confirm it.

## Coaching

`coach/coach.lua` runs in the owner's own games via `include = coach.rc` at the end of
his `init.txt` (`~/Library/Application Support/Dungeon Crawl Stone Soup/`). It must:

- run within the default 16 MB clua limit (no `-lua-max-memory` in normal play);
- never break the game (everything runs under `pcall`; on error it disables itself);
- chain onto any existing `ready()` rather than replace it;
- keep on-screen messages short and only list identified items.

Everything it flags goes to the Notes (`COACH ...` lines) with a ten-turn follow-up, so
the owner's morgue files (`.../Dungeon Crawl Stone Soup/morgue/`) are the review material.
Test changes two ways: alongside qw (add `include = <abs path>/dist/coach.rc` to a test
rc after `include = qw.lua`), and standalone with a minimal rc and default memory,
driving the game with tmux keys. Check the morgue Notes and that no `Lua error` appears.

## Commits

Clear messages describing the change in DCSS terms. Author commits as the owner's
GitHub no-reply address (`Damianeire@users.noreply.github.com`), never a personal email.
