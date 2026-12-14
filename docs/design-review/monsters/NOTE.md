# Monster overhaul: Grasslands (2026-12-14)

Plan: `PLAN.md`. All nine Grasslands monsters are now real creature models from one Creator Store family (cube3D).
They run, walk, idle and attack with full-body R15 animations. Worlds 2–8 still use the built models (see "Next").

## What was built
- **Source.** The cube3D monsters are ProceduralModels. Put into the place, they try to regenerate, fail ("Error loading
  Generator module") and show an "OOF!" placeholder. Loaded unparented with `game:GetObjects`, they keep their saved
  geometry: unions, parts and wedges grouped by body part. No third-party code runs.
- **Baking.** `MapTools.MonsterKitPrep` bakes one into `ServerStorage.MonsterKit.<Name>`, without ever parenting the
  ProceduralModel:
  - Each body-part group gets an invisible bone at its pivot.
  - Bones are joined by R15-named Motor6Ds under a HumanoidRootPart.
  - An AnimationController + Animator is added.
  - The model is scaled to a set height, with feet at y = 0, facing −Z.
- **Animation.** The rigs use Roblox's own R15 animation packs, so the motion is hand-animated and smooth, not
  procedural wobble:

  | Monster (enemy id) | Kit | Pack | Attack |
  |---|---|---|---|
  | Goblin Raider (ThistleWalker) | Goblin | Ninja (fast forward lean) | slash |
  | Dash Hare | Hare | Werewolf (hunched beast run) | slash |
  | Bat Swarm (GnatSwarm) | Bat | procedural flap + hover | swoop |
  | Spitter Toad | Toad | procedural hop | lunge |
  | Shield Beetle | Beetle | Knight (march with spear and shield) | lunge, slash |
  | Boulder Brute | Troll | Default (heavy run) | club slash |
  | Hollow Stump (boss) | RootMonster | Zombie (shamble) | slash |
  | Thornback Titan (boss) | OrcWarlord | Knight | slash, lunge |
  | Verdant Colossus (boss) | Treant | Robot (stiff giant steps) | slash |

  - Clip speed follows the monster's real speed: `WalkRef` / `RunRef`, scaled with size, so feet don't slide.
  - `EnemyAnimController` plays clips on the nearest 60 monsters within 150 studs.
- **Rejected candidates:**
  - Moss Creature: weak silhouette.
  - Cyclops: too cute next to the goblins.
  - Yeti: kept for the Snow world.
  - Monster Tree: no limbs to animate.
  - Tree Golem and Cairn Creature: single meshes with realistic textures that clash with the stylized world.

## Review
| Shot | What it shows |
|---|---|
| `01-horde-on-the-farm-road.jpg` | A mixed wave coming down the north road: goblins, bats, hares, beetles, trolls |
| `02-thornback-titan-boss.jpg` | The Titan boss striding down the road, toads hopping past the camera |
| `03-phone-iphone17pro.jpg` | The same horde on an iPhone 17 Pro: each type reads by silhouette |
| `04-goblin-and-hare-running.jpg` | Goblin mid-stride (arms pumping), the hare's hunched run behind it |
| `05-toad-beetle-troll.jpg` | Toad hop, beetle spear march, troll with club |
| `06-bosses-root-monster-and-titan.jpg` | Root Monster (15 studs) and Titan (20 studs) at 80 studs away |
| `07-bat-flight-contact-sheet.jpg` | Bat flapping and bobbing over 8 s |
| `08-march-and-attack-contact-sheet.jpg` | Walk, stop, attack, walk back for toad / beetle / troll |
| `09-beetles-and-trolls-after-shadow-trim.jpg` | Final: beetles and trolls with the reduced shadows still grounded |

### Critique rounds
1. **Round 1:**
   - The Goblin baked 12.6 studs tall: a rotated first part set the bake model's pivot, so height was measured along Z.
     Fixed with an upright pivot.
   - Run clips played too fast on the slow monsters and too slow on the hare. Roblox's run is made for 16 studs/s on a
     5-stud character, so a separate `RunRef` (3 × height) was added; feet now match the ground speed.
   - The server's old ground bob made kit monsters hop on top of their walk cycle; kit monsters no longer get it.
2. **Round 2:**
   - At the player camera the horde reads well, and every type has its own silhouette.
   - All 55 parts of every monster cast shadows. With 300 monsters that's about 16,000 shadow casters, too many for a
     phone. Now only parts at least a fifth of the monster's height cast shadows: 7–20 per monster, and bosses keep all
     of theirs. Shot 09 shows the shadows still ground them.

### Performance (Studio, desktop)
- A wave-14 horde of 288 monsters: the server heartbeat stayed at 15–24 ms (40–60 Hz) and physics at 0.4–0.7 ms.
- Each kit monster is about 55 visible parts, 2–3x the old built models. That is the price of the detail. The shadow trim
  and the 60-clip animation cap keep it in budget. It still needs a check on a real phone after publishing.

## Next
- Worlds 2–8: the same family has candidates (Yeti for Snow, Volcanic Golem 133689734948731 for Volcano, Specter and
  Phantom for Haunted Forest, Sea Serpent and Fish-person for Ocean, Scorpion for Desert).
- Boss presence: the bosses have their glow light but no ground aura yet. Worth adding a slow ring under them.
