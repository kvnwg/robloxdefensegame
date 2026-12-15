# Snow arena: art-direction plan (World 3)

## What the reference frames teach (docs/reference/art-direction), applied to snow
- **One asset family:** every pine, rock, cliff and wall shares the same chunky faceted shapes and the same
  snow treatment. Snow lies as thick, soft white caps on top faces (snow on every tier of a pine, on roofs, on
  rails, on rock tops), and the colour underneath shows at the edges. Timber is one warm brown. Stone is one
  blue-grey slate. Ice is one pale cyan, translucent where it is thin.
- **Light pools and contrast:** "cold blue vs ember glow". A low winter sun gives warm light on the snow and long
  blue shadows. Warm practical lights (campfires, braziers, lantern posts, cabin windows) make orange pools
  against the cool ambient. The crystals add cyan glow as the second accent.
- **Composed density:** scenes in groups (a hamlet, a frozen lake, a crystal grove, a shrine), not even scatter.
- **Framing:** near layer of faceted slate cliffs with snow ledges and pine belts; far layer of big snowy peaks
  faded into a pale blue haze.

## Audit of the old Snow (worst first; `r0-old-aerial.jpg`, `r0-old-lane.jpg`)
1. Pines were stacks of teal boxes (161 of them), the cheapest-looking thing on the map.
2. Ice crystals were plain neon bars standing in the snow.
3. Rocks were white blocks; ten snowmen were scattered at random.
4. The roads were dark grey smears.
5. A patch of green grass sat beside the plaza.
6. No warm light anywhere, so the world was one flat pale blue.
7. Props spread evenly with no landmarks to steer by.

## Layout
Roads run almost N, E, S and W: Spawn1 (N, −70°), Spawn2 (E, 20°), Spawn3 (S, 110°), Spawn4 (W, 200°). The
scenes sit in the four sectors between the roads, on terrain that suits them:

| Sector | Terrain | Scene | Landmark |
|---|---|---|---|
| North-east (−25°) | gentle rise to a glacier basin at r 300–350 | **Frozen lake**: ice sheet, ice-fishing huts, a frozen jetty, reeds poking through | a **frozen waterfall** spilling off the rocks into the lake |
| South-east (65°) | sheltered hollow, about −18, at r 150–250 | **Woodcutters' hamlet**: log cabins with deep snow roofs, smoking chimneys, glowing windows, woodpiles, sleds, a well | a long **lodge** hall with a big chimney |
| South-west (155°) | a rock outcrop at r 250 | **Crystal grove**: blue ice crystals growing out of the rock and snow, glowing cyan | a giant **ice spire** |
| North-west (245°) | a hill at r 200, about +17 | **Frost shrine**: a ring of rune stones with braziers on the hilltop, cairns on the slope | a tall **rune monolith** and a dolmen, seen from the base |

- **Roads:** trampled snow (terrain), a lantern post every ~45 studs on alternating sides, snow drifts and edge
  stones. Each road has its own roadside: N pine road (tall pines close in), E fence road (log fences, sleds,
  log piles), S ice road (small crystal clusters, frozen puddles), W cairn road (cairns and rune stones).
- **Base rim (r ~146):** four **warming huts** between the roads (`Shade = true`, Frost thaws under them, warm
  fire inside), low stone walls with snow caps, juniper planters, and stone gate pillars with braziers at each
  road mouth.
- **Edges:** near layer of faceted slate cliffs with snow ledges and icicles in front of the terrain mountains,
  pine belts at their feet; far ring of big snow-capped peaks outside the boundary, faded by the haze.
- **Terrain:** snow slightly blue (#EEF3FF), glacier and ice pale cyan, rock blue slate (#5E6684), roads in
  trampled blue-grey snow; the grass patch by the plaza becomes snow.
- **Lighting** (`Worlds.Snow.Lighting`, new): low warm winter sun (late afternoon), cool ambient #6A78A8, pale blue
  haze #B8C8EE, tint #E6F0FF, exposure lowered so the snow keeps its shape instead of blowing out.
- **Blizzard:** white-blue dust, the haze closes in; check the horizon (the Desert lesson: haze takes the sky's
  colour).

## Kit (`ServerStorage.ArtKit.Snow`, built by `MapTools.ArtKit.Snow`)
| Group | Models |
|---|---|
| Plants | snowy pines (4 sizes), tall fir, dead snag, rime tree, juniper, berry bush, frost tuft |
| Ground | snow drift, ice shards, pebbles, frozen puddle |
| Rocks | slate rocks (3 sizes), ice block, rock spire, cliff (3 shapes), far peak |
| Ice | crystal cluster (2 sizes) |
| Built | log fence, low stone wall, planter, gate pillar with brazier, lantern post, brazier, campfire |
| Shelter (Shade) | warming hut |
| Village | cabin (2), lodge, ice-fishing hut, jetty, log pile, sled, crate, barrel, signpost, well, banner |
| Landmarks | frozen waterfall, ice spire, rune stone, monolith, dolmen, cairn |
