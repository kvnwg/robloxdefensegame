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
| `variants.py` | Colour variants: whole colour families moved to a new hue, keeping each colour's light and shade steps. `check()` fails the build if a base monster's colours change under a variant; `python variants.py` also prints `audit()`, the colours a variant may have missed. |
| `build.py` | Writes the Luau data, previews, `contact-sheet.png` and `variants-sheet.png`. |
| `compare.py` | The monster next to its crop of the sheet, same angle. |
| `pose.py` | The game's procedural animation re-done in Python: rest, walk, wind-up and strike poses (`--worlds` writes the per-world sheets). |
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
- **Float rigs hover 0.2–0.65 studs × Size up** (`FLOAT_LIFT`): before, the hover bob went below zero and sank Size-6 bosses up to 2.7 studs into the ground (`EnemyAnimController` and `pose.py`); now ghosts visibly float.
- **Attack:** a 0.08 s wind-up, a strike at 0.16 s and a 0.24 s recovery (`hitCurve`). Every joint with a `Chop` swings on it, and the body lunges.
  - **Weapons held upright** (axes, staves, clubs, swords, spears, raised flame arms, the kraken's tentacles) now use a negative Chop. A forward arm swing flipped them out behind the monster. Now the weapon tips back on the wind-up and comes over and down in front on the strike. Bipeds also bend at the waist.
  - **Long and hopping bodies tip less** on the lunge (`LungePitch` in `kits.py`; the game's default is 0.32): hoppers 0.1, the dragon and the fire ant 0.08, beetles and serpents 0.12, scorpions 0.15, the boar 0.2, the rat 0.25. With the default, a long body drove its head and claws into the ground.
  - **Arms held out to the sides** (the scarecrow's) swing about Y instead (`ChopAxis`), so both come forward in a grab.
  - **Limbs lying on the ground** (the octopus's tentacles) skip the wind-up (`ChopWind` 0), so they never draw back into the ground.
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
5. **Last check** (every monster again, at max effort):
   - **Ground test:** every walk and strike pose measured against the feet at rest. No strike goes more than about one voxel (0.25 stud × Size) under the ground now. Before, long bodies dug in on the lunge: fire ant 7 voxels, dragon 3.7, rhino beetle 3.1, slime king 3.0, gargoyle 2.9, boar 2.4 (fixed with `LungePitch`, see Animation).
   - **Skeleton warrior:** its upright sword swung out behind it (Chop 2.0). It uses the weapon chop now, and the blade reaches the helmet brim as on the sheet.
   - **Spider:** the side legs step out diagonally, as on the sheet; they went straight down.
   - **Gargoyle:** it was 12.8 studs, as tall as some bosses; now 10.4 (`Height` 6.5).
   - **Sun wisp** (GhostSun): recoloured for the reworked ghost. Its colour keys were stale, so `variants.check()` failed.
   - **Slime toppers wobble** as they hop. Their kits named an "Antenna" joint the slimes don't have; it is the Head now.
   - **Fire ant:** its head swings less on the strike (Chop −0.15), so the jaws stay above the ground.
   - **Strike sheets per world** (`poses/<World>.png`, `python pose.py --worlds`): each enemy at rest, mid-stride, winding up and striking. Four attacks read wrong:
     - The Blackwood Scarecrow boss holds its arms straight out on the cross-beam, so a chop about X only rolled them. Its arms now grab forward about Y (new joint option `ChopAxis`, read by `EnemyAnimController`), its head dips and it leans in.
     - The Stone Gargoyle only tipped a little. On a hit its wings now mantle forward and its head bites.
     - The mimic's lid flung open on the strike (the Chop had the wrong sign). Now it gapes wider in the wind-up and snaps shut on the hit.
     - The octopus only lifted the tips of its two front tentacles; the side tentacles rolled on the spot, and their back edges dipped under the ground. Now the arm pivots sit behind both arm tentacles, the front pair whips up on the hit, and they skip the wind-up (`ChopWind`).
   - **Octopus** (Ink Spitter): its head was a straight-sided barrel with small eyes. Now it is an egg with a light cap, big goggle eyes either side of a nose ridge, and tentacles that arch, wave and curl up at the tips, as on the sheet (69 → 94 parts).
   - **Ink octopus colours:** its tentacles kept two gold shades, because the variant's colour family missed them. A new audit lists, for every variant, the base colours it leaves alone that sit close in hue to one it recolours. The rest are meant to stay (bone, horns, teeth, wood, gold trim, eyes).
   - **Kraken** (Tide Leviathan, the Ocean's last boss): rebuilt from its blocky first pass. It has a tall egg mantle with a dark band and pale spots, big gold-ringed eyes low on the front, and two thick tentacle arches beside the mantle with round tops. The ground tentacles curl up at the tips, with pink undersides. It is now 245 parts (314 during the rework). On a hit the arches slam forward and down. The ground tentacles sway about Y, so their tips never go into the ground. Still short of the sheet: the base reads as a mat of square tentacles, not long round ones splaying out, and the sheet's diagonal centre hook is missing (diagonal tentacles cost too many parts).
   - **Ragdoll budget:** the oldest ragdoll fades out in 0.15 s to make room, instead of vanishing.
   - **Rebuilt everything** at the end. The data modules in git dated from before the kit export (some had no `Kit` or `Neon`), and `Data.Enemies` had no `Kit` fields yet. Both are current now, and every one of the 63 enemies names one of the 93 kits.
   - **Boss titles** (`Fx.BossCard.Titles`) checked against the monsters they now are. Five changed with their new names: Sunscorched Minotaur "Bull of the Burning Sands", Glacier Giant "Walker of the Endless Ice", Mire Queen "Queen of the Mire Swarm", Dread Knight "Oathbreaker of the Hollow" and Blackwood Scarecrow "Watcher of the Dead Fields".

## Budgets

- **Parts:** regulars 46–104 (most 55–85; the cube3D Grasslands monsters are ~55; the octopus is 94); bosses up to 245 (the kraken).
- **Shadows:** at most 300 enemies are alive. Only parts at least a fifth of the monster's height cast a shadow (`EnemyModels`, bosses keep all), so a horde keeps its shadow cost.

## Known limits

- The gargoyle hops on its plinth, as the sheet draws it.
- The kits live only in the place file. `KitAll()` rebuilds them from the data after any change.
- Not tested in Studio yet: lighting on each world, ragdolls, frame rate with a 300-monster horde.

## Images

- `contact-sheet.png`: all 55 monsters.
- `variants-sheet.png`: all 38 variants.
- `worlds/<World>.png`: the 9 enemies of each world at game scale.
- `poses/<World>.png`: each world's enemies at rest, walking, winding up and striking (side and three-quarter views).
- `previews/`: one picture per monster.
