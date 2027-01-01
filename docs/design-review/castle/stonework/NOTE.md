# Stonework of their own for three rolled structures (2027-01-01)

For "but what i also want to give the players is freedom. where they can build their unique looking castles as well." Each of the 55
rolled structures has an outfit (top, colours, sign), but all of them sat on one of four walls. Three have a wall and battlements of
their own now. We stop at three until Studio has shown what they cost. **In `src/`, not baked, not seen in Studio.**

| Structure | Odds | The wall, from 60 studs | Its top (LOOK > TOP) | Like |
|---|---|---|---|---|
| Dragonbone Barricade | Mythic, 1 in 200B | skulls and ribs of pale bone on dark red earth, a spine all round | FANGS: bent claws, every other one long | Sandstone |
| Magma Rampart | Legendary, 1 in 30M, Volcano only | black basalt columns, glowing cracks that fork, fire along the foot | BROKEN ROCK: columns snapped off at different heights | Stone |
| Starwheel Hall | Cosmic, 1 in 10Qi | night blue plates, brass pipes, cog wheels and lit clock faces | COG TEETH: a high rim with broad teeth | Stone |

Rolling the structure unlocks its top like every other one, and it goes on any part in any material. Strength doesn't change: it is a look.

Pictures (from the Lune picture tool, not from Studio): `near.jpg`, `from-60-studs-phone.jpg`, `towers.jpg`, `castles.jpg` (a whole castle
in each), `look-sheet-phone.jpg` (812 x 375, bottom right 667 x 375), `look-sheet-desktop.jpg`.

## How it works
- `Data.CastleParts.Styles[<item id>] = like("Stone", { colours })` and a `Body` in `Util.CastleMasonry` (about 20 lines, with pictures
  drawn in letters). Whatever a stonework doesn't say comes from the material it is like. Floors, ceilings, ladders, grates and roofs are
  that material's own pieces, so they cost no new looks.
- The tops: `CastleMasonry.teeth` forms `Fangs`, `Rocks`, `Cogs`; `Data.CastleTrims.Tops`; the sketch of a part while you place it
  (`CastleSketch`) has every other tooth lower, so the three differ there too.

## What it costs
| | new looks | boxes | of a whole material |
|---|---|---|---|
| Stone, Timber, Sandstone, Marble (today) | 147 to 182 each | 15,300 to 20,500 each | |
| Dragonbone / Magma / Starwheel (walls only, before their tops) | 91 / 90 / 90 | 13,800 / 14,000 / 13,000 | about 60% of the looks |

- **Triangles:** 251 parts in each of the three, 0 over the limit (18,000 for a room, tower or gate, 12,000 for the rest, 10% play). The
  worst is a Dragonbone round tower, 19,620; stone's is 18,444.
- **Not baked:** nothing in the place, but each player's machine merges them while the castle goes up. Only Studio can say how long.
- **Baked:** about 2.5 to 3 MB each by BUILD.md's estimate, which has never been measured.
- The four baked materials didn't change: 625 looks, version 81220 as before.

## The LOOK sheet with eleven tops
| Screen | Cards in the strip | Smallest | Cut off |
|---|---|---|---|
| 1280 x 720 | 12 | 64 px | none |
| 1024 x 768, 812 x 375, 667 x 375 (touch) | 12 | 44 px | none |
| 568 x 320 (touch) | 11 and a page | 44 px | none by the strip, but FLOORS covers its first card and BACK runs off the left edge. It did before this; left as it is. |

## Critique
1. The banners of an outfit hung over the new walls and hid them (an outfit had banners wherever there was room, because all walls were
   alike). A structure with its own stonework now has the normal number. Ribs read as shelves, the small cogs as plus signs.
2. Ribs bent towards each other, clock faces instead of plus signs, pictures 5 wide on round towers.
3. **Over the budget:** 7, 17 and 7 of 251 parts had more than 19,800 triangles (the worst 23,900), nearly all round towers. What is one
   colour is one stone now, a round tower has a picture on every other face, and the cracks were drawn again: as an A they looked like a
   row of tents.
4. **All three had the same skyline** from 60 studs, fine swallow tails. Each got a top of its own. The first claws and rocks were so
   small that they still read as crumbs; now every other claw is long and the columns are wider and uneven.
5. **The sheet:** dark basalt was invisible on a dark card, the cog picture looked like a face, and while placing a part all three looked
   alike again. Dark stone is drawn lighter on the cards, the pictures were drawn again, the sketch has uneven teeth. On a 667 wide phone
   PARTS LEFT lay on the first cards: it hides there while LOOK is open.
6. **The slanted wall** had its two pictures pushed to the ends, half behind its piers, and a banner over the rest. Now one picture in
   the middle between two pillars, or the banner in its place. 700 to 1,000 triangles fewer on the heaviest one of each.

## Still weak
- Cog teeth are the nearest to plain battlements: from far off they read as a heavy gold rim.
- The upper storey of a magma or clockwork tower is plain between its windows.
- The sign of Starwheel Hall is a wheel beside wheels.
- Roofs keep the outfit's colours: a red cone on a tower of bones.
- The WALLS card of Magma Rampart is a dark block on a phone; its name over the strip says what it is.
- A glowing wall is drawn as two parts a side, so a magma or clockwork tower is 35 drawn parts against 31 (stone).

## Only Studio can show
How long merging an unbaked stonework takes on a real machine and what it does to the frame time, whether the glow of the cracks is too
strong at night, the outlines on a phone.
