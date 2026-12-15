# Grasslands goes voxel (2026-12-15)

User: "i dont want any of the original mobs mixed in. only new voxel ones"

Grasslands was the last world on the original (cube3D) monsters. Every enemy in all 8 worlds now uses a voxel monster.

## Roster

| Enemy (data id) | Role | Was | Now |
|---|---|---|---|
| ThistleWalker | basic | Goblin Raider (cube3D goblin) | Goblin Raider (`VoxGoblin`) |
| DashHare | fast | Dash Hare | Wild Boar (`VoxBoar`) |
| GnatSwarm | flying swarm | Bat Swarm (cube3D bat) | Bat Swarm (`VoxBat`) |
| SpitterToad | ranged | Spitter Toad | Spitter Slime (`VoxSlimePink`) |
| ShieldBeetle | shielded | Shield Beetle (cube3D) | Shield Beetle (`VoxRhinoBeetle`) |
| BoulderBrute | tank | Boulder Brute (troll) | Grizzly Brute (`VoxCaveBear`) |
| HollowStump | boss, wave 10 | Hollow Stump (root monster) | Elder Treant (`VoxTreant`), "Ancient of the Wood" |
| ThornbackTitan | boss, wave 60 | Thornback Titan (orc) | Orc Warlord (`VoxOrcWarlord`), "Scourge of the Meadows" |
| VerdantColossus | boss, wave 100 | Verdant Colossus (treant) | Verdant Colossus (`VoxGolem`), "Heart of the Green" |

- **New kit:** `VoxOrcWarlord` is the only one. It is the base orc at boss height with a red glow (`tools/voxel/variants.py`), because the orc is a regular tank in the Snow and Ocean worlds.
- **Why these bases:** apart from the orc, the roster uses base monsters that no other world uses as drawn, so world 1 looks like its own place. Worlds 2–8 use the wolf, wasp, scorpion and the rest, mostly as colour variants.
- **Bat size:** the bats are small (Size 0.5), like the swarm flyers in the other worlds.

## Review

1. **Plaza line-up** (`01`): the six regulars, the bosses behind, and a player for scale.
   - They read as one family with the other worlds' monsters.
   - The bear is clearly the tank. The golem towers over the other two bosses, as the wave-100 boss should.
2. **On grass** (`02`): the green slime vanished into the grass; only its face showed. The pink slime (far right) pops, so the Spitter Slime is pink now.
   - The goblin is green too, but its brown clothes and hat keep it readable.
3. **Night** (`03`): the bosses' glowing eyes and runes carry them. The dark-blue beetle still reads by its shell and yellow eyes.
4. **In a run** (`04`): a crowd from one gate reaches the player.
   - Each type is easy to tell apart.
   - The boss bar shows "Elder Treant".
   - Monsters walk and swing with the procedural voxel animation.
5. **Death** (`05`): each falls apart into tumbling pieces that fade, and the boss bounty pays.
6. **Phone** (`06`, iPhone 17 Pro): the crowd still reads at phone size, behind the HUD.

## Removed

- **Old kits:** `Goblin`, `Hare`, `Bat`, `Toad`, `Beetle`, `Troll`, `RootMonster`, `OrcWarlord` and `Treant` are gone from `ServerStorage.MonsterKit`, so nothing can pick them up.
- **Copies:** their unbaked copies are still in `ServerStorage.MonsterKitBackup` until that is deleted.
- **Still in the code:** `EnemyModels` keeps its built models only as a fallback if a kit is missing. All 72 enemies have a kit, so it doesn't run.
