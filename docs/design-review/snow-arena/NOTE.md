# Snow arena: review note (World 3)

Plan: `PLAN.md`. Before: `r0-old-aerial.jpg`, `r0-old-lane.jpg`, `r1-blizzard-old.jpg`.

## What was built
- **Kit** (`ServerStorage.ArtKit.Snow`, built by `MapTools.ArtKit.Snow`): one faceted family, with thick white snow caps on every top face.
  - **Plants:** pines in five sizes (small to the tall edge pines, a five-tier fir), a dead snag, a frosted rime tree, juniper and berry bushes, frost tufts.
  - **Rocks and ice:** slate rocks, ice blocks, spires, ice shards, crystal clusters (cyan cores that glow), snow drifts, frozen puddles.
  - **Edge:** two crag shapes (three steep slate peaks with snow on the top 42%) and big far peaks.
  - **Built:** low stone walls with icicles, juniper planters, gate pillars with runes and a fire bowl, lantern posts, braziers, a campfire.
  - **Buildings:** warming huts (red and blue, `Shade = true`), log cabins with snowy roofs, smoking chimneys and glowing windows, a long lodge with antlers and banners, fishing huts on skids, a jetty.
  - **Props:** log piles, sleds, crates, barrels, signposts, a well, banners.
  - **Landmarks:** a frozen waterfall between two crag peaks, a giant ice spire, rune stones, a rune monolith, a dolmen, cairns.
- **Map** (`MapTools.SnowDecor`, stored with `WorldMapCapture.Capture("Snow")`, about 14.5K parts):
  - **Terrain** (`D.Terrain`): grass turned to snow everywhere; an ice lake in the NE basin; flat pads in the SE hollow for the hamlet; a rounded snow dome with a flat top for the shrine.
  - **Base rim:** four warming huts at r 146 between the roads (Frost thaws under them), braziers, low walls that follow the slope (`settleWalls`), planters, and gate pillars at each road mouth.
  - **Roads:** lantern posts on alternating sides, drifts, tufts and edge rocks. Each road has its own roadside: pine road N, fence road E, ice road S (crystals, shards, puddles), cairn road W with a hunters' camp.
  - **Scenes:**
    - North-east: a frozen lake with red and blue fishing huts, a jetty, a campfire and the frozen waterfall.
    - South-east: the woodcutters' hamlet in its hollow: the lodge, cabins, a well, braziers, banners, woodpiles and a lantern path.
    - South-west: the crystal grove around the giant ice spire, with crystals climbing the peak's flank.
    - North-west: the frost shrine on its dome: the monolith in a ring of tall rune stones, braziers, a cairn path, a dolmen lower down, rocks breaking through the slope.
    - A pine hill north of the base.
  - **Edges:** a belt of tall pines, then a varied wall of snowy crags, then 16 far peaks (streaming Persistent).
- **Look:** `Worlds.Snow.Lighting`, a low winter sun at clock 15.9 with long blue shadows, plus:
  - an ice-blue haze;
  - a cool grade with no extra saturation;
  - `TerrainColors` (white snow, glacier and ice blues, blue-grey rock and slate).
- **Blizzard** (`WeatherController` `LOOK.Blizzard`): an ice-blue whiteout Atmosphere, a grey-white cloud deck, and 420 bigger flakes a second around the camera. The cartoon sky stays (a look without `Cover.Sky` no longer hides the world's sky); its blue tints the haze, which suits snow.
- **Plaza** (`ArenaPlaza` Snow style): the slate moved from lavender to blue-grey and the lamps from orange to warm yellow.

## Critique rounds
1. **Round 1** (`r1-hamlet.jpg`, `r1-grove.jpg`):
   - The hamlet, lake and grove read well.
   - The edge cliffs were tall boxes that looked like a city of skyscrapers.
   - The shrine plateau was cut flat into a rock stump.
   - Low walls stepped down slopes, leaving gaps.
   - The frozen falls were small grey boxes.
   - Lit snow and the plaza had a pink cast.
   - The first decor pass was 26.9K parts.
2. **Round 2** (`r2-plaza-north.jpg`, `r2-shrine.jpg`):
   - The box cliffs became faceted crags. They now read as jagged snowy mountains.
   - The shrine is a smooth dome, but too bald, and the monolith was too small to see from the base.
   - The parts were cut to 14.3K: three-tier pines, single-wedge crystal tips, a wider edge belt.
3. **Round 3** (`r3-plaza-north.jpg`, `r3-lake.jpg`, `final-*.jpg`):
   - **Pink cast:** it came from the warm lights, not the sky. The orange point lights (plaza lamps, braziers, lanterns, windows) washed the blue-white snow pink. They are now yellower, smaller and dimmer, and the Snow plaza lamps are warm yellow.
   - **Frozen falls:** rebuilt as two steep crag peaks around a ledge, with bulging pale ice columns spilling into a frozen pool.
   - **Shrine:** monolith ×1.5, a wider ring of tall rune stones, and rocks, a spire and pines breaking through the dome.
   - **Blizzard:** the old look was a few white dots under a clear sky (`r1-blizzard-old.jpg`). It is now a real whiteout (`final-blizzard.jpg`).

## Checked in a playtest
- **Enemy routes:** enemies from all four gates walk the roads to the centre.
- **Shelter:** standing in each warming hut sets `Sheltered` and thaws Frost. In the open, Frost builds, and fast in a blizzard.
- **Weather:** the blizzard ends cleanly. The world's Atmosphere and sky come back, and the cloud deck is removed.
- **Output:** no errors.
- **Phone:** in `phone-plaza.jpg` and `phone-south.jpg` (iPhone), the hamlet roofs, crags and pines show between the HUD pieces.

## Left as is
- 13 placements were skipped by the lane and overlap rules: 2 lantern posts, 8 fence sections on the fence road where the route bends, 1 rock and 2 far pines near the gates.
- The Edit-mode backups `ServerStorage.SnowDecorBackup` (old decor) and `SnowTerrainBackup` (terrain before the reshaping) can be deleted after review.
