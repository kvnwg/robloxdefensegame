# Piloting: pictures of the first three

**These are films made outside of Roblox.** The game's own scripts run in a pretend client on plain Lune (the act on the server, the show, the
pilot's camera, the HUD), three.js draws the parts, and a browser draws the HUD tree the scripts built, in Montserrat. Light, grass, particles and the
monsters are stand-ins, the grey boxes only mark where the rest of the HUD is, and nobody has played it yet. How it feels, sounds and
runs can only be seen in Studio. A robot with average hands plays in them (50 ms from the server).

| | Pilot, desktop | Pilot, phone | Another player |
|---|---|---|---|
| Snowball Roller | `snowball-desktop.jpg` | `snowball-phone.jpg` | `snowball-others.jpg` |
| Giant Toaster | `toaster-desktop.jpg` | `toaster-phone.jpg` | `toaster-others.jpg` |
| Wobbly Tube Man | `tubeman-desktop.jpg` | `tubeman-phone.jpg` | `tubeman-others.jpg` |
| The Fisherman | `fisherman-desktop.jpg` | `fisherman-phone.jpg` | `fisherman-others.jpg` |
| Jack-in-the-Box | `jack-desktop.jpg` | `jack-phone.jpg` | `jack-others.jpg` |
| Hornet Hive | `hive-desktop.jpg` | `hive-phone.jpg` | `hive-others.jpg` |
| The Frog King | `frog-desktop.jpg` | `frog-phone.jpg` | `frog-others.jpg` |

Make them again: `MOBS=40 GAP=0.15 HEALTH=3 tools/turrets/pictures.sh pilot SnowballRoller 2.65 3.4 5 5.8 6.1 6.9` (Toaster 2.6 2.9 3.1 3.3
3.6 5.2, Tube Man 2 2.6 3 3.3 5 7).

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

## Still open
- The word ("AVALANCHE!") lies over the crowd for 0.8 s on phones. Left so: it is what you just did.
- The gauge says 1.5x for a blink after a first golden toast, until the server's answer is there (about 0.1 s).

# The Rares
Films as above (made outside of Roblox, a robot with average hands plays). Shared by the ways that point at the ground: `Controllers.PilotAim`
(the camera over the shoulder, the spot in the middle of the picture) and `Util.PilotMoves` (something that goes after your pointer, the same on
the server and here).

What they do against the same turret with nobody on it, over the same three hordes (`bench.luau <Id> -pAll`, measured on a copy with the other
builder's 51f20c9; Crowd of the hive went from 1 to 0.97 and of the Fisherman from 1.05 to 1.07 after it; mean of walls 0, 8 and 24 studs high):

| | Nothing (idle) | Average hands | Perfect hands |
|---|---|---|---|
| The Fisherman | 1.48x | 1.99x | 2.05x |
| Jack-in-the-Box | 1.50x | 1.91x | 2.15x |
| Hornet Hive | 1.55x | 1.85x | 2.25x |
| The Frog King | 1.54x | 1.99x | 2.20x |

## The Fisherman: drag and drop
Press with the ring on somebody, hold: it bites and hangs on your line, over wherever you swing the ring. The longer it is pulled up, the wider it
lands. Let go over the thick of them; it counts against the thickest place there was. Too long and it slips off; nobody at the ring: an old boot; a boss: he tugs while you hold on.
- **Round 1:** the crowd was a small patch in a wide meadow (the camera looks through a longer lens now: 58 instead of 70 degrees). The catch
  up there got lost against the others: you couldn't tell what it would fall on. A thread hangs from it straight down to its shadow. The
  same monster was hooked again and again, because it was the biggest: he sooner takes somebody else for 4 seconds.
- **Round 2:** "WHOPPER!" stood on the ones it had just landed on: it comes up on the free side, left of him.
- Open: the ring lies on the ground and the feet of a dense crowd hide the far half of it. The gold colour still shows.

## Jack-in-the-Box: you are the handle
Draw circles with the mouse, a thumb or a stick, any size, either way round (A and D in turn, or shaking it, work too). The handle goes round with
your hand and the tune is as fast as you turn; every note stings somebody. POP lets him out, and so does the end of the tune or a handle that
stands still. The more of the tune, the bigger he is; the quicker you played it, the better it counts. Nothing is aimed: he goes for the thickest
crowd, the ring shows where and how wide.
- **Round 1:** the box filled the left half and the handle, which is all you play with, was a small thing at its edge, seen from behind.
  The camera stands further to the side now, where you see it go round, and the pilot sees it 1.45 times as big.
- **Round 2:** he yelled for so long that the next tune had to wait. With a pilot he is back after 0.95 s instead of 1.45. While he is
  out a press only rattles the lid (it did nothing, which felt broken).
- **Round 3:** "POP!" stood on the ones he had just hit: it comes up on the right, where the picture is empty.
- Open: on a phone the round button covers a corner of the box. The handle stays free.

## Hornet Hive: the swarm is your cursor
No button. The picture stands still and your hand sweeps the swarm over the lane, like a cursor. The hornets come after it in a string; whoever
they brush is stung and gets a red bump on the head, and can't be stung again until it is gone (1.1 seconds). So you are always on to those
without one. Every 150 stings bring a hornet more (a kill counts for less than it does without a pilot, he kills far more) and the swarm gets wider. Unlike the laser dot of the cat (which sends her somewhere) and the whistle of
the coop, there is nothing to wait for: it is as good as your sweep.
- **Round 1:** the camera over the shoulder swam about with every sweep, and the nest stood in front of the lane. The picture stands still now
  and only comes along when the swarm wanders off (`PilotAim.Glide`), with the nest at the bottom right. The hornets were specks: 1.6 times as big.
- **Round 2:** you couldn't tell who had been stung already, which is the whole game: the bumps. The streak behind the swarm was all but
  invisible, and "BZZZZZT!" stood on the nest: it comes up left of it.
- Open: whoever walks right under the nest is hidden behind it for the pilot.

## The Frog King: you are the tongue, and the belly
Click: the tongue shoots at whoever is nearest to the ring (a pink pointer hangs over them; a flyer goes first), and what stands beside them sticks
to it, three at most. Nobody there: a mouthful of mud, PTUI. After ten he is full and the button says JUMP: the ring is as wide as his belly now, and
the click sends him there. Click again as he lands, when the white ring has closed in on him, and he bounces on, head over heels, to where the ring
is then; twice at most. So it is quick clicks, then one big aim, then two on the beat: no other way has the three.
- **Round 1:** in the jump he flew over the camera and all you saw was his back: he jumps lower with a pilot and the camera goes back and up with
  him. The ring he would bounce to and the ring that says when were both white: one is pink now. "SPLAT!" wiped away "BOING!".
- **Round 2:** he took up a good third of the picture and the ring was lost between the feet of the crowd: the camera is further off and further to
  the side, and the pointer says who it will be. He was full too seldom (13 bites, now 10).
- Open: whoever walks right at the wall is behind him.
