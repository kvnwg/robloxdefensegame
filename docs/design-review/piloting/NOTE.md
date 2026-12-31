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
| Wanted Poster | `wanted-desktop.jpg` | `wanted-phone.jpg` | `wanted-others.jpg` |
| Genie Lamp | `genie-desktop.jpg` | `genie-phone.jpg` | `genie-others.jpg` |
| Giant Bathtub | `bathtub-desktop.jpg` | `bathtub-phone.jpg` | `bathtub-others.jpg` |
| Shrink Lamp | `lamp-desktop.jpg` | `lamp-phone.jpg` | `lamp-others.jpg` |
| Ghost Train | `train-desktop.jpg` | `train-phone.jpg` | `train-others.jpg` |
| Grave Digger | `grave-desktop.jpg` | `grave-phone.jpg` | `grave-others.jpg` |
| Castle Giant | `giant-desktop.jpg` | `giant-phone.jpg` | `giant-others.jpg` |
| Giant Cat | `cat-desktop.jpg` | `cat-phone.jpg` | `cat-others.jpg` (night) |
| Baby Volcano | `volcano-desktop.jpg` | `volcano-phone.jpg` | `volcano-others.jpg` (night) |
| Hungry Chest | `chest-desktop.jpg` | `chest-phone.jpg` | `chest-others.jpg` (night) |

Make them again: `MOBS=40 GAP=0.15 HEALTH=3 tools/turrets/pictures.sh pilot SnowballRoller 2.65 3.4 5 5.8 6.1 6.9` (Toaster 2.6 2.9 3.1 3.3
3.6 5.2, Tube Man 2 2.6 3 3.3 5 7, Rock Goat 2.3 2.8 3.2 4.6 5.2 5.8, Spring Glove 2.6 3 3.9 4.4 4.9 5.6, Mousetrap 2.3 2.7 3.5 3.9 4.4 4.9,
Log Roller 4 4.9 5.6 7.3 7.7 8.7, Popcorn Pot 3.5 4.6 5.2 6.4 7 8, Banana Monkey 2.7 4.3 4.9 5.8 7 8.2,
Giant Yo-Yo 2.25 2.8 3.9 5.2 6.4 6.8, Chicken Coop 2.35 2.95 3.8 4.35 5.5 7, Wanted Poster 2.6 3.6 4.4 5.1 5.4 6.2,
Genie Lamp 2.8 3.4 4.4 6.2 6.6 7.6, Giant Bathtub 2.4 2.8 3.2 3.7 4.4 5.1, Shrink Lamp 3.6 4.4 5.2 5.9 6.8 7.6, Ghost Train 2.8 4.4 5.6 7.4 8.4 9.4,
Grave Digger 2.3 4.2 5.4 7 8.2 9.6 with `CAM="36,18,-46" LOOK="0,4,-20,50"` for the others, Castle Giant 2.6 3.1 4 4.6 5.4 6.2 with
`CAM="40,20,-52" LOOK="0,5,-26,50"` (phone: 2.6 4 5.4 6.7 7.3 8),
Giant Cat 2.6 3.8 5 5.6 6.2 7, Baby Volcano 3 3.6 4.3 4.7 5.2 5.8,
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

**Round 5: what you play is free, and the crowd fills the picture** (after a look by somebody else; all ways at once)
- The gauge and the key line lay across what you play with (the mouse, the pot), and the crowd was small under a lot of empty grass. The usual views are
  tilted and zoomed now so that the turret's foot stands just over the gauge and the crowd round the place you look at reaches up to the top
  (`PilotKit` `_fill`, `Data.Piloting.Camera.Fill`; a way says where it looks in `k.Far`). Words come up left of the turret unless a way says otherwise.
- The phone check of `cockpit_tests.luau` counts the gauge too: what you play with mustn't lie under it.
- That check had a hole until the Genie Lamp: it played with a thumb, but on a screen of desktop size, and only its sums were a phone's. It has a phone's
  screen now (`Cockpit.Screen`), and checks that the gauge is where it thinks it is. All ways pass on it; only the Wanted Poster's bandit was off the
  picture 5% of the time (its lens is 3 degrees wider now). The phone films always had the right size.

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

# The Epics: cat, volcano, chest
Films as above. The rules both sides share (the cat's run and pounce, the pats, the trail of coins) are in `Util.PilotTricks`.

| `bench.luau <Id> -pAll`, walls 0 / 8 / 24 | Crowd | Nothing (idle) | Average hands | Perfect hands |
|---|---|---|---|---|
| Giant Cat | 1.15 | 1.50 / 1.48 / 1.49 | 1.87 / 1.94 / 1.92 | 2.15 / 2.10 / 2.16 |
| Baby Volcano | 1.24 | 1.53 / 1.51 / 1.51 | 1.98 / 1.95 / 1.94 | 2.20 / 2.07 / 2.09 |
| Hungry Chest | 1.2 | 1.53 / 1.48 / 1.48 | 2.10 / 2.02 / 2.03 | 2.15 / 2.04 / 2.04 |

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
- Open: whether looking out of a mouth feels good for longer than a minute can only be judged by playing it.

# The Mythics and Divines
Being on one of these should feel like an event. Films as above.

| | Crowd | Nothing (idle) | Average hands | Perfect hands |
|---|---|---|---|---|
| Wanted Poster | 1 | 1.48 / 1.48 / 1.48 | 1.76 / 1.94 / 2.01 | 2.22 / 2.26 / 2.24 |
| Genie Lamp | 1.23 | 1.49 / 1.48 / 1.48 | 2.09 / 2.05 / 2.03 | 2.21 / 2.15 / 2.13 |
| Giant Bathtub | 0.96 | 1.60 / 1.55 / 1.56 | 1.94 / 2.00 / 2.08 | 2.17 / 2.14 / 2.16 |
| Shrink Lamp | 1.22 | 1.50 / 1.50 / 1.50 | 2.04 / 2.07 / 2.07 | 2.16 / 2.15 / 2.14 |
| Ghost Train | 1 | 1.49 / 1.52 / 1.50 | 2.04 / 2.04 / 2.07 | 2.11 / 2.11 / 2.17 |

## Wanted Poster: find the bandit
Again and again somebody in the crowd puts on a black hat and a red mask. Find it and shoot first: both guns go off, ten bullets, with everything your
other shots have put aside. Every click is a shot, so you never wait. The longer you look, the more it gives itself away (its hat jumps, then it
reaches for its gun). After 4 seconds it shoots the sheriff's hat off.
- **Round 1:** seen from behind the poster: a brown cross of beams in the middle and a crowd too small to look for anybody in it. -> The camera stands where the
  poster is, over the sheriff's shoulder; its pilot doesn't see the poster (it is a group of its own now), everybody else does.
- **Round 2:** his hat took up a third of the picture, smoke from the guns another; a bandit right under the wall couldn't be aimed at. -> Further back, no smoke
  for the pilot, and you can look down further.
- **Round 3:** the sign over the one with the bounty (the wave's WANTED, ten times the Coins) looked like the thing to find. -> Half as big for the pilot, without
  its red ground. "TOO SLOW!" lay on his bald head: words come up right of him.
- Open: in a dense crowd a big one can stand in front of the bandit. Its hat shows sooner or later, that is the game.

## Genie Lamp: rub it, then choose
Rub the lamp to and fro; five strokes and the genie is out, bigger than ever, with three wishes in front of him: one big round (the fist), five small ones
(anvils), three close to the castle (golden genies). Which one is best depends on how the crowd stands, and you see it on the ground before you wish.
Always the same three, always in the same places; nothing is drawn by chance.
- **Round 1:** the genie stood in front of the crowd and his wishes hung above the picture. -> The camera is further to his side, he is a little smaller, the wishes
  hang lower and to his right.
- **Round 2:** the fist had its long wrist of smoke, which ran up out of the picture and hid the wave card. -> Without the wrist while it is on offer.
- **Round 3:** it was hard to tell which wish you point at, and what it would do. -> Light falls from it onto its rings, and the button says its name (FIST, ANVILS, GENIES).
- Open: only Studio shows how rubbing with a thumb feels (five strokes of about 20 pixels).

## Giant Bathtub: ride the duck
Tip the tub over whenever the duck is back in it, and you are the duck on top of the wave: slide along the crest to where they stand thickest and hop onto
their heads, up to four times a wave. Where the water stops the duck jumps by itself, in a somersault, into the thickest of them.
- **Round 1:** who got on while the tub's own wave was rolling had nothing to do for seconds. -> They are on the duck at once, whoever tipped it.
- **Round 2:** the camera sat right behind the duck, its back hid the crowd. -> 18 studs behind it and 20 up; it follows softly, so a hop is a hop and not a jolt.
- **Round 3:** in the bench a third of a wave's strength was lost when the last jump found nobody at the end of the lane. -> The duck looks round then and jumps
  back over the wave onto somebody. (Its bank is 14 seconds instead of 10, and its own wave reckons with the faster rate a pilot brings.)
- Open: the ride turns the camera away from the turret and back every few seconds. Outside of Roblox it looks calm; only Studio shows whether it feels so.

## Shrink Lamp: a ring of light round them
Press in the middle of them, pull the ring open until they are all in it and as little empty floor as possible, let go: ZAP, a handful of tiny squeaking
monsters. (Proposed was "wide for many, narrow for a big one", by holding; that would have felt like the Popcorn Pot's heat. Pulling a ring is its own thing.)
- **Round 1:** nobody could tell a good ring from a bad one before letting go. -> It counts live who is in it and turns to gold while it fits.
- **Round 2:** the picture turned with the hand while the ring was pulled, so its middle slid away. -> The picture stands still while you pull.
- **In the bench** the average hand was nearly as good as the perfect one, and the gauge promised a fifth more than was paid. -> A looser ring is worth less,
  and what it is paid for hitting many went from 1 to 1.22.

## Ghost Train: Snake
It never stops while you play. Your hand is a rein (the white ring ahead of it), the train turns after it, and when its track closes on itself everybody
inside is haunted at once. Hits go through the train too, but most of its damage is in the loops. (Proposed: "the track goes where you steer, hold to go
faster"; the loops are new, without them it would have been the Snowball on rails.)
- **Round 1:** the train as big as the one that comes by itself filled its own loops, nobody could be seen in them. -> 0.72 as big, wagons closer together,
  the camera higher and steeper.
- **Round 2:** nothing said that your own track is what you are after. -> The key line says DRIVE ROUND THEM, and the piece of track you could close it with
  lights up in gold as you come near it.
- **Its test found** a train that ran on past the end of its reach when the hand pointed straight out (it changed its mind every frame which way to turn).
  It goes round along the edge now, never past it.
- **Its bench found** that one average run in fifteen never got a buff: when the thickest spot lay further out than any loop can go, no loop counted as a
  good one. Loops are now held against the best spot a loop can reach (60 runs in a row fine, the lowest 1.90x).
- The train is where the pilot's own client has it, so it steers without delay. The server follows it no faster than a train can go, and decides who is
  run over and who is inside; a client that lies about the place gains nothing.
- Open: whether the mouse feels like a rein or like ice (`Act.Pilot.Rein`, `Tight`, `Glide`), only Studio shows.

## Grave Digger: on foot
He jumps down from his graveyard and you walk him about among them, twice as tall as they are. One press and the shovel goes once all the way round. Hit five
at once and one of them goes under; a second later something knocks under the stone and green light comes out. Dig there and it climbs out and fights for you,
eight of them at most. So you go to and fro between the thickest crowd and your graves.
- **Round 1:** near the castle its wall and his own graveyard filled the picture, the gravestones were as tall as he is, and the white streak of the shovel stayed
  lying round him like a rope. -> Close to the castle the camera goes up and looks down over the wall; graves 0.85 as big; the streak is gone when the blow is.
- **Round 2:** on a phone his hat was under the wave card, the words lay on his face, and the shaft of light over a riser covered half the picture from above. -> The camera
  is higher, the words come up beside him, and his pilot sees a short shaft (everybody else the tall one).
- **Its test found** that somebody who clicks 8 times a second lost some of the releases: the server took 14 messages of the button a second. It takes 24 now
  (`Data.Piloting` Send.Buttons), and a flood of 20,000 still gains nothing.
- **In the bench** his eight dead sent more messages than one turret may (15 a second). -> A dug up grave, the one it replaces and the dead who lies down for it go
  along in the message of the riser, two graves in one blow at most, one message for all graves when the wave ends.
- In the bench a perfect hand is hardly better than an average one here (the shovel reaches everybody near him), and against the same turret with nobody on it he does
  more on a high wall (2.2x) than on a low one (1.9x): what he does himself is the same everywhere, by itself he throws less far from up there.
- Open: graves he has walked away from can be outside of the picture; the nearest one within 16 studs is always in it.

## Castle Giant: two fists
The castle's arm goes into the ground and both come up among the monsters, as tall as a house, one for each hand. Left, right, left, right: every blow lights the
two up a little more. After four you read NOW BOTH!: press both and the open hands clap round everybody who stands there, with what every blow has put aside.
- **Round 1:** the words were nowhere (they need `Word = { X, Y }`), its own third fist came up between the two, and the gauge lay across the arms. -> Words over the
  middle, its own fists go when somebody gets on, the camera looks down on the arms.
- **Round 2:** with the arms 12 studs apart the lane between them was the worst place to stand for the player and the best for the monsters. -> 10 apart, wider blows,
  the rings on the ground overlap in the middle. The same fist twice used to put the light out: it only doesn't light it any further now. Bad timing is no penalty.
- **Its tests found** that the messages of two presses at once can come up to 0.15 s apart: the client says how far apart they were pressed, the server believes that
  up to that much. And the pilot's own count of the light now follows the server's.
- Two of them side by side (its twin): one arm is yours, the other castle goes on by itself.
- Open: whether both mouse buttons at once feel natural, only Studio shows (A and D, both triggers and two thumbs work as well).

## Three things found on the way
- **Snowball Roller:** now and then your ball was up to 10 studs from where the server had it. Two reasons, neither has to do with frame times: what pulls your ball
  over to the server's could push it into a wall, and whoever is inside a wall doesn't meet it any more (yours rolled through, the server's slid along); and with
  the hand turned right round, yours could turn left and the server's right. -> The pull stops at walls and is spread over all frames (before: a jerk 8 times a
  second), and the ball goes round the way your hand went. 14 runs: 1.4 to 2.4 studs apart at the most (before: 1.9 to 3.7, once 10.4).
- **Chicken Coop on a phone:** with the corn drawn from in front of the coop to behind it one end was outside of the picture. -> The farther apart the two ends, the
  higher the camera; and no pointer (`PilotAim.Glide`) goes farther back than the lower edge of the picture.
- **Every way:** a press counts where you pointed when you pressed, also when the next move came in the same frame (`PilotService`).
