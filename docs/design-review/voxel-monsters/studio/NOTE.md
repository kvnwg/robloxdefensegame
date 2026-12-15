# Voxel monsters: the Studio check (2026-12-14)

The check followed `../STUDIO-STEPS.md` in the open place, in one Play session per change.

## Setup (steps 1–3)

- The pull was already up to date.
- All voxel scripts and data were put into Studio. `KitAll()` built 93 `Vox…` kits, and the 9 Grasslands kits are untouched.
- There were no `[VoxelMonsterBuilder]` or `[EnemyModels] kit … failed` warnings.
- Every one of the 63 enemies of worlds 2–8 spawns with `Look = Kit:Vox…`.

## What was seen (step 4)

- **Size and colour:** each world's line-up matches its sheet in `../worlds/` (`r1-<world>-roster.jpg`): heights, colours and silhouettes.
- **Ground:**
  - Live ground checks put every ground monster's lowest visible part on the ground (gap 0, or 0.42 on the plaza collider).
  - Flyers sit 7–9 studs up.
  - The floating bosses (kraken, lich) hover just above the ground.
- **Attacks:** filmed in profile on line-ups in every world (`attack-<world>.jpg`, 4–12 frames per strip):
  - Axes, clubs, staves and swords come down in front of the monster, never behind it.
  - The gargoyle mantles off its plinth and bites, and the mimic snaps its lid.
  - The octopus raises its front tentacles and the crabs clamp.
  - These all match the pose sheets.
- **Death:** a kill breaks the monster into tumbling pieces that fade, with a puff in its colour (`r1-desert-ragdoll.jpg`).
- **Live (desktop and phone):** three Sunscorched Minotaurs ring the plaza with axes up while scorpions, jackals, archers, tomb guards and mummies crowd the player (`r2-desert-live-desktop.jpg`, `r2-desert-live-phone.jpg`). Every type reads against the sand. On the phone the crowd sits clearly between the HUD pieces.
- **Readability at night and in fog:**
  - The Haunted Forest's dark monsters (Dread Knight, Living Armor, bone hound) are dim at night, but their glowing trims and eyes carry them.
  - The Swamp's Rotting Willow is dim in the poison fog.
  - Both are acceptable. Look at them again in the Haunted Forest and Swamp art passes.

## What was changed

1. **Monsters stalled at the rift** (EnemyService).
   - Several big monsters sent to the same rift froze there for good. Three Minotaurs did, and the archers, tomb guards and mummies near them did too.
   - Cause: the push that keeps monsters apart stopped them from ever standing on their shared next waypoint.
   - Fix: a waypoint now counts as reached when the monster is within its own spacing radius of it. It also counts when the monster has been pushed past it, that is, closer to the next point than the waypoint itself is.
   - Result: all 18 monsters of a mixed Desert group now arrive. The bosses arrive last because they are slow (speed 6).
2. **Boss card portrait** (BannerController).
   - Round 1: the portrait was framed from the bounding box, which includes the invisible bones and hitboxes. Long bosses overflowed the frame; the Emperor Scorpion showed as a cropped blob (`boss-card-r1-cropped.jpg`).
   - Fix: the camera is now fitted to the outline of the visible parts as seen from the portrait angle. All 21 voxel bosses now fit their frame (`boss-portraits-fit-all.jpg`: the coloured copy is the same fit without the silhouette tint).
   - Round 2: dark bosses (scorpion, Mire Queen, Dread Knight, Glacier Giant) got a near-black backdrop, which hid the black silhouette (`boss-card-r2-fitted-dark.jpg`).
   - Fix: the backdrop keeps the boss's hue but never goes darker than 80% brightness (`boss-card-phone-r3-final.jpg`).
3. **Toasts over the boss card on phones** (BannerController, NotifyController).
   - The toast stack draws above the boss card. With Auto Roll's "+1 Index entry!" toasts it covered the card (`boss-card-phone-r1-toasts-over.jpg`).
   - Fix: the stack now hides for the card's 3 seconds (player attribute `BossCardUp`).
4. **Toasts over the menus' X on phones** (NotifyController).
   - Found while testing: on phones the toast stack sat on the close button of an open window, so a tap there dismissed a toast instead of closing the menu (`phone-toasts-over-close-r1.jpg`).
   - Fix: while a menu is open, the stack drops below any visible close button it overlaps, as it already did for the roll slot (`phone-toasts-below-close-r2.jpg`).
5. **Horde animation cost** (EnemyAnimController).
   - The 48 nearest procedural monsters animate every tick, the next 48 every 2nd tick and the rest every 3rd. Monsters past 70 studs already ran at half rate.

## Performance (300-monster horde)

Studio on this machine runs Play at about 15 FPS before any enemy spawns. The 50 FPS target can't be judged here, so the numbers below compare voxel monsters with the Grasslands monsters on the same machine.

| 300 alive, most within 150 studs of the camera | Render FPS | Without animation | Not drawn |
|---|---|---|---|
| Gloom Bats + Wisp Wanderers (voxel), before the change | 2.9 | 5.3 | 7.3 |
| Dune Scuttlers (voxel), before the change | 4.0 | 6.6 | 12.0 |
| Dune Scuttlers (voxel), after the change | 4.7 | 7.3 | 11.6 |
| Goblin Raiders (Grasslands, cube3D) | 4.7 | 6.3 | 13.6 |

- **Part counts:** non-boss voxel monsters have 53–114 parts each (49–104 visible; the kits' `PartCount`). The cube3D Grasslands kits have 64–78 (48–58 visible).
- **Result:** a voxel horde now costs the same as a Grasslands horde. Drawing the parts is most of the cost; animation is the rest.
- **Left as is:** `GameConfig.Horde.MaxAlive` (300) is unchanged, because D11 asked for hordes.
- **Next steps:**
  - Test on a real phone after publishing.
  - If it stutters, lower `MaxAlive` per world, or hide small detail parts on far monsters.

## Still to do

- The roster from the player's camera was taken live in the Desert only. The other worlds were checked with line-ups, live ground checks and attack strips.
- A weather banner ("SANDSTORM! Turret range reduced") is drawn over the wave card on phones. This is not part of the monster work; it is left for the weather/HUD pass.
- Toasts also draw over the revive window on phones; the REVIVE button stays clear.
