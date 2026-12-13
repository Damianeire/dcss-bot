# DCSS coach

A small Lua script that runs in your own games. It watches every turn, warns you
when you're in trouble, and keeps a record in the game's Notes so your morgue
file shows every risky moment and what happened next.

## What it flags

| Situation | On screen | In Notes |
|---|---|---|
| HP at or below 50% with enemies in view | Yellow warning listing the enemies and your known escape/healing options | `COACH danger ...` |
| HP at or below 33% with an enemy adjacent | Red "Act now" with your options, or "retreat if you can" if you have none | `COACH CRITICAL ...` |
| 3 or more enemies adjacent | Back into a corridor or doorway | `COACH surrounded ...` |
| A red-threat (extremely dangerous) monster or a unique comes into view, first time per game | Red: check it with `x` then `v` before engaging | `COACH <monster> ...` |
| A fight starts while you're below 70% HP | (notes only) | `COACH started a fight at ...` |
| You arrive on a deeper level below 70% HP | Yellow reminder | `COACH descended to ...` |

Ten turns after each danger, critical or surrounded warning, it adds a follow-up
note: your HP then and now, how many enemies are still in view, and which emergency
items you used in between. That's what makes a morgue file reviewable.

"Options" only lists things you've identified: potions (heal wounds, curing, haste,
berserk rage, might, invisibility, mist), scrolls (teleportation, blinking, fog, fear,
butterflies, summoning), any identified wand, and usable god abilities such as
Berserk, Trog's Hand, Heroism and Finesse.

## Install on the Mac (DCSS 0.35 Tiles)

1. In Finder, press Shift-Cmd-G and go to
   `~/Library/Application Support/Dungeon Crawl Stone Soup/`
2. Copy `coach.rc` into that folder.
3. Open `init.txt` in the same folder (create it as plain text if it isn't there) and
   add this as the **last line**:

       include = coach.rc

4. Start DCSS normally. The first time a warning fires you'll see a `COACH:` message.

The start screen shows which init file the game is using. If it names a different
file (for example `~/.crawlrc`), add the `include` line there and put `coach.rc` next
to it.

It runs within the game's normal Lua memory limit; no special launcher needed. It
doesn't touch the qw bot setup, which uses its own folder.

## Settings

Add any of these to `init.txt` **above** the include line:

    : COACH_MODE = "warn"     # "warn" = messages + notes, "notes" = notes only, "off"
    : COACH_LOW_HP = 50       # % HP for a danger warning
    : COACH_CRIT_HP = 33      # % HP for an "act now" warning

`"notes"` mode is useful if you'd rather play without hints and just review afterwards.

## Getting a review

Your morgue files are in `~/Library/Application Support/Dungeon Crawl Stone Soup/morgue/`
(`morgue-<name>-<date>.txt`). Send the ones you want reviewed. The Notes section
holds the coach's record alongside the game's own notes.

If the coach ever hits an error, it switches itself off for the rest of the game and
prints the error; the game carries on normally.

## Building

`tools/build-coach.sh` wraps `coach/coach.lua` into `dist/coach.rc`.
