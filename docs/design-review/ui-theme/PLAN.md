# UI theme: every menu and the HUD in one reference-style look (user request 2026-12-14)

> "upgrade the HUD and UI designs for all the menus and everything. look at the general vibe and theme of the menus
> used in the video ... use those to come up with a consistent and nice looking theme"

## What the reference does (from `../feel-pass/STUDY.md` and its crops)
- **Windows:** a charcoal body (#2B2B30) inside a thick near-black outline (4 px), corner radius 10.
- **Header:** a full-width colour bar, lighter at the top, with a faint checker and a dark lip underneath. A big glossy icon breaks out of its left end; the title is white Montserrat Black with a stroke in the header's dark shade; a red square X sits at the right end.
- **Inside:** near-black checkered tiles with coloured 3 px borders (the colour says what it is: rarity, value, state).
- **Colour:** saturated blocks for every interactive thing; quiet charcoal for everything else.
- **Buttons:** glossy colour fills with a darker bottom lip (bevel). The label is white with a stroke in the button's dark shade.
- **Toggles:** ON green and OFF red pills with white text. Sliders are yellow.
- **Feedback lines** under a window are lime with a dark stroke ("Reward Ready!").
- **Text:** one family (Montserrat Black / ExtraBold), tinted strokes, numbers the loudest.

Our Daily Rewards window already follows this; it is the template.

## The theme (tokens in `Data.UI.Theme`, built by `PanelKit` / `UIKit`)
- **Window:** body `2B2B30`, outline `0C0C0E` 4 px, radius 10, shadow 8 px at 50%.
- **Header colour per menu** (light top / base / dark lip+stroke):

  | Menu | Colour |
  |---|---|
  | Shop | green |
  | Dice | gold |
  | Upgrades / Run upgrades | teal |
  | Index | blue |
  | Rebirth | violet |
  | Quests | orange |
  | Spin | magenta |
  | Boosts | pink |
  | Settings | grey |
  | Bag | brown-gold |
  | Odds | teal-blue |
  | Base shop | wood brown |

- **Tabs:** pills inside the body under the header; the active one takes the header colour with a bevel, the inactive ones are dark.
- **Rows and cards:** `1A1A1E` with a faint checker and a 2–3 px coloured border; the label is white with a black stroke; secondary text is `BDBDC6`.
- **Buttons** (`UIKit.button` kinds): Primary gold, Confirm green, Danger red, Info blue, Neutral grey; glossy gradient, a 4 px lip, and a white label with a tinted stroke.
- **Close:** a red square X in every window, the same size and spot.

## HUD
- **Wave card and boss bar:** a charcoal capsule with a thick outline. The wave number is big white with a tinted stroke, the BOSS tag is red bevel, and the health bar is bevelled.
- **Bottom bar:** BAG / EQUIP BEST / BUILD become glossy coloured blocks (brown bag, gold equip, blue build) with oversized icons breaking out of the top, matching the left tiles. ODDS / FOCUS become small grey blocks. Coins / Luck chips become bevelled pills.
- **Hotbar cards:** charcoal checkered tiles with rarity borders (done in the hotbar pass).
- **Toasts:** charcoal pills with a coloured left block and an icon.

## Order of work (each: build → desktop + phone screenshots → critique → fix, ≥2 rounds)
1. `PanelKit.make` + tabs + `UIKit.button` kinds: every PanelKit menu changes at once. Screenshot Shop, Dice, Upgrades (run), Quests, Spin, Boosts, Settings.
2. The windows not on PanelKit: Bag, Odds, Build tray, turret card, augment picker, PLAY menu, game over, base shop, revive.
3. HUD: wave card, boss bar, bottom bar, toasts.
4. Index, Rebirth, Rebirth Stats, the upgrade tree header.
Finals and notes go in this folder.
