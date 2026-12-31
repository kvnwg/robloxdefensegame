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

## Parts 13 to 18 (2026-12-18, PC)

Part 18 was synced on top of Part 17 in e3e4b2f (Parts 13, 15, 16 and 17 were already in Studio). The checks below
ran on that build. Studio was minimized for part of the session (the user was playing the Roblox Player), and
minimized Studio draws no 3D world, so the checks that need no pictures ran first. Every Play starts a new
profile (in-memory saves).

### Part 13
1. **Kill flash** (Studio-only counter in `EnemyHitReactController`, player attribute `HitReactCount`, commit 7e66303):
   - **Wave 1:** 3 kills on screen, 3 stood white.
   - **Wave 12** (an Epic Hornet Swarm Hive and a Legendary Thunder Totem): 33 kills on screen, 33 stood white, 0
     over the budget. 0 hits on screen, because every monster died to its first hit.
   - **Wave 60** (about 300 alive), over 20 s:
     - 481 hits landed on screen; 297 flashed, and 183 came while the monster was still white or within `Flash.Gap`
       (0.23 s) of its last flash, so they had nothing new to show. 1 was over the per-frame budget.
     - 53 kills on screen, all 53 stood white, 0 over the budget.
     - So with 300 monsters, nothing reads as "nothing flashes".
   - **Cost:** the client profiler at 300 alive put `EnemyHitReactController` at 11.3 ms per second (the monster
     animation is 43.5, turret aim 20.6, damage numbers 14.0).
   - **Frames:** `../hit-react/kill-flash-desktop.jpg`, from the fresh-profile bot run (wave 8, about 10 frames a
     second). The monster stands fully white for two frames (4.14 and 4.27 s). By 4.33 s its pieces are falling in
     colour, then the white death puff, then the gold.
2. **Bag catch:** see `../bag-splash/NOTE.md`.
   - **The old frozen frame:** the cutscene's end cancelled its own tweens, so its burst shards hung still for about a
     second over TURRETS / STRUCTURES. Now they play out and fade.
   - **The catch:** the pull flies into its button as a spark with a ribbon trail; the button dips and pops, flashes,
     sends out a ring and sparkles, and a tier tag rises.
   - **Round 2 (895514c):** a bigger head with a solid rim in the tier colour, sparkles that keep their size before
     they fade, an opaque tier tag. Checked on desktop and phone, and on a real SURGE and CATACLYSM ending. The pop
     sound is left to the user's ear.
3. **First wave waits for the free rolls:**
   - **Desert, admin start:** 20 rolls with via=Buff about 1.5 s apart while Auto Roll was paused. The AUTO WAVE
     countdown started at 15 s once they were used.
   - **Grasslands, admin start at wave 82:** the grey strip read "19 FREE ROLLS LEFT"
     (`../wave-card/first-round-strip-grey-desktop.jpg`). A press with 9 left didn't start the wave; the Output had
     "[Toasts] held back (no pop-ups) toast: Your 9 free rolls come first". At 0 the strip turned green
     ("START WAVE 82") and one press started the wave after 20 via=Buff rolls.
   - **CONTINUE from the wave-50 checkpoint:** "19 FREE ROLLS LEFT", BuffHold 20, then "START WAVE 51", and one press
     started wave 51.
   - No "[RunManager] First Round Buff hold lifted" warning in any of these.
   - **Changed (8e21595):** that refused press gave no sign at all on screen, because its toast is held back (D34).
     Now the strip shakes no with a soft error sound, and its tooltip says "Your free rolls come first: the wave can
     start once they're used" (`../wave-card/first-round-strip-tooltip-desktop.jpg`).
4. **Rebirth tab:**
   - **Lobby:** there is no Rebirth tile, and the Upgrades | Dice | Rebirth pills fit beside the Coins chip on desktop.
     The tab reads "Reach wave 50 solo" and "Solo: wave 0/50", with a grey REBIRTH button. Rebirth Stats opens inside
     the tab and fits.
   - **After clearing wave 50 solo:** `RebirthReady` was set, and the red dot showed on both the Upgrade tile and the
     Rebirth pill.
     - In that run (wave 50 live) the tab's button read "Finish run", greyed.
     - After the clear the run counts as over, and it read REBIRTH.
   - **Captured in a run** (desktop at wave 76, phone at wave 50): the dots and the grey "Finish run"
     (`../menu-tabs/` round 3).
   - **Fixed (eb51e24):** on the phone the tab is scaled to about 0.52 and its buttons came out 29 px tall. They now
     have invisible 44 px touch areas; a tap just under each visible button works. Rebirth Stats' own small + buttons
     are left (they need a phone layout).
   - **Fixed (7e66303):**
     - The requirement line wrapped "(back / to Iron)." Its second sentence now has its own line.
     - The Dice tab showed prices for the dice a new player already owns (100 and 250 for Wooden and Stone). Owned
       dice now read OWNED.
5. **Play log:** on in every run here.
   - The one-turret runs are saved in `tools/balance/measured/play-2026-12-18-variety.csv`.
   - The fresh-profile bot run is in `play-2026-12-18-bot-early-iron.csv` (Part 18).

### Part 15
1. **Gold sound:** see `../gold-sound/NOTE.md`. The seven candidates were measured (length, peaks, share above 2 kHz,
   RMS). The old default ("Coins in a hand") was mostly silence, so the default is now "Bag of coins" at Volume 3: RMS
   0.28 for a usual pile, between the ticker (0.11) and the KACHING (0.68). Each candidate has its own Volume for the
   same loudness, and the TOOLS "Gold sound" card sets both. Which one sounds right is the user's.
2. **No pop-ups:** see `../no-popups/NOTE.md`. Held back in the Output (none showed on screen):
   - toasts: "Boss bounty!", "Rebirth unlocked!", "Your <turret> was destroyed!", "Bag full", "Not enough inventory
     space", "Checkpoint saved", "World N: ... unlocked!", "World cleared!", "World clear bonus!", "Picked up ...",
     "Best turrets ready", "Your N free rolls come first";
   - banners: "Weather Sandstorm", "Weather PoisonFog", "Night (night)", "Night (day)".
   - Captures of a boss wave and a Desert sandstorm, desktop and phone: the screen stays clear. Open question for the
     user: the hazard status pills (Scorching sun, Frost) still show.
   - Also held back: "A room of your Granite Keep fell! 3 of 4 left". A BUY with too few Coins raises no toast at all
     (the Dice tab says "Not enough Coins" on its own line), and a 1 in 1M pull puts the gold line in the chat.

### Part 16 balance (one turret alone)
See `../monster-variety/BALANCE-CHECKS.md` "Results in Studio". 10 of 12 runs match the model, and every "should
fail" turret failed (4 of the 6 were destroyed). The two misses are Mythic turrets the model rated "should hold":
- **Grasslands wave 83, Nebula Needler:** every monster died, but only after 150 s, with the horde on the player
  for about 2 minutes.
- **Desert wave 33, Gravity Well Launcher:** cleared in 42 s, but 225 of 376 monsters reached the player first.

No number was changed.

The Grasslands climb rerun on the new casts, one turret at night:
- **Starbinder Arbalest (weakest Divine):** cleared wave 99 in 31.9 s, and the wave-100 Verdant Colossus died 7.8 s
  into its wave.
- **Nebula Needler (weakest Mythic) and Hexbolt Arbalest (weakest Legendary):** at wave 99 both piled up to the
  300-monster cap, and both turrets were destroyed.

Comet Tail Prism wasn't run: the weakest Divine already passes (the "test the weakest first" rule).

### Part 16 visuals and performance
See `../monster-variety/studio/NOTE.md`.
- **Two fixes, two rounds each, desktop and phone:** ward bubbles get a faint tinted fill (they were lost in daylight),
  and the summon circle a dark rim (it was lost on the plaza stone).
- **What showed up:** every act at wave 83 brought exactly its roster's cast in all five worlds; every power fired
  (power log, Burrow in the Desert run); all five twists and the four elites showed.
- **Frame cost at 300 monsters:** the monster powers 0.5 to 1.0 ms a frame on the server, the monster effects 0.1 to
  1.0 ms on the client; no budget lowered. The monster step itself (EnemyService, about 10 ms) is the big cost.
- **Sounds** (that NOTE, "Sounds"): all 31 measured at their Volume and Speed (RMS, as in Part 15). Eleven were far
  too quiet (HealPulse 0.003, next to silent; BurrowRumble, ChargeSnort, SummonRise, TankStep, TwistSting under a third
  of a tick; EnrageRoar 0.085) and three too loud for how often they play (ChargeImpact, MonsterFireball,
  MonsterThunk). Their Volumes now put each in its band (boss moments about 0.3, warnings 0.10 to 0.12, small hits
  0.05 to 0.08), measured again after the change. 2 or 3 Pro Sound Effects candidates each for the slam boom, charge
  snort, fuse beep, ward crack and shatter, burrow rumble, enrage roar and twist stamp, with their numbers, for the
  user to pick by ear.

### Part 17
1. **MONSTERS sliders** (Desert, wave 40):
   - **HEALTH x5:** monsters alive were rescaled at once, keeping their share of health. A Dune Scuttler went from
     1.77M to 8.85M, exactly x5.000, and back on x1. New spawns matched them.
   - **Output:** "[Admin] Monster strength: health x5, damage x1 (was x1, x1) in Desert wave 40, 175 monsters
     alive". Set in a break, the line says "... in Desert, the break after wave 40, 0 monsters alive".
   - **The ADMIN pill** read "HP x5", then "HP x5  DMG x2".
   - **Play log:** wave 41, played at x5 and x2, ended its row in `5.00,2.00,5.00,2.00,0.00`.
   - **DAMAGE x0.5** (Grasslands, a BoulderBrute held at HEALTH x50): hits on a turret 3,468.2 -> 1,734.1, on the
     player 45.875 -> 22.938. Exactly half. RESET TO x1 set both back to 1.
2. **Slots every 25 waves** (`TurretLimit` / `StructureLimit`):
   - 3/3 at wave 24 and 4/4 at wave 26.
   - 4/4 in the break before wave 50, then 5/5 in the break after clearing wave 50 and while wave 51 ran.
   - 6/6 at an admin start at wave 82.
   - After a CONTINUE from the wave-50 checkpoint: 5/5.
   - A second run: 3/3 through wave 25 (a 4th turret and a 4th fence refused), 4/4 after it (both placed, a 5th turret
     refused), 5/5 after wave 50, 5/5 while wave 75 ran, 6/6 after it and while wave 76 ran.
   - **Fixed (eb51e24):** the roll pill blinked once over the NEW SLOT card on a phone. After a wave that opens a slot
     it now waits up to 1.2 s for the tag, then 0.3 s after it; on the phone it opened 0.33 s after the tag with
     nothing before it (`../run-slots/NOTE.md` round 3).
3. **Harder waves:** measured health matches TESTING steps 1, 2 and 5 on the Part 18 numbers:
   - **Day:** Goblin Raider 460 (wave 1), 725 (wave 10), 1,202 (wave 20), 1,472 (wave 24); Shield Beetle 3,312
     (wave 24); Tusk Matriarch 29,670; Elder Treant 49,170.
   - **Night** is x1.25 (Raider 576 on wave 1, Beetle 4,140 on wave 24), and an elite has x4.
   - **The Grasslands climb** (step 1, measured) was stale in TESTING and is fixed there: Raider 17.5K and Grizzly
     Brute 78.6K at wave 49, Timber Wolf 134K at 74, then 1.24M, Rusted Knight 3.49M and Ruin Gargoyle 6.98M at 99,
     the Grizzly Alpha 713K, and the Verdant Colossus 57.6M.

### Part 18
1. **Iron start:**
   - **A fresh Play:** 300 Coins, Luck x5, Iron equipped, Wooden, Stone and Iron owned, and no "start dice" line.
   - **SET AS NEW PLAYER:** "Progress set to a new player's". After a Gold die, BACK TO IRON gave "Dice back to
     Iron", with Gold gone.
   - **OldSaveDice:** "[ProgressionService] <player>: start dice: Stone, Iron given; Iron die equipped (was Wooden)".
   - **A rebirth** (DEBUG Unlock worlds, then the Gold die and a Luck hex): Coins 0, every hex 0, Iron equipped, and
     Wooden, Stone and Iron owned (Gold gone). Luck x8.66 = x5 Iron × x1.5 rebirth × x1.155 from Index rewards
     earned earlier in that session.
   - **RESTORE:** "Your real progress is back".
   - **Night column:** the header ends `m_dmg_end,night`, rows end in the wave's night share, and Desert is always
     `0.00`.
   - **`playlog_extract.py`:** its summary adds "| N of M wave(s) mostly at night", and older logs (no night
     column) still read.
2. **Harder waves:** as in Part 17 above.
3. **Bot runs** (fresh profile each, Luck I and Roll Speed I bought first, as the model's player does):
   - **AUTO WAVE on:** GameOver at wave 15. The turrets weren't the problem: three Rare turrets cleared every wave and
     none was destroyed. On wave 14, ranged monsters hit the bot (103 ranged shots) while it walked to gold. It took
     98% of its health and died, and the revive offer ran out as wave 15 began.
     - Night share of waves 13, 14 and 15: 0.00, 0.00, 0.00.
     - `taken` / `hp_min` / `lost_t`: wave 1 0.86 / 0.14 / 0 (no turrets placed yet: the bot was loaded after the free
       rolls); wave 5 0 / 0.97 / 0; wave 9 0 / 0.98 / 0; wave 10 (boss) 0 / 0.98 / 0. It never reached wave 20.
     - The model expects wave 28 or 29, but it doesn't count ranged hits on players yet (REPORT.md lists them as not
       modelled).
   - **START by hand** (`play-2026-12-18-bot-early-iron-hand.csv`): GameOver at wave 11 after 5.4 minutes. Night share
     of waves 9, 10 and 11: 0.00.
   - **HEALTH x0.5** (`-x0.5.csv`): GameOver at the wave-20 boss after 7.5 minutes. Night share of waves 18, 19 and 20:
     1.00.
   - **HEALTH x2** (`-x2.csv`, again in `-x2-b.csv`): GameOver at wave 2, then at wave 1, after about 1.3 minutes each.
     Night share 0.00.
   - All in `tools/balance/measured/`, each with its `-runs.csv`.

Nothing is left to do in Studio for these parts. The 2-player co-op tests and every check by ear are the user's.

## Part 19: the 2026-12-19 asks, checked in Studio (2026-12-30/31, PC)
Synced first (Studio matched git apart from the Part 24 scripts, which stay untouched). The notes have every step and
shot. Nothing in any of them changed a balance number.

- **Quirk pills and best placed** (`turret-quirks/NOTE.md`): all steps pass.
  - The hotbar ranks Jolly Cracker "SPLASH x4.3" 1.1K DPS before a "SINGLE" 1.57K DPS turret, and its tooltip reads
    "Ranked by its damage in a crowd: 1.1K DPS x4.3 = 4.67K".
  - Round 1 found two faults, both fixed in f9b67ff:
    - "YOUR BEST 3 ARE PLACED" showed with an empty bag; the "NO TURRETS IN YOUR BAG" notice now wins.
    - On a phone in landscape the TURRETS panel cut off the card's DPS row and PLACE; the cards now scale to fit a
      short screen.
- **Damage dealt on the card:** the Range row reads "24.8K dealt" with a trophy, and it equals Run Stats (44.7K =
  44.7K).
  - Placed again after a pick-up, the card started at 2,799,184 (2,753,014 at pick-up), not 0.
  - Moved, it went from 3,060,394 to 3,183,784 and kept climbing.
- **RECALL ALL** (`recall-all/NOTE.md`): steps 3–11 pass.
  - Recalled 3; the stack comes down top first and the roof turret falls to the ground.
  - "Bag fits 1 of 3" recalls the most valuable; a full bag dims the button; the armed tap times out or reverts on
    close; "Slow down" when pressed too fast; recall works while manning.
  - The portrait header overlap of round 1 was fixed in a712ea7 and checked in round 2 on the iPhone in portrait.
  - Co-op step 12 not done.
  - **No turret was lost** in any recall or fall test: bag + placed always added up.
- **Turrets fall off sold, picked-up and moved structures:** all 5 steps pass (clip `recall-all/sell-bottom-of-stack.mp4`).
  - Each fall costs fall damage, and one turret broke on its 4th fall in a row (question for the user).
- **No structure regen** (`no-regen/NOTE.md`):
  - Hit 30%, an Infinite wall room stayed at 90% and a Divine brazier and a Cosmic bell at 70.0% after 61 s.
  - Health at 0 s and 60 s was the same; a Knights' Hold barracks was the same 15 s after its hit.
  - Cards and tooltips show no regen ("Ironclad: +40% health", "Trait: +100% health").
  - A Mending turret heals 1.5% a second (2.4 a second on 160 health).
  - Barracks soldiers hurt to 95% were back to 100% within 4.5 s of standing idle.
- **Wave clock** (`wave-clock/NOTE.md`):
  - The clock row, its tooltip and the cleared START strip are as designed; red at 0:30 with the glow through walls.
  - It paused through a 1 in 10K cutscene (held 1:42 for 9.3 s, then counted on) and through the revive offer
    ("1:53 PAUSED"), and the run then ended "Defeated", not TIME'S UP.
  - TIME'S UP, the stuck-monster removal at 0:00, NO CLOCK and 2:30 on wave 100 checked; the phone row is legible
    at 0.85 scale.
  - **Glow cost at about 300 monsters:** +0.8 ms a frame (19.55 → 20.37 ms), so the one Highlight on
    `workspace.Enemies` stays; no PerMonster.
  - Not done: the "only stuck monsters left counts as cleared" case, and the row closing with a menu open on a phone.
  - Still to shoot: the glow through a room wall from inside and from far away. The retake failed: Studio's 3D view
    stopped drawing (black, also in Edit), so it waits for a Studio restart.

## Part 20 (2026-12-31, PC)
### 20a: turrets in the air (`sky-turrets/NOTE.md`, 5a126e6)
- **The sky turrets** were `Workspace.IdxPreview`, a leftover preview model in the saved place with four turret models
  400 studs up: TinCanTosser (0, 400, 0), GumballGun (30, 400, 0), PebbleShooter (60, 400, 0), MudFlinger (90, 400, 0).
  They were not placed turrets.
  - Deleted in Edit and saved to the place file (`save_place` writes the .rbxl). Over 150 studs up there is only
    lobby scenery and map decor now.
- Steps 2–11 pass:
  - sells and recalls drop turrets onto the structure below or the ground;
  - the admin "Floating turrets" lists and fixes a lifted one;
  - the wave-start check put one back: one "[PlacementService] floating check: PrismLancer (...) at (36, 34, 36): its
    model is 20.0 studs off its spot: mounted on its slot again", and no warning at the next wave start with wall,
    ring, fortress-roof and stacked turrets;
  - Swamp mud takes turrets and the stacked keep down with it (gap 0.000);
  - CONTINUE keeps heights and damage;
  - a fortress room's turret moves to a free room;
  - the CATACLYSM skip catches once.
- **Found:** the mud also hurts structures on a platform (46% left after 2 minutes, though the design says a platform
  keeps them safe). With no regen, every Swamp structure is gone about 4 minutes after it is placed (question for the
  user).

### 20b: wave gamble (`wave-gamble/NOTE.md`)
- Steps 1–5 and 7–12 pass. The two Output lines:
  - `[WaveGamble] p1 won the flip (forced by the admin TOOLS): wave 97 -> 99 (the next wave is 100), ready again in 300s`
  - `[WaveGamble] p1 lost the flip (forced by the admin TOOLS): wave 20 -> 10 (the next wave is 11), ready again in 300s`
- **The chip after critique** (fixes 48244d8, 36c47cc):
  - The health bar held the old wave's numbers while the coin spun; it used to give the answer away.
  - Roblox's own red health overlay, which flashed at a loss, is off (the game has its own red edge).
  - The result text no longer shows one stale frame.
  - The first tap closes the hover tip.
  - Layout and colours unchanged.
- In portrait the HUD's top row is crowded (Claim over the wave card). It was so before the gamble.

### 20c: turret sight (`turret-sight/NOTE.md`, d90cc9a)
- **The shaded ring after critique:** at 50% the black shade washed out over the ring's Neon disc from above and at
  night, so it is 35% now (`Sight.Ring.Transparency` 0.35, in Studio and in src by hand, since GameConfig is a Part 24
  file). It reads at a glance by day, at night and on the phone.
- **Where the Archer started firing:** I tested with a Legendary Prism Lancer (single target, range 103) instead of an
  Archer; the rule is the same for every straight-firing role. It started firing as each monster crossed the shadow's edge: the nearest hits were 0.1 studs
  outside it. 202 hits, all outside the shadow; 95 monsters inside it unhurt.
- Ballista lines stop at the wall; Cannon blasts spill past it; the Mortar lobs, shows no shade and lists LOBS.
- The shade changed 0.75 s after a fortress room fell.
- **Cost:** TurretSight 8.0 ms/s of server time with 287 monsters and 13 turrets, and no MaxTests warning.
- Not tested: wall-slot turrets, platform, ring, arch and fence shadows, manning behind a wall, and Swamp mud.

### 20d: monster walk (`monster-walk/NOTE.md`, caba184 and 7f37dfd)
- **Profiler, the controller's ms a second, old (adce390) → new:**

  | Setup | Old | New | Change |
  |---|---|---|---|
  | Lane | 9.1 | 13.6 | +48% |
  | Base | 9.3 | 9.8 | +5% |
  | Crowd, ~300 monsters | 44.4 | 47.8 | +8% |

- The lane is over the 10% because monsters 150–400 studs up the lane now step instead of sliding: about 0.09 ms a
  frame (question for the user).
- Legs in the standing pose while moving: 2.0% (under 70 studs), 2.8% (70–150), 4.9% (150–400).
- Six clips in `monster-walk/`: rift, mid range, near hits, boar charge, crowd, camera away and back.

Cleanup:
- my playtests are stopped and the device simulator is off;
- `ZZTestHelpers_DeleteMe` is deleted;
- `EnemyAnimController` in Edit matches git;
- `Sight.Enabled` is true and the shade 0.35;
- the place is saved (`save_place`).

## Part 21 (2026-12-31, PC)
- Only Part 21 synced (the user: "yes do part 21 and delete the goblin test"): the six scripts of 306f74a, each equal to git's copy; Parts 22 to 25 are not in Studio. `src` RunManager stays ahead of Studio by the castle commits cba82a3 and 87195b8 (Parts 23/24), as the brief asks.
- TESTING "Boring structures removed" steps 1 to 5 pass: ADMIN finds none of the 19, the Index has 99 structures, the catalog 187 items with 0 pads or braziers, 22 rolls without one, and an old save prints "removed items cleared from the save (5 entries)" and CONTINUEs with the tent's Pebble Shooter in the bag. 0 errors. Notes and shot: `docs/design-review/boring-structures/`.
- "Goblin Raider Test" (a plain R15 dummy in the lobby's workspace, named by no script) deleted. Place saved to the file.
