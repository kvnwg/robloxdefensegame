# Rare pull lands in its bag button (Studio check, 2026-12-18)

FIXES line (2026-12-18): "when soemthign rare is rolled, there is like a splash animation in either the turret or
structures at the bottom, and it's literally like just a freeze frame of a bunch of lines. and it looks awful."
Code: `Controllers.BagCatch`, tuning `RollPresentation.BagCatch`, sound `Audio.Sfx.BagCatch` (D18 "Landing").

## What the old frozen frame was
When a SURGE or CATACLYSM ended, the cutscene destroyed its screen and cancelled every tween on it in the same frame.
The burst shards (thin coloured streaks flying out from the item) stopped where they were, and the last frame stayed
up for about a second over the bottom of the screen, around TURRETS / STRUCTURES. That was the "freeze frame of a
bunch of lines". Nothing flew to the bag button either: the pull just vanished.

## What plays now
1. The cutscene's own tweens play out before its screen goes: the shards, the confetti and the glow finish moving and
   fade. Nothing hangs still (checked on the whole SURGE and CATACLYSM endings, desktop and phone).
2. The pull lifts off as a glowing spark in its tier colour (Infinite: rainbow) with a ribbon trail and flies in an
   arc into its button: TURRETS for a turret, STRUCTURES for a structure.
3. The button catches it: it dips and pops, flashes, glows, sends out a ring and a few sparkles (the same four-point
   star as the Daily and Spin tile sparkles, `UIKit.sparkle`), and a tier tag ("RARE", "EPIC", "LEGENDARY",
   rainbow "INFINITE") rises over the button.

## Round 1 (desktop: Legendary turret, Infinite structure; `BagCatchTest`, `CutsceneTimeScale` 0.25)
Frames every 0.05 s: `catch-desktop-r1-legendary-turret.jpg`, `catch-desktop-r1-infinite-structure.jpg`.
- Good: the trail is one smooth ribbon, not a chain of beads (`Trail.Points`, `Step` unchanged). The arc lands on the
  right button. The ring reads.
- Cheap: the head was a small white dot (12 px core) that looked like a cursor, not a rare pull. Its tier colour only
  showed in the halo.
- Cheap: the sparkles shrank from the moment they appeared (one Quart tween on size and position), so they read as
  specks.
- Wrong: the tier tag faded in see-through (0.12 s fade at 0.12 transparency), so the AUTO "ON" and "x5" chips under it
  showed through the letters.

## Changes (`RollPresentation.BagCatch`, `BagCatch.lua`)
- `Core` 12 -> 16 px with a solid 3 px rim in the tier colour (`CoreRim`, rainbow for Infinite), `Halo` 58 -> 72 px:
  the head reads as the pull's colour at a glance, also on a phone.
- `SparkSize` 18 -> 22 px; sparkles fly out at full size and only shrink after `SparkHold` (0.45) of their time.
- The tag pill is opaque (background 0, stroke 0.2) and shows at once; only its rise is animated.

## Round 2 (desktop: Epic turret, Legendary turret, Infinite structure with the turret hotbar up; phone: Legendary
## turret, Infinite structure)
`catch-desktop-r2-*.jpg`, `catch-phone-r2-*.jpg`.
- The head reads as a coloured comet; the rainbow one cycles along its rim and trail.
- The sparkles read as stars, then fade.
- The tag sits on the chip row over its button, clear of the turret hotbar and its NEW SLOT tag; nothing shows through
  it.
- The ring thickness (`Catch.RingThick`) is fine on a phone: thin enough not to look like a UI frame, still visible.

## Real cutscenes
- SURGE (Iron Gate Barricade, 1 in 5,000): `surge-ending-desktop.jpg`, `surge-ending-phone.jpg`. The ending moves to
  the last frame; the spark lifts off and lands in STRUCTURES about 5.4 s in, with the RARE tag.
- CATACLYSM (Granite Keep, Epic, 1 in 40,000, at night): `cataclysm-ending-desktop.jpg`. The confetti keeps moving;
  the catch is at about 10.1 s. Noted for the user, not changed: at night the light column floods the plaza purple
  for about 4 s, brighter than "faint".
- Tap-skip: `surge-tap-skip-desktop.jpg` (a tap during the climb jumps to the burst; over in about 1 s),
  `cataclysm-tap-skip-desktop.jpg` (a tap at the giant item cuts straight to the camera). No spark is left on screen
  in either. Minor: the "1 in N" stamp's ring fades in place for about 0.2 s after the screen goes.

## Left to the user
The pop sound (`Audio.Sfx.BagCatch`, ui-pop slowed to 0.82) and whether it sits with the cutscene's last hit: by ear.

# Redo (2026-12-19): "the splash on the button was awful"

The user judged the 2026-12-18 catch above as cheap shapes. The catch was rebuilt with the effect images drawn for the
cutscene redo (`tools/vfx/texgen.py`, uploaded 2026-12-19: soft glow, four-point glint, light ring;
`RollPresentation.FxImages`). It no longer uses UIStroke rings, flat frames or a ribbon of beads.

## What plays now
1. **The flight.** A SURGE pull flies down as its own 3D picture. The showcase's ViewportFrame is handed over still
   drawn, shrinks into the button inside a soft glow halo and tilts as it goes. Other pulls (and `BagCatchTest`) fly
   as a star: a halo, a white core and a turning glint. Both shed small glints along the way, which fall and fade.
2. **The catch.** The button dips and pops (as before), then:
   - a white four-point flash opens over it and is gone in 0.24 s;
   - a shine band sweeps across its face;
   - a bloom of light opens behind it in the tier colour;
   - a ring of light runs out 64 px past it;
   - 9 glints fly out and fall.
3. **The tag.** "+1" in the tier's colours (rainbow for Infinite) pops out of the button and rises past its top, left
   of the count badge. It used to be the tier name in a pill.

Tuning: `RollPresentation.BagCatch` (Halo, Core, Glint, Trail, Catch.Flash, Glow, Star, Ring, Sparks, Tag).

## Round 1 (desktop, Grasslands at night; Legendary turret and Infinite structure, `CutsceneTimeScale` 0.2)
`redo-desktop-r1-legendary.jpg`:
- **Good:** the ring and glow round TURRETS read.
- **Weak, the star:** with no picture to carry, the star was a tiny glint, hard to follow.
- **Weak, the catch:** the bloom and star behind the button were faint.
- **Wrong, the tag:** "+1" was tiny and sat on the chip row (over ON and x5).
- **SURGE:** the item picture really flies from the showcase into STRUCTURES, but in daylight the Rare blue catch on
  the sand was faint.

## Round 2 (desktop by day, then phone)
`redo-desktop-r2-legendary.jpg`, `redo-desktop-r2-infinite.jpg`, `redo-phone-r2-mythic.jpg`,
`redo-phone-r2-infinite.jpg`.
- **Fixes:**
  - the flight star is bigger (halo 150, core 46, glint 96 px; trail glints 28 px);
  - the bloom is bigger (3.2x the button);
  - the ring runs out 64 px;
  - 9 sparks reach 58 px;
  - a white flash marks the impact;
  - "+1" is 40 px, starts on the button and rises 40 px past its top, 12% of the button's width left of centre.
- **Result:** in daylight the catch now reads as a hit of light: the flash, the ring and the sparks round the button.
  The Infinite one is rainbow. "+1" is clearly legible and clear of the chip row.
- **The badge:** in round 2's first desktop take "+1" still half covered the red count badge. It moved left
  (`Tag.Left`), and the phone take shows it beside the badge.
- **Phone:** the same reads at phone size. The ring is clear of EQUIP BEST.
- **Left as is:** at full speed the catch lasts about 0.6 s, so it doesn't hold up Auto Roll.
