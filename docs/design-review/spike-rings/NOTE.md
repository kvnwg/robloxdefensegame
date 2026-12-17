# Spiked rings: Studio review (2026-12-17, PC)

The checks from `BRIEF.md` run in Studio, in two review rounds. Screenshots are in this folder: `r1-*` is round 1 (before the fix), `r2-*` is round 2 (after it).

## What the references say a premium prop needs
- One clear silhouette that reads from the player's camera at phone size.
- Detail where the eye goes: here, the spike points the monsters touch.
- Tier colour as an accent, not a coat of paint.
- Glow saved for the hot spot, so the prop doesn't read as a lamp.

## Round 1 (all 15 rings in a row in a Grasslands run, plus three in play)
**Critique:**
- Common to Epic (Thorn Ring, Iron Spike Ring, Icicle Ring, Bone Spike Ring, Briar Ring) read as spiked rings: wood or metal stakes leaning out of a low ring, with metal bands from Epic up.
- From Legendary up, every point was solid Neon over 58% of its length. The rings read as a crown of glowing cones, and Razor Halo, with its cream shafts, read as a ring of pencils (`r1-before-razor-halo.jpg`).
- Cinderspike's lava-red glow was lost because its points were Neon too.

**Changes (`ItemModels` buildSpikes):**
- Only the top 38% of a Legendary+ point glows (`GLOW`): a cap 20% wider at its base, so its faces stand proud of the point. The rest of the point keeps the ring's metal or stone.
- Cinderspike's points are basalt, so the lava at their ends stands out.
- Mythic+ shards use the glow colour.
- Razor Halo is cool steel (`Color` 196, 206, 222, was cream), and its description says "A ring of razor spikes with glowing edges." (it said "crown").

## Round 2
**The lineup** (`r2-lineup-*.jpg`, day and night):
- Every tier reads as a spiked ring.
- Legendary+ points are blades and horns with hot ends.
- Cinderspike is the strongest: black basalt with lava ends.
- Endless Thornwheel is crystal with rainbow bands and ends. It's less candy-like than before and still the showiest, as Infinite should be.
- At night the glow and the lights read well, and the ground under the rings is lit, not flooded (`r2-lineup-night.jpg`).

**In play (desktop):**
- `r2-desktop-thorn-ring-horde.jpg`: the Thorn Ring from the player's camera at wave 12, with gold dropping round it from its kills. Tag: COMMON, 26 DPS.
- `r2-desktop-thornwheel-night-horde.jpg`: an Endless Thornwheel at wave 39 at night, with a bat flock passing over it.
- `r2-desktop-bag-cards.jpg`: SPIKE DPS on the cards (1.29T, 250K, 26), with "Infinite · Spikes" under the name.
- `r2-desktop-select-card.jpg`: "250K/s each", "hits 10 at once", "4.87K/s regen", "28 attract", and the 28-stud range ring on the ground.
- `r2-desktop-index-tooltip.jpg`: "Hurts every monster touching it: 26 damage/s (up to 6 at once)".

**On a phone** (iPhone 17 Pro, landscape):
- `r2-phone-razor-halo.jpg`: the tag (LEGENDARY, 250K DPS) is readable.
- `r2-phone-thornwheel-tag.jpg`: INFINITE, 1.29T DPS, readable even though the ring is small on screen.
- `r2-phone-thornwheel-horde.jpg`: monsters at the ring.
- `r2-phone-bag-cards.jpg`: SPIKE DPS 250K and 26 fit on the cards.

**Left as they are:**
- Gravethorn Ring glows yellow, its tier colour, not a ghost light. It's a Haunted Forest exclusive and that world is COMING SOON.
- The terrain grass hides the Thorn Ring's log base. The grass does this to everything low in Grasslands.
- Part counts went up on Legendary+ (one cap per point): Common 52, Uncommon 63, Rare 59, Epic 76, Legendary 133, Mythic 144, Divine 159, Celestial 173, Cosmic 185, Infinite 186 (the brief measured 51–125). Rings don't move, so they cost drawing only, not physics.

## Play checks
- **Damage:** a Thorn Ring at wave 20 does 66.7–81.6 damage/s to 3 monsters (22–27 each; the brief expected 26). Razor Halo and Endless Thornwheel at wave 22 killed 88 and 101 monsters in 18 s. The peak log line was 2,344 damage/s to 15 monsters, 36 kills in 5 s.
  - Damage counts only what landed, so it is capped by the monsters' health.
- **Never inside:** no monster centre came inside a ring.
- **Fliers:** bats pass over unhurt.
- **Standing inside:** I stood in the centre of an Endless Thornwheel for 12 s with no shield. The nearest walking monster stayed 19.5 studs from me (ring radius 18.8), but bats flew in and killed me.
  - A ring keeps out ground monsters only. It shelters like a wall, not like a room: fliers are only blocked by rooms and fortresses (D7).
- **A Common ring alone:** with no turrets, a Thorn Ring (507 health with Sturdy) is destroyed within about 10–16 s at wave 12–22. That's to be expected; it's a Common.
- **Hit structure 30%:** an Endless Thornwheel dropped to 70%, then regenerated to 75% 3 s later.
- **Frame time:** 3 Endless Thornwheels in a wave-39 horde (about 95 monsters alive, up to 126):
  - The server `HeartbeatTimeMs` averaged 3.22 ms (`PhysicsStepTimeMs` 0.10).
  - The script profiler ran for 2 × 10 s and never caught `StructureEffectService` once. `EnemyService` step, the biggest script, was caught about 1,250 times.
  - The ring loop costs less than the profiler can see. A separate run without rings wasn't needed.

## Found on the way: tags and numbers vanished after a death (fixed)
- **Symptom:** after your first death in a run, damage numbers, structure tags, placed-structure health bars and soldier bars were gone for the rest of the session.
- **Error:** the Output printed "The Parent property of DmgNum is locked" over and over.
- **Cause:** their four controllers kept their billboards in a Folder in PlayerGui. A respawn clears every PlayerGui child except a ScreenGui with `ResetOnSpawn = false`, so the Folder went with the old character.
- **Fix:** each holder is now a ScreenGui with `ResetOnSpawn = false` (`DamageNumbersController`, `TurretTagController`, `PlacedHealthController`, `SoldierController`).
- **Checked:** after a real death and revive, 10 damage numbers showed, the tags were back and the error was gone.
- **Side effect:** these billboards now hide while Photo mode, a rare-pull cutscene or FOCUS mode is up. Those modes turn off every ScreenGui not on their keep lists. As a Folder, they had stayed up.

## Studio check 2026-12-17: rings by odds, turrets inside rings

**Size by odds** ("also as the rarity goes up,the thorn rings should get bigger").
- **Side by side:** Thorn Ring, Bone Spike Ring, Starthorn and Endless Thornwheel measure 14, 28.6, 55 and 75 studs
  across, each clearly bigger than the last (`size_by_odds_thorn14_bone28_thornwheel75.jpg`, `size_by_odds_four_rings_overview.jpg`).
- **Build preview:** the Starthorn's ghost matches the placed model, bounding box 57.2 × 15.1 × 56
  (`size_by_odds_starthorn_preview_55.jpg`).
- **Bag cards:** each card fits its model, so the size shows there as spike count and look, not scale
  (`size_by_odds_bag_cards.jpg`).
- **Rims:** in waves 10 to 12 no ground monster got inside the Thorn (rim 7, closest 9.5), Bone (rim 14.3, closest
  17.6) or Thornwheel (rim 37.4, closest 42.1). The rings' logs show their kills, e.g. the Thornwheel at 2,274 dmg/s
  across 61 monsters.

**Turrets inside** ("i should be able to place turrets withjin spike rings").
- **Desktop:** an Icicle Launcher's preview inside the Thornwheel read "Good spot!" and it was placed
  (`turret_inside_preview_good_spot.jpg`). The server accepted LastShot, HawkEye and Pebble inside rings and a Stake
  Circle put round a placed Pebble, and refused spots on the rims ("Something is in the way").
- **Phone:** the turret hotbar put a Harpoon Crossbow into build mode inside the Thornwheel ("Good spot!"), and PLACE
  put it at (54, 54) inside the ring (`turret_inside_phone_build_good_spot.jpg`, `turret_inside_phone_placed.jpg`).
- **In a wave:** the wave-12 horde piled up outside the Thornwheel while the Icicle inside (272 DPS) shot them
  (`turret_inside_wave12_monsters_at_rim.jpg`).
- **Output:** clean.
- **Earlier, not a bug:** a Stake Circle reading showed monsters inside. It had been taken after the ring was
  destroyed in the wave-10 boss wave, and the Pebble inside then died, as designed.
- **Not checked:** 300 monsters alive at once against rings.
