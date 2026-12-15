# Swamp arena: review note (World 4)

The plan is in `PLAN.md`. The old map is in `r0-old-aerial.jpg` and `r0-old-lane.jpg`.

## What was built

- **Kit:** `ServerStorage.ArtKit.Swamp`, 58 models built by `MapTools.ArtKit.Swamp`. `G.BuildOnly(names)` rebuilds some of them. All are faceted SmoothPlastic, with moss caps and hanging moss strands.
  - **Trees:** bald cypresses in four sizes. Crowns are flat hexagonal pads; the light `CypressEdge` build is for the far edge belt. Also mangroves on prop roots, a weeping willow, snags, and giant far-edge trees.
  - **Plants:** reeds with cattails, lily pads with a lotus, ferns.
  - **Glow-shrooms:** clusters and giants in lime, violet and teal.
  - **Ground:** hummocks, logs, stumps, bog bubbles, fireflies.
  - **Stone and lights:** rocks and broken columns in blue-grey slate, low walls, planters, totems with lime flames, crooked lantern posts, braziers.
  - **Buildings:** stilt houses (tin, thatch, large), boardwalks, a pirogue, net racks, the lantern tower, and two reed-thatched stilt shelters (`Shade = true`).
  - **Landmarks:** the sunken temple, the frog idol, the witch hut on its stump, and the giant mushroom.
- **Map:** placed by `MapTools.SwampDecor` through `ArtKit.Place`:
  - `Init`, `Backup`, `Clear`, `Terrain`, `Ground`, `Rim`, `Roads`, `Village`, `Grove`, `Hollow`, `Temple`, `Ponds`, `Clusters`, `Edges`, `Finish`.
  - `ClearGroup(name)` removes one area so it can be placed again.
  - About 17.8K decor parts, stored with `WorldMapCapture.Capture("Swamp")`.
  - The old decor and terrain are in `ServerStorage.SwampDecorBackup` and `SwampTerrainBackup`.
- **Scenes:**
  - East: the stilt village on a dug lagoon, with the lantern tower.
  - South: the glow-shroom grove round the giant mushroom.
  - West: the witch's hollow on a lily pond.
  - North: the sunken temple in its pond, with the frog idol.
  - Base rim: four thatched stilt shelters at r 146, which are the poison fog shelters.
  - Roads: crooked lime lantern posts, and each road has its own roadside.
  - Edges: mossy banks at the foot of the rock wall, a belt of giant cypresses, and colossal trees beyond the boundary.
- **Ground (`D.Ground`):** three tones instead of flat mud:
  - deep moss round the plaza and the rim;
  - olive sedge meadows (Grass, so blades grow) on the open flats;
  - wet mud between them.

  Roads, ponds and scenes are left alone.
- **Look (`Worlds.Swamp.Lighting`):** a low warm sun at 16.2 and olive haze. The horizon gets a green band, and toward the sun a warm glow. Shadow fill is lifted. Terrain colours are mud (98, 86, 62), moss and olive sedge. Water is murky teal.
- **Poison fog (`WeatherController` `LOOK.PoisonFog`):**
  - a dense, sickly olive-green Atmosphere and a cloud deck, with the world's sky kept;
  - slow glowing spores that drift down to eye level (new look fields `Life` and `Glow`);
  - the hazard pill under START WAVE.

## Critique rounds

1. **Green wash (`r1-green-wash.jpg`).** Sky, haze and ground were all one saturated green, with no warm light, and the scenes were lost in it.
   - Thinning the haze (`r1-haze-too-thin.jpg`) brought back the Grasslands' cheerful cyan sky.
   - The fix is an olive haze (Haze 2.1, Color (170, 168, 120)). It gives a green band on the horizon looking away from the sun and a warm glow looking into it (`r2-west-into-sun.jpg`).
2. **Ground (`r1-aerial-layout.jpg`, `r2-mud-dark.jpg`).** Mud covered 62% of the ring outside the plaza and rendered almost black. The camouflage moss blotches didn't help.
   - Two causes were found:
     - The build area (r 70–112) was never painted.
     - The old moss pass skipped all flat ground. Its water check ("surface below -1.4") also caught the flat ground, because smooth terrain's filled height sits about 2 studs under the visible surface.
   - `D.Ground` now skips columns that actually hold water. Moss covers about 70% of the rim, and mud is lighter (`r2-moss-rim.jpg`). Olive sedge was added on the flats.
3. **Edges.** The planned dense belt (a cypress every 32–48 studs, plus willows and mangroves) would have taken the map past 19K parts.
   - From the plaza the edge is 450+ studs away in haze. So it is now one light cypress (27 parts: single-slab pads, 3 roots) every 52–74 studs at 1.3–1.8x, with a smaller one in front now and then (`r2-north-edge.jpg`).
4. **Kit weight.** Reed clumps went from 7 blades + 3 cattails to 5 + 2. Willow curtains went from 34 fronds to 23 wider ones, with the same cover. Cypress moss strands went from 13 to 9. Every placed copy was swapped in place, which saved 1.3K parts.
5. **Temple (`r2-temple-all-green.jpg`).** The temple, the idol and the moss were one green mass.
   - Cause: the green-grey stone turned lime under the lime point lights and the green ambient light.
   - Fix: the kit's stone is now a cool blue-grey slate, so the moss caps and lime runes stand out (`final-temple.jpg`). All 958 placed models were swapped to the rebuilt kit.
6. **Witch's hollow (`r2-hollow-copy-paste.jpg`).** Five identical willows in a row read as copy-paste. The far bank now mixes willows, prop-rooted mangroves and dead snags at 0.8–1.35x (`final-hollow.jpg`).
7. **Fog (`r2-fog-mint.jpg`).** The first poison fog was a flat mint filter. It is now darker and yellower, so it reads as poison (`final-fog.jpg`).

## Checked in a run

- Lighting loads in the Swamp run, and the Output is clean.
- **Routes:** 36 monsters (Bog Lurkers, Mud Hulks, Peat Turtles, Spore Sprayers) from all four gates reached the plaza within 15 s.
- **Shelter:** during poison fog the player is Poisoned outside. Under the east rim shelter it clears (Sheltered), and it comes back outside.
- **Phone:** with and without the fog (`final-phone.jpg`, `final-phone-fog.jpg`), the scenes read between the HUD pieces and the hazard pill fits under START WAVE.

## Notes

- **Budget:** at 17.8K decor parts the Swamp is the heaviest world so far (Snow 14.5K, Desert 11.1K, Grasslands 10.7K). Most parts are small: reeds, strands and fronds. With streaming on this should be fine, but check it on a real phone after publishing. If it stutters, the cheapest cuts are reed clumps around the old ponds and the cluster trees.
- **Plaza:** the Swamp plaza (arena-plaza pass) reads quite lime under the new light. It is left as reviewed then.
- **Backups:** delete `SwampDecorBackup` and `SwampTerrainBackup` after review.
