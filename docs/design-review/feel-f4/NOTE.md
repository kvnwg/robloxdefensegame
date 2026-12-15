# Feel pass F4: the last old-style windows (2026-12-14)

The UI theme pass gave most windows the reference look (charcoal body, coloured checkered header with a breakout icon,
white stroked title, red square X, glossy buttons). Four places still used the old look: the augment picker, the
owned-augments pill, the revive offer, and two small windows (the lobby walk-up card and the quick build tray).

## Augment picker (after every boss wave)
- **Before** (`augment-r0-before.jpg`): purple gradient cards with yellow names, the same sparkle icon on every card,
  a bare yellow title over the game, "STACKABLE" in green, no blur, and the roll slot drawn on top of it.
- **Now:** a themed window ("CHOOSE AN AUGMENT", purple Augments header, countdown pill), "Boss defeated!" line and a
  gold timer bar that turns red and ticks over the last 5 seconds. One card per offer:
  - a band in the augment's group colour (Turrets orange, Defense red, Fortune green, Coins gold: the Run Shop's
    families), with checker and lip;
  - its own glossy icon (`Augments.<id>.Icon`) breaking out of the band, gently bobbing, on a soft glow;
  - a group tag ("TURRETS") and "OWNED xN" when you have it;
  - the name, the effect, and a glossy PICK button in the group colour.
- **Picking:** the card gets a gold outline, a gold check pops in, the button reads PICKED and the others dim and
  shrink; the window closes after `UI.Augments.HoldSeconds`. In co-op the line reads "Waiting for the other players...".
- It blurs the world and slides the roll bar away like the other menus (`UIKit.trackMenu`), and sits above the roll slot.
- Rounds: r1 had the names over the bands (sized from a stale height), the glow spilling above the bands as a grey dome
  and too much empty space; r2 had each description scaled on its own (different sizes per card). Final: one text size
  for all cards (`UI.Augments.NameSize/DescSize`), the glow clipped to the band, window 400 px tall.

## Owned augments
- The old "Augments (n)" pill sat on top of the wave card. Now a small charcoal strip under START WAVE in the HUD's
  top-left stack: "AUGMENTS" and one coloured icon per augment (x2 badges for stacks). Tap it for a list with each
  augment's icon, name and effect. It scales with the HUD on phones.

## Revive offer (every player down)
- **Before** (`revive-r0-before.jpg`): a small charcoal card with a red line of text and "Revive in time: 11s", over a
  fully bright game.
- **Now:** its own ScreenGui above the HUD with a dark red dim and blur; a red "YOU WERE DEFEATED" header with the
  skull crown; a beating winged heart on a glow; "Keep your run going!"; a red timer bar with seconds that turn red and
  tick over the last 5; a big glossy green REVIVE with the price; a faint "Otherwise the run ends..." line.
  r1 used the heart in the header too (doubled) and its sentence wrapped one word onto a second line.

## Lobby walk-up card and build tray
- The lobby card (dice, portals) now has a header bar in the card's own colour (the die's tier, the world's accent)
  with the Dice / Play icon and the red X. Fixed in passing: the card carried two UIScales (fit + open pop), so only
  one worked; the fit scale moved to a holder.
- The B-key build tray has the blue BUILD header bar with the hint beside the title.

## Checked
Desktop 1450x772 and iPhone 750x381 for every window; picks go to the right card; the window closes and the blur
clears; Output clean.
