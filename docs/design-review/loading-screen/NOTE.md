# Loading screen redesign: review (2026-12-15)

User: "intiial load in screen is low quality and obviously ai generated, please look at other loading screens online for inspiration".
References and plan: `PLAN.md`. Before: `../play-ui/final_loading_desktop.jpg` (painted clip-art hills, ribbon, turrets, striped bar).

## Round 1 (`r1-desktop.jpg`)
What looked cheap:
- The glow behind the dice was three stacked solid ellipses: hard rims, read as three muddy grey-brown pills. The worst thing on screen.
- The sky had the same rims: a band halfway down and a rounded outline at the bottom, from the stacked horizon ellipses.
- The stars were invisible, so the "night sky" was banded navy.
- The lockup sat too high (the dice almost touched the top edge) and the tagline floated ~90 px under DEFENSE.
- The progress head was a beige-grey knob (gold at 55% transparency over navy), read as a slider handle.
Kept: the real 3D dice, the clear two-line wordmark, the thin line with status, percent and one tip.

## Round 2 (`r2-desktop.jpg`)
- **Edge-free glows** (`softGlow`): a CanvasGroup with a horizontal bell-curve transparency gradient holds a frame
  with a vertical one. Two bell curves multiplied make a round one, so there is no rim at all, and no image asset is
  needed. Used for the cool halo behind the lockup, the warm light on the dice, the horizon glow and the progress head.
- Lockup smaller and lower (`L = min(0.8 H, 0.55 W)`, centre at 45%), the tagline tucked under DEFENSE.
- The head is a white-hot point on a soft gold glow that pulses by size.
Still wrong: the stars and motes still didn't show; the ivory die looked lavender-grey under the cool ambient light.

## Round 3 (`type-luckiestguy.jpg`, `r3-phone.jpg`)
- The stars were opaque but 2 px dots inside the sky CanvasGroup, whose texture is filtered and smooths them away.
  They and the motes now live in a plain frame over the sky and fade with it (`starFade`). The sky now twinkles.
- Dice lit warmer (Ambient 146,136,150, light 255,238,214): the ivory die reads ivory.
- Phone (874 × 401): the tagline shrank to ~8 px. It now keeps at least 14 px height (`r4`, in `final-phone.jpg`),
  and the tip and status floors went up to 11 and 12 px.

## Type study (3 candidates on the real screen)
- `type-luckiestguy.jpg`: bouncy and readable, but it is the font the old screen used and one of the most overused
  cartoon fonts on Roblox.
- `type-bangers.jpg`: condensed comic lettering; DEFENSE loses weight and presence.
- `type-montserrat-heavy.jpg`: **picked.** It is UIKit's Display token (the HUD's own type study picked it), so the logo
  uses the same type as the PLAY button and every menu the player sees a second later. With the gold face, the dark
  extrusion and the ink outline it still reads as a game logo, and the wide, solid letters hold the centre.

## The reveal (`reveal-start-desktop.jpg`, `reveal-mid-desktop.jpg`, `reveal-start-phone.jpg`, `landed-desktop.jpg`)
The sky lifts off the real lobby. The camera starts on the establishing shot (the Dice Shop on the left, the Item Index
on the right, the lit fountain ring, the Volcano and Swamp portals, the mountains) and glides down between the two
Grove trees into the player's camera. The lights are on from the first frame because of the light kick
(`../lobby-lights/NOTE.md`). Only one ViewportFrame (the dice) is shown during the boot, so the roll draws every frame.

## Final
- `final-desktop.jpg` (1450 × 772) and `final-phone.jpg` (iPhone 17 Pro, 874 × 401).

## Left as is
- The two Grove tree crowns that frame the establishing shot are near-black teal. That is the lobby's art, not this screen.
- In a run server the roll bar's 3D icons are shown behind the boot screen, so there the dice may redraw less often.
  Not measured yet (Studio starts runs in place, so a run join can only be tested live).
