# Strong turrets on Grasslands: the rerun (2026-12-16)

The ask (2026-12-15): "please test all of the strong turrets. they should all be able to clear any round within grasslands increidbly fast".

## Result

All 37 Legendary-or-rarer turrets, each alone at the plaza, clear Grasslands wave 99 (900 monsters) in **27–49 s** and the wave-100 boss wave in **27–54 s**. Every wave spawned in full (900 / 901), every run ended Cleared, and the boss dies 0–26 s into wave 100 for every turret. Before this rerun's fixes the same test took 27–82 s, and some bosses lived 50–80 s.

Four bugs were found and fixed on the way (below). Times under about 27 s aren't possible for anyone: spawning 900 monsters takes about 22 s even at the rush pace, and they still have to walk in from their rifts.

## Before (2026-12-15)

One turret alone at the plaza, Grasslands wave 99 and the wave-100 boss. Before the D8 change the weakest Legendaries (Magma Mortar, Hexbolt Arbalest) never finished wave 99, and the boss stood pinned at its rift by the crowd. The change: every Legendary+ fires at least 3–6 shots a second, overkill spills to the next monster, ranges grow with rarity, bosses aren't pushed by the crowd, and a defence that kills everything near the base gets the next groups 5x sooner (`Horde.Rush`).

## What the rerun found

The first pass (all 37, the "before" columns) had the long-range turrets (Sniper, Ballista, Mortar) at 27–33 s, but every short- and mid-range turret at 38–82 s, and several bosses dying late. Four causes, each fixed and measured again:

1. **Hunting monsters froze 60–170 studs out** (`EnemyService`). A monster that switched from its gate route to hunting the player had no target until its turn among the capped hunt re-evaluations (`MaxRepathsPerFrame` 3), and stood still meanwhile. With 300 alive, up to 76% of the monsters 130–140 studs out stood still at any moment, and bosses arrived late. Now it heads for the player at once. Measured: 0.1% standing still (was up to 76%); Leviathan Maw Turret wave 99 82 s → 41 s.
2. **The rush counted monsters walking to their death** (`EnemyService:CountWithin`, `Horde.Rush.Linger` 4 s). The rush (spawn 5x sooner while fewer than 30 monsters pile up at the base) counted every monster within 60 studs, so a short-range turret held its own rush back about a third of each wave while killing everything that came close. Now only monsters that have stayed there 4 s count.
3. **"First" targeting shot stragglers** (`TurretService` progress). It ranks monsters by how far along their gate route they are, but a hunting monster kept the route position it had when the hunt began. So Laser and Rocket turrets shot monsters at the edge of their range instead of the crowd at the base, and killed few with each shot. Measured on Gravity Well Launcher: 195 shots at its full rate, 4.6 kills a shot, while 75–124 monsters stood within 60 studs of it. Now a hunting monster is ahead of every monster on a route, ordered by how close it is to the player it hunts. Gravity Well Launcher 64.6 s → 36.2 s, Prism Lancer 57.6 s → 32.7 s, Nebula Needler 51.2 s → 31.8 s.
4. **Teslas never chained** (`TurretService` fire). Every Tesla from Uncommon up has overkill hops (`Spill`), and the overkill branch came before the chain branch, so its lightning never jumped and its target missed the full hit (`PrimaryMult`). Measured: Thunder Totem sent 144 shots with no chain hit; now about 6 monsters a shot (5.7–8.2 across the 7 Teslas). Thunder Totem 54.5 s → 39.2 s.

And one targeting change for the boss wave: **"Closest" turrets aim at a boss in range first** (`TurretRoles.Balance.ClosestBossFirst`; Cannon, Tesla and Frost; their blast, chains and slow still hit the crowd round the boss). They used to shoot the small monsters in front of it: Thunder Totem's boss died 63.6 s into wave 100, Meteor Hammer's 37 s, Aurora Ice Spire's 38.7 s. Now 26.2, 22.5 and 21.7 s.

## How it was measured

- **Data:** Studio as it is. The balance hold keeps 14 files of the new balance out of Studio, but none of them changes Grasslands for turrets (checked by diff: Grasslands keeps `HealthMult` 1, `FinalBossMult` 1, growth 1.03, `BossHealthMult` 2.5; the held `WaveMath`, `RunManager` and `EnemyService` only add the monsters' hit on structures; the held `Turrets` only adds the 7 Expansion 4 turrets at the end). The wave-100 boss had 1,166,179 health, the brief's 1.17M. The fixes above went into both `src/` and Studio's held copies, so the hold is unchanged.
- **The 37 turrets:** every Legendary or rarer turret in the game, world-exclusive ones too (given with DEBUG `GiveItem`). The 7 Expansion 4 turrets are in `src/` only (balance hold) and not part of this run.
- **Each turret:** a fresh solo Grasslands run (so nothing else is placed), Auto Roll off, the turret placed at the plaza centre and the player standing 9 studs south of it. DEBUG `SetWave 99` starts wave 99. When it is cleared, wave 100 is started at once (the boss and the last horde); clearing it ends the run, and the next turret gets a new run.
- **Daytime only:** night gives Grasslands monsters x1.25 health, so the night is skipped (DEBUG `ToggleNight`) before each wave starts.
- **The player can't die** (the cutscene shield attribute is set for the test), so a run never ends early; the monsters still hunt the player as usual.
- **Times are wall-clock seconds** on the server clock, including the walk in from the rifts (240 studs out). A wave has 900 monsters (wave 100: 900 + the boss). Every wave in the table spawned in full.
- **"Now"** is the last run of each turret after all fixes: the 7 Teslas after fix 4, the Lasers, Rockets, Cannons and Frosts after fixes 3 and the boss targeting, the rest (Sniper, Ballista, Mortar, Beam: not touched by 3, 4 or the boss targeting) after fixes 1 and 2. Repeat runs of one turret differ by up to about 4 s.
- **Columns:** *Wave 99*: from its start to its last kill. *Boss dead*: seconds into wave 100 when the boss died (it walks in from its rift first). *Wave 100*: from its start to its last kill (the run clear). *Peak alive*: the most monsters alive at once in wave 99 (300 is the cap; a low peak means the turret kept up with the spawns). *Server Hz*: the lowest server heartbeat rate seen in either wave.

## Results

| Turret | Tier | Role (range) | Wave 99 before | Wave 99 now | Boss dead before | Boss dead now | Wave 100 now | Peak alive now | Server Hz (lowest) |
|---|---|---|---|---|---|---|---|---|---|
| Hexbolt Arbalest | Legendary | Ballista (132) | 33.1 s | **33.5 s** | 21.8 s | 22.8 s | 35.2 s | 188 | 29 |
| Magma Mortar | Legendary | Mortar (141) | 33.2 s | **32.4 s** | 19.9 s | 19.7 s | 36.7 s | 178 | 32 |
| Thunder Totem | Legendary | Tesla (53) | 59.1 s | **39.2 s** | 50.0 s | 26.2 s | 48.9 s | 303 | 41 |
| Lava Lance | Legendary | Beam (36) | 60.7 s | **41.6 s** | 25.6 s | 25.3 s | 41.9 s | 303 | 37 |
| Meteor Hammer | Legendary | Cannon (62) | 51.3 s | **41.6 s** | 27.6 s | 22.5 s | 44.9 s | 303 | 36 |
| Mortar Maw | Legendary | Mortar (141) | 32.8 s | **32.6 s** | 12.3 s | 12.9 s | 34.0 s | 173 | 52 |
| Cluster Rocket Rack | Legendary | Mortar (141) | 32.9 s | **32.0 s** | 11.7 s | 12.1 s | 33.0 s | 180 | 53 |
| Aurora Ice Spire | Legendary | Frost (47) | 62.2 s | **48.7 s** | 25.5 s | 21.7 s | 53.7 s | 303 | 42 |
| Prism Lancer | Legendary | Laser (103) | 59.8 s | **32.7 s** | 20.6 s | 17.8 s | 32.6 s | 195 | 52 |
| Aurora Beam Tower | Legendary | Beam (36) | 61.7 s | **42.9 s** | 24.1 s | 22.5 s | 41.8 s | 303 | 34 |
| Tidal Harpoon | Mythic | Ballista (147) | 32.9 s | **31.7 s** | 10.5 s | 10.8 s | 32.7 s | 161 | 55 |
| Mire Eel Coil | Mythic | Tesla (58) | 52.9 s | **37.2 s** | 54.0 s | 19.0 s | 36.1 s | 290 | 40 |
| Gravity Well Launcher | Mythic | Rocket (104) | 67.5 s | **36.2 s** | 14.5 s | 18.0 s | 36.3 s | 292 | 45 |
| Nebula Needler | Mythic | Laser (114) | 56.1 s | **31.8 s** | 14.1 s | 14.3 s | 31.4 s | 182 | 55 |
| Storm Spire | Mythic | Tesla (58) | 59.5 s | **36.4 s** | 57.5 s | 18.8 s | 36.7 s | 298 | 43 |
| Kraken Cannon | Mythic | Cannon (68) | 44.2 s | **37.4 s** | 20.6 s | 18.2 s | 37.8 s | 303 | 38 |
| Frozen Orbit Ring | Mythic | Frost (51) | 54.8 s | **41.1 s** | 19.8 s | 21.0 s | 41.0 s | 303 | 40 |
| Frozen Time Clock | Mythic | Frost (51) | 54.8 s | **40.4 s** | 29.9 s | 20.6 s | 40.4 s | 303 | 39 |
| Cinderstorm Battery | Mythic | Mortar (158) | 32.3 s | **32.5 s** | 8.4 s | 8.4 s | 31.9 s | 155 | 57 |
| Soulfire Brazier | Divine | Beam (42) | 67.1 s | **39.9 s** | 63.8 s | 21.4 s | 39.6 s | 303 | 36 |
| Solar Flare Array | Divine | Mortar (174) | 30.4 s | **30.8 s** | 7.6 s | 7.7 s | 30.4 s | 116 | 58 |
| Leviathan Maw Turret | Divine | Beam (42) | 82.0 s | **41.1 s** | 78.5 s | 21.0 s | 40.0 s | 303 | 38 |
| Phantom Brazier Gun | Divine | Beam (42) | 55.7 s | **40.7 s** | 48.9 s | 21.2 s | 39.6 s | 303 | 34 |
| Tempest Choir | Divine | Tesla (62) | 46.5 s | **33.9 s** | 20.3 s | 19.3 s | 35.1 s | 251 | 45 |
| Dawn Choir Lance | Divine | Sniper (266) | 27.7 s | **28.0 s** | 0.1 s | 0.1 s | 28.6 s | 37 | 60 |
| Cyclone Piercer | Celestial | Tesla (66) | 43.4 s | **34.5 s** | 18.1 s | 16.0 s | 34.4 s | 240 | 49 |
| Gale Warden Ballista | Celestial | Ballista (178) | 29.7 s | **30.4 s** | 6.4 s | 6.4 s | 30.3 s | 113 | 58 |
| Starfall Battery | Celestial | Mortar (191) | 28.5 s | **29.5 s** | 6.0 s | 5.7 s | 29.5 s | 82 | 59 |
| Constellation Cannon | Celestial | Rocket (123) | 43.3 s | **31.5 s** | 12.8 s | 13.7 s | 31.5 s | 175 | 56 |
| Wraith Chime Tower | Celestial | Tesla (66) | 41.3 s | **34.4 s** | 19.8 s | 17.7 s | 32.6 s | 232 | 48 |
| Zephyr Halo Cannon | Cosmic | Beam (47) | 50.8 s | **39.5 s** | 20.3 s | 20.6 s | 40.1 s | 303 | 39 |
| Event Horizon Emitter | Cosmic | Beam (47) | 51.1 s | **38.9 s** | 20.5 s | 20.5 s | 39.1 s | 303 | 38 |
| Dark Matter Driver | Cosmic | Sniper (323) | 27.4 s | **27.1 s** | 0.1 s | 0.0 s | 27.1 s | 26 | 60 |
| Quasar Spire | Cosmic | Tesla (71) | 38.2 s | **33.7 s** | 41.1 s | 18.6 s | 34.0 s | 218 | 48 |
| Omega Paradox Engine | Infinite | Beam (49) | 49.1 s | **37.7 s** | 20.5 s | 20.7 s | 39.0 s | 303 | 43 |
| Singularity Prism | Infinite | Beam (49) | 49.5 s | **38.0 s** | 20.2 s | 20.0 s | 39.8 s | 302 | 39 |
| The Last Shot | Infinite | Sniper (352) | 27.2 s | **26.8 s** | 0.1 s | 0.1 s | 26.8 s | 24 | 60 |

Against the balance model (BRIEF 3f), which counts only the seconds of damage, not the walk in:

| Tier | Fastest wave 99 | Slowest wave 99 | Model, slowest (seconds of damage only) |
|---|---|---|---|
| Legendary | 32.0 s (Cluster Rocket Rack) | 48.7 s (Aurora Ice Spire) | 28 s |
| Mythic | 31.7 s (Tidal Harpoon) | 41.1 s (Frozen Orbit Ring) | 20 s |
| Divine | 28.0 s (Dawn Choir Lance) | 41.1 s (Leviathan Maw Turret) | 16 s |
| Celestial | 29.5 s (Starfall Battery) | 34.5 s (Cyclone Piercer) | 7 s |
| Cosmic | 27.1 s (Dark Matter Driver) | 39.5 s (Zephyr Halo Cannon) | 11 s |
| Infinite | 26.8 s (The Last Shot) | 38.0 s (Singularity Prism) | 3 s |

## Expansion 4 turrets (2026-12-17)

The balance model added 7 turrets (balance BRIEF 3f). Same test on the PC (one turret at the plaza, Grasslands wave 99, then the wave-100 boss wave; the player shielded; daytime), with each turret's own look (`Util.TurretDesigns` variants, `docs/design-review/balance/items/`). All 7 clear both waves, in line with their roles above: none is far slower than its tier.

| Turret | Tier | Role (range) | Wave 99 | Boss dead (s into wave 100) | Wave 100 | Peak alive |
|---|---|---|---|---|---|---|
| Thunderforge Railgun | Mythic | Sniper (238) | **28.6 s** | 0.4 s | 27.8 s | 48 |
| Starbinder Arbalest | Divine | Ballista (162) | **30.2 s** | 9.0 s | 30.7 s | 136 |
| Seraphfall Mortar | Divine | Mortar (174) | **30.6 s** | 6.6 s | 31.3 s | 119 |
| Comet Tail Prism | Celestial | Beam (44) | **39.8 s** | 20.2 s | 39.8 s | 303 |
| Aurora Halo Lance | Celestial | Sniper (295) | **27.2 s** | under 1 s (dead before its boss bar showed) | 27.7 s | 29 |
| Supernova Howitzer | Cosmic | Cannon (85) | **32.6 s** | 16.0 s | 33.2 s | 228 |
| Starstorm Coil | Cosmic | Tesla (71) | **32.8 s** | 19.0 s | 32.9 s | 211 |

- **Slowest:** Comet Tail Prism (39.8 s), a Beam: the other Beams took 37.7–42.9 s, because the horde has to walk in to its 44 studs (see below). The long-range ones (Sniper, Ballista, Mortar) sit at the spawn pace, 27–31 s.
- **The other 37 weren't run again:** since their rerun (2026-12-16, on today's 900-monster waves) the balance commits only added turrets and changed the other worlds' monsters and the hits on structures; Grasslands is pinned (`tools/balance/targets.json`) and no turret number changed.

## What limits the rest

- **Long range (Sniper, Ballista, Mortar, 27–34 s):** they kill monsters near their rifts as fast as they spawn, so the spawn pace sets the time (`Horde.SpawnInterval`, the rush pace). Peaks stay at 24–190 alive.
- **Short range (Beam 36–49 studs, Frost, Cannon, Tesla, 34–49 s):** they kill everything that reaches their range at once (a ring of monsters dies at its edge, `phantom-brazier-gun-wave99-after-fix.jpg`), so the time is how fast 900 monsters can walk ~200 studs in while at most 300 are alive (`Horde.MaxAlive`). Peaks sit at the 300 cap. Faster would need monsters to walk in faster while the rush is on (`Horde.Rush.FarSpeedMult`, 2 now) or a higher cap.
- **Flag: Aurora Ice Spire (Legendary Frost), 48.7 s, the slowest.** The Frost role hits softest by design (`DpsMult` 0.35) and slows every monster it splashes by 45%, which also slows the walk in. Its first after-fix run was 43.7 s.
- **Server rate:** the lowest heartbeat with 300 monsters alive was 29–45 Hz (the Studio play server on this PC); long-range turrets keep it near 60.

## Screenshots

- `hexbolt-arbalest-wave99-cleared.jpg`, `lava-lance-wave99.jpg`, `dawn-choir-lance-wave99.jpg`, `the-last-shot-wave99.jpg`: the first pass.
- `leviathan-maw-wave99-before-fix.jpg`: the frozen band of hunters 60–170 studs out (fix 1).
- `phantom-brazier-gun-wave99-after-fix.jpg`: after fixes 1 and 2, the crowd dies at the edge of the Beam's range.
- `thunder-totem-wave99-chains.jpg`: after fix 4, a Legendary Tesla cutting the crowd down at the plaza.
