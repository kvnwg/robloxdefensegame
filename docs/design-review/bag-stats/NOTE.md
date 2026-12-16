# Bag cards: DPS and rarity (2026-12-15)

User request: "when in the turrets menu, show the dps and rarity of the turret".

## What changed
- Under the item's name: the tier in its own colours (`RarityText`: Legendary shines, Infinite cycles the rainbow), then the role ("· Sniper"), the structure kind ("· Platform") or the lantern boost.
- Bottom-left beside PLACE: the stat. Turrets show DPS (damage × fire rate, with the item's mutation and trait), structures show HEALTH.
- The sell value moved off the bottom row into a small coin chip in the stage's top-right corner, so the stat gets the room.
- Cards grew from 168 to 176 px tall to fit the extra line.

## Rounds
1. `01-turrets-round1.jpg`: the number and its unit on one line ("1.6T DPS"). The small "DPS" after the number got lost next to the PLACE button, and the eye read "1.6T" as a price.
2. `02-turrets-round2.jpg`: a small muted "DPS" caption over a big white number, like a stat readout. It reads as a stat at a glance and lines up across the grid. `03-structures-round2.jpg`: the same for structures with "HEALTH".
3. After round 2 every structure said "· Structure", which told you nothing; it now names the kind (Wall, Barricade, Room, Platform). The "1" coin chips in these shots are the debug GiveItem sell value.

## Phone (2026-12-15)
`04-turrets-phone.jpg`: iPhone 17 Pro size (874 × 401) with an Infinite, three Legendaries and two more in the bag. Name, tier (Infinite in rainbow, Legendary in gold), role and the DPS readout all read at phone size; four cards fit across, the rest scroll. Nothing to fix.
