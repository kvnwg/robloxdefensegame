# How the castle looks (all eight shapes in cubes)

User, 2026-12-31: "i want theem to be made of voxels and actualyl crumble as they are being destroyed, and then rebuild when they
regen", "make the structures have more cubes", "i want it to feel like a gaem where u can actualyl build a sick looking castle".
Behind `GameConfig.Castle.On`. How it is made: `../BUILD.md` part H. **Not seen in Studio:** the pictures here are drawn outside
Roblox (`tools/castle/render.js`), from the same cubes and the same code, in plain light.

| Picture | What it shows |
|---|---|
| `shapes.jpg` | every shape in the four styles: wall, slanted wall, gate, gate with a roof, room, round tower (roof, battlements, doorway), square tower (battlements, roof), bridge, stairs |
| `castles.jpg` | Summit (60 parts, three styles in one castle) by day and at night, Star in marble, Ring in stone |
| `player.jpg` | from the player's camera: before the gate, in the yard, on a phone before the gate and on the wall walk |
| `ways.jpg` | from the wall walk into the room on the gate, and barred while the part behind it is down; the ladder's hatch open and with its lid; a doorway open and walled up, in three styles |
| `details.jpg` | round 3: five walls in a row in each style; four storeys of marble; what holds a room or a tower that sticks out over a wall, a square tower and a gate, from the player's camera |
| `film.jpg` | the real drawing code in a fight: whole; hit; 0.35 s later; half broken; a wall with 1% left; a tower's lower half gone; the upper half falls, lands, lies; the wave is over: 0.6, 1.4 and 2.2 s |
| `sketch.jpg` | the light copies (at most 40 boxes a part) for the part in your hand and the small pictures |

## What the references do well, and what follows from it here
(`docs/reference-notes.md`)
- **Outline before detail.** Seen from far a castle is its roofs, towers and battlements. So: a cone, a pyramid, a hipped roof, a gable
  with two flags on the gate, teeth on everything flat.
- **One family of material.** All four styles share the cube, the stone sizes, the depth of the joints, a foot of heavier stone and
  a band under the top, so styles mix in one castle (Summit does).
- **Quiet colours, strong ones only where something matters.** Stone, plaster and wood are muted. Roofs, banners and gold are not.
- **Light is what glows at night.** Only windows glow.

## Round 1: what was wrong
1. **The windows were the loudest thing by day:** bright yellow stickers on every wall. -> a darker amber; at night they still
   carry the picture.
2. **The gate wasn't THE gate** once a room stood on it (no gable, no flags): grey in grey. -> a golden arch in all four styles, which no other opening has, under
   the cloth in the castle's colour. Tried and thrown away: an arch with stripes; next to the banners it was a muddle.
3. **Round towers in timber were a pattern of S shapes.** -> one post a facet, a plain light panel above, one brace below, / and \ in
   turns. It reads as timber framing now, and is lighter.
   The same beside a doorway: the narrow panels there stay plain.
4. **The sketch of a gate** had a golden block on its head. -> a gable with a slim emblem, the same golden arch.

## Round 2: what still wasn't right
Four of the five are solved in round 3. What stays:
- **A part that is quite broken but carries something** keeps its four posts and little else. It is meant so (it still holds the tower), and it shows
  what is about to come down.

## Round 3 (`details.jpg`)
1. **A room over a gate stuck out 4.5 studs** with a flat dark underside: a box somebody forgot to push in. -> what sticks out rests on a slab with a kerb and on
   brackets that step back into the wall below: light stone, slanting struts in timber. Over a gate only beside the arch, never in front of a doorway. It works
   for any overhang, over any side and round the corners, also under a round tower. Two parts below share a gap between them.
   Not over a round tower or a slanted wall below, and where the two overhangs at a corner are more than 9 studs together, the slab leaves that corner open.
2. **Marble had four gold lines a storey.** -> gold only where something matters: the foot of the castle, windows and doors, the points of the battlements, eaves and
   roofs. The bands between the storeys, the heads of the pilasters and the feet of upper storeys are pale stone. Now the doors catch the eye, not the stripes.
3. **A long wall was one stamp**, slit slit slit slit. -> a straight wall has six faces in each style, front and back never the same, by the part's number: slits, banners
   and quiet stretches (stone, marble); braces, crosses and plain bays (timber); tiles, niches, banners (sandstone). Built one after the other, five are all different.
4. **Looked at once more, the new timber was worse than the old:** crosses four cubes high fell apart into dots and gables looked like hooks. -> braces and crosses over the whole
   height of the wall, each cube overlapping the next. They read as timber framing from across the yard.
5. **The first brackets** were too fine a stair (a step a cube). -> fewer, bolder steps, and a third of the triangles.
6. **Towers and the gate are furnished** (`../furniture/towers.jpg`): a library round the wall of a round tower, a lookout and a pigeon post in square ones, a guard post in the gate.

7. **Timber towers and rooms still had the old short braces**, a row of hooks under a rail. First try, one brace a facet from corner to corner: worse, on four columns
   it is a flash of lightning. -> a round tower gets posts, a rail and warm boards below it: calm, and a face of its own next to the crossed walls. Rooms get a brace
   only where a panel is as wide as a bay of a wall, a rail in the narrower ones.
8. **A turret under an overhang stood in a bracket** (`bracket-turret.jpg`, the gun is a stand-in of a few boxes). -> the bracket makes room: none where a turret hangs, nor right beside it, as long as it reaches up that high
   (`Seams` letter `G`). The slab over it stays, so the room above still looks held. What sticks out more than 9 studs is held for its first 9.

**The way back up (found in the new film, fixed):** with seven broken parts the last row of `film.jpg` showed ruins that didn't change for 1.7 s and then a whole castle in one frame. That is a pop, not
"rebuild". Now walls and floors come back one after the other from the ground up, with cubes flying in, and no part stands still. The last row of `film.jpg` is the new way.
**A tower that never got ready (found on the way, fixed):** far from the camera, a broken part could wait for ever for a piece it already had, and stay as it was until it was hit again.

## Fewer parts (the user: "also the game is so laggy")
A castle of 60 parts, a third of it half broken, was 4,000 to 4,900 parts; now 630 to 805 while nobody hits it and 720 to 2,000 while six parts are being hit (table in `../BUILD.md` part H). What it costs in looks:
- **Near and in a normal fight: nothing.** A merged piece has the same stones and colours as the loose ones, it only takes their place.
- **Far away, or with twenty parts under attack at once, a part crumbles in steps:** a bite of stones every 2 s (phone 4 s) and not stone by stone. Chips and dust fly at every hit, so it doesn't stand still.
- **A graphics slider at 8 or more** keeps close to 2,000 parts while six parts are hit: there the falling stones are the point.

## Only Studio can show
Bloom on the windows, real shadows, how heavy the thud feels, whether the joints shimmer far away on a phone, frame times.
