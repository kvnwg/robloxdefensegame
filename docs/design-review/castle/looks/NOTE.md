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

## Round 2: what still isn't right
- **A room over a gate sticks out 4.5 studs** at the front and back with a flat dark underside (`castles.jpg`, Ring). Allowed by the rules. Stone
  brackets under it would make it look meant. Not built.
- **Marble has gold on every storey.** Four storeys on top of each other are striped (`player.jpg`, top right). Bearable; the gold foot could go
  from the upper storeys.
- **Many arrow slits in a long stone wall** look alike. The banners come with the part's number, so a row of five can have none.
- **A part that is quite broken but carries something** keeps its four posts and little else. It is meant so (it still holds the tower), and it shows
  what is about to come down.
- Towers and the gate are **empty inside**: next.

## Fewer parts (the user: "also the game is so laggy")
A castle of 60 parts, a third of it half broken, was 4,000 to 4,900 parts; now 630 to 805 while nobody hits it and 720 to 2,000 while six parts are being hit (table in `../BUILD.md` part H). What it costs in looks:
- **Near and in a normal fight: nothing.** A merged piece has the same stones and colours as the loose ones, it only takes their place.
- **Far away, or with twenty parts under attack at once, a part crumbles in steps:** a bite of stones every 2 s (phone 4 s) and not stone by stone. Chips and dust fly at every hit, so it doesn't stand still.
- **A graphics slider at 8 or more** keeps close to 2,000 parts while six parts are hit: there the falling stones are the point.

## Only Studio can show
Bloom on the windows, real shadows, how heavy the thud feels, whether the joints shimmer far away on a phone, frame times.
