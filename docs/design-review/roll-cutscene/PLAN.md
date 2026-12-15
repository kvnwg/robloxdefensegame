# Rare-pull cutscenes: build plan (2026-12-15)

Brief: `BRIEF.md`. Fix-list line: "the most dramatic animation u can think of 1 in 1000, and then a even crazier one for 1 in 10 000".

## What exists and what is reused
- `RevealController.cutscene` (old): zooms the slot to the centre, `PlanBuildup` + `BuildupScene` (dim, rays, "?" orb,
  tier ladder, heartbeats, duck, riser), then a burst card for `Burst.Hold`. Kept for nothing now: the two new
  cutscenes replace it from `CutsceneAt`. `PlanBuildup` stays for the slot's own small pulls.
- Reused as they are: `RevealController.Flash`, `Particles`, `PlayTierFx`, `InfiniteTear`, `Hexagon`, `Gem`;
  `RarityText.Apply`; `CameraShakeController.Shake`; `HapticController.Play`; `AudioController.PlayReveal` (tier
  sound); `UIKit` tokens (Display = Montserrat Heavy, Ink, Gold, tier colours); `ItemModels.Build` for the 3D item.
- The ticker (`spinThen`) now also runs before cutscene pulls, but short (`Surge.Jam.Ticks` 4) and it never lands:
  the cutscene takes over on its last tick (the Jam).

## New pieces
| Where | What |
|---|---|
| `Shared.Util.PullMoment` | `Plan(odds)` → kind (Surge / Cataclysm / nil), every beat time, total length, Ritual length and beat count (log-scaled 1 in 10K → 1 in 1B), the ribbon text. Read by the server (shield, freeze, knockback, pillar, Auto Roll pause) and the client, so both agree. |
| `Data.RollPresentation.Surge / Cataclysm / Banners` | every time, size, count, colour rule, sound, volume, haptic. |
| `Data.GameConfig.Reveal.Moment` | `ShieldPad`, `FreezeRadius` 80, `KnockbackStuds` 25, `StunSeconds` 1.5, `PillarLinger` 4, `TickerLead`. |
| `Controllers.PullCutscene` | `Surge(result, ctx)`, `Cataclysm(result, ctx)`; the world pillar for everyone (`Announce "PullPillar"`); pale Highlights on frozen enemies (model attribute `Frozen`, nearest 24: Roblox draws at most 31 Highlights). |
| `AudioController` | a **Moment** bus for cutscene sounds (`Bus = "Moment"` in `Audio.Sfx`), and gates on the game's own sound: `Moment{ Music, World, Muffle, Tape }` (music volume, world-sfx volume, low-pass Hz, tape speed) and `MomentReset`. The game's music and sounds can be muffled, tape-stopped or cut while the cutscene still plays. |
| `RollService` | `giveItem` split out of `Roll`; `ForcePull(player, odds, rarity)`; shield / freeze / pillar per plan; pause = plan length + lead + 0.6. |
| `EnemyService` | `Freeze(center, radius, until)`, `Knockback(center, radius, studs, stun)`: frozen and stunned monsters don't move or attack; the push slides them over 0.35 s. |
| `CombatService` / character | an invisible ForceField `PullShield` while `PullShieldUntil` lasts (every damage path uses `TakeDamage`). |
| HUD | player attribute `CutsceneUp`: the roll bar slides down (as for a menu, no menu sound), the hotbar hides; `HudHidden` (previous value kept) hides the wave card and rail. Other ScreenGuis are held off as focus mode does, and `RollUI` too until the Return, so the showcase ViewportFrame is the only one drawing (it then redraws every frame; see the ViewportFrame note in CLAUDE.md). |
| DEBUG | "Pull 1K / 10K / 1M / 1B" buttons → `DebugRequest("ForcePull", odds)`; attribute `CutsceneTimeScale` (0.1 = 10× slower) and `CutsceneHoldAt` (seconds: freeze there) on the LocalPlayer for screenshots. |

## SURGE (1 in 1K – 9,999), 4.6 s from the Jam
| t | Beat | Picture | Sound | Feel |
|---|---|---|---|---|
| 0.00 | Jam 0.35 | the 4th ticker card stops dead and judders (±3 px, 0.2 s); the gem rim flashes white; red and cyan copies of the gem and name shiver 2 px apart for 0.1 s; own ColorCorrection to Saturation −0.6, Brightness −0.1 over 0.3 s | `Jam` (PSE lever clunk); game music muffled (low-pass 700 Hz, 0.55) | `Jam` thump |
| 0.35 | Lift-off 0.35 | the slot glides to the centre at 2.2×; HUD away; letterbox 8% top and bottom; soft vignette (two bell-curve edge gradients); FOV −8 | `LiftWhoosh` | |
| 0.70 | Climb 1.9 | the gem gives way to the orb with "?"; 4 beats at 0.70, 1.25, 1.75, 2.20: orb punch 12%, a ring in the current colour, screen dips darker, small FOV kick; odds counter under the orb: 1 in 2 → 40 → 300 → "1,000+" with the last digits scrambling; the orb climbs one tier a beat to the real tier (never above) | heartbeat louder each beat, riser ending on the Break; world sound down to 0.35 | `Heartbeat` each |
| 2.60 | Held Breath 0.3 | rings implode into the orb, the orb shrinks to a white point, screen 90% black | **everything cut** (music 0, world 0, riser stopped) | nothing |
| 2.90 | Break 0.25 | one frame white, then the tier colour; a tier-colour shockwave ring past the edges; ~60 shards and sparks (a few big, soft, flying past); god rays start turning; shake 0.45 s; FOV +6 then back; saturation +0.25 then 0 | `BigBoom` + tier sound + `ChoirSwell`; world sound back | `Burst` |
| 3.15 | Showcase 1.0 | the live 3D item rises out of the light on its tier gem (38% of the screen height), one fast spin then a slow turn; "HUGE PULL!" ribbon slams in (gold, ink stroke, shine sweep); the name stamps in letter by letter, 25 ms apart, each dropping with a puff; tier name in `RarityText`; "1 in N" slams in at −10° with a ring; mutation and trait chips pop last | `LetterThud` (throttled), `Stamp` | light ticks |
| 4.15 | Return 0.45 | the card shrinks to a star that streaks with a tier-colour trail into TURRETS or STRUCTURES, which bursts; letterbox out; HUD back (staggered 0.05 s); colour and FOV back; sparkles drift down | `StarWhoosh`; music back with a swell | `Light` |

Tap to skip from 1.0 s: straight to the Break, then a 0.9 s Showcase and the Return.

## CATACLYSM (1 in 10K+), 9.3 s at 1 in 10K
| t | Beat | Picture | Sound | Server |
|---|---|---|---|---|
| 0.00 | The Lie 2.6 | exactly the SURGE's Jam, Lift-off and Climb | same | shield on |
| 2.60 | Fracture 0.5 | the orb flares and cracks; a jagged crack runs from the orb to the screen edges; everything judders then freezes 0.15 s; the counter rolls on to "1 in 10,000+", digits turning tier-coloured and glitching | `GlassCrack`; music **tape-stops** (speed → 0.05 over 0.6 s, then silent) | |
| 3.10 | Blackout 0.5 | almost black, only the cracked orb glows | `SubDrone` starts | enemies within 80 studs freeze (`Frozen`, grey Highlights) |
| 3.60 | Ritual 2.4 → 5 | the camera whips up and back to a high three-quarter view and orbits slowly (kept out of terrain, roofs in the way faded locally); three segmented ground rings draw one after another and turn in alternate directions; a light column rises into the sky (everyone sees it); the cracked orb hangs high on screen; 5 → 8 beats: rings pulse, the pillar flares, lightning crawls along the screen cracks, the camera kicks closer, the colour steps up a tier (teases may flicker above it) | drone, riser, heartbeats, choir building | |
| 6.00 | Implosion 0.5 | pillar sucks to a thread, rings collapse into the player, orb to a point, all black | silence + faint `Ringing` | |
| 6.50 | SHATTER 0.3 | ~30 glass shards (dark glass, white edges) fly out and fall, revealing the world in full colour; double flash white → tier; the pillar bursts into a dome shockwave across the map; strongest shake and FOV kick | `BigBoom` ×2, `GlassShatter`, `ChoirSwell`, tier sound | push 25 studs + 1.5 s stun (bosses half), no damage |
| 6.80 | Coronation 1.9 | a 3× copy of the real model builds itself above the player in 0.8 s (parts fly in from the ring and lock), then turns with a halo and orbiting sparkles; camera arcs low, looking up; "INSANE PULL!" ribbon; the name crashes in letter by letter; tier name; "1 in N" stamp with a firework ring; "with xN Luck"; confetti | `LetterThud`, `Stamp` | |
| 8.70 | Return 0.6 | the giant model collapses to a star that streaks into its button while the camera glides back; HUD, letterbox and colour back | music tape-starts (0.2 → 1) with a swell | shield ends; pillar lingers 4 s for everyone |

Rarer: Ritual 2.4 → 5 s and 5 → 8 beats (log-scaled to 1 in 1B), more teases, bigger dome and confetti; ribbon
HUGE (1K) → INSANE (10K) → UNREAL (1M) → GODLY (1B). Infinite keeps its reality tear (rainbow showing through the
shatter). Skip only from the Shatter (jumps to the Return).

## Settings and cleanup
- Camera shake off: no shakes, no FOV kicks. Vibration off: no haptics (HapticController already checks). LowFx: half
  the shards / sparks / confetti, no lightning crawl, a pillar without the outer glow.
- Skip Reveals "1 in 10K": the SURGE becomes a normal pop; the CATACLYSM still plays.
- One `cleanup()` per cutscene: camera type / subject / CFrame / FOV, own ColorCorrection, music and world gates,
  HUD attributes, held guis, controls, Highlights (client) and world parts. Runs on finish, skip, death, run end,
  character removed, and a watchdog at length + 2 s.
- Movement off during the CATACLYSM only (PlayerModule controls).

## Sounds (all free, Roblox-licensed libraries)
| Name | Asset |
|---|---|
| Jam | Lever Mechanism Crank Clicks Big Metal Clunk 4 (PSE) 9125626478 |
| GlassCrack | Ice Crackle Large Block Cracks 1 (PSE) 9114858583 |
| GlassShatter | glass_shatter_01 118987440163311 (already ChainShatter) |
| SubDrone | Synth Drone Deep Pulsing Sub Rumble Fast 1 (PSE) 9119806932 |
| Ringing | Heavenly Presence High Frequency Feedback Stings 10 (PSE) 9125604415 |
| ChoirSwell | Drama Sting 7, choir (APM) 1846902441 |
| BigBoom | SUB BOOM 01 (APM) 9043342211 + BOOM-Mid Boom 04 (APM, already BossStingerHit) |
| Stamp | Date Stamp Big Office Impact Good Squeak 2 (PSE) 9114026047 |
| LetterThud | Table Impact Drop (PSE, already Place), higher and quiet |
| StarWhoosh / LiftWhoosh | the roll whooshes already in the game |

Each is checked in Studio by playing it through an `AudioAnalyzer` (loads, plays, where its peak is).
