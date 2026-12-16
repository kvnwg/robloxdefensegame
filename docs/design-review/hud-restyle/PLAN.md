# HUD restyle after the user's reference recording (2026-12-15)

User: "look at the way the hud is designed here. use that same design with the way the header looks and the font,
icons too, use that kind of style". The reference is a 12 s phone recording of another Roblox game (Drive file
1IP1ilsPnD5osr5_7K6KiUHJkVXThv-Xn, the user's). It shows its Pet Index, its Trading window, its HUD and a My Pets side
panel. We take its *style* only: none of its art, icons, names or text goes into the game, and no frames go in the repo.

## What makes the reference look the way it does
- **Header = a banner on top of the window.** Each window has a colour strip (blue Index, orange Trading, magenta
  My Pets) that is wider than the dark body under it: it overhangs it by about 10-15 px a side. It has its own thick
  near-black outline and rounded corners, so it reads as a separate plate sitting on the window.
- **Studs, not a checker.** The strip is covered in a fine grid of raised rounded-square studs: light top-left edges
  and dark bottom-right edges, low contrast. The big THROW button uses the same studs, larger. This is the texture
  that gives the whole UI its "made of bricks" feel.
- **Light top, deeper bottom.** Every coloured surface (header, tabs, buttons) is lighter at the top and deeper at
  the bottom. Buttons have a hard gloss split at the middle (PICK / SELL / EQUIP).
- **Title in Title Case.** "Pet Index", "Trading!", "My Pets": white, heavy geometric sans, about 40 % of the strip's
  height, left-aligned after the icon, with a thin near-black stroke (not a coloured one).
- **Big outlined icon breaking out of the header's left end.** A chunky cartoon icon with a thick near-black outline,
  bigger than the strip, often tilted a few degrees.
- **Red square X** with a white X and a dark outline, inside the strip's right end.
- **One heavy font everywhere.** Titles, labels, values and buttons are all the same heavy geometric sans (it matches
  Montserrat Black/ExtraBold), white or coloured, always with a thin near-black stroke. No light body text.
- **Icons:** saturated, simple cel shading, thick near-black outlines, so they read on any background.
- **Body:** near-black charcoal with a thick black outline. Tabs are pills with an outlined icon over their left end:
  the active one is a bright gradient, the idle ones are mid-grey with light grey text.

## What we already share
Our UI theme pass (2026-12-14, `docs/design-review/ui-theme/`) already gave every window a coloured header with a
breakout icon, a red X, charcoal bodies with thick outlines and glossy coloured buttons, all from `Data.UI.Theme`,
built by `PanelKit.header`, `UIKit.panel`, `UIKit.button`, `PanelKit.row` and `PanelKit.tabStyle`. So this is a
re-skin of those builders, not a rebuild of every screen.

## Plan
1. **Studs replace the checker everywhere** (`UIKit.checker` draws a tiled stud image; every header, row, tile, card
   and the wave card use it). Tuning in `Data.UI.Theme.Pattern`.
2. **Header banner** (`PanelKit.header`): overhangs the window by `Header.Overhang`, its own `Header.Outline` near-black
   outline, light top to deeper bottom, studs, no lip. Title in Title Case (`Header.TitleCase`, with words such as VIP
   kept in capitals), smaller (`TitleMax`), near-black stroke.
3. **One heavy font:** `UIKit.Fonts.Body` goes from Bold to ExtraBold; text strokes near-black.
4. **Outlined icons:** `UIKit.glossIcon` draws a solid near-black outline (copies of the icon around it) under a small
   drop shadow, instead of the soft dark halo. Headers, rail tiles, the PLAY button and the big buttons use it.
5. **Tabs:** idle tabs mid-grey with a top light, the active one the header colour.

## Not changed (earlier user decisions)
Positions and layout: the rail, roll bar, wave card, top pills (D15, D16), the colours per menu, the icon images.

## Checks
Desktop and phone (iPhone 17 Pro) screenshots of the lobby HUD, the in-run HUD, the PLAY menu, the Run Shop, the
Index, TURRETS, Settings and Daily Rewards, at least 2 critique rounds, in this folder with NOTE.md.
