# Rarity text (user request 2026-12-14)

> "different rarities should have different colours, at a certain point the rarity text should have some sort of
> glowing animation or a smoky animation or anything cool that goes with it to really add umph"

## Plan
- One shared client helper, `Controllers/RarityText`, styled from `Data.UI.RarityText`. No per-screen copies.
- Every tier gets its own colour ramp. From Epic up, the text comes alive, and each tier adds something:

| Tier | Look |
|---|---|
| Common / Uncommon / Rare | Their own colour ramp, no effects. |
| Epic | Breathing purple glow. |
| Legendary | Gold, with a white shine band sweeping through and a few stars. |
| Mythic | Red, faster pulse, rising embers. |
| Divine | White-gold radiance with stars. |
| Celestial | Ice-blue to violet drifting ramp with stars. |
| Cosmic | Nebula ramp drifting, smoke wisps and stars. |
| Infinite | Full rainbow turning, rainbow smoke, stars and an occasional RGB-split glitch jolt. |

- **"Full" effects** (halo, stars, embers, smoke, glitch) only go on headline labels: the roll slot's "1 in N", the
  big tier banner, the turret card's name, and the museum plaques. List rows (bag, Odds, Index tooltip, reel cards)
  get only the ramp and its animation, so long lists stay calm and cheap.

## Rounds
1. `r1_sheet_hard_outline.jpg`: the colours worked, but the "glow" was a single wide stroke that read as a hard
   second outline, muddy on Mythic and Infinite. Smoke was invisible, Divine looked like Legendary, and embers were specks.
2. `r2_sheet_lumpy_pill.jpg`: four stacked strokes merged into a lumpy pill/sticker shape. That looked cheap.
3. `r3_sheet_hard_band.jpg`: I tried a CanvasGroup with a vertical gradient. The group gradient doesn't fade a
   CanvasGroup, so the halo became a hard-edged band.
4. Final (`final_sheet_all_tiers.jpg`):
   - **Halo:** 10 faint ellipses stacked small to wide, each fading toward its ends, so the light falls off smoothly.
   - **Rim:** a thin rim stroke hugging the letters.
   - **Effects:** smoke wisps curl around the word, and embers and stars use the sparkle texture.
   - **Divine:** turned white-gold so it reads differently from Legendary.
   - **Motion:** `final_motion_frames.png` shows 9 frames over 3 s. The rainbow cycles, the drift ramps slide, the
     smoke curls, the stars twinkle and the glows breathe.

## In context
- **Roll slot** (`final_slot_*.jpg`):
  - *Bug found* (`bug_slot_fx_offset_by_uiscale.jpg`): the effects were drawn 300 px to the right of the slot.
    `AbsoluteSize` includes the slot's 2.3x `UIScale`, but `TextBounds` and child offsets don't, so they were placed
    at 2.3x the offset.
  - *Fix:* everything is measured in the label's own units (ancestor `UIScale` product).
  - *Small text:* the effects have a minimum size (`MinFxHalfHeight`), so small text still glows.
- **Turret card** (`final_select_card_mythic.jpg`): the name has the Mythic ramp with the shine passing through it.
  The tier line takes the ramp too. The old per-frame rainbow loop was removed.
- **Bag / Odds** (`final_bag_divine.jpg`, `final_odds_list.jpg`): names and tiers are in their ramps. Infinite
  rows cycle the rainbow and Cosmic rows drift.
- **Museum** (`final_museum_celestial_plaque.jpg`): plaque tier names glow with stars, and the rarity scale uses the ramps.
- **Phone, iPhone 17 Pro** (`final_phone_slot_cosmic.jpg`): the aura stays proportionate on the small slot.

## Also fixed
- **Close buttons:** the select card, Odds and Build close buttons drew an empty box, because the display font has
  no ✕ glyph. They now say "X", like PanelKit. `Icons.Close` was changed to match.
- **Hand-built odds text:** the select card and the bag tooltip built "1 in N" by hand with decimals. They now use
  `NumberFormat.Odds` (whole numbers).
