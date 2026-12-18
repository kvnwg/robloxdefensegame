# Grasslands and Desert: the new monster models

The user's ask (`docs/FIXES.md`, 2026-12-18): "also i need more monster variance, playing against the same monsters for 100 rounds is so boring". This note covers the Grasslands' and the Desert's part of it: the 25 kits that `docs/design-review/monster-variety/PLAN.md` gives worlds 1 and 2.

| World | New regulars | Minions | New bosses |
|---|---|---|---|
| Grasslands | 6 | 1 | 5 |
| Desert | 7 | 0 | 6 |

The kits are drawn in code with `tools/voxel` and reviewed in renders. They have not been seen in Studio yet; the PC session builds them there.

12 of the kits have new shapes, so each is a new base module in `tools/voxel/monsters/`. Their Luau data is written to `src/ServerStorage/MapTools/VoxelMonsters/`. The other 13 are colour variants of bodies we already have. They live in `tools/voxel/acts/grasslands.py` and `acts/desert.py`, and go into `_Variants.lua` with the main session's full build.

## Images
**Grasslands**
- `grasslands-previews.png`: the 12 Grasslands kits close up.
- `grasslands-new.png`: the new regulars at the recommended sizes, next to a 5-stud player.
  - Row 1: some of the world's existing regulars, with the new Goblin Sapper among the goblins.
  - Row 2: the new regulars of waves 51 to 100, the Puffcap Sprout and the Spiderling.
- `grasslands-new-round1.png`: round 1 of the same, at the sizes in `Data.Enemies`.
- `grasslands-bosses.png`: the new bosses at the recommended sizes. Next to them are the Orc Warlord (wave 60), the Elder Treant (wave 20), a Wild Boar and a Spiderling. `grasslands-bosses-round1.png` is round 1.
- `grasslands-poses.png`: the new bases in rest, walk, wind-up and strike, using the game's joint math (`tools/voxel/pose.py`).

**Desert**
- `desert-previews.png`: the 13 Desert kits close up.
- `desert-new.png`: the new regulars, next to a 5-stud player.
  - Row 1: the world's existing regulars.
  - Row 2: the new regulars. The Sand Wyrm is shown twice, at the data's 0.9 and at the recommended 1.1.
- `desert-new-round1.png`: round 1, with the colour candidates side by side. Its labels (SS_A, SD_B, MT_A and so on) are the scratch names of the candidates.
- `desert-bosses.png`: the new bosses at the recommended sizes. Next to them are the Emperor Scorpion, the Pharaoh Sentinel, the Minotaur, a Tomb Behemoth and a Tomb Guard. `desert-bosses-round1.png` is round 1.
- `desert-poses.png`: the new bases in rest, walk, wind-up and strike.

**One model per image:** each new base also has its own close-up in `docs/design-review/voxel-monsters/previews/<module>.png`, written by `build.py`.

## The kits
"In game" is the kit's height times its `Size` in `Data.Enemies`. Regulars stay at 110 parts or fewer and bosses under 250.

### Grasslands regulars

| Kit | Monster (power, first wave) | Made from | Look | In game | Parts |
|---|---|---|---|---|---|
| VoxGoblinSapper | Goblin Sapper (Explode, 30; the Goblin Chief also calls them) | new base `goblin_sapper` (the goblin family's head and greens) | A goblin running with a big black bomb held up over its head in both hands, the fuse lit. A mustard work vest, a leather bandolier with a spare bomb, brass goggles pushed up, dark trousers. | Size 0.9, 7.0 studs to the spark (the body is goblin size) | 104 |
| VoxWolfTimber | Timber Wolf (Leap, 51) | colour variant of `wolf` | Warm grey-brown fur, dark ears and tail band, a cream ruff, amber eyes. | Size 0.9, 4.0 studs | 55 |
| VoxShroomlingField | Puffcap (Split, 56) and the Puffcap Sprout (Size 0.55) | colour variant of `shroomling` | A brown field-mushroom cap with cream spots on the cream stem. | Size 1.1, 3.5 studs; sprouts 1.8 studs | 53 |
| VoxLivingArmorRust | Rusted Knight (Shielded, 76) | colour variant of `living_armor` | Rust-orange plates over dark iron legs and helmet crown, an iron crest in place of the plume, green eyes. | Size 1.1, 6.1 studs | 46 |
| VoxSkeletonArcherBarrow | Barrow Archer (Ranged arrow, 76) | colour variant of `skeleton_archer` | Moss-stained bones, a dark moss cloak and hood, a dark bow grip, pale fletching, green barrow-light eyes. | Size 1, 5.5 studs | 69 |
| VoxGargoyleRuin | Ruin Gargoyle (Tank, 81) | colour variant of `gargoyle` | The Verdant Colossus's grey stone and rune-blue eyes, moss-grown wings and horns. | Size 1.6, 10.4 studs; **1.4 recommended: 9.1 studs** | 104 |
| VoxSpiderBroodling | Spiderling (the Brood Mother's minion, Leap) | colour variant of `spider` | The Brood Mother's wine body, orange marks and red eyes, without her crown and egg sacs. | Size 0.45, 1.4 studs | 70 |

Why each one reads:
- **Goblin Sapper:** the bomb over its head says "bomber" from across the map. It is a goblin, so it belongs with the Raiders and the Shaman. The fuse spark is the model's highest point, centred over the bomb, so the Explode fuse effect can sit there.
- **Timber Wolf:** warm brown, so it doesn't look like the neutral grey Giant Rat.
- **Puffcap:** a plain brown field mushroom, not the red toadstool of the Shroomling. It looks like something that bursts into spores.
- **Rusted Knight:** an empty suit of armour left out in the rain. The rust keeps it apart from the steel knights of other worlds.
- **Barrow Archer:** a grave-mound skeleton: mossy, hooded, with a green light in its eyes.
- **Ruin Gargoyle:** it uses the Verdant Colossus's stone and runes, so the gargoyles the boss calls look like they come from the same ruin.
- **Spiderling:** the Brood Mother's colours tell you whose babies they are, without a tiny crown on each one.

### Grasslands bosses

| Kit | Boss (wave; moves) | Made from | Look | In game | Parts |
|---|---|---|---|---|---|
| VoxBoarMatriarch | Tusk Matriarch (10; Charge, Summon) | new base `boar_matriarch` (on the boar) | The Wild Boars' mother grown old and crowned. A grizzled grey hide with silver bristles along her spine, and huge ivory tusks in gold bands. Glowing amber eyes, a red caparison with a gold hem and a gold medallion on each flank, a gold crown with a red stone. | Size 3, 16.5 studs | 116 |
| VoxGoblinChief | Goblin Chief (30, and 90 with the Orc Warlord; Summon, Enrage) | new base `goblin_chief` (on the goblin) | The Goblin Raider as a warlord. A horned iron helmet with a gold crown band, angry glowing eyes, and a grey wolf-fur mantle. A crimson war tunic, a big iron cleaver, and his war banner (red, gold trim, a gold skull) standing up from his back. | Size 3.3, 18.1 studs; **3.8 recommended: 20.9 studs** | 131 |
| VoxSpiderBrood | Brood Mother (40; Summon, Leap) | new base `spider_brood` (on the spider) | The queen of the nest. A deep wine body with an orange hourglass and chevrons, and pale silk egg sacs on her back. Orange knee bands, a gold crown with a red stone, eight glowing red eyes and big ivory fangs. | Size 3.4, 18.7 studs | 158 |
| VoxBearAlpha | Grizzly Alpha (50; Slam, Charge, Enrage) | new base `bear_alpha` (on the cave bear) | The Grizzly Brute as the old leader of the wood, armoured for war. Near-black fur with a silver-grey hump and mane, a scar by one eye, and glowing amber eyes. An iron war plate with a spike on its brow, big spiked iron pauldrons, iron forearm bands and white claws. | Size 3.5, 19.2 studs | 113 |
| VoxScarecrowKing | Scarecrow King (80; Summon, Ranged) | new base `scarecrow_king` (on the scarecrow) | The field's scarecrow crowned. A gold crown on a red velvet cap and stitched eyes that glow like a lantern. A royal blue shirt with a red sash, and a red cape with a straw collar. A gold-tined pitchfork sceptre, and his crow still on his arm. | Size 4.2, 23.1 studs | 95 |

Why each one reads:
- **Tusk Matriarch:** the first boss a new player meets. She is clearly the Wild Boars' queen (same body, grey with age, crowned), and the tusks and red cloth read from far away.
- **Goblin Chief:** the banner on his back makes him the leader in a crowd of goblins. The helmet and cleaver make him a fighter, not a shaman.
- **Brood Mother:** the egg sacs say "mother", and the wine body keeps her apart from the navy Shield Beetle and the blue-purple spiders of other worlds.
- **Grizzly Alpha:** the regular Grizzly Brute in war iron. You know it's the same kind of animal, but bigger, darker and armoured.
- **Scarecrow King:** the Grasslands' own farm scarecrow, royal blue and gold. The Haunted Forest's Blackwood Scarecrow is the purple-and-green witch-hat one, so the two don't clash.
- **Three crowned bosses** (Matriarch, Brood Mother, Scarecrow King): accepted as one "royal court of the wild" look for world 1. Each crown sits on a very different body, so they never get mixed up.

### Desert regulars

| Kit | Monster (power, first wave) | Made from | Look | In game | Parts |
|---|---|---|---|---|---|
| VoxSerpentSand | Sand Wyrm (Burrow, 26) | colour variant of `serpent` | Crimson coils with cream bands, a near-black base coil and crown, cream brow horns. | Size 0.9, 4.0 studs; **1.1 recommended: 5.0 studs** | 63 |
| VoxSkeletonMageSun | Sun Priest (Heal, 31) | colour variant of `skeleton_mage` | A white robe and hat with gold trim, warm tan bones, gold eyes, a glowing sun orb on the staff, a teal holy book. | Size 1, 6.0 studs | 71 |
| VoxBoneJackal | Bone Jackal (Charge, 46) | colour variant of `bone_hound` | Sun-bleached white bone with a cool grey shade, a lapis collar with a gold tag, turquoise eyes. | Size 1, 4.5 studs | 71 |
| VoxMimicTomb | Tomb Mimic (Leap, 51) | colour variant of `mimic` | A sandstone chest framed in lapis bands, a gold lock, the red maw and pink tongue. | Size 0.9, 3.2 studs | 49 |
| VoxStormDust | Dust Devil (flying, Ward, 56) | colour variant of `storm_elemental` | A khaki dust cloud with dark brown brows, an orange static bolt and pale gold sparks. | Size 1, 5.5 studs | 97 |
| VoxSlimeQuicksand | Quicksand Slime (Split, 71) and the Quicksand Blob (Size 0.6) | colour variant of `slime_blue` | A wet-sand body under a dry sand crust, with swallowed turquoise tomb gems poking out of the crust. | Size 1.1, 4.0 studs; blobs 2.2 studs | 66 |
| VoxLivingArmorJackal | Jackal Sentinel (Shielded, 76) | colour variant of `living_armor` | Black lacquer armour, gold pauldrons, belt and blade, a lapis crest and cloth, red eyes. | Size 1.1, 6.1 studs | 46 |

Why each one reads:
- **Sand Wyrm:** deep crimson with a dark base, so it shows on the sand and isn't the orange of the Dune Scuttler or the Sand Jackal.
- **Sun Priest:** the healer of the sun temple. The Volcano's healer (the Ash Acolyte) is the same body in charcoal and ember, so a healer looks like a healer in every world.
- **Bone Jackal:** a dog skeleton bleached white by the sun. The turquoise eyes are the tomb magic that runs through all the Desert's late monsters.
- **Tomb Mimic:** the dark lapis frame keeps the chest from melting into the sand.
- **Dust Devil:** a dust cloud, khaki rather than brown, so it reads as dust and not mud. The orange bolt is its static.
- **Quicksand Slime:** sand that moves, with the treasure it swallowed showing in its crust.
- **Jackal Sentinel:** a black-and-gold temple guard. Its red eyes keep it apart from the Pharaoh Sentinel, whose eyes are turquoise.

### Desert bosses

| Kit | Boss (wave; moves) | Made from | Look | In game | Parts |
|---|---|---|---|---|---|
| VoxMimicGreat | Great Mimic (20; Leap, Summon) | new base `mimic_great` (on the mimic) | A sun-temple vault chest that woke up hungry. Red lacquer with thick gold corner caps and bands, and a gold crown with a turquoise sun-stone along the lid. Angry glowing gold eyes, a dark maw with long ivory fangs, and gems in the front band. Gold lion-paw feet, gold sun medallions on its sides, and a spill of gold coins over the front rim. | Size 3.2, 17.6 studs | 136 |
| VoxSkeletonKing | Tomb King (30 and 80; Summon, Enrage) | new base `skeleton_king` (on the skeleton warrior) | The warrior king the Tomb Guards serve. A tall gold war crown with a rearing gold cobra, and glowing turquoise eyes. Gold pauldrons trimmed in lapis, a crimson cape with a gold hem, and a gold-belted kilt. A broad steel sickle sword (a khopesh) and a crimson round shield with a gold sun. | Size 3.3, 18.1 studs; **3.6 recommended: 19.8 studs** | 154 |
| VoxDjinnSun | Sun Djinn (40; Ranged fireball, Ward) | new base `djinn_sun` (on the fire elemental) | A fire spirit of the sun temple: sun-orange flame skin with white-hot fire, and a teal turban with a gold band, a ruby and a fire plume. Glowing eyes under dark brows, a flame beard, gold hoop earrings, gold bracers and sash. A gold sun disc with eight glowing rays behind its head (its Ward). | Size 3.4, 18.7 studs | 164 |
| VoxSerpentSandBoss | Great Sand Wyrm (50; Burrow, Charge) | new base `serpent_sand_boss` (on the serpent) | The Sand Wyrm grown into a royal cobra. A great flared hood (crimson, a cream rim, gold eye-spots), and a gold diadem with a turquoise stone and a sun disc over its brow. Glowing gold eyes, long ivory fangs, a gold collar and gold rings round its coil. | Size 3.5, 19.2 studs | 145 |
| VoxLichPharaoh | Pharaoh Lich (70; Summon, Heal) | new base `lich_pharaoh` (on the lich) | A dead pharaoh who rules by sorcery. A teal robe trimmed in gold, and a striped gold-and-lapis nemes headdress with a gold cobra. A broad collar of gold, turquoise, lapis and carnelian bands, a braided gold beard and gold pauldrons. A striped crook with a glowing stone, and a flail over glowing healing magic. | Size 4.2, 23.1 studs | 196 |
| VoxMummyLord | Mummy Lord (90; Summon, Enrage) | new base `mummy_lord` (on the mummy) | The oldest king of the deep tombs. Dark resin-stained wrappings, and a gold death mask with kohl-lined burning eyes. A tall white crown with gold-and-lapis plumes and a sun disc on its tip, and a winged turquoise scarab on his chest. A gold belt and arm bands, and a dark lapis cloak on gold clasps. | Size 4.5, 24.8 studs; **5 recommended: 27.5 studs** | 118 |

Why each one reads:
- **Each boss has its own outline:** a chest, an armoured skeleton, a fire spirit, a hooded snake, a robed sorcerer, a wrapped giant. They share one palette (gold, lapis, turquoise, crimson), so they look like one court.
- **The three Desert kings each wear a different crown,** so they never get mixed up:
  - the Tomb King: the spiked war crown with the cobra, plus a sword and shield;
  - the Pharaoh Lich: the striped nemes, the crook and the flail;
  - the Mummy Lord: the tall white crown and the gold mask.
- **The Great Sand Wyrm has a hood; the Volcano's Great Lava Wyrm has horns.**
- **The Sun Djinn's sun disc is its Ward.** Its turban, beard and sun disc set it apart from the Volcano's Ember Wisps, which use the same fire body.

## Critique rounds
Every new base was reviewed close up from 4 sides and in its poses. Each world then had two line-up rounds at in-game size next to a 5-stud player: round 1 at the data's sizes, round 2 at the recommended ones.

**Grasslands**
- Goblin Sapper: the raised arms and the bomb are one piece on the chest. Arm joints would swing the two hands apart, so this way it runs with the bomb steady.
- Tusk Matriarch: her eyes are recoloured in place and glow amber. The first try cut them out and redrew them, which didn't work.
- Barrow Archer: the bow's grip wrap still had the base's brown. It is now the darker wood of the rest of the bow.
- Ruin Gargoyle: at 1.6 (10.4 studs) the wings make it nearly as big as the Grizzly Brute and look boss-like. 1.4 keeps it a tank but clearly a regular. 1.6 is acceptable if the main session wants the bigger tank.
- Goblin Chief: his banner takes the top quarter of his height. At 3.3 his body (about 13 studs) looked small next to the Orc Warlord (22 studs at Size 4), so 3.8 is recommended.

**Desert regulars**
- Sand Wyrm: a coral version was too close to the orange Dune Scuttler. It is now deep crimson with a dark base.
- Dust Devil: a brown version read as mud. It is now khaki.
- Quicksand Slime: green cactus sprouts read as an onion. They are now turquoise gems.
- Tomb Mimic: gold bands melted into the sand. It now has a lapis frame.
- Jackal Sentinel: its eyes are red rather than turquoise, so it doesn't copy the Pharaoh Sentinel.
- Sand Wyrm size: at 0.9 it is a 4-stud worm next to the player; 1.1 makes it read as a wyrm.

**Desert bosses**
- Tomb King's sword:
  - A thin curved blade facing sideways was invisible from the front.
  - Turned to face the camera, it read as a shepherd's crook.
  - It is now a broad steel crescent with a bright edge, which reads as a sickle sword.
- Sun Djinn: 12 thin rays round the head were noisy. It now has a solid gold disc with 8 rays.
- Great Sand Wyrm: a cream snout and small eyes made the face hard to read. It now has a crimson snout and bigger glowing eyes.
- Pharaoh Lich:
  - The ribcage showing under the collar read as a second face. It is now robed over, with a pectoral.
  - It was 212 parts. Fewer staff stripes and a simpler flail bring it to 196.
- Mummy Lord:
  - A full gold face read as a box. It now has a smaller mask with wrappings round the edge.
  - Ram horns read as a flat bone, so they are gone.
  - Next to the Pharaoh Lich he lacked presence. He now has a cloak, a more compact crown and the recommended Size 5.
- Tomb King size: a thin skeleton has less mass than the other bosses, so 3.6 is recommended.

## Size recommendations (for `Data.Enemies`)

| Monster | Size now | Recommended | Height |
|---|---|---|---|
| Sand Wyrm (VoxSerpentSand) | 0.9 | 1.1 | 5.0 studs |
| Ruin Gargoyle (VoxGargoyleRuin) | 1.6 | 1.4 | 9.1 studs, under the Grizzly Brute's 11.2 |
| Goblin Chief (VoxGoblinChief) | 3.3 | 3.8 | 20.9 studs |
| Tomb King (VoxSkeletonKing) | 3.3 | 3.6 | 19.8 studs |
| Mummy Lord (VoxMummyLord) | 4.5 | 5 | 27.5 studs, between the Pharaoh Lich (23.1) and the Minotaur (33) |

All the other sizes are right as they are in `Data.Enemies`.

## Other data notes for the main session
- **Spiderling kit:** `Data.Enemies` Spiderling uses `Kit = "VoxSpiderBrood"` at Size 0.45. That is the boss kit. Every spiderling would wear the crown and egg sacs, carry the boss Glow, and cost 158 parts. Switch it to **`VoxSpiderBroodling`**: the same colours, the plain spider body, 70 parts.
- **Colours:** several `Color` fields in `Data.Enemies` are placeholders that don't match the models. These are the models' main colours (the kits' death puff uses them too):

  | Monster | Model main colour | Data now |
  |---|---|---|
  | Goblin Sapper | #a2c054 | (162,192,84), matches |
  | Timber Wolf | #8a7660 | (120,110,95) |
  | Puffcap and sprout | #a0643a | (140,90,50) |
  | Rusted Knight | #93603e | (150,85,50) |
  | Barrow Archer | #34402f (the cloak; the bones are #d4d6bc) | (170,180,150) |
  | Ruin Gargoyle | #8f8e82 | (130,135,120) |
  | Spiderling | #7a2f45 | (60,50,70) |
  | Tusk Matriarch | #76685e | (142,90,50) |
  | Goblin Chief | #a2c054 | (162,192,84), matches |
  | Brood Mother | #7a2f45 | (60,50,70) |
  | Grizzly Alpha | #4e3629 | (110,70,40) |
  | Scarecrow King | #3554a8 | (200,150,60) |
  | Sand Wyrm | #b83a36 | (210,170,110) |
  | Sun Priest | #f4f1e8 | (240,220,170) |
  | Bone Jackal | #f6f3ea | (235,225,200) |
  | Tomb Mimic | #c4844a | (210,154,92) |
  | Dust Devil | #a8916e | (225,195,140) |
  | Quicksand Slime and blob | #94683c | (190,150,90) |
  | Jackal Sentinel | #2e2a34 | (40,40,50), close |
  | Great Mimic | #a8282e | (210,154,92) |
  | Tomb King | #ebe4cc | (235,228,204), matches |
  | Sun Djinn | #e2662a | (255,190,80) |
  | Great Sand Wyrm | #b83a36 | (200,160,100) |
  | Pharaoh Lich | #2f8a88 | (60,140,140), close |
  | Mummy Lord | #b8956a | (200,190,170) |

- **Goblin Sapper's fuse:** the spark is the model's top centre, for the Explode power's fuse effect.

## Checks run
- `python3 tools/voxel/variants.py`: **check: ok**. Some base colours are kept on purpose and show as audit lines:
  - Timber Wolf: its amber eyes.
  - Rusted Knight: its leather belt and wooden shaft.
  - Jackal Sentinel: the gold buckle.
  - Puffcap: the cream stem, blush and mouth.
  - Spiderling: the fangs and eye shine.
  - Barrow Archer: the arrow shafts.
  - Tomb Mimic: the teeth.
  - Sun Priest: the book's pages.
  - Quicksand Slime: the eye shine.
- `python3 tools/voxel/pose.py <module>`: **ok** for all 12 new bases.
- `python3 tools/voxel/build.py` with the 12 module names: wrote the 12 `.lua` files and their previews. Part counts match the tables. The full build (contact sheets, `_Variants.lua`) is left for the main session.

## What Studio needs (the PC session)
1. Add the 12 new ModuleScripts to `ServerStorage.MapTools.VoxelMonsters`, from `src/ServerStorage/MapTools/VoxelMonsters/`:
   - GoblinSapper, BoarMatriarch, GoblinChief, SpiderBrood, BearAlpha, ScarecrowKing
   - MimicGreat, SkeletonKing, DjinnSun, SerpentSandBoss, LichPharaoh, MummyLord
2. Run the full `build.py` (main session) so `_Variants.lua` holds the 13 colour variants:
   - Grasslands: WolfTimber, ShroomlingField, LivingArmorRust, SkeletonArcherBarrow, GargoyleRuin, SpiderBroodling
   - Desert: SerpentSand, SkeletonMageSun, BoneJackal, MimicTomb, StormDust, SlimeQuicksand, LivingArmorJackal
3. Run `KitAll()`.
4. In Studio, check every kit in a playtest from the player's camera: it walks, gets hit, attacks and dies (puff colour) as in the renders. The Goblin Sapper should run with the bomb steady. The bosses should have their glow.

## Not done here
- Nothing has been seen in Studio: this container has no Studio. The renders are the only proof so far.
- Balance ("please bal;ance accordingly") is the main session's job; these models don't change any numbers.
- The Size, Color and Spiderling kit changes above are recommendations. `Data.Enemies` was not edited.
