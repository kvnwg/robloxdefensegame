# The castle rework: plan (2026-12-31; the user answered "should I start building?" with one more ask, "make sure u add
palces to actually put the turrets, let turrets stick to sides of walls": building starts with BUILD.md)

User, 2026-12-31: "the structures don't work togther and neither do the turrets, i want them to compliment eachother",
"it has to make sense, like a turret that drops logs that roll is increased damage by being higher up", "i want it to
feel like a gaem where u can actualyl build a sick looking castle with the stuctures u get. if u have to twist the rules
of how structures get used, how they are rolled, propose them to me". Then, after reading the first version: "but what i
also want to give the players is freedom. where they can build their unique looking castles as well". Then: "first, i want
u to explain to me how it works. how they latch on to eachother, and if i go inside, is there a way to walk through from
one part to another", "made of voxels and actualyl crumble as they are being destroyed, and then rebuild when they regen",
"even if they are just a tiny bit left, they still need to be fully destroyed before the enemy can move on from that
piece" (this version: "How parts join" and "Cubes" below).

Pictures: `latch.jpg`, `inside.jpg` and the clip `crumble.mp4` (how it works, in cubes), `free.jpg` (three players, the same kit), `grow.jpg` (one castle growing through a run) and `combos.jpg` (the
combos). They are concept pictures drawn
outside the game (`concept/`: `npm i three@0.169`, then `node shot.js` for the brick ones and `node voxel_shot.js` for the cube ones; the
brick look of the older three is replaced by cubes), not screenshots.

## Why it feels lame now
- You may place 3 structures, and each is already a finished building. Nobody can build a castle out of 3 buildings.
- A turret on a Marble Fortress does the same as one on a Timber Shack: nothing about a structure changes a turret.
- Roles hit in different ways, but no turret sets anything up for another.

## The seven rule changes
| | Now | Proposed |
|---|---|---|
| 1. What you can build | what you rolled, once each | every basic shape from the first minute, as often as your castle size allows |
| 2. How much | 3 structures, +1 every 25 waves | castle size: 12 parts, +1 every 2 waves, 60 at the end. The old 3 slots (+1 every 25 waves) become slots for special rooms |
| 3. What a structure roll gives | one finished building | a **style** (a whole look for every shape, and what its material does) or a special room. Rolling one you have makes the castle a level tougher, so no roll is wasted |
| 4. Strength and looks | the same thing | apart. Your best roll sets how tough the whole castle is. What each part looks like is your choice |
| 5. When a part breaks | gone for good | it crumbles cube by cube, stays down until the wave ends, then builds itself back up, free. Its place in the castle size stays used meanwhile, so you can't spam walls in a fight |
| 6. Where monsters go | straight at you, through whatever is in the way | to your gate, if your walls close. No gate: the weakest wall. So you choose where the fight happens |
| 7. After the run | the castle is lost | save the design, and put it back up in the next run |

Rolling itself (odds, Luck, tiers, cutscenes) and the turret slots (3, +1 every 25 waves, +1 a rebirth) don't change.

## How parts join (`latch.jpg`, `inside.jpg`)
**Latching on.** Drag a part near another one. Its ghost jumps flush to the nearest side and turns to line up; green
means it fits, red means it doesn't. Let go and it clicks on, with a thud and a flash along the seam.
- Every side of every part joins every other side, in any style. Along a side it slides in 4-stud steps, so parts don't
  have to be centred.
- Point at the top of a part to stack on it. It may stick out over the edge by up to half its width.
- Parts that touch hold together: at corners the doubled posts become one, so there are no gaps and no overlaps.
- A part needs something under it, or a neighbour it is joined to that stands. When its last support goes, it falls, and
  what stood on it goes down with it (as stacks do today).

**Walking through.** Yes, from one end to the other and up to the top without going outside:

| Part | Inside |
|---|---|
| Room, tower floor, keep | hollow, with a floor |
| Wall, slanted and round walls | solid, with a walk along the top |
| Gate | a passage under it and a walk over it; it opens for players, never for monsters |
| Bridge | you walk over it |

- Two hollow parts side by side: a doorway opens in the shared wall by itself (they must touch over at least 4 studs).
- One on top of the other: a hatch and a ladder by themselves.
- A tower beside a wall: a door onto the wall walk. A flat roof is a floor you can walk on.
- Tap a doorway in a break to wall it up, or to open it again.
- Doorways never let monsters in. They have to break the part. When a room falls, the doorway of the next room shuts with
  bars, so the next room still has to be broken too.

(The game already makes doorways and ladders between rooms today, D11 "Ways between rooms". Walls, towers and bridges are
new.)

## Where turrets go (`turrets.jpg`)
User, 2026-12-31: "make sure u add palces to actually put the turrets, let turrets stick to sides of walls".
- **On the side of any wall.** Point at a wall, room or tower and the turret sticks there, at the height you point at, on a
  bracket built from that part's own style. Every turret fits: bigger ones get a bigger bracket.
- **On top of anything flat:** wall walks, gates, bridges, tower tops, flat roofs, anywhere on them. A turret wider than the
  wall gets a small platform that sticks out, so you can still walk past it.
- **On a pointed roof:** the roof turns into a flat deck with battlements round it, and back when the turret goes.
- **Not there:** in front of a door, or where another part or turret is. The ghost turns red and says why.
- **It belongs to the part.** Move the part and its turrets come along. While the part crumbles, the cubes that hold the
  bracket go last. When it's gone, the turret drops to the ground or onto the part below.
- **Height counts for turrets on the side too** (logs, arrows). Monsters on foot can't hit a turret that hangs above their heads.
- How many turrets you may place doesn't change (3, +1 every 25 waves, +1 a rebirth).

## Cubes: crumbling and building back up (`crumble.mp4`)
- **Everything is cubes,** 0.75 studs each since "make the structures have more cubes" (2026-12-31; they were 1.5): a room is about
  2,000 cubes, a wall about 1,100. Rooms are furnished inside, in even smaller cubes (`BUILD.md` parts C and D).
- **What stands is what's left.** At 60% health, 60% of the cubes stand. They break off nearest to where the part is hit,
  tumble down, bounce and shrink away. Boss hits and explosions throw out a whole chunk at once.
- **Nothing floats.** A column goes from its top down. If a turret or another part stands on it, the corner posts and the
  floor that carry it go last.
- **It blocks until the last cube.** The last 5% is always one row of cubes along the ground, right across the part. To
  monsters on foot the part is as wide as when it was whole until its health is 0: nobody squeezes past, climbs over or
  walks through. A monster that started on a part stays on it until it is gone, then moves on. (Flyers fly over and ghosts
  pass through, as today.)
- **Turrets see over the stump.** Shots pass where the cubes are gone, so a broken wall also stops hiding what's behind it.
- **Between waves it builds itself back up,** from the ground up, in about 3 seconds: the cubes fly back in and flash as
  they land. Damaged parts fill in, fallen ones come back whole. During a fight nothing heals ("remove regen on
  structures", 2026-12-19). Turrets that were destroyed stay gone.
- **How it stays fast:** a whole part is drawn as a few big blocks that look like cubes. It only splits into real cubes when
  it is hit, on each player's own screen, with a cap on cubes and falling cubes at once (lower on phones). The server only
  keeps the health and one box.

## Freedom: every castle looks like its owner's
The first version had one tap turn the whole castle into the best material. Everyone would have ended up with the same
castle, so that is now one choice among many.

- **Any shape.** Straight, slanted and round walls, square and round towers, gates, rooms, bridges, stairs. They snap
  every 4 studs and turn by 45 degrees, stack up to about 8 floors, and can hang out over the edge (a part needs
  something under or beside it, or it falls, as stacks do today).
- **Any look, on every single part.** Each of the 55 walls, rooms, barricades and platforms we have now becomes a style with
  its own walls, windows and roof: Timber Shack, Marble Fortress, Sunstone Palace, Cinder Citadel. Put one on a part, on a
  tower, or on everything. Mix as many as you like. A timber castle is as tough as a crystal one at the same rolls.
- **Looks are yours forever.** A style you have ever rolled can be worn in every later run (this is what the Index is for
  then). What its material *does* only works once you roll it again in that run, and you can see when it's on: iron
  sparks, ice smokes, obsidian glows.
- **Trim is free.** Roofs, battlements, windows, banners and flags don't use up castle size, and you pick the roof and
  banner colours. (There is a cap so phones keep up.)
- **Change your mind.** In a break, moving, turning, restyling and taking down parts costs nothing.
- **Save it.** Three saved castles. In a new run one button puts yours back up in the order you built it, as your castle
  size grows, and you can stop and build on by hand at any time.
- **No best shape.** Height helps logs, arrows and the Storm Spire. Width helps moats, flames and barracks. Combos ask for
  things that touch or stand above each other, never for a fixed layout.
- **A clear start.** For players who don't want to design: three ready-made plans to follow or change.

Later, if the user likes it: your best castle stands in the lobby in small, for others to walk round.

## What the materials do
The material comes with the style, and it does something you can see:

| Material | From tier | What it does |
|---|---|---|
| Timber | Common | burns, so keep fire away |
| Stone | Uncommon | nothing special |
| Iron | Rare | carries lightning along every joined iron part |
| Ice | Epic | chills whoever hits it; melts next to a Forge |
| Obsidian | Legendary | fire can't hurt it; attackers burn |
| Marble | Mythic | heavy hits (bosses, bombers) do less |
| Bone | Divine | ghosts can't walk through it |
| Crystal | Celestial | splits lasers |
| Starsteel | Cosmic | carries lightning, and fire can't hurt it |
| Astral | Infinite | all of it |

World-only styles keep the world exclusives' own materials (sandstone, coral, cloud ...).

## Special rooms: what makes turrets work together
You roll them like everything else and hold 3 at a time (+1 every 25 waves). Each does one thing you can guess from
looking at it.

| Room | What happens | Works with |
|---|---|---|
| **Forge** | turrets on it or touching it shoot burning logs, arrows, bolts and bullets | Log Roller, Archer, Ballista, Gatling, Blaster |
| **Tar Kettle** (over the gate) | tips tar on whoever is at the gate: they slow down, and any fire sets the tar alight | Forge, Beam |
| **Water spout** | soaks monsters below the wall: lightning jumps to twice as many, frost freezes them solid. It also puts fires out | Tesla, Frost, Storm Spire |
| **Storm Spire** | must be the highest point. Lightning strikes it and runs through every joined iron wall into what touches them | Iron, Water spout, Tesla |
| **Crystal Tower** | aim a laser at it and it splits into four | Laser, Sniper, Beam |
| **Powder Store** | cannons, mortars and rockets touching it make blasts twice as wide. If it breaks, it blows a hole in your own castle | Cannon, Mortar, Rocket |
| **Barracks** | soldiers walk your walls as archers; with a Forge their weapons burn | Walls, Forge |
| **Bell Tower** | calls monsters to itself, so put it behind the gate | Gate, Tar Kettle, Blade Gate |
| **Blade Gate** | a gate with the swinging axe | Bell Tower, Tar Kettle |
| **Spike Moat** | spikes round the foot of the walls | Harpoon, Wind Fan |

## Turrets
- **Height matters, and differently for each.** Logs roll further, faster and harder for every floor they drop. Arrows
  and bolts reach further. Frost sinks, so from high up it spreads wider. Flames and beams want to be low, at the gate.
  Mortars don't care.
- **Three new turret kinds:**
  - **Log Roller:** drops logs that roll out through the horde. On the ground they barely move. They stop at walls.
  - **Harpoon Winch:** drags a big monster to the wall, into the spikes or under the blade.
  - **Wind Fan:** blows monsters back, and blows fire and frost further.
- **Turrets set each other up:**
  - soaked + lightning: the shock jumps twice as far;
  - soaked + frost: frozen solid;
  - frozen + a cannonball, a log or a hammer: it shatters and the shards hit the others;
  - tar or swamp gas + fire: it all goes up;
  - fire + wind: it spreads to the next monsters.

Every combo shows in the world (the wall sparks, the log burns, the beam splits). Placing something that will combo
draws a line to what it works with, so you see it before you drop it.

## Three castles this allows
- **Fire:** a Log Roller on a tall tower over a Forge, a Tar Kettle on the gate, a Wind Fan behind it.
- **Storm:** a ring of iron walls, a Storm Spire on the keep, water spouts all round.
- **Crystal:** one great laser and Crystal Towers at the corners.

## What happens to what we have
- 19 boring structures are already gone (2026-12-31): 9 props, 5 braziers, 5 launch pads.
- The other 55 walls, barricades, rooms and platforms become styles and keep their names and odds. The Index shows styles
  and special rooms.
- Barracks, bells, axe arches and spiked rings become special rooms. The two-pylon lightning fences go: the Storm Spire
  and iron walls do that job and look better.
- Falling stacks, rooms you can walk through, turrets needing a clear line (D38) and manning a turret stay.

## Order of work
0. The cube test (see Risks): one wall and one tower that crumble and build back up.
1. The shapes, free building, castle size, the gate rule and rebuilding in the break, with the first 4 styles (timber,
   stone, sandstone, marble). The castle look and the building itself come first: screenshots, a phone test and critique
   rounds before any combo.
2. Log Roller, Forge, Tar Kettle and the height rule.
3. Water spout, Storm Spire, iron and frost (soaked, frozen, shattered).
4. All 55 styles, colours, saved castles and the ready-made plans.
5. Crystal Tower, Powder Store, Harpoon Winch, Wind Fan, archers on the walls.
6. Re-tune the balance model (D20) to the new rules: it knows nothing about combos or castles yet.

## Risks, and how each is handled
- **Building on a phone:** free building is fiddly on a small screen. Big buttons for turn, up, down and undo, a ghost of
  the part before it's placed, and dragging a wall out in one go. Tested on the phone view in step 1.
- **Silly shapes that cheat:** a castle monsters can't reach, or a maze that never ends. The rule stays that monsters break
  what's in their way, and flyers reach every roof.
- **Lag:** 60 parts must not cost more than today's biggest set-ups (three Infinite fortresses are 27 big rooms). Cubes are
  the biggest risk in this plan. So step 0 is a test in Studio before anything else: 60 parts, 5 of them crumbling, 300
  monsters, on desktop and phone view. If it's too slow, the cubes get bigger (2 studs) before anything else is cut.
- **Too strong:** rebuilding for free and combos both help the player, so numbers stay low until step 6.
- **Old checkpoints:** a run saved before the change can't be turned into a castle. Its structures are removed and its
  turrets go back to the bag.
