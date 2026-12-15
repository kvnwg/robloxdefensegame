# Item pictures in the TURRETS / STRUCTURES panels (2026-12-14)

User request: "the items when u click into building or turret should show an image of that item".

## What changed
- Every card in the TURRETS and STRUCTURES panels (`InventoryController`) now shows the item as a 3D picture on a **stage** at the top of the card.
  - The stage is in the item's tier colour: lighter at the top, darker at the bottom, with a soft light behind the model.
  - Divine has a warm gold stage, because its pale gold went olive when darkened.
  - Infinite has a dark rainbow stage, because its tier colour is white.
- **Chips on the stage:** the mutation sits top-left and the trait bottom-left. The Trait reroll button sits bottom-right when you have rerolls.
- **Under the stage:** the name in its tier colours, "Tier · Role", then the sell value and PLACE.
- **Cards** are 150 × 168 px (they were 150 × 104), and the grid is centred. The panel may grow to 500 px tall on desktop, so two full rows show.
- **Speed:**
  - One model is built per item and mutation and cloned into each card (`Bag.KeepModels`).
  - Cards whose item, mutation, trait, price and reroll button didn't change are kept when the bag updates, so an Auto Roll adds one card instead of redrawing every picture. Verified: 10 of 10 cards kept over 6 s of rolls.
- **Tuning:** `Data.UI.Bag`.

## Rounds
- **r1** (`r1-turrets-desktop.jpg`), problems found:
  - Big Epic+ designs were tiny on their stage, because of a bounding-sphere fit.
  - The Infinite stage was grey and the Divine stage olive.
  - About 1.5 rows showed, and the grid hugged the left edge.
- **r2** (`r2-turrets-desktop.jpg`):
  - Fixed: rainbow and gold stages, the grid centred, the panel taller.
  - Still wrong: models filled only about 40% of the stage, because the camera added the model's full depth on top of the fit.
- **r3** (`r3-turrets-desktop.jpg`):
  - Each model is framed by its outline as seen from the camera, plus 30% of its depth (`DepthMargin`).
  - Models fill most of the stage.
- **Final:**
  - `Fit` 1.02 and a slightly smaller trait chip.
  - Phone (`final-turrets-phone.jpg`, iPhone 750 × 381): one row of four cards that scrolls, with readable names.
  - Structures on desktop: `final-structures-desktop.jpg`.
