# Menus: design reset

Every menu now uses the HUD's slot family (UIKit tokens): Panel 1B1E27 window, 2 px Ink outline,
radius 14, a flat title row (icon on a Raised well + title in Text colour + 1 px Line divider) and a
quiet 44 px "X" close that turns red on hover. Tabs: active = Raised slot + gold underline, inactive =
flat, dim. Gold is reserved for the one primary action per screen (BUY, SPIN!, REBIRTH, CLAIM DAY n,
Sell N when items are selected); everything else is Raised/TextDim.

| Screen | Before | After | What changed |
|---|---|---|---|
| Shop | (audit/) | shop.jpg | TEST buttons no longer yellow; names in Text, descriptions in Body/TextDim |
| Index | before_index.jpg | index.jpg | blue header + red X + candy mutation pills -> flat header, dark tabs with a mutation colour swatch, dark filter slots (gold outline when on); uncollected tiles get a faint border |
| Dice | (audit/) | dice.jpg | EQUIP no longer gold |
| Quests | before_quests.jpg | quests.jpg | rewards were hidden under the button: now top-right in gold; "In progress" is a quiet label, not a fake button |
| Spin | before_spin.jpg | spin.jpg | sticker boxes -> prize text along the radius in its colour + rim ticks; gold pointer/hub; SPIN! gold |
| Rebirth | before_rebirth.jpg | rebirth.jpg | grey header/red X/lime button -> panel family; arrow glyph (tofu in Montserrat) drawn as a chevron; REBIRTH gold, CONFIRM? red |
| Daily | (audit/) | daily.jpg | red header + emoji -> panel family; one quiet tile outline, today gold, Day 7 violet; check mark drawn; footer is a gold CLAIM DAY n button |
| Settings | (audit/) | settings.jpg | grey header -> panel family; green/grey switches, thin gold sliders with round knobs |
| Bag | before_bag.jpg | bag.jpg, bag_phone.jpg | roll slot no longer covers it (DisplayOrder 24), sits clear of the roll bar, AUTO chip hidden while open, phone: near full-screen so the grid gets a full row |
| Upgrades tree | before_upgrades.jpg | upgrades.jpg | roll bar/slot hidden while open; Start hex gold, "?" hexes faint, CLOSE quiet |

Glyphs missing from Montserrat (render as boxes): U+2715, U+279C, U+2714, U+2713, U+2B06. Never use
them; draw the shape or use a Data.Icons image.

Left for later: dice all share one icon; Base Shop (co-op) rows only got the shared PanelKit change.
