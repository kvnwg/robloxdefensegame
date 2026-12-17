# Hit flash and stop: Studio check (PC, 2026-12-17)

The scripts went into Studio with the batch sync (commit eb2558e). Studio place: the recovered local file, unpublished.
Studio held the play window at 9–15 fps the whole time (its own throttle), so per-frame numbers below are given per
second as well.

## 1. A hit stops the monster for 0.2 s

| Log | What it showed |
|---|---|
| `log-poke.txt` (Grasslands wave 1, Goblin Raider, speed 16) | 5 stops of 0.215 / 0.200 / 0.201 / 0.200 / 0.217 s, IMMUNE after each, standing 31% (rule: at most 33%), walked 19.7 studs/s between stops (Rush lets it go faster than 16 far from players). |
| A second poke (wave 12, Wild Boar, speed 22.4) | 4 whole stops of 0.200 / 0.205 / 0.210 / 0.203 s, standing 31%, walked 24.9 studs/s. |
| `log-turret.txt` (wave 45, a Sunbeam Mirror's aura, no poke) | 2 stops from real turret hits, 11–12 frames at speed 0 each, hits during IMMUNE took health without a new stop, standing 30%. |
| `log-boss.txt` (wave 50 boss Elder Treant, speed 11.2) | 3 stops of 0.201 / 0.217 / 0.218 s with 1.2 s of walking at 11.2 studs/s between them, standing 15% (the brief expects 11–15%). |

**Debug-log fix:** in the turret log the summary said "stood 0.000 s" for both stops although the frames show 11–12
still frames each. A turret's hit can land after EnemyService's step in the same frame, so the hit frame still shows
movement and the summary closed the stop on it. `HitReactDebug` now closes a stop only on a moving frame after at
least one still frame. It is loaded in Studio. A rerun with turret hits didn't come off: in Grasslands the turrets
killed the watched monster first, and in Snow the horde destroyed them. The poke logs aren't affected, because there
the hit lands before the step.

## 2. The white flash

Screenshots in this folder:

| File | What |
|---|---|
| `flash-desktop-day.jpg` | Grasslands day, wave 30, two Rare Sunbeam Mirrors: four monsters white at once in a horde of ~240 |
| `flash-neon-day-epic-turrets.jpg` | the same with Epic turrets, a boar white at the right |
| `flash-desktop-night.jpg`, `flash-night-fading.jpg` | night, wave 35: several white; one bear caught in its fade step (flat lilac-grey) |
| `flash-boss.jpg` | the boss (Elder Treant) white for its flash |
| `flash-closeup-white.jpg`, `flash-closeup-after.jpg` | one boar up close: white, then its own colours a moment later |
| `flash-plain-performance.jpg` | Settings > Performance on: plain white, no glow |
| `flash-phone-snow.jpg`, `flash-phone-snow-2.jpg` | iPhone 17 Pro landscape (750 × 381), Snow wave 8 |

No still needed `HoldSeconds = 0.6`; it stays 0.05.

**Critique**
- **Day:** the Neon white reads as a clean, flat silhouette and doesn't blow out with the bloom. It's the brightest
  thing on screen for a moment, which is the point.
- **Night:** it pops even harder; still no halo.
- **Plain (Performance):** reads as a pale pastel. Under a coloured aura it takes that colour (lilac under the Plasma
  Pinwheel), so it is less clear than Neon. Kept as it is: Neon by default, plain only with Performance.
- **Snow (phone):** clear on the dark-blue monsters. On the pale frost monsters a flash barely changes them. Not
  changed; if it bothers in play, a warm tint for Snow (`Flash.Color`) would separate them.
- **Steady fire:** under an aura turret 3–5 of ~40 monsters in view are white in a given frame, each at most about 3
  times a second. It reads as a crowd flickering under fire, not a strobe. `Gap` stays 0.23.
- **Fade step:** the one frame of flat colour (`flash-night-fading.jpg`) lasts 0.03 s and doesn't read as a colour
  pop. `FadeSteps` stays 2.

**Ragdolls:** `ragdolls-killall.jpg` (DEBUG Kill all during heavy fire) and `ragdolls-boars.jpg`: every ragdoll in its
own colours, none white.

## 3. The walk holds and the body rocks back

Measured on the client, frame by frame, on a poked SpitterToad (hop rig), wave 74:
- during each stop the hop phase holds (speed 0) and the body joint shifts back 0.05 → 0.11–0.14 studs (Back 0.15 x
  scale 1) with a little extra pitch; the head moves 0.07–0.17 studs back along the way it faces; then it eases back
  to 0 and hops on;
- the walking rigs (Boulder Brute) hold their legs mid-step the same way (left hip held at +0.344 while stopped).

**Rigs driven by animation clips** (kits with the `Clips` attribute) only freeze their clip; the rock-back is only in
the procedural pose. No live monster uses clips: only the old kits in `ServerStorage.MonsterKitBackup` have them, and
the user asked for voxel monsters only. I tried adding the rock-back for clip rigs but took it out again, since no
monster in the game could test it.

**After a stop** the server log shows the first 1–2 frames moving fast (47–160 studs/s, 1–1.6 studs). That is the
crowd's separation push catching up on the overlap that built while the monster stood (`Separation.MaxPushSpeed`).
At Studio's 9–15 fps I couldn't tell it apart from the frame steps by eye. Worth a look in a live game at 60 fps. If
it shows as a slide, ease the push for 0.1 s after a stop.

## 4. The game still plays the same way

- Waves 15, 30, 33, 35, 40, 45, 60, 70 and 74 under fire: the horde kept coming (no frozen wall at the edge of turret
  range) and every wave ended by kills within 20–60 s. The stuck-monster clear-out needs 90 s with no change in the
  count, so it can't have fired.
- Monsters still reached and destroyed turrets (Grasslands wave 45 and 60, Snow wave 8).
- **Not checked separately:** flyers (no poke landed on a GnatSwarm) and hits during a CATACLYSM. Both are left for
  the next session that has a horde and turrets.

## 5. Cost (client, ScriptProfilerService, Grasslands, 2 Epic turrets in a 260–300 horde)

| Setting | EnemyHitReactController | per frame at Studio's fps | at 60 fps |
|---|---|---|---|
| Flash on (Neon), 296 alive | 10.6 ms a second | 1.04 ms (10 fps) | about 0.18 ms |
| Flash on (Neon), 94 alive | 9.3 ms a second | 0.65 ms (14 fps) | about 0.16 ms |
| Settings > Performance (plain, 2 a frame), 257 alive | 5.4 ms a second | 0.38 ms (14 fps) | about 0.09 ms |
| `Flash.Enabled = false` (the stop rule only), 63 alive | 1.6 ms a second | 0.11 ms (14 fps) | about 0.03 ms |

- **Where it goes (Neon):** the Heartbeat fade/restore 4.7 ms a second, the Health handlers 4.0 (paint white 2.4,
  collecting the parts once per monster 1.4), the ragdoll restore 0.8, the pose queries 0.4.
- **Verdict:** under the brief's 0.5 ms a frame at a normal frame rate, so `MaxStartsPerFrame` stays 6 and the glow
  stays on.
- **What couldn't be measured:** the render cost of Neon vs plain. Stats `RenderCPUFrameTime` / `RenderGPUFrameTime`
  read 0.01–0.02 ms in this throttled Studio window.

## 6. Settings > Performance

Player attribute `LowFx` on: monsters still flash, in plain white without the glow (`flash-plain-performance.jpg`).
Fewer start at once (the script cost halves, table above). The stop and the flinch are unchanged.

## Seen on the way (not part of this check)

`phone-snow-toasts-clipped.jpg`: on the phone two toasts sat side by side top right, and the second ran off the right
edge ("Your Pebble ... destroyed! It"). Noted in the batch report for the toast layout.
