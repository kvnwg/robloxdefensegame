# The Expansion 4 items: looks (balance BRIEF 3e)

The balance model added 7 turrets and 5 structures (`Data.Turrets`, `Data.Structures`, "Expansion 4"). The turrets had their design and a variant name in `Data.TurretDesigns`, but no variant was built, so each one drew its design's base look and looked like an older turret. On 2026-12-17 the PC built the 7 variants in `Util.TurretDesigns` (each in its builder's variant switch) and checked all 12 items placed in a run, in the bag and in the Index, at desktop and phone size, over four rounds.

## The 7 turrets

| Turret | Tier | Builder / variant | The look |
|---|---|---|---|
| Thunderforge Railgun | Mythic | Railgun / Thunder | Dark bronze rails with gold coils, white lightning arcing between the rails, a slate storm cloud over the breech with a flash inside it, bolts down the base. |
| Starbinder Arbalest | Divine | ArcaneBallista / Star | Night-blue stone and wood, a turning crown of six stars joined by lines (a constellation) with a bobbing north star, star tips on the limbs, a glowing string, a silver bolt with a star on it, starlight motes. |
| Seraphfall Mortar | Divine | BoilerMortar / Seraph | Azure, pearl and gold: an azure body and cog, a pearl drum and cheeks with gold rivets, a ruff of pearl and blue feathers round an amber bore, a marble altar flame under a turning halo, two feathered wings, golden motes drifting down. |
| Comet Tail Prism | Celestial | PrismEmitter / Comet | A night-sky plinth with a glowing rim, a comet of seven shrinking balls (white to cyan to violet) circling the prism with a trail. |
| Aurora Halo Lance | Celestial | AngelLance / Halo | Night-blue steps and column with mint-silver trim, an aurora halo (green, cyan, violet) with a counter-turning inner ring and three swaying aurora ribbons, mint and ice-blue wings, a mint blade trailing light. |
| Supernova Howitzer | Cosmic | ClockworkCannon / Nova | A dark violet howitzer with a dying star caged in its breech, two gimbal rings turning round it, a starburst muzzle with a white-hot bore and embers. |
| Starstorm Coil | Cosmic | TeslaTower / Starstorm | A dark coil banded gold and lavender, a crown of points, a pale orb with three gold and white stars circling it, lightning between the stars, nebula smoke. |

Nothing is taken from a real game: each one is built from the builder's own parts (the helpers in `TurretDesigns`), in the turret-designs style (`docs/design-review/turret-designs/`).

## Round 1: previews in Edit (`r1-edit-*.jpg`)

Each variant built with `ItemModels.Build` in a row on the plaza.
- **Thunderforge:** the bronze read as toy orange (Metal at bronze tones renders bright orange) and the cloud as lilac. Fix: darker bronze (124, 90, 50), a slate cloud, arcs over the rails.
- **Seraphfall:** washed out: ivory plus neon yellow plus gold everywhere. Fix: an amber glow, a sky-blue drum and cheeks, ivory rivets, pistons and teeth.
- **Supernova and Starstorm:** Starstorm turned hot magenta (`neon()` saturates its pale lavender). Fix: an explicit lavender glow, gold and white stars.
- **Aurora Halo:** read as the gold angel lance it is built on. Fix: mint-silver trim in place of gold.
- **Starbinder, Comet:** fine.

## Round 2: in a run, desktop (`r2-desktop-*.jpg`), and phone (`r2-phone-*.jpg`)

Each turret placed at the plaza from the player's camera; the bag and the Index with all 7 rolled.
- **Good:** Thunderforge (dark base, bronze, gold coils, white arcs, storm cloud), Comet (the comet orbits), Supernova (the caged star in the breech with its gimbal ring), Starstorm (the magenta is gone), Starbinder (the Divine light pillar covers part of its crown; it is the tier's own effect).
- **Bag** (`r2-desktop-bag-7-turrets.jpg`): 7 different models on their tier stages, each with its DPS and role. **Index** (`r2-desktop-index-*.jpg`): the rolled ones show their models among the locked tiles at their odds.
- **Phone:** the white-winged ones bloom into white shapes at phone size in full sun (`r2-phone-aurora-washed-out.jpg`, `r2-phone-seraphfall-washed-out.jpg`): their near-white feathers, marble and ivory sit above the bloom threshold, and the Celestial and Divine pillars add more light. On desktop they were defined but already at the edge.

## Round 3: the white turrets (`r3-*.jpg`)

- **Aurora Halo Lance:** night-blue steps and column (30, 44, 72 and 50, 74, 108) in place of marble, mint (150, 232, 206) and ice-blue (140, 196, 246) feathers in place of near-white. An aurora shows on a night sky, so it fits the name, and it sets the turret apart from the white-and-gold angel lance. On the phone it now reads as a dark column with mint wings (`r3-phone-row-halo-fixed-seraph-still-white.jpg`); on desktop the trim, wings and blade read (`r3-desktop-aurora-halo-night-base.jpg`).
- **Seraphfall Mortar:** still a white blob on the phone. Its body, cog teeth, pistons, wings and ruff were all near-white. Fix: an azure body (86, 120, 192) for the barrel, breech, cog teeth and pistons, a pearl drum and cheeks with gold rivets, feathers a shade under white. From the front its mouth and ruff were still white (`r3-desktop-seraphfall-white-mouth.jpg`).

## Round 4: final (`r4-*.jpg`)

- **Seraphfall:** an azure mouth and a ruff of pearl and blue feathers. Azure, pearl and gold still read as angelic, and it has a real silhouette now (`r4-desktop-seraphfall-azure.jpg`; phone: `r4-phone-row-final.jpg`, taken before the mouth change, with the azure body).

## The 5 structures

They are Divine and rarer, so they are fortresses (D19), drawn by the fortress builder in the look `ItemModels` picks from their names and colours:
- Stormglass Keep (Divine room, 3 x 3): blue-grey stone, white and gold parapets, banners;
- Dawnward Rampart (Divine wall, 4 x 1): cream stone, corner towers, gold parapets;
- Celestine Barricade (Celestial barricade, 3 x 2): sky blue with gold trim, cyan flags;
- Blackstar Barricade (Cosmic barricade, 3 x 2): night black with gold trim, violet banners;
- Starwheel Hall (Cosmic room, 3 x 3): deep blue with gold, a raised keep, purple banners.

Round 1 (`r1-desktop-*.jpg`, desktop) and round 2 (`r2-phone-stormglass-keep-starwheel-hall.jpg`, phone from above the plaza): each reads as a distinct fortress of the family, its colours tell the tiers apart, and nothing clashes. No change needed.

## Code

`src/ReplicatedStorage/Shared/Util/TurretDesigns.lua`: the 7 variant branches (Railgun, ArcaneBallista, BoilerMortar, PrismEmitter, AngelLance, ClockworkCannon, TeslaTower) and each builder's header comment. Pushed to Studio; the manifest line matches.

## Open

- The Divine to Cosmic light pillars (tier VFX) cover the top of every tall turret from the front; that is the tier effect, not the variants.
- Real phones often run a lower graphics level with less bloom than the emulator at level 10, so the phone shots are the worst case.
