# Building the castle: what is being built, and the names both sides share
The plan is `PROPOSAL.md`. This file is for whoever writes the code. Nothing here changes a rule of the running game except
turret mounts (part A), which work on today's structures too and carry over to castle parts unchanged.

FIXES lines (the user's words, 2026-12-31):
- "make sure u add palces to actually put the turrets, let turrets stick to sides of walls"
- "i want theem to be made of voxels and actualyl crumble as they are being destroyed"
- "and then rebuild when they regen"
- "even if they are just a tiny bit left, they still need to be fully destroyed before the enemy can move on from that piece"

## Part A: turrets on the sides and tops of structures (free mounts)
- A free mount is a place on a structure's face, not a fixed slot. Today's roof and wall slots stay and keep working
  (they act as magnets).
- **Faces:** "+X", "-X", "+Z", "-Z" (the hitbox's sides) and "Top". Kinds: Wall, Barricade, Room, fortresses (the faces and
  roofs of standing rooms, by cell). Platforms: Top only. Everything else: none.
- **What it is, everywhere** (request, server object, checkpoint, client preview): `Mount = { Face = "+X", U = number, V = number }`
  with U the offset along the face from its centre (Top: along X) and V the height of the turret's floor above the host's
  floor (Top: the offset along Z), both on a 1-stud grid, in the host's own space.
- **Shared maths:** `PlacementRules.MountPlacement(item, host, mount, ignore) -> result | nil, reason` and
  `PlacementRules.MountAt(item, host, worldPoint, worldNormal) -> mount | nil` (used by the preview, re-run by the server).
- **Every turret can use them** (no size limit; `WallMountMaxScale` goes). The turret stands upright, its back to the wall, its
  floor on a bracket. The hitbox starts at the wall face.
- **Height:** floor at least `Mounts.MinHeight` (5) studs above the host's floor when the wall is high enough, else as high
  as fits; never above the host's top. Nothing under the bracket is solid.
- **Refused, with a reason:** over a door or a way through (Passages), into another placed thing, terrain, or the map's gates,
  on a face that is joined to a neighbour there, on a fallen room, beyond the face's edge.
- **Bracket:** `ItemModels.Bracket(turretItem, hostItem, face)`: a shelf the size of the turret's foot with corbels or braces, in
  the host's style and tier colours, parts non-colliding, no lights. On top of a thing narrower than the turret: a small
  platform with corbels on both sides.
- **It lives with its host** exactly as slot turrets do today: moves along, drops when the host or its fortress room falls,
  is sold or recalled (D9), is saved in checkpoints and restored, counts toward the turret cap, can be manned (D27), shoots
  past its host and what holds it up (D38), and its range ring shades its blind spots.
- When a neighbour is placed against that face, the piece is refused if a mounted turret is in the way (as any placed thing).

## Part B: cubes that crumble and build back up (step 0, a test, not wired into the game yet)
- `Shared.Util.CastleParts` (pure maths, no Instances, tested with Lune): from a shape and a size, the list of cubes (cell size
  `Data.CastleParts.Cube` 1.5 studs) with a colour role each (Wall, Trim, Floor, Roof, Window, Merlon), the same on every
  machine for the same seed. Step 0 shapes: "Wall" (12 long x 4.5 deep x 9 high plus merlons, a walk on top) and "Room" (12 x 12 x 9
  with a floor slab on top, a door, windows; optional pointed roof).
- `CastleParts.Boxes(cubes)`: a whole part as few big boxes (greedy merge by role), drawn until it is first hit.
- `CastleParts.Order(cubes, hits, carried)`: the order cubes go in. Nearest to the hits first, top to bottom in each column so
  nothing floats, cubes under something carried (a stacked part, a turret's bracket) late, and one row along the ground across
  the whole part last (`LastFrac` 0.05 of the health).
- `CastleParts.Standing(order, healthFrac)`: how many cubes stand; 0 only at 0 health.
- `Controllers.CastleCubesController` (client): draws every Model tagged `CastlePart` from its attributes (Shape, Style, Seed,
  Health, MaxHealth, LastHit as Vector3 in the part's space). Crumble: cubes tumble, bounce, shrink away (no physics engine: its
  own simple fall, one BulkMoveTo a frame, pooled parts, caps by quality setting). Rebuild when Health goes up: from the ground
  up in `RebuildSeconds` (3), cubes fly in and flash.
- `Services.CastleTest` (Studio and admin only): ADMIN > TOOLS "Cube test": 60 parts in a ring, 5 of them losing health over 6 s,
  a hold at 1%, gone, back up; prints frame time, script time and cube counts to the Output.
- Blocking monsters, joining, doors between parts and castle size are step 1, after the test has passed in Studio.

## Part C: many more cubes (user, 2026-12-31: "make the structures have more cubes")
Step 0 had 152 cubes in a wall and 326 in a roofed room: it reads as big blocks. Now:
- **Half the size:** `Data.CastleParts.Cube` 0.75 studs. The parts keep their size in studs (wall 12 x 9 x 4.5, room 12 x 12 x 9 plus
  roof), so a wall is about 1,100 cubes and a room about 2,000.
- **The new cubes must show as detail, not as a finer grid.** Walls two cubes thick, with stones of different sizes standing a
  little out of the wall, buttresses or a plinth, arched doors and windows with frames, sills, shutters or a lattice, corbels
  under the battlements, arrow slits, roof tiles in rows with a ridge and an eave, a wooden door frame; moss, cracks or missing
  corners now and then. Each style has its own detail (Timber: beams, braces, plaster; Sandstone: patterned bands; Marble:
  pilasters and gold trim). It must still read as cubes, and as the same clean, chunky game from the player's camera.
- **Inside:** the inner layer of a room's walls has its own role `Inner` and colours per style (plaster, panelling, painted wall with a
  coloured band), a real floor (boards, tiles, a border) and a ceiling with beams. Rooms are hollow and open at the door.
- **Whole parts are merged meshes, baked in Studio** the way the monsters' parts are (unions made once with a tool script that the
  Studio session runs, saved in `ReplicatedStorage.CastleLooks`), so nothing is merged on the player's machine; merging there
  stays as the fallback for a look that isn't baked, blocks as the last one.
- (Since part H only whole looks are baked, not their sections: they doubled the size of the place.)
- **A look is baked in sections** (about 4 x 4 x 4 studs): when a part is hit, only the sections that lose cubes turn into single
  cubes; the others stay merged. Nothing may change its look when it switches. Caps per quality stay (`Quality`), and a part far
  away or off screen just follows its health without single cubes.
- The same tests as in Part B, with the new numbers: what stands matches the health, nothing floats, the last row spans the full
  width, everything comes back.
- Budget, whole: at most 12 drawn parts for a wall and 20 for a room (furniture apart), at most 12,000 triangles a room; 60 parts
  crumbling and rebuilding stay within the frame times in TESTING "Cube test".

## Part D: furniture and decorations inside, voxel (user, 2026-12-31: "and also add furniture and decorations and stuff inside, voxel")
Every room is furnished by itself, and it looks lived in. Not a gameplay thing: no stats, no slots, nothing to click.
- **Themes, one per room:** bedroom, kitchen, dining hall, library, armoury, workshop, treasury, alchemist's lab, trophy room, music room,
  garden room, throne room, bath, war room (map table), nursery for a baby dragon, wizard's study, ... The special rooms
  (PROPOSAL "Special rooms") get their own. Rooms next to each other never have the same theme.
- **Rarity shows:** a Common room is simple and warm (straw bed, wooden table, a stew pot); a Mythic one is rich (gold, silk, a dragon
  skull); an Infinite one is unreal (floating books, a small galaxy over the bed). Colours follow the part's style.
- **On the walls and ceiling too:** banners, shields, paintings, shelves, clocks, hunting trophies, curtains, chandeliers, rugs on the
  floor. No plain barrels, crates and lamps standing about (user, 2026-12-31: "remove all boring structures like the barrells and
  lamps").
- **Nothing in the way:** any side can open into the next room: a side that opens is free 4.5 studs wide, 7.5 high and 2.5 deep, and
  a way 4 studs wide joins the open sides, the ladder and the middle; the ladder's corner is free (`Keep`, sizes in Part E). Things
  that stand or hang where a door opens go away with the wall there. Players walk through small things; big pieces (bed, table, throne) are solid
  boxes for players only.
- **It breaks with the room:** a piece stands on or hangs from cells of the room. When most of them are gone, or the room is at 0, it
  tumbles as a whole, breaks into a few cubes and is gone; when they are back, it drops in again, last of all.
- **Cheap:** cubes of 0.375 studs, each piece one or two merged meshes baked in Studio with the looks (`ReplicatedStorage.CastleFurniture`),
  at most 14 pieces and 5,000 triangles (416 boxes) a room, drawn only for rooms whose inside can be seen (camera inside, or within 45
  studs). No lights, except one soft light in the room the player stands in.

**Names both builders share**
- `Shared.Data.CastleFurniture`: palettes per style and tier, the pieces (voxels written as layers or built by small functions in
  `Shared.Furniture.<Group>` modules), themes, how many of what.
- `Shared.Util.CastleFurniture` (no Instances, same result on every machine):
  - `Piece(id, style, tier) -> { Size = Vector3 (studs), Boxes = { { x, y, z, sx, sy, sz, Color3, neon? } }, Mount = "Floor" | "Wall" | "Ceiling",
    Solid = { x, y, z, sx, sy, sz }?, Sway = true? }`: boxes in studs from the middle of the side it is fixed by; front = -Z.
  - `Room(room, theme?, seed) -> { { Id, Style, Tier, CF = CFrame in the part's space (middle of its solid box, front = -Z), Side = 1..4 or nil,
    Cells = { { x, y, z } } } }`; `room = { Size, Wall, Floor (studs), Style, Tier, Open = { [side] = true }, Hatch }`. `Cells` = the room's cells it
    stands on or hangs from; `Side` = which wall it belongs to.
  - `Theme(seed, neighbours) -> id`.
  - **Small additions while building it** (all optional for the caller):
    - Sides: 1 = front (-Z, the room's own door), 2 = right (+X), 3 = back (+Z), 4 = left (-X). `room.Hatch` = true (the usual spot,
      `Data.CastleFurniture.Keep.Hatch`: 4.5 studs, back right corner) or `{ x, z, sx, sz }` (`Inside(shape).HatchAt`); the short beam
      along the hole is kept free too; `room.Ground` = studs the inner floor lies
      above the part's foot (0 when left out); `Tier` = a rarity's name or 1 to 10.
    - `Piece` also gives `Look` (the name of its baked meshes; styles and tiers that look the same share one; `Look(id, style, tier)` gives
      it alone, `Looks()` lists all) and `Flat = true` for a rug (walk over it, no fall).
    - An item of `Room` that stands on another piece has `On` = that piece's id: it goes when that one goes. Its `Cells` are the same.
      `Cells` count in `Data.CastleParts.Cube`, whatever that is; cells the room has no cube in don't count.
    - A side that opens takes away only what stood in its way, and what must make room for that: call `Room` again with the same theme
      and seed and the new `Open`; most pieces come back at the same place, so only the changed ones need to move.
    - Only sides that are open (and always the front) keep their middle free; furniture may stand in the middle of a closed side.
      `Data.CastleFurniture.Keep.AllSides = true` keeps all four free all the time (tested too, but a room then has no big piece).
    - `room.Window = { Width, From, To }` (studs above the floor; pictures and shelves keep off the glass) and `room.Beams = { Down,
      { from Z, to Z }, ... }` (ceiling beams: tall pieces end under them, what hangs goes up between them). `Util.CastleParts.Inside(shape)`
      gives both, with Size, Wall, Floor and Ground, so a change of the castle's rooms moves the furniture by itself.
    - `room.Pause` = a function `Room` calls now and then; it may wait a frame, so that furnishing a room doesn't cost one frame
      everything (`Decor` does that, `Data.CastleParts.Bake.Slice` seconds a frame).
    - Doorways and ways are free 7.5 studs high (a player is 5 to 5.5); the ceiling is at 10.5 and its beams at 9.75, so what hangs
      down is at most 3 studs high. Nothing hangs on the wall over an open doorway's arch either (`Keep.Hole`, 8.25 studs).
    - Room for air: a room gets 5 to 7 things on the floor (`Count`), the first ones what its theme is known by. A theme's `Sets` say
      what stands side by side (bed and side table, armchair and bookcase). A low big piece (`Island`: feast table, map
      table, frog fountain) stands in the middle and the way goes round it. A long carpet (`Run`) lies the way that leads up to it.
    - The big piece stays with every set of doors, the ladder included: missing in 0 of 6,800 tested rooms.
  - Themes with `Special = true` (`Forge`, `Barracks`, `Storm`) are for the special rooms: `Theme` never picks them, name them yourself.
- **Baked meshes:** `ReplicatedStorage.CastleFurniture.<Look>` (Folder) > `Solid` (one union, colours per face) and `Glow` (Neon, only when
  something glows). Each part has the attribute `Off` (CFrame): `copy.CFrame = item.CF (in the world) * Off`.
  Made by `tools/castle/bake_furniture.luau`. A look that isn't there is merged on the player's machine like the castle's looks, or drawn
  from `Piece(...).Boxes`.
- Drawing: `Controllers.CastleCubes.Decor` (new), called by `CastleCubesController`: `Decor.Set(rec)`, `Decor.Update(rec)` when cells went or came
  back, `Decor.Drop(rec)`. Attribute on a part: `Theme` (string; "" = none), `Tier`.

**Towers and the gate too** (pictures `furniture/towers.jpg`, `towers-more.jpg`; test `inside_tests.luau`):
- `CastleParts.Inside(shape, style, seed, ways)` says what a part is like inside as it stands in its castle: doorways and windows wherever they are along a side, any number of hatches,
  the crossbeams beside them, a round wall and where it is flat. `Room` furnishes from that; every way through it stays 4 studs wide or more. `Decor` asks again only when one of these changed.
- **Round tower:** a library whose shelves climb round the wall (`Spiral`, up to 130 boxes more than a room). **Square tower:** a lookout with telescope and map table, or a pigeon post.
  Both can also get those room themes that fit them (`ThemesOf`, `Of = "Tower"`). What hangs on a round wall falls with the stones behind it (`Back`).
- **Gate:** a guard post flat against the two walls of the passage: a weapon rack, a banner, a stool and a small table, a hand holding a candle. Nothing in it stops anybody (`Soft`), the grate and the
  middle stay free. No lantern and no barrel (user: "remove the fucking lanterns", "remove all boring structures like the barrells and lamps"): `furniture_tests` fails when a piece is called one.
- `CastleService` gives gates a `Theme` and a `Tier` as well.

## Part E: bigger rooms (user, 2026-12-31: "it6 might be too cramped, that it wouldnt be able to put the ladder and door?", "please feel free to just make bigger rooms")
The user is right: 9 x 9 studs inside with 3-stud doors is too tight for furniture, doors on more than one side and a ladder.
- **Sizes** (`Data.CastleParts.Shapes`, cubes of 0.75 studs; both builders use exactly these numbers):

  | | Before | Now |
  |---|---|---|
  | Room outside | 16 x 12 x 16 cells = 12 x 9 x 12 studs | **24 x 16 x 24 cells = 18 x 12 x 18 studs** (along X, up, along Z) |
  | Room inside | 9 x 9 studs, 7.5 high | **15 x 15 studs, 10.5 high** |
  | Doorway | 4 cells = 3 studs wide, 6 high | **6 cells = 4.5 studs wide**, rows 1 to 11 (Arch 2) = 8.25 high, on any side that opens |
  | Window | 4 cells, rows 3 to 7 | **4 cells, rows 4 to 10** (Arch 2), one in the middle of a closed side |
  | Beams | cells 3, 6, 9, 12 | **cells 4, 9, 14, 19** |
  | Hatch and ladder | 3 x 3 studs | **4.5 x 4.5 studs** in the back right corner (6 x 6 cells) |
  | Wall | 16 x 12 x 6 cells | **24 x 16 x 6 cells** = 18 x 12 x 4.5 studs, so it lines up with a room, floor for floor |

  Walls stay 2 cubes thick round a room, the floor and the ceiling 1.
- **Ways:** every open side is free 4.5 studs wide, 7.5 high and 2.5 deep; a way at least **4 studs** wide and 7.5 high joins the open sides, the ladder
  and the middle of the room. (A player is 4 wide with the arms and 5 to 5.5 high.)
- **What the space is for:** air to walk and turn the camera in, not more clutter. The room's big piece stays with every set of doors, the ladder
  included (at most 2 in 100 rooms without it); furniture stands along the walls and in the corners, a table or a rug may take the middle.
- **Budgets:** a room at most 18,000 triangles and 24 drawn parts (furniture apart), a wall 12,000 and 14; furniture as in Part D.

## Part F: castle step 1, the rules (behind `GameConfig.Castle.On = false`)
What the user asked: "how they latch on to eachother, and if i go inside, is there a way to walk through from one part to
another", "even if they are just a tiny bit left, they still need to be fully destroyed before the enemy can move on from that
piece", "freedom. where they can build their unique looking castles as well". The plan: `PROPOSAL.md`. With the switch off nothing
of this runs and today's structures work as before. Not seen in Studio.

**Decisions (made while building, all in data):**
- **The step is 4.5 studs, not 4.** Cubes are 0.75 studs, rooms 18 x 18, walls 4.5 thick, doorways 4.5 wide; none of them is a
  multiple of 4, so 4-stud steps would leave slits. One unit = 4.5 studs = 6 cubes. "Touch over at least 4 studs" = one unit.
- **One lattice for the whole map,** steps of 3 cubes (2.25 studs) from the map centre, storeys of 16 cubes (12 studs), quarter
  turns. The half unit is there so that a wall can sit in the middle of a room's side. Whatever is built apart can be joined later.
- **45 degrees is a shape:** turning a wall by 45 degrees makes it a slanted wall (a 4 x 4 unit corner whose two ends are exactly a
  wall wide), turning on makes it a wall again. Eight positions for a wall, four for the rest.
- **A castle stands on the flat ground** within `Castle.BuildRadius` (100) studs of the map centre (a ring there is 35 walls long).

**1. Parts** (`Data.CastleParts.Build`, `Util.CastleGrid`; test `tools/castle/parts_tests.luau`). The shapes everybody may build,
each costs 1 of the castle size:

| Shape | Outside (studs) | What it is | Doorways | Health of a wall's |
|---|---|---|---|---|
| Wall | 18 x 4.5 | solid, a walk on top | - | 1 |
| Slanted wall | fills an 18 x 18 corner, 5.3 thick | the same at 45 degrees | - | 1 |
| Gate | 18 x 9 | a passage 9 wide and 9.75 high, a walk on top; only on the ground | both sides, the passage at both ends | 1.5 |
| Room | 18 x 18 | hollow, 15 x 15 x 10.5 inside | every side | 1 |
| Round tower | 18 across | hollow, 15 across inside | the middle of every side | 1 |
| Square tower | 13.5 x 13.5 | hollow, 10.5 x 10.5 inside | every side | 0.9 |
| Bridge | 18 x 4.5 | a walk with nothing under it | - | 0.6 |
| Stairs | 4.5 x 18 | up 12 studs to a landing, from outside | - | 0.5 |

`CastleGrid.Solids(shape, cuts)` gives what is solid as boxes (1 to 30 a part, and its battlements), with doorways, hatches and
gaps in the battlements cut out. The server makes its invisible collision from them and the tests walk through them.

**2. Joining** (`Util.CastleJoin`; numbers `Castle.Snap`; test `join_tests.luau`). `Spot(ix, shape, x, y, z, turn)` is what the
build preview asks with the point under the pointer: the best place within 14 studs, on a side (its corners, its middle, unit
steps from both corners) or on top (lined up, or up to half over the edge), green with its place or red with one line why.
Touching more parts, lying in the middle or flush with a corner and staying the way it was turned count as a few studs nearer; a
part turns by itself only where that is clearly better (a wall into a gap). `Check(ix, part)` is the rule alone, and the server
asks it again. 2 ms a look in a castle of 60 parts without native code: ask when the pointer has moved, not every frame.

**3. Standing** (`Util.CastleGraph`; numbers `Castle.Stand`; test `graph_tests.luau`).
- A part stands on the ground, or on parts that stand with at least half of it over them, or it hangs on a neighbour it touches,
  at most 2 parts out from what is held up from below (counted on upwards too, so nothing grows out over the edge forever).
- When a part goes, whatever nothing holds any more falls straight down onto the highest part below it, or the ground (D9 "Falling
  stacks"): a tower whose ground floor breaks sinks one storey and has to be broken again. It lies there as it fell, even with a
  corner on something, until that goes too or the castle is built back up. All in the lattice, so nothing ever overlaps.
- `With(ix, id)` names what would come down with a part, for the preview of taking it down.

**4. Ways through** (`Util.CastleWays`; test `ways_tests.luau`, which walks through 100 castles cube by cube). Worked out from the
parts whenever the castle changes, nothing to click:
- **Side by side:** two rooms (also towers and gates) open into each other with a doorway 4.5 studs wide and 9 high where their
  insides touch over at least that much, as near the middle of both as it can lie.
- **One above the other:** a hatch and a ladder, in the back right corner of a room, the middle of a round tower, or wherever both
  rooms have space; a tower gets one straight shaft. Hatches keep clear of the floor inside every doorway; where both don't fit
  the ladder wins.
- **Out onto a walk:** a room opens onto every wall, gate, bridge or roof that is level with its floor, so one crosses the gate from
  tower to tower and walks out of an upper floor along the wall. Battlements have gaps wherever a walk goes on, in front of doors
  and where a ladder comes up.
- **Onto its own roof** by a ladder, only where nothing else leads there. A pointed roof has no walk.
- **Stairs** lead from the ground, a walk or a room up to the walk they end at.
- **In from outside:** through a gate; if no room has a way out, the first one gets a front door. A yard that nothing leads into
  gets a door too.
- **By hand:** any way has a name ("3-7", "3>5", "3^", "3@2") and can be shut and opened again; a room can get a door to the outside
  on any side.
- **In a fight** nothing is worked out anew: a doorway to a part that is broken, or has sunk to another storey, gets bars (a hatch in
  the floor a lid). On the ground, and in a room that has no other way left, a player gets through the bars. Monsters never use a way:
  for them a part is one solid box as wide as it is (5.).
- **Not a way:** two rooms that touch with less than a doorway of their insides (offset by three quarters), and a squeeze past the
  corner of a slanted wall: one may fit through, but no ladder or door is left out because of it.

Tested by walking (a body 2 studs wide and 5.25 high that steps up 1.5 studs) through 60 random castles of 20 to 60 parts and 40
where every part has a way to the rest: 110,708 checks. What CastleWays says is open is open, every doorway is 4.5 studs wide, and in
the 40 one gets from the first room to every room, every walk and the highest place (up to 60 studs) without going outside.
About 30 ms for a castle of 60 parts without native code, once per change.

**5. Blocking and crumbling** (`Util.CastleState`, `Util.CastleBody`, `Services.CastleService`; tests `state_tests.luau`,
`service_tests.luau`). A part is one number of health and one placed thing of `PlacementService`, so turrets, sight, shelter, tides,
lava and eruptions treat it like every structure:
- **A tiny bit left is a whole wall to a monster.** Its solid box is as wide as the part until health is 0. A slanted wall's box
  reaches into the corners at its two ends, so that nothing squeezes past.
- **Shots go over a stump.** Turrets look over what stands: a part with half its health stops shots half as high (in eighths,
  `Castle.Stumps`; looked at again at most twice a second, `SightEvery`). The drawing's last row stays as low as it was.
- **At 0 it breaks.** What only it held up comes straight down with its turrets and the players on it and loses 2.5% of its health a
  stud (30% a storey, at most 50%, as falling stacks); one that doesn't survive that breaks too. Turrets on a broken part drop and
  can break by that fall. A bridge with nothing at either end breaks (it has no legs).
- **A turret keeps its place.** Anywhere on the sides and the top (Part A), never before a doorway or over a ladder; where one
  hangs, a doorway that would open behind it stays walled up. A pointed roof turns into a flat one while a turret stands on it.
- **In a fight** new parts may be built, but not where something stood that comes back ("Something broken is in the way").
  Nothing is moved, turned or taken down.
- Hits are told to clients at most ten times a second, with the spot, so the cubes there go first.

**6. Building back up** (`CastleState.Raise`; the same tests). When the wave ends every part is back where it was built, whole, free:
broken ones appear with 0 health and fill up (the drawing takes `Data.CastleParts.Rebuild.Seconds`, 3 s), fallen ones go back up with
their turrets and whoever stands on them. A turret that lies where a part comes back is lifted onto it; destroyed turrets stay gone;
the others stay where they landed. A wall is solid again once nobody stands in it. Nothing heals during a wave.

**7. Castle size and toughness** (numbers `Castle.Size`, `Castle.Tough`). 12 parts, one more every 2 waves cleared, at most 60 (wave
96). Every part costs 1 (`Cost`), a broken one keeps its place. In co-op each player has an even share and changes only their own
parts (anybody those of someone who left). Every wall has the same health, `Tough`; a part has `Health` times that (a
gate 1.5, rooms, towers and walls 1, a square tower 0.9 because it is smaller, a bridge 0.6, stairs 0.5). `Tough` = Base x N^0.45 x mutation x trait of the best structure rolled in this run ("1 in
N"), x 5 (`Rare`) when it is Legendary or rarer, `Start` before the first; a better one counts from the next break on. RunState shows
`CastleSize`, `CastleUsed`, `CastleTough`.
- **Why x 5 from Legendary on:** a turret's DPS makes the same step there, and monsters are fitted to the turrets. Without it a wall took
  about 1,000 hits of a monster in the first runs and 100 to 400 later on, whatever one rolled.
- **The balance step is done** (`tools/balance`, `docs/design-review/balance/MODEL.md` "Castles"): the model counts a castle by the time it buys,
  not by the health of its parts. It sets `Base` and `Start` so that a wall takes about 1,200 hits on a wave one only just holds, all game: its
  first part falls 25 to 45 s after the first hit on it. Castles would make the game too easy with today's monsters, so `Castle.On` brings
  its own: tougher early Grasslands, bigger last bosses and four cheaper dice, in `Data/CastleNumbers.lua` (written by the balance model,
  read only while the switch is on; `docs/design-review/balance/REPORT-CASTLE.md` says what one notices).


**8. Where monsters go** (`Util.CastleNav`, `Services.CastleHunt`; numbers `Castle.Nav`; tests `nav_tests.luau`, `hunt_tests.luau`,
`hunt_bench.luau`). "So you choose where the fight happens" (PROPOSAL rule 6):
- **The walls don't close:** round the castle and in through the opening, nothing is broken. A way more than 360 studs longer
  than breaking a gate (720 for a wall) counts as closed, so a maze doesn't hold them for ever.
- **They close:** to the gate, from every side of the map, wherever the player is in or on the castle. With several gates to the
  nearest. Once a gate is down they go in there and not round to the next front door.
- **No gate:** to the weakest wall in the way, on the side they come from.
- **They are in** (or nothing closes): at the player; one who stands on a wall or in a tower: at that part.
- A monster that has started on a part stays on it until it is gone; the ones behind it wait. The walls next to a gate are left
  alone however big the crowd is.
- Nobody hits, or goes for, something behind a castle wall: a player, a soldier, a bell, a bait. A turret on the ground that plugs
  a hole is an obstacle like a wall.
- **Flyers** rise over the castle and reach every roof (today's reach stops at 12 studs; that hasn't changed without a castle). Under
  a roof one is safe until that roof is gone. **Ghosts** pass through, **leapers** jump one storey, **burrowers** come up behind the
  wall, **bombers** run at the nearest part, as they do today. A ploughing boss stops at a castle wall.
- **How:** one map of the ground (steps of 2.25 studs, 115 studs round the middle) and one field for every place monsters are after
  and size of monster, shared by all of them. The map is worked out again only when what stands changes, a field when a player has
  moved to another place, both a little every frame (`Work`); until they are ready the old ones serve. No path requests inside
  the 115 studs. It doesn't matter which sides are open (D41): the field leads in from anywhere.

Tested with the real EnemyService, PlacementService and CastleService: walks through 60 generated castles against a slow search cube
by cube (where there is a way nothing is broken, where there is none something is), 30 sieges until the player's own part is down
(5.8 parts on average with 40 parts built), 154 monsters of two sizes round 14 castles (all of them get to work, none in a wall).
**Cost with 300 monsters and 60 parts** (Lune, compiled, its vectors are plain tables, a busy machine): the monsters' own step 4.5 to
5.4 ms a frame at the walls against 4.2 without a castle, the ways 0.01 ms while nothing changes, 0.3 ms on average (at most 3.3) in
the second after a part has gone, 0.15 to 0.2 (at most 2) while a player runs about in the open. The true figures only Studio can show.

**9. Saving** (`Util.CastlePlan`; test `plan_tests.luau`).
- **Checkpoint:** the plan (broken parts too), what was walled up by hand and the best structure roll go into the run's checkpoint;
  CONTINUE puts it all up whole, then its turrets. The wave gamble moves it like the rest.
- **Three designs** in the profile (`CastleDesigns`): save what you have built, and put it up again in a later run. It grows part
  by part (0.12 s each) in an order in which everything has something to stand on, as far as the castle's size goes, and on in the
  next breaks. It can be turned by quarters, because the monsters come from another side in every run (D41). A part that is
  taken down stays down; what is in the way is left out until there is room, or comes down first when the player says so
  (`Clear`; another player's parts never). A design is the whole castle as it stands, in co-op too, whoever built which part.
- **A save outlives the version it was made in.** It says how big each shape was then (`Sizes`). When it is read, a shape that is gone or has
  another size now is left out, and so is what stood on it; a style or roof there is none of any more becomes the first one; what a newer
  version wrote and this one doesn't know is ignored. It never fails as a whole and never raises an error (`plan_tests`, 150 spoilt saves).
- Every part of a save goes through the same rules as one a player places; what doesn't belong in it is cut out. A castle of 60
  parts is about 6 KB.
- For clients: `CastleRequest("Save", { Slot })` -> ok, message, the plan, `("Put", { Slot, Turn, Clear })` (Slot 0 stops), `("Designs")` ->
  three plans or false; player attributes `CastleComing` = parts still to come, `CastleDesign` = "slot:quarters turned" of the one going up.
- **Left for the switch step:** a checkpoint from before the castle still holds today's structures. PROPOSAL: they go, their turrets
  come back to the bag.

**Picture:** `step1.jpg` (`tools/castle/step1_scene.luau`, `render.js`): the two sample castles and one thrown together by a test, from
the side and cut open floor by floor, with the doorways, the ladders and one walk through each.

**To try it in Studio** (`GameConfig.Castle.On = true`, a solo run, a break): ADMIN > TOOLS "Castle": *ring* and *eight sides* put a
whole castle up part by part, *take down*, *report* (what stands, the monsters' maps and fields). "Hit structure 30%" and "Break
structure" work on castle parts. The parts are drawn in cubes (`Castle.Plain = false` since Part H); with `Castle.Plain = true` they
are the plain boxes one bumps into, redder as they are hurt.
The old structures still go beside it; the build screen is the next step, so parts can't be placed by hand yet but with the remote:
`game.ReplicatedStorage.Remotes.CastleRequest:InvokeServer("Build", { Shape = "Wall", X = 0, Z = -20, Level = 0, Turn = 0 })`.

**What the next steps need from here**
- **Build screen.** `Join.Spot` for the pointer (ask when it moves, 2 ms), `CastleBody.Things` for the ghost, `CastleWays.Of` with
  the ghost put into a `Graph.Copy` to show the new doorways before one lets go, `Graph.With` for what would come down.
  Requests: `Build`, `Move`, `Take`, `Look`, `Way`, `Save`, `Put`, `Designs`. RunState `CastleSize`, `CastleUsed`, `CastleTough`; player
  `CastleComing`; the model attributes `CastleId`, `Health`, `MaxHealth`. It has to say where there is no way: a bridge needs to lie at
  least 2.25 studs from a room's corner to get a door (since 2026-12-31 `Join.Spot` puts it there by itself, Part G), and a round tower in the middle of four square ones has no room for a
  ladder. A click on a wall towards the yard opens a door there (`Way`); by itself a yard gets one only when nothing else leads in.
- **The cubes' looks of the new shapes.** `Draw` knows Wall and Room; it needs the slanted wall, gate, round and square tower,
  bridge and stairs from the same `CastleGrid.Solids`, and has to read `Doors`, `Ladders`, `Holes`, `Bars` and `Keep` (places, not just
  sides) and the box `Frame` where the model has one. Then `Castle.Plain = false`. Falling parts and the way back up need their
  own show: a fallen part's model jumps with `FallDrop` and `FallAt`, a broken one waits in `workspace.CastleRuins` with `Health` 0.
- **Materials.** Every part has its `Style` and `Roof` already, free and without strength; only looks to add.
- **Special rooms.** A shape in `Data.CastleParts.Build` with a `Kind` of its own; `Cost`, `Health`, `Mounts` are data. What rolls them and
  what they do is PROPOSAL's.
- **The switch.** Old structures go, old checkpoints give their turrets back, the balance model counts castles.

## Part G: castle step 2, the build screen (behind the same switch)
How it looks and why, pictures, critique: `build-screen/NOTE.md`. Place, see what comes, change what stands, what was rolled, toughness and
the building camera and the three saved castles are here, and what the other players are about to build.

**Files.** Data `CastleBuild` (all its numbers). Util `CastlePreview` (rows, what would come down or along, ways that will open, marks
for turrets; plain maths), `CastleHistory` (undo). Controllers `CastleBuildController` (what you do), `CastleBuildUI` (the buttons),
`CastleGhost` (what is drawn at the castle), `CastleMirror` (the castle as this client sees it). Changed: `CastleService` (rows, groups,
undo, redo), `CastleState` (`Try`: would it fit, without changing anything; `CanWay`), `CastleWays` (can pause, so a frame never waits
for it), `PlacementService` (`HangBack`: a turret back where it hung), and with the switch on `RollController` (STRUCTURES) and
`BuildController` (B) open this screen.

**The same rules on both sides.** The ghost is green when `CastleState.Try` says yes, which is what the server runs. A part counts as
standing the moment it is placed (`CastleMirror.Expect`), so the next one clicks onto it on a slow line too; the server's no takes it
away again with the reason.

**What the looks and the build screen share:**
- **Who draws what.** Whoever draws the castle draws every part that has a model. The build screen draws the part in your hand, the
  one that drops in, frames, marks and outlines, all in `workspace.ClientBuild.Castle`.
- **Dropping in.** A part you place drops in as the build screen's own copy; the model that comes from the server meanwhile gets the
  attribute `Held` = true (only on this client) until the copy is down (about 0.35 s; in a row each a little later). **Whoever draws the castle in cubes shows nothing of
  a model while it has `Held`** (listen to the attribute, it goes to nil) and doesn't play a way in of its own for a part whose
  `Builder` is this player and whose `BuiltAt` is less than 2 s ago. Parts of a design or of another player come without a drop: how they come is the looks'.
- **Finer ghosts.** `CastleGhost.Draw = function(part, cuts) -> { { CFrame, Size, Color } } or nil` (space of the part's cells, as
  `CastleBody.Things`): set it and the ghost and the drop look like your shapes. At most about 40 boxes a part: up to 24 are drawn at once.
- **Outlines** are Highlights on the models (pointed at: white; about to come down: red). A model has to hold what is drawn of it,
  or the outline is that of the invisible box: tell me where the cubes hang if it isn't in the model.
- **Faded.** Parts turn see-through while one builds: where one that is carried away stands, what is over the floor one builds on, what the
  camera has flown into. The model then has the attribute **`Fade`** = 0..1 (how see-through, in about 5 steps; nil = whole; only on this client;
  turrets that hang on such a part have it too). `CastleFade` also sets `LocalTransparencyModifier` on the model's parts, so cubes that hang in the model
  need nothing. **Cubes that hang elsewhere, or that are made new meanwhile, take it from `Fade`.**
- **Health follows the toughness.** RunState `CastleTough` is what a wall takes; when it rises (only between waves) every part's `MaxHealth` and
  `Health` rise with it. That is not a repair: the looks have nothing to show for it.
- **Attributes on a part's model,** new: `Builder` (UserId), `BuiltAt` (server time), `PartNow` (the storey it lies on now, once it has
  fallen; nil before: `PartLevel`). RunState `CastleShut` and `CastleOpen`: the ways walled up or opened by hand. Player `CastleUndo`,
  `CastleRedo` (steps), on this client `CastleBuilding` (the screen is open).
- `Castle.Plain` is false since the cubes know all eight shapes (Part H); the shelf's pictures come from `CastleGhost.Boxes`, which draws them like the cubes then.

**Decisions:**
- **A wall turned by 45 degrees is on the same card.** Seven cards, not eight: R turns the wall in eight steps.
- **A row** starts after 12 studs of pulling, follows the pointer in eight directions, at most 24 parts. More than there is room for: those that
  fit are green and are placed, the rest is red. One undo takes the whole row back.
- **TAKE DOWN** with more than one part to come down asks for a second press and shows them in red. One part goes at once: undo has it back.
- **In a fight** one can place new parts (`Part F`) and change looks (LOOK, below), nothing else; the other buttons are grey and the reason stands at the part.
- **Undo** 40 steps a player and run (`Castle.Steps`), in co-op one's own only. Turrets that hung on what comes back hang there again.
- **A step that can't be taken back** (somebody has built there since) says why and is left out the second time.
- **On a phone** jumping is off while one builds: the green tick stands where that button is.
- **The wave card stays,** START too; roll bar, hotbar, side buttons and trays are away while one builds. Auto Roll goes on.

**Tests** (Lune): `preview_tests` (rows in all directions, 40 castles turned part by part, ways and reasons), `service_tests` and
`state_tests` (undo, rows, groups), `screen_tests` and `screen_tests touch`: the real screen in a pretend client against the real
service, by mouse, keys, gamepad and thumb, over a slow line, with a server that says no.
**Cost** (Lune, no native code, 60 parts): "would it fit" 1.7 ms when the pointer has moved, all ways 22 ms in pieces of at most 2.2,
spread over frames (`Work.Budget`).

**Only Studio can show:** how the snap and the drop feel, the sounds, the Highlight lines, thumbs on a real phone, whether 60 parts and a
ghost stay smooth on a phone, whether MAN TURRET and other prompts stay away meanwhile.
**To try it:** `GameConfig.Castle.On = true`, a solo run, press STRUCTURES (or B).

### LOOK: what the castle looks like (user, 2026-12-31: "where they can build their unique looking castles as well")
Plan, pictures, critique, cost: `look-button/NOTE.md`. Free, at any time, also on parts that stand and in a fight; never changes strength.
- **On the screen.** Choose a part, press LOOK: BACK, WALLS, TOP, FLAG and how far a tap reaches (this part, its row, all of its kind, everything; what will change is
  outlined white). Over them one strip of pictures; a tap puts it on at once, one undo takes the whole group back. The next new part wears what was picked last.
- **Files.** Data `CastleTrims` (10 colours, 8 tops, 8 signs, what each of the 55 rolled structures looks like). Util `CastleTrim` (what a part wears besides its walls, as a
  short text "top/roof colour/banner colour/sign", blanks = the material's own; who may wear what), `CastleLook` (how far a tap reaches, what it changes).
  Controller `CastleLookUI` (the strip and its buttons); numbers in `Data.CastleBuild.Looks`.
- **A part** has `Style` (one of the four, or a rolled structure's id), `Roof` ("Pointed") and `Trim` (that text, nil = nothing chosen). On its model: `Style` = the walls it is
  drawn with, `Look` = the rolled structure's id if it wears one, `Trim`. Saved castles keep it in field `W`, the hand other players see has it too.
- **Request** `Look` { Id, Reach = nil / "Row" / "Kind" / "All", Style, Top, Paint, Flag, Sign }: the server works out the group itself, changes only what that player may, and writes one undo step.
  In a fight a roof doesn't become battlements or the other way round (one walks there); everything else changes.
- **Who has what:** everybody the four materials, four battlements, the pointed roof, ten colours, eight signs or none. Each rolled structure (player's Index) gives its look and its
  sign; horns, dome and spire come with the first look that has them. Nothing is for sale.
- **Special rooms** wear looks like any part; no banner hangs behind their things and no flag stands on their roof (`RoomModels.Over`, `CastleShapes` ways.Room). Pictures: `rooms_export.luau`.
- **Parts of another player** can't be changed; a saved castle somebody else's run knows more looks of than this player owns comes back without them.
- **Test:** `look_tests`; also in `hands_tests`, `state_tests`, `plan_tests`, `room_screen_tests` (by mouse and thumb), `cube_tests` (castles "dressed") and `controller_sim` 56 to 59.

### What was rolled, and how tough the castle is
**Files.** Util `CastleTough` (from which roll, the number written short), `ItemStat` (the one line under an item's name), Controllers `CastleToughUI`
(the card top right, the small one on STRUCTURES), `ItemPicture` (an item's 3D picture and its name with its mutation). `BuildController` can work inside
another screen: `Begin(entry, { Screen = s })` and `BeginMove(model, s)`. The ghost, the checks and the requests stay its own; `s` shows what it says (SetStatus,
SetCount, Flash, ...) and `s.Ray()` says where one points. So rings and bells follow exactly the rules they had.
- **`Castle.Replaces`** (Wall, Barricade, Room, Platform) aren't placed any more: not by hand, by EQUIP BEST or from the tray; the server refuses them. They
  are rolled, sold and shown in the bag as before. When the bag is over its limit they go before anything that can still be used.
- **Toughness** is that of the best structure rolled in the run, whatever its kind: `Castle.Toughness` (BUILD.md part F). RunState `CastleTough` and
  `CastleToughFrom` ("ItemId|Mutation|Trait") are what counts now; `CastleNext` and `CastleNextFrom` what will count when the wave ends. Selling that structure
  later changes nothing.
- **Old checkpoints** (from before the castle): rolled walls, rooms and platforms that stood are gone, turrets on them go back into the bag, rings, fences, arches, bells and
  barracks stand where they stood. What was in the bag stays there.
- Turrets are still placed from the hotbar (outside this screen). One that stands can be moved or put into the bag on the ROLLED side.

### The building camera
**Files.** Util `CastleView` (the maths), Controllers `CastleCamera` (the camera and what moves it), `CastleFade` (see-through), `CastleGhost.Sides` (the red
arrows), `SideMarkerController` (its pins stay while `CastleBuilding`).
- **Between waves** the screen opens from above, **in a fight** on foot; V (gamepad: the left stick pressed, phone: the button) changes over. In a break it is
  remembered for the next time. A hit in a fight brings you back to yourself.
- **It opens** with the whole castle on the screen and the open sides at the top; opened again it is where you left it.
- **It moves** like this: WASD, arrows, thumb stick: over the castle (Shift: twice as fast). Right mouse button, one finger, right stick: turn. Wheel, two fingers: nearer and
  farther (gamepad: right stick pressed). It stays within 115 studs of the middle and out of hills; it flies through the castle, whose parts turn see-through round it.
- **The character stands still** meanwhile: its own controls run, `CastleCamera` says "don't move" right after them. Monsters can hurt it.
- **`CameraType`** is Scriptable while it is up and Custom after. A cutscene takes the camera and gives it back; if the screen was closed meanwhile, it goes to the
  player. Death, the end of the run and the lobby free it at once.
- **Nothing built yet:** the first wall hangs in the middle of the plaza, across the way the monsters come, until the mouse moves.
- **`Snap.On`**: a wall or a bridge that goes on from another one's end in one line counts 4 studs nearer than one beside it.
- **On a phone** the next ghost hangs beside the part just placed, so the green tick alone builds a row.

**Tests:** `rolled_tests` and `view_tests`, each also with `touch`: the real controllers against the real services.

### The three saved castles
**Files.** `CastleBuildController` (section SAVED CASTLES), `CastleBuildUI` (`Side("Saved")`, `Slots`, `HoldSlot`, `Save`, `Build`), `CastlePicture` (still pictures of
shapes and of whole castles), `CastleGhost.Design` (the whole castle as a ghost) and `Rough` (a shape in a few boxes), `CastlePreview.Design` (what of it stands, goes up
now, later or never, and what comes down for it), `CastleView.Open` (`Down`: the castle lies in what is free of the screen), `CastleCamera.Go`. Server: Part F section 9.
- **The shelf has three sides:** the parts, ROLLED (8), SAVED (9). The card of the side that is up says PARTS. Three wide cards, 1 to 3.
- **An empty card** saves what stands. **A full one** takes that castle into your hand, pressed again it is put away. **SAVE** (X) writes over the one in your hand, asked twice; with none
  in the hand it takes the first empty card.
- **The ghost:** green goes up now, white when the castle has grown, red never (somebody else's part is there). It starts with its front to where this run's monsters come from first
  (`Front` in the saved castle, `SideRules.SpotOf(RunState, 1)`), R / Y / TURN swings it by a quarter.
- **BUILD IT** (a click in the world, the green tick, R2). When parts of yours stand in the way they turn red and it asks once more. While it goes up the button says STOP, the card counts
  "12 OF 28"; what there is no room for yet goes up by itself when the castle grows (each wave). A click in the world never stops it.
- **A new run** with nothing built opens on SAVED with the castle used last in the hand.
- **In a fight** one can save, not put up.
- **Pictures** are one ViewportFrame each, made once, in pieces spread over frames, from the front, with the doorways the parts have in it.
- **How the looks hook in:** design ghosts and pictures are made of the plain boxes (a whole castle in finer cubes is too much for a ghost). Parts of a design come without the build screen's
  drop: the model appears, `Builder` is the player and `CastleComing` counts down. How they come in is the looks' to show. A click sounds for each part.

**Tests** `design_tests` and `design_tests touch`: saving, choosing, turning, putting up, stopping, saving over, too small a castle, one in the way, a fight, all ways between the three sides, saves of
other versions and spoilt ones, keys, gamepad, and that nothing overlaps or is too small on eight screen sizes. `plan_tests`: 150 spoilt saves on the server.
**Cost** (Lune, no native code): what of a castle of 28 parts can go up: about 1 ms.

### What the other players are about to build
**Files.** Util `CastleHand` (parts as a short text, six letters each, and back), Controllers `CastleHands` (sends yours, reads the others'), `CastleGhost.Other`, `CastleBuildUI.Names`; server `CastleService:Hand`.
- **What goes over the line:** the parts in your hand, or what of a saved castle doesn't stand yet, as text through `Remotes.CastleHand` (a RemoteEvent), at most every 0.12 s and only when it changed; alone in a
  server nothing. The server takes at most 20 a second, only a text it can read, only in a run, and writes it on the player as the attribute **`CastleHand`**; empty hand, closed screen, end of the run: gone.
- **What you see**, while your own screen is open: their ghost, fainter than yours, with their name over it, in a colour each player has on every screen (by the order of their UserIds: blue, violet, orange, pink). One part slides
  as they aim. It is only a picture: nothing of it counts for where you can build.
- Rolled things (rings, bells) in their hand don't show.

**Tests** `hands_tests` and `hands_tests touch`: the text there and back, spoilt texts and noise, the server's limits, one and three other players, what is sent and how often, somebody leaves, the end of the run, a saved castle where a friend's part stands.

### A bridge at a room's corner
A doorway needs 4.5 studs, and the corner post of the room leaves 3 of the bridge's width there, so flush with the corner there was no door, and that is where one points first when joining a tower to a wall. A narrower door would be
tighter than the 4 studs every way has to have. So **the bridge clicks on a step (2.25 studs) further in by itself**, where the door fits: at rooms, square towers and gates a step in, at a round tower in the middle (`CastleJoin` noDoor,
`GameConfig.Castle.Snap.NoDoor`). It looks at the storey the bridge leads into, or, while that isn't built yet, at the one below. Who points past the corner still gets it flush, with the line "No door here: move it in a bit".
A wall that stands flush with a tower's corner stays flush (that is how castles look); a storey put on that tower says "No door onto the walk beside it".

## Part H: castle step 2, how the parts look (behind the same switch)
Pictures and critique: `looks/NOTE.md`. All eight shapes of part F in cubes, in the four styles, with everything the ways ask for.

**Files.** Util `CastleParts` (a part's cubes; what stands at which health, in which order), `CastleShapes` (which looks a part is put together
from), `CastleMasonry` (the stonework), `CastleLay` (laying stones), `CastleSeams` (what lies round a part, as one text), `CastleSketch` (a part in at most
40 boxes), `CastleFurniture`, `CastleTrim` (tops, colours, signs: Part G "LOOK"). Data `CastleParts`, `CastleTrims`. Client `CastleCubesController` and its folder `CastleCubes` (`Draw`, `Bake`, `Bars`, `Decor`,
`Movers`, `Pool`, `Meter`). Studio tool `tools/castle/bake_looks.luau`.

**Who says what is drawn.** `CastleService` writes on each part's model, and only when it changes:

| Attribute | What |
|---|---|
| `Shape`, `Style`, `Seed` | what it is |
| `Look`, `Trim` | the rolled structure whose look it wears; top, roof colour, banners (`CastleTrim.Of`) |
| `Seams` | one short text: doorways, hatches, battlements, what is walled up, where a neighbour touches it, where the eaves have room, a bridge's legs (`CastleSeams.Text` / `Read`) |
| `Health`, `MaxHealth`, `LastHit` | how much of it stands, and where the cubes go first |
| `Bars`, `Lids` | what shuts a doorway or a hatch while the part behind it is down |
| `Carry` | what stands on it (those cubes go late) |
| `FallDrop`, `FallAt` | it has fallen this many studs (less than 0: it goes back up) |
| `Builder`, `BuiltAt` | a new part of somebody else comes down from above |
| `Held`, `Fade` (only on this client, from the build screen) | not drawn; see-through, and what stands in it doesn't show |

**After any change of a look:** `lune run tools/castle/looks_tests.luau` says which number belongs in `Data.CastleParts.Bake.Version`; then bake again in Studio (625 looks, only the changed ones
are made anew). Until then the game sees that the baked looks are old, says so in the Output and merges on the player's machine instead.

**Stonework of a rolled structure** (2027-01-01, `stonework/NOTE.md`): Dragonbone Barricade, Magma Rampart and Starwheel Hall have a wall and battlements of their own
(`Data.CastleParts.Styles[<item id>] = like(<material>, { colours })`, a `Body` in `CastleMasonry`, a form in `CastleMasonry.teeth`). They are not in the bake: each player's machine
merges them. No more of them until Studio has shown how long that takes. The other 52 are one of the four materials with their own top, colours and sign.

**One castle, not boxes side by side.** A side that a neighbour touches gets no window, no corner stones and no battlements there; the joint is flat. Two
doorways that overlap become one wide one. A walled-up doorway keeps its frame, with rough stones in it. A bridge gets arches where it hangs on something
and legs where it lies on something. Eaves stop where a neighbour stands. No two colours ever lie in one plane (that would flicker).
What sticks out over the part below rests on brackets: they belong to the lower part (`Seams` letter `T`, `CastleSeams` Juts, `CastleMasonry.Jetty`), are worked out so that two parts never
build into the same space, are only drawn, and keep clear of a turret that hangs there (letter `G`, `CastleSeams` Guns). `S` = the roof or the battlements of a
lower part rise before that side (`CastleSeams` Rises): no banner hangs there. `H` in `Seams` = not on the ground: marble then has no gold foot (`Data.CastleParts.Upper`). A straight
wall has six faces (`Data.CastleParts.Faces`, `CastleMasonry` FACES; a letter a bay, so a new one is one short word), everything else two.

**For the build screen:**
- `CastleSketch.Of(shape, style, cuts, most?)` -> `{ { Kind, CFrame, Size, Color } }` in the space of the part's cells, what matters most first, at most 40 (`most`: 12 are
  enough for a castle in a small picture). `CastleGhost.Boxes(shape, cuts, style, most)` gives it as soon as `Castle.Plain` is off, so the ghost, the drop, the
  shelf, the pictures of saved castles (16 a part, in the colours of their styles) and `Rough` (12) use it already. A whole castle: 60 parts are about 1,200 boxes.
- `CastleGhost.Body(model, name, on)` is set by `CastleCubesController`: the Model that holds what is drawn of a part while somebody lights it (`Hold` / `Release`), so an outline goes
  round the cubes. Any number of names at once.

**Never half done on the screen.** What changes at a part is made ready out of sight, over as many frames as the machine needs, and shown in one frame. Before
this a slow phone could show holes for up to 7.5 s and cubes twice (flicker) for up to 2.4 s.

**Meshes.** Whole parts are a few meshes. Baked in Studio: every shape on its own and all of `Data.CastleParts.Samples`, about 500 looks (an estimate: 12 to 15 MB in the
place). What isn't baked is merged on the player's machine while it goes up, and drawn in plain boxes until then.

**Few parts, also when it is broken** (user: "also the game is so laggy. can u make it run more optimally"). Only what is being hit right now is drawn stone by stone. The rest of a broken part, and all of
it 2 to 3 s after its last hit, is merged into a few meshes, broken as it is (`Draw.Settle`, `Bake.Set`). A part far from the camera, or one there is no room for (`Quality.Singles`), crumbles in steps of
merged pieces; a hit it can't answer at once throws up to 3 loose chips, so every hit shows. The heavy sums (which cube goes next, the boxes of a merge) are spread over frames: they pause about every ms.
The Summit (60 parts, 161,756 cubes) with every third part half broken, parts on the screen, measured with the real drawing code outside Roblox:

| | High | Normal | Phone | Performance |
|---|---|---|---|---|
| before, nobody hitting | - | 4,628 | 4,041 | 3,965 |
| now, nobody hitting | 805 | 730 | 669 | 628 |
| six of them being hit: on average / at most | 1,992 / 2,357 | 1,580 / 1,709 | 936 / 1,012 | 718 / 749 |
| all twenty being hit: at most | 2,576 | 1,819 | 1,012 | 949 |
| a part that is hit changes at least every (six / twenty hit) | 0.3 / 2.0 s | 0.5 / 2.2 s | 1.6 / 4.0 s | 0.7 / 2.0 s |

- Whole it is 595 parts baked, 892 merged on the machine. If nothing is baked **and** nothing can be merged it is up to 17,400 plain boxes: so bake.
- After the wave all that is broken builds itself up at once: whole after about 2.5 s (4 s on a machine 5 times slower), up to 2,360 parts (Normal), 1,170 (Phone), 3,580 (High) meanwhile.
- 300 monsters (250 hits a second on 20 parts) cost no more than 20: a part's work follows how much of it goes, not how often it is hit. Normal 1,853 parts at most, Phone 1,144.
- Nobody hitting, High: 797 to 814 in 14 runs. Until 2027-01-01 it was up to 1,075 in about one run in four: a part's last merge was overtaken by a change, or its turn came while it
  was still being drawn, and nobody asked again, so up to 250 loose cubes stayed for good. `controller_sim` ("the odd cases") forces each way that can happen.
- First chip in the frame of the hit. First stone of the part itself after 0.18 s on Normal (at worst 0.27) and 0.27 s on a phone (at worst 0.67); hit again: 0.06 and 0.11 s.
- Memory: a look whose cubes are in use 1.2 MB on average (round tower 1.9, bridge 0.3), shared by equal parts, given back 12 s after the part is whole. A third broken: about 25 MB, all 60: 66 MB. The plans: 14 MB.
- Triangles of a whole part (at most, 12 a box): wall 4,900, slanted wall 8,600, gate 9,000, room 16,200, round tower 18,600, square tower 13,000, bridge 3,300, stairs 4,300.
- What a merge (`UnionAsync`) costs on a real machine only Studio can say: the test counts 5 ms and 0.15 ms a box; ADMIN "Cube test" prints the real number ("merges of .. ms").

**Building itself up again** (user: "and then rebuild when they regen"). A few broken parts: stone by stone from the ground up, 3 s. Many at once, or a phone: what there is room for goes stone by stone, the
nearest first; the others go **look by look** (a side of a room, a floor, a roof), each whole at once with a few of its cubes flying in, one part beginning after the other, and never long between two looks (`Rebuild.Gap`). A look that is whole again is one
mesh, so nothing is merged for it. Numbers in `Data.CastleParts.Rebuild` (`Few`, `Quick`, `Spread`, `Wait`, `Late`, `AtOnce`), code in `CastleCubesController` (`turn`, `build`) and `Draw.Raise` / `Draw.Fits`.
The test holds it to that: with twenty broken parts each one shows something new every 0.8 s or sooner (phone 1.2), and something of the castle grows every 0.5 s.
Until 2026-12-31 a part there was no room for stood still for up to 2.7 s and then popped up whole (it came in with "Few parts").

**What the rules leave open** (not bent, for whoever owns them):
- A bridge's legs are only drawn: one can walk through them.
- Colours and signs never make a wall anew: banners (`BannerRound_`, `Banner_`, `BannerSlant_`), flags and pennants are looks of their own, shared by all materials; a roof or a gate's
  crest in another colour is the same stones with other colours ("Roof~Red"). Only what the four materials wear by themselves is baked.
- A slanted wall cuts off the corner of a stair beside it (its solid does too). It looks natural.
- A room (18 deep) on a gate (9 deep) hangs over by 4.5 studs at both ends; since round 3 of `looks/NOTE.md` brackets hold it.

**Tests** (Lune, from the repo root): `cube_tests.luau k/10` (every shape, style and roof, the parts of the three samples and four random castles: what stands matches the health, nothing floats, the last row spans the whole width, the ways
are free, no flicker), `controller_sim.luau k/200` with k = 2 to 59 (the real drawing code with a made-up clock: fast, slow, phone, 60 parts, meshes late or missing; it fails when the Summit needs more parts than its `AIM`), `controller_sim.luau film out.json` (the pictures of a fight).
**Pictures:** `shapes_export`, `castles_export`, `sketch_export`, each gives a file for `render.js`.
**In Studio:** sync the files, run `tools/castle/bake_looks.luau` until it says "all baked", save the place; ADMIN TOOLS "Castle: ring", "Castle: eight sides", "Castle: summit".

## Part I: turrets and castle work together (behind `GameConfig.Combos = false`)
Plan, names, numbers and what is built: `COMBOS.md`. Part 10: the coats on monsters and what sets them off, needs no castle. Parts 11 and 12: the eight
special rooms (Kitchen, Forge, Windmill, Water Spout; Storm Spire, Observatory, Ice House, Tar Kettle), need both switches. Names the castle's side shares with them:
- A part that is a special room has `Room` (text, `Util.RoomRules` Write / Read) and its model the attributes `Room`, `RoomSpots`, `RoomTop`,
  `Serves`. Its look is the rolled structure's own until the player picks another (Part G "LOOK").
- Requests: Build and Move as ever, with `Uid` a rolled room from the bag; `Room` { Id, Uid } makes a plain part a special room; `Look`: Part G.
- A special room is not `CastleTough.Replaced`: it stays in the bag until it is placed, and comes back to it.
- On a room's model for clients: `Cook`, `Strike`, `Spit` (the server's time it happens), `Beat`, `Blow`, `Gaze` and `GazeAt` (`Look` is the outfit it wears, text); on a turret's `Rooms` and `Charged`.
- What a hot thing leaves on the ground is the turret's show message `Combo`, "Embers", with its kind (`Row`, `Chip`, `Ring`, `Split`, `Fist`; `Data.Combos` `SetOff.Forge.Leaves`) and two points for each place. A new
  solid turret says with `Break` (or `Leaves`, if it only counts there) which it is.
- A room's loose parts are a guest of the turret shows' budget (`TurretFx.Director` Guest): one in the middle of its action goes first.
- What hangs on a room's walls keeps clear of doors, ladders, hatches and turrets (`RoomModels.Dress`), and moves when one opens there.
- A thing of `RoomModels.Things` may have `Spin` (it always turns, radians a second) and `With` (it moves as that other thing does: the sails on the mill's back);
  `CastleRoomsController` reads both. `ctx.Dye` = the colour of its cloth (`RoomModels.Dye(style, trim)`), from the banners the part wears.
  In `RoomSpots` a mill's sails are 0, smaller ones over a doorway 0.25, a small mill on the corner of the roof 0.5 or -0.5.
