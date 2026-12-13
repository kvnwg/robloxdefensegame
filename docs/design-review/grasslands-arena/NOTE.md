# Grasslands arena: art-direction rework

## What makes the reference frames look premium (docs/reference/art-direction)
- **One asset family.** Every post, fence, lantern, roof and rock shares the same chunky proportions, the same
  wood/stone palette and the same soft bevels. Nothing is a default grey block.
- **Light pools.** Warm hanging lanterns on wooden posts make round pools of light on a cool, dark ground. The
  contrast (warm vs blue) is the mood; the lanterns also lead the eye along the paths.
- **Dense, composed dressing.** Fences, posts, signs, rocks and plants sit in deliberate groups along paths and
  around buildings. There are no empty fields and no evenly scattered clutter.
- **Framing.** Tall trees and buildings close the view on every side; the world edge is never visible.
- **Atmosphere.** Soft distance fog and a unified grade make the background fall back.

## Plan
- Kit: `ServerStorage.ArtKit.Grasslands`, built by `MapTools.ArtKit.Grasslands` (house style of the approved lobby:
  soft canopy trees, layered pines, bevel caps, faceted rocks, warm lanterns). Placement helper
  `MapTools.ArtKit.Place` (explicit coordinates, lane and build-area checks, fences that follow slopes).
- Base: a lit stage. Low cobblestone walls, planters and hedges on a ring at r 117 just outside the buildable
  radius (110), stone gate pillars with lanterns framing each lane, feature trees behind the ring.
- Lanes, each with its own character:
  - **North: old farm road.** Fenced dirt road, farmstead (cottage, well, hay, cart, crates) on the flat east of the
    road, the windmill landmark on the hilltop behind it (visible from the base), a planted flower field west.
  - **East: forest edge and rest stop.** Road through a valley: birch grove north, a rest stop with bench, campfire
    and signpost south, a forest line on the southern ridge with a lone blossom tree on a rock outcrop.
  - **South: meadow pond.** A pond with reeds and stepping stones in the south-east meadow, an orchard and a
    thatched cottage with a garden west of the road.
  - **West: watchtower hill.** Ruined tower landmark on the north-west hill, rocks and a pine wood along the road,
    an old campsite.
- Edges: a near layer of pine/oak forest and faceted crags on the edge mountains, a far layer of snow-capped
  mountains outside the map, faded by the atmosphere.
- Lights: lanterns every ~38 studs along each lane on alternating sides (arms over the road), lanterns at each
  vignette, gate pillars at the base. Practical lights have shadows off.

## Revision log
(see below)

- Kit rocks: r1 boxy plastic slabs with flat moss ovals (r1-kit-rocks-boxy.jpg). r2: faceted chunks, warmer stone, moss raised onto the shoulders (r2-kit-rocks-faceted.jpg).
- Base rim: r1 too thin, read as a ring of dots (r1-base-rim-thin.jpg). r2: low walls + planters + scaled hedge + feature trees frame each arc (r2-base-rim-framed.jpg).
- North lane: r1 farmstead on a steep slope, fences floating (r1-north-farm-on-slope.jpg). r2: farm moved to the flat at (88,-152), windmill on a flattened hilltop pad, fences settled to the ground (r2-north-lane-eye.jpg).
- Lighting: Atmosphere Haze 1.4 washed out the middle distance; lowered to 0.9.
- East lane: r1 the right-hand slope next to the road was bare (r1-east-lane-bare-right.jpg). r2: added a roadside oak, blossom, bushes, flowers and a rock (r2-east-lane-eye.jpg).
- South lane: r1 had broken fence stubs where the lane check refused segments, plus a signpost seen edge-on that read like a cross (r1-south-lane-broken-fences.jpg). r2: removed the stubs and the signpost, and added an oak/hay meadow on the east side (r2-south-lane-eye.jpg).
- South pond: r1 the water leaked under thin grass around the bank, and the bench and lamp stood on an island (r1-south-pond-flooded.jpg). r2: refilled the area and carved a clean two-lobe basin with a shelf and a mud bed, then re-dressed it: reed clusters, stepping stones, birches, a blossom tree, a bench and lamp on the north bank (r2-south-pond-rebuilt.jpg).
- West lane: r1 had a dark mud hollow north of the road (r1-west-lane-mud-patch.jpg). r2: repainted it as LeafyGrass and dressed the hollow with oaks, flowers and hay (r2-west-lane-eye.jpg).
- West tower: r1 the ruin was too small to read as a landmark, and the large summit rock read as a pyramid (r1-west-tower-small.jpg). r2: scaled the tower x1.3, added pines, a lamp and flowers, and swapped in smaller rocks (r2-west-tower.jpg).
- Edges: r1 the overview showed only the terrain ridge (r1-overview-no-edge.jpg). r2: added a near tree line along the foot of the edge mountains (gaps at the spawn lanes), cliffs and pines in the corners, and a far ring of 32 snow-capped Mountain models outside the boundary for a layered horizon (r2-overview-edge-ring.jpg, final-day-edge.jpg).
- Night: r1 the lantern pools were faint and the middle distance black (r1-night-dim-lanterns.jpg). r2: lantern lights 22/1.3 -> 26/2.2, gate pillars 24/1.4 -> 28/2.3, night OutdoorAmbient (70,86,146) -> (86,102,164) (r2-night-warm-pools.jpg). Remaining issue: close Terrain.Decoration grass still looks over-bright at night. Lighting.Technology is not Future yet (only the user can set it), which should help.
- Phone (iPhone 17 Pro, real play camera): r1 the tall decoration grass hid the ground and approaching enemies (r1-phone-tall-grass.jpg). r2: Terrain.GrassLength 0.7 -> 0.45 (r2-phone-short-grass.jpg). The HUD covers a lot of the phone screen, but that belongs to the UI pass.

## Finals
- final-day-overview.jpg, final-day-north/east/south/west-lane.jpg, final-day-south-pond.jpg, final-day-west-tower.jpg, final-day-edge.jpg, final-night-north-lane.jpg, final-phone-iphone17pro.jpg
