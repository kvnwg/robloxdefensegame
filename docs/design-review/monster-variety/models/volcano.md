# Volcano: the new monster models

The user's ask (`docs/FIXES.md`, 2026-12-18): "also i need more monster variance, playing against the same monsters for 100 rounds is so boring". This note covers the Volcano's part of it: the 13 kits that `docs/design-review/monster-variety/PLAN.md` gives world 5. There are 7 new regular monsters and 6 new bosses. They are drawn in code with `tools/voxel` and reviewed in renders. They have not been seen in Studio yet; the PC session builds them there.

## Images
- `volcano-previews.png`: the 13 kits close up. Regulars are on top, bosses below.
- `volcano-new.png`: the new regulars at their in-game size, next to a 5-stud player and the Volcano's first cast, on the lit red-brown ground Studio shows. `volcano-new-basalt.png` is the same on the map's dark basalt rock.
- `volcano-bosses.png` and `volcano-bosses-basalt.png`: the new bosses at in-game size, next to the Magma Drake, the Caldera Tyrant and the Inferno Titan.
- `volcano-poses-regulars.png` and `volcano-poses-bosses.png`: rest, walk, wind-up and strike, using the game's joint math (`tools/voxel/pose.py`).

## The kits
"In game" is the kit's height times its `Size` in `Data.Enemies`.

### Regular monsters

| Kit | Monster (power) | Made from | Look | In game | Parts |
|---|---|---|---|---|---|
| VoxSerpentLava | Lava Wyrm (Burrow) | new base `serpent_lava` (the serpent) | Basalt-black coils with lava glowing in the gaps between the coil tiers and down the back of the neck. A molten red belly and jaw, short obsidian horns and a glowing mouth. | Size 0.9, 4.0 studs | 90 |
| VoxSkeletonMageAsh | Ash Acolyte (Heal) | colour variant of `skeleton_mage` | Ash-white bones and a charcoal robe and pointed hat with a glowing ember band. An ember crystal on a charred staff, and a crimson tome. | Size 1, 6.0 studs | 71 |
| VoxSlimeCinder | Cinder Bomb (Explode) | new base `slime_cinder` (the slime family's body) | A coal-black ball with a lighter top and glowing ember cracks. An angry white-hot face, and a brass cap with a lit fuse and a big spark. | Size 0.9, 3.8 studs | 102 |
| VoxJellyEmber | Ember Jelly (flying, Ward) | colour variant of `jellyfish` | An orange bell, lighter towards the top, with a deep red skirt, red tentacles and white-hot spots. | Size 1, 4.0 studs | 70 |
| VoxGargoyleObsidian | Obsidian Gargoyle (Leap) | colour variant of `gargoyle` | Violet-black volcanic glass with lilac-lit edges and dark crimson wings. A basalt plinth with lava seams, a glowing lava mouth and white-hot eyes. | Size 0.9: 5.9 studs; **0.7 recommended: 4.5 studs** | 104 |
| VoxStormAsh | Ash Cloud (flying, Ranged bolt) | colour variant of `storm_elemental` | Dark ash billows with lighter tops and glowing ember eyes. A lava-red bolt and ember sparks. | Size 0.9, 5.0 studs | 97 |
| VoxDreadKnightHellfire | Hellfire Knight (Shielded) | colour variant of `dread_knight`, as a regular (`_dread_knight_regular`) | Black iron armour, a crimson tabard and cape, and bronze trim. Ember eyes, belt and blade. | Size 1.1, 6.1 studs | 85 |

Why each one reads:
- **Lava Wyrm:** it is as dark as the rock it burrows through, and the lava shows where it bends. It is the only snake among the Volcano's regulars.
- **Ash Acolyte:** a fire cultist with a healer's staff and book. The Desert's healer, the Sun Priest, is the same body in white and gold.
- **Cinder Bomb:** you see a bomb at a glance (the fuse and spark on top), and the cracks say it is about to burst. It hops like the Ember Hurler.
- **Ember Jelly:** a bright orange bell in the air over the dark map, the only jelly in the Volcano.
- **Obsidian Gargoyle:** a statue that jumps off its plinth. It is glass, not the grey stone of the Ruin and Stone Gargoyles (the 10-stud tanks of other worlds).
- **Ash Cloud:** an eruption's ash cloud that spits embers. It is grey enough to stand out from the red ground.
- **Hellfire Knight:** the armoured brute of the late waves. It walks like a regular, with no boss glow.

### Bosses

| Kit | Boss (wave; moves) | Made from | Look | In game | Parts |
|---|---|---|---|---|---|
| VoxSerpentLavaBoss | Great Lava Wyrm (20; Burrow, Ranged) | new base `serpent_lava_boss` (on the Lava Wyrm) | The Lava Wyrm with four glowing coil seams and tall ash-grey V horns on obsidian roots. Cheek horns, a crest of obsidian spines and bone fangs with hot tips. A lava crack over the head and a lava pool on the coil. | Size 3.2, 17.6 studs | 133 |
| VoxImpKing | Imp King (30; Summon, Enrage) | new base `imp_king` (on the imp) | The Cinder Imp's big square head and stubby body. A gold coronet with ember gems between his horns, and glowing eyes. A violet mantle with an ermine collar and hem instead of bat wings. A tall gold sceptre with a burning gem, and the imp's fireball as a royal orb. | Size 3.3, 18.1 studs | 131 |
| VoxHellhoundAlpha | Hellhound Alpha (40 and 80; Charge, Summon) | new base `hellhound_alpha` (on the hellhound) | The Magma Hound with a mane of flame tongues (red, orange, yellow tips), bigger swept horns and a taller flame tail. | Size 3.4, 18.7 studs | 80 |
| VoxCrabMagma | Magma Crab (50; Shielded, Slam) | new base `crab_magma` (on the crab) | A red-brown crust shell with a glowing lava rim and pincer hinges, ashy claw tops and glowing eyes. A small basalt volcano on its back, with a hot crater and lava running down three sides. | Size 3.5, 19.2 studs tall, 35 wide with the claws | 102 |
| VoxMinotaurAsh | Ash Minotaur (70; Charge, Slam) | new base `minotaur_ash` (on the minotaur) | Ash-grey fur cracked with glowing lava across the chest, back, arms, brow and crown. Ember eyes, a bronze nose ring, a dark steel axe with a lava edge and a red kilt. | Size 4.2, 23.1 studs | 139 |
| VoxHiveQueenFire | Fire Ant Queen (90; Summon, Ward) | new base `hive_queen_fire` (on the hive queen) | The Hive Queen in the Fire Ant Soldiers' look: a red head and gaster, black eyes with white glints, cream mandibles, a navy body and legs, and amber wings. A gold crown, and a sceptre with an ember gem. Her death poof is the soldiers' red. | Size 4.5, 24.8 studs | 205 |

Why each one reads:
- **Great Lava Wyrm:** the regular's big brother. The same body lets players link them, and the horned, fanged head makes it a boss.
- **Imp King:** the king of the imps he summons. He looks nothing like the Caldera Tyrant (a tall winged demon with a trident).
- **Hellhound Alpha:** the leader of the Magma Hounds it calls. The burning mane marks the alpha.
- **Magma Crab:** a crab carrying its own volcano. The heavy shell says "shielded".
- **Ash Minotaur:** a minotaur still cooling from the lava.
- **Fire Ant Queen:** the queen of the Fire Ant Soldiers she summons. She has their red head and mandibles, with a crown and wings.

All boss sizes stay as in `Data.Enemies`. They climb with the waves between the Magma Drake (16.5 studs, wave 10) and the Inferno Titan (33 studs, wave 100). Every regular is at most 104 parts and every boss at most 205.

Why 8 of the 13 are new bases, not colour variants: they needed new shapes (a fuse, horns, a crown, a mane, a volcano, cracks). The Fire Ant Queen needed the bee's stripes turned red while her legs, which share the stripes' colour, stay navy, and a colour swap can't tell the two apart.

## Critique rounds
**Round 1: close-ups from four angles.**
- **Cinder Bomb:** it had 173 parts, spotty cracks, bracket-shaped eyes and a tiny fuse. Now the cracks run along the body's axes with small jogs, the eyes stand one voxel proud like the slime family's, the spark is a bigger star, and the colour bands merge: 102 parts.
- **Lava Wyrm:** a plain recolour read as a dark lump, and cracks along its whole length cost 144 parts. Now the glow sits only in the gaps between the coil tiers and in a seam down the neck, and it got horns: 90 parts.
- **Great Lava Wyrm:** its thin black horns vanished, a burning tail tip looked stray, and it was too close to the regular. It got ash-grey V horns, a crest, cheek horns, fangs and a crack over the head. A hood was tried and dropped, because it was hidden from the front.
- **Imp King:** the sceptre's head was buried in his big head, the mantle was too dark, and a small crown read as a gold clump. His arm now reaches past his head, the mantle is brighter, and the crown is a wide coronet.
- **Hellhound Alpha:** a collar didn't show, veins on its flanks read as spots, and the mane was a box. It kept only a mane of flame tongues.
- **Magma Crab:** it read as a grey pile of rocks, with black lids on its claws and invisible legs. It got a red-brown crust, a grey basalt volcano, ashy claw tops and a broad cone with lava running down three sides.
- **Ash Minotaur:** as a colour variant it read as a plain grey block, and painted cracks cost 183 to 198 parts and made S and chevron shapes. As a new base, its cracks stand proud and branch: 139 parts.
- **Hellfire Knight:** as a colour variant of the boss knight it kept the boss glow and counted as a boss. It now comes from a regular alias base.

**Round 2: the five colour variants on the dark basalt and on the lit red-brown ground.**
- The Ash Cloud got lighter billows and glowing ember eyes, because it sank into the dark rock.
- The gargoyle got a glowing lava mouth, and the acolyte's tome turned crimson.
- After that, all five read on both grounds.

**Round 3: line-ups at in-game size next to a 5-stud player and the Volcano's first cast, and pose checks.**
- **Obsidian Gargoyle:** at Size 0.9 it is 5.9 studs with wide wings, and it looked like a mini-boss among the 4-stud regulars. It is a fast leaper with little health, so Size 0.7 (4.5 studs) is recommended.
- **Imp King:** from his left side, his head hid the sceptre's gem. The rod is now taller, and the gem stands at the crown's height beside his head.
- **Fire Ant Queen:** her wings are a lighter amber now, so they stand apart from the red-brown ground. Her death poof was the navy of her body and is now red.
- **Poses:** every weapon comes down in front, nothing comes apart, and feet stay on the ground. The Cinder Bomb's fuse sways with its cap.

**What is left, honestly:**
- On the dark basalt, the darkest kits (Cinder Bomb, Lava Wyrm, Hellfire Knight) read mostly by their glow lines. In the game the Neon parts glow, which these renders don't show; check it in Studio.
- The Magma Crab is 35 studs wide with its claws, like the crab family's other boss (Coral Colossus). Its radius comes from its bounding box, so it pushes the crowd out wide.

## Recommended size changes
- **ObsidianGargoyle:** change `Size` from 0.9 to 0.7 (5.9 studs to 4.5 studs).
- Everything else stays as in `Data.Enemies`.

## For Studio
- Add the 8 new modules from `src/ServerStorage/MapTools/VoxelMonsters/` to `ServerStorage.MapTools.VoxelMonsters`: SlimeCinder, SerpentLava, SerpentLavaBoss, ImpKing, HellhoundAlpha, CrabMagma, MinotaurAsh and HiveQueenFire.
- The five colour variants are in `tools/voxel/acts/volcano.py`. They reach Studio in `_Variants.lua` with the main session's full build.
- The Hellfire Knight's Base in `_Variants.lua` is "DreadKnight", which is already in Studio. `monsters/_dread_knight_regular.py` exists only in Python, so the variant gets a regular's kit.
- Then build the kits (`VoxelMonsterBuilder.KitAll()`).
- **Cinder Bomb's fuse spark:** it is the model's highest point, over the body's centre, as on the Goblin Sapper. The Explode power's fuse effects can sit there.
