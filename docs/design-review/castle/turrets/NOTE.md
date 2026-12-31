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
