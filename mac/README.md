# qw for DCSS 0.35 Tiles (macOS)

qw is the DCSS devteam's bot, ported here to DCSS 0.35. It runs entirely
inside your offline Tiles app. Nothing touches the online servers.

## Install

1. Update DCSS to 0.35 (crawl.develz.org, macOS Tiles build) and keep the app
   in /Applications with its usual name:
   `Dungeon Crawl Stone Soup - Tiles.app`
2. Put this folder anywhere, for example `~/Documents/dcss-qw-mac`.
3. Make the launcher executable once, in Terminal:

       chmod +x ~/Documents/dcss-qw-mac/"Watch qw.command"

## Watch it play

1. Double-click `Watch qw.command`. Terminal opens and starts the Tiles app
   with the bot loaded. The first time, macOS may block it: right-click the
   file, choose Open, then confirm.
2. The game starts as player "qw" with a Gargoyle Berserker (set by the
   `combo` line in qw.rc). Press Enter at the start screen if asked.
3. Press Tab to start the bot. Press Tab again to pause it and take over.

When the character dies, start a new game and press Tab again.

## Where the bot's games go

The bot keeps its own saves, scores and morgue files in `~/qw-dcss/`, so they
don't mix with your games. Its character dumps are in `~/qw-dcss/morgue/`.

Launching the Tiles app normally (from the Dock or Applications) is unchanged.
It uses your own settings and saves.

## Settings worth changing (in qw.rc)

| Line | What it does |
|---|---|
| `: DELAY_TIME = 125` | Milliseconds between moves. Raise it to 250 or more to follow the action more easily. |
| `: DELAYED = true` | Set to false to let it play at full speed. |
| `combo = GrBe.handaxe` | Species, background and weapon. qw does best with GrFi, GrBe, MiFi, MiBe. |
| `: GOD_LIST = {...}` | Gods it may worship. Trog and Okawaru suit it best. |
| `: AUTO_START = false` | Set to true to start the bot automatically with each game. |
| `: MELEE_RETREAT = true` | When several melee enemies can reach it, step back to a corridor or doorway so fewer can attack at once. Set to false for upstream behaviour. |

## What was changed for 0.35

qw upstream supports DCSS 0.32. The 0.35 changes:

- DCSS moved from Lua 5.1 to Lua 5.4 (implicit `arg`, `unpack`, `math.pow`).
- `you.ability_table()` / `you.abilities()` became `you.ability_info()`.
- `spells.path()` became `view.beam_path()`.
- Stats return one value (stat drain is gone from the game).
- `monster:has_known_ranged_attack()` became `monster:range()`.
- `item.fully_identified` became `item.is_identified`.
- The inventory is split into gear and consumables tabs, so drops go through
  `item.drop()` rather than menu keys.
- Equipped items are taken off before dropping (`item.drop()` refuses them).
- Inventory space counts gear only (consumables have their own pack in 0.35).
- Renamed mutations ("renounce potions/scrolls"); unknown mutation names no
  longer crash the bot.
- Answers 0.35's new "Really equip ...?" and "Spend multiple turns changing
  equipment ...?" prompts.
- Removed an rc glyph line (`cset = cloud:xa4`) that 0.35 rejects.

Further changes go beyond the version port:

- Upstream bug fix: `can_berserk()` contained `not you.transform() == "lich"`,
  which Lua reads as `(not x) == "lich"`, always false. qw never used Trog's
  Berserk. It does now.
- When an action fails to take effect, qw logs it in red and skips that plan
  for 50 turns instead of stopping. Set `: PANIC_ON_PLAN_FAILURE = true` in
  qw.rc to get upstream's stop-and-debug behaviour back.
- If qw spends 150 turns heading for one spot without arriving (it can
  oscillate between two squares), it says "GIVING UP on destination" and
  ignores that spot for 1000 turns. Without this, one test game sat on D:4
  for 60,000 turns until Zot's clock drained it.
- Quitting a hopeless game now types "quit", which 0.35 requires instead of
  "yes".
- Melee characters retreat to chokepoints. Upstream qw only looked for a
  better position with a ranged weapon; with `: MELEE_RETREAT = true` it
  also does so in melee when two or more enemies can reach it, using the
  same search (fewest attackers, nearest, no monsters in the way) and the
  same limit on how far it will walk for the gain.
- Never takes off armour or jewellery that its best equipment set still
  wants. With two identical body armours it used to take one off to drop it,
  then put it straight back on, forever.
- Upstream bug fix: the path search's cache tested an undefined variable,
  so it never worked and the search could take minutes in open caves (the
  bot appeared frozen). One-line fix.
- Recognises 0.35's -Move status ("immotile") and waits it out instead of
  trying to walk, which froze the game clock.
- Bouncing between two levels for over 1000 turns counts as stuck, so a
  planner loop ends the game instead of running forever.

## How well it plays

Over about 25 test games on 0.35 (Gargoyle Berserker, full speed), the median
character reached experience level 7 and died around D:5 to D:7. The best
runs reached level 17 in the Lair branches (Shoals, Snake Pit). Most deaths
are classic early-game killers: gnoll packs, ogres, orc priests, Sigmund.
Upstream qw has a low win rate too, so expect plenty of deaths and the
occasional deep run.
