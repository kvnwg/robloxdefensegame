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
