# Volcano arena: review note (World 5)

The plan is in `PLAN.md`. The old map is in `r0-old-aerial.jpg` and `r0-old-lane.jpg`, and the height map with the enemy routes in `r0-heightmap.png`.

## What was built

- **Kit:** `ServerStorage.ArtKit.Volcano`, 64 models built by `MapTools.ArtKit.Volcano`. `G.BuildOnly(names)` rebuilds some of them. All are faceted SmoothPlastic.
  - **Rock:** black basalt column clusters (the signature shape) with ash-grey caps, faceted rocks with glowing seams, obsidian spires and shards, crags, volcanic plugs.
  - **Lava and heat:** lava pools, vents, cracked slabs, steam vents, a geyser cone, sulphur mounds, fire crystals growing out of rock.
  - **Plants:** faceted tapered charred trees with ember cracks, ash shrubs, ember grass, ember-bloom planters.
  - **Built pieces:** basalt low walls, braziers, iron lantern posts with caged lava lanterns, fire pillars, four basalt-column rim shelters (`Shade = true`).
  - **Scenes:** the Great Forge (furnace mouth, chimneys, anvils, casting trough, smithy), the fire temple, rune obelisks and banners, the dragon skull, ribs, vertebrae and bones.
  - **Backdrop:** concave far volcano cones with lava streams down the ridges, and one great volcano.
- **Map:** placed by `MapTools.VolcanoDecor` through `ArtKit.Place`:
  - `Init`, `Backup`, `Clear`, `Terrain`, `Ground`, `Rim`, `Roads`, `Forge` (with `LavaLake`), `Springs` (with `PoolSteam`), `Temple`, `Graveyard`, `Clusters`, `Edges`, `Finish`.
  - `ClearGroup(name)` removes one area so it can be placed again.
  - About 12.4K decor parts, stored with `WorldMapCapture.Capture("Volcano")`.
  - The old decor and terrain are in `ServerStorage.VolcanoDecorBackup` and `VolcanoTerrainBackup`.
- **Scenes:**
  - East: the Great Forge on its shelf, above a dug lava lake (`final-forge.jpg`).
  - South: the springs, a turquoise pool in a cream sinter bowl with steam, sulphur mounds, steam vents and fire crystals, and the geyser on a terrace behind (`final-springs.jpg`).
  - West: the fire temple on its plateau at the end of an avenue of rune obelisks and red banners (`final-temple.jpg`).
  - North: the dragon graveyard, a horned skull at the foot of a hill with ribs and vertebrae arching out of an ash hollow (`final-graveyard.jpg`).
  - Base rim: four basalt-column shelters at r 146 with braziers, low walls and planters; fire pillars at each road mouth.
  - Roads: ash tracks with caged lava lanterns on alternating sides.
  - Edges: obsidian spires and a crag on the mountain wall, a charred belt in front, and five far volcanoes beyond (Persistent streaming).
- **Look (`Worlds.Volcano.Lighting`):** dusk at 15.2 under a smoky orange sky (free Creator Store "Sunset Skybox Orange Yellow Clouds", model 84076764828389).
  - A cool violet ambient and low environment light keep the shadows from going orange.
  - Terrain is near-black: basalt, rock, ash flats, rust and cooled lava. Pale sinter and sulphur appear only round the springs.
  - The water is turquoise.
  - `LightingService` `TERRAIN_DEFAULTS` now resets Basalt, CrackedLava and Asphalt too.
- **Lava rivers (`Mechanics.LavaRivers`):**
  - Rivers now follow the ground: a thick body sunk into the terrain, a broken brighter seam, dark crust banks, tapered ends, and a light with embers every few segments.
  - New data in `Worlds.Volcano.Mechanics.LavaRivers`:
    - `MinR`/`MaxR`, `MinLen`/`MaxLen`.
    - `MaxRise`: a river is never laid over a hill.
    - `Avoid`: the four scenes stay clear.
    - Rivers keep 50 studs apart.
- **Eruption (`WeatherController` `LOOK.Eruption`):** a grey-brown ash haze and glowing embers drifting down for `Duration` (9 s), plus the banner, warning rings and falling rocks as before. The sky is kept, so the far volcanoes stay visible.

## Critique rounds

1. **Everything one orange.** The first dusk light made sky, haze, ground and shadow one hue.
   - Fixes: less haze and environment light, a cool violet ambient, darker terrain colours.
   - The clock went to 15.2, because at 16.3–17.3 a rim hill shadowed the plaza.
2. **Skies.** Rejected:
   - a dark sky with a blue haze;
   - a bright cartoon sky that turned the haze teal;
   - old red skyboxes with visible seams.

   The painterly smoky-orange one is seamless and keeps the haze warm.
3. **Edges.**
   - Tall column stacks on the mountain wall read as skyscrapers, and the big crag as a stepped pyramid. Both were removed, along with the far spires.
   - The far volcanoes didn't clear the ridge, so they were scaled ×1.75 (the great one) and ×2.4. Their pale ash bands read as tent stripes, so they were darkened.
4. **Lava lake.** It took five tries:
   - a bright yellow disc;
   - a flat red rug with square crust;
   - a "pizza" of glossy ellipsoids;
   - giant slabs from the scaled kit pool;
   - the final one: concentric glowing rings, faceted crust rafts and a broken ring of basalt chunks on the shore.

   An uphill lava channel read as a door on the hill, so it was removed with its bridge and crane.
5. **Springs (`r2-springs-plates.jpg`).**
   - The rimstone terraces read as stacked plates (one sat on a rock spire), and the mud pots read as buttons. Both are gone.
   - Only the middle of the basin showed water: smooth terrain draws its surface about 2 studs above the filled height, so a floor just under the water level showed as a dry dark flat. `basin` now keeps underwater floors 3 studs below the surface right up to the rim.
   - Steam and a turquoise glow over the pool make it read as hot from the plaza.
   - Two earlier terrain bugs were fixed: repainting drained the pool (`reshape` now keeps water above the new surface), and the sinter pass painted a whole peak white.
6. **Dragon skull (`r2-skull-head-on.jpg`).** Head-on it was a small white box with horns.
   - It is now 2.6× and turned 42°, so the plaza sees its profile.
   - The kit's bone colour went from (226, 214, 190) to (200, 186, 160), because pale bone glared white in the dusk light.
7. **Lava rivers (`r2-river-floating.jpg`).** The first restyle ran straight over a hill like a floating board with yellow lane markings. Rivers now hug the ground, skip hills and use a seam closer to the body colour (`final-lava-river.jpg`).
8. **Eruption (`r2-eruption-red.jpg`).** A red haze turned the whole scene one orange. It is now a grey-brown ash haze with embers (`final-eruption.jpg`).

## Checked in a run

- The look loads from the data in the run (sky, clock, terrain colours), and the Output is clean.
- **Routes:** Basalt Juggernauts (the slowest, speed 8) from all four gates reached the player at the plaza within 50 s.
- **Lava rivers:** three rivers, each clear of the scenes, rebuilt every wave.
- **Phone (`final-phone.jpg`):** the scene reads between the HUD pieces.

## Notes

- **Draw distance:** at Automatic graphics quality the play client draws nothing past roughly 500 studs, so the mountain wall (r 540+) and the far volcanoes disappear and the red skybox horizon shows instead. It reads as a lava glow (`final-far-automatic-quality.jpg`). At high quality the wall and the far volcanoes with their lava streams show (`final-far-high-quality.jpg`). Edit mode always draws them. The same applies to every world's far ring.
- **From above** (`final-aerial.jpg`), the far volcanoes' ash bands still look striped. From the player's height they don't.
- **Budget:** 12.4K decor parts (Swamp 17.8K, Snow 14.5K, Desert 11.1K, Grasslands 10.7K).
- **Backups:** delete `VolcanoDecorBackup` and `VolcanoTerrainBackup` after review.
