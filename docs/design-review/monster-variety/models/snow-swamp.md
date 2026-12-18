# Snow and Swamp: the new monster models

The user's ask (`docs/FIXES.md`, 2026-12-18): "also i need more monster variance, playing against the same monsters for 100 rounds is so boring". This note covers the Snow's and the Swamp's part of it: the 25 kits that `docs/design-review/monster-variety/PLAN.md` gives worlds 3 and 4. Snow gets 6 new regular monsters and 6 new bosses (the Ice Slime Princes use the Ice Slime King's kit). Swamp gets 7 new regulars and 6 new bosses (the Fen Spiderlings use the Fen Spider's kit). They are drawn in code with `tools/voxel` and reviewed in renders. They have not been seen in Studio yet; the PC session builds them there.

## Images
- `snow-previews.png` and `swamp-previews.png`: every kit close up, regulars first, then the bosses.
- `snow-new.png`: the new Snow regulars at their in-game size next to a 5-stud player, on snow and on the slate stone of the plaza, with the Snow's first cast below.
- `snow-bosses.png`: the new Snow bosses at in-game size on snow and on the plaza stone, with the Frostmaw Alpha, the Blizzard Warden and the Glacier Giant below.
- `swamp-new.png` and `swamp-bosses.png`: the same for the Swamp, on three grounds: the world's mud colour from `tools/voxel/worlds.py`, the lit warm mud that the in-game screenshots show (`docs/design-review/swamp-arena/final-*.jpg`), and the moss plaza.
- `snow-new-round1.png`, `swamp-new-round1.png`, `swamp-bosses-round1.png`: the first line-ups, before the fixes listed under "Critique rounds".
- `snow-poses.png` and `swamp-poses.png`: the 10 new bases in rest, walk, wind-up and strike, using the game's joint math (`tools/voxel/pose.py`). All 10 pass.

## The kits
"In game" is the kit's height times the monster's `Size` in `Data.Enemies`. Every Size stays as it is in `Data.Enemies`; no change is needed.

### Snow regulars

| Kit | Monster (power) | Made from | Look | In game | Parts |
|---|---|---|---|---|---|
| VoxCaveBearYeti | Snow Yeti (Charge) | new base `cave_bear_yeti` (the cave bear's rig) | A gorilla-stance yeti: long knuckle-walking arms, big shoulders behind a low head, a shaggy white coat a shade greyer than snow, a blue-grey face under a white brow fringe, a dark nose, two fangs, short slate horns. | Size 1, 7.0 studs | 102 |
| VoxImpFrost | Frost Imp (Explode) | colour variant of `imp` | Violet skin, ice-white horns, a pale blue belly, cyan eyes. Its fireball is an ice bomb: a pale glowing ball under a dark iron fuse collar with a white spark. | Size 0.9, 3.6 studs | 66 |
| VoxWraithRime | Rime Wraith (Ward) | colour variant of `wraith` | A deep night-indigo robe under a hood crusted white with rime, a white frayed hem, ice-blue eyes and hands in a black face. | Size 1, 6.0 studs | 56 |
| VoxGazerSnow | Frost Eye (flyer, Ranged shard) | colour variant of `gazer` | A snow-white eye with a blue iris and blue veins under a deep teal cap, glowing ice-crystal horns, dark teal wings. | Size 0.9, 4.0 studs | 67 |
| VoxSkeletonWarriorDraugr | Frozen Draugr (Shielded) | colour variant of `skeleton_warrior` | Grey-blue frosted bones, a dark iron helm with an ice crest, an ice-blue blade on a bronze guard, a frozen slate shield, glowing ice eyes. | Size 1.1, 6.1 studs | 69 |
| VoxGhostSnow | Snow Spirit (Heal) | colour variant of `ghost` | An icy cyan body fading to white on top, a glowing teal hem, ice-cyan cheeks, dark eyes and mouth. | Size 1, 4.5 studs | 70 |

Why each one reads:
- **Snow Yeti:** a white cave bear only read as a polar bear, so it is a new shape: an ape that charges on its knuckles. Its face, fists, feet and horns are the darkest parts, so the front of it shows on snow.
- **Frost Imp:** the only violet monster in the Snow, small and quick, carrying a bomb you can see.
- **Rime Wraith:** a dark robe with a white hood stands out on white snow and on the slate plaza. It is the only hooded figure in the Snow.
- **Frost Eye:** a flying eye with dark wings; the teal cap sets it apart from the navy and ice blue of the old cast.
- **Frozen Draugr:** a shielded skeleton soldier; the shield says "hit me from the side". The Desert's tomb guard is the same body in cream bone, lapis and gold.
- **Snow Spirit:** a soft glowing ghost, the healer at the back.

### Snow bosses

| Kit | Boss (wave; moves) | Made from | Look | In game | Parts |
|---|---|---|---|---|---|
| VoxCaveBearYetiKing | Yeti King (20 and 80; Slam, Charge) | new base `cave_bear_yeti_king` (on the Snow Yeti) | The Snow Yeti with a crown of ice crystals, glowing eyes, longer fangs, frosted forearm cuffs, an ermine collar and one sloping navy cape down its back, ice crystals along the spine. | Size 3.2, 17.6 studs | 171 |
| VoxSlimeKingIce | Ice Slime King (30; Split into princes) and the Ice Slime Prince (Size 1.8) | colour variant of `slime_king` | The Ice Slime's blue with its cream snow cap as a band, a crown of glowing ice crystals set with sapphires, angry eyes. | Size 3.3, 18.1 studs; princes 9.9 studs | 112 |
| VoxDragonFrost | Frost Wyrm (40; Ranged shard, Leap) | colour variant of `dragon` | Ice-blue scales, a snow-white belly and horns, glowing ice spines and eyes. | Size 3.4, 18.7 studs | 182 |
| VoxDreadKnightDraugr | Draugr Lord (50; Summon Frozen Draugr, Enrage) | colour variant of `dread_knight` | Dark iron armour with bronze trim, frost-bone horns, a deep teal tabard and cape, an ice-blue greatsword, glowing ice eyes. | Size 3.5, 19.2 studs | 85 |
| VoxGazerWatcher | The Frost Watcher (70; Ranged bolt, Ward) | new base `gazer_watcher` (on the gazer) | A big white eye with a glowing ice-blue iris and a slit pupil under a scowling ice brow, a navy cap ringed by an ice crown, icicles hanging under the eye and the wings, crystal clusters on the wing tips. | Size 4.2, 23.1 studs | 151 |
| VoxOrcWarlordFrost | Rime Warlord (90; Slam, Summon Rime Ogres) | new base `orc_warlord_frost` (on the orc) | The Rime Ogres' frost-blue skin under a dark iron helm with big grey horns and a crown of ice crystals, a nasal guard, a white bear-pelt mantle, ice pauldrons with crystal spikes, a steel-blue breastplate, a tattered navy cape, an ice battle axe. | Size 4.5, 24.8 studs | 170 |

Why each one reads:
- **Yeti King:** the Snow Yeti's big brother, so players link it to the yetis; the crown and cape make it a king.
- **Ice Slime King:** the Ice Slime crowned. Its princes are the same kit at Size 1.8, so the split reads as the king breaking into smaller kings.
- **Frost Wyrm:** the only dragon in the Snow, in ice blue (the Sky Realm's storm drake is slate grey).
- **Draugr Lord:** the lord of the Frozen Draugr it calls in, in their dark iron and bronze.
- **The Frost Watcher:** the Frost Eye grown huge and crowned; a regular and its boss sharing a shape is easy to read.
- **Rime Warlord:** the warlord of the Rime Ogres it calls in: their skin, with a horned helm, a pelt and a crown.

### Swamp regulars

| Kit | Monster (power) | Made from | Look | In game | Parts |
|---|---|---|---|---|---|
| VoxGiantRatBog | Bog Rat (runner, Swarm of 3) | colour variant of `giant_rat` | Wet near-black fur, raw pink ears, feet and tail, glowing lime eye marks, dirty teeth. | Size 0.8, 3.2 studs | 53 |
| VoxPudgeBloater | Bloater (Explode) | new base `pudge_bloater` (the pudge demon's body) | A swollen sack of drowned blue-grey skin covered in glowing lime boils, a glowing gas vent on top, small sickly yellow eyes over a wide grimace with lime drool, stubby arms and feet. | Size 0.9, 4.5 studs (kit height 5) | 84 |
| VoxGoblinShamanHag | Bog Hag (Heal) | colour variant of `goblin_shaman` | Pale grey-green skin, a plum robe, a near-black peat-brown hat, a glowing toxic orb on her staff. | Size 1, 5.5 studs | 69 |
| VoxSpiderFen | Fen Spider (Leap) and the Fen Spiderling (Size 0.45) | colour variant of `spider` | A pale bleached-reed body with a mossy head, a dark spot and stripe on its back, dark fangs, glowing orange eyes. | Size 0.9, 2.7 studs; spiderlings 1.4 studs | 70 |
| VoxWraithSwamp | Marsh Wraith (Ward) | colour variant of `wraith` | A pale sickly yellow-green robe and hood, a dark moss hem, a toxic lime glow. | Size 1, 6.0 studs | 56 |
| VoxCrabMud | Mud Crab (Shielded) | colour variant of `crab` | A dark slate-blue shell like a real mud crab, orange claw tops. | Size 1.1, 3.9 studs | 57 |
| VoxFishfolkBog | Bog Fishman (Ranged spear) | colour variant of `fishfolk` | Murky teal-green scales, orange fins and lips, a brown reed skirt, a bone-tipped spear. | Size 1, 5.0 studs | 59 |

Why each one reads:
- **Bog Rat:** a black rat with glowing eyes, the darkest thing in the Swamp; three of them come at once.
- **Bloater:** a round sack that is clearly about to burst (the glowing boils and the vent). It is cold blue-grey, so it is not a small Mud Hulk.
- **Bog Hag:** a swamp witch with a healer's staff. The Snow's Sleet Slinger is the same body in ice blue and navy.
- **Fen Spider:** a pale spider shows on mud, on moss and in the fog. Its spiderlings are the same kit, so the Fen Queen's brood looks like her.
- **Marsh Wraith:** a pale robed ghost; the Rime Wraith is its dark Snow cousin.
- **Mud Crab:** the only blue thing on the Swamp ground, with bright claws that say "shield".
- **Bog Fishman:** a teal fishman with a spear for throwing, the only fish in the Swamp.

### Swamp bosses

| Kit | Boss (wave; moves) | Made from | Look | In game | Parts |
|---|---|---|---|---|---|
| VoxPudgeBloatLord | Bloat Lord (20; Split into 4 Bloaters, Slam) | new base `pudge_bloat_lord` (on the Bloater) | The Bloater's body with a gold crown set with glowing gems where the vent was, two dark horns sweeping up beside the crown, glowing lime eyes, bigger boils, a plum cape held by a gold clasp, a gold fork for a sceptre. | Size 3.2, 17.6 studs | 135 |
| VoxSpiderFenQueen | Fen Queen (30; Summon Fen Spiderlings, Leap) | new base `spider_fen_queen` (on the spider) | The Fen Spider's pale body under a thick cap of dark moss with a ring of orange toadstools and moss hanging off its sides, lime chevrons down her back, branching bog-oak antlers with glowing tips, eight glowing orange eyes, big dark fangs. | Size 3.3, 18.1 studs | 169 |
| VoxSerpentLeechKing | Leech King (40; Burrow, Summon Mire Leeches) | new base `serpent_leech_king` (on the serpent) | The Mire Leech's purple and pink with the snake head swapped for a leech's tube head and a round sucker mouth full of teeth, lime eye spots, lime spots along the body, a gold crown and collar. | Size 3.4, 18.7 studs | 171 |
| VoxLichSwamp | Swamp Lich (50; Summon Bog Lurkers, Heal) | colour variant of `lich` | Deep teal robes, tarnished gold, a toxic lime glow. | Size 3.5, 19.2 studs | 112 |
| VoxZombieBrute | Zombie Brute (70; Slam, Enrage) | new base `zombie_brute` (drawn in the zombie's style) | The Bog Lurker grown into a hunched hulk: pallid green skin, blue overalls, a small head sunk between huge shoulders, bones through the hunch, a thin left arm and a monstrous right fist, broken shackles and chains, an iron collar, a spiked scrap-iron plate on the left shoulder, a seam of glowing stitches down the big arm, swamp weed. | Size 4.2, 23.1 studs | 128 |
| VoxGiantRatKing | Rat King (90; Summon Bog Rats, Charge, Enrage) | new base `giant_rat_king` (on the giant rat) | The Bog Rat's black fur, long yellowed teeth, a notched ear, a bone crown with a small skull, a tattered crimson cape, a gold collar, a bone necklace and a gold ring on the tail. | Size 4.5, 24.8 studs | 121 |

Why each one reads:
- **Bloat Lord:** the Bloater crowned, so its split into Bloaters makes sense at a glance.
- **Fen Queen:** her spiderlings' pale body; her "crown" is the toadstool ring and the antlers. The Grasslands Brood Mother is wine and orange with egg sacs and a gold crown, so the two queens don't look alike.
- **Leech King:** a giant crowned leech with a round mouth of teeth; nothing else in the game has that mouth.
- **Swamp Lich:** a dark teal caster with a gold crown and a glowing staff.
- **Zombie Brute:** the wave-1 Bog Lurker's overalls on a giant, so it reads as "the big one" of the zombies.
- **Rat King:** the king of the Bog Rats it calls in, with a crown of bone and a cape.

Boss sizes climb with the waves in both worlds: Snow 16.5 (Frostmaw Alpha, wave 10) to 33 studs (Glacier Giant, wave 100); Swamp 16.5 (Rotting Willow) to 33 (Heart of the Bog). Every regular is at most 102 parts and every boss at most 182 (the Frost Wyrm, the dragon's own count).

Why 10 of the 25 are new bases and not colour variants: they needed new shapes (a yeti's body, crowns, horns, capes, a sucker mouth, a giant fist, a moss cap with toadstools, icicles). The other 15 only needed new colours.

## Critique rounds
**Round 1: close-ups from several angles** (before the line-ups).
- **Snow Yeti:** the white cave bear read as a polar bear. Redrawn from scratch as a knuckle-walking yeti.
- **Yeti King:** the cape read as two navy boxes stacked on its back. It is now one cloth sloping down the back with side drapes.
- **Frost Watcher:** its pupil formed a "+" cross. It is a plain vertical slit now.
- **Rime Warlord:** 304 parts; the checkered fur and frost read as dotted lines, and a dark collar on a dark chest made a blob. Now a solid white pelt, a steel-blue breastplate, a plain navy cape and bigger horns: 170 parts.
- **Bloater:** 147 parts with rims round every boil, and a vent shaped like a "+". No rims, 12 boils and a square glowing vent: 84 parts.
- **Leech King:** 278 parts from dense spots. Sparser spots: 171.
- **Zombie Brute:** green skin vanished on the moss. Pallid green-grey now.
- **Rat King:** the gold ring on its tail left a hole; the crown was too small to see.

**Round 2: line-ups at in-game size on each world's ground** (`*-round1.png`).
- **The Swamp's ground is warmer than its data colour.** The screenshots show lit orange-brown mud (about #74522a) next to green grass. On it the brown Fen Spider and the clay Mud Crab vanished.
  - Fen Spider: now pale bleached reed with dark marks and orange eyes. The Fen Queen took the same colours so her brood matches her.
  - Mud Crab: now dark slate blue with orange claws.
- **The Bloater read as a small Mud Hulk** (the same olive-ochre round blob). It is drowned blue-grey now.
- **The Bloat Lord's verdigris crown read as leaves** on the old yellow body: a pineapple. It is gold now, which also shows on the blue-grey skin.
- **The Rime Wraith was one more mid-blue** in a cast of navy and ice blue, and faint on the slate plaza. Its robe is night indigo under a white rime hood now.
- **The Frozen Draugr's bones were almost snow-white.** They are a shade greyer and bluer now.

**Round 3: the line-ups again, then close-ups of what changed.**
- **The Bog Hag's mud-brown hat vanished on the lit mud.** It is near-black peat brown now.
- **The Snow Yeti's coat was the snow's colour.** It is a shade greyer, with a darker fringe and under-fur, so it has form on snow. The Yeti King shares it.
- **The Bloat Lord's curled bone horns read as ear muffs** from the front. They are dark horns sweeping up beside the crown now.
- **The Zombie Brute looked plain for a wave-70 boss.** It got a spiked plate of scrap iron on its left shoulder and a seam of glowing stitches down the big arm.

What is left that a render can't show: how they look under the Swamp's green fog and the Snow's blizzard, and how a horde of 300 reads. That needs Studio.

## What Studio needs
- **10 new base modules:** `src/ServerStorage/MapTools/VoxelMonsters/` CaveBearYeti, CaveBearYetiKing, GazerWatcher, OrcWarlordFrost, PudgeBloater, PudgeBloatLord, SpiderFenQueen, SerpentLeechKing, ZombieBrute, GiantRatKing. Each goes in as a ModuleScript in `ServerStorage.MapTools.VoxelMonsters`.
- **15 colour variants:** ImpFrost, WraithRime, GazerSnow, SkeletonWarriorDraugr, GhostSnow, SlimeKingIce, DragonFrost, DreadKnightDraugr (`tools/voxel/acts/snow.py`); GiantRatBog, GoblinShamanHag, SpiderFen, WraithSwamp, CrabMud, FishfolkBog, LichSwamp (`acts/swamp.py`). They reach Studio in `_Variants.lua`, which the main session's full `build.py` run writes.
- Then the kits are built (KitAll) and each new monster is checked in a playtest.
