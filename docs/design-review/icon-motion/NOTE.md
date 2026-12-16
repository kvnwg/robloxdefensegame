# Left menu icon motion (2026-12-16)

User asks: "the spin icon for the menu should have the sparkles popping out. the quests should have a shine on the
gold. the upgrades section should have the up pointer moving up and down. u know what i mean?"

Built in `Controllers/TileIconMotion.lua`, tuned in `Data.UI.Hud.Tiles.IconMotion`. Icons only move with 2D
Position, Rotation and UIScale (the ViewportFrame rule in CLAUDE.md Notes).

| Tile | Motion |
|---|---|
| Upgrade | the star with the arrow bobs up 5 px and back every 1.1 s |
| Spin | sways; bursts of 2-4 sparkles (13-21 px, soft glow dot behind) pop out of the orb past the tile edge |
| Quests | a wide white band and a thin one behind it sweep across the cup every 2.2-3 s, a small pop and a glint |
| Rebirth | floats and tilts |
| Index | sways |
| Shop / Dice / Boosts / Run Shop | take turns (one every 1.4 s): the gift wiggles and hops, the die twirls once, the potion sloshes, the coin hops |
| Boosts | fizzes: small bubbles rise inside the bottle and pop at its neck |

## Round 1 (`round1-rail-sheet.png`, `round1-quests-boosts-zoom.png`)
- Spin sparkles were 8-15 px single crossed bars, 2-4 px thick: specks. Not "popping out".
- The Quests shine was a 9 px band over a 26 x 22 px area of the bowl: it never read; only the glint showed.
- Boosts bubbles left the neck and floated onto the "Quests" label above (white blobs on the text).

## Round 2 (`round2-rail-sheet.png`, `round2-quests-shine-spin-sparkles.png`, `phone-rail-sheet.png`)
- Spin: bursts of 2-4 bigger stars with a glow dot, flying 14-26 px out; the Spin tile draws one ZIndex over its
  neighbours so stars over the Boosts tile aren't hidden under it. Reads at a glance on desktop and phone.
- Quests: band 50% of a bigger region (cup and handles), full white at its peak, plus a thin trailing band:
  the classic double shine. Visible in the sampled frames on desktop and phone.
- Boosts: the bubbles start in the bottle and pop at the neck: nothing leaves the tile.
- Phone (iPhone 17 Pro, 3-column menu): every motion visible, nothing clips. A stray Spin star sometimes crosses the
  "Dice" / "Upgrade" label for a few frames; accepted (the ask is sparkles popping *out*).

## Grow from the centre / on top (same day)
- `UIKit.centerPivot` re-anchors anything a UIScale grows to its centre (keeping its place), `UIKit.raiseOnGrow`
  draws it one ZIndex up while it is bigger than 1, `UIKit.growFx` does both. Used by pressFx, punch, popIn, listIn
  and the pulses (Daily tiles, HUD, PLAY menu, augments, Index, shop tabs, upgrades, hotbar).
- Measured in a playtest: the Day 1 tile pulsing 1.000 -> 1.040 kept its centre at 493.3, 298.2 every sample
  (it grew from its top-left corner before), and sat at ZIndex 4 over the other days (3) while grown.
- The idle pulse grows the tile 2.5 px a side and the gap is 10 px, so it no longer reaches its neighbours at all;
  bigger grows (a tap punch) draw over them.
