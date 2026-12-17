# Batch 2026-12-16 in Studio (PC session, 2026-12-17)

Results part by part, with the proof. Screenshots and logs are in this folder unless a part's own folder is named.

## Sync
- Studio exported (all 257 scripts) and compared with git: every Studio script matched a git revision except
  GameConfig, EnemyService and TurretService, whose only own lines (the strong-turrets fixes of 2026-12-16) are in
  `src/` already. So nothing in Studio was lost by the sync.
- All 105 changed and new scripts pushed at once (each compiled with `loadstring` first); `RunUpgrades`,
  `RunUpgradeService`, `RunShopPanel` and `Remotes.RunUpgradeRequest` deleted; 24 DEBUG buttons added to
  `StarterGui.DebugPanel.Buttons` (the panel is now 4 columns, 492 px, so all 43 fit); the 16 co-op hut signs in
  `ServerStorage.CoopShops` say ROLL STATION.
- Play: lobby and a Grasslands run start, Output clean (only the unpublished-place DataService line).
  `verify_export`: 292 scripts, 0 problems. Commit eb2558e.

## Part A: items land silently
- `part-a-sound-log.txt`: 34 rolls (the 20 First Round Buff rolls, then wave 1). 28 items landed with no sound at all;
  every Luck badge played the KACHING (`LuckLand`) with its chain chime; the bag-full delete was silent; the ticker
  clicked before every result (394 clicks).
- Waiting on the user's ear before both sound lines close.

## Part B: rolls show base odds
- Luck x1M (DEBUG). The roll slot showed Thornwood Wall "1 in 700K" (`part-b-slot-thornwood-1in700K-luck1M.jpg`),
  the same as its Index tile with the Luck toggle off (`part-b-index-thornwood-1in700K.jpg`); a Hexbolt Arbalest result
  showed "1 in 2M" (its own odds; Luck-adjusted it would be 1 in 2).
- DEBUG Pull 1M (Sky Citadel, base 1 in 550B, 1 in 1M for that Luck): the cutscene stamped "1 in 550B" with
  "with x1M Luck" under it, and the server message read "<player> rolled Sky Citadel (1 in 550B)!".
- One thing left as built, for the user: the build-up's suspense counter still climbs "1 in 2 ... 1 in 10,000+"
  before the stamp (`part-b-cutscene-buildup-counter.jpg`). It counts up to the cutscene's threshold for your
  Luck (it stops at 10,000+), not the item's odds.

## Part C: roll slot stays centred
- Still off now and then after the sync (about 1 in 5 screenshots with the Index open in a wave): the gem and model
  drawn centred on the slot's top-left corner, cut off at the top, while the odds and name stayed put.
- Cause: the slot's `Float` frame started with a top-left anchor; `UIKit.punch` re-anchored it on its centre and from
  then on fixed every per-frame bob write through a deferred Position handler, so a frame drawn between the two writes
  showed it half a slot up and left. Fix in `RevealController`: `Float` is built centre-anchored and bobs in centred
  terms, so there is no second write. Pushed into Studio (127,633 bytes, `loadstring` OK).
- TESTING "Roll slot stays centred" steps 1-7 at desktop and on the iPhone 17 Pro: every frame centred; a frame check
  counted 0 bad frames of 412 (desktop, Index open) and of 2,160 (phone). Screenshots and the write-up:
  `docs/design-review/roll-slot/` (NOTE.md).

## Part D: hit flash and stop
- Logs (`docs/design-review/hit-react/`): a poke stops a monster 0.200-0.217 s each time and it stands 31% of the
  time (rule 33%); real turret hits stop it 11-12 frames each, standing 30%; a boss stops 0.2 s with 1.2 s of walking
  between, 15% (brief 11-15%).
- White flash screenshots at desktop (day, night, a boss, close up) and on the iPhone in Snow; Neon reads cleanly
  without blowing out, the Performance version is plain white. No ragdoll is white after Kill all mid-flash.
- Flinch measured frame by frame: the body shifts back up to 0.14 studs and the head leans back during each stop, the
  legs hold mid-step.
- Cost with a 260-300 horde: the flash script 10.6 ms a second with the glow (about 0.18 ms a frame at 60 fps), 5.4
  with Performance, 1.6 with the flash off: under the brief's 0.5 ms, nothing tuned.
- Fixed on the way: the debug log's summary closed a stop on its first frame when a turret's hit landed after the
  monster's step ("stood 0.000 s"). Left for later: flyers and a CATACLYSM under fire weren't checked separately;
  monsters driven by animation clips (only the unused backup kits) wouldn't rock back. Write-up:
  `docs/design-review/hit-react/STUDIO.md`.

## Part E: potion drops and the buff tray
- Checks 1-9, 11 and 12 pass (`docs/design-review/potion-drops/NOTE.md`): a drop doubles Luck or halves the roll time
  at once, stacks 60 s at a time to 5:00, blinks red in its last 10 s, waits for a rare-pull cutscene or ends with
  one, and goes at game over; CONTINUE carries none. At 0.1%, 9,244 kills gave 12 drops. Speed drop: 33 auto rolls
  in 20 s against 21 (1.57x, as expected with a bought Speed potion also on).
- Fixed: on the phone the flash card's effect line ran over the roll bar; the card now moves up to clear it
  (`Flash.BarGap`). A drop that only topped the timer up to 5:00 said "+3s"; it now says "MAX".
- Desktop and phone screenshots and two review rounds in `NOTE.md`. Co-op (check 10) not run.
- Found on the way: Studio's screen capture never shows AlwaysOnTop billboards (the flying bottle, damage numbers,
  coin markers), so the bottle shots were taken with AlwaysOnTop off for the capture. Whether they show on a real
  screen needs the user's eye.

## Part F: rolling only during waves, the First Round Buff, Nonstop Rolling
- Checks 3a, 3b, 3c, 3d, 3e and 3g (steps 1-3, 5) pass (`docs/design-review/roll-gating/NOTE.md`): 20 rolls
  `via=Buff` before wave 1, then none; rolls `via=Wave` from the moment a wave starts; nothing in breaks (73 s
  checked) or while augment cards are up; the counter and the pill go at wave 1 and at game over; CONTINUE gives
  the buff again. With the pass (TEST grant) rolls go on in breaks `via=Nonstop`; DEBUG Nonstop pass takes it away.
  A Jackpot in a break is refused and kept; in the buff it uses 2 rolls.
- Fixed: after a checkpoint CONTINUE the pill and the buff toasts said "wave 1"; they now name the next wave.
  The pill's shop jump cut the Nonstop card off on phones; it now glides to show the whole card once the shop's
  pop-in is done (and leaves the list at the top when the card already fits, as on desktop).
- Desktop and phone screenshots and two review rounds in `NOTE.md`. Co-op (3f) not run; the phone's 44 px tap
  target above the pill not checked (the emulator doesn't turn Studio's clicks into taps).
- Seen on the way: on phones, roll toasts stack over an open menu (here the Nonstop price button) for a few
  seconds. The log prints "wave 0 OVER" once at run start.

## Part G: Run Shop removed, Run Stats
- Checks 1-11 and 13 pass (`docs/design-review/run-stats/NOTE.md`): no Run Shop left anywhere (only comments),
  a clean Output, the Stats tile and toast, the panel opened from the tile and the Coin chip, kills and damage
  climbing live, gold moving into COINS MADE as it is picked up, #2/#3 with "in bag" and "gone", the x2 CHAIN pill
  and the Luck tooltip, the `[RunStats]` log matching the panel, "ended: GameOver" with the time frozen, caps 3/3,
  and a CONTINUE from wave 25, also with a checkpoint holding the old Run Shop levels (new DEBUG `OldCheckpoint`).
- Fixed: the fifth tile (DEATHS) wrapped under BEST PULL (a 6.4 px offset rounded to 6); small numbers showed two
  decimals ("593.63 damage") and "1 kills"; on phones the "Rolling resumes" pill stuck out under any open menu.
- Desktop and phone screenshots and two review rounds in `NOTE.md`. Co-op (check 12) not run.
- Balance: without the Run Shop the model's player never clears Desert; Part L re-tunes it.

## Part H: fortress stacking
- Checks 1-8 pass (`docs/design-review/fortress-stacking/NOTE.md`): Epic on Mythic, Infinite on Infinite (top at
  24 deck / 31 keep), a fence on a Rampart and moved over a tower, a Palace on a Shack; a piece stays up while one
  room holds it and falls when the last goes (-22.5% for 9 studs); breaking the base drops the Keep with its turret
  and the fence back onto it; picking up grows the rooms back; a turret rides its tower down 3 studs and up again;
  monsters under a stacked Palace hit only the Shack, then the Palace falls and blocks them; a wave-25 checkpoint
  brings the stack back already cut down. Output clean (only `[Stacking]` lines).
- Fixed: with the mouse, the way down to the build bar's PLACE dragged the ghost off the deck onto the ground, so
  PLACE dropped the piece in front of the fortress. The bar's buttons now use the spot where the pointer last
  rested (0.2 s). Checked with real mouse input; ROTATE and clicking in the world still work.
- Speed: stacking an Infinite Citadel on another with 120 monsters alive gave three server frames of 72-98 ms,
  then nothing (a plain Citadel placing: one 53 ms frame).
- Desktop and phone screenshots and two review rounds in `NOTE.md`. The press and spring of the rooms wasn't
  caught in a still; touch placing on a deck wasn't tried.

## Part I: upgrades screen and the Magnet branch
- Checks 3a-3d pass (`docs/design-review/upgrades-screen/NOTE.md`): Magnet after Sell I, radius 9 / 18 / 30 with the
  ring piles picked up as expected (`GoldPickupRadius` 30); 10 of 10 quick double clicks bought on desktop with
  Coins down by exactly the 10 prices (this covers Part K), 5 of 5 double taps on the phone; a fast Luck chain,
  locked, red-price, BUY and owned hexes; drag, fling, edges, small and slow clicks, wheel 0.45x-1.6x.
- Fixed:
  - **Missed clicks:** a click just above or left of a hex's middle in the Start hex's row or column missed it
    (`math.round` gave -0, so the key read "1,-0").
  - **Phone taps:** they landed one hex to the left (touches added the top bar, but on a notch phone the gui's
    corner is the safe area, 62, 78). Every pointer is now the input's Position minus the tree's AbsolutePosition.
  - **Fling:** it never glided at 15 fps.
  - **Hex names:** they printed through the hint (dark bands now sit behind the Coins bar/hint and under CLOSE).
  - **Level-1 cards:** they repeated the effect.
  - **RUN button:** it showed through menus on phones.
- Pointer check: the tree's corner is (0, -58) on desktop and (-62, -78) on the phone, so the UIKit tooltips
  (`showTip` hover check) are the ones measured the wrong way (not CoinFlyController). Not changed.
- Desktop and phone screenshots and three review rounds in `NOTE.md`. Not checked: pinch (emulator), gamepad (none
  plugged in), co-op Magnet.

## Part J: lanterns out, spiked rings
- Checks 1-8 pass (`docs/design-review/spike-rings/NOTE.md`):
  - **Clean start:** clean Output.
  - **No lanterns:** no lantern in ODDS (153 Grasslands items) or the Index (118 structures, 88 turrets). 50,000
    rolls through `RollMath.RollItem` on the world 1-5 pools, at Luck 1 to 1e12, gave none; the turret Chill Blaster
    keeps its old id `ChillLantern`.
  - **Old save:** "removed items cleared from the save (3 entries)", and CONTINUE kept the Thorn Ring.
  - **Darkness:** full turret range within 35 studs of a room or fortress, half elsewhere (code check).
  - **In a horde:** a Thorn Ring hits each monster touching it for 22-27 damage/s, about the 26 expected.
    Razor Halo and Endless Thornwheel each killed about 90-100 monsters in 18 s. No monster got in; fliers pass over.
  - **Hit structure 30%:** works, then an Epic+ ring heals.
  - **Tips:** they point up, solid.
  - **Frame time:** 3 Infinite rings in a wave-39 horde: server heartbeat 3.2 ms, and the profiler never caught the
    ring loop.
- **Review:** two rounds, desktop and phone. Legendary+ points were solid Neon and read as a crown of glowing cones
  (Razor Halo as pencils). Now only their top 38% glows, Cinderspike points are basalt, and Razor Halo is steel
  ("A ring of razor spikes"). Parts went up to 133-186 on Legendary+ (the brief said up to 125).
- **Inside a ring:** walking monsters can't reach you, but bats can, and they killed me. A ring shuts out walkers
  like a wall does; only rooms and fortresses stop fliers (D7).
- **A Common ring alone:** with no turrets, a Thorn Ring dies in about 10-16 s from wave 12 on.
- **Fixed, found on the way:** damage numbers, structure tags, placed health bars and soldier bars vanished after
  the first death. Their PlayerGui holder was a Folder, which a respawn clears ("The Parent property of DmgNum is
  locked"). Now it's a ScreenGui with ResetOnSpawn off. Side effect: they now hide with the rest of the HUD in Photo
  mode, cutscenes and FOCUS.
- **Studio only:** deleted the 4 lantern previews in `ServerStorage.ModelPreview`.
- **Not checked:** step 7 of the TESTING list (a wall held over a ring says "Something is in the way"), and the stab
  sound by ear.

## Part K: an upgrade buy carries its level
- Covered by Part I's check 3b: 10 quick double clicks on Luck hexes bought 10 of 10 (each `-> ok`). Coins went
  down by exactly the 10 prices (5,080). No buy went through twice and none was refused for a stale level.

## Part L: the balance brief
All of `docs/design-review/balance/BRIEF.md` section 3, results in `docs/design-review/balance/STUDIO.md`:
- **3a–3c:** dice need their rebirths (REBIRTH N on the card), Desert monster health and structure hits match the
  model exactly (commit 64e694d).
- **3d:** a fresh profile's first run, played by a test bot, ended at Grasslands wave 22 (the model: 59–79); monsters
  destroyed 2 of its 3 best turrets; it picked up 90% of the gold (the model guesses 85%) (commit 9732920).
- **3e:** the 7 Expansion 4 turrets had no looks of their own; built over four rounds, desktop and phone, in play, the
  bag and the Index (`balance/items/NOTE.md`); the 5 fortresses checked (commit c849a46).
- **3f:** each of the 7 new turrets alone clears Grasslands wave 99 in 27–40 s and the wave-100 boss; the slowest
  strong turret is still Aurora Ice Spire (48.7 s) (commit c849a46).
- **3g:** rebirth 1 in Desert ended at wave 70 after 28.6 min (the model: 86, 41.5 min); rebirth 3 in Volcano ended at
  wave 96 after 37.4 min (the model: a clear in 39.5 min; the brief's line is 95). The Desert heat kills a player
  who stays in the sun by wave 3 (1.5% of max health a second, no shade near the plaza), so the bot stood in a room.
  In every run monsters destroyed turrets, and the model keeps them all. No tuned number was changed by hand; the
  user decides on the re-run.
- **3h:** the wave-100 boss takes 2 hits in Grasslands and Desert; other bosses unchanged (commit 64e694d).
- **3i:** solo half works; the co-op half needs 2 players (Test > Local Server), blocked here (commit 64e694d).
- **Found on the way and fixed:** after a rebirth the turret and structure caps (the HUD's "Turrets 0/3", the turret
  hotbar's slots) kept the old numbers until the next placement; a run started in place kept the lobby's. Now
  `ProgressionService` syncs them on every rebirth and `RunManager` at every run start. Checked in Play: 3 → 4 → 5
  turrets the moment each rebirth went through, and 5 in the run before any placement.

## Part M: turret manning
All of `docs/design-review/turret-manning/BRIEF.md` "Checks", results and screenshots in
`docs/design-review/turret-manning/NOTE.md`:
- **1–7, 9–12:** E (gamepad X, a tap on the phone's card) gets on and off; the card shows within 7 studs of the
  gun's side; first person locked, no zoom out; the turret fires only while you hold the trigger, where you aim.
  Man log for the Rivet Gun (Gatling): 10.00 -> 14.97 shots/s and 44 -> 66 damage a shot, **x1.50 / x1.50**. A
  Mortar's blast lands where you aim; OUT OF RANGE shows past its range. Roof turrets are manned from the ground.
  Build mode, photo mode, death, the structure under it breaking and a world clear all get you off; the augment
  pick frees the mouse and blocks firing; Space (gamepad Y) starts the next wave from the gun.
- **8, 15 (looks), three rounds:** a manned Legendary's own light column washed out the top of the view (its tier
  VFX are now hidden on the gunner's screen only); a Mortar's hammer read as a pale slab (fade 0.75 -> 0.86); the
  dimmed key hints were unreadable over a gold gun (outline 2 px, fades half as much, settles at 0.15); on the
  phone the manned gun's own tag hung into the top of the view (now hidden wherever its anchor is) (commits
  d754b1e, 1d0d9a3, ed3dc65).
- **14, phone (iPhone 17 Pro):** a tap on the card's icon gets on; FIRE (bottom left) fired 78 shots at 14.95/s;
  GET OFF replaces the jump button; the caption clears the roll bar; the thumbstick doesn't show under FIRE.
  Touch drag to aim wasn't tried (the tool can't drag a touch).
- **Gold** (the user's decision, "keep it so u have to walk to the gold"): 16 piles from a wave fought on the gun
  stayed on the ground; after getting off all 16 were paid as I walked to them.
- **13, co-op:** needs 2 players (Test > Local Server), not run here. Gamepad button pictures and right-stick aim:
  not seen (no pad connected; the buttons were sent as key events). Sounds need the user's ear.

## Part N: barracks
All of `docs/design-review/barracks/BRIEF.md` "Checks" but co-op; results, screenshots and frame times in
`docs/design-review/barracks/NOTE.md` ("Studio check"):
- **1–3:** clean start; the kit gives all 14; gates face the way you turn them and snap facing away from a wall;
  no stacking either way; the cap refuses a 4th; a new barracks musters its squad one by one with the SQUAD a/n
  pill counting up.
- **4, in a horde:** a Footman Hall held the south road through waves 45 and 46 (37 kills, 43.2K damage, 1 lost and
  retrained) before the horde knocked it down; militia at wave 47 die without a kill; the Eternal Legion Citadel
  kills 45–60 monsters every 10 s and loses none. Every log line type showed.
- **Found and fixed (commit fec4315):** every kill of a monster fighting a soldier threw "tables cannot be cyclic"
  (`EnemyService` Died fired a state whose Target looped back), paid nothing and stopped the soldiers' step for the
  frame. Died now carries only what its listeners read. The cap message says "Structure limit" (it said "Wall").
- **5, looks, two rounds and the phone:** the Champions' near-black Metal plate rendered as flat black holes in the
  sun; a 4-way study on the live squad picked a deep indigo (Cosmic: deep violet) in SmoothPlastic (commit 77aee0f).
  Round 2: the champions read, a falling militia tips over in a puff of its own colour, tags, bag cards and the
  Index tooltip read. Phone: soldiers are small (the size of the player and the monsters), the halls and tags read.
- **6, frame time:** 15 soldiers (the per-player cap) cost about 0.5 ms a frame on the server, 40 (the server cap)
  1.3 ms, above the brief's "well under 1 ms"; the server's Heartbeat stays within the horde's own noise.
- **7–9:** a moved hall's squad follows it; a sold camp and its soldiers go (+ its sell value); Hit structure 30%
  shows on the tag while the squad fights on; bats pass a squad untouched; the wave-60 boss died to the Citadel's
  squad; a checkpoint CONTINUE (wave 75) brings the Knights' Hold back and it musters 3 new knights.
- **10, co-op:** needs 2 players, not run. Clangs, thuds and the poof need the user's ear.
- **Seen on the way, not changed:** with the TURRETS or STRUCTURES panel open, a left-rail tile opens its menu
  under the panel, so both stay open until you close the panel. Not part of this batch; noted for a follow-up.

## Part O: war bells and launch pads
All of `docs/design-review/creative-structures/BRIEF-bell-pad.md` "Checks" but Team Test; results, screenshots and
frame times in `docs/design-review/creative-structures/NOTE.md` ("War bells and launch pads"):
- **1–2:** clean start; a Watch Bell lures 20–36 a ring and stops none; a Thunderclap stops them too; a Starfall
  reaches the 150 cap; on a boss wave the boss turns for a moment and is never stopped; flyers ignore every bell.
- **3, the ranking:** a wall in front is hit first; monsters fighting soldiers keep fighting them (25 of 34 still at
  them 2.5 s after a ring, 5 died, 3 left); a bell beats a decoy (the decoy's crowd of 35 left within 6 s, only those
  touching it stayed); with two bells 60 studs apart monsters go to the nearer one and none walk back and forth.
- **Found and fixed (commit 694fed0):** no pad threw a smaller avatar. The box swept along the arc sat a fixed 0.2
  under the root (right for a root 3 studs up); with the test avatar's root 2.2 up it reached below the feet, so the
  roof it lands on blocked every arc. It now sits 0.8 above the feet for the avatar's own root height.
- **4–5, pads:** a gold arc onto a roof and a standing landing (Spring Board 27 studs, Comet Pad 50), a white arc to
  the ground when no roof is ahead; no launch while building, seated or getting off a turret beside it. Monsters
  are thrown back in a backflip and take the landing hit; the boss and flyers never are. A Divine pad kills all it
  throws in Grasslands.
- **6, menus:** bag, tags, select cards and the bell ghost's lure ring (radius 32, a handle adornment the capture
  can't draw) as the brief says. **Fixed (commit 8c8e6fd):** the Index tooltip's stat lines each scaled to their own
  row (12 px beside 16, a role blurb at 7); now one size for all, 14 down to 11, card 260 wide.
- **7, looks, two rounds and the phone:** the Thunderclap read purple and pink, not "storm iron and blue fire"; now
  navy iron, a storm-blue bell, a Slate plinth and its own blue glow (commit 1422d09). The arc's dots were about
  3 px on a phone; `Preview.DotSize` 0.5 to 0.8. Phone: the shockwave reads, the pads read; the phone Index tooltip
  wasn't shot (scripted clicks land off target in the simulator).
- **8, frame time:** StructureEffectService is 0.01–0.02 ms a frame with 3 Starfall Bells or 3 Comet Pads in a
  300-monster horde; bells lower the server's Heartbeat (8.4 to 6.8 ms), as lured monsters stop hunting the player.
  The client adds about 0.3–0.4 ms while bells ring or by a pad.
- **Not run:** Team Test. The five sounds need the user's ear.
- **Seen on the way, not changed:** the bag was over its cap (31 of 30) after debug gives, and the pickup said "Not
  enough inventory space" (as designed). The boss name card's portrait was an empty green square the moment it
  appeared at wave 30. Gold coin piles are the same gold as the pad arc.

## Part P: axe arches, fences and braziers
All of `docs/design-review/creative-structures/BRIEF-traps.md` "Checks" but Team Test. Results, screenshots and
frame times are in `docs/design-review/creative-structures/NOTE.md` ("Axe arches, lightning fences and flame
braziers"):
- **1–3:** clean start. 206 items; Grasslands rolls 153 (the brief's counts predate the bells and pads), the ODDS list
  and the Index list the traps, and Auto Roll rolled two in a run. The 12 that roll in Grasslands placed.
- **4, arch:** a smooth ±35° swing that never passes through a leg, about 124 a chop, sparks and a white flash. Twin
  Moon blades never touch. Monsters attack the legs, and fliers pass over.
- **5, fence:** chains (up to 5 on the Starcurrent), and fliers crossing the line are zapped (D30).
- **6, brazier:** quiet with nothing near, then a burst for about 95 to each monster. The Dragonfire's second ring
  was seen (30 flames at 18 studs, 30 at 6). Fliers are never burned, and monsters aren't pulled in.
- **7, menus:** bag cards PER CHOP / ZAP / BURST, tags, select cards with live kills, the Index tooltip, and Hit
  structure 30% (the Mythic regrows).
- **Fixed (commit ff779ba):** fence arcs that read as sagging ropes are now a zigzag of short beams. Zaps left 6.4
  studs above their wire. Arches and fences sat in a 22-stud lime disc. The effect log said "to 0 monsters".
- **Fixed (this commit):** the ring of fire read as yellow playing cards by day. Now it is a crown of edge-on flame
  tips of uneven heights with a deep red-orange, like the bowl's own flame. Seen in a horde, on the Magma Dragonfire
  and on the Infinite rainbow one by phone.
- **8, looks:** two rounds on desktop and on the phone. The tags read on a phone, and the Eternal Pendulum's tag
  floats high (by the RUN button from some angles).
- **9, frame time** at wave 62 with 3 of each top tier (cap raised in Studio only, then put back):
  StructureEffectService 0.088 ms a frame, the client's StructureFxController 0.06 ms a frame at 60 fps. The traps
  keep the horde at 56–79 instead of 300, so the server's Heartbeat is 2.3 ms instead of 10.6.
- **For the user:** Common and Uncommon traps fall within seconds to a minute in a crowd (0.6–0.8x a wall's
  health, by design). Red numbers are big hits. The damage shares are guesses. The sounds need the user's ear.
- **Not run:** Team Test, and the phone Index tooltip.

## Part Q: balance for the 206-item pool
Nothing to copy: no number in `src/` changed, and `verify_export` shows Studio matches git (292 scripts, 0 problems).
Both offline tools run on the PC. `structure_dps.py` prints the structures that fight next to a same-tier turret: in
a crowd an arch is about 0.5 of a turret, a fence 0.4, a brazier 0.9, a ring 0.3, a launch pad 0.1 and a barracks
0.2. Packed tight, arches and fences reach about 2. `roll_share.py`: in Grasslands, 86 of the 153 items in the pool
are structures and 67 are turrets, and at Luck 1 46% of rolls are structures. The optional calibration
(`docs/design-review/balance/BRIEF.md` section 4, step 2: measure each fighting structure in a wave-50 horde and
write `tools/balance/calibration.json`) was not run; it is offered to the user at the end of the batch.

## Last part: Creator Store kits
Review: `docs/design-review/structure-assets/NOTE.md`, with 18 shots in that folder. **Verdict: neither free kit
beats ours, so the code-built look stays** and the fix line is Blocked on the user's word. Both kits were checked
first: no scripts in either. RabiMaster9's sampler (103418393425079) has four pieces that fit our kinds; they were
cleaned and tried raw beside ours, then dressed with our palette (the ItemModels hook went into Studio for the test
only and came out again; ItemModels is back to the text in git), then once more with the Castle Keep on fortress towers
and keeps only. Flojuhu's free sample (70725527478070) was tried in its own colours.
- **Why it loses:** the pieces are village buildings with pitched or thatch roofs. They leave no roof for turret slots
  or stacking, and a fortress of them reads as a row of cottages. Dressed fortresses float our gold parapets and banners
  beside the narrower kit towers and mix two styles. In the Desert they look like a European village. The Flojuhu room
  is bare and takes no tier colour, because one palette texture colours it.
- **Desktop and phone**, Grasslands and Desert.
- **Not bought:** the full pack ($2.99), because the sampler didn't win.
- **Left in Studio:** `ServerStorage.KitImport` is deleted. The four cleaned pieces are in
  `ServerStorage.StructureKitsTried`, out of ReplicatedStorage. `Data.StructureKits` stays off.
