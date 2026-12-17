# Batch 2026-12-16: brief for the PC session

Built in the cloud session; nothing here has been seen in Studio yet. After the sync below, work through the parts
in order. For each: playtest, fix any Output errors, take the screenshots, then update `docs/FIXES.md` (move a line to
Done only with the proof), `docs/TESTING.md` is already updated, back up Studio to `src/`, run
`python tools/verify_export.py`, commit and push.

**Order (updated 2026-12-16 evening):** sync everything first, then check part by part.
1. Do sections 1 and 2 of `docs/design-review/balance/BRIEF.md`: back up Studio to `src/` and commit, pull, then put
   every script `python tools/verify_export.py` lists into Studio at once, with the new modules and the `Main` ORDER
   line (`"StructureEffectService"` after `"TurretService"`, `"BarracksService"` after it, `"ManningService"` after
   `"CombatService"`; or paste the merged `Main.server.lua` whole). The parts
   below build on each other (`RunManager`, `TurretService`, `PlacementService`, `ItemModels` and `WaveMath` carry
   several of them), so a part copied on its own can leave Studio half-way, with errors from functions another part
   adds.
2. Then go through the parts in order for their non-script steps (DEBUG buttons, attributes), checks and screenshots.
   Part L is the balance brief's checks.
3. The Creator Store kits come last.

**Studio edits that never reached `src/`:** the backup in step 1 commits them before the pull, so git merges them
with these changes (resolve any conflict keeping both). If you skipped the backup, compare each Studio script with
`src/` at the commit before a part's change (`git show <commit>~1:<path>`): if they match, paste the new `src/` file;
if not, apply only that part's diff (`git show <commit> -- <path>`) by hand.

## Part A: items land silently (commit d27638e)
FIXES line: "the sound needs to be removed when u roll a regular item. the ticking should still be there, but the
ding needs to be removed. keep it for the luck rolls though" (and the older 2026-12-15 line it corrects).
- Files: `ReplicatedStorage.Shared.Data.Audio` (`Audio.Landing.Sound = false`),
  `StarterPlayerScripts.Controllers.AudioController` (`ItemLandingSound()`),
  `StarterPlayerScripts.Controllers.RevealController` (asks it before the ding, the tier sounds, the twin, the poof).
- Check: docs/TESTING.md "Items land silently, Luck badges KACHING". Log every sound for 30 rolls (wrap
  `AudioController.Play` / `PlayTier` / `PlayReveal` to print the name and `os.clock()`): between ticks only badge
  sounds and cutscenes. Then the user confirms by ear: close both sound lines only after they do.

## Part B: rolls show base odds (commit 400a226)
FIXES line: "never put the luck adjusted rate when ur rolling. always puit what it would be when u have 0 luck".
- Files: `RevealController` (fillItem, ticker), `PullCutscene` (OddsStamp), `NotifyController` (BigPull message),
  `ServerScriptService.Services.RollService` (announce sends `Chance`).
- Check: docs/TESTING.md "Rolls show base odds, never Luck-adjusted". Screenshot an item in the slot with a big Luck
  next to its Index tile (Luck toggle off): same "1 in N".

## Part C: roll slot stays centred (commit 7475d8b)
FIXES line: "in certain scenarios, the rolled it apepars top left of the centre and is cut off by the top of the
screen".
- File: `RevealController` (content anchored on its centre, `popTo`, `applyHome` cancels running moves).
- Check: docs/TESTING.md "Roll slot stays centred", every step at desktop size and on the iPhone emulator, screenshots
  to `docs/design-review/roll-slot/` with a short NOTE.md. If any step still shows the result off-centre or cut off,
  find out why (print `anchor.AbsolutePosition`, `content.AbsolutePosition`, `popScale.Scale`, `zoomed`, `groupN`
  when it happens) and fix it before closing the line.

## Part D: hit flash and stop (merge of commit 8a09738)
FIXES line: "enemies whjen hit should flash white and stop for 0.2 seconds".
- Everything (new scripts, changed scripts, 3 new DEBUG buttons, checks 1-7 with the expected numbers) is in
  `docs/design-review/hit-react/BRIEF.md`. Follow it; save the logs, screenshots and `STUDIO.md` in that folder.
- Note: `EnemyService` is also changed by later parts of this batch. Put this part in first, then each later part's
  `EnemyService` diff on top.

## Part E: potion drops and the buff tray (merge of commit 3764bcd)
FIXES lines: "allow for a 0.1% chance for mobs to drop like a quick 60 second luck potion, or a 60 second roll speed
potion that auto applies" and "it should flash in the user's face that that's being applied".
- Everything (4 new scripts, the changed scripts edit by edit, 3 new DEBUG buttons, the checks) is in
  `docs/design-review/potion-drops/BRIEF.md`. Main's ORDER already has `"RunBuffService"` after `"CoinDropService"` in
  `src/` (copy Main too). `HUDController`'s bottom-right tray changed: check the tray at desktop and phone size with
  both drop buffs, a bought potion and the Luck chain badge showing at once.

## Part F: rolling only during waves, First Round Buff, Nonstop Rolling (merge of commit 9711767)
FIXES lines: "also it should only roll when a wave is ongoing. except for the first round", "for the first round you
can roll up to 20 times without starting the round - called the first round buff", "and it ticks down on ur screen
from 20 down to zero, put it somewhere not important, like to the left of the claim button", and "add a purchasable,
this should be the most important purchasable that costs 1000 robux, and the upgrade is taht it continues rolling
even between rounds".
- Everything (new scripts, changed scripts, 3 new DEBUG buttons `Btn_Nonstop pass`, `Btn_Roll log`, `Btn_Buff 3`,
  checks 3a-3g with the review rounds) is in `docs/design-review/roll-gating/BRIEF.md`.
- `RunManager` and `DebugController` also carry Parts D and E: copy the merged `src/` files, or apply each part's
  diff in order.
- Tell the user the choices in that brief's section 7 (Double Roll ribbon now "VIP", the buff again on a checkpoint
  continue, Jackpots wait in breaks, the pass works in co-op, the counter under the Claim row on phones).

## Part G: Run Shop removed, Run Stats in its place (merge of commit 03182ec)
FIXES lines: "the run shop is ridiculously broken. that needs to be removed asap" and "replace runshjop with current
stats, like how much ur luck is currently at, how much uve made. ur strongest turret so far in terms of amage done, how
many mobs u killed. stuff like that".
- Everything (deleted and new scripts, changed scripts, the new DEBUG button `Btn_Run stats`, checks 1-13 with the
  review rounds) is in `docs/design-review/run-stats/BRIEF.md`.
- Delete in Studio: `ReplicatedStorage.Remotes.RunUpgradeRequest`, `Shared.Data.RunUpgrades`,
  `Services.RunUpgradeService` and `Controllers.RunShopPanel`. `Main`'s ORDER in `src/` already lists
  `RunStatsService` where `RunUpgradeService` was: copy it.
- If the co-op hut models in `ServerStorage.CoopShops` carry a "BASE SHOP" sign, change its text to ROLL STATION.
- `RunManager`, `DebugController`, `RollService`, `TurretService` and others also carry Parts D-F: copy the merged
  `src/` files, or apply each part's diff in order.
- **Warn the user:** the Run Shop was a big part of a player's power. Without it the balance model's player never
  clears Desert, so Desert and later worlds need a re-tune (coming from the cloud session). Grasslands is unchanged.

## Part H: fortress stacking (merge of commit 4e308bf)
FIXES line: "i cant place large fortresses ontop of eacother. but i should be able to".
- Everything (the new `Util.FortressDeck` module, 13 changed scripts, 2 new DEBUG buttons `Btn_Stack kit` and
  `Btn_Stack report`, checks 1-8 with screenshot names) is in `docs/design-review/fortress-stacking/BRIEF.md`.
- `RunManager`, `DebugController`, `AudioController`, `PlacementService` and `GameConfig` also carry earlier parts:
  copy the merged `src/` files, or apply each part's diff in order.
- Field Repair is gone (Part G), so that brief's worry about a repaired room under a fallen piece no longer applies.

## Part I: upgrades screen and the Magnet branch (merge of commits 3520d9a, e9fe25a)
FIXES lines: "add upgrade for magnet - which is the pick up area for coins", "i should be able to drag the upgrade
screen to move it", "also the upgrade screen is wonky and doesnt always work when i double click" and "and also its
not aligned".
- Everything (changed scripts, 6 new DEBUG buttons `Btn_+1M coins`, `Btn_Reset upgrades`, `Btn_Magnet 0`,
  `Btn_Magnet 3`, `Btn_Magnet 6`, `Btn_Gold ring`, checks 3a-3d with the screenshot list and two review rounds) is in
  `docs/design-review/upgrades-screen/BRIEF.md`.
- `UpgradesPanel` is rewritten: paste the whole file. `RunManager`, `DebugController` and `CoinDropService` also
  carry earlier parts: copy the merged `src/` files, or apply each part's diff in order.
- Tell the user which way the pointer check (3b) came out: it says whether `UIKit` tooltips or `CoinFlyController`
  measure positions the wrong way (a small fix for later).

## Part J: lanterns out, spiked rings in (merge of commit c82aa72)
FIXES lines: "remove the fucking lanterns. genuinely wtf" and "u can add some structures that might damage them
though, like a large spiked ring".
- Everything (the 24 changed scripts, 2 new modules, the checks with the old-save template edit, the screenshot list
  and two review rounds) is in `docs/design-review/spike-rings/BRIEF.md`.
- New ModuleScripts: `ServerScriptService.Services.StructureEffectService` and
  `StarterPlayer.StarterPlayerScripts.Controllers.StructureFxController`. The merged `src/.../Main.server.lua` already
  has `"StructureEffectService"` right after `"TurretService"` in `ORDER`: copy that line too.
- `ItemModels` and `TurretService` were changed by earlier parts as well (fortress stacking, Run Shop removal): copy
  the merged `src/` files, don't apply this part's diff on its own.
- Check the spike tips from the side and above (each is 4 CornerWedges); if one looks split or hollow, the `QUAD`
  table in `ItemModels` (spiked rings section) is the thing to fix.
- Tell the user: rings deal 0.35 x a same-odds turret's DPS to each monster touching them (about 6 at once for a
  Common), a player inside a ring is safe until it breaks, and Snow and Volcano each got an extra ring as a world
  exclusive. Each of these is one number or one line in `GameConfig.Spikes` / `Data.Structures` if they want it
  different.

## Part K: small follow-ups (after Part J)
- `ProgressionService` and `UpgradesPanel`: an upgrade buy now carries the level it means to buy. The server refuses a
  level already owned ("Already bought", nothing spent) or one ahead of the save ("Try again"). Copy both merged files.
  Check: Part I's double-click test still gives 10 buys with `-> ok`, and the Coins drop exactly by the 10 prices.
- `RollService`: one comment reworded (no behaviour change).

## Part L: balance re-tuned for today's changes (commit 69f66f6)
FIXES lines: the balance system ("i need a system thats genuinely smart to balance ...") and "alongside of course,
additional turets and structures as they start doing better and better".
- The Run Shop removal, rolls only during waves, potion drops and the hit stop changed the game the model plays, so it
  was tuned again: `Data.Dice` (cheaper dice in groups 2, 4 and 5), `Data.Worlds` (monster strength from Desert on)
  and `Data.GameConfig` (`Combat.StructureDamageMult` 0.048). Copy the three merged `src/` files.
- `docs/design-review/balance/BRIEF.md` has every number for them. If you already did that brief before this commit,
  redo its checks 3b, 3c, 3d and 3g with the new tables (the first run now ends around wave 79, the rebirth-1 run in
  Desert around wave 86, and the rebirth-3 run clears Volcano). If you haven't, do the whole brief now.

## Part M: turret manning (merge of commit 905dc4c)
FIXES lines: "u should be able to press e on a turret to man that turret. and press e to dismount", "when manning -ur
automatically and only in first person, u shoot 1.5x faster and do 1.5x more damage" and "make sure taht's written as
a buffer somewhere on the screen that makes sense".
- Everything (5 new modules, 7 changed scripts, the 2 DEBUG buttons, 15 checks with screenshot names, two review
  rounds) is in `docs/design-review/turret-manning/BRIEF.md`.
- The merged `src/.../Main.server.lua` already has `"ManningService"` right after `"CombatService"` in `ORDER`: copy
  that line too.
- `TurretService` was changed by earlier parts too (Run Shop removal, lanterns out): copy the merged `src/` file, don't
  apply this part's diff on its own. Same for `RunManager` and `DebugController`.
- Things the builder couldn't confirm without Studio (its BRIEF, "Not done, or not sure"): that turning off jumping
  hides the phone jump button, that the custom prompt card draws, that the camera stays locked while the client turns
  the anchored gunner, and that the phone thumbstick ring doesn't show under FIRE. Check each and fix it in place.
- Gold while manning stays as built (user decision 2026-12-17, "keep it so u have to walk to the gold"): only piles
  within your pickup radius of the gun are paid; farther ones wait for you to walk to them. Check it with TESTING.md,
  Manning a turret, step 8.
- Tell the user: a turret whose fortress room is cut down or grows back gets you off.

## Part N: the Barracks (merge of commit e3b1ae6)
FIXES line: "Add the Barracks".
- Everything (7 new modules, the changed scripts, 4 DEBUG buttons, checks 1–10 with the horde test at wave 45, the
  frame-time readings with 15 and then 40 soldiers, and desktop and phone screenshots) is in
  `docs/design-review/barracks/BRIEF.md`.
- The merged `src/.../Main.server.lua` already has `"BarracksService"` right after `"StructureEffectService"` in
  `ORDER`.
- The offline renders in that folder only approximate Roblox: judge the look in Studio and do the review rounds there
  (the builder's open points: the dark Champions may read poorly among dark monsters, soldiers may read small on a
  phone, and the 4 world exclusives share one silhouette).
- Tell the user: a squad's strength is a guess (`Data.Barracks` `DpsFrac` 0.6, `SquadHealthFrac` 1), turret buffs
  (upgrades, Rebirth Stats, augments, manning) don't reach soldiers but mutations and traits do, and late in a world a
  squad slows a horde rather than stopping it.

## Part O: war bells and launch pads (merge of commit ef04392)
FIXES line: "by the way the spiked ring was just an idea, i just need u to come up with more creative ideas thatn just
blocks of buildings u know?" (its bell and pad half).
- Everything (5 new modules, 12 changed scripts, checks with the Output lines to look for, desktop and phone
  screenshots) is in `docs/design-review/creative-structures/BRIEF-bell-pad.md`. No new service and no change to
  `ORDER`: `StructureEffectService` makes `Remotes.LaunchPad` itself.
- Test with `GiveItem` (WatchBell, ThunderclapBell, StarfallBell, SpringBoard, CometPad, StoneKeep), as that brief
  says. Check that a player can walk onto a pad from every side, and that a launch lands you standing on a roof.
- The offline renders there only approximate Roblox: judge the look and do the review rounds in Studio.
- Tell the user: the 5 sounds are stand-ins re-pitched from the game's own; roofs lower than 9 studs (8-stud rooms,
  Epic and Legendary fortresses, platform decks) are still in reach of ground monsters, so a launch pad onto them is a
  shortcut, not safety; the balance model doesn't count bells or pads yet.

## Part P: axe arches, lightning fences, flame braziers (merge of commit 42f47e7)
FIXES line: the same "more creative ideas" line (its other half).
- Everything (3 new modules, the changed scripts, 9 checks with the Output lines to look for, desktop and phone
  screenshots) is in `docs/design-review/creative-structures/BRIEF-traps.md`. No new service and no change to `ORDER`.
- It shares `StructureEffectService`, `StructureFxController`, `SelectController`, `IndexPanel`, `BuildController`,
  `ItemCatalog`, `ItemModels` and `EnemyService` with Part O: copy the merged files from `src/` (they hold both).
- Test with `GiveItem` (ChoppingArch, CopperCoilFence, IronFireBowl and the rarer ids in that brief). Check that the
  blade swings smoothly at 60 fps with several arches near, and read the frame time with a Starcurrent Fence in a
  300-monster horde (its jump search was the costliest offline: about 1.4 ms a check in Lune).
- Tell the user: the fence zaps fliers too (the set's answer to them); the brazier doesn't pull monsters in; each kind's
  strength is a guess (`GameConfig.Traps` `DpsFrac` arch 0.8, fence 0.6, brazier 0.3) and the balance model doesn't
  count them yet; the 5 sounds are stand-ins re-pitched from the game's own.

## Part Q: balance checked for the 206-item pool (no number changed)
FIXES lines: the balance system ("i need a system thats genuinely smart to balance ...") and "alongside of course,
additional turets and structures as they start doing better and better".
- With the barracks, war bells, launch pads, arches, fences and braziers in the pool (206 items), the model's player
  reaches every rebirth at the same hours as before (0.26, 0.76, 6.4, 13.9, 28.5 h). **Nothing to copy:** no number in
  `src/` changed. The new structures mostly replace common rolls, so the chance of a rare turret hardly moved.
- New tool `tools/balance/structure_dps.py`: how hard each structure that fights hits a horde, next to a turret of the
  same tier (the model counts turrets only; `MODEL.md` section 4 has the numbers). `docs/design-review/balance/BRIEF.md`
  section 4 now has an optional step 2: measure their damage a second in a wave-50 horde and write it to
  `tools/balance/calibration.json`, so the tool shows the measured numbers next to its guesses.
- `tools/balance/roll_share.py` (turret vs structure share of rolls) now counts each world's exclusive items. Offline
  only; nothing for Studio.

## Last part: Creator Store structure kits (merge of commit 68f03cc)
FIXES line: "also use roblox assets for really nice structures that we can use".
- Everything is in `docs/design-review/structure-assets/BRIEF.md` (the picks and why are in `SHORTLIST.md` there):
  insert RabiMaster9's free sampler into `ServerStorage.KitImport`, clean it, build the comparison row, shoot it at
  desktop and phone size, and only if a kit wins, wire it in (2 new modules, a 3-line `ItemModels` hook).
- Do this part last, after the parts that change `ItemModels` (fortress stacking, spiked rings, Barracks) are in
  Studio, so the hook goes into the current `ItemModels`.
- Never buy anything: show the user the screenshots and ask. The full pack ($2.99) only if the sampler wins.
- If no kit beats the code-built look, say so with the screenshots and keep ours.
