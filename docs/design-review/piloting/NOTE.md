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
Films as above (made outside of Roblox; a robot plays, with average hands in the first four and the Garden Gnomes, with perfect hands in the
others, so that the best moments are in the pictures). Shared by the ways that point at the ground: `Controllers.PilotAim`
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
| Monster Flinger | 1.50x | 1.90x | 2.12x |
| Junk Cannon | 1.49x | 1.88x | 2.15x |
| Hot Potato | 1.51x | 1.92x | 2.19x |
| Disco Ball | 1.49x | 1.98x | 2.13x |
| Garden Gnomes | 1.50x | 1.97x | 2.17x |
| Paint Popper | 1.50x | 1.95x | 2.00x |
| Human Cannonball | 1.50x | 1.91x | 2.18x |

**On a phone** nothing the pilot has to look at lies under a button: the menu tiles are top left, the round button bottom left, GET OFF bottom
right, the gauge and the roll bar in the middle below. Every way was checked against them in its phone picture; where they need another
place, `Camera.Small` in the turret's data moves the camera on small screens only.

## The Fisherman: drag and drop
Press with the ring on somebody, hold: it bites and hangs on your line, over wherever you swing the ring. The longer it is pulled up, the wider it
lands. Let go over the thick of them; it counts against the thickest place there was. Too long and it slips off; nobody at the ring: an old boot; a boss: he tugs while you hold on.
- **Round 1:** the crowd was a small patch in a wide meadow (the camera looks through a longer lens now: 58 instead of 70 degrees). The catch
  up there got lost against the others: you couldn't tell what it would fall on. A thread hangs from it straight down to its shadow. The
  same monster was hooked again and again, because it was the biggest: he sooner takes somebody else for 4 seconds.
- **Round 2:** "WHOPPER!" stood on the ones it had just landed on: it comes up on the free side, left of him.
- **Later:** the feet of a dense crowd hid the far half of the ring. What a pilot aims with is drawn over the feet now, here and in all the others.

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
- **Round 4 (phones):** the box stood under the menu tiles and POP, and the pilot was cut off at the edge. The camera is further off and looks past
  the box, and on a phone still further: box, handle and hands stand between the tiles, POP and the gauge. The handle is 1.6 times as big for it.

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

## Monster Flinger: throwing the hammer
Hold: the trunk grabs the big one you look at and round it goes, faster and faster, and with it an arrow over the ground: the way it would fly
just now. Let go as it points at the thick of them. Once round is good, twice round flies wide and far and is quick to miss; then the elephant
is dizzy and lets go by itself. Nobody that way: your monster goes round the world. (The Log Roller lets go of what lies there, the Fisherman puts
down what he holds; here you wait for the moment in a turn.)
- **Round 1:** the line was a flat white wedge you couldn't read a direction from. Looking down from the wall the hat and the trunk left the picture. A
  short throw hit nobody but the one that was thrown.
- **Round 2:** an arrow with a head; the camera goes up with the whirl; the throw is wider. On the phone the trunk is clear of the buttons.

## Junk Cannon: a vacuum cleaner that shoots
Its boots, pans and clocks lie about on the lane. Hold and sweep the draught over them: plop, plop, into the bag. Let go over the monsters and all
of it comes down at once: twelve is full. Too greedy, and it has to sneeze. An empty bag goes puff.
- **Round 1:** what it spilled flew right through the picture, the cannon took up a third of it, and two rings lay in each other: one for the
  draught and one for the shot.
- **Round 2:** it coughs the pieces up from its mouth, the camera is further off, and one ring grows with the bag, from orange to gold.

## Hot Potato: who gets it next?
Click, and it flies at whoever is nearest to your pointer. Then you say who gets it next, and next, and next, eight times: every throw makes the
bang bigger, and the ring that closes in on whoever has it is the time you have left. Too slow, and it goes off in their hands.
- **Round 1:** three potatoes at once (the turret's own went on beside yours), the monsters small, the rings and the line thin.
- **Round 2:** one potato; a nearer camera; a thicker ring and a line to whom it would go. The word stands on the grass and not on them.

## Disco Ball: you're the DJ
The ball flies where you point, and a ring runs out from under it with every beat: tap just as it meets the eight lamps. On the beat a lamp
lights up and everybody under the ball gets the flash. Eight, and the beat drops: they all dance (it is paid from their Grit like any other hold), and
for a bar every tap is right. Beside the beat the record screeches and two lamps go out. (The Tube Man swings left and right to a beat of your own;
this one has a beat you follow, a place to choose and a drop to build up to.)
- **Round 1:** the lit lamps were lost among the spots of the beams, and the beams were stronger than the lamps you play by.
- **Round 2:** lit lamps are gold and bigger, dark ones clearer, and the beams are softer while somebody pilots it.

## Garden Gnomes: statues
They only move when nobody looks. So: say where, hold the button, and two garden gloves go up in front of your eyes. Dust runs to the place, and a
cloud with hats and mallets sticking out of it sits on the monsters. Sooner or later one of them turns round ("!"): let go at once, and four gnomes stand
there looking at the sky, and the monsters wear flowerpots. Too late: caught with the mallet in the air. Eyes open for long: they throw flowerpots.
- **Round 1:** the fingers covered the very middle, the gloves looked like fence posts, and there was next to nothing to see of the cloud.
- **Round 2:** a gap between the hands, just over the crowd; blue gloves with yellow knuckles; puffs that tumble; the "!" has a shape of its own.
- **Round 3:** still a cage. The hands are tilted, the fingers shorter and round, with palms and cuffs. On phones the "!" stands lower.
- The gloves cover part of the picture for one to two and a half seconds. That is the game; the crowd stands in the gap.

## Paint Popper: match three
The monsters come with a dab of paint on their heads: red, blue or yellow. Point at one, hold the button and the chameleon turns from colour to
colour, let go and it spits the one it has (a tap: the same again). Three of a colour side by side pop, and the paint that flies about can make the
next three.
- **Round 1:** the crowd was small in the upper half, on a phone the pilot stood under GET OFF and the chameleon in front of the gauge.
- **Round 2:** a longer lens, the camera further to the side, on phones further off. The dabs keep their thickness when a coat comes on.
- Open: whoever walks right at the wall is behind the chameleon.

## Human Cannonball: you are the shot
The ring is where you come down. Click: BOOM. In the air you still steer (the camera comes along behind you), and every click is a somersault: the
more, the harder it counts and the higher the monsters jump when you land; one you don't finish ends in a BELLY FLOP. The ring turns red when
there is no time for another. The bungee on your belt has you back in the barrel, and off you go again: about 2.3 seconds a trip. (The frog king
is thrown too, but there you catch the beat of his bounces; here you decide how greedy you are.)
- **Round 1:** in the air you were over the edge of the picture: the one thing to look at. The rope was as thick as an arm and ran through the
  middle.
- **Round 2:** the camera flies along behind and over you and looks between you and the ring, so you see yourself turn over, the ring and the
  crowd at once. The rope is thinner. A landing makes them jump, and the gold rings stay inside of what it hits. When you are back the
  barrel gives a plop that the others see too.
- **Round 3:** a somersault that was over just as you landed was a TRIPLE! on your screen and a belly flop to the server, 50 thousandths of a second
  away. The server lets a click be a little late, and your own body lies as you saw it. Films with average hands and one with a somersault too
  many (BELLY FLOP!, in brown, the monsters go on as if nothing had happened).
- Open: right where you land you are hidden among the monsters for a third of a second. The rope shows where. While you keep going hardly anything can
  hurt you, only the turret itself; if that is too safe, `Pilot.Load` (the time in the barrel between two shots) is the number for it.

### How the player's own body stays safe
Written down before it was built; every line is a test in `tools/turrets/ride_tests.luau` ("the round trip") or `cockpit_tests.luau` ("your own flight").

**The way:** the ring is where you come down. Click: BOOM. In the air you still steer, and every click is a somersault: the more, the harder you
land, but one you don't finish ends on your belly. A bungee rope on your belt pulls you back into the barrel, so you stay on the turret.

The server holds the body (anchored) from the seat to the seat: barrel, air, ground, way back. Clients only draw it (`Util.RideMath`), and say
where the pointer is and when the button went down. The turret stays yours the whole time: nobody else can get on.

| What happens | What the player gets |
|---|---|
| Something was built at the spot, a tree, water, a cliff, the edge of the map | the server looks for the nearest safe spot when they are fired, whenever they steer, and once more as they land; steering never takes them to an unsafe one |
| Nowhere safe near the ring | no shot: the cannon coughs, they stay in it |
| A monster where they land | nobody can hurt them from the shot till they are back in the barrel; there they can be hurt as on any turret |
| Dead all the same (a reset) | the body is let go at once, off the turret, no way back |
| The turret goes while they are away (sold, destroyed, its wall falls, its room is built again) | no way back: in the air they come down on the safe spot and are free there; on the ground they are free where they stand; on the rope they are put down beside where it was |
| E or GET OFF | the same: from the air you land and are free. From the barrel you climb out beside it |
| The run ends (won, lost, back to the lobby) | down on the safe spot at once, free, off the turret |
| A menu, a cutscene | the button and the pointer rest; the flight ends by itself, back in the barrel, and there it waits |
| 3 seconds of nothing | the dummy flies again. It never fires a player who does nothing |
| Build or photo mode | gets you off, as from any turret |
| The player leaves the game, or a new character | everything about the flight is forgotten |
| The line is slow | your own screen shoots at once; the server's word moves it, softly. No word at all within 0.6 s: you are still in the barrel |
| Another script puts the body somewhere else | it stays there, free, off the turret |
