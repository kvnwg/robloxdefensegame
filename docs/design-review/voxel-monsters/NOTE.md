# Voxel monsters for worlds 2–8

The user sent three AI concept sheets ("VOXEL MONSTERS & BOSSES", `docs/reference/voxel-monsters/sheet1-3.webp`) and asked for them as voxel monsters with simple walking, attacking and ragdoll animations. Then: "check everything and make sure it looks actually good".

Built in the cloud session (no Studio there). Every monster was checked against its sheet drawing, in walk and attack poses, and in a line-up per world at in-game scale. **Nothing has been seen in Studio yet**: lighting, the ragdoll and performance are for the PC session (its steps: `STUDIO-STEPS.md`).

## What there is

- **55 monsters** from the sheets: `tools/voxel/monsters/<name>.py`, one file each. Families share helpers in `_group_*.py`.
- **38 colour variants**: `tools/voxel/variants.py`, the same voxels in another world's colours, e.g. a tawny jackal from the wolf.
- **63 enemies of worlds 2–8** mapped to them: `tools/voxel/worlds.py`. Grasslands keeps its cube3D monsters.
- **For the game:** one Luau data module per monster (`src/ServerStorage/MapTools/VoxelMonsters/<Name>.lua`, plus `_Variants.lua`) and the Studio tool that turns them into rigged kits (`src/ServerStorage/MapTools/VoxelMonsterBuilder.lua`).

## Pipeline (`tools/voxel`)

| File | Job |
|---|---|
| `monsters/*.py` | Each monster drawn in code on a 0.25-stud voxel grid. Body-part groups use R15 names (LowerTorso, UpperTorso, Head, arms, legs, wings, Tail, ears, Antenna), each with a pivot at its joint. |
| `vox.py` | Voxel model, greedy merge into boxes per (part, colour), Luau export. |
| `kits.py` | How each monster moves: MonsterKitPrep options (Height, Bob, Stride, Swing, Glow, per-joint Anim and Chop). |
| `variants.py` | Colour variants: whole colour families moved to a new hue, keeping each colour's light and shade steps. `check()` fails the build if a base monster's colours change under a variant. |
| `build.py` | Writes the Luau data, previews, `contact-sheet.png` and `variants-sheet.png`. |
| `compare.py` | The monster next to its crop of the sheet, same angle. |
| `pose.py` | The game's procedural animation re-done in Python: rest, walk, wind-up and strike poses. |
| `lineup.py` | One picture per world: the 9 enemies at in-game size next to a 5-stud player, on the world's ground colour. |
| `worlds.py` | Writes `Kit`, `Name` and `Color` into `Data.Enemies` for worlds 2–8. |

Run from `tools/voxel`: `python build.py` (everything), `python build.py orc` (one), `python lineup.py Desert`, `python worlds.py` (patch Data.Enemies). Needs Pillow and numpy.

## In Studio

- `VoxelMonsterBuilder.Build(name)` makes the parts.
- `Builder.Kit(name)` runs `MonsterKitPrep` and stores `ServerStorage.MonsterKit.Vox<Name>`; `Builder.KitAll()` makes every monster and variant.
- **"Vox" prefix:** MonsterKitPrep destroys an existing kit with the same name. Without the prefix, the voxel Goblin, Bat and Treant would have replaced the Grasslands kits.
- `Data.Enemies.<Id>.Kit = "Vox<Name>"` picks the kit; `EnemyModels.buildKit` scales it to the enemy's `Size` (no change needed there).

## Animation (all procedural, no clips)

- **Walk:** legs swing, arms counter-swing, bipeds twist at the waist, body bobs. Bugs, crabs and spiders skitter (legs sweep about Y); wings flap; tentacles and tails sway; slimes, the mimic, scarecrow and gargoyle hop; serpents slither; ghosts and elementals hover.
- **Float rigs hover 0–0.9 studs up:** before, the hover bob went below zero and sank Size-6 bosses up to 2.7 studs into the ground (`EnemyAnimController` and `pose.py`).
- **Attack:** a 0.08 s wind-up, a strike at 0.16 s and a 0.24 s recovery (`hitCurve`). Every joint with a `Chop` swings on it, and the body lunges.
  - **Weapons held upright** (axes, staves, clubs, swords, spears, raised flame arms, the kraken's tentacles) now use a negative Chop. A forward arm swing flipped them out behind the monster. Now the weapon tips back on the wind-up and comes over and down in front on the strike. Bipeds also bend at the waist.
- **Death:** the server parks the dead model in `workspace.DyingEnemies` for half a second, with `DeathFrom` (the turret's position). `EnemyRagdollController` copies its visible parts, bone by bone, into pieces joined with ball sockets, throws them away from the shot, and fades them out. Budget: 10 ragdolls and 400 parts at once; to make room, the oldest fade out in 0.15 s instead of vanishing (`Fx.Ragdoll.EvictFade`).
- **Death puff colour:** the monster's most common visible colour (`Puff`). MonsterKitPrep's own guess counted hidden fill voxels.

## Review rounds

1. **Every monster against its sheet** (`compare.py`). Rewritten after the check:
   - Treant: a tall round crown of three leaf lobes over a low skirt, as on the sheet, built from stacked octagon slabs (about 150 boxes cheaper than true ellipsoids).
   - Storm elemental: a puffy cloud with a dark brow and a hanging gold bolt. The face is painted one voxel proud of the cloud, so the cloud behind it stays one box.
   - Wolf: long legs as on the sheet (about 1.3 times the body's height).
   - Goblin: the arms hang clear of the tunic and the head, so they read as arms.
2. **New monsters** (orc, goblin shaman, skeleton warrior and archer, slimes, bat, spider, ghost, imp, sea creatures) built by family, each checked the same way.
3. **Poses:** walk and strike for every rig (`pose.py`). Fixed:
   - Weapon arms swung backwards (see Animation).
   - Float monsters sank into the ground.
4. **Line-ups per world** (`worlds/`): every enemy at in-game size, on its world's ground. Fixed:
   - Mummy greyer, so it reads on sand.
   - Emperor scorpion black and gold, with a glowing stinger.
   - Magma boar ash grey; it was black on black basalt.
   - Willow treant bark lighter.
   - Coral colossus deeper coral.
   - Gloom bats lighter violet, with yellow eyes.
   - Hollow dread knight armour lighter.
   - Frost and sea orcs added for the Snow and Ocean tanks.

## Budgets

- **Parts:** regulars 46–104 (most 55–85; the cube3D Grasslands monsters are ~55); bosses up to ~240.
- **Shadows:** at most 300 enemies are alive. Only parts at least a fifth of the monster's height cast a shadow (`EnemyModels`, bosses keep all), so a horde keeps its shadow cost.

## Known limits

- The gargoyle hops on its plinth, as the sheet draws it.
- The kits live only in the place file. `KitAll()` rebuilds them from the data after any change.
- Not tested in Studio yet: lighting on each world, ragdolls, frame rate with a 300-monster horde.

## Images

- `contact-sheet.png`: all 55 monsters.
- `variants-sheet.png`: all 38 variants.
- `worlds/<World>.png`: the 9 enemies of each world at game scale.
- `poses/`: walk and strike poses.
- `previews/`: one picture per monster.
