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
