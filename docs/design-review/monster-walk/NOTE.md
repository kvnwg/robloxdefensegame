# Monster walk (no gliding): Studio check (2026-12-31)

FIXES line (2026-12-19): "half the time i see the monsters gliding instead of walking". D22 "Monsters always step" in
CLAUDE.md, the code in `docs/BUILT.md` "Monster walk", the checks in TESTING "Monster walk (no gliding)". Brief Part 20d.

## What runs
- `EnemyAnimController` at ad83ac5: the 2026-12-19 walk, plus the cost cut merged on 2026-12-31 (subagent commit
  f0466ab).
- The cut changes no walking rule. The rules MonsterGait runs on every update are written into the controller with
  their numbers read once, and a monster standing where it stood isn't measured again. Single-axis joint turns come
  from a cache, and the body is built as one CFrame. The sim gives the same gliding, in-place and slip numbers before
  and after in all 9 scenarios.

## Do they step? (measured in Studio)
Grasslands wave 46, three Legendary turrets at the plaza, the camera 40 up at the plaza looking up the north lane, 14 s.
For every monster on screen moving faster than 4 studs/s, sampled 4 times a second:

| From the camera | Samples | Legs in the standing pose | Mean leg swing |
|---|---|---|---|
| under 70 studs | 199 | 2.0% | 0.45 rad |
| 70–150 | 1,470 | 2.8% | 0.44 rad |
| 150–400 | 1,147 | 4.9% | 0.44 rad |

- The far band now walks like the near one. Before 2026-12-19, everything past 150 studs slid along in its rest pose,
  and the rifts are 240 studs out.
- The few "standing pose" samples are moments when both legs pass the middle of their swing together.
- **Update rate:** a single hip joint changes about 4.7 times a second past 150 studs (Studio ran at 43 fps), about 9
  times a second inside 150.
- **A measuring trap, for next time:** summing all joint angles makes far monsters look frozen. Far away only the legs
  and arms are written, and left and right swing opposite ways, so their angles cancel out. Measure joint by joint, or
  one hip.

## Cost (TESTING step 9)
Fresh Studio, same place, same setup each time: ADMIN monsters x1, god mode, AUTO WAVE, wave 45. Script profiler 30 s;
the old controller is adce390, the last version before the walk work.
- **Lane:** three Legendary turrets at the plaza, the camera low at the plaza looking up a lane.
- **Base:** the same turrets, the camera looking down at the plaza.
- **Crowd:** one weak turret, so about 300 monsters stand at the base; the lane camera.

| Setup | Old ms/s | New ms/s | Change | Physics ms (old / new) | fps (old / new) |
|---|---|---|---|---|---|
| Lane | 9.1 | 13.6, 13.5 | **+48%** | 2.31 / 2.43, 2.66 | 51.8 / 51.1, 51.8 |
| Base | 9.3 | 9.8 | +5% | 2.32 / 2.52 | 51.9 / 51.4 |
| Crowd (296–298 monsters) | 44.4 | 47.8 | +8% | 1.16 / 1.13 | 44.7 / 47.2 |

- **The crowd**, where the controller costs the most, is inside the 10% (+3.4 ms a second). Its physics is not higher.
- **The lane is over:** +4.4 ms a second, about 0.09 ms a frame at 51 fps. That is the far band's work: the
  monsters 150–400 studs up the lane that used to stand still in their rest pose now step.
  - The first Studio session, before the crash, measured lane +21% and base +5%. Its 3D view wasn't drawing (60 fps).
  - Physics in the lane and base runs is 0.1–0.35 ms higher. The physics step doesn't run the controller's code, so
    this is probably noise; it is reported as measured.
- **Why it stays over:** the sim (subagent report) found nothing left to cut that doesn't bring the gliding back:
  - MinSeenHz 4.5 or 5 (crowd gliding 2.4%);
  - a 5 Hz far band (lane monsters stepping in place 5.5%);
  - faster updates only for walking monsters (base stepping in place 18.1%).
  - Choosing one of those is the user's call (asked in the reply).
- Before this session (HEAD before the cut, 2026-12-19 profile): lane +25%, base +33%, crowd +33%.

## Clips (TESTING step 10), new code, desktop
Each is 960 or 720 px wide (shrunk from Studio's 1440 to keep the repo small), with a frame sheet beside it.
1. `1-rift-far-band.mp4`: the north rift about 200 studs from the camera as wave 46 spawns. The packs come out of the
   rift and walk the lane; at the end, 35 monsters were 150–300 studs from the camera.
2. `2-mid-range.mp4`: 70–150 studs, at night (32 of 146 monsters in that band at the end).
3. `3-near-hit-flash.mp4`: under 70 studs with the three turrets firing. The monsters flash white and pause, and
   Grizzly Brutes walk in under fire right at the camera (this doubles as the Brute clip).
4. `4-wild-boar-charge.mp4`: the camera follows Wild Boars into the plaza; 31 monsters started a charge during the clip.
   It is a busy shot (the crowd at the plaza blocks the camera at times).
5. `5-crowd-at-base.mp4`: no turret; about 260 monsters stand round the plaza.
6. `6-camera-away-and-back.mp4`: the camera looks up the lane, turns away for 3 s, turns back. The monsters are
   stepping in the first frame after the turn (frames 6.25–6.6 s in the sheet).

Not filmed separately: bats flapping and slimes hopping far away (TESTING step 8). They are in clips 1 and 2 (the
GnatSwarm bats, the pink ThistleWalkers).

## Output
No errors from the walk code in either playtest. The Studio session before this one crashed out of memory after about
2.2 hours of playtests (`RBXCRASH: OutOfMemory`, the page file was full), during the crowd measurement. Nothing was
lost: the last save held everything but the walk sync, which was redone from git.
