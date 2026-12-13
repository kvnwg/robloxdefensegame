# Type study (2026-12-13)

Three pairings swapped live onto the real in-run HUD. Desktop 1450×812; everything else is unchanged, so only the type differs. The swap was a temporary client script: it replaced every FredokaOne / LuckiestGuy element with the display face and every BuilderSans element with the label face.

| | Display (titles, numbers, buttons) | Labels / body | Screenshot |
|---|---|---|---|
| A | Montserrat Heavy (800) | Montserrat SemiBold (600) | `A_montserrat.jpg` |
| B | Oswald Bold (700) | Nunito Bold (700) | `B_oswald_nunito.jpg` |
| C | Gotham SSm Heavy | Gotham SSm Medium | `C_gotham.jpg` |

## Observations
- **A, Montserrat:**
  - Heavy weight keeps the chunky, game-like feel the brief asks for, without the round bubbly terminals of FredokaOne.
  - Numbers ("3.83K", "100 / 100", "1 in 4") are wide and very legible at small sizes.
  - One family in two weights gives a clean hierarchy.
- **B, Oswald + Nunito:**
  - The condensed display is distinctive and saves width.
  - With TextScaled and our size caps, condensed glyphs come out small: the tile labels ("Shop", "Quests"), "Next wave 7s" and the roll-bar labels become hard to read, and would get worse on a phone.
  - It reads esports or sport-app, not tactile toy.
- **C, Gotham:**
  - Very close to A but wider. Long labels ("+2 Index entries! …") wrap sooner.
  - It is the face many older Roblox games use by default, so it reads as "default Roblox", which the bar asks us to avoid.

## Decision: A, Montserrat
- **Display:** Montserrat Heavy, used for numbers, titles, buttons and the roll result.
- **Labels:** Montserrat SemiBold, used for descriptions, rows and toasts.
- **Readability over the 3D scene:** not from thick cartoon outlines. Numbers get a thin ink stroke (≤ 1.5 px) plus a soft shadow; panel text needs no stroke.

The tokens live in `UIKit.Fonts` (Display, Bold, Body).
