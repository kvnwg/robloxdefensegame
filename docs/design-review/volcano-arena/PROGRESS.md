# Volcano arena: progress (resume note)

Updated after every step, so the work can be picked up if a session stops.

## Done
- Plan written (`PLAN.md`); before shots `r0-old-aerial.jpg`, `r0-old-lane.jpg` and a height map with the enemy routes (`r0-heightmap.png`).
- In Studio (place file only, save with File > Save to File):
  - The Edit map is the Volcano (`WorldMapCapture.Restore("Volcano")`).
  - The enemy routes are stored in `ServerStorage._ArtRoutes`.

## Next
1. Kit written and built in Studio (64 models, 2,383 parts; `ServerStorage.ArtKit.Volcano`, preview `workspace.ArtKitPreview`). Screenshot and critique it.
2. Placer `MapTools.VolcanoDecor`: Terrain, Ground, Rim, Roads, Forge (E), Springs (S), Temple (W), Graveyard (N), Clusters, Edges, Finish.
3. `Worlds.Volcano.Lighting` (dusk sky, orange haze, terrain colours, turquoise water).
4. Lava rivers: crust, lights and an `Avoid` list. Add an Eruption look in `WeatherController`.
5. Screenshots on desktop and phone, two critique rounds, then `WorldMapCapture.Capture("Volcano")`, restore the Grasslands in Edit and delete `_ArtRoutes`.
6. NOTE.md, CLAUDE.md (Built so far, checklist, Testing), manifest, commit and push.

## After the Volcano
Pause world building (user decision 2026-12-15) and work through `docs/design-review/request-check.md`.
Resume the Ocean Islands, Haunted Forest and Sky Realm after 2026-12-16, 1 PM EST.
