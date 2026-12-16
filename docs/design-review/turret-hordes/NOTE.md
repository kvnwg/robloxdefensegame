# Strong turrets on Grasslands: the rerun (2026-12-16)

The ask (2026-12-15): "please test all of the strong turrets. they should all be able to clear any round within grasslands increidbly fast".

## Before (2026-12-15)

One turret alone at the plaza, Grasslands wave 99 and the wave-100 boss. Before the D8 change the weakest Legendaries (Magma Mortar, Hexbolt Arbalest) never finished wave 99, and the boss stood pinned at its rift by the crowd. The change: every Legendary+ fires at least 3–6 shots a second, overkill spills to the next monster, ranges grow with rarity, bosses aren't pushed by the crowd, and a defence that kills everything near the base gets the next groups 5x sooner (`Horde.Rush`).

## How it was measured

- **Data:** Studio as it is. The balance hold keeps 14 files of the new balance out of Studio, but none of them changes Grasslands for turrets (checked by diff: Grasslands keeps `HealthMult` 1, `FinalBossMult` 1, growth 1.03, `BossHealthMult` 2.5; the held `WaveMath`, `RunManager` and `EnemyService` only add the monsters' hit on structures; the held `Turrets` only adds the 7 Expansion 4 turrets at the end). The wave-100 boss had 1,166,179 health, the brief's 1.17M.
- **The 37 turrets:** every Legendary or rarer turret in the game, world-exclusive ones too (given with DEBUG `GiveItem`). The 7 Expansion 4 turrets are in `src/` only (balance hold) and not part of this run.
- **Each turret:** a fresh solo Grasslands run (so nothing else is placed), Auto Roll off, the turret placed at the plaza centre and the player standing 9 studs south of it. DEBUG `SetWave 99` starts wave 99. When it is cleared, wave 100 is started at once (the boss and the last horde); clearing it ends the run, and the next turret gets a new run.
- **Daytime only:** night gives Grasslands monsters x1.25 health, so the night is skipped (DEBUG `ToggleNight`) before each wave starts.
- **The player can't die** (the cutscene shield attribute is set for the test), so a run never ends early; the monsters still hunt the player as usual.
- **Times are wall-clock seconds** on the server clock, including the walk in from the rifts (240 studs out). A wave has 900 monsters (wave 100: 900 + the boss). Spawning stops after 60 s on wave 99 (`MaxWaveSeconds`) but goes on for the last wave, so the number spawned is logged too: a weak turret can't look fast by facing a smaller wave.
- **Columns:**
  - *Wave 99*: from the start of wave 99 to its last kill.
  - *Spawned*: monsters that spawned in wave 99 (900 = the full wave).
  - *Peak alive*: the most monsters alive at once (a low peak means the turret kept up with the spawns).
  - *Boss hit at*: seconds into wave 100 when the boss first lost health (it walks in from its rift).
  - *Boss kill*: seconds from that first hit to its death.
  - *Wave 100*: from its start to its last kill (the run clear).
- **Server rate:** the lowest server heartbeat rate seen in each wave is logged; under 30 would make times longer than they are in a live server.
