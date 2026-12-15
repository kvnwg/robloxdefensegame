# Arena plaza (audit step 6, work in progress, 2026-12-14)

**Status: built and playtested, visual review not finished.** Studio's 3D view stopped drawing (black in Edit
and Play, the 2D UI still drew) before the round 2 screenshots in the real world lighting, so the plaza is not
signed off yet. The r1 shots below were taken in Edit, which uses the lobby's frosted look, not the Grasslands day.

## Before (`r0-before-*.jpg`)
A small octagon of loud peach / salmon / cream tiles with a salmon path cross, dark holes between tiles, a raised
octagon left over from the Core, a mauve curb and a cyan spawn pad (placeholder colour). It was shared by all 8
worlds, so the Volcano and the Sky Realm had the same peach tiles.

## Now
`MapTools.ArenaPlaza` builds a plaza per world from the art-direction palettes; each world's copy is stored in
`WorldMaps.<Id>.Plaza` and `MapService` swaps it in at run start.
- A compass medallion in the middle whose four main points face that world's four roads (where the enemies come in).
- Six rings of radial flagstones in one stone family (trapezoids with lighter inset caps: the kit's bevel), a few
  weathered and a few in the world's accent (moss, sand, frost...).
- A curb of dressed stones with a gap where each road comes in, low posts either side, loose stones trailing
  into the roads.
- The spawn pad is now an inlaid spawn stone with a glowing ring and a small compass; the SpawnLocation is hidden.
- Flat and low (tops under 0.7 studs); one invisible collider carries players and enemies.

Round 1 critique (fixed, not yet re-shot): the moss stones read as clean mint tiles (toned down), and the
stones removed around the spawn stone left a dark hole (now a dark stone collar covers the cut).

## To do
Round 2+ screenshots in Play (Grasslands day and night, phone), then each other world's plaza in its own
lighting during that world's art pass.
