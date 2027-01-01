# Day 2026-12-17: brief for the PC session

Last night's batch is done (`../batch-2026-12-16/STUDIO.md`). This is today's work, in order.

**Every part:**
- Get the proof first: logs, plus desktop and phone screenshots for anything you look at.
- Then update `docs/FIXES.md`: a line moves to Done only with its proof and the commit.
- Put new test steps in `docs/TESTING.md`.
- Back up Studio to `src/`, run `python tools/verify_export.py`, then commit and push.
- Write the results in `STUDIO.md` in this folder, one section per part.
- End every reply with `Still open: N (short names)`.
- Run independent work at the same time in subagents (the user, 2026-12-18: "also u should create sub agents so u
  can do these tasks at the same time"). Studio checks stay one at a time; see Part 17.

**You share Studio with the user today.** They may play in it themselves: their own run, the sounds by ear, the new
structures. Parts 1 and 2 don't use Studio, so do them first.
- Before any part that uses Studio, check whether a playtest is running that you didn't start. If one is, the user is
  playing: never stop or touch it. Do a part that doesn't need Studio, or check again in 5 minutes.
- When a part is done, stop your own playtests and the device emulator, and `save_place` after each pushed change.

**Not yours today** (the user does these): the sound checks by ear, the verdict on the creative structures, the
Creator Store kits decision, and the 2-player co-op tests. Leave those lines as they are.

## Part 1: recover every dropped ask (no Studio)
FIXES line: "what about my previous prompts that it didnt fix, can we get it do to them?" (2026-12-15, still open).
- Follow `docs/RECOVER-ASKS.md` steps 1 to 7. Do the reading yourself, not in subagents.
- If `.claude/asks-triage.local.md` already exists, carry on from its last entry.
- The two `.local.md` files hold the user's own words and the repository is public: never commit them.
- Each OPEN ask goes on `docs/FIXES.md` under Open (date, the user's words in quotes, **Check:**).
- Done when `python tools/collect_asks.py --check` says every message is accounted for. Then move this line to Done
  with the counts (messages, asks, done, replaced, open).
- Working through the open asks you found is Part 7.

## Part 2: the fix-list hooks work here (no Studio)
FIXES line: "it just ... ignores or forgets prompts and fixes i tell it" (2026-12-15).

**Check, from your own context:**
- The user's message that started today's work came with the hook's text: "Fix list (docs/FIXES.md): ..." and
  "Open lines in docs/FIXES.md (N): ...".
- Your replies end with "Still open: ...".
- After a compaction, the SessionStart text came back.

Write in the line what you saw: quote the hook's first words and the count, not the user's message. Then move it to
Done. If the hook text is missing, find out why (`.claude/settings.json`, `python` on the PATH, `.claude/hooks/fixlist.py`
run by hand with `prompt`), fix it, and check again after a restart.

## Part 3: sync two scripts
- `git pull origin claude/practical-archimedes-kd7my4`.
- `python tools/verify_export.py` lists 2 MISMATCH, both changed in git today for Part 4:
  - `ReplicatedStorage.Shared.Data.RollPresentation`;
  - `StarterPlayer.StarterPlayerScripts.Controllers.PullCutscene`.
- Put both into Studio, compiling each with `loadstring` first. Regenerate the manifest; `verify_export` should show
  0 problems.
- Play: the lobby and a run start with a clean Output.

## Part 4: the cutscene's counter climbs to the item's own odds
FIXES line (reopened today): "never put the luck adjusted rate when ur rolling. always puit what it would be when u have
0 luck".

**What changed:** last night you left the build-up's counter for the user. It counted "1 in 2 ... 1 in 10,000+",
which is your Luck's cutscene threshold, not the item's odds. By the user's rule it now climbs to the item's own odds
at no Luck (`PullCutscene` CounterPlan, `RollPresentation.Surge.CounterSteps`):
- **A SURGE:** its 4 beats end on the round number at or below the item's odds, e.g. "1 in 2, 1 in 780, 1 in 47,000,
  1 in 500K+" for a 1 in 700K item.
- **A CATACLYSM:** its climb stops a tenth of the way, e.g. "... 1 in 50B+". Its roll carries the counter on to
  "1 in 500B+" for a 1 in 550B item.
- **The stamp:** then shows the exact odds.
- **The scramble on the last beat:** never shows more than the item's odds.
- **At the old thresholds:** a 1 in 1K SURGE or a 1 in 10K CATACLYSM gives the old ladder: 1 in 2, 39, 310, 1,000+.

**Check** (TESTING.md "Rolls show base odds", step 3):
- DEBUG Pull 1M (Sky Citadel, 1 in 550B): screenshots of the climb's last beat, the counter after the fracture roll
  (in its pill during the ritual), and the stamp.
- A SURGE pull with a high Luck (e.g. Luck x1M and an item of about 1 in 700K for 1 in 1K or more to you): the last
  beat and the stamp.
- Desktop and phone. The counter's pill must fit the longer texts ("1 in 500B+") on a phone; widen it if not.
- Then move the line to Done.

## Part 5: is the lag Studio or the game?
FIXES line: "is the game only laggy because its in studio? my mouse is so lagging" (2026-12-16). Answer it with
numbers, then cut what the game adds.
1. Stop the device emulator and anything else of yours. Measure as `../perf-pass/NOTE.md` did: the script profiler
   (`ScriptProfilerService`) on the client and the server, and `Stats` (`PhysicsStepTimeMs`, `RenderCPUFrameTime`,
   `HeartbeatTimeMs`). Measure in three places:
   - the lobby;
   - a Grasslands run at wave 1;
   - a full horde: DEBUG `SetWave 60` with about 300 alive, 3 turrets, a barracks, a bell and a brazier placed, and
     gold on the ground.
2. **The 15 fps hold.** Log the play window's real frame rate (the mean `RenderStepped` gap over 10 s) and say whether
   it sits at exactly 15 or 30. If it does, find what holds it (window focus, a plugin, the emulator, a setting) and
   write it down for the user in plain words, with the setting to change.
3. **Compare with an empty Baseplate playtest on the same PC** (File > New > Baseplate, Play), the same numbers. If
   your tools can't reach a second place, say so and give the user short steps to read the same frame rate
   themselves in both places.
4. In `../perf-pass/NOTE.md`, under a new heading, write in plain words which part of the lag is Studio and which is
   the game.
5. Since that pass the game gained gold piles, label glints, bigger fortresses, soldiers, structure effects and hit
   flashes. Cut whatever the profiler shows costing real time, and measure again. Last night's numbers to start
   from:
   - soldiers: 1.3 ms a frame with 40 (Part N);
   - the hit flash: about 0.18 ms (Part D);
   - structure effects: up to 0.09 ms (Part P).
6. Close the line with the before and after numbers, or say what is left, and what the user can do on their side.

## Part 6: balance measurements for the model (turret losses)
FIXES line: the balance system ("i need a system thats genuinely smart ...").

**Why:** last night's bot runs ended far short of the model:
- the fresh profile at Grasslands 22 (model 59);
- rebirth 1 at Desert 70 (model 86);
- rebirth 3 at Volcano 96 (model: a clear).

Every run lost turrets, and the model keeps them all. The cloud session will put turret losses into the model and
re-tune. It needs these numbers.

**How turrets die** (for reference):
- Ground turrets are solid to monsters (D7).
- A monster that bumps into a placed thing is pushed out and attacks it (`EnemyService` pushOut makes the blocker its
  target).
- A horde converging on a player who stands among the turrets bumps into them.
- Common and Uncommon turrets have 160 to 630 health; at Grasslands wave 22 a hit is about 12.
1. **A turret-loss log.** Add a DEBUG toggle `TurretLossLog` (server, Studio only, like `HitReactDebug`). It wraps
   `PlacementService:Damage` for turrets and keeps one row a wave. `DebugRequest("TurretLossLog", "dump")` prints the
   rows as CSV with this header:
   ```
   world,wave,monsters,wave_s,turrets,turret_hp,turret_tiers,dmg_monsters,dmg_other,hits,attackers,lost,lost_tiers,placed,hit,dist,hp_min
   ```
   | Column | What it holds |
   |---|---|
   | `monsters` | monsters spawned that wave |
   | `wave_s` | seconds from its start to its clear or the game over |
   | `turrets`, `turret_hp`, `turret_tiers` | at the wave's start: your placed turrets, the sum of their MaxHealth, their tiers ("U,U,C") |
   | `dmg_monsters`, `dmg_other` | damage your turrets took from monsters and from anything else |
   | `hits`, `attackers` | monster hits on turrets, and the distinct monsters that hit one |
   | `lost`, `lost_tiers` | turrets destroyed this wave (picked up, sold or swapped ones don't count) |
   | `placed` | turrets placed this wave |
   | `hit` | `WaveMath.StructureDamage` for that wave's regular monster |
   | `dist` | your mean distance to your nearest turret, sampled once a second |
   | `hp_min` | your lowest health that wave, as a fraction of max |
2. **Four runs** with last night's 3d bot (unchanged unless said), the log on, Auto Roll and AUTO WAVE on, a fresh
   profile. Save each CSV in `tools/balance/measured/`.
   - `fresh-among.csv`: Grasslands, exactly as 3d (it stands among its turrets).
   - `fresh-apart.csv`: the same, but the bot keeps its turrets in a tight group 30 to 40 studs from the plaza centre,
     on the side away from the nearest rifts. It stands at the centre and goes out for gold as before.
   - `fresh-walls.csv`: as `fresh-among`, but the bot also keeps its 3 best walls or rooms in a ring round its turrets,
     12 to 16 studs out on the rift side, and re-places them when they fall.
   - `desert-r1.csv`: rebirth 1 in Desert, last night's 3g set-up and bot.

   In STUDIO.md write each run's wave reached, time and turrets lost.
3. **The model's guesses:** `../balance/BRIEF.md` section 4, steps 1 to 3.
   - Kills per shot for a few roles.
   - The wave-10 boss's seconds.
   - The structures that fight at wave 50.

   Write them to `tools/balance/calibration.json`, with `"PickupShare": 0.9` (last night's fresh run picked up 90%).
4. Change no tuned number by hand. Commit the CSVs and the JSON, and add the four runs' waves to the balance line.

## Part 7: the asks Part 1 found
Oldest first, unless the user picks the order. Each one: build it, playtest, screenshots (desktop and phone for
anything visual, two review rounds per the Design quality bar), then Done with the proof and the commit.

## Part 8: leftovers you saw last night
These aren't user asks, so they aren't on the fix list. Note each fix in STUDIO.md with its proof.
1. **Boss name card:** its portrait was an empty green square the moment the card showed (Part O, wave 30).
   ViewportFrames draw in turn (CLAUDE.md, Notes), so keep the portrait hidden until its view has drawn, or build it
   when the boss wave is announced. Screenshot the card the moment it shows, on desktop and phone.
2. **Panels on top of each other:** with the TURRETS or STRUCTURES panel open, a left-rail tile opens its menu under
   the panel (Part N). Opening any menu should close the item panel, the way the other menus close each other.
3. **Toasts over menus:** on phones, roll toasts sit over an open menu for a few seconds, e.g. over the Nonstop price
   button (Part F). While a menu is open they must not cover its buttons: hold them until it closes, or keep them
   above its header. Screenshot both.
4. **A floating tag:** the Eternal Pendulum's tag floats high, by the RUN button from some angles (Part P). Sit it
   just above the arch.
5. **Tooltips on notch phones:** UIKit's tooltip hover check measures the pointer the wrong way (Part I). Use the
   upgrades tree's fix: the input's Position minus the gui's AbsolutePosition.
6. **A stray log line:** "wave 0 OVER" prints once at run start (Part F).
7. **Not yet checked:**
   - TESTING step 7 of the spiked rings: a wall held over a ring says "Something is in the way".
   - The hit stop on fliers, and under a CATACLYSM (Part D).

## Part 9: today's new asks, ready to sync (added during the day)
The user asked these in the cloud chat today; the code is in `src/`. FIXES lines (all 2026-12-17):
- "no random popups for index entries or anything of that nature"
- "remove the odds section at the bottom left"
- "we shouldn't have lucky spin twice, like on the top right."
- "remove run button for phones, if they stretch the joycon to the edge it should just auto run"
- "the man turret pop up option should be much smaller and opaque. and requeires u to literally be right next to the turret"
- "manning the turret makes the turret block ur vision. it should just be a marker thing in the middle when ur manning it"
- "how the fuck does dice price go from 100 to 250 to 56000???"
- "when manning a turret, the turret goes double in height so ur able to see past the structure ur on, that's the biggest issue i have is i cant see my enemies because of the floor of the building on on"
- "magnet upgrades should be 3 x stronger, same with speed upgrades"
- "barracks should have bigger range for the soldiers to walk up to enemies and fight them"
- "barrack soldiers should also do more damage"

More is coming later today, in a Part 10: the menus as tabs (Index with Stats and Quests, Spin with Boosts, Upgrades
with Dice), the smaller wave card with AUTO WAVE inside, and turrets inside spiked rings. Don't start those from the
FIXES lines; wait for Part 10.

**Taken by the PC session (2026-12-17):** the user said in the PC chat "yes go ahead with those 10" (the ten 2026-12-17 HUD and menu lines). The PC session is building the menus as tabs (Index with Stats and Quests, Spin with Boosts, Upgrades with Dice) and the smaller wave card with AUTO WAVE inside, in Studio, with screenshots. Cloud session: don't write Part 10 for those; turrets inside spiked rings is not part of it. The PC session also synced Part 9's scripts into Studio.

**Sync, without losing your own work:**
1. If you changed anything in Studio today that isn't pushed yet, back it up to `src/`, commit and push it first.
2. `git pull origin claude/practical-archimedes-kd7my4`. If git stops on a conflict in a script you also changed,
   keep both changes, then go on.
3. `python tools/verify_export.py` lists these as MISMATCH (changed in git), plus one MISSING in `src/`:
   - Data: `GameConfig`, `Haptics`, `RollPresentation`, `UI`, `Manning`, `Dice`, `Worlds`, `UpgradeTree`, `Barracks`,
     `CoinDrops`; Util: `ManningAim`;
   - Services: `ProgressService`, `ProgressionService`, `ManningService`, `CoinDropService`;
   - Controllers: `BuildUI`, `HUDController`, `NotifyController`, `ProgressMenuController`, `RollController`,
     `SprintController`, `ManningController`, `ManningHud`, `CoinDropController`;
   - `Controllers.OddsController` was deleted in git: delete it in Studio.
   Put each changed one into Studio, compiling it with `loadstring` first. Regenerate the manifest; `verify_export`
   should show 0 problems. If it lists anything else, a script you changed and didn't push, stop and sort that out
   first.
4. In Studio, delete the phone RUN button if it is a gui object (`StarterGui`, named `SprintButton`); until then
   `SprintController` hides it.

**Check each, then move its FIXES line to Done with the proof:**
1. **No collection popups:** TESTING "No collection popups, no ODDS, one Lucky Spin, phone auto-run" step 1. A log
   of the toasts shown is proof enough (NotifyController), plus one screenshot of the red dot.
2. **No ODDS:** step 2. Desktop and phone screenshots of the roll bar. If the band looks lopsided without it, fix the
   spacing (Design quality bar: two rounds).
3. **One Lucky Spin:** step 3, desktop and phone screenshots.
4. **Phone auto-run:** step 4.
   - `SprintController` reads the stick from `PlayerGui.TouchGui.TouchControlFrame.DynamicThumbstickFrame`, with its
     `ThumbstickStart` (the ring) and `ThumbstickEnd` (the knob) (`GameConfig.Player.TouchRun`).
   - Print that tree once in the device emulator. If the names differ, fix `TouchRun`.
   - Log `WalkSpeed` with the stick half out, at the edge and pulled back. If the emulator can't drag the stick,
     say so in STUDIO.md and leave the line for the user to check on a phone.
5. **MAN TURRET card and reach:** TESTING "Manning a turret" steps 1 and 6.
   - Screenshots of the new card on desktop and phone, with the old card's size for comparison (`Data.Manning.UI.Prompt`
     was 232 × 56).
   - Its label is on see-through dark glass. The user said "opaque", but the card was already solid, so it was read as
     see-through. If it looks weak over a bright turret, raise `Glass` (0.4) a little, but keep it see-through.
   - Log the server's answer to a `Mount` from 6 studs out (command bar: walk there, then fire `ManRequest`): "Get
     closer to man it".
6. **The gun hidden while manning:** TESTING "Manning a turret" steps 2 and 5. Screenshots while manning a small gun
   and a big one (a Mortar, a Legendary), and after getting off, with its sparkles back.
7. **Dice prices:** the balance model set a new ladder (`Data.Dice`): Gold 1,300, Emerald 7,900, Sapphire 46,000,
   Ruby 300K ... in order to Infinity 46T, every die 1.5x to 8x the one before. A desktop screenshot of the Dice Shop
   (and the lobby pedestals' price tags) showing them. `Data.Worlds` moved a little with it (monster strength of
   Desert and later; Grasslands is unchanged); nothing to check there beyond a clean Output.
8. **Lifted and see-through while manning:** TESTING "Manning a turret" step 9.
   - Desktop and phone screenshots of the gunner's view from a room's roof in a wave, with the monsters at that room's
     walls showing through it, and one from a second test client of the gunner on the tall step.
   - Design quality bar: if the see-through room looks muddy or too faint, tune `Data.Manning.SeeThrough.Alpha`
     (0.72) and say what you picked and why. If the lift feels too high on a big gun, lower `Seat.MaxLift` (16).
   - Log `ManSeat` (turret attribute) before and after the sync for the same turret: Y grows by about the turret's
     height.
9. **Magnet and Walkspeed 3x:** TESTING "Upgrades screen ..." step 4 (DEBUG `Magnet 0/3/6` then `Gold ring`: radius
   9 / 36 / 72, pickups none / 10–28 / 10–64 studs; far gold arcs in over up to 0.7 s, not a blink) and the Walkspeed
   numbers there. One screenshot of a Magnet hex card reading +9 and a Walkspeed card reading +3.
10. **Barracks range and damage:** TESTING "Barracks" step 7. A screenshot of a squad meeting monsters about 40 studs
   out from its line; the tag's SQUAD DPS before and after the sync (twice); the Output 10-second totals.

## Part 10: more of today's asks, ready to sync (added during the day)
Asked in the cloud chat after Part 9; the code is in `src/`. FIXES lines (all 2026-12-17):
- "add a collect all button that the palyer should be able to purchase. show it after every round on the top right as one those animated icons. it should be 299 robux. that unlocks it permanetnly."
- "also as the rarity goes up,the thorn rings should get bigger"
- "for launch board structures, anyone who steps on it getse launched, no cool down"

Still coming from the cloud, in a Part 11 (don't start them from their FIXES lines): "luck upgrades should be 3x
stronger" (the balance model is re-tuning around it), the admin panel ("give me a button to press for admina ccess
..."), and turrets inside spiked rings. The menus as tabs and the smaller wave card are yours (Part 9's note); the cloud
session dropped its half-built version of them and won't touch PanelKit, the panels or the wave card.

**Sync** as in Part 9 (your own Studio edits first, then pull, then `verify_export`). Changed in git since Part 9:
- Data: `GameConfig` (Spikes only), `UI` (Collect All only), `Monetization`, `Icons`, `CoinDrops`, `Audio`, `Gadgets`;
- Util: `ItemCatalog`, `ItemModels`, `GadgetMath`;
- Services: `CoinDropService`, `MonetizationService`, `StructureEffectService`;
- Controllers: `CoinDropController`, `HUDController`, `ShopPanel`, `LaunchPadController`;
- **new** ModuleScript `StarterPlayer.StarterPlayerScripts.Controllers.CollectAllController` (ClientMain requires every
  Controllers module; it has no Start, HUDController calls its `Attach`).

**Check each, then move its FIXES line to Done with the proof:**
1. **Collect All:** TESTING "Collect All" steps 1 to 6.
   - Design quality bar: desktop and phone screenshots of the icon after a wave, at least two critique rounds (does it
     read as part of the right column next to the featured offer? is the teal too loud next to the gold? is the "+N" tag
     readable over the art on a phone?). Tune `Data.UI.Hud.CollectAll` and say what you changed and why. Save them in
     `docs/design-review/collect-all/` with a short NOTE.md.
   - A short recording or 3 screenshots of the gold streaming in from far piles after a tap.
   - The SHOP's Passes grid with the new card (desktop and phone).
2. **Bigger rings:** TESTING "Spiked rings, no lanterns" step 10: the row of 15 rings from the player's camera, desktop
   and phone. Look hard at the three biggest (Starthorn 55, Voidfang 65, Endless Thornwheel 75 studs): spikes evenly
   spaced and chunky enough, the plinth not paper-thin, the gap at the front still clear. If one looks sparse or
   cluttered, tune `ItemModels` buildSpikes (the spike count cap is 40, thickness grows 0.03 a stud past 35) and say
   what you changed. Part count of the Endless Thornwheel model in the Output.
3. **Launch pads, no cooldown:** TESTING "War bells and launch pads" steps 7 and 8. The Output lines of ten launches
   in a row, a screenshot of a pad mid-throw with several monsters in the air, and `Stats` HeartbeatTimeMs with and
   without a pad in a busy road (300 alive).

## Part 11: the admin panel and Luck 3x, ready to sync (added during the day)
Asked in the cloud chat after Part 10; the code is in `src/`. FIXES lines (all 2026-12-17):
- "for the sake of testing, give me a button to press for admina ccess that lets me have finitite gold"
- "use any turret i want/only use turrets i roll at a certain upgrade level"
- "play whatever level i desire, etc."
- "also let me set my gold to whatever amount fo gold i wouldve earned by that level. like if im on wave 82, i should
  be able to set my gold to the amount i wouldve earned at that level"
- "luck upgrades should be 3x stronger,"

Turrets inside spiked rings are Part 12. The menu
tabs and the wave card stay yours; the admin window only uses `PanelKit.header`, `tabStyle`, `flash` and the
`TabsY` / `BodyBelowTabs` numbers, and finds the left rail by its name (`ProgressUI` … `LeftRail`).

**Sync** as in Part 9 (your own Studio edits first, then pull, then `verify_export`). Changed in git since your
8b28c2b:
- Data: `UpgradeTree` (Luck hexes, Roll Speed prices), `Dice` (the top six prices), `Worlds` (monster strength from
  Desert on), `GameConfig` (`Combat.StructureDamageMult`), **new** `Admin`;
- Util: `NumberFormat` (∞ and `Parse`), **new** `CoinsByWave`;
- Services: `Wallet`, `RunManager`, `CombatService`, `PartyService`, `RunPlayerService`, `ProgressionService`, **new**
  ModuleScripts `AdminAuth` and `AdminService`; the Script `Main` (`AdminService` is last in ORDER; `AdminAuth` is only
  required, not in ORDER);
- Controllers: `UIKit` (∞ in `numberTo`), **new** ModuleScript `AdminController` (it has a Start; ClientMain starts it).
- `Remotes.AdminRequest` is made by `AdminService` at run time: nothing to create for it.

**Check each, then move its FIXES line to Done with the proof:**
1. **Admin panel:** TESTING "Admin panel" steps 1 to 9.
   - Design quality bar: desktop and phone screenshots of every tab, at least two critique rounds. It is built from the
     game's tokens (Theme.Row cards, the red `Admin.Color` window), but nobody has seen it yet. Look hard at:
     - rows that wrap (`UIListLayout.Wraps`) on a phone: the world grid, the chips, the per-branch rows;
     - the cards' automatic height with the checker inside, and the text inside them (cut off? overlapping?);
     - the phone scroll body (a ~374 px window leaves ~224 px under the tabs): can every card be reached?
     - the pill under your new, shorter rail (Index | Stats | Quests): right under it, not over a tile, not cut off at
       the bottom on a phone; it hides while a menu is open;
     - the tab strip: if your header group tabs (`PanelKit.tabStrip`) read better, switch it to them.
     Tune `Data.Admin` (sizes, colours) or `AdminController`, and say what you changed and why. Save them in
     `docs/design-review/admin-panel/` with a short NOTE.md.
   - Step 4's numbers: Grasslands waves 1-81 pay 1.11M at x1 in the panel; a hand-played waves 1 to 5 against the
     panel's wave 6 number.
   - Step 7 from the lobby in Studio (in place) and step 7's JUMP TO WAVE during a wave and during a break.
   - Step 10 in Studio instead of live: a Local Server test with 2 players, `Data.Admin.Studio` false and
     `UserIds = { -1 }` for the test (Player1 is -1, Player2 is -2): Player2 sees no pill and its console call is
     refused with the Output line; put both back before you save. Step 11 needs the published game: leave it to the user.
2. **Luck 3x:** TESTING "Luck hexes 3x" steps 1 and 2 (the Luck I card and Run Stats' Luck with the branch at 2 and
   at 10). The balance report is already re-run (`docs/design-review/balance/REPORT.md`).

## Part 12: turrets inside spiked rings, ready to sync (added during the day)
FIXES line (2026-12-17): "i should be able to place turrets withjin spike rings". The code is in `src/`.

**Sync** as in Part 9. Changed in git since Part 11: Data `GameConfig` (`Spikes.InnerMargin`); Util `ItemModels`
(spikeGeom, `SpikeClear`, the Divine+ crystals over the rim), `PlacementRules` (now requires `ItemCatalog`; `InRing`,
`RingFloorAt`, `Overlaps` takes the item being placed); Services `PlacementService`; Controllers `BuildController`,
`SelectController`. No new scripts.

**Check, then move the FIXES line to Done with the proof:** TESTING "Spiked rings, no lanterns" steps 11 and 12.
- Design quality bar: screenshots from the player's camera, desktop and phone, of turrets inside a Thorn Ring, a Briar
  Ring and an Endless Thornwheel, at least two critique rounds. Look hard at: turret bases or barrels poking into the
  base ring or the spikes (the fit uses the turret's hitbox; if a model is wider than its hitbox, raise
  `Spikes.InnerMargin` and say by how much), the Divine+ crystals now floating over the rim (crown or clutter?), and
  whether the ghost sits under the cursor when you point into a big ring on a phone. Save them in
  `docs/design-review/spike-rings/` with a short NOTE addition.
- In a wave with 300 alive: the monsters crowd the ring, none hits a turret inside (their tags stay full), and
  HeartbeatTimeMs is the same with and without turrets inside the ring.

## Part 13: the 2026-12-18 asks, ready to sync (added 2026-12-18)
Asked in the cloud chat on 2026-12-18; the code is in `src/`. FIXES lines (all 2026-12-18):
- "they don't flash white and pause for 0.2 seconds when hit right now"
- "when soemthign rare is rolled, there is like a splash animation in either the turret or structures at the bottom,
  and it's literally like just a freeze frame of a bunch of lines. and it looks awful. ..."
- "the start of every map needs 20 rolls or else how tf will someone play"
- "where do i even rebirth anymore? it should be a tab in upgrades" (the line "where even is rebirth anymore?" points to
  it and moves to Done with it)
- "the game is still way too easy, the monsters are too easy. what kind of stats can i collect for u to balance change
  this stuff." (this part only puts the play log in place; the line stays open until the re-tune)

**Sync** as in Part 9 (your own Studio edits first, then pull, then `verify_export`). Changed in git since Part 12
(commits cf5b74e, 97c945e, 27da78b, f862cb4 and the docs commit after them):
- Data: `GameConfig` (`Run.FirstWaveDelay` 15, `AutoRoll.FirstRoundHoldMax`, **new** `PlayLog` block), `HitReact`
  (Flash times and distance, **new** `Kill`), `RollPresentation` (**new** `BagCatch`), `Audio` (`Sfx.BagCatch`),
  `UpgradeTree` (`UI.DiceWindow.TabWidth`);
- Services: `RollService`, `RunManager`, `ProgressionService`, `AdminService`, **new** ModuleScript `PlayLog`; the
  Script `Main` (`PlayLog` is last in ORDER);
- Controllers: `EnemyHitReactController`, `EnemyRagdollController`, `PolishFxController`, `HUDController`,
  `ProgressMenuController`, `RebirthPanel`, `RebirthStatsPanel`, `PullCutscene`, `RevealController`, **new**
  ModuleScript `BagCatch` (ClientMain requires it; it has no Start);
- tools only (nothing in Studio): `tools/balance/hit_share.luau`, `tools/balance/playlog_extract.py`.

**Check each, then move its FIXES line to Done with the proof:**
1. **Kill flash:** TESTING "Kill flash" steps 1 to 7. The cause found in the cloud: Epic and rarer turrets kill with
   nearly every hit, and a killing hit never flashed. The FIXES line asks for a count, so add a Studio-only counter
   (hits landed on screen within 220 studs, hits that flashed, kills that stood white) for 20 s of a wave with the
   user's kind of turrets, and say the numbers. If many are dropped by the budget (`MaxStartsPerFrame`) in a big
   horde, say how many and whether it reads as "nothing flashes". Frame captures, desktop and phone: a kill standing
   white, then its pieces in colour. Save them in `docs/design-review/hit-react/` with a NOTE addition.
2. **Bag catch:** TESTING "Rare pull lands in its bag button" steps 1 to 5.
   - Design quality bar: capture every 0.05 s (`CutsceneTimeScale` 0.25, or `BagCatchTest` for the catch alone), on
     desktop and a phone, for a turret and a structure, an Epic, a Legendary and an Infinite (rainbow). At least two
     critique rounds. Nobody has seen it yet. Look hard at:
     - the trail: one smooth ribbon, or a chain of beads? (`Trail.Points`, `Step`);
     - the head's size against the button (`Core`, `Halo`), and the ring's thickness on a phone (`Catch.RingThick`);
     - the sparkles: the same star shape as the game's other sparkles?
     - the tier tag: over the button, clear of the turret hotbar and the toasts;
     - the pop sound (`Audio.Sfx.BagCatch`, ui-pop slowed to 0.82): does it sit with the cutscene's last hit?
   - The whole SURGE and CATACLYSM endings: nothing in them hangs still any more (the scene's own tweens now play out
     before its screen goes). Tap-skip both: no spark is left on screen.
   - Tune `RollPresentation.BagCatch` and say what changed and why. Save the frames in `docs/design-review/bag-splash/`
     with a NOTE.md (what the old frozen frame was, what plays now).
3. **First wave waits for the buff:** TESTING "First wave waits for the 20 First Round Buff rolls" steps 1 to 7, in
   Grasslands and Desert, after an admin start at wave 82 and after a checkpoint CONTINUE. Desktop and phone
   screenshots of the grey strip while it waits. No "[RunManager] First Round Buff hold lifted" warning in a normal run.
4. **Rebirth tab:** TESTING "Rebirth tab in the Upgrade menu" steps 1 to 6.
   - Design quality bar: the tab in the lobby and in a run, desktop and phone, at least two critique rounds. Look hard
     at: three pills beside the Coins chip on a phone (do they fit, do they touch it?); the Rebirth menu scaled into the
     page (text too small on a phone?); Rebirth Stats inside the tab; the red dots. Add the frames to
     `docs/design-review/menu-tabs/` with a NOTE addition.
5. **Play log:** TESTING "Play log" steps 1 to 6.
   - Leave it on: it is the data the user's "too easy" ask needs. Runs meant for balance use no admin actions (the
     rows flag them, so a flagged run is still fine to keep).
   - Run the bot once with it on (`tools/balance/studio/autoplayer.lua`, Grasslands, fresh profile) and save it with
     `python tools/balance/playlog_extract.py <the Studio log> --out tools/balance/measured/play-2026-12-18-bot`.
   - When the user has played their own runs, save those the same way (`play-2026-12-18-1`, `-2` ...) and commit the
     CSVs (no names are in them). The cloud session re-tunes the model from them.

## Part 14: the Grasslands climb, ready to sync (added 2026-12-18)
Asked in the cloud chat on 2026-12-18; the numbers are in `src/`. FIXES line (2026-12-18): "yes i agree, with that rule
but i still think the divine to infinite turrets shuold be able to solo clear" (the answer to "Should I drop the old
rule that strong turrets wipe every Grasslands round fast, so Grasslands can get harder?"). It also feeds the open line
"the game is still way too easy, the monsters are too easy. ...".

What changed: Grasslands keeps its numbers up to wave 25, then its monsters grow 11.8% a wave instead of 3%, so a player
who never rebirths gets stuck around wave 90. One Divine or rarer turret alone still clears every Grasslands wave and
the wave-100 boss (each still kills any wave-99 monster in one shot); Legendary and Mythic turrets no longer do. The
balance model was re-tuned around it (`docs/design-review/balance/REPORT.md`): Desert and every later world get new
monster numbers, the dice from Diamond up new prices, the co-op presets more Luck (Grasslands 30 to 250K), and monster
hits on structures `StructureDamageMult` 0.057.

**Sync** as in Part 9 (your own Studio edits first, then pull, then `verify_export`), after Part 13. Changed in git
since Part 13:
- Util: `WaveMath` (strength reads the new `Waves.LateGrowthFrom` / `LateGrowthPerWave`);
- Data: `Worlds` (every world's `Waves` numbers and `CoopPreset.Luck`; Grasslands gets the two new fields), `Dice`
  (prices from Diamond up), `GameConfig` (`Combat.StructureDamageMult` 0.057);
- tools only (nothing in Studio): `tools/balance/` (`model.py`, `sim.py`, `tune.py`, `tune_lib.py`, `report.py`,
  `apply.py`, `targets.json`, `out/`).

**Check, then move the FIXES line to Done with the proof:**
1. TESTING "Grasslands climb and the one-turret clear" steps 1 to 7. Compare the health numbers with
   `lune run tools/balance/spot_check.luau` (they come from the same `WaveMath`).
2. The one-turret clears are the proof the line asks for: for `StarbinderArbalest` and `CometTailPrism`, at night,
   write down wave 99's time and the wave-100 boss's time; for `NebulaNeedler` and `HexboltArbalest`, how far wave 99
   got (monsters left when it got through, or how long it took). If the Divine turret does not clear wave 99 or the
   boss, say by how much: the cloud session then lowers the climb (`SoloClear.MaxLoad` in `targets.json`) and
   re-tunes. Save a screenshot of each in `docs/design-review/balance/solo-clear/` with a short NOTE.md.
3. With the play log on (Part 13), run the bot once on a fresh profile in Grasslands and save it as
   `tools/balance/measured/play-2026-12-18-bot-climb`. Say its last wave (the bot ended at 25 to 31 before; the first 25
   waves didn't change, so expect about the same).

## Part 15: the coin clink and no pop-ups, ready to sync (added 2026-12-18)
Asked in the cloud chat on 2026-12-18; the code is in `src/`. FIXES lines (2026-12-18): "picking up cash on the ground
should be a money sound", then "like a coins clinking sound"; and "no more notifications taht pop up. we'll do all that
stuff when we make thje tutorial so they understand".

What changed: gold you pick up clinks like real coins, one clink per pile as its gold reaches you (a quick run climbs
a little), and the old "Coin Collect" chime no longer plays for it. Every toast and the explaining text banners
(sandstorm, blizzard, night falls, day breaks, second wind, revived) are off; other players' big pulls are a chat line.
The WAVE banner, the boss card, the cutscenes, the potion flash and the KEEP ROLLING tag stay.

**Sync** as in Part 9, after Part 14. Changed in git since Part 14:
- Data: `Audio` (`Sfx.GoldPickup`, `GoldPickupCandidates`), `CoinDrops` (`Sound`), `UI` (`Toasts.Enabled`, `Banners`,
  `ChatPulls`, `ChatPullColor`, `LogEvery`);
- Controllers: `AudioController` (`Override`, `HoldCoinChime`, per-sound `Pool`), `CoinDropController`, `CoinFlyController`,
  `NotifyController`, `BannerController`, `AdminController` (TOOLS "Gold sound" card);
- Services: `CoinDropService` (Take is sent before paying).

**Check, then move the FIXES lines to Done with the proof:**
1. TESTING "Coins clinking pickup" steps 1 to 7. The sound is the part only a person can judge: measure the 7
   candidates (step 6) and write each one's length, peaks in the first 0.5 s, share above 2 kHz and RMS in
   `docs/design-review/gold-sound/NOTE.md`. A real coins clink has several sharp peaks close together and most of its
   energy above 2 kHz; a chime has one peak and a long tonal tail. If the default (1, "Coins in a hand") measures like
   a chime or is mostly silence, make the best-measuring one the default in `Audio.Sfx.GoldPickup`. Set its Volume to
   about RMS 0.3. Tell the user to try the TOOLS "Gold sound" card and say which number they like.
2. TESTING "No pop-up notifications" steps 1 to 7, with the Output's "[Toasts] held back" lines as the proof (copy
   them into the FIXES line). Screenshot a boss wave and a Desert sandstorm on desktop and phone into
   `docs/design-review/no-popups/` to show the screen stays clear.

## Part 16: monster variety, ready to sync (added 2026-12-18)
Asked in the cloud chat on 2026-12-18; the code is in `src/`. FIXES lines (2026-12-18): "also i need more monster
variance, playing against the same monsters for 100 rounds is so boring" and "please bal;ance accordingly".

What changed (the details are D35 in CLAUDE.md and the `docs/BUILT.md` entry "Monster variety"):
- Worlds 1 to 5 each have four acts (waves 1-25, 26-50, 51-75, 76-100) with their own cast: 30 new monsters and 33 new
  colour variants, old monsters leaving as new ones join.
- A different boss every boss wave, and one wave with two bosses at once (Grasslands 90, wave 80 in the others).
- Monster powers that really do something: charge, leap, burrow, bombers, ranged shots, healers, warders, front
  shields, tanks, splitters, packs; bosses summon, slam and enrage. Each has its own look and sound on screen.
- A twist on waves 5, 15, ... 95 (Stampede, Swarm, Siege, Brutes, Elite wave), and elites from wave 21.
- The balance model counts all of it and was re-tuned (`docs/design-review/balance/REPORT.md` section 2).
- None of it has been seen in Studio. It was checked outside Studio only: Lune compiles every file, the server's power
  modules pass 98 tests with mocked services, and the model matches the game's wave rules on every wave of worlds 1-5.

**Sync** as in Part 9, after Part 15. In git since Part 15:
- New: Data `MonsterPowers`, `WaveTwists`, `Elites`, `MonsterFx`; the ModuleScript `Services.MonsterPowers` and a new
  Folder `Services.Powers` holding Movement, Support, Attacks and Body; `Controllers.MonsterFxController` and a new
  Folder `Controllers.MonsterFx` holding Kit, Shots and Bursts (`ClientMain` starts only the ModuleScripts directly in
  Controllers, so the Folder is skipped there, as it should be); 30 new modules in `ServerStorage.MapTools.VoxelMonsters`.
- Changed: Data `Enemies`, `Worlds`, `Dice`, `GameConfig`, `Fx`, `Admin`, `Audio`; Util `WaveMath`, `CoinsByWave`,
  `HitReactRules`; `Main` (ORDER); Services `EnemyService`, `EnemyModels`, `CombatService`, `TurretService`,
  `BarracksService`, `RunManager`, `RunPlayerService`, `PlayLog`; Controllers `HUDController`, `BannerController`,
  `EnemyAnimController`, `EnemyHitReactController`, `EnemyHealthBarController`, `DamageNumbersController`;
  `VoxelMonsters._Variants`.
- `Remotes.MonsterFx` is made by the server at start; nothing to add for it.
- Then, in Edit: KitAll (prints 157) and BakeAll (TESTING "Monster variety" step 1), and save the place.

**Check, then move the FIXES lines to Done with the proof:**
1. TESTING "Monster variety" steps 1 to 11, desktop and phone. Copy the Output's "[MonsterPowers] ..." power log
   line into the FIXES line as the proof that each power fired.
2. This is visual work, so the design quality bar applies (CLAUDE.md): screenshot at desktop and phone size the slam
   (mid-telegraph and at the landing), the charge lane, a bomber's fuse, ward bubbles, the 4 elites side by side at the
   normal camera distance, a burrow trail, the summon circle, an enraged boss with the hot boss bar, the WAVE banner
   with each twist's colour, the twist tag under the wave card, the pair boss card and the pair boss bar, the blue and
   cyan damage numbers, and each world's act at wave 83. Write an honest critique of each (what reads cheap, cluttered,
   too faint or too loud at 300 monsters), fix it (looks and budgets are in `Data.MonsterFx`), screenshot again: at
   least 2 rounds. Save the final screenshots and a NOTE.md in `docs/design-review/monster-variety/studio/`.
3. Sounds: the 31 new sounds are stand-ins built from sounds the game already uses (TESTING step 10). Judging them
   by ear is the user's (see the top of this brief). What you can do: measure each one's RMS as in Part 15 and set its
   Volume so none stands far above or below the game's other sounds (the ticker's tick 0.11, the KACHING 0.68); and for
   the ones the effects helper thought a real Creator Store sound would do clearly better (the slam boom, the charge
   snort, the fuse beep, the ward bubble crack and shatter, the burrow rumble, the enrage roar, the twist stamp), list
   2 or 3 candidate ids each in the NOTE, with their measurements, for the user to pick by ear.
4. Balance: the six one-turret runs of `docs/design-review/monster-variety/BALANCE-CHECKS.md`. Write each run's time,
   whether monsters piled up on you, whether the turret was destroyed, and its PLAYLOG row into a results table under
   the table there. Then re-run TESTING "Grasslands climb and the one-turret clear" steps 1 to 3 on the new casts (the
   Part 14 runs used the old ones). If a "should hold" turret fails or a "should fail" one holds, don't change any
   numbers: write it down and tell the user; the model is re-calibrated from those runs.
5. Performance: TESTING step 8, with the script profiler's numbers for `Services.MonsterPowers` and
   `MonsterFxController` at 300 monsters in the NOTE. If either is over budget, lower `Data.MonsterFx` budgets or
   `Data.MonsterPowers.TickHz` and say so.
6. Save the PLAYLOG rows of these runs with `tools/balance/playlog_extract.py` into `tools/balance/measured/`
   (`play-<date>-variety.csv`): the model reads them.
7. The FIXES lines ask for waves 30, 55 and 80; those are boss and twist waves now, so the checks use the plain waves
   next to them (33, 58, 83) and every boss wave on its own. Say so in the proof.

## Part 17: harder waves 1-25, a slot every 25 waves, the monster sliders, ready to sync (added 2026-12-18)
Asked in the cloud chat on 2026-12-18; the code is in `src/`. **In Studio since 9dd7498. Part 18 changed some of the same files
again and re-tuned the numbers below: sync Part 18, then do Part 17's checks on Part 18's numbers (TESTING has them).** FIXES lines (2026-12-18):
- "make waves 1-25 harder now"
- "make it so that u can unlock 1 new turret and 1 new structure every 25 rounds. so 3 becomes 4 turrets allowed to palce"
- "i should get a slider for monster damage and health, whatever i set it to should be the new strenght for that round
  in admin. i';ll prompt the terminal when i want it to be applied and saved."
- "also i think make the turrets 5x weaker": decided with the user to try it with the HEALTH slider first (x5 plays
  like turrets 5x weaker). No turret numbers change; leave that line open for the user.

**Work in parallel** (the user, 2026-12-18: "also u should create sub agents so u can do these tasks at the same
time"; now in CLAUDE.md's Working agreement): Studio is one at a time, so do the Studio checks yourself and give
subagents what doesn't need Studio, at the same time: e.g. one reads the diff of these 16 files for anything that
won't run in Studio, one prepares the screenshot critique notes as your screenshots come in, one extracts and checks
the play logs. Paste each its FIXES lines.

What changed (details: D4, D20 and D32 in CLAUDE.md, the `docs/BUILT.md` entries "Harder Grasslands waves 1-25",
"A slot every 25 waves" and "Admin MONSTERS tab"):
- Grasslands' first 25 waves are harder. The balance model now sizes them by how much of a new player's damage they
  take: about 30% on wave 1, 60% on wave 24 and 65% on the wave-10 boss (13%, 20% and 43% before). Monster health
  x2.72 and +5.1% a wave (were x1 and +3%); a Goblin Raider has 435 health on wave 1 (160 before). The model's new
  player now loses at the wave-30 boss (the wave-40 boss before). From wave 26 monsters grow 10.5% a wave, so late
  Grasslands monsters are about twice as tough as before; the extra slots make up for it, and a skipped rebirth still
  stops you around wave 90. The re-tune also moved the other worlds' monster numbers, the dice from Starsteel up and
  the hits on structures (`StructureDamageMult` 0.051).
- Every 25 waves cleared in a run add 1 turret and 1 structure slot (waves 26-50 +1, 51-75 +2, 76-100 +3), on top of
  the rebirths. The turret hotbar grows the new slot with a NEW SLOT pop and fills it, EQUIP BEST bounces.
- The admin panel has a MONSTERS tab: HEALTH and DAMAGE sliders that multiply every monster from that moment (the ones
  alive too, keeping their share of health). Nothing is saved. The Output and the play log record every value with
  its world and wave.
- A fresh-eyes review (a subagent, 2026-12-18) found no crash bugs; its fixes are in the same files: EQUIP BEST's bounce
  no longer turns its press squash off (`UIKit.punch` and `pressFx` share one UIScale), a slot that opens while every
  turret is placed still shows the bar with the new slot, a CONTINUE or an admin start at wave 26+ doesn't pop a slot,
  a monster's Ward / Armored shield scales with the HEALTH slider, the play log has the strength at a wave's end too
  (`m_hp_end`, `m_dmg_end`) and flags sliders set in the lobby, a typed value is sent only when it changed (x12.5
  shows as x12.5), and the HP / DMG tag sits centred under the ADMIN pill.

**Sync** as in Part 9, after Part 16. In git since Part 16 (16 scripts):
- Data: `Worlds` (every world's `Waves` numbers), `Dice` (prices from Starsteel up), `GameConfig`
  (`Placement.Limits` `WaveStep` / `WaveSlotsMax`, `Combat.StructureDamageMult` 0.051), `UI` (`Hotbar.Unlock`),
  `Admin` (the `Monsters` tab, `MonsterStrength`);
- Services: `LuckService`, `PlacementService`, `EnemyService`, `RunManager`, `AdminService`, `PlayLog`;
- Controllers: `TurretHotbarController`, `RollController`, `AdminController`, `EnemyHitReactController`, `UIKit`;
- tools only (nothing in Studio): `tools/balance/` (`sim.py`, `tune.py`, `report.py`, `targets.json`, `out/`,
  `playlog_extract.py`),
  `docs/design-review/balance/REPORT.md` and `MODEL.md`, `docs/design-review/monster-variety/BALANCE-CHECKS.md`.

**Check, then move the FIXES lines to Done with the proof:**
1. TESTING "Admin MONSTERS tab" steps 1 to 9, desktop and phone. It is UI, so the design bar applies: screenshot the
   tab at both sizes (x1 and HEALTH x5), critique, fix, screenshot again, at least 2 rounds; save the final ones in
   `docs/design-review/admin-monsters/` with a NOTE.md. Copy one `[Admin] Monster strength: ...` Output line and one
   PLAYLOG row ending in `5.00,1.00,5.00,1.00` into the FIXES line as the proof.
2. TESTING "A turret and structure slot every 25 waves" steps 1 to 9. Screenshots of the hotbar growing (the NEW SLOT
   pop mid-animation and settled), desktop and phone, two critique rounds, in `docs/design-review/run-slots/` with a
   NOTE.md. Write the `TurretLimit` / `StructureLimit` player attributes at waves 24, 26, 51, 76 and after a CONTINUE
   from wave 51 into the FIXES line.
3. TESTING "Harder Grasslands waves 1-25" steps 1 to 5, then "Grasslands climb and the one-turret clear" steps 1, 2, 3
   and 5 again (their numbers changed). Compare health with `lune run tools/balance/spot_check.luau`. For the one-turret
   runs write the times as in Part 14 step 2: `StarbinderArbalest` and `CometTailPrism` at night must still clear wave
   99 and the wave-100 boss; if one doesn't, say by how much.
4. **Replaced by Part 18 check 3** (new profiles start on the Iron die now, so there is no Wooden run). Was: the bot
   on a fresh profile at the new numbers (as in Part 14 step 3). The bot never buys a die, so it plays the
   free Wooden die like a brand-new player who presses PLAY at once; save it as
   `tools/balance/measured/play-2026-12-18-bot-early`. Then once more on a fresh profile given the Iron die first
   (admin PROGRESS, die Iron; the balance model's new player buys Iron with its 300 starting Coins before its first
   run), saved as `play-2026-12-18-bot-early-iron`. The model expects the Wooden run to lose at the wave-10 boss and
   the Iron run at the wave-30 boss; it leaves out night and destroyed turrets, so both may end sooner. For each run
   write into the FIXES line "make waves 1-25 harder now" its last wave, how it ended, whether that wave was at night,
   and the `taken`, `hp_min` and `lost_t` columns on waves 1, 5, 9 and 10 (the play log has no load column: the cloud
   session works the load out from the CSV). Then the Wooden bot again with the HEALTH slider at x0.5 and at x2: last
   waves only.
5. Don't change any balance number from these results. The user picks the strength by feel with the sliders.

**When the user tells you to apply and save slider values** ("i'll prompt the terminal when i want it to be applied
and saved"):
1. Collect what they played with: the `[Admin] Monster strength: ...` lines in the Output and the `m_hp` / `m_dmg`
   (and `m_hp_end` / `m_dmg_end`) columns of the play log (`python tools/balance/playlog_extract.py`). Read them back to the user per world and wave
   range ("Grasslands waves 1-25: health x3, damage x1; ...") and ask which ones to keep.
2. Write the kept values, word for word with the world and waves, into the FIXES line "i should get a slider ..." and
   into `tools/balance/measured/feel-<date>.md`, with the commit of the data they were played on (`git log -1`).
   Commit and push that.
3. The game's monster numbers are tuned numbers (D20: never hand-edit them; changing one breaks the rebirth times and
   walls the model keeps). Turning the values into the game's numbers is a balance-model run with new targets (it may
   move rebirth times or walls, which the user then decides on). Tell the user the values are saved and give them this
   line to paste into the cloud chat: "Apply the slider values in tools/balance/measured/feel-<date>.md through the
   balance model". If the user wants it done here instead: follow `docs/design-review/balance/MODEL.md` (needs Python 3
   and Lune), show the user what moves before you push, and never hand-edit a tuned number.

## Part 18: new players start on the Iron die, nights in the balance model, ready to sync (added 2026-12-18)
Asked in the cloud chat on 2026-12-18; the code is in `src/`. FIXES line (2026-12-18):
- "sure" (the answer to "Should new players start with the Iron die?", asked because with the harder waves 1-25 a new
  player on the free Wooden die lost at the wave-10 boss)

What changed (details: D20 in CLAUDE.md, the `docs/BUILT.md` entries "Starting dice (Iron)", "Play log night column"
and "Balance: the Iron start and Grasslands nights"):
- A new profile has the Iron die (x5 Luck) equipped and owns Wooden, Stone and Iron (`Data.Dice.Start`,
  `Dice.StartOwned`); a rebirth resets the dice to these; older saves get them on their next load
  (`ProgressionService:EnsureStartDice`, an Output line when it changes something). Admin: BACK TO IRON (was WOODEN
  ONLY), SET AS NEW PLAYER and RESTORE use the start dice; the Rebirth tab says "(back to Iron)". The Wooden die's
  description reads "The first die ever carved." The 300 starting Coins stay.
- The play log has a new last column, `night`: the share of each wave that was night.
- The balance model's new player starts the same way and spends its 300 Coins on Luck I and Roll Speed I (it now keeps
  the upgrade tree's order; before, it bought Wave Bonus I, which the game only sells after Coins II). The model counts
  Grasslands nights (monsters spawned at night: 1.25x health, 1.1x speed; 40% of each 4-minute day). Re-tuned to the
  same targets and applied: Grasslands monster health x2.88, +5.2% a wave, bosses x1.09, +10.2% a wave from wave 26,
  `FinalBossMult` 0.153; `StructureDamageMult` 0.057; the dice from Starsteel up (Starsteel 60M, Moonstone 180M,
  Sunfire 550M, Aurora 820M, Eclipse 1.2B, Nebula 2.2B, Quasar 8.8B, then x8 a die to Infinity 2.1Qa). A Goblin Raider
  has 460 health on wave 1 (435 in Part 17), the wave-10 boss 29.7K. Rebirths at 0.8, 3.0, 7.0, 13.9 and 26.6 h;
  skipped-rebirth walls 89, 179, 287, 584. The new player's first run ends at the wave-30 boss counting nights by
  their share; a boss is all day or all night, so on random clocks (`tools/balance/night_spread.py`) a run with AUTO
  WAVE on ends at wave 28 or 29, and one where START is pressed by hand at the wave-20 boss about half the time and
  mostly at wave 25 (the SIEGE) otherwise.

**Sync** as in Part 9, on top of Part 17 (in Studio since 9dd7498). Changed in git since then (14 scripts):
- Data: `Dice` (`Start`, `StartOwned`, the prices from Starsteel up, the Wooden description), `Worlds` (Grasslands'
  `Waves` numbers), `GameConfig` (`Combat.StructureDamageMult` 0.057);
- Services: `ProfileTemplate`, `ProgressionService`, `AdminService`, `LuckService`, `RunStatsService`, `RunManager`
  (the Studio-only DEBUG action `OldSaveDice`), `PlayLog` (the `night` column);
- Controllers: `AdminController`, `DicePanel`, `LobbyDiceShop`, `RebirthPanel`;
- tools only (nothing in Studio): `tools/balance/` (`sim.py`, `tune.py`, `tune_lib.py`, `model.py`, `report.py`,
  `dump_data.luau`, `targets.json`, `out/`, `playlog_extract.py`, new `night_spread.py` and `hp_at.luau`),
  `docs/design-review/balance/REPORT.md`, `MODEL.md` and `progress.svg`,
  `docs/design-review/monster-variety/BALANCE-CHECKS.md`.

**Check, then move the FIXES line to Done with the proof:**
1. TESTING "Starting dice (Iron)" steps 1 to 9. The changed texts are UI, so the design bar applies: screenshot the
   Upgrade menu's Dice tab, the admin PROGRESS die card (BACK TO IRON) and the Rebirth tab's "(back to Iron)" line on
   desktop and phone; check every text fits (no wrapping or cut-off) and reads well, fix and screenshot again (at least
   2 rounds); save the final ones in `docs/design-review/iron-start/` with a NOTE.md. Copy the "start dice: ..." Output
   line of step 6 into the FIXES line.
2. TESTING "Harder Grasslands waves 1-25" steps 1 and 2 on these numbers (this replaces the first half of Part 17
   check 3; do its one-turret runs on these numbers too).
3. The bot on a fresh profile (this replaces Part 17 check 4): admin PROGRESS, SET AS NEW PLAYER (the Iron die), then
   Luck I and Roll Speed I (Upgrade menu, 180 of the 300 Coins: what the model's player buys); Grasslands with Auto Roll
   and AUTO WAVE on and the play log on; save it as `tools/balance/measured/play-2026-12-18-bot-early-iron`. The model
   expects it to end at wave 28 or 29, sooner if the wave-20 boss or the wave-25 SIEGE spawns at night or turrets are
   destroyed. Write into the FIXES line "sure" its last wave, how it ended, the `night` share of its last 3 waves, and
   the `taken`, `hp_min` and `lost_t` columns on waves 1, 5, 9, 10 and 20. Then once more with AUTO WAVE off and START
   pressed about 10 s into each break: its last wave and the `night` share of its last wave. Then with the HEALTH
   slider at x0.5 and at x2 (AUTO WAVE on): last waves only.
4. Don't change any balance number from these results. The user picks the strength by feel with the sliders.

## Part 19: the 2026-12-19 asks, ready to sync (added 2026-12-19)
Asked in the cloud chat on 2026-12-19; the code is in `src/`. FIXES lines (2026-12-19):
- "turrets should say their quriks, like splash damage, vs electric, stuff like that so they know why a lower dps
  turret is placed above a higher one"
- "also if the 3 best turrets are already in the field, it should say that"
- "also within the structures and turrets tab, there should be a butotn to recall all structures"
- "wyhen u click a turret to see it's stats, remove the range stat and replace wiht total damage delt"
- "i just sold an item with turrets on top and the turrets just disappeared. as mentioned beofer they need ot just
  fall down."
- "remove regen on structures"
- "timelimit of 2 minutes to beat each round. at 1:30, highligh all mobs that are alive in red and visible through
  walls"

Four more of today's asks are still being built in the cloud session and come in a Part 20: the wave gamble, turrets
that can't shoot through walls, the gliding monsters, the three turrets in the sky. Don't start those from the FIXES
lines; wait for Part 20. (If the user asks you to clear the three sky turrets now: select each in the Explorer, note
its name, owner attribute and position in STUDIO.md, then delete it.)

What changed (details: D4, D9, D16, D24 and D36 in CLAUDE.md, the `docs/BUILT.md` entries from "No structure regen"
to "Wave clock"):
- **Turret power and quirk tags** (D4): every turret ranking (the hotbar and EQUIP BEST, SELL UNUSED, the server's
  EquipBest) sorts by DPS x the monsters one shot hits in a crowd (`Util.TurretPower`, densities in
  `TurretRoles.Balance.Crowd`). Hotbar cards and TURRETS panel cards carry a small pill with the turret's main quirk
  and that crowd factor ("SPLASH x5.3", "PIERCE x9.7", "CHAIN x2.3", "AURA x12", "FROST x3.4", "SINGLE"), coloured by
  quirk; their tooltips say what each quirk does and "Ranked by its damage in a crowd: X DPS x5.3 = Y". The quick
  build tray's cards are too small for a pill: their tooltips have the lines. Turret cards in the panel are 150 x 194
  (were 176 tall) for the pill row.
- **Your best are placed** (D4): once every turret slot holds a turret, the hotbar only keeps bag turrets that beat
  your weakest placed one, and its empty slots hide. EQUIP BEST with nothing better shows a card where the bar goes:
  "YOUR BEST 3 ARE PLACED" (gold, trophy) or "NO TURRETS IN YOUR BAG" (teal), for 3.2 s. The roll bar's line reads
  "Best 3 placed · Structures 2/3" and EQUIP BEST stops glowing. A turret you roll that beats your weakest placed one
  comes onto the bar by itself with its green arrow.
- **RECALL ALL** (D16): a third button in both panels' bottom bar (Sell selected | Sell unused | Recall all; tap twice)
  brings every placed item of that kind back to the bag, as many as fit; the turrets on recalled structures fall.
- **Turrets fall off sold and picked-up structures** (D9): selling, picking up or recalling a structure drops its
  turrets the way a destroyed one does (onto your structure below, else the ground, else the bag). Moving a structure
  still carries them along.
- **Damage dealt on the turret card** (D24): the card of a placed turret shows "N dealt" (trophy) where Range was, the
  same number as its Run Stats line, counting up while the card is open (model attribute `DamageDealt`, written at most
  every 0.3 s). A turret picked up and placed again keeps its number and its kills.
- **No structure regen** (D4): every structure's `Regen` is 0; traits and mutations give structures none; Mending no
  longer rolls on structures and Ironclad / Immortal show only their health part on them; the Living Walls augment is
  retired. Turrets with Mending or Immortal and resting barracks soldiers still heal.
- **Wave clock** (D36): every wave has 2:00 from its start (the wave-100 wave 2:30, since its monsters take about 110 s
  to arrive). The wave card's foot shows m:ss and a draining bar while a wave is live; from 0:30 both turn red (a punch,
  then a tick each second), and every monster still alive glows red through walls, buildings and hills (one Highlight,
  AlwaysOnTop, on `workspace.Enemies`, which is a Model now, Nonatomic). The clock pauses during anyone's rare-pull
  cutscene and while every player is down and a revive is being decided. At 0:00 monsters stuck in one spot for 20 s are
  removed; otherwise the run is lost at once: TIME'S UP on the defeat card, no Second Wind, no revive offer. Admin TOOLS
  (Run): "Wave clock on/off", "Clock to 0:35", "Clock to 0:05"; the ADMIN pill shows NO CLOCK while it is off. Play log:
  `clock_left` and `time_up` columns. The balance model already counts a wave lost when it takes more than about 84 s,
  so it needed no change.

**Sync** as in Part 9, on top of Studio as it is now (your last push is adce390). Changed in git since then (33
scripts, 3 of them new):
- Data: `Admin` (TOOLS rows), `Augments` (Living Walls weight 0), `Gadgets`, `Structures`, `Traps` (Regen 0),
  `GameConfig` (`Run.WaveClock`), `RunStats` (`DealtSyncSeconds`), `Traits` (`StructureDescription`,
  `DescriptionFor`), `TurretRoles` (`Balance.Crowd`), `UI` (`Hotbar` Quirk / Notice / CardHeight, `Bag.TurretCard` /
  `Bag.Quirk` / `BottomBar` / `Recall`, `Hud.WaveCard.Clock`, `MonsterAlert`);
- Util: `ItemStats`, `RollOdds`, and **new** `TurretPower` (ModuleScript in ReplicatedStorage.Shared.Util);
- Services: `AdminService`, `EnemyService`, `PlacementService`, `PlayLog`, `RollService`, `RunManager`,
  `RunStatsService`, and **new** `WaveClock` (ModuleScript in ServerScriptService.Services; RunManager requires it,
  it isn't in Main's list);
- Controllers: `AdminController`, `BuildUI`, `GameOverController`, `HUDController`, `InventoryController`,
  `MonsterFxController`, `RollController`, `RollGateController`, `SelectController`, `TurretHotbarController`,
  `UIKit`, and **new** `MonsterAlertController` (ModuleScript in StarterPlayerScripts.Controllers; ClientMain starts it).
- New remote: `RecallAllRequest` (PlacementService makes it at start, nothing to add by hand).
- **`workspace.Enemies` is a Model now.** EnemyService makes it at start and replaces a Folder of that name if the place
  has one saved. In Edit mode check the Workspace: if a saved `Enemies` Folder is there, delete it and `save_place`
  (a client that grabbed the saved Folder before the server swapped it would miss every monster). Then play once and
  check the Output for errors from the controllers that watch `workspace.Enemies` (health bars, hit react, ragdolls,
  animation, monster FX, manning, banners): none should mind, but this is the first time it isn't a Folder.

**Check, then move the FIXES lines to Done with the proof** (all UI checks follow the design bar: desktop and phone
screenshots, a written critique, fixes, screenshots again, at least 2 rounds):
1. TESTING "Turret quirks and best placed" steps 1 to 10. Save the final screenshots in `docs/design-review/turret-quirks/`
   with a NOTE.md: the hotbar with three different quirk pills (one SPLASH or PIERCE ranked above a SINGLE with the
   bigger DPS number), a TURRETS panel page, a hotbar card's tooltip, the "YOUR BEST 3 ARE PLACED" and "NO TURRETS IN
   YOUR BAG" cards mid-pop and settled, the roll bar's "Best 3 placed" line, a better roll arriving on the bar with its
   arrow. Check the pill text fits on the 82 px hotbar card on a phone (the longest is "PIERCE x9.7").
2. TESTING "Recall all" steps 1 to 12 and "Turrets fall off sold and picked-up structures" steps 1 to 5. Screenshots of
   the bottom bar (all three buttons, desktop and phone, including a narrow panel where Sell selected takes its own row)
   and of turrets falling, in `docs/design-review/recall-all/` with a NOTE.md. Write the bag and placed counts before
   and after each RECALL ALL into the FIXES lines.
3. TESTING "Damage dealt on the turret card" steps 1 to 6: the card on desktop and phone, its number next to the
   turret's Run Stats line (write both numbers into the FIXES line), in `docs/design-review/turret-quirks/` (same NOTE).
4. TESTING "No structure regen" steps 1 to 9; copy the health of each hit structure at 0 s and 60 s into the FIXES
   line.
5. TESTING "Wave clock" steps 1 to 13. Screenshots in `docs/design-review/wave-clock/` with a NOTE.md (PLAN.md is
   there): the clock at 2:00, at 0:45, red at 0:29, paused during a CATACLYSM, the red glow seen from inside a room,
   from far away across a hill and on a phone, the TIME'S UP defeat card. Measure the glow's cost at 300 monsters
   (Grasslands wave 90+ with admin god mode, `Stats` RenderCPUFrameTime with and without the alert, as in the perf
   rules in CLAUDE.md "Notes"); if it costs more than 1 ms a frame, try `UI.MonsterAlert.Mode = "PerMonster"` (the 24
   nearest monsters) and write both numbers in the NOTE. Copy one play log row with `clock_left` and one with
   `time_up` = 1 into the FIXES line.
6. Don't change any balance number from these results.

## Part 20: the rest of the 2026-12-19 asks, ready to sync as they land (added 2026-12-19)
Do Part 19 first. This part grows during the day: each item below says when it landed. Pull before you start, and do
the items that are here. All four (20a to 20d) have landed.

### 20a. Turrets in the air (landed 2026-12-19, merged 5784189)
FIXES line: "there''s three turrets in the skym remove them". Findings, the reasoning and the Studio steps:
`docs/design-review/sky-turrets/NOTE.md`.
- The three are most likely models saved in the place (earlier Edit-mode previews); no code can remove those. Find them
  with `docs/design-review/sky-turrets/sky_list.luau` in Edit mode and delete them with `sky_delete.luau` (NOTE steps 2
  to 5). If Edit mode shows none, look in a run on the Server and the Client as the NOTE says.
- Real bugs fixed: Swamp mud sank a structure without its turrets and the pieces stacked on it; a CATACLYSM's giant
  item could stay in the sky if its build failed; skipping a CATACLYSM ran its ending twice (two flights into the bag
  button: this touches the bag splash line, so look at it while you have it on screen).
- A safety net: every wave start puts down any turret left floating, with an Output warning per find (each warning is a
  bug path: write it into STUDIO.md). Admin TOOLS > Structures: "Floating turrets" (lists) and "Drop floating turrets".

**Sync** on top of Part 19 (7 scripts, none new): `Data.Admin` (two Structures tools), Services `PlacementService`
(`Sink`, `FloatingTurrets`, the wave-start check), `RunManager` (DEBUG `FloatingTurrets`), `Mechanics/Sinking`
(ServerScriptService.Services.Mechanics), Controllers `PullWorldFx` and `PullCutscene` (one line: the CATACLYSM skip).
`PlacementService`, `RunManager` and `Data.Admin` are in Part 19's list too: sync them once, from git as it is now.

**Check, then move the FIXES line to Done with the proof:** TESTING "Turrets in the air" steps 1 to 11. Screenshots of
where the user's three were, before and after deleting them, and of the Swamp room with its roof turrets after 2 minutes
of mud (desktop is enough: nothing here is UI). Copy the `sky_list.luau` Output lines of the three (their paths and
heights) and the "[Placement] floating turrets: 0" line into the FIXES line. Then `save_place` and ask the user to save
the place file (File > Save to File), since the deletes are in the place itself.

### 20b. The wave gamble (landed 2026-12-19, merged 84f536f)
FIXES line: "allow them to gamble levels foward. they can jump forward 5 levels, but if they lose they go back ten
levels. and there's a 5 minute cooldown on the gamble". What it does: D37 in CLAUDE.md; the look and the flip:
`docs/design-review/wave-gamble/PLAN.md`; the code: the `docs/BUILT.md` entry "Wave gamble".
- In a solo run's break from wave 10, a GAMBLE chip under the wave card: two taps flip a coin (50/50); win: 5 waves
  ahead, lose: 10 back; then 5 minutes of real time before the next.

**Sync** on top of Part 20a (13 scripts, 3 new). Create the new ones FIRST: `Main` waits for every service in its
ORDER without a time-out, so a `Main` that names WaveGamble before the module exists stops every service after it
(RollService, PartyService, ... PlayLog) from starting:
- new ModuleScripts: `ReplicatedStorage.Shared.Util.WaveGambleRules`, `ServerScriptService.Services.WaveGamble`,
  `StarterPlayer.StarterPlayerScripts.Controllers.WaveGambleController`;
- Data: `GameConfig` (`WaveGamble`), `UI` (`UI.WaveGamble`; the controller needs it), `Admin` (TOOLS "Wave gamble");
- Services: `Main` (Script: "WaveGamble" after "RunManager"), `RunManager`, `ProgressionService`, `LuckService`,
  `ProfileTemplate`, `PlayLog` (`gamble` after the wave clock's columns);
- Controllers: `HUDController` (3 lines).
`RunManager`, `PlayLog`, `HUDController`, `GameConfig`, `UI` and `Data.Admin` are in earlier lists too: sync them once,
from git as it is now.

**Check, then move the FIXES line to Done with the proof:** TESTING "Wave gamble" steps 1 to 13. Design bar:
screenshots at 1920 x 1080 and on a phone (Device emulator, landscape) of the chip ready (with the card and START),
armed, mid-flip (a recording or two quick frames), the win, the loss and the countdown; critique with PLAN.md's
checklist, fix, screenshot again (at least 2 rounds); save the finals in `docs/design-review/wave-gamble/` with a
NOTE.md. If "−" draws as a box, set `UI.WaveGamble.Texts.Minus` to "-". Copy the two "[WaveGamble] ..." Output lines
and a play log row with +5 / -10 into the FIXES line.

### 20c. Turrets need a clear line (landed 2026-12-19, merged b23a15e)
FIXES line: "make it so that turrets cant shoot through walls, except for the structure they're standing on, make sure
their range indicator shows their blind spots". What it does: D38 in CLAUDE.md; the code: the `docs/BUILT.md` entry
"Turrets need a clear line".
- A turret only hits monsters it can see: a structure between them blocks, except the one it stands on and what holds
  that one up. Mortars lob over walls. A turret's range ring shades its blind spots dark.

**Sync** on top of Part 20b (14 scripts, 2 new). Create the new ones FIRST: `PlacementService` and `TurretService` wait
for `Util.TurretSight` with no time-out (a `PlacementService` synced before it exists stops every service after it in
Main's ORDER), and `BuildGhost` / `SelectController` require `SightShade` directly (building breaks without it):
- new ModuleScripts: `ReplicatedStorage.Shared.Util.TurretSight`, `StarterPlayer.StarterPlayerScripts.Controllers.SightShade`;
- Data: `GameConfig` (`Placement.Sight`), `TurretRoles` (Mortar `Lob`), `Fx` (`Fx.Lob`);
- Util: `ItemCatalog` (one line), `TurretPower` (LOBS; it is new in Part 19's list);
- Services: `PlacementService`, `TurretService`;
- Controllers: `FxController`, `BuildGhost`, `BuildController` (2 lines), `SelectController`, `ManningController`.
`GameConfig`, `PlacementService`, `TurretPower`, `SelectController` and `BuildController` are in earlier lists too: sync
them once, from git as it is now.

**Check, then move the FIXES line to Done with the proof:** TESTING "Turret sight" steps 1 to 16. Design bar:
screenshots at 1920 x 1080 and on a phone (Device emulator, landscape) of a ring with a shadow (placing, dragging from
the hotbar, a clicked turret); critique (does the shade read as "can't shoot here" at a glance, is it too dark or too
faint over grass and the plaza, are its edges jagged, does it fight the ring), tune `GameConfig.Placement.Sight.Ring`
(Color, Transparency, Lift, Simplify), screenshot again, at least 2 rounds. Save them in
`docs/design-review/turret-sight/` with a NOTE.md that has the step-14 profiler numbers (sight on and off). A recording
or quick frames of step 3 and of the Mortar's arc. Then the user's verdict.

### 20d. Monsters always step (landed 2026-12-19, merged 2446e04)
FIXES line: "half the time i see the monsters gliding instead of walking". What it does: D22 "Monsters always step" in
CLAUDE.md; the code and its numbers: the `docs/BUILT.md` entry "Monster walk".
- Monsters in view now walk out to 400 studs (every monster past 150 used to slide along standing, and the rifts are 240
  out), read their speed over the bursts positions arrive in, never alias at slow update rates, and walk on when this
  client holds a hit stop the server didn't make.

**Measure the old code first:** before you paste anything of 20d, do TESTING "Monster walk (no gliding)" step 9 on the
old `EnemyAnimController` (Parts 19 to 20c don't touch it), and write the numbers down.

**Sync** on top of Part 20c (4 scripts, 1 new). Create the new one FIRST: `EnemyAnimController` requires
`Util.MonsterGait` directly (without it no monster animates):
- new ModuleScript: `ReplicatedStorage.Shared.Util.MonsterGait`;
- Data: `Fx` (`Fx.MonsterWalk`; `Fx` is in 20c's list too: sync it once, from git as it is now);
- Controllers: `EnemyAnimController` (rewritten), `EnemyHitReactController` (`Pose` returns two more values, new
  `Release`).

**Check, then move the FIXES line to Done with the proof:** TESTING "Monster walk (no gliding)" steps 1 to 11 on the new
code: step 9 again with the same setup (pass: the controller's time is at most the old within about 10% in each setup,
and PhysicsStepTimeMs is not higher; if it is higher, raise `Fx.MonsterWalk.FarDiv` to 5 (`MinSeenHz` 6 keeps it from
going past 5 at 30 fps) and measure again before anything else), and step 10's seven clips. Save the clips (or quick
frames) and a NOTE.md with the old and new numbers in `docs/design-review/monster-walk/`. Then the user's verdict.

## START HERE, Parts 22 to 65: one sync for everything (rewritten 2027-01-01; replaces every "Sync" line in those parts)
Part 21 is done; nothing after it is in Studio yet. Everything up to Part 65 is finished and tested outside Studio, and the scripts need each other's newest version, so put it all in **in one go**. This goes before
your start message (it says "Parts 22 to 27", and that `NewTurrets` stays false: both are out of date) and before every commit range and every "`NewTurrets` stays false" in a part below. The ranges are only
there to look up what a part changed.
1. **Save the place under a second name first** (File > Save to File As, or ask the user), and make the old save of TESTING "The switch from the old turrets to the new ones" step 1: a checkpoint with old turrets standing (on the ground
   and on a roof). If saves don't outlive a playtest, copy that checkpoint's table out and put it back into the save from the command bar after the sync.
2. **Bring Studio's own changes home:** export, `python tools/verify_export.py`; anything changed in Studio that isn't in git yet goes into `src/` and gets committed. Nothing of yours may be overwritten.
3. **Take `src/` as it is at commit `5bd3d20`**, plus what the PC itself changed after it. With the manifest of Part 21 `verify_export.py` lists exactly what is missing: 426 EXTRA (new scripts) and 74 MISMATCH (changed ones);
   nothing is deleted. Take nothing newer unless a part here names it.
4. New plain **Folders** (not scripts): `Shared.Furniture`, `Shared.TurretModels`, `Shared.Turrets`, `Services.Acts`, `Controllers.CastleCubes`, `Controllers.CastleRoomFx`, `Controllers.TurretFx`, `Controllers.TurretPilots`,
   `Controllers.TurretShows`. The remotes are made by the server.
5. Do it with the game stopped, compile every script before you put it in, then run `verify_export.py` again: 0 problems. Half of it makes the game wait for ever while it loads. Write the new manifest, commit, push.
6. **The switches as they are in the file, and as they stay saved:** `NewTurrets = true` (the 54 new turrets replace the old ones), `Castle.On = false`, `Castle.Plain = false`, `Combos = false`. Turn the castle and the combos on only
   for their checks, and off again.
7. Start the game: it loads with no error and no "infinite yield", a wave runs, new turrets roll and fight, CONTINUE on the old checkpoint works. If not, say so and fix that first.
8. **Then the checks, in this order** (what the user will notice first comes first): 43 with 52 and 63 (the new turrets roll, new players start on the Wooden die, two fresh runs), 29 (one side, the gamble), 22 (turrets on walls), 24, 25, 27, 28, 30, 32, 45 (the turrets), 31, 34, 38, 40, 42, 46,
   49, 51, 58, 60, 64, 65 (riding them), 36 (frame times). Then bake once, in Edit mode: `tools/castle/bake_looks.luau` until "all baked" (625 looks) and `tools/castle/bake_furniture.luau` as Part 26 says, and save the place. Then 26, 33, 44, 39 with 47, 35, 37, 50 (the
   castle), 41, 48, 53 to 57, 61 (the combos and the rooms), 59 (special walls), 62 (the castle's balance).
9. Part 23 is now Part 26: skip 23. Commit and push after every part, so that nothing is lost if the PC goes off, and write in `STUDIO.md` which part is done. A broken thing you can't fix in 20 minutes: write it down with the error and go on.

## Part 21: boring structures removed, ready to sync (added 2026-12-31)
FIXES line: "please remove all boring structures like the barrells and lamps and jump pads". What went and why: D39 in
CLAUDE.md. Do Parts 19 and 20 first; where one of their checks uses a removed structure, take another of the same tier.

**What it is made of** (6 scripts; synced above):
- Data: `Structures`, `Traps`, `Gadgets`;
- Services: `ProgressionService`, `ProfileTemplate`, `RunManager`.

**Check, then move the FIXES line to Done with the proof:** TESTING "Boring structures removed" steps 1 to 5.

## Part 22: turrets stick to the sides and tops of structures, ready to sync (added 2026-12-31)
FIXES line: "make sure u add palces to actually put the turrets, let turrets stick to sides of walls". What it is:
CLAUDE.md D4 "Turrets on wall sides and tops"; how it is built: `docs/design-review/castle/BUILD.md` part A.

**What it is made of** (10 scripts; synced above):
- Data: `GameConfig`, `TurretDesigns`; Util: `MountMath` (new), `ItemCatalog`, `ItemModels`, `PlacementRules`;
- Services: `PlacementService`, `ManningService`; Controllers: `BuildGhost`, `BuildController`.

**Check:** TESTING "Turrets on the sides and tops of structures", steps 1 to 14, desktop and phone. This is visual work: at
least two critique rounds on the brackets (small, middle and big turret on wood, stone and the Infinite fortress), final pictures
in `docs/design-review/castle/mounts/`. Then move the FIXES line to Done with the proof. If a bracket looks cheap, fix it in
`ItemModels.Bracket` (at most 8 parts) and copy it back to `src/`.

## Part 23: replaced by Part 26 (bigger rooms, 2026-12-31)

## Part 24: the new turrets' engine and the first three, ready to sync (added 2026-12-31)
FIXES lines: "replace all previous turrets with these ideas" / "let's implement thej", "make them all unique and fun and crazy", "every turret
needs a dps as well", "some should be commons and other swill be mythics", "some of the options here just isntakill any mob", "make sure
they don't get too op". What it is: BUILT "New turrets, step 1"; rules and list: `docs/design-review/castle/TURRET-BUILD.md`; how the
three should look: `docs/design-review/castle/turrets/engine-3.jpg`.

**What it is made of** (synced above):
- Shared: Data `Audio`, `GameConfig`, `Grit` (new), `TurretActRules` (new), `TurretShow` (new); two new plain **Folders** `Turrets` and `TurretModels`
  beside Data and Util, each with `RockGoat`, `SnowballRoller`, `DiscoBall`; Util `ActPath`, `Grit`, `ShowMath`, `TurretKit`, `TurretRules` (all new),
  `ItemCatalog`, `ItemModels`, `MonsterGait`, `TurretPower`;
- Server: `Main`; Services `TurretActs` (new), the new plain Folder `Acts` with the same three names, `EnemyService`, `ManningService`,
  `PlacementService`, `TurretService`;
- Controllers: new plain Folders `TurretFx` (`Stage`, `Pools`, `Held`) and `TurretShows` (the three); `TurretShowController` (new);
  `AdminController`, `EnemyAnimController`, `EnemyHealthBarController`, `EnemyRagdollController`, `IndexPanel`, `SelectController`,
  `TierVfxController`, `TurretAimController`, `TurretTagController`.

**Check:** TESTING "New turrets: engine and the first three", steps 1 to 12, desktop and phone. This is visual work: film each of the three
against a wave into `docs/design-review/castle/turrets/`, at least two critique rounds in our light, and write what you changed in `STUDIO.md`. Listen
to nothing but note which sounds play at the wrong moment; the user judges how they sound. If you change a script, copy it back into
`src/`. The FIXES lines stay open until all 54 are in.

## Part 25: sixteen more new turrets, ready to check (added 2026-12-31)
Same FIXES lines as Part 24, and "like a turret that drops logs that roll is increased damage by being higher up" (the Log Roller).
- **Group 1a:** Chicken Coop, The Fisherman, Hornet Hive, Garden Gnomes, The Frog King, The Monster Flinger. Look: `group-1a.jpg`.
- **Group 1b:** Wobbly Tube Man, Spring Glove, Giant Toaster, Giant Mousetrap (Common), Log Roller, Popcorn Pot, Banana Monkey, Giant Yo-Yo
  (Uncommon), Jack-in-the-Box, Paint Popper (Rare). Look: `group-1b.jpg`, `group-1b-2.jpg`.

The pictures and `NOTE.md` (what their builders thought of them) are in `docs/design-review/castle/turrets/`. What they are: BUILT "New turrets, group
1a" and "group 1b". They are synced above; only from ADMIN > ITEMS.

**Check:** TESTING "New turrets: group 1a" and "group 1b", desktop and phone, filmed like the first three (at least two critique rounds in our
light; several in one film is fine). Sixteen more: Part 27.

## Part 26: the cube test for the castle: small cubes, bigger rooms, furniture (added 2026-12-31, replaces Part 23)
FIXES lines: "it6 might be too cramped, that it wouldnt be able to put the ladder and door?", "also please feel free to just make bigger rooms", "make the
structures have more cubes", "and also add furniture and decorations and stuff inside, voxel", "i want theem to be made of voxels and actualyl crumble as
they are being destroyed", "and then rebuild when they regen", "even if they are just a tiny bit left, they still need to be fully destroyed before the enemy can
move on from that piece". This is only a test with an admin button: it decides how the real castle parts are drawn. What it is: BUILT "Castle rework, step 0"; how
it should look: `docs/design-review/castle/rooms-bigger.jpg` and `castle/furniture/bigger.jpg`.

**What it is made of** (synced above):
- Data `CastleParts`, `CastleFurniture`, `Admin`; Util `CastleMasonry`, `CastleParts`, `CastleFurniture`; the plain Folder `Shared.Furniture` with `Canvas` and 19 groups;
- Controllers: the plain Folder `CastleCubes` with `Pool`, `Bake`, `Draw`, `Decor`, `Movers`, `Fx`, `Meter`; `CastleCubesController`;
- Services `CastleTest`, `RunManager`.

**Then bake, in Edit mode** (whole file, command bar or MCP; both go on where they stopped):
1. `tools/castle/bake_looks.luau`, again and again until it says "all baked" (52 looks). Before that a room is drawn in up to 80 parts, so judge no lag yet.
2. `tools/castle/bake_furniture.luau` with `MOST = 100` first: write down the time, any look that failed and how much bigger the place file gets. If all 1,668 looks
   would take over an hour or add over 100 MB, stop at the 100 and say so; else set `MOST = nil` and go on until all are baked.
3. The meshes live in the place (`ReplicatedStorage.CastleLooks`, `CastleFurniture`), so ask the user to save it (File > Save).

**Check:** TESTING "Cube test", steps 1 to 12. Write in `STUDIO.md`: did baking work, did merging on the client work, and the frame, script,
physics and render numbers for baseline, whole, crumbling and with 300 monsters, for baked / merged / boxes, on desktop, phone and Low; and for the six rooms with
furniture. **If a run crashes the client or merging fails, set `Data.CastleParts.Bake.Enabled = false`, measure again and say so.** This is visual work: at least two
critique rounds in our light on the four styles and the furnished rooms, outside and inside, desktop and phone; film "one wall" and "rooms to walk in" into
`docs/design-review/castle/cubes/`. The two room lines move to Done when you walked through all six rooms and up the ladder without sticking, on desktop and phone. The
others stay open: blocking and rebuilding in a real run come with step 1.

## Part 27: twenty-one more new turrets, ready to check (added 2026-12-31)
Same FIXES lines as Part 24.
- **Group 2a:** Junk Cannon, Hot Potato, Human Cannonball (Epic), Giant Cat, Baby Volcano, Hungry Chest, Pinball Cannon, Party Cake (Legendary). Look: `group-2a.jpg`,
  `group-2a-2.jpg`, `group-2a-3.jpg`.
- **Group 2b:** Dice Thrower, Wanted Poster, Genie Lamp, Giant Bathtub, Shrink Lamp, Grave Digger (Mythic), Ghost Train, Snow Globe (Divine). Look: `group-2b.jpg`,
  `group-2b-2.jpg`.
- **Group 3b, first half:** Haunted Organ, Tornado Jar (Divine), Chess Master, Rewind Clock, Pop-Up Book (Celestial). Look: `group-3b.jpg`, `group-3b-2.jpg`,
  `group-3b-3.jpg`.

The first nineteen (Parts 24 and 25) were changed after their pictures: their backs are finished and four shows go over the wall's edge now; look: `from-the-wall.jpg`. In
Studio look at every new turret from the wall behind it too, and for faces that flicker.

They are synced above; only from ADMIN > ITEMS. **Check:** TESTING "New turrets: group 2a", "group 2b" and "group 3b", desktop and phone, filmed like the others, at least two critique
rounds in our light. Take the most care with what only Studio can show: being shot out of the Human Cannonball (camera, landing, phone, gamepad, a second player
watching), monsters made small by the Shrink Lamp, the big glass globe over a horde, the Ghost Train's frame time, the Pinball Cannon's damage numbers, and the chess board, the
clock's dial and the open book on real ground with hills. The other 14 are being written; don't build any of them in Studio.

## Part 28: five more new turrets (added 2026-12-31, after Parts 22 to 27 are done)
Same FIXES lines as Part 24. **Castle Giant, Two Doors** (Divine), **Dragon Egg, Weather Jar** (Celestial), **Copycat** (Cosmic). Look: `docs/design-review/castle/turrets/group-3a.jpg` to
`group-3a-4.jpg`. **Sync:** what changed in `src/` between `5daa2a0` and `3814d63`: `git diff --name-status 5daa2a0 3814d63 -- src`, in one go with the game stopped, then
`verify_export.py`. New: the server makes the RemoteFunction `TurretAsk`; `Controllers.TurretFx.Copies`. `NewTurrets` stays false. The same commit brings
the preparation for the switch from the old turrets to the new ones (`castle/SWITCH.md`; new ModuleScript `Shared.Util.PullCode`): with the switch off nothing you can see changes, so
just check that the lobby's rarest-pull board, the Index and a CONTINUE work as before.
**Check:** TESTING "New turrets: group 3a, first half", desktop and phone, filmed, at least two critique rounds in our light. Take the most care with what only Studio can show:
placing the second door (mouse, finger, gamepad), the four weather buttons on a phone, the painted copy beside a real turret, the giant's face on a real tower, and the dragon
circling the castle (ADMIN > TOOLS "Turrets +10 waves old" makes it grow). Write the result in `STUDIO.md` and go on to the next part, if there is one.

## Part 29: the wave gamble is a fight, and monsters start from one side (added 2026-12-31, after Part 28)
FIXES lines: "wait no that was neber the gamble. it was always, u jump ahead 5 levels, and if u lose then u go back 10." and "right now the monsters just rush in from 4 different poihnts
on the map ...", "sure we cna do that". Rules: CLAUDE.md D37 and D41. Look (drawings): `docs/design-review/wave-gamble/fight.jpg`, `docs/design-review/wave-sides/sides.jpg`.
**Sync:** `git diff --name-status 3814d63 edebd5a -- src`, in one go with the game stopped, then `verify_export.py`. New scripts: `Shared.Util.SideRules`, `Services.SpawnSides`,
`Controllers.SideMarkerController`. Old checkpoints without sides must still load.
**Check:** TESTING "Wave gamble: a fight, not a coin" and "Monsters from one side", desktop and phone, day and night, at least two critique rounds on the chip, the pin, the pillar of
light and the opening of a side. Measure frame times with a whole wave on one lane (waves 25 and 50). Waves 1 to 25 are easier than before with the old turrets; that is known, don't
change numbers for it: the new balance comes with the new turrets.

## Part 30: five more new turrets (added 2026-12-31, after Part 29)
Same FIXES lines as Part 24. **Moon Winch, Land Whale, Flying Saucer, Star Bear** (Cosmic), **Playtime** (Infinite). Look: `docs/design-review/castle/turrets/group-3b-4.jpg` to
`group-3b-6.jpg`. **Sync together with Parts 31 and 32** (see Part 32: this part alone has a bug). New besides the turrets' own files:
`Controllers.TurretFx.Crayon`. `NewTurrets` stays false.
**Check:** TESTING "New turrets: group 3b, second half", desktop and phone, day and night, filmed, at least two critique rounds. Take the most care with what only Studio can show: the
child's face and the piece of night far out against the real hills and fog in worlds 1 to 5, the crayon frame, and the frame times.

## Part 31: piloting a turret its own way, the first three (added 2026-12-31, after Part 30)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it...". Snowball Roller, Giant Toaster and Wobbly Tube Man are played instead of aimed. Contract:
`docs/design-review/piloting/PLAN.md`; look: the films beside it. **Sync together with Parts 30 and 32** (see Part 32).
New: `Shared.Data.Piloting`, `Shared.Util.PilotMath`, `Services.PilotService`, `Controllers.PilotKit`, `Controllers.PilotHud`, the Folder `Controllers.TurretPilots`. The two remotes
are made by the server.
**Check:** TESTING "Piloting a turret its own way", desktop, phone and gamepad, filmed, at least two critique rounds. Take the most care with how it feels: a press must be answered in
the same frame and the ball must not jitter. Manning the turrets without a way of their own must be exactly as before.

## Part 32: the last four Infinites, and a bug fix that belongs to Part 30 (added 2026-12-31)
Same FIXES lines as Part 24. **The Cursor, Pocket Black Hole, Instant Replay, Boss on a Leash.** Look: `docs/design-review/castle/turrets/group-3a-5.jpg` to `-7.jpg`.
**Sync Parts 30, 31 and 32 in one go:** `git diff --name-status edebd5a b7c72df -- src` with the game stopped, then `verify_export.py`. Part 30 alone has a bug that stops every
turret's show while a Dragon Egg, Giant Cat or Snow Globe is out of view; it is fixed here. New: `Services.BossPets`, `Services.TurretFilm`, `Controllers.TurretFx.Lens`, `Pets` and
`Replay`; `Main.server` starts BossPets after TurretActs; `ProfileTemplate` has `Stats.LastBoss`. `NewTurrets` stays false.
**Check:** TESTING "New turrets: group 3a, second half", desktop and phone, day and night, filmed, at least two critique rounds.

## Part 33: castle step 1, the rules (added 2026-12-31, after Part 32)
FIXES lines "i want theem to be made of voxels...", "and then rebuild when they regen", "even if they are just a tiny bit left...", "freedom...", "how they latch on to eachother...".
Rules: `docs/design-review/castle/BUILD.md` Part F; picture `castle/step1.jpg`. **Sync:** `git diff --name-status b7c72df 1094f99 -- src`, in one go with the game stopped, then
`verify_export.py`. New: eight `Shared.Util.Castle*` modules, `Services.CastleService`, `Services.CastleHunt`. **`GameConfig.Castle.On` stays false** in what is saved: turn it on only
for the test, and off again after it.
**Check:** TESTING "Castle step 1: the rules", first step 1 (nothing may have changed with the switch off). It shows plain boxes on purpose: no critique of the look here, but of walking
through it, the camera inside, and the frame times. Write the frame times into `STUDIO.md`.

## Part 34: piloting, the next ways (added 2026-12-31, after Part 33)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it. its unique per turret...". **The Fisherman, Jack-in-the-Box, Hornet Hive, The Frog King.** Look:
`docs/design-review/piloting/*.jpg`, what each does in `NOTE.md` "The Rares". **Sync:** `git diff --name-status 1094f99 81868df -- src` with the game stopped, then `verify_export.py`.
`NewTurrets` stays false (turrets come from ADMIN > ITEMS).
**Check:** TESTING "Piloting: the first four Rares", desktop, phone and gamepad, filmed, at least two critique rounds.

## Part 35: castle step 2, the build screen (added 2026-12-31, after Part 34)
FIXES lines "i want it to feel like a gaem where u can actualyl build a sick looking castle...", "freedom...", "how they latch on to eachother...". Plan, pictures and critique:
`docs/design-review/castle/build-screen/`. **Sync Parts 33, 34 and 35 in one go:** `git diff --name-status b7c72df 35e6b5d -- src` with the game stopped, then `verify_export.py`.
**`GameConfig.Castle.On` stays false** in what is saved.
**Check:** TESTING "Castle step 2: the build screen" with the switch on, desktop, phone and gamepad, real screenshots into `castle/build-screen/`, at least two critique rounds (the pictures there were
drawn by a browser). The castle itself is still plain boxes. Then the switch back to false, and STRUCTURES and B open what they do today. Step 20 matters most: the bag panels' pictures and numbers and parts of
normal placing were moved to other modules, and those run with the switch off.

## Part 36: many turret shows at once (added 2026-12-31, after Part 35)
FIXES line "is the game only laggy because its in studio? my mouse is so lagging" (and the user, to the PC: "also the game is so laggy. can u make it run more
optimally"). All shows on a client share one budget, nothing is moved that can't be seen, the biggest shows take turns. How:
`docs/design-review/castle/turrets/NOTE.md` "Many shows at once". **Sync:** `git diff --name-status 35e6b5d 2ad27c0 -- src` with the game stopped, then `verify_export.py`. New: `Services.ActTurns`,
`TurretFx.Eye`, `TurretFx.Director`. `NewTurrets` stays false.
**Check:** TESTING "Many turret shows at once". This part is about numbers: before / after frame times into `STUDIO.md`, desktop and phone.

## Part 37: castle step 2, saved castles and friends' ghosts (added 2026-12-31, after Part 36)
FIXES line "but what i also want to give the players is freedom...". **Sync Parts 33 to 42 in one go:** `git diff --name-status b7c72df 1d01419 -- src` with the game stopped, then `verify_export.py`
(this replaces the ranges in those parts). New here: `Shared.Util.CastleHand`, `Controllers.CastleHands`, `Controllers.CastlePicture`. **`GameConfig.Castle.On` stays false** in what is saved.
**Check:** TESTING "Castle step 2: the build screen" steps 17 to 19, desktop and phone, pictures `castle/build-screen/saved-desktop.jpg`, `saved-phone.jpg`, `friends.jpg`.

## Part 38: piloting, the other Commons and Uncommons (added 2026-12-31, after Part 37)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it. its unique per turret...". Rock Goat, Spring Glove, Giant Mousetrap, Log Roller, Popcorn Pot, Banana Monkey, Giant Yo-Yo, Chicken
Coop; also the gauge now tells the truth about damage. **Sync:** with Parts 33 to 37 (see there); eight new files in `Controllers.TurretPilots`. `NewTurrets` stays false.
**Check:** TESTING "Piloting: the other Commons and Uncommons", desktop, phone and gamepad, filmed, at least two critique rounds. These are the ones every new player gets in the first hour: take the most care here.

## Part 39: castle step 3, all shapes in cubes (added 2026-12-31, after Part 38)
FIXES lines "i want theem to be made of voxels and actualyl crumble as they are being destroyed", "and then rebuild when they regen", "i want it to feel like a gaem where u can actualyl build a sick looking castle...".
**Sync:** with Parts 33 to 38 (see Part 37). The 20 or so files of this part belong together (`CastleService` needs `CastleSeams`). Then run `tools/castle/bake_looks.luau` until it says "all baked" and save the place.
What is saved keeps `Castle.On = false`; `Castle.Plain` is false with Part 47.
(Part 44's castle files first.) **Check:** TESTING "Castle step 3: all shapes in cubes", real screenshots into `castle/looks/`, desktop and phone, day and night, at least two critique rounds; numbers into `STUDIO.md`.

## Part 40: piloting the Giant Cat, the Baby Volcano and the Hungry Chest (added 2026-12-31, after Part 39)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it...".
**Sync:** with Parts 33 to 39 (see Part 37).
**Check:** TESTING "Piloting the cat, the volcano and the chest", desktop and phone, real screenshots into `docs/design-review/piloting/`, at least two critique rounds.

## Part 41: turrets that work together, step 1 (added 2026-12-31, after Part 40)
FIXES line "the structures don't work togther  and neither do the turrets...". **Sync:** with Parts 33 to 40 (see Part 37). What is saved keeps `GameConfig.Combos = false`.
**Check:** TESTING "Turrets that work together", desktop and phone, real screenshots into `castle/combos/`, at least two critique rounds; the cost of coats on 300 monsters into `STUDIO.md` first.

## Part 42: piloting the last seven Rares (added 2026-12-31, after Part 41)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it...". **Sync:** with Parts 33 to 41 (see Part 37). What is saved keeps `GameConfig.NewTurrets = false`.
**Check:** TESTING "Piloting: the last seven Rares", desktop and phone; the Human Cannonball first and carefully, it moves a real character. Screenshots into `docs/design-review/piloting/`, at least two critique rounds.

## Part 43: the switch, the 54 new turrets replace the 88 old ones (added 2026-12-31, after Part 42)
FIXES lines "replace all previous turrets with these ideas", "every turret needs a dps as well", "keep in mind some should be commons and other swill be mythics right...", "make waves 1-25 harder now".
**Before you sync:** save the place, and make the old save of TESTING's step 1 (a checkpoint with old turrets standing). Only start this part when Parts 24 to 42 have no open error: from here on what is
saved has `GameConfig.NewTurrets = true`.
**Sync** with the game stopped, then `verify_export.py`: `git diff --name-status 1d01419 6e260bd -- src` (four data files: GameConfig, TurretActRules, Worlds, Dice). Don't change a number by hand; they come from the
balance model (`castle/SWITCH.md` part B).
**Check:** TESTING "The switch from the old turrets to the new ones", all steps, desktop and phone; the play logs of the two fresh runs into `tools/balance/measured/`; a picture of the bag, the Index and the
hotbar with only new turrets into `castle/turrets/`, at least two critique rounds. Into `STUDIO.md`: the wave each fresh run ended on, and anything that errors.

## Part 44: furnished towers and gates, and a better rebuild (added 2026-12-31, after Part 43)
FIXES lines "and also add furniture and decorations and stuff inside, voxel", "and then rebuild when they regen". **Sync these castle files before you check Part 39** (it fixes two faults in how a broken
castle comes back): `git diff --name-status 5617466 5dd800b -- src` with the game stopped, then `verify_export.py`. Then `tools/castle/bake_looks.luau` until "all baked" and `tools/castle/bake_furniture.luau`,
and save the place (if you do Part 47 in the same go, bake once, after it). What is saved keeps `Castle.On = false`.
**Check:** TESTING "Castle: furnished towers and gates, and the rebuild", desktop and phone, day and night, real screenshots into `castle/furniture/`, at least two critique rounds; the merge time into `STUDIO.md`.

## Part 45: seven new turrets lose their blind spots (added 2026-12-31, after Part 44)
FIXES line "make them all unique and fun and crazy". **Sync:** with Part 43 or right after it, `git diff --name-status 5dd800b 6aa32cf -- src` (ActAim, seven acts, two data files). No new scripts.
**Check:** TESTING "The switch from the old turrets to the new ones" step 7. The Spring Glove first: it is one of the first turrets a new player gets.

## Part 46: piloting the Pinball Cannon, the Party Cake and the Dice Thrower (added 2026-12-31, after Part 45)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it". **Sync:** after Parts 42 and 43, `git diff --name-status b74544e 8e7e432 -- src`. New scripts: `Shared/Util/` PinTable, HatLine, DieRoll;
`Controllers/TurretFx/` PinLane, PartyHats, BigDie; `Controllers/TurretPilots/` PinballCannon, PartyCake, DiceThrower. The Hungry Chest changes too.
**Check:** TESTING "Piloting the pinball, the cake and the dice", real screenshots into `docs/design-review/piloting/`, desktop and phone, day and night, at least two critique rounds.

## Part 47: the cube looks are finished (added 2026-12-31, after Part 46)
FIXES lines "i want theem to be made of voxels and actualyl crumble as they are being destroyed", "i want it to feel like a gaem where u can actualyl build a sick looking castle...". **Sync:** with Part 44, right after it:
`git diff --name-status b8b4e73 1a86441 -- src` (six files). Then `tools/castle/bake_looks.luau` until it says "all baked" (614 looks) and save the place. What is saved keeps `Castle.On = false`.
**Check:** TESTING "Castle step 3: all shapes in cubes" together with Part 39.

## Part 48: the castle's first four special rooms (added 2027-01-01, after Part 47)
FIXES line "the structures don't work togther  and neither do the turrets...". **Sync:** after Parts 41, 43, 44 and 47, `git diff --name-status 1a86441 c9bbb43 -- src`. New: `Shared/Data/CastleRooms`, `Shared/Util/` CastleStyle, RoomRules,
RoomModels; `Services/CastleRooms`; `Controllers/` CastleLinks, CastleRoomsController and the folder `CastleRoomFx`. What is saved keeps `Castle.On = false` and `GameConfig.Combos = false`.
**Check:** TESTING "The castle's special rooms", desktop and phone, day and night, real screenshots into `castle/combos/`, at least two critique rounds; frame times into `STUDIO.md`.

## Part 49: piloting nine Mythics and Divines (added 2027-01-01, after Part 48)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it". **Sync:** after Part 46, `git diff --name-status 3a66e35 5550b1b -- src`. New scripts: `Controllers/TurretPilots/` WantedPoster, GenieLamp, GiantBathtub, ShrinkLamp, GhostTrain,
GraveDigger, CastleGiant, SnowGlobe, TwoDoors. The camera of all the older ways changes too.
**Check:** TESTING "Piloting nine Mythics and Divines", real screenshots into `docs/design-review/piloting/`, desktop and phone, day and night, at least two critique rounds.

## Part 50: the castle's LOOK button (added 2027-01-01, after Part 49)
FIXES lines "but what i also want to give the players is freedom. where they can build their unique looking castles as well", "i want it to feel like a gaem where u can actualyl build a sick looking castle...". **Sync:** after Parts 37, 47 and 48,
`git diff --name-status 5550b1b 67c5f50 -- src`. New: `Shared/Data/CastleTrims`, `Shared/Util/` CastleTrim, CastleLook; `Controllers/CastleLookUI`. Then `tools/castle/bake_looks.luau` until "all baked" (625 looks) and save the place. What is
saved keeps `Castle.On = false`.
**Check:** TESTING "The castle's LOOK button", real screenshots into `docs/design-review/castle/look-button/`, desktop and phone, day and night, at least two critique rounds.

## Part 51: piloting the Haunted Organ, the Tornado Jar and the Dragon Egg (added 2027-01-01, after Part 50)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it". **Sync:** after Part 49, `git diff --name-status 58dc26f 6bb7564 -- src`. New: `Controllers/TurretPilots/` HauntedOrgan, TornadoJar, DragonEgg. `ManningController` changes: a show can take the pilot's body along.
**Check:** TESTING "Piloting the organ, the tornado and the dragon", real screenshots into `docs/design-review/piloting/`, desktop and phone, day and night, at least two critique rounds.

## Part 52: new players start on the Wooden die (added 2027-01-01, after Part 51; check it together with Part 43)
FIXES line "i thinik u just gotta decrease their starting luck buddy". It replaces the Iron start of Part 18. **Sync:** `git diff --name-status f987356~1 f987356 -- src` (10 files) and, with them, `GameConfig` and `Util/CastleState` as they
are at `d12d30c` (castle toughness, no effect while `Castle.On` is false).
**Check:** TESTING "Starting dice (Wooden)" and the health numbers in "Harder Grasslands waves 1-25" and "Grasslands climb"; screenshots of the Dice tab, the admin die card and the Rebirth tab, desktop and phone. The two fresh runs of Part 43:
one that buys between waves and one that doesn't; the last wave of each into `STUDIO.md`. Don't change a balance number from it.

## Part 53: the other four special rooms, pictures on the cards, the best pair (added 2027-01-01, after Part 52)
FIXES line "the structures don't work togther  and neither do the turrets...". **Sync:** after Part 48, `git diff --name-status 3511bd5 ce7101b -- src`. New: `Controllers/ComboSigns`. The bag, the turret card and Run Stats change too, so
look at them once with both switches off: they must look as before. What is saved keeps `Castle.On = false` and `GameConfig.Combos = false`.
**Check:** TESTING "The castle's special rooms" steps 7 to 10, desktop and phone, day and night, real screenshots into `castle/combos/`, at least two critique rounds; frame times into `STUDIO.md`.

## Part 54: the first four rooms known from afar, loose cubes merged again (added 2027-01-01, after Part 53)
FIXES line "i want it to feel like a gaem where u can actualyl build a sick looking castle...". **Sync:** after Part 53, `git diff --name-status ce7101b f2b6723 -- src` (6 scripts, no new bake).
**Check:** TESTING "The castle's special rooms" step 11, real screenshots into `castle/room-looks/`, desktop and phone, day and night, at least two critique rounds.

## Part 55: a first run with the castle, seven faults fixed (added 2027-01-01, after Part 54)
FIXES lines "the structures don't work togther...", "i want it to feel like a gaem where u can actualyl build a sick looking castle...", "...freedom". **Sync:** after Part 54, `git diff --name-status f2b6723 38b32a4 -- src` (15 scripts,
`ReplicatedFirst.LoadingScreen` and `UIKit` among them).
**Check:** TESTING "The castle's special rooms" steps 12 to 16, both switches on for the test only; then once with both off: the loading screen, the bag, the turret card and RECALL ALL as before.

## Part 56: Storm Spire, Observatory, Ice House and Tar Kettle known from afar (added 2027-01-01, after Part 55)
FIXES lines as Part 54. **Sync:** after Part 55, `git diff --name-status 38b32a4 4fd71fd -- src` (`RoomModels`, `CastleRoomsController`; no new bake).
**Check:** TESTING "The castle's special rooms" step 11 with all eight rooms, real screenshots into `castle/room-looks/`, desktop and phone, day and night; the frame time with all eight moving.

## Part 57: two small fixes (added 2027-01-01, after Part 56)
FIXES line "the structures don't work togther...". **Sync:** after Part 56, `git diff --name-status 4fd71fd 28f1db2 -- src` (6 scripts).
- With `Combos = false` the turret card and Run Stats build exactly what they built before (the "with" row and BEST PAIR only exist with Combos).
- The Observatory writes `Gaze` / `GazeAt` on its room, no longer `Look` (the outfit the room wears), so it keeps its flag colour and battlements in a fight.
**Check:** both switches off: the turret card and Run Stats as before. Both on for the test: an Observatory in a fight with a blast turret beside it keeps its looks.

## Part 58: piloting the Rewind Clock, the Weather Jar and the Pop-Up Book (added 2027-01-01, after Part 51)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it". **Sync:** `git diff --name-status 18afc9a 0d3bdc8 -- src` (16 scripts). New: `Controllers/TurretPilots/` RewindClock, WeatherJar, PopUpBook and `Controllers/TurretFx/PopUpLetters`.
`PilotService` changes for every piloted turret: the button can't stay held.
**Check:** TESTING "Piloting the clock, the weather and the book", real screenshots into `docs/design-review/piloting/`, desktop and phone, day and night, at least two critique rounds.

## Part 59: walls of bone, lava and clockwork (added 2027-01-01, after Part 50)
FIXES lines "but what i also want to give the players is freedom...", "i want it to feel like a gaem where u can actualyl build a sick looking castle...". **Sync:** `git diff --name-status f4d925a b502e60 -- src` (12 scripts, no new bake).
**Check:** TESTING "Walls of bone, lava and clockwork"; the numbers of step 2 decide whether these looks get baked. Real screenshots into `castle/stonework/`, desktop and phone, day and night.

## Part 60: piloting the Moon Winch, the Chess Master, Playtime, Instant Replay and the Boss on a Leash (added 2027-01-01, after Part 58)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it". **Sync:** `git diff --name-status cceabe8 b56ce15 -- src` (29 scripts). New: five in `Controllers/TurretPilots/` and `Shared/Util/ChessBoard`. `PilotKit` changes the camera of every way.
**Check:** TESTING "Piloting the moon, the chess set, the toys, the camera and the boss", real screenshots into `docs/design-review/piloting/`, desktop and phone, day and night, at least two critique rounds.

## Part 61: what comes out of a Forge leaves fire on the ground (added 2027-01-01, after Part 57)
FIXES line "the structures don't work togther  and neither do the turrets". **Sync:** `git diff --name-status 264f00d bc315c8 -- src` (4 scripts: `Data.Combos`, `Services.Combos`, `TurretFx.Pools`, `TurretFx.SetOffs`).
**Check:** with both switches on for the test only: TESTING "The castle's special rooms" step 17, real screenshots into `docs/design-review/castle/combos/`, desktop and phone, day and night, at least two critique rounds.

## Part 62: the castle's balance (added 2027-01-01, after Part 61)
FIXES lines "i want it to feel like a gaem where u can actualyl build a sick looking castle" and "please bal;ance accordingly". **Sync:** `git diff --name-status 6483f16 3e09e6a -- src`: `Data.CastleNumbers` (new), `Data.Dice`, `Data.Worlds`, `Data.GameConfig`.
**Check:** TESTING "The castle's balance", with the switch on for the test only. Step 2 (waves lost to the clock) matters most: the castle stays off until waves 5 to 10 are fair for a new player.

## Part 63: the first special wave comes at wave 15 (added 2027-01-01, after Part 62)
FIXES line "i thinik u just gotta decrease their starting luck buddy". **Sync:** `git diff --name-status 9ceb7f6 0794fbd -- src` (7 scripts; the others: the Tornado Jar loses a coat of its own, with Combos on only; `Placement.Sight.Alert`, off).
**Check:** with Part 52's two fresh runs: wave 5 is a normal wave (no second line on its banner, no tag on the wave card), wave 15 is a SWARM. Write down the wave each run ended at.

## Part 64: piloting the Land Whale, the Copycat and the Flying Saucer (added 2027-01-01, after Part 60)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it". **Sync:** `git diff --name-status ae2090f 284c024 -- src` (29 scripts). New: three in `Controllers/TurretPilots/`, `Shared/Util/WhaleDive`, `Motif`, `SaucerFlight`, `TurretFx/WhaleSea`, `SaucerRide`. `PilotKit`, `PilotHud` and `PilotService` change for every way.
**Check:** TESTING "Piloting the whale, the copycat and the saucer", real screenshots into `docs/design-review/piloting/`, desktop and phone, day and night, at least two critique rounds.

## Part 65: piloting the Star Bear, The Cursor and the Pocket Black Hole (added 2027-01-01, after Part 64)
FIXES line "for 2 u give them the ability to pilot a turret that buffs it": with these all 54 have their own way. **Sync:** `git diff --name-status 2fa8599 5bd3d20 -- src` (21 scripts). New: three in `Controllers/TurretPilots/`, `Shared/Util/StarTurn`, `CursorBox`, `StarOrbit`. The Snow Globe lifts only the nearest third, and the Banana Monkey sends only one in 0.3 s flying (they held too many).
**Check:** TESTING "Piloting the bear, the cursor and the black hole", real screenshots into `docs/design-review/piloting/`, desktop and phone, day and night, at least two critique rounds.

The rest of the castle is being written in the cloud session.
Build nothing else of them in Studio until a part here lists it.

## Last: tell the user
In plain words:
- how many old asks Part 1 found, and which;
- whether the lag is Studio or the game, what you cut, and what they can change on their side;
- the four bot runs' waves;
- what Part 8 fixed;
- for Parts 9 to 13: which lines moved to Done, and anything you changed after looking at the screenshots;
- for Part 13: the flash counts, and ask whether "the animation in general looks super cheap" meant the whole roll
  reveal (the cutscenes, the bloom pop, the badges) and not only the splash on the button.
- for Part 14: the one-turret times (Divine and Celestial clear or not, and how the Mythic and Legendary did) and the
  bot's last wave.
- for Part 15: the gold sound measurements and which candidate is the default now (and ask the user to try the TOOLS
  "Gold sound" card), and the list of toasts and banners the Output says were held back in the test run.
- for Part 16: whether each act, boss, power, twist and elite showed up as TESTING says, what you changed after the
  screenshot critiques, the six one-turret results against the model, and the frame cost at 300 monsters; and ask the
  user to listen to the new monster sounds and pick among the candidates in the NOTE.
- for Part 17: the MONSTERS tab and the new hotbar slot after your critique rounds (what you changed), the caps you
  saw at waves 24, 26, 51 and 76 and after a CONTINUE, the one-turret times on the new numbers, and the bot's last wave
  at x1, x0.5 and x2; and remind the user that the HEALTH slider at x5 is how to try "turrets 5x weaker", and that
  when they like a strength they can tell you to apply and save it.
- for Part 18: the Dice tab and the changed texts after your critique rounds (what you changed), the "start dice"
  Output line, and the bot's last waves (AUTO WAVE on, START by hand, and the HEALTH slider at x0.5 and x2) with the
  night shares of the waves they ended on.
- for Part 19: the quirk pills, the "best are placed" card, RECALL ALL, the damage-dealt card and the wave clock after
  your critique rounds (what you changed), whether any turret was lost in the recall and fall tests, the glow's cost at
  300 monsters (and whether you switched to PerMonster), and the structure health at 0 s and 60 s.
- for Part 20: what the three sky turrets were (their paths, and where they came from if you can tell), that they are
  deleted and the place saved, any "floating check" warnings you saw, and the rest of Part 20 as it lands.
- for Part 21: that the 19 structures are gone, and what the old-save check printed.
- for Part 22: pictures of turrets hanging on a wall, a room and a tower, and what you changed after your critique rounds.
- for Part 23: a clip of the wall and tower crumbling and coming back, whether merging worked, and the frame cost of 60 parts
  on desktop and phone.
- for Part 43: that the new turrets are in and the old ones gone, on which wave the two fresh runs ended, and what the old checkpoint came back with.
- for 20b: how the gamble chip looked after your critique rounds and what you changed, and the two "[WaveGamble]"
  Output lines.
- for 20c: how the shaded ring looked after your critique rounds and what you changed, where the Archer started firing
  against its shadow (step 3), TurretService's profiler time with sight on and off, and any "MaxTests" warning. Remind
  the user of the calls they can change: Mortars lob and Cannons don't, a room snapped beside a turret's own room blocks
  it (`Sight.Joined`), war bells don't block.
- for 20d: the controller's profiler times, old and new, in the three setups (and anything you changed to meet them),
  and whether any monster still glides in the clips.
