# Voxel monsters: Studio steps (for the Claude Code session on the PC)

**Goal:** put the voxel monsters for worlds 2–8 into the game, rig them, and check walking, attacking and the death ragdoll in Studio, to the Design quality bar in CLAUDE.md. The cloud session built and reviewed everything it could without Studio. Seeing it in the real game is your job.

**Read first:**
- `docs/design-review/voxel-monsters/NOTE.md`: what was made, the pipeline, the review rounds.
- `docs/design-review/voxel-monsters/worlds/*.png`: each world's 9 enemies at game scale next to a player. This is what each world should look like.
- CLAUDE.md "Built so far": the **Voxel monsters for worlds 2–8** bullet.

## 1. Sync

1. Back up anything in Studio that is not in git yet: export, regenerate `tools/studio_manifest.txt`, run `python tools/verify_export.py`, commit. This keeps your Studio work safe in the merge.
2. `git pull origin claude/practical-archimedes-kd7my4`.
3. Run `python tools/verify_export.py`. Its MISMATCH and EXTRA lines are exactly the scripts the cloud session changed or added. Studio does not have them yet.

## 2. Put the scripts into Studio

Use the same paths as in `src/` (Rojo naming). Keep each script's class (`.lua` = ModuleScript).

| From `src/` | In Studio | Why |
|---|---|---|
| `ServerStorage/MapTools/VoxelMonsterBuilder.lua` | new ModuleScript in `ServerStorage.MapTools` | Builds and rigs the voxel monsters. |
| `ServerStorage/MapTools/VoxelMonsters/*.lua` | new Folder `ServerStorage.MapTools.VoxelMonsters` with one ModuleScript per file, named like the file, `_Variants` included | The monster data (generated, never edit by hand). |
| `ServerStorage/MapTools/MonsterKitPrep.lua` | replace | Per-joint options (`Joints`, `Chop`). |
| `StarterPlayer/StarterPlayerScripts/Controllers/EnemyAnimController.lua` | replace | Attack chops (`ChopAxis` for sideways arms, `ChopWind` for tentacles on the ground), skitter / sway / chomp, waist twist, float hover. |
| `StarterPlayer/StarterPlayerScripts/Controllers/EnemyRagdollController.lua` | new ModuleScript in `Controllers` | Death ragdolls (ClientMain starts it). |
| `ServerScriptService/Services/EnemyService.lua` | replace | Killed enemies are parked in `workspace.DyingEnemies` with `Dead` and `DeathFrom`. |
| `ServerScriptService/Services/TurretService.lua` | replace | Passes the turret position as the kill source. |
| `ReplicatedStorage/Shared/Data/Fx.lua` | replace | `Fx.Ragdoll`, boss card titles for the renamed bosses. |
| `ReplicatedStorage/Shared/Data/Enemies.lua` | replace | `Kit`, `Name` and `Color` for every world 2–8 enemy. |

If verify_export lists a script that is not in this table, it changed in the merge: bring it over too.

## 3. Build the kits (Edit mode, command bar)

```lua
local made = require(game.ServerStorage.MapTools.VoxelMonsterBuilder:Clone()).KitAll()
print(#made, table.concat(made, " "))
```

- **Expect:** 93 kits named `Vox…` in `ServerStorage.MonsterKit`, and no `[VoxelMonsterBuilder]` warnings in Output.
- **Unchanged:** the Grasslands kits (Goblin, Hare, Bat, Toad, Beetle, Troll, RootMonster, OrcWarlord, Treant) must still be there.
- **Save the place.** The kits live only in the place file.

## 4. Check it in play, world by world

For each of worlds 2–8: DEBUG > **Unlock worlds**, PLAY > SOLO, pick the world. Spawn each of its 9 enemies near you from the client command bar, for example `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("SpawnEnemy", "DuneScuttler 5 Spawn1")`; use 1 for bosses. The ids are in `Data.Enemies` and in `tools/voxel/worlds.py`.

- **It is the voxel model:** Output has no `[EnemyModels] kit … failed` warning, and each enemy model's `Look` attribute reads `Kit:Vox…`.
- **Size and placement:** each monster matches its line-up picture. Ground monsters stand on the ground. Ghosts, elementals, the lich and the kraken hover just above it, never in it. Flyers fly.
- **Walk:** legs swing, bugs skitter, wings flap, slimes, the mimic, the scarecrow and the gargoyle hop, serpents slither. If the feet skate badly, tune `Stride` for that monster in `tools/voxel/kits.py`.
- **Attack:** stand next to them. On each hit the attacking arm swings and the body lunges. Axes, staves, clubs, swords and spears tip back on the wind-up and come down **in front** of the monster, never behind it. The Blackwood Scarecrow grabs forward with both arms; the Stone Gargoyle mantles its wings forward and bites; the Barnacle Bulwark (mimic) snaps its lid shut; the Ink Spitter (octopus) whips its two front tentacles up. `docs/design-review/voxel-monsters/poses/<World>.png` shows what each strike should look like.
- **Death:** kill them with turrets or DEBUG > Kill all. Each breaks into tumbling pieces that fade, with a puff in its main colour. Check bosses too. Output stays clean.
- **Bosses:** aura colour, boss name card with its new title, health bar just above the head.
- **Readability:** every monster reads against the ground from the normal camera, by day and by night, on desktop and in Test > Device > iPhone.
- **Performance:** spawn a full horde, e.g. 150 of the world's swarm enemy and 150 of its basic one. Watch FPS and the MicroProfiler. If it drops below about 50 FPS, note each kit's `PartCount` attribute. Then either lower `GameConfig.Horde.MaxAlive` for that world or ask for simpler swarm monsters.

## 5. Fixing things

- **Models, colours, animation settings:** change `tools/voxel`:
  - `monsters/*.py` for shapes;
  - `variants.py` for world colours;
  - `kits.py` for Height, Stride, Bob, Swing and each joint's Anim and Chop.
- **After a change:** run `python tools/voxel/build.py` (first `pip install pillow numpy`), put the changed modules into Studio, and run `KitAll()` again.
- **Line-up check:** `python tools/voxel/lineup.py <World>` redraws a world's line-up.
- **Never hand-edit** the `VoxelMonsters` modules or the `Vox…` kits: the next build overwrites them.

## 6. Review and wrap up (Design quality bar)

- **Screenshots** into `docs/design-review/voxel-monsters/studio/`, with a short note on what you saw and changed:
  - each world's roster from the player's camera (desktop and phone);
  - a walk, an attack and a ragdoll.
- **Revisions:** at least two rounds where anything looks off.
- **Wrap up:**
  - Update CLAUDE.md where something changed. "Built so far" and Testing already have voxel-monster entries.
  - Export to `src/`, regenerate the manifest, run `python tools/verify_export.py`, commit and push.
