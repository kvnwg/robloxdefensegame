# Day 2026-12-17: results of the PC session

One section per part of `BRIEF.md`.

## Part 1: recover every dropped ask

Followed `docs/RECOVER-ASKS.md` steps 1 to 7, reading every message myself.
- **Source:** `python tools/collect_asks.py` read the one session saved for this game (159 messages, 92 of them
  typed while Claude was busy). The only other folder (`C--Users-Kev`) holds one setup message: find and clone the
  repository.
- **Triage:** `.claude/asks-triage.local.md`. It is private and stays out of git.
- **Check:** `python tools/collect_asks.py --check` says: "159 messages in the list; 159 entries: 37 not an ask,
  107 done, 10 replaced, 5 open. Every message is accounted for, and every open ask is on docs/FIXES.md."
- **The 5 open asks were already on the list:**
  - the art direction pass for worlds 6-8 (paused by the user);
  - the lag;
  - build sounds by rarity;
  - the KACHING;
  - no sound on item landings.

  The last three wait on the user's ear.
- **Found on the way:** the Quality pass table in `docs/BUILT.md` was never ticked, although its items were built
  (commits 0f0cf49 to bcb534d) and then redone by the design reset. A note under the table says so now.

## Part 2: the fix-list hooks work here

From this session's own transcript:
- **Every user message today** came with the hook's text "Fix list (docs/FIXES.md): if this message asks for any
  fix, chan…": at 05:58, 17:03, 18:27 and 20:03 UTC.
- **Every compaction** (25 today) brought back "Open lines in docs/FIXES.md (N)", most recently with N = 24.
- **"Still open":** 5 of today's 6 long replies end with a "Still open: …" line.
- **The Stop hook** blocks at most once per stop (`stop_hook_active`). Between 10:56 and 12:04 it asked 12 times,
  one per turn. Each of those turns came from a prompt with FIXES.md untouched, which is what the hook is meant to
  catch. Nothing to fix.

## Part 3: sync two scripts

Covered by the later full syncs: Studio and `src/` match, and `tools/verify_export.py` reports 297 scripts with
0 problems.

## Part 4: the cutscene's counter climbs to the item's own odds

Seen working on desktop and phone with Luck x1M and forced pulls. Each pull was paused on its beats
(`CutsceneHoldAt`).
- **SURGE:** "1 in 2B+" on the last beat, then the stamp "1 in 3B" for a 1 in 2.5B item.
- **CATACLYSM:** 50B+ scrambling below 100B+, then "1 in 500B+" in its pill after the fracture roll, then the stamp
  "1 in 550B". On the phone: "1 in 2T+", then "1 in 3T".
- **The pill:** it is sized from the text's bounds after the roll, so it fits.

Screenshots and the note: `../roll-cutscene/` (`counter-*.jpg`, NOTE.md). Commit 9333c0a.

Fixed on the way: a PHOTO button from an earlier Legendary+ pull sat on top of the next cutscene. It now hides while a
cutscene plays.

## Part 5: is the lag Studio or the game?

Measured with the script profiler and `Stats`: the lobby, wave 1, and a 300-monster horde at wave 60 (client, then
server).
- **Studio's part:**
  - Roblox holds a play window that isn't in front at 15 fps. The readings dropped from 60 to exactly 15 partway
    through with nothing in the game changing, because the MCP's clicks don't bring Studio to the front.
  - The game server runs on the same PC: about 11 ms a frame in the horde.
- **The game's part, cut:**

  | What | Before (ms a frame) | After |
  |---|---|---|
  | label shine scan | 1.6 | 0.34 |
  | rarity text | 0.77 | about 0.4 |
  | monsters behind the camera (now every 8th tick) | 3.1 | 2.2 |
  | lobby museum | 1.0 | about 0.2 |
  | lobby train | 0.8 | about 0.1 |
  | all game scripts in the horde | 9.6 | 7.8 |

  The lobby exhibits, train and dice now move only while in view.
- **Checked after:**
  - label shines still fire;
  - the train and exhibits move when looked at;
  - near monsters animate on most frames;
  - no errors or warnings.
- **Mistake on the way, caught by the profiler and the Output:** `table.clear` returns nothing in Luau, so the first
  push of the animation change stopped monster animation. It was fixed before the commit.
- **Left for the user:** the empty Baseplate comparison on their PC. My tools can't open a second place without
  closing theirs.

Note with both passes and the steps: `../perf-pass/NOTE.md` ("Second pass"). Commit dfb0f7f.

## Parts 9 to 12

Their lines are in `docs/FIXES.md` Done, each with its own Studio check (commits 87ac3ed, 13ed597, babb80d, ae7fcaa).
- **Still open:** the MAN TURRET card's on-top drawing. No AlwaysOnTop billboard draws in Studio 0.750 right now,
  even in Edit mode. Test captures are in `../turret-manning/` (round 5).
- **Found and fixed:**
  - Collect All bought from its icon didn't collect: refused with "Slow down".
  - A roof turret's card never showed from inside its room.

  Both are fixed in commit ef635dc.
