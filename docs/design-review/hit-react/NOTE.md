# Hit flash and stop: review notes

The first Studio check of the hit flash and stop (2026-12-17) is in `STUDIO.md` in this folder; its brief is
`BRIEF.md`.

## Kill flash (2026-12-18, PC)
FIXES line (2026-12-18): "they don't flash white and pause for 0.2 seconds when hit right now". D22 in CLAUDE.md,
TESTING "Kill flash". Tuning: `Data.HitReact` (`Flash`, `Kill`).

### The cause
Epic and rarer turrets kill with nearly every hit, and a killing hit never flashed: the flash and the stop were only
for monsters that lived through the hit. With the user's turrets, nothing on screen flashed or paused.

### What plays now
- **A kill:** the monster stands white (glowing) where it was hit for `Kill.PauseSeconds` (0.2 s; bosses 0.3 s), then
  its ragdoll eases back from white to its own colours as it falls. A far kill with no ragdoll fades out white where it
  stood. The death puff and sound wait for the pause.
- **A hit that doesn't kill:** the flash lasts the whole 0.2 s stop (white 0.1 s, back over 0.1 s). It was 0.05 +
  0.06 s, one or two frames at Studio's frame rate.
- Hits and kills flash up to 220 studs from the camera (it was 140).

### Counted (`../day-2026-12-17/STUDIO.md` Part 13 item 1)
A Studio-only counter in `EnemyHitReactController` (commit 7e66303; player attribute `HitReactCount` = seconds starts
it, the result goes to the Output) counts hits and kills on screen within reach.

- **Wave 1:** 3 kills on screen, 3 stood white.
- **Wave 12** (an Epic Hornet Swarm Hive and a Legendary Thunder Totem): 33 kills on screen, 33 stood white, 0 over the
  budget. 0 hits on screen, because every monster died to its first hit. This is the case the user saw: before the
  change, nothing there would have flashed.
- **Wave 60** (about 300 alive), over 20 s:
  - 481 hits landed on screen: 297 flashed, 183 waited, 1 was over the per-frame budget (`Flash.MaxStartsPerFrame` 6).
  - "Waited" means the monster was still white, or inside the short gap after its last flash (`Flash.Gap` 0.23 s), so
    it didn't start a new one. That is by design: at most about 2.3 flashes a second per monster (D22).
  - 53 kills on screen, all 53 stood white, 0 over the budget (`Kill.MaxStartsPerFrame` 8).
  - With 300 monsters, nothing reads as "nothing flashes".
- **Cost:** the client profiler at 300 alive put `EnemyHitReactController` at 11.3 ms per second, about 0.19 ms a frame
  at 60 fps (the monster animation 43.5 ms, turret aim 20.6, damage numbers 14.0). The 2026-12-17 check measured
  10.6 ms per second at 296 alive, before kills flashed (`STUDIO.md` section 5).

### Frames
- `kill-flash-desktop.jpg`: the fresh-profile bot run, wave 8, about 10 frames a second, seen from above.
  3.94 and 4.07 s: the monster in its own colours, gold on the ground. 4.14 and 4.27 s: it stands fully white. 4.33 s:
  its pieces fall in colour. 4.47 and 4.54 s: the white death puff. 4.67 and 4.74 s: the gold.
- `kill-flash-phone.jpg`: a phone at wave 3 after an admin KILL ALL, with the camera pushed out. The killed monsters
  stand white from about 1.08 to 1.23 s. From 1.30 s their pieces are pale and ease back, and by about 1.46 s they are
  back to their own colours.

### Critique
- **A single kill** (desktop) reads clearly: the white silhouette keeps the monster's shape and is the brightest thing
  in the frame for two frames.
- **A mass kill** (phone, KILL ALL): the white monsters, the white death puffs and the pale green-yellow dust are on
  screen at the same time, so the crowd reads as one white-green cloud more than as separate white monsters. Not
  changed: KILL ALL kills every monster in the same frame. Turret kills come spread out (53 in 20 s at wave 60).
