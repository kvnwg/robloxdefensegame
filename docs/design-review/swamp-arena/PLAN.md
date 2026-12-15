# Swamp arena: art-direction plan (World 4)

## What makes it read as a premium bayou (from `docs/art-direction.md` and the reference frames)
- **One asset family:** chunky faceted SmoothPlastic shapes. Tree crowns are flat octagonal pads, not balls. Every top face of stone or wood wears a soft moss cap, and grey-green moss hangs from branches and eaves. Timber is one weathered brown, stone is one green-grey, water is one murky teal.
- **Light pools and contrast:** "toxic murk, green haze". A low warm sun breaks through a green haze. Lime glows (`#A6FF5A`, mushrooms, lanterns, runes) and warm amber windows and fires are the light pools. Fireflies drift over the water.
- **Composed density:** four scenes in groups, each with one landmark you can steer by. Calm water and open mud between them.
- **Framing:** a near wall of giant bald cypresses and mossy banks, and far giant-tree silhouettes fading into the green haze.

## Audit of the old Swamp (worst first; `r0-old-aerial.jpg`, `r0-old-lane.jpg`)
1. **Ground:** the land is flat grey mud with bright grass blotches. From any height it reads as untextured concrete.
2. **Trees:** cypresses and mangroves are stacks of cubes on sticks; 160 of them are spread evenly.
3. **Mushrooms:** pastel and spread at random, with no glow, so the world has no light pools.
4. **Lighting:** no `Lighting` table of its own, only a flat stored config. No warm light, and the haze is grey-blue.
5. **Water and landmarks:** ponds are small and scattered, with no banks or reeds. There are no landmarks and no scenes.

## Layout
Roads run north-east (Spawn1, −60°), south-east (Spawn2, 30°), south-west (Spawn3, 120°) and north-west (Spawn4, −150°). The scenes sit in the four sectors between them (mids −15°, 75°, 165°, 255°):

| Sector | Scene | Landmark |
|---|---|---|
| East (−15°) | **Stilt village** on a dug lagoon: stilt houses with glowing windows and smoking stovepipes, boardwalks, a dock with pirogues, drying nets | a **trading post** with a tall lantern tower |
| South (75°) | **Glow-shroom grove**: giant mushrooms in lime, violet and teal, fairy rings, bog bubbles, fireflies | a **giant mushroom** about 40 studs tall |
| West (165°) | **Witch's hollow**: a crooked hut on a giant stump over a lily pond, a bubbling cauldron, totems, hanging lanterns | the **witch hut** |
| North (255°) | **Sunken temple**: a mossy stepped temple half-sunk in a pond, broken columns, lime runes | a giant **frog idol** |

- **Roads:** firm mud tracks. A crooked lantern post with a lime lantern every 45 studs, on alternating sides. Each road has its own roadside:
  - Spawn1: an avenue of cypresses with knees.
  - Spawn2: fishing (nets, barrels, a beached pirogue).
  - Spawn3: small glow-shrooms and fireflies.
  - Spawn4: totems and broken columns.
- **Base rim (r 146):** four **reed-thatched stilt shelters** on the sector mids. They have `Shade = true`, so poison fog doesn't hurt you under them. Around them: lanterns, mossy low walls, fern planters, and carved totem gate posts with lime lanterns at each road mouth.
- **Terrain:**
  - Dig the lagoon (E), the temple pond (N) and the witch's lily pond (W), plus a few reed-fringed pools, all with water in murky teal.
  - Grass stays as lush moss patches.
  - The edge rock wall gets mossy banks and a wall of giant cypresses.
- **Look:**
  - `Worlds.Swamp.Lighting`: a warm sun at about 16.8 and a green haze (fog `#4F6A42`, ambient `#3E4A36`), a slight green tint and bloom for the glows.
  - `TerrainColors`: mud `#4A4232`, moss `#5C7A3A`.
  - Water colour through a new `Lighting.Water` table.
- **Poison fog:** a dense lime-green Atmosphere, a sickly cloud deck and drifting spores (the Desert/Snow storm pattern).
- **Budget:** about 14K parts, the same as Snow.
