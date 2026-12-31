# The first three new turrets (2026-12-31)
`engine-3.jpg`: Rock Goat (Common), Snowball Roller (Rare) and Disco Ball (Legendary), drawn from the game's own model and show scripts
outside Studio (`tools/turrets/`). The fights are the real server acts against a small horde. **Not seen in Studio yet:** the goblins
are stand-ins, and sounds, particles and the game's light are missing.

## Is the rarity obvious without reading?
Yes. The Common is lower than a player, bare rock with a thin grey line. The Rare is a head taller, painted, with a blue band. The
Legendary towers over both: a gold foot, colour everywhere, and it leaves its stand to fly over the crowd. On a phone from 45 studs
the size and the gold still tell; the colour of the band alone wouldn't. The row of five goats shows the signs on one and the same
model: thin line, painted band, gold corners from Epic, lamps that run round the foot from Mythic. No crystals, no halo.

## What the rounds changed
- **Rock Goat.** 1: the ledge rebuilt from slabs stacked askew with moss on them; the boulder's edges and corners stepped off. 2: the daisy it
  chews was a yellow dot: white petals, a longer stalk, off to the side; more contrast between the wool and its shaded parts. 3: too
  small on its rock: the rock lower, the goat 1.16x. 4: the grey boulder vanished against the grey ledge and the wall: warm
  sandstone. In flight it swells to the size it hits with, so it can be followed from far off.
- **Snowball Roller.** 1: the ball sits further down the chute behind its red gate, with stepped edges; the snowman stands on a step behind
  it, so face, scarf and hat clear the ball. 2 (the show): the legs of the monsters it picked up were buried in the ball: they stick
  out now, and are bigger.
- **Disco Ball.** 1: the mirror ball rebuilt from rows of tiles with dark joints; the stand from dark grey to purple. 2: still too pale: silver,
  light and dark, with patches of colour. 3: the server flies it out over the crowd, so it got a propeller. 4 (the show): beams so
  strong that they hid the crowd: fainter. 5: the arm ended in a pink drum like a can: a star like its glasses.

- **Snowball Roller again** (with group 1a): a small monster it rolled over was also still seen on the ground beside the ball. Now it is
  really in it (`t:Take` with `To`) and falls out where the ball bursts.

## The pictures again
`tools/turrets/pictures.sh look RockGoat`, `tools/turrets/pictures.sh fight RockGoat 3.5 4 5` (what it needs: top of the script).

# Group 1a: six more (2026-12-31)
`group-1a.jpg`: Chicken Coop (Uncommon), The Fisherman and Hornet Hive (Rare), Garden Gnomes, The Frog King and The Monster Flinger (Epic).
Drawn and fought like the first three: the game's own scripts outside Studio, stand-in goblins, no sounds. **Not seen in Studio yet.**
The hive's goblins are weak ones (`HEALTH=0.12`), so that it kills and grows; a hive among strong monsters stays small. The gnomes' player turns away
now and then (`AWAY`).

## Can you tell what each one is and does?
On the phone picture (45 studs) all six read by their outline alone: a barn with a hen on it, a rod and a straw hat, a striped hive with
a round mouth, a red pointed cap on a toadstool, a crown on two big eyes, two huge ears and a top hat. The Uncommon stands on a painted green band,
the Rares on blue, the three Epics on gold corners, and those tower over the player. What they do is just as far apart: things
that run, one thing on a line, a swarm, things that never seem to move, a tongue and a jump, a throw along the ground.

## What the rounds changed
- **Chicken Coop.** 1: the red loft stuck out through the roof and the ramp was sunk in the base: both put right. 2: the egg and its bang were small
  between the goblins, and they are the joke: a bigger egg, and a big yellow burst with more and larger bits.
- **The Fisherman.** 1: his rod and hat hid his face, and the coat was dull: the rod out to the side, the hat smaller and further back, bigger eyes, a brighter
  yellow. 2: the float vanished inside the monster on the hook: it rides on the line above it now.
- **Hornet Hive.** 1: the bark was too dark: lighter. 2: three hornets were no swarm: it starts with four, and they sting in front of the monster,
  not inside it. Their wings were meant to be see-through and weren't: a wrong option name.
- **Garden Gnomes.** 1: a red toadstool with a periscope hid the red caps, and the gnomes were small. Rebuilt: a purple toadstool, so the red caps
  stand out, the chief on top with a golden spyglass. 2: with few monsters about all five stood in one heap: each has its own side of the monster
  and its own place on the lawn. A test checks frame by frame that no gnome moves while it is in the player's view.
- **The Frog King.** 1: his mouth hardly showed: a red line for it, and a bigger crown. 2: full, his arms and legs sank into his belly: they
  move out as he gets fatter. 3: the belly flop was lost in the crowd: he swells to 1.85x in the air, as wide as what he hits, with a shadow
  growing under him, and hops home thin.
- **The Monster Flinger.** 1: the throw itself read at once (the trunk, the whirl), where it hit didn't: a brown furrow along the skid,
  bigger clods. 2: what does it do with a boss? It slaps him, left and right; the trunk went into his body: it stops at his side. 3: the
  brow and the pupils flickered in one plane.

## Still to look at in Studio
The monsters hit don't fall over like skittles (they only flash and stop, D22); a real horde may hide the hens more than ours; how the gnomes feel
in a real camera; every sound.
