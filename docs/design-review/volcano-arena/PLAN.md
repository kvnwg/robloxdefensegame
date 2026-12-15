# Volcano arena: art-direction plan (World 5)

## What makes it read as a premium volcano (from `docs/art-direction.md` and the reference frames)

- **One asset family:** chunky, faceted SmoothPlastic, like every kit.
  - Rock is black basalt, often as hexagonal column clusters (the signature shape), with lighter ash-grey caps on top faces.
  - Obsidian is near-black violet with a glassy highlight.
  - Metal is dark iron with bronze trim.
  - Wood appears only charred.
- **Light pools and contrast:** lava orange against black rock is the whole look. Lava pools, vents, cracks, forge mouths and braziers are the practical lights, and they make orange pools on dark ground.
  - The reference frames get their mood from a dark ambient with warm pools. Here the ambient is dark red-brown, and the pools are lava.
- **Value contrast, not one colour:** the Swamp's first round drowned in one green. The Volcano must not drown in brown murk. So:
  - Roads and the plaza flats are light ash-grey against black basalt.
  - Two colour pops break the orange: sulphur yellow and turquoise acid pools in the south springs, and red and gold banners at the west temple.
  - The sky stays readable: a smoky dusk with an orange horizon, not a brown fog wall.
- **Composed density:** four scenes in groups, each with one landmark you can steer by, and open ash flats between them.
  - Volcano plants are rare, so sparse is in character, and the part count can stay lower than the Swamp's.
- **Framing:** a near belt of charred trees, obsidian spires and basalt crags with glowing seams. Beyond it, far volcano cones with glowing craters and smoke plumes fade into the haze. One great erupting volcano in the east is the hero backdrop, where the old map had its caldera.

## Audit of the old Volcano (worst first; `r0-old-aerial.jpg`, `r0-old-lane.jpg`)

1. **Look:** there is no `Lighting` table, only a flat stored config. In Edit the map is drowned in a uniform brown fog. With the cartoon sky the lanes read as blue-grey hills. Nothing glows except thin red lines.
2. **Ground:** one dark texture everywhere (Basalt and Rock), so there is no value contrast. The Asphalt roads barely show.
3. **Landmarks and scenes:** there are none. There are a few stone domes, a skull rock and scattered rocks at random.
4. **Terrain:** noisy ridges and peaks right across the map (heights −48 to +190 inside the rim, with Spawn3 on a ridge at Y 107). The middle distance is a jumble.
5. **Lava rivers** (the mechanic): flat Neon rectangles, 14 studs wide, laid in segments, with no crust and no light. They can cut through anything.

## Layout

The roads run east-north-east (Spawn1, −30°), south-south-east (Spawn2, 60°), west-south-west (Spawn3, 150°) and north-north-west (Spawn4, 240°). The scenes sit in the sectors between them, with mids at 15°, 105°, 195° and 285°. North is −Z.

| Sector | Scene | Landmark |
|---|---|---|
| East (15°) | **The Great Forge** on a lava lake: a basalt forge hall with a glowing furnace mouth, two smoking chimneys, a lava channel into casting troughs, anvils, a crane pouring a crucible, stone bridges over the lava, and a lava fall off a basalt bluff behind it | the **forge** and its **lava fall** |
| South (105°) | **Sulphur springs**: terraced turquoise acid pools with yellow sulphur rims, steaming vents, bubbling mud pots, fire-crystal clusters | a tall **geyser cone** with a steam plume |
| West (195°) | **Fire temple** on the old ridge (shaped into a plateau): a stepped basalt temple with an eternal flame, red and gold banners, an avenue of rune obelisks and guardian dragon-head statues | the **temple's eternal flame** |
| North (285°) | **Dragon graveyard** in a charred forest: a giant horned dragon skull half-buried in ash with glowing eyes, ribs and vertebrae arching out of the ground, charred trees with ember-lit cracks, bones | the **dragon skull** |

- **Roads:** light ash tracks. An iron lantern post with a caged lava lantern every 45 studs, on alternating sides. Each road has its own roadside:
  - Spawn1: obsidian spires and steam vents.
  - Spawn2: the forge's slag heaps, ore carts and crates.
  - Spawn3: sulphur vents and crystals.
  - Spawn4: charred trees and bones.
- **Base rim (r 146):** four basalt-column shelters on the sector mids, with a slab roof and a hanging lantern (`Shade = true`, kept for consistency; no Volcano mechanic needs shade). Around them sit braziers, basalt low walls and ember-bloom planters, and a fire pillar (an obelisk with a fire bowl) either side of each road mouth.
- **Terrain:**
  - Dig the lava lake basin (E) and the springs' terraces with turquoise water (S). Shape the west ridge into a temple plateau, and the north into a shallow ash hollow.
  - Paint the open ground in tones: ash flats round the plaza and rim, black basalt on slopes, rust-red iron-oxide patches on hills, and cooled lava fields (CrackedLava, with glowing cracks) in the old lowlands.
- **Look:**
  - `Worlds.Volcano.Lighting`: a low red-gold sun at dusk. The Atmosphere Color is a warm orange toward the sun, the Decay a smoky violet-brown away from it. The ambient is a lifted dark red-brown, so the shade still reads. Bloom is strong for the lava, contrast +0.18. A dusk skybox from the free library replaces the cartoon sky, if a stylized one fits.
  - `TerrainColors` for basalt, ash, rust and cracked lava.
  - Turquoise `Water` for the acid pools.
- **Lava rivers:** each strip gets a dark crust border, a glowing core, a few lights and embers. Strips skip the four scenes (an `Avoid` list in `Mechanics.LavaRivers`).
- **Eruption:** a short ash-and-ember look in `WeatherController` (darker red haze, glowing embers falling), on the storm pattern.
- **Budget:** about 13K parts.
