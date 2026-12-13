# Roll reveal: design reset

Audit problems: the pale hex gem had weak contrast on a bright sky; the luck badges were blobby, saturated
four-lobed shapes that looked like clip-art; the rare build-up had never been checked.

## Round 1 (r1_*)
- Slot: added a soft Ink disc behind the gem (radial fade), so the crystal and model read on a bright sky.
  "1 in N" is smaller with less tilt (-6 degrees) and a 2 px stroke; the name stroke is 1.5 px (was 2.5).
- Luck badges (D2): the four-lobed blob is now a dark Panel chip with a 3 px coloured rim, a faint colour
  wash and the value in colour ("x2"), so it matches the HUD slots. Colours come from the UIKit tokens
  (green, blue, violet, gold, teal, red, rainbow at x1000). Row badges are 64 px (was 80). Burst particles
  are small diamonds.
- Rare build-up checked (r1_buildup: dim, "?" orb, "MYTHIC..." tease; r1_cutscene: zoom, rays, tier banner).
  Problems: the "GODLY PULL!" title sat on top of the wave card, and the AUTO chip showed through the dim.

## Round 2 (final_*)
- Cutscene centre moved to 48% height at 1.9x (was 44% at 2.3x): the title clears the wave card and the
  tier banner clears the roll bar. The title is token Gold at 44 px (was yellow, 56 px).
- The AUTO chip is now parented inside the roll bar's slot, so it layers with the roll bar everywhere
  (it no longer floats over the bag, the upgrade tree or the cutscene dim).
- PHOTO button (after Legendary+ pulls): violet slab with a camera emoji -> dark Panel slot with an icon,
  a gold timer line, and Raised FILTER / HIDE / EXIT buttons with no emoji.

The reveal fonts all go through `fontOf()`, which already returns `UIKit.Fonts.Display` (Montserrat). The
font names left in `Data.RollPresentation` are unused.
