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
| Giant Yo-Yo | `yoyo-desktop.jpg` | `yoyo-phone.jpg` | `yoyo-others.jpg` |
| Chicken Coop | `coop-desktop.jpg` | `coop-phone.jpg` | `coop-others.jpg` |
| Giant Mousetrap | `trap-desktop.jpg` | `trap-phone.jpg` | `trap-others.jpg` |
| The Fisherman | `fisherman-desktop.jpg` | `fisherman-phone.jpg` | `fisherman-others.jpg` |
| Jack-in-the-Box | `jack-desktop.jpg` | `jack-phone.jpg` | `jack-others.jpg` |
| Hornet Hive | `hive-desktop.jpg` | `hive-phone.jpg` | `hive-others.jpg` |
| The Frog King | `frog-desktop.jpg` | `frog-phone.jpg` | `frog-others.jpg` |
| Giant Cat | `cat-desktop.jpg` | `cat-phone.jpg` | `cat-others.jpg` (night) |
| Baby Volcano | `volcano-desktop.jpg` | `volcano-phone.jpg` | `volcano-others.jpg` (night) |
| Hungry Chest | `chest-desktop.jpg`, `chest-ripe.jpg` | `chest-phone.jpg` (night) | `chest-others.jpg` (night) |
| Pinball Cannon | `pinball-desktop.jpg` (night) | `pinball-phone.jpg` | `pinball-others.jpg` |
| Party Cake | `cake-desktop.jpg` (night, 20 candles) | `cake-phone.jpg` | `cake-others.jpg` |
| Dice Thrower | `dice-desktop.jpg` | `dice-phone.jpg` (night) | `dice-others.jpg` |

Make them again: `MOBS=40 GAP=0.15 HEALTH=3 tools/turrets/pictures.sh pilot SnowballRoller 2.65 3.4 5 5.8 6.1 6.9` (Toaster 2.6 2.9 3.1 3.3
3.6 5.2, Tube Man 2 2.6 3 3.3 5 7, Rock Goat 2.3 2.8 3.2 4.6 5.2 5.8, Spring Glove 2.6 3 3.9 4.4 4.9 5.6, Mousetrap 2.3 2.7 3.5 3.9 4.4 4.9,
Log Roller 4 4.9 5.6 7.3 7.7 8.7, Popcorn Pot 3.5 4.6 5.2 6.4 7 8, Banana Monkey 2.7 4.3 4.9 5.8 7 8.2,
Giant Yo-Yo 2.25 2.8 3.9 5.2 6.4 6.8, Chicken Coop 2.35 2.95 3.8 4.35 5.5 7, Giant Cat 2.6 3.8 5 5.6 6.2 7, Baby Volcano 3 3.6 4.3 4.7 5.2 5.8,
Hungry Chest with HOW=Perfect 3 5 5.3 5.4 5.6 6.35). By night: `NIGHT=1`.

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
- Round 3: on a phone he slid out of the picture 6% of the time, when the next banana lay far from him. -> The lens opens as he nears the edge (1.4% over a minute).

**Giant Yo-Yo**
- Round 1: the camera turned with the ring, so swinging it round and round made you dizzy. -> The picture stands still and only the ring moves (`PilotAim.Glide`).
- Round 2: whoever sat down while it was out by itself waited a second for their first throw. -> The press pulls it in and throws it at once.
- Its trail is longer and turns gold when it is fast, the string blinks red before it runs down: both are seen by everybody.

**Chicken Coop**
- Round 1: a flat yellow ribbon with small hens on it. -> A heap of corn at every point, and an egg where a heap was. Drawn as a chain of grains in between it looked like
  a chain, so that went again.
- Round 2: hens and eggs were too small to count from up there, and the coop stood in front of its own line. -> 1.35x as big while somebody draws, camera further to the
  side.

**Phones: nothing you have to watch under the tiles or the round buttons**
- Measured, not only looked at: `cockpit_tests.luau` plays every way with a thumb and asks in every frame whether a ring it draws or the thing you play with lies under
  the four menu tiles, the way's round button or GET OFF, or off the screen (at most 5% of the time). All 15 that have a way pass it.

**What they do against the same turret with nobody on it** (`bench.luau <Id> -pAll`, 70 s of the same three hordes, on walls 0 / 8 / 24 studs high)

| | Crowd | Nothing (idle) | Average hands | Perfect hands |
|---|---|---|---|---|
| Snowball Roller | 1.2 | 1.58 / 1.46 / 1.43 | 2.09 / 1.98 / 2.02 | 2.24 / 2.05 / 2.08 |
| Giant Toaster | 1 | 1.51 / 1.54 / 1.51 | 1.85 / 1.87 / 1.86 | 2.20 / 2.20 / 2.21 |
| Tube Man | 1.07 | 1.50 / 1.44 / 1.45 | 1.95 / 1.92 / 1.90 | 2.26 / 2.23 / 2.19 |
| Rock Goat | 1.18 | 1.50 / 1.54 / 1.53 | 1.91 / 2.01 / 2.00 | 2.05 / 2.17 / 2.08 |
| Spring Glove | 1.18 | 1.53 / 1.50 / 1.53 | 1.84 / 2.08 / 2.10 | 1.95 / 2.19 / 2.18 |
| Giant Mousetrap | 1.02 | 1.48 / 1.43 / 1.42 | 2.04 / 2.06 / 2.03 | 2.17 / 2.08 / 2.08 |
| Log Roller | 1.19 | 1.48 / 1.51 / 1.42 | 1.99 / 2.04 / 2.01 | 2.11 / 2.28 / 2.11 |
| Popcorn Pot | 1.08 | 1.59 / 1.55 / 1.55 | 2.09 / 2.04 / 2.07 | 2.25 / 2.15 / 2.16 |
| Banana Monkey | 0.97 | 1.51 / 1.54 / 1.55 | 2.07 / 2.03 / 2.12 | 2.20 / 2.22 / 2.18 |
| Giant Yo-Yo | 1.13 | 1.44 / 1.51 / 1.44 | 2.04 / 2.10 / 2.06 | 2.12 / 2.18 / 2.15 |
| Chicken Coop | 1.13 | 1.48 / 1.51 / 1.52 | 2.10 / 2.03 / 2.01 | 2.15 / 2.10 / 2.09 |

Up to about 0.1 of each is luck: the same turret measured twice can differ by that much.

## Still open
- The word ("AVALANCHE!") lies over the crowd for 0.8 s on phones. Left so: it is what you just did.
- The gauge says 1.5x for a blink after a first golden toast, until the server's answer is there (about 0.1 s).

# The Rares
Films as above (made outside of Roblox; a robot plays, with average hands in the first four and the Garden Gnomes, with perfect hands in the
others, so that the best moments are in the pictures). Shared by the ways that point at the ground: `Controllers.PilotAim`
(the camera over the shoulder, the spot in the middle of the picture) and `Util.PilotMoves` (something that goes after your pointer, the same on
the server and here).

What they do against the same turret with nobody on it, as in the table above (`bench.luau <Id> -pAll`, walls 0 / 8 / 24 studs high; the hive over six
hordes instead of two, see there):

| | Crowd | Nothing (idle) | Average hands | Perfect hands |
|---|---|---|---|---|
| The Fisherman | 1.03 | 1.52 / 1.61 / 1.54 | 1.99 / 2.06 / 2.02 | 2.00 / 2.12 / 2.09 |
| Jack-in-the-Box | 0.95 | 1.60 / 1.48 / 1.48 | 2.02 / 1.88 / 1.88 | 2.28 / 2.12 / 2.09 |
| Hornet Hive | 1 | 1.42 / 1.43 / 1.51 | 1.80 / 1.78 / 1.86 | 2.23 / 2.15 / 2.24 |
| The Frog King | 1.2 | 1.54 / 1.53 / 1.55 | 1.89 / 1.91 / 1.96 | 2.24 / 2.18 / 2.21 |
| Monster Flinger | 1.16 | 1.54 / 1.52 / 1.53 | 1.92 / 1.97 / 1.89 | 2.20 / 2.16 / 2.21 |
| Junk Cannon | 1.19 | 1.50 / 1.50 / 1.49 | 1.91 / 1.92 / 1.87 | 2.22 / 2.13 / 2.13 |
| Hot Potato | 1.17 | 1.52 / 1.50 / 1.50 | 1.97 / 2.00 / 1.97 | 2.22 / 2.17 / 2.17 |
| Disco Ball | 1.25 | 1.49 / 1.49 / 1.50 | 2.01 / 1.95 / 1.99 | 2.13 / 2.12 / 2.13 |
| Garden Gnomes | 1.13 | 1.50 / 1.51 / 1.51 | 1.99 / 1.97 / 1.94 | 2.22 / 2.16 / 2.17 |
| Paint Popper | 1.21 | 1.48 / 1.49 / 1.51 | 1.91 / 1.97 / 1.94 | 2.02 / 2.00 / 1.97 |
| Human Cannonball | 1.21 | 1.50 / 1.51 / 1.51 | 1.93 / 1.95 / 1.87 | 2.20 / 2.15 / 2.15 |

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
without one. Every 150 stings and every 2 kills bring a hornet more and the swarm gets wider (by itself every kill does; hands off, with you on it, every 10). Unlike the laser dot of the cat (which sends her somewhere) and the whistle of
the coop, there is nothing to wait for: it is as good as your sweep.
- **Round 1:** the camera over the shoulder swam about with every sweep, and the nest stood in front of the lane. The picture stands still now
  and only comes along when the swarm wanders off (`PilotAim.Glide`), with the nest at the bottom right. The hornets were specks: 1.6 times as big.
- **Round 2:** you couldn't tell who had been stung already, which is the whole game: the bumps. The streak behind the swarm was all but
  invisible, and "BZZZZZT!" stood on the nest: it comes up left of it.
- **What it pays** jumped about between the heights (idle 1.34x to 1.67x). It isn't the height, it is luck: in the bench's horde, which is far too big for
  one turret, the hive with nobody on it kills 2 to 4 in a minute, and every one of them is a hornet more. Over six hordes instead of two it is even.
  Against a horde it can clear it is full after 8 kills with or without you: idle 1.6x, perfect 2.0x.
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
- With `GameConfig.Combos` on: in the hands of one that somebody else set on fire it goes off at once, as big as it gets ("EXTRA CRISPY!"), as
  it does without a pilot. Tested, not filmed.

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
- **Round 4:** the phone check found you off the screen for a tenth of the time: a click a moment before the barrel was ready was nothing on your screen, but the
  server, a little ahead, fired you, and the camera stayed behind. Such a click is kept now (`Pilot.Early`, 0.3 s), and a flight the server
  began first is yours like any other. Now never off the screen, never under a button.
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

# The Epics: cat, volcano, chest, pinball, cake, dice
Films as above. The rules both sides share (the cat's run and pounce, the pats, the trail of coins) are in `Util.PilotTricks`.

| `bench.luau <Id> -pAll`, walls 0 / 8 / 24 | Crowd | Nothing (idle) | Average hands | Perfect hands |
|---|---|---|---|---|
| Giant Cat | 1.15 | 1.50 / 1.48 / 1.49 | 1.87 / 1.94 / 1.92 | 2.15 / 2.10 / 2.16 |
| Baby Volcano | 1.24 | 1.53 / 1.51 / 1.51 | 1.98 / 1.95 / 1.94 | 2.20 / 2.07 / 2.09 |
| Hungry Chest | 1.25 | 1.52 / 1.47 / 1.49 | 2.06 / 1.96 / 1.97 | 2.18 / 2.13 / 2.14 |
| Pinball Cannon | 1.18 | 1.57 / 1.51 / 1.46 | 1.86 / 2.07 / 2.04 | 2.04 / 2.22 / 2.20 |
| Party Cake | 1.18 | 1.51 / 1.51 / 1.51 | 2.11 / 2.09 / 2.09 | 2.23 / 2.17 / 2.16 |
| Dice Thrower | 1.15 | 1.47 / 1.47 / 1.49 | 1.88 / 1.93 / 1.92 | 2.21 / 2.16 / 2.14 |

(The Pinball Cannon: the mean of four runs. One ball that lands well or badly makes a run 0.1 better or worse, so a single run often has one value just
outside the bench's limits.)

## Giant Cat: you hold the laser pointer
A thin red line and a dot: she runs after it, as big as a house. Keep it moving and she gets worked up (she can't catch it, the crouch gets
deeper, the tail goes); hold it still on the thick of them and she pounces and lies on them. No button at all. The more you teased her, the wider she
lands. She never goes where you point at once, so it is about leading her on, not about aiming.
- **Round 1:** the laser was a thick yellow beam; at the start she sat in front of the camera and filled the picture; the wiggle before the
  pounce was too short to see; the cushion swung her pilot about when it turned. -> A thin red line, the camera high over the cushion, a longer
  crouch and a longer lie down, the cushion only looks at the dot.
- **Round 2:** she ran into your own wall and landed in it. -> She keeps 4.6 studs off walls and comes down along them. The dot moves in jumps over
  the network and she was never fully worked up: it counts bit by bit now. The low camera hid the foot of the wall: higher, and the building
  is see-through.
- **Round 3:** good on desktop, phone and by night.
- Open: she sits in the picture for a blink when you get on. The dot can be under her; its ring stays in sight.

## Baby Volcano: pat its back till it burps
Every press is a pat with a big white glove. It swells, five cracks begin to glow from the pot up to the brim, it squeezes its mouth shut; the ring
gets wider and turns gold. Stop, or fill it to the brim, and up it comes: HIC!, BURP! or BUUUURP!, over the ring you moved meanwhile. A full one takes about
2 seconds of quick pats. The gauge is the baby itself, there is no bar.
- **Round 1:** the cracks were too thin to see, its face looked at the camera and so its back and the glove were hidden, and the crowd was
  behind it. -> Turned to the side, camera further left and higher.
- **Round 2:** now its face was gone, and the cracks looked like collars. -> A little back again, thinner bands fitted to its steps, the
  lava glows in its throat.
- **Round 3:** a full burp took 3.4 seconds of clicking, which is work. -> Fewer, bigger pats. A longer lens, so the crowd fills more of the picture.
- Open: a ring right at the foot of the wall can lie behind the baby.

## Hungry Chest: you sit in its mouth
Its mouth comes up at the foot of the wall, wide open, and you look out between the teeth, tongue out over the lane. Three gold coins lie on the rim: a
press throws one to the ring. Whoever is near a coin runs to it, then to the next one nearer to you, and at last in over the tongue. For every
monster and a half in it another tooth shines gold. The coins are out: now the button says BITE (or sooner, with the ring pulled back to the teeth).
CHOMP, it chews, those who live fly out again, the coins hop back on the rim. Nobody in it: "OW, MY TONGUE!". It lies where you point: look
past it for a moment and it dives and comes up there. Unlike the mousetrap nothing is held and nothing springs: you build a way in, then judge the moment.
- **Round 1:** the whole chewing was a dark screen, and turning round you looked into the lid. -> The upper teeth only blink down over your
  eyes, then you see the lid from outside; you can't turn further than 30 degrees past it.
- **Round 2:** from there the lid was a plain brown wall over two thirds of the picture. -> The camera goes up and back while it chews, and the lid
  has straps, rivets, grooves and a red gem. You see the whole thing hop and those who wait in front of it.
- **Round 3:** measured on a phone the ring was off the screen 40% of the time, a crowd from the side left you staring at grass, and the last coin near
  the teeth was taken for a bite. -> The ring stays in the picture, the mouth follows where you point, and an early bite needs
  somebody in it.
- **Round 4** (the bite, picture by picture): the lid swung right through your eyes, a few frames of plain gold. -> It is gone for that moment and only the teeth
  before your eyes come down. A line that showed how far the jaws go lay behind the teeth where nobody saw it: out. Instead the upper teeth
  hang lower the more are in, and tremble with a mouthful.
- **Round 5:** a perfect bite was worth hardly more than an average one, so there was nothing to wait for. -> Its appetite: from the first lick on its mouth
  waters, and after two seconds lid, tongue and gums tremble: NOW. A bite at once is worth a seventh of that. Wait longer and the first ones find
  there is nothing to eat and climb out over the teeth again, and stay away for two seconds. A mouthful is half of everybody near, 24 at most.
  (`chest-ripe.jpg`: 1 and 2 waiting, 3 the bite, 4 the lid.)
- Open: whether looking out of a mouth feels good for longer than a minute can only be judged by playing it.

## Pinball Cannon: the lane is the table
Rails, rubbers and two big flippers come up at the foot of the wall, you look down on them as you do at a real table. The ball bounces from head to head, comes down
and rolls along a flipper to its tip, and a line shows where it goes if you flip now: gold when most of them are on it. Left hand, right hand. Five
flips in a row (five lamps) and there are three balls. Past both: TILT!, OOPS!, PLOP!, and the plunger brings the next.
- **Two keys, not one:** the only way with a button for each hand, and nothing to aim, so it is still one thing for each thumb. On phones the left and the right
  half of the screen, with a round button each.
- **Round 1:** the table was so long that monsters and flippers were small. -> A quarter shorter, wider, longer flippers, the camera closer. From a wall of
  11 studs on it moves out in front of the wall, or you would look at the wall's top.
- **Round 2:** the line hung in the air at the ball's height, thick and over the crowd. -> Down on the lane, thin while it is white, and those it meets have
  rings. The flippers lie above the gauge.
- **Played by the robot:** a flip just after the ball rolled off the tip was lost. -> 0.09 s of grace. Nothing to do between two balls. -> The next one comes
  almost at once. Two balls on one flipper counted as two flips, the worse one last. -> The better one counts.
- **Measured** (with nobody on it too): a ball that got behind a wall bounced there for nothing. -> Home it goes and out again.
  With somebody on it who does nothing it did 1.44x instead of 1.5x: faster runs met fewer monsters each. -> A run is a second of bounces, however fast it is.
- Open: with three balls you watch one and lose two. That is multiball; it may be too much for a phone.

## Party Cake: hand out the hats
You carry a tall wobbling stack of paper hats over the lane. Hold, and whoever you sweep over gets one, each with the next note of the birthday tune.
Let go: every hat gets its candle and the tune comes back as rockets. The stack is the count, there is no number. All given away: MAKE A WISH! After a few
seconds the candles go by themselves.
- **Round 1:** the crowd was small and the cake far off. -> A longer lens, closer, further to the side.
- **Round 2:** the stack hung so low that it was lost in the crowd, and it shrank without anybody seeing it. -> It hangs over their heads, its hats are a third bigger
  and lie further apart, and with many candles they sit closer, so it is never taller than 9 studs.
- **Measured:** handing out most of the hats was as good as all of them. -> It counts more now to get rid of the last ones.
- **Round 3** (20 candles at night, phone, from outside): good.
- Open: right under the wall the cake hides the last ones on phones.

## Dice Thrower: a big hand tips it
Hold: it shakes. Let go: a die as big as a hut lands where you point, hits whoever it lands on and rolls over once. A big white
glove stands beside it, on the side you point from: a tap pushes, the die goes over and the side the hand was on is on top. A card over the die shows
which number that is. A ring runs in like a fuse. Three pushes at most; a six goes up at once. Then as many bangs as it has dots. Two opposite
sides always make seven, so whoever thinks of that knows where the six is when it is hidden: that is the whole skill.
- **No gambling:** nothing is staked, nothing can be won or lost, no odds and no Coins are shown. You turn a cube until you like it.
- DIRECTION.md had one nudge just as it lands. That would be a matter of a tenth of a second and otherwise luck, and luck with a die is what feels like
  betting. Reading the die and turning it is play.
- **Round 1:** a dark die whose dots you couldn't read, and a hand as thin as a stick. -> The pilot's own die is painted lighter, a chunky glove.
- **Round 2:** the key line said HOLD CLICK for a single tap, and the camera left before the bangs. -> CLICK PUSH (`k:Label(text, tap)`), and it stays for them.
- **Round 3:** the die flew out of the picture, and near the wall a push did nothing. -> A lower arc. Where the wall is in the way there is no card.
- **Round 4** (night, phone): still too dark, and the card was cut off at the top. -> Lighter again, the camera looks over the die, the card is lower.
- **From the phone check:** the ring was off the screen for a sixth of the time when somebody pointed far away while the die lay there. -> The camera comes back then.
- Films from the picture tool can show an orange dot on a new die: it keeps the paint of a part it used before. Not in the game's code.
- Open: a die against your own wall can't be pushed from the lane's side towards the wall.

# The big ones: organ, tornado, dragon
Films as above. Before they were built, each was compared with the ways that are done, so that no two feel the same:

| | Too close to | So it became |
|---|---|---|
| Haunted Organ, "play its keys" | Disco Ball (tap on the beat), Jack-in-the-Box (your hand is the tune) | No button, no beat, nothing to turn: the lane is the keyboard, where your hand is is the note |
| Tornado Jar, "swing the storm about" | Hornet Hive (the swarm is your cursor), Snowball (steer it, burst it) | It is heavy: it swings out past your hand, no button. And it is a slalom: what it wants lies on the far side of the crowd, so the way there goes through them |
| Dragon Egg, "sit on it, then ride it" | Ghost Train (drive it in loops, hold = steam), Snowball | The egg is a balance game, which nobody else has. The dragon is seen from behind and never stands still: hold = down low and fire, for one breath |

| `bench.luau <Id> -pAll`, walls 0 / 8 / 24 | Crowd | Nothing (idle) | Average hands | Perfect hands |
|---|---|---|---|---|
| Haunted Organ | 0.97 | 1.42 / 1.43 / 1.43 | 2.06 / 2.00 / 2.06 | 2.18 / 2.14 / 2.12 |
| Tornado Jar | 1.2 | 1.52 / 1.50 / 1.51 | 1.91 / 1.99 / 2.03 | 2.06 / 2.12 / 2.06 |
| Dragon Egg, the egg | 1.2 | 1.50 / 1.47 / 1.52 | 1.96 / 1.81 / 1.89 | 2.13 / 2.06 / 2.16 |
| Dragon Egg, 15 waves old (`-g15`) | 1.2 | 1.51 / 1.50 / 1.52 | 2.01 / 1.90 / 1.94 | 2.13 / 2.05 / 2.04 |
| Dragon Egg, 50 waves old (`-g50`) | 1.2 | 1.53 / 1.51 / 1.51 | 1.83 / 1.96 / 1.97 | 2.00 / 2.10 / 2.08 |

## Haunted Organ: the lane is its keyboard
Seven keys of ivory, each as wide as the lane, come up out of the grass one behind the other, and the organ's gloves, as big as a cart, run over them where
your hand goes: far away the low notes, big slow ghosts; at the gate the high ones, small and quick; left and right turns the whole keyboard. Every key you
come over plays at once, a quick sweep plays them all. A key that rested and has a crowd on it is a good note and lights a pipe. All seven lit: gold
waves run over the keys, sweep over the whole keyboard in one go, GLISSANDO!, and the chorus rides down the stave. Nobody on a key: a sour note, and its
ghost looks round, embarrassed.
- **Round 1:** the gloves were pale lumps, the front edges of the keys grey on white, and the camera so far off that the crowd was small. -> Gloves with
  fingers and gold cuffs that press the keys down, in the blue of the organ's own; each key's edge and top take the colour of its pipe once it is lit; a longer lens.
- **Round 2:** on a phone the far keys lay behind the wave card, and the organ and all of the lane stood in the left half of the picture. -> It looks past
  the organ on its other side: the lane runs through the middle, the organ's back stands behind the gauge, where nothing is to be seen.
- Who sweeps about without looking plays well over half of it, too: a good note counts by the square of how many stand on the key (the most there are on any
  rested key are a full one), and sour ones cost more than they did.

## Tornado Jar: a slalom with a heavy storm
You swing the storm by a long rope: it comes after your hand, past it and back. A campfire, a heap of snow, a stack of logs or a cow pops up, always on
the other side of the crowd from where the storm is; what it picks up whirls along in it, for everybody to see. With three of them in it it glows gold:
INTO THEM!, and in the thick of them everything flies out again, WHOOOSH!. The cow lands on her feet.
- What it picks up is for show and for that one saved-up hit. It burns, soaks and slows nobody, so monsters are held no longer than without a pilot
  (0.8 to 1.0% of the time, 0.9% by itself), and combos stay what they are. The gust comes no oftener than by itself and pays from Grit.
- It goes over walls, and up over the building its jar stands on, like the storm nobody steers.
- **Round 1:** a solid grey cone hid the crowd it stood in, the camera stood behind it, the things lay behind it, the ring was pale yellow on grass. ->
  For its pilot the rings are see-through and a little smaller (others see it solid), the camera stands high beside the jar and stays with the crowd,
  the things come left and right in turn.
- **Round 2:** arrow and ring still too pale, words too long to read in passing. -> Orange, thicker; "INTO THEM!"; the picture doesn't turn round any more when
  the crowd stands at the foot of the wall.
- **Round 3 (phone):** wall and jar hid the monsters at the foot, the words lay under a menu tile. -> The camera swings farther to the side once they are at the
  wall, the words stand top right.
- The first numbers told average hands from perfect ones hardly at all: there counts now how quickly you fetch a thing, too.

## Dragon Egg: sit on it, then ride it
As long as it is an egg you sit on top of it, and somebody in there kicks. It tips, you lean against it. Kept in the middle it glows from red to orange, and the
spit is TOASTY!; too far over: WHOOPS!, a somersault, and up you get again. 18 warm seconds in a wave and that wave counts twice: it hatches sooner, under you.
From then on you ride it, however small it is: your hand turns it, it never stands still, and as long as you hold it goes down low and burns a strip along its
way, until it is out of breath (HIC!). BARBECUE! x21.
- **Your body rides along**, on your screen and on everybody else's: the show says where you sit (`s.Rider`), `ManningController` puts you there. To the server you
  stand beside the turret as ever, so getting off, safety and gold stay as they are.
- **Round 1:** the egg stood in the middle of the picture in front of the crowd, nobody sat on it; the dragon was seen steeply from above with its fire
  under its own tail. -> Camera higher and off to the side for the egg; you sit on it; the whole egg takes the colour of how warm it is.
- **Round 2:** the ring of its fire lay on the dragon's neck, and once past the crowd you flew over empty grass and didn't know where they were. -> The fire
  comes down farther ahead, nearer when it dives, the camera looks farther on, and two chevrons beside its head say where they are.
- **Round 3:** a robot hand that turned a little too far at the edge of the reach pulled it outwards for ever, while the dragon wanted home the other way
  round. -> It comes home the way you are turning already, and your hand is never more than about a quarter turn ahead of it. The chevrons pointed inwards. On a phone the
  dragon hid behind the gauge: there the picture sits higher. The egg's sparks were flat orange patches close by: now red-hot lumps with a glowing heart.
- Films: `dragon-egg-*` (average hands), `dragon-ride-*` (16 waves old, good hands).

Sounds that need a listen (all of them from `Data.Audio`, some at another speed): `OrganNote` and `OrganReed` (keys), `JarCow`, `JarTake`, `JarGust`, `RevealPop`
(storm), `DragonCrack` fast (a kick) and slow (a fall), `DragonSpit` fast (your button on the egg), `DragonFire` for a whole breath.
