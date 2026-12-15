# Arena plaza (audit step 6, 2026-12-14)

The plaza at the centre of every world map, where the player spawns and builds.

## Before (`r0-before-*.jpg`)
A small octagon of loud peach / salmon / cream tiles with a salmon path cross, dark holes between tiles, a raised
octagon left over from the Core, a mauve curb and a cyan spawn pad (placeholder colour). All 8 worlds shared it,
so the Volcano and the Sky Realm had the same peach tiles.

## Now (`final-*.jpg`)
`MapTools.ArenaPlaza` builds a plaza per world from the art-direction palettes. Each world's copy is stored in
`WorldMaps.<Id>.Plaza`, and `MapService` swaps it in at run start.
- A compass medallion in the middle. Its four main points face that world's four roads, where the enemies come in.
- Six rings of radial flagstones in one stone family: trapezoids with lighter inset caps (the kit's bevel). A few
  stones are weathered, and a few are in the world's accent (moss, sand, frost...).
- A curb of dressed stones with a gap where each road comes in. A low stone lantern stands either side of each gap,
  and a few sunken broken slabs trail into the road.
- The spawn pad is an inlaid spawn stone with a soft glowing ring and a small compass. The SpawnLocation is hidden.
- It is flat and low (tops under 0.7 studs). One invisible collider carries players and enemies, and placing,
  pathing and enemy feet all work on it (playtested: turret on the paving, a keep across the curb, wave 1 walking in).

| World | Stone | Inlay / star | Lanterns |
|---|---|---|---|
| Grasslands | warm grey slate, umber joints | walnut, gold star | warm amber |
| Desert | sandstone | teal | orange |
| Snow | blue-grey slate, frosted stones | ice blue | warm orange (warmth in the cold) |
| Swamp | mossy slate | toxic green | toxic green |
| Volcano | basalt | lava star | lava orange |
| Ocean Islands | limestone | turquoise | sunset orange |
| Haunted Forest | violet slate | violet | warm candle (the safe spot in the dark) |
| Sky Realm | white marble, gold joints | gold | pale gold |

## Review rounds
- **Round 1 (Edit, lobby light):** the moss stones read as clean mint tiles (toned down to 7% and duller), and
  the stones removed around the spawn stone left a dark hole (a stone collar now covers the cut).
- **Round 2 (Play, Grasslands day, `r2-*`):** the grey grout read cold against the warm stone (now warm umber);
  the loose road stones stood proud like dropped tiles (now sunk, smaller, fewer and dirtier further out); the
  spawn ring glowed too hard (softer).
- **Round 3 (Play, `r3-*`, night):** at night the plaza was one flat blue disc and the road gaps vanished. The
  curb posts became low stone lanterns (glowing glass in a dark frame under a stone lid, a warm light with no
  shadows), so each road mouth is marked by two pools of light. The glass bloomed white, so it is now a more
  saturated copy of the light's colour.
- **Round 4 (every world in its own lighting):** grass grew up through the Sky Realm plaza
  (`r4-skyrealm-grass-through.jpg`): Roblox draws grass blades on Grass terrain even under a thin part. MapService now turns the Grass
  voxels under the plaza into a paving material per world (`UnderMat`). The Desert's "Scorching sun!" pill also
  stayed up in later worlds; `Heat.Stop` now clears it (the Snow and Volcano shots predate that fix).
- **Phone (`final-grasslands-phone.jpg`):** the rings and the spawn stone read at a glance; nothing crowds the HUD.

## Side note: the black 3D view
Studio's 3D view went black (Edit and Play), and a restart didn't fix it. Taking the plaza out brought the view
back. The plaza's parts have no broken values, and the same parts cloned back in render fine, so the cause is
unclear. It hasn't come back after the plaza was rebuilt (several rebuilds and Play sessions since). If it ever
does: park `workspace.Map.Plaza` in ServerStorage, then run `ArenaPlaza.Build("Grasslands")` again.
