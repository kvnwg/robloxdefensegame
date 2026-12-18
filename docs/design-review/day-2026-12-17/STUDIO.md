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

## Part 6: balance measurements for the model

All on the PC, 2026-12-17. The CSVs (one row a wave, the BRIEF's header) are in `tools/balance/measured/`; the
measurements for the model are in `tools/balance/calibration.json`. No tuned number was changed.

### The four runs

Last night's 3d bot: Auto Roll and AUTO WAVE on, a fresh profile unless said. The DEBUG `TurretLossLog` was on
(`Services.TurretLossDebug`).

| Run | Reached | Time | Turrets lost | Last night | Model |
|---|---|---|---|---|---|
| `fresh-among` | wave 31 (died in wave 30) | 11:52 | 1 (Uncommon, wave 11) | wave 22 in 10:31 | 59 |
| `fresh-apart` | wave 25 | 9:59 | 1 (Uncommon, wave 10) | | 59 |
| `fresh-walls` | wave 25 | 10:52 | 8 (waves 20 to 25) | | 59 |
| `desert-r1` | wave 82 (revived at 81) | 32:43 | 25 (16 in wave 81, 9 in 82) | wave 70 in 28:35 | lost at 87 |

- **Fresh profile:** losing turrets isn't what ends these runs. The bot loses one turret and then dies itself. It
  buys no upgrades and plays at Luck 1 to 3, so it isn't the model's reference player.
- **Turrets apart** (a tight group 31 to 33 studs out, away from the rifts): the turrets were safe, but the player took
  more hits (lowest health 38 to 52% from wave 12).
- **Walls** (3 best walls or rooms 28 studs out on the rift side, re-placed as they fell):
  - no turret took a hit in waves 1 to 17;
  - from wave 18 the walls fell, and the horde piled into the turret ring: 57 to 207 hits a wave;
  - waves ran 30 to 51 s instead of 15 to 20.

  Walls put the losses off, but made them bigger.
- **Desert, rebirth 1:** no turret lost until wave 81, then 25 in two waves.
  - Turret damage starts at wave 69.
  - It is a collapse at the end, not a slow drain.
  - Wave 10 at 1:52, 30 at 7:11, 50 at 14:26, 70 at 23:30, 80 at 30:05.
- **Gold picked up:**
  - 80%, 78% and 88% in the fresh runs;
  - 9% in Desert, where the bot sheltered from the heat from wave 74 on.

  `PickupShare` is set to 0.9 as the BRIEF asked. The Desert number says sheltering worlds need their own.

### The model's guesses (balance BRIEF section 4)

**Turrets:**
- **Set-up:**
  - one turret at the plaza (8, 8), no mutation;
  - Grasslands wave 10, a fresh admin run for each, so no augments;
  - god mode on;
  - a server probe counts each shot's monsters hit and killed (overkill hops included).
- **Wave and Boss columns:** seconds from the wave start, so the boss's walk in from its rift is in them.

| Turret | Role, tier | Hits a shot | Model's guess | Kills a shot | Wave 10 cleared | Boss dead |
|---|---|---|---|---|---|---|
| Jolly Cracker Cannon | Cannon, Rare | 3.28 | 3.96 | 2.85 | 26.8 s | 26.5 s |
| Gale Fan Cannon | Rocket, Rare | 2.75 | 3.19 | 1.96 | 32.4 s | 32.4 s |
| Dandelion Mortar | Mortar, Uncommon | 7.88 | 6.86 | 2.05 | never: destroyed after 60 shots | at 82% then |
| Harpoon Crossbow | Ballista, Rare | 2.30 | 6.05 | 1.60 | 37.2 s | 36.7 s |
| Hawk Eye Sniper | Sniper, Epic | 5.87 | about 13 | 5.70 | 11.8 s | 4.7 s |
| Plasma Pinwheel | Beam, Epic | 1.83 | 13.87 | 1.36 | 23.8 s | 23.8 s |
| Spark Coil | Tesla, Rare | 3.49 | 5 | 2.08 | 35.8 s | 35.8 s |
| Sunflower Gatling | Gatling, Rare | 1.37 | 1 | 0.44 | 36.2 s | 35.3 s |
| Thorn Vine Launcher | Archer, Rare | 2.48 | 1 | 1.90 | 27.6 s | 27.4 s |

The densities are now in `calibration.json`:

| Density | Model | Measured | Verdict |
|---|---|---|---|
| Blast | 0.04 | 0.035 | about right |
| Line | 0.05 | 0.013 | the guess is 4x too high |
| Aura | 0.012 | 0.0016 | the guess is 7x too high |

A late horde is denser than wave 10 with one turret, so these are a floor. `BossSeconds` stays 25, because the boss
times include the walk.

**What this does to the model:** `sim.py` with the file against without it:

| Milestone | Without the file | With the measured numbers | Target |
|---|---|---|---|
| Rebirth 3 | 6.6 h | 11.0 h | 7 h |
| Rebirth 4 | 16.9 h | 29.0 h | 14 h |
| End | rebirth 8 at 39.3 h | world 8 wave 89 after 80 h | |

So by the model's own measure the tuned game is now harder than the targets, before turret losses go in. That is the
same direction as the bot runs, which fall short of the model. The cloud session's re-run of the tuner will read the
file.

**Structures that fight:**
- **Set-up:**
  - Grasslands wave 50, one of each round the plaza;
  - traits Ironclad or Sturdy, which change health only, so Mult 1;
  - averaged over the 5 s windows they hit in. The pad is its landing damage over the whole time, the barracks its
    `SoldierReport` difference.
- **The axe arch** stood off the path in the first wave and logged nothing. It was moved to (50, 15) and measured
  alone in a second wave 50.

`python tools/balance/structure_dps.py` now prints the measured column. The figures are multiples of a same-odds
single-target turret:

| Structure | Kind, tier | Damage a second | Measured | Guess: light / crowd / packed |
|---|---|---|---|---|
| Iron Pendulum Gate | AxeArch, Rare | 1,227 | 0.74 | 0.06 / 1.21 / 5.58 |
| Bladed Ring | Spikes, Epic | 5,004 | 0.56 | 0.06 / 1.29 / 3.85 |
| Shieldbearer Garrison | Barracks, Epic | 3,250 | 0.55 | 1.20 |
| Sunforge Brazier | Brazier, Epic | 1,293 | 0.18 | 0.11 / 2.36 / 2.70 |
| Storm Pylons | ShockFence, Epic | 2,430 | 0.18 | 0.06 / 1.30 / 7.28 |
| Gale Pad | LaunchPad, Epic | 1,142 | 0.08 | 0.19 / 0.19 / 0.96 |

At Grasslands wave 50 nearly every hit kills: the ring killed 52 of the 55 monsters it hit in its best window, about
975 health each. So these numbers count the monsters that walked into each structure, not how hard it hits.
- They sit between the "light" and "crowd" guesses.
- The barracks does half its guess.
- For stronger monsters (Desert on) they are a floor.

## Part 8: leftovers from last night

All on the PC, 2026-12-17, in a playtest. Screenshots are in `part8/`. The code is in commit 9cf57ba, plus the
portrait crossfade in the commit after it.

1. **Boss card portrait.**
   - **Before:** the card showed an empty green square while its view hadn't drawn yet.
   - **Now:** the silhouette view starts see-through, and the skull holds the frame. After a round of view draws
     (`viewRound`, counted like the roll slot), they crossfade over 0.15 s.
   - **Frame log, desktop:** skull from 0 to 1.48 s, then the silhouette in.
   - **Frame log, phone:** skull from 0 to 1.53 s, then a crossfade (silhouette 0.30 / skull 0.70 on its first
     frame).
   - **Found and fixed on the way:** the first version hid the skull one frame before the silhouette showed. That
     left one frame with neither, so it is a crossfade now.
   - The 1.5 s is at the unfocused window's 15 fps. At 60 fps it is about 0.4 s.
   - **Captures:** `1a-boss-card-desktop.jpg` and `1b-boss-card-phone.jpg`, the moment the card shows: the skull on
     the boss colour, never an empty square.
2. **Item panel under other menus.** With the TURRETS panel open, a click on the Index tile closes the panel, and the
   Index opens alone (`2a-turrets-panel-open.jpg`, `2b-index-tile-closes-it.jpg`). The panel listens to
   `UIKit.onMenuShown`.
3. **Toasts over menus on phones** (iPhone 17 Pro emulator, the SHOP open on the Nonstop Rolling card):
   - **While it was open:** three toasts came through the server's Notify remote, the one roll toasts use. None
     showed over the SHOP (`3a-phone-shop-toasts-held.jpg`).
   - **After the X:** the held toasts came in under the roll slot (`3b-phone-toasts-after-close.jpg`). They were
     test toasts 2 and 3 and a real "Bag full" roll toast; `HeldMax` 3 dropped the oldest.
   - **Replies:** a toast within 1.5 s of your own tap or click still shows at once, because it answers that tap.
     It is short, so it isn't held.
4. **The Eternal Pendulum's tag** sits 1.3 studs over the crystals on top of the arch (`4-pendulum-tag-phone.jpg`:
   "INFINITE 3.88T PER CHOP" right on the frame).
   - **Why it looked high:** the frame is 25.7 studs tall. Last night's capture looked up from beside one leg, and
     from the usual play camera its top lands at the top of a phone screen, behind the wave card. The tag is where it
     belongs, so no change.
5. **Tooltips on notch phones:** the tip is placed in AbsolutePosition space (`mousePoint()` = mouse less the gui
   inset), inside a full-size root frame.
   - **Desktop:** hovering the Index tile puts the tip right by the pointer (`5a-desktop-tooltip-hover.jpg`).
   - **Phone:** a long press puts it right above the tile, lined up with it (`5b-phone-tooltip-longpress.jpg`).
6. **"wave 0 OVER" is gone.** With the Roll log on, a run start printed "First Round Buff open", "Run started", the
   buff roll, "First Round Buff closed" and then "wave 1 STARTED (rolling)", with no OVER line.
7. **Not checked last night, now checked:**
   - **Spiked ring step 7:** a Clay Brick Wall placed on a Thorn Ring is refused with "Something is in the way".
     The server ran the check, from the same `PlacementRules` the preview uses.
   - **Hit stop on fliers** (Grasslands wave 31, two Gatlings): all 12 bats hit stood still for the 0.15 s after
     the hit, then flew on (1.58 studs in the next 0.45 s).
   - **Hit stop under a CATACLYSM** (Grasslands wave 35, a forced 1 in 10K pull with three Gatlings firing into the
     horde, `7-cataclysm-under-fire-phone.jpg`):
     - 158 monsters froze for 2.5 s, and 152 turret hits landed on frozen monsters;
     - when the freeze ended, 174 of about 175 were thrown back and stood for one 0.5 s sample (the knockback stun);
     - from then on 163 to 175 moved every sample, so none was stuck.

     In the code the freeze's hold runs before the hit stop, so a hit during the freeze adds at most 0.2 s after it.

## Parts 9 to 12

Their lines are in `docs/FIXES.md` Done, each with its own Studio check (commits 87ac3ed, 13ed597, babb80d, ae7fcaa).
- **Still open:** the MAN TURRET card's on-top drawing. No AlwaysOnTop billboard draws in Studio 0.750 right now,
  even in Edit mode. Test captures are in `../turret-manning/` (round 5).
- **Found and fixed:**
  - Collect All bought from its icon didn't collect: refused with "Slow down".
  - A roof turret's card never showed from inside its room.

  Both are fixed in commit ef635dc.
