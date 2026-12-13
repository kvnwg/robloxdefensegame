# HUD: design reset (UIKit tokens, Montserrat)

Final: `final_desktop.jpg` (1450x772), `final_phone.jpg` (iPhone 17 Pro landscape, 750x381).

## Plan
One flat dark slot family (Panel 1B1E27, 2 px Ink stroke, radius 10) for every HUD control; colour only
where it means something: gold rim = ROLL (the primary action), green = Cash / Auto ON / health,
red = alerts. No gradients, gloss, spinning rays or emoji icons.

## Rounds
1. `r1_desktop.jpg`: tiles, pills, Claim/gear, wave card and roll bar restyled. Problems: AUTO a loud
   green pill, UPGRADES a blue pill, toasts still glossy and running into the offer column, offer art
   huge with a text-stroke title, DEBUG orange.
2. `r2_phone.jpg`: AUTO/UPGRADES/toasts/offer/DEBUG moved onto the slot family. Problems on phone:
   offer + Lucky Spin + toasts crowd the right column and the offer sits behind the RUN button.
3. Final: toast stack keeps 96 px clear on the right (`Data.UI.Toasts.RightClear`); on touch the
   featured offer is hidden (Lucky Spin takes the spot). Desktop and phone both read Roll -> Coins ->
   health first.

## Left for later passes
- UPGRADES label in the right chip slot is small (13 px cap) on desktop.
- The plaza checker floor and cyan spawn pad behind the HUD are world art (plaza pass).
