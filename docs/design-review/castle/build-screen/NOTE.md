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

## Pictures

`rolled.jpg` (what was rolled, how tough the castle is; desktop and phone), `above.jpg` (the camera; desktop and phone), `first.jpg` (what one sees who
opens it for the first time) and `night.jpg` (44 parts by night), full size. Made with `screen_shots.luau` and `view_shots.luau`, drawn by `screen.js`.

## Critique, round 1

| What looked wrong | What was done |
|---|---|
| Rolled side: an unexplained gap on the shelf where nothing lay | dark dents: that is where the next ones go |
| A fence in the way was called "a turret" | "Move the Storm Pylons first" |
| LEGENDARY stood out over its tile | the word fits the tile's width |
| Phone: "TAKE DOWN 2" filled its button | "TAKE 2", then "ALL 2?" |
| The first look down was so steep that the monsters' rift was off the screen | 34 degrees instead of 40: castle in the middle, rift at the top |
| Opened again after the castle had grown, the camera hung inside a tower and the ghost filled the screen | it frames the castle anew when 4 parts or more have come or gone; what the camera flies into turns see-through and isn't pointed at |
| The pin stood 40 px beside the rift it points at | the pin's free area is centred, and it may go higher up |

## Critique, round 2

| What looked wrong | What was done |
|---|---|
| Pointing just past a wall's end put the next wall in front of it, half over it | a wall or a bridge that goes on in one line counts 4 studs nearer (`Snap.On`) |
| Phone: after the first wall the next ghost hung behind it, unseen | it hangs beside it, the way the last two went: the tick alone builds a row |
| Phone: the grip lay on the ghost, most of all with a big castle | it hangs under the ghost's lowest edge; where the shelf is in the way, to its left |
| Phone: the pin touched the toughness text | its area is narrower there |

**By night** the ghost reads as well as by day: its green line, the teal ways and the white turret marks carry their own light. The castle itself is dark
blue: turning up the light while one builds isn't needed for the ghost; judge it again with the cubes, in Studio.

**Still not good, or not to be judged here:**
- With the camera low behind the castle the red arrows are hidden by it; then only the pin says where the monsters come from.
- How it feels to fly (start, stop, the way up and back), whether see-through walls look clean in cubes, and the rift's own light: only in Studio.


# Third part: your saved castles, and what your friend is about to build

## Plan

**What makes such screens good elsewhere.** Building games that let one save a base (blueprints) do three things: the picture is the thing
itself and not a file name; one press shows the whole of it as a ghost where it will stand; and what is missing is a number that goes down
while it grows. What makes them bad: lists, forms, "are you sure" boxes, and a blueprint that refuses as a whole because one block is in the way.

**Saved castles.**
- The shelf gets a third side, **SAVED**, beside ROLLED: three wide cards, each with a picture of the castle made of its own parts, seen from
  where the monsters came. No names to type, no list, no window.
- A press on an empty one saves what stands. A press on a filled one takes it in your hand: the whole castle as a ghost at its place, its
  parts coming up one after the other. The camera goes back until all of it is on the screen.
- **What the ghost says:** green goes up now; white and thin comes later, when the castle may be bigger; red can't come (a friend built there). What of
  yours is in the way turns see-through, and a line says how many come down.
- **R turns it** by a quarter: the whole castle swings round the middle, it doesn't jump. It starts turned the right way: its front to where the
  monsters come from in this run.
- **BUILD IT** (a click in the world, the green tick, R2). When something of yours has to come down it asks once more, on the same button. Then it
  goes up part by part, and the button says STOP. The card counts: 12 OF 28.
- **One undo** takes the whole of it back, with what had to come down for it and the turrets on it.
- **In a new run** with nothing built yet, the screen opens with the castle you used last in your hand: one press and your castle is on its way.
- **SAVE** writes over the chosen one, asked twice on the button itself.

**Your friend's ghost.** What the other player has in their hand shows on your screen too, fainter, in that player's colour with their name over it, and
it slides as they aim. So two people don't build in the same spot, and can point at things without a word.

## Pictures (saved castles)
`saved-desktop.jpg` and `saved-phone.jpg` (`tools/castle/design_shots.luau` + `screen.js`): the real buttons, ghosts and cards. A new run with the
last castle in the hand (green now, white later); turning / going up; what is in the way, asked twice (red); saving over one.

## Critique, round 1 (saved castles)
- The line ("11 more as the castle grows") lay right over the castle, on a phone through the middle of it. **Now** it stands on the shelf's edge, and
  the camera lays the castle into what is free between the shelf and the pin where the monsters come from.
- "CASTLE 1" over a card that is gold and has a 1 on it said nothing. **Gone:** one line less, and the place is the line's.
- The button showed an icon and a word far apart. **Now** they are one group in the middle.
- The room on the card PARTS was cut off at the edge. **Now** all of it shows.

## Critique, round 2 (saved castles)
- On a phone the pin covered the keep. **Now** a saved castle is laid under the pin, a little smaller.
- SAVE was 32 pixels high on a phone. **Now** 44, and the shelf is only as high as that needs.
- On small phones (667 and 640 wide) nine cards didn't fit beside PARTS LEFT. **Now** the number stands over the shelf's left end there, DONE is
  narrower, the cards are 38 to 44 pixels. The number and the name of the shape lay over each other: moved apart.
- The turn waited for the check of the new place. **Now** it swings at once and the colours follow.
- What stays: a big castle is small on a phone while its ghost shows. Two fingers bring it nearer.

## Pictures (your friend's ghost)
`friends.jpg` (`tools/castle/hands_shots.luau`): you hold a room (green line), one friend a tower, the other a row of walls; then a friend with a whole saved castle.

## Critique, round 1 (your friend's ghost)
- Pink looked like red, and red says "can't go there". **Now** the colours are blue, violet, orange, and pink only for a fourth player.
- A friend's castle was a violet block in which your own ghost drowned. **Now** much fainter: the line round it carries the colour.
- The name hung behind the pin when a friend held a high castle. **Now** it stands at the average height of what they hold.

## Critique, round 2 (your friend's ghost)
- Your own ghost stands out in both, the names can be read on a phone, nothing of a friend's can be pressed or pointed at.
- What stays: rolled things (rings, bells) in a friend's hand don't show, and a friend's row over another friend's looks mixed. Both are rare.
- Found while testing it: a saved castle's card stayed gold after the screen had been closed with it in the hand. Mended.

# Fourth part: special rooms and LOOK

## Plan
A Kitchen is seen, not read: one with a goat beside it must be clear without a word (rooms and numbers: `../COMBOS.md` part 11).
- **On the shelf** a rolled room is a card on the ROLLED side with its little model. In the hand its line says KITCHEN • FEEDS HUNGRY TURRETS.
- **Lines of cubes** run from the giver to the taker, in the room's colour, with a glow round both ends; out of touch there is none. The same with a
  turret in the hand, from the bag or the hotbar, on a castle and off it. The Water Spout shows the ground it wets.
- **No spot left for another part:** point at a plain part of the same shape, it becomes the room.
- **No slot left** (2027-01-01): a rolled room still comes into the hand when a special room of its shape stands. Point at that one and the two swap; anywhere else it is red
  and says "No slot left: point at the one it takes the place of".
- **An edge in the room's colour** (2027-01-01) round up to four turrets that would be served if the room stood at them, and round the room with a turret in the hand
  (`../combos/hungry.jpg`). A line of cubes means it works, an edge that it could.
- **LOOK** on a chosen part: a strip over the buttons with the looks you have (the four free ones, then the rarest you rolled, seven a page) and the two roofs. It
  changes at once; the next new part wears it too. It is there as soon as the castle is drawn in cubes (`Castle.Plain = false`).

## Pictures (special rooms and LOOK)
`../combos/rooms-build.jpg` (`tools/castle/room_shots.luau` + `screen.js`).

## Critique, round 1 (special rooms and LOOK)
- The lines were strings of crumbs, lost before battlements. **Now** cubes nearly twice as big, a higher bow.
- A turret held over a room with a pointed roof was inside the roof, out of sight. **Now** the roof is off while you hold it there, as it will be once
  the turret stands on it.
- The last page of LOOK had a hole between the cards and the arrow. **Now** dents, as on the shelf.
- A chosen room said "Kitchen", one in the hand "KITCHEN • FEEDS HUNGRY TURRETS". **Now** both the same.

## Critique, round 2 (special rooms and LOOK)
- On a phone the lines, the glow and both names can be read, and the strip stays off the castle's middle. With five looks a page there it takes three pages for eleven.
- What stays: until the looks are drawn, several cards in LOOK show the same picture with another colour behind it. The name over the strip says which it is.

