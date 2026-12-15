# TURRETS and STRUCTURES instead of BAG and BUILD (2026-12-14)

User request: "instead of bag, just have turrets, and instead of build just have structures."

## What changed
- The roll bar's BAG button is now **TURRETS** (orange) and BUILD is now **STRUCTURES** (blue).
  - The red badge counts the turrets (or structures) in your bag.
  - Each opens the item panel for that kind only. The tab row is gone.
- The icon pack has no turret or structure picture: its "Turret" icon is a star shield. So each button shows a **live 3D model** of a real item breaking out of its top edge, like the glossy icons on the other tiles (`UIKit.modelIcon`).
  - The model sways slowly; a press spins it once.
  - The panel header shows the same model in the same colour.
- The panel title reads "TURRETS 4" / "STRUCTURES 2"; the header shows "Bag 7/30 · Rerolls 0" (bag space is shared by both kinds).
- The sell button reads "Sell Common turrets" / "Sell Common structures" and only sells that kind.
- EQUIP BEST now says "Turrets 0/3 · Structures 0/3" (was "Walls").
- The B key / gamepad DPad up still open the quick build tray.

## Review rounds
1. `01-round1-brown-models.jpg`: Acorn Cannon and Timber Shack. Both are brown, and the cannon nearly vanished on the orange block. The models sat low and small.
2. `02-turret-candidates.jpg`, `03-structure-candidates.jpg`: 9 turrets and 9 structures rendered on their button colour.
   - Picked **Pebble Shooter**: a grey gatling is the clearest "gun turret" silhouette, and grey stands out on orange.
   - Picked **Stone Keep**: a light grey castle with battlements reads as "building / fortress" and stands out on blue. Brown huts turned into blobs at button size.
3. Models enlarged (1.3x the button, lifted) so they break out of the top like the other tiles.
4. Phone: "STRUCTURES" was too small on the 62-px button, so both buttons went to 80 px wide (`Bar.ButtonWidth`). `08-phone-bar.jpg` is the result.
5. `06-before-hotbar-left-showing.jpg`: while a menu was open, the turret hotbar was left half off the bottom of the screen (it rides on the roll bar, which slides away). It now hides while a menu is open and comes back after (`07-structures-panel.jpg`, `04-final-desktop-bar.jpg`).

## Final
- `04-final-desktop-bar.jpg`: desktop bar with the hotbar.
- `05-turrets-panel.jpg`, `07-structures-panel.jpg`: the two panels.
- `08-phone-bar.jpg`, `09-phone-panel.jpg`: phone (iPhone 17 Pro).

## Left for the UI revamp
The item cards are still text only. A 3D model per card (like the Index tiles) would make the panels much richer.
