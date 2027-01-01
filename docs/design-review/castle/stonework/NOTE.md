# Stonework of their own for rolled structures (draft, 2027-01-01)

For "but what i also want to give the players is freedom. where they can build their unique looking castles as well." Each of the 55
rolled structures has an outfit (top, colours, sign), but all of them sat on one of four walls. Three have a wall of their own now, as
a try before more are built. **On the branch `stonework` only, not seen in Studio, not tested in full yet.**

| Structure | Odds | What you see from 60 studs | Like |
|---|---|---|---|
| Dragonbone Barricade | Mythic, 1 in 200B | skulls and ribs of pale bone on dark red earth, a spine all round | Sandstone |
| Magma Rampart | Legendary, 1 in 30M, Volcano only | black basalt columns, glowing cracks that fork, fire along the foot | Stone |
| Starwheel Hall | Cosmic, 1 in 10Qi | night blue plates, brass pipes, cog wheels and lit clock faces | Stone |

Pictures: `near.jpg`, `from-60-studs-phone.jpg`, `towers.jpg` (from the Lune picture tool, not from Studio).

## How it works
`Data.CastleParts.Styles[<item id>] = like("Stone", { colours })` and a `Body` in `Util.CastleMasonry` (about 20 lines, with pictures
drawn in letters). Whatever a stonework doesn't say comes from the material it is like. Floors, ceilings, ladders, grates and roofs are
that material's own pieces, so they cost no new looks. Strength doesn't change: it is a look.

## What it costs
| | new looks | boxes | of a whole material |
|---|---|---|---|
| Stone, Timber, Sandstone, Marble (today) | 147 to 182 each | 15,300 to 20,500 each | |
| Dragonbone | 91 | 13,800 | 61% of the looks |
| Magma | 90 | 14,000 | 60% |
| Starwheel | 90 | 13,000 | 60% |

- Baked into the place: about 2.5 to 3 MB each by BUILD.md's estimate (12 to 15 MB for about 500 looks), so three are 8 to 9 MB and
  ten would be 25 to 30 MB. That estimate has never been measured.
- Not baked: nothing in the place, but each player's machine merges them while the castle goes up. Only Studio can say how long.
- The four baked materials didn't change: 625 looks, version 81220 as before.

## Critique
1. First round: the banners of an outfit hung over the new walls and hid them (an outfit had banners wherever there was room, because
   all walls were alike). A structure with its own stonework now has the normal number. Ribs read as shelves, the small cogs as plus signs.
2. Second round: ribs bent towards each other, clock faces instead of plus signs, pictures 5 wide on round towers.
3. Third round: **over the budget.** 7, 17 and 7 of 251 parts had more than 19,800 triangles (the worst 23,900), nearly all round
   towers. What is one colour is one stone now, a round tower has a picture on every other face, and the cracks were drawn again: as an
   A they looked like a row of tents. Now 0 over, the worst 19,620.

## Still weak
- The upper storey of a magma or clockwork tower is plain between its windows.
- Cog wheel banners beside cog wheels: the sign of Starwheel Hall says the same as its wall.
- Roofs keep the outfit's colours: a red cone on a tower of bones.
- A glowing wall is drawn as two parts a side, so a magma tower is 35 drawn parts against 31 (stone).
