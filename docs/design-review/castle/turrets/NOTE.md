# The first three new turrets (2026-12-31)
`engine-3.jpg`: Rock Goat (Common), Snowball Roller (Rare) and Disco Ball (Legendary), drawn from the game's own model and show scripts
outside Studio (`tools/turrets/`). The fights are the real server acts against a small horde. **Not seen in Studio yet:** the goblins
are stand-ins, and sounds, particles and the game's light are missing.

## Is the rarity obvious without reading?
Yes. The Common is lower than a player, bare rock with a thin grey line. The Rare is a head taller, painted, with a blue band. The
Legendary towers over both: a gold foot, colour everywhere, and it leaves its stand to fly over the crowd. On a phone from 45 studs
the size and the gold still tell; the colour of the band alone wouldn't. The row of five goats shows the signs on one and the same
model: thin line, painted band, gold corners from Epic, lamps that run round the foot from Mythic. No crystals, no halo.

## What each round changed
- **Rock Goat.** 1: read as a sheep: bigger horns in five blocks, brows, a goatee, a daisy it chews. 2: too small on its rock: the goat 1.16x,
  the rock flatter. 3: the grey boulder vanished against the grey ledge and the wall: warm sandstone. In flight it now swells to
  the size it hits with, so it can be followed from far off.
- **Snowball Roller.** 1: the ball looked like a white box: stepped edges. 2: the snowman hid behind it: up on a step, with a top hat and a
  red scarf. 3: nobody saw the monsters it picks up: legs stick out of the ball, one pair for each.
- **Disco Ball.** 1: a pale, flat ball: mirror tiles in five tones with dark joints. 2: just a lamp: star glasses, speakers and a dance floor
  that lights up on the beat. 3: beams so strong that they hid the crowd: fainter, with a round of light on the ground. 4: the arm
  ended in a pink can: a star like its glasses.

## Known
- A monster the snowball carries is also still seen on the ground beside it: the act moves it along a little, it doesn't take it away.

## The pictures again
`tools/turrets/pictures.sh look RockGoat`, `tools/turrets/pictures.sh fight RockGoat 3.5 4 5` (what it needs: top of the script).
