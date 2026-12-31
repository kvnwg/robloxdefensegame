# Piloting: the pictures

**These are films made outside of Roblox.** The game's own scripts run in a pretend client on plain Lune (the act on the server, the show, the
pilot's camera, the HUD), three.js draws the parts, and a browser draws the HUD tree the scripts built, in Montserrat. Light, grass, particles and the
monsters are stand-ins, the grey boxes only mark where the rest of the HUD is, and nobody has played it yet. How it feels, sounds and
runs can only be seen in Studio. A robot with average hands plays in them (50 ms from the server).

| | Pilot, desktop | Pilot, phone | Another player |
|---|---|---|---|
| Snowball Roller | `snowball-desktop.jpg` | `snowball-phone.jpg` | `snowball-others.jpg` |
| Giant Toaster | `toaster-desktop.jpg` | `toaster-phone.jpg` | `toaster-others.jpg` |
| Wobbly Tube Man | `tubeman-desktop.jpg` | `tubeman-phone.jpg` | `tubeman-others.jpg` |
| Rock Goat | `goat-desktop.jpg` | `goat-phone.jpg` | `goat-others.jpg` |
| Spring Glove | `glove-desktop.jpg` | `glove-phone.jpg` | `glove-others.jpg` |
| Log Roller | `logs-desktop.jpg` | `logs-phone.jpg` | `logs-others.jpg` |
| Popcorn Pot | `popcorn-desktop.jpg` | `popcorn-phone.jpg` | `popcorn-others.jpg` |
| Banana Monkey | `monkey-desktop.jpg` | `monkey-phone.jpg` | `monkey-others.jpg` |
| Giant Mousetrap | `trap-desktop.jpg` | `trap-phone.jpg` | `trap-others.jpg` |

Make them again: `MOBS=40 GAP=0.15 HEALTH=3 tools/turrets/pictures.sh pilot SnowballRoller 2.65 3.4 5 5.8 6.1 6.9` (Toaster 2.6 2.9 3.1 3.3
3.6 5.2, Tube Man 2 2.6 3 3.3 5 7, Rock Goat 2.3 2.8 3.2 4.6 5.2 5.8, Spring Glove 2.6 3 3.9 4.4 4.9 5.6, Mousetrap 2.3 2.7 3.5 3.9 4.4 4.9,
Log Roller 4 4.9 5.6 7.3 7.7 8.7, Popcorn Pot 3.5 4.6 5.2 6.4 7 8, Banana Monkey 2.7 4.3 4.9 5.8 7 8.2).

## What looked wrong, and what changed
**Round 1**
- Turret and pilot stood in the middle of the picture, on top of the crowd. The toaster's camera went to its left, the pilot of the tube man
  beside him.
- The snowball's camera sat so low that the crowd hid the ball. It is higher, and higher still the bigger the ball gets.
- A wall under the turret filled the lower half: the camera now treats the building under you as see-through, as manning does.
- The keys were all dark and read as decoration. What you play with is gold now, GET OFF and START WAVE stay dark.
- The multiplier jumped about as its digits changed. It has a fixed width.

**Round 2**
- At the start of a throw the ball filled the screen. The camera now stays behind the snowman, watches it drop, and goes after it once it lies on
  the ground.
- The biggest ball hid everything in front of it: it grows to 4 studs instead of 5.
- After a burst you saw the grass where the ball had been. The camera rises now, so you see who flies.

**Round 3**
- The action sat behind the gauge, worst on phones. The picture is tilted a little (more on small screens), so it sits above it.
- The cut back from the ball went straight through the snowman. Long cuts go over things in an arc.
- The pilot covered the tube man each time he leaned to that side: another step to the side.

**Round 4** (after a look by somebody else)
- The pilot still covered the tube man when he leaned over, and "IN THE SWING!" lay on his body. The pilot stands 8.5 studs to the side now,
  still on the wall, and the word comes up on the free side (`Act.Pilot.Word`).

**Rock Goat**
- Round 1: half the picture was sky, the goat stood on the ring he aims with, the pilot in front of the crowd. The camera is 5 studs higher and
  looks down on the lane; pilot to the right edge.
- Round 2: the line the boulder rolls along was a hair; the word lay over his back. Wider line, word on the free side.

**Spring Glove**
- Round 1: the second line (where the monster will fly) lay on the ground, and in a crowd nobody saw it. It runs over their heads now, wider at its end.
- Round 2: a monster that was thrown about a lot already didn't fly (its Grit was used up), so the ring had promised something that didn't happen.
  The blow goes on to the ring without it now, and a big one shows its ring round itself. The best robot also stood boxing a boss for nothing:
  a big one counts as a good hit.

**Giant Mousetrap**
- Round 1: the count stood at the edge of the screen while you look at the trap, the cheese lay under its board where nobody could see it, and a
  third of the picture was sky. Words can hang over a point of the world now (`k:Word(..., at)`), the cheese is a yellow ring round the board that gets
  thinner and blinks red at the end, and the camera is 5 studs higher.
- Round 2: only 4 monsters fit on it (they keep 4 to 5 studs apart), so there was nothing to be greedy for. The pilot's trap is 1.7x as big: 6 to 11.

**Log Roller**
- Round 1: the logs piled up in front of him, where they lie when he works alone, so his own back hid the one thing to look at. -> The pile has a deck and a
  crane beside him.
- Round 2: now the crane stood in front of the crowd. -> Its post is on the far side and the camera looks between the pile and him: the pile left, the lane and
  the crowd in the middle, the pilot right.
- Round 3: on a phone the gauge lay over the lowest log, and the word on the crowd. -> The camera is further back and looks lower; the word stands beside the
  pile.

**Popcorn Pot**
- Round 1: how hot it is was a ring on the ground to keep on a gold ring. Both lay under the crowd, white on yellow: you couldn't tell. -> An upright meter
  beside the crowd (new in PilotHud, any way can use it); the ring only shows where it rains.
- Round 2: the popcorn was small and white whatever you did. -> Bigger, and golden while the heat is right, so that a good moment is seen on the monsters by
  everybody.

**Banana Monkey**
- The first way (lay a row of peels across the lane, as in DIRECTION) didn't work: in a dense crowd somebody steps on every peel the moment it lands, so there never
  was a row, and on walls it did no more than the monkey alone. -> The monkey surfs himself now, from banana to banana.
- Round 1: a brown lump on his belly under the monsters. You couldn't find him. -> He stands on half a banana as his board, a yellow wake behind him, half as big again
  as at home.
- Round 2: he grew, but his face and arms didn't, so he had none. -> They grow with him, sunglasses first, and the camera comes closer while he is out.

## Still open
- The word ("AVALANCHE!") lies over the crowd for 0.8 s on phones. Left so: it is what you just did.
- The gauge says 1.5x for a blink after a first golden toast, until the server's answer is there (about 0.1 s).
