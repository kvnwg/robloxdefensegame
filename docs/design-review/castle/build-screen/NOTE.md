# The build screen (castle step 2)

User, 2026-12-31: "i want it to feel like a gaem where u can actualyl build a sick looking castle", "what i also want to give the
players is freedom", "how they latch on to eachother, and if i go inside, is there a way to walk through". Behind
`GameConfig.Castle.On`. Rules: `../BUILD.md` part F; what is shared with the looks: part G there.

## Plan

**What makes the references good** (`docs/reference-notes.md`, today's HUD pictures):
- The middle of the screen belongs to the world. Everything else sits on its edge, in one kind of frame.
- One thing is the brightest: the card you hold. Everything else is charcoal.
- The loudest text is a number.
- The thing you do is shown in the world, where you look, not in a panel.

**So here:**
- **The castle is the screen.** What will happen is drawn on the part in your hand: doorways and ladders that will come glow,
  a side that gets no way is marked with the reason, parts that would come down turn red, pegs show where a turret can hang.
- **Bottom centre: the shelf.** Seven shapes, each with its own 3D picture. The one you hold stands up out of the shelf in gold.
- **Left of it: the size.** One big number: how many parts you have left. What you are about to place is taken off it as you
  aim (a row of five: 14 becomes 9).
- **Right of it: undo, redo, done.**
- **Left edge: the floors.** The floor you work on, up, down, all. On a phone it is above the thumb.
- **Right edge on a phone:** a big green tick where the jump button was, turn next to it.
- **No panel, no list, no pop-up.** One line of words, at the part itself, only when it can't go there or something is worth
  knowing. Its words come in one after the other.

**How it feels:**
- The ghost slides to where it clicks on (0.08 s) and gives a tick when it catches. In the open it follows the pointer.
- Placing: the part drops 5 studs in 0.16 s, squashes, thuds, and is yours at once. The server is asked meanwhile; if it says
  no, the part turns red and goes, and the reason stands there.
- The ways that opened light up once and fade.
- The next part is in your hand already.

**Colours** (`UIKit.T`): charcoal frames, gold = what you hold, green = goes here and "place", red = can't or comes down, teal =
ways through, amber text = worth knowing. Nothing else.

**Icons:** the icon pack has no undo, turn, door or ladder. They are drawn as glyphs of small squares, like the cubes the castle
is made of, all white with the same ink edge.

## Pictures

`desktop.jpg` (1280 x 720) and `phone.jpg` (812 x 375): the real screen (`CastleBuildController`, `CastleBuildUI`, `CastleGhost`,
`CastleMirror`) run in the pretend client against the real `CastleService`, drawn by a browser. The castle behind it is in
today's plain boxes (`Castle.Plain`); the shapes in cubes come from the looks builder. `room.jpg` is one of them in full size.
Made with `lune run tools/castle/screen_shots.luau <out.json> [touch]` and `node tools/castle/screen.js`.

Desktop, left to right: a room at the side of another (two doorways will come, pegs for turrets), a row of walls pulled with
the mouse, a tower on a roof (ladder and door that come, a door that closes), a bridge that would get no door, too far out,
the ways light up after placing, DOORS, TAKE DOWN asked twice.

## Critique, round 1

| What looked wrong | What was done |
|---|---|
| The glyphs were fuzzy: gaps between their squares, ink showing through | squares of whole pixels, the edge 2 px, the glyphs bigger |
| The ghost was green all over: one couldn't tell a room from a tower | it keeps the colours of the real part in a green line; only "can't" is red all over |
| Door frames lay over each other, one saw bars, not doors | thinner frames with a light in the opening |
| The marks for turrets were loose white crumbs | each is a small turret: plate, head, barrel |
| Dark pictures on dark cards | cards in the grey of all buttons |
| Red words on green grass were hard to read | white words with a dark red edge |
| DOORS: buttons lay on each other from far away | they push each other apart (52 px between their middles) |
| The next ghost stood in front of the ways that had just opened | it waits 0.45 s or until the pointer moves |
| LOOK was there but did nothing | it comes when there is a look to choose |

## Critique, round 2

| What looked wrong | What was done |
|---|---|
| Phone: the grip lay on the shelf and the name | it stays above both |
| Phone: MOVE, TURN, DOORS: the word ran through its glyph | glyph up, word down |
| Phone: a grey tick stood there with nothing in the hand | tick and turn are only there when something is in the hand |
| The reason lay across a small ghost under the wave card | no room above: it stands beside the part |
| "18 LEFT": left of what? | "18 PARTS LEFT" |
| "one step in" says nothing to a player | "No door here: move it in a bit" |

**Still not good, or not to be judged here:**
- The plain boxes. Judge the castle itself when it is in cubes.
- A phone's ghost at the far end of the castle is small; the building camera (point 5) is for that.
- Smoothness, sounds, how the drop feels, the real Highlight line: only in Studio.

# Second part: what you rolled, how tough it is, the camera

## Plan

**What you rolled stands on the same shelf.** Rings, fences, arches, bells and barracks are placed from here too. One more card at
the right end of the shelf turns it over: PARTS or ROLLED. It lies where it lay, so the way back is the same press.
- A card there is the thing itself: its 3D picture on a stage in the colour of its tier, how many of it, its name.
- The number on the left says how many more of these you may place (the structure cap), as it says how many parts are left before.
- Placing one is the same hand: point, turn, click, green or red, the reason at the thing. A click on one that stands picks it up.
- Today's walls, barricades, rooms and platforms aren't placed any more. They stay in the bag to be sold and go first when it is full.

**Toughness has a face.** Top right, where the HUD's right column is away: the structure your castle is as tough as, on the stage of its tier,
and one big number: what a wall takes. A better roll: the number climbs in the break in which it starts to count, the picture turns over
to the new one, a tick for each step. If you weren't looking (the screen was closed), it climbs when you open it. Outside the
screen a small shield with the same number sits on the STRUCTURES button and climbs there. No pop-up.

**The camera.** Building opens from above: the castle's middle in the middle of the screen, the side the monsters come from at the top.
The keys that walk move the camera over the castle, the mouse turns and zooms it as always, your character waits where it stands.
One button (V) goes back to walking: for rooms from inside. Leaving puts the camera back where it was.
In a fight the screen opens walking, because then you have to see yourself.
- **Floors:** what is above the floor you build on turns see-through, and the pointer goes through it.
- **What you build against:** red arrows on the ground at the edge of the build area on every side monsters come from, and a pin at the
  edge of the screen while that side is out of sight.
