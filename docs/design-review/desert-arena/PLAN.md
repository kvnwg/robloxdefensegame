# Desert arena: art-direction plan (World 2)

## What the reference frames teach (docs/reference/art-direction), applied to a desert
- **One asset family:** the reference village shares the same chunky proportions, timber/plaster palette and bevels
  everywhere. Here: every rock, wall, pillar and tower is sandstone with the kit's lighter bevel cap. Every
  cloth is the same striped red / cream / teal weave, and every post is the same weathered wood. Nothing is a
  default green bar (today's cacti) or a grey block.
- **Light pools and contrast:** warm practical lights against a cool ambient. The Desert has no night, so the
  contrast comes from the sun: hard warm light, long late-afternoon shadows, and cool shaded undersides of
  awnings and arches. Braziers and lanterns carry the sandstorms (amber dusk).
- **Composed density:** props in deliberate groups (a market, a camp, an oasis), not evenly scattered.
- **Framing:** the old grey edge mountains with white tops read as snow. Replace them with banded sandstone
  cliffs (near) and big mesas and buttes (far), faded into a warm haze.
- **Atmosphere:** warm sand-coloured haze, so the distance turns golden, not grey.

## Audit of the old Desert (worst first)
1. Cacti were bright green plain bars (150 of them), the cheapest-looking thing in the game.
2. The edge mountains were grey Rock with white Limestone tops, so they looked like snowy mountains.
3. The ground was bleached near-white sand with pink blotches, flat and without warmth.
4. Mesas, arches, ruins, bones and rocks were spread evenly over the map. Nothing was composed, and there
   were no landmarks to steer by.
5. The roads were a dark grey smear with ragged edges.
6. Grass grew near the centre of a desert.

## Layout
The roads are the diagonals: NE (Spawn1), SE (Spawn2), SW (Spawn3), NW (Spawn4). The scenes sit in the four
sectors between the roads, each on terrain that suits it:

| Sector | Terrain | Scene | Landmark |
|---|---|---|---|
| East (between NE and SE) | basin, about -15 | **Oasis**: pond, palms, reeds, a palm-leaf pergola (shade), a well, a few tents | a palm grove around the water |
| South (between SE and SW) | flat, about -5 | **Caravan camp**: striped tents and market stalls (shade), pots, rugs, crates, a wagon, braziers | a mudbrick windcatcher tower |
| West (between SW and NW) | ridge, +10 to +17 | **Temple ruins on the hill**: stepped platform, columns, a doorway wall, obelisks, giant stone feet | the temple, visible from the base |
| North (between NW and NE) | plain rising to a hill | **Mesa canyon**: mesas, hoodoos, a fossil ribcage, dead trees | a great natural rock arch |

- **Roads:** packed earth with short runs of edge stones, a torch post every ~40 studs on alternating sides,
  and roadside groups that match the scenes either side:
  - NE: canyon road (hoodoos, a broken cart).
  - SE: palm road (palms, water jars, a shade awning).
  - SW: pilgrim road (obelisk milestones, fallen columns).
  - NW: bone road (bones, dead trees, spires).
- **Base rim (r about 117):** sandstone low walls and agave planters, sandstone gate pillars with braziers at
  each road mouth, and four shade pavilions between the roads, so there is shade from the heat close to the
  base.
- **Edges:** near layer of banded sandstone cliffs along the map rim with gaps at the gates; far ring of big
  buttes and mesas outside the boundary, faded by the haze.
- **Terrain:** a warm palette (sand #E7C58A, sandstone #D29A5C, clay rock, warm packed-earth roads), and grass
  turned into sand.
- **Lighting** (`Worlds.Desert.Lighting`, new):
  - Sun: late afternoon (long shadows), warm golden sun, ambient #A88A6A.
  - Haze: warm #E8C89A.
  - Grade: saturation +0.12 and a warm tint.

## Kit (`ServerStorage.ArtKit.Desert`, built by `MapTools.ArtKit.Desert`)
| Group | Models |
|---|---|
| Plants | saguaros (3), barrel cactus, prickly pear, palms (2), dead tree, agave, dry tuft |
| Rocks | sandstone rocks (3 sizes), hoodoo, mesa, cliff (edge), butte (far) |
| Built | rope fence, low wall, planter, gate pillar with brazier, torch post, brazier |
| Cloth (shade) | tent, market stall, shade pavilion, oasis pergola |
| Props | pots, crate, barrel, rug, cart, signpost, well, banner, bones |
| Landmarks | rock arch, temple, obelisk, broken column, giant stone feet, windcatcher tower, fossil ribcage |
