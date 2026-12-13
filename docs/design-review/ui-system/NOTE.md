# UI system: tokens, type and frame language

## What the references do that we don't (from `docs/reference-notes.md`)
- **One frame language**: dark, quiet slots and panels. Colour is spent only on what matters: the selected slot, money, rarity.
- **Numbers are the loudest text**: a clean bold face and a soft shadow, not thick cartoon outlines.
- **The centre of the screen is free**, and the HUD lives on the edges.
- **Illustrated icons** in one consistent style; no emoji.

Our brief adds "chunky, tactile, game-like". So we keep weight and touch feel (a thick outline, a 3D lip on buttons that presses down) but drop the candy colours and the bubbly font.

## Plan
1. **Tokens in `UIKit`** (below). Every helper (`label`, `button`, `panel`, `bar`, `chip`, `tile`) is rebuilt on the tokens, so every screen changes at once. Then hard-coded colours in each controller are replaced by tokens.
2. **Type study**: three pairings swapped live on the real HUD and a real panel, screenshot each, pick one.
3. **Buttons**:
   - Flat fill, 2 px ink outline, a 4 px darker "lip" underneath. Pressing drops the face onto the lip.
   - Primary (gold) is used only for the main action of a screen (ROLL, BUY, CLAIM).
   - Secondary buttons are dark with a light outline.
4. **Panels**:
   - One family: flat dark panel, title row (icon + display title + square close button with a drawn X), a 1 px divider, content on the 8 px grid.
   - No coloured headers and no gradients.
5. **HUD hierarchy**:
   - ROLL is the biggest thing.
   - Coins, health and wave are the next loudest.
   - Menus become a quiet column of small dark icon slots.
   - Offers are moved off the busy right side.

## Tokens (exact values)
| Token | Hex | Use |
|---|---|---|
| Ink | `#0E1016` | outlines, text shadow |
| Panel | `#1B1E27` | panel fill |
| Raised | `#252935` | rows, cards, secondary buttons |
| Well | `#12151C` | bar backs, insets, slots |
| Line | `#343947` | dividers, row outlines |
| Text | `#F5F0E6` | primary text (warm off-white) |
| TextDim | `#B4ADA2` | secondary text |
| TextFaint | `#7A756D` | hints, disabled |
| Gold / GoldDeep | `#FFC53D` / `#B9780F` | primary action, Coins |
| Green / GreenDeep | `#58CC6A` / `#2E8A3E` | Cash, confirm, ON |
| Red / RedDeep | `#EF4E4E` / `#A42A2A` | health, danger, close |
| Blue / BlueDeep | `#4DA3FF` / `#2463B8` | selection, info |
| Teal / TealDeep | `#4FD8C4` / `#1F8C7E` | Luck |
| Violet / VioletDeep | `#A879FF` / `#6A3FC2` | Rebirth only |

| Token | Values |
|---|---|
| Corner radii | XS 4 · S 6 · M 10 · L 14 |
| Strokes | Outline 2 (ink) · Row 1 (line) · Selected 2 (blue) · Rarity 2–3 |
| Spacing (8 px grid) | 4 · 8 · 16 · 24 · 32. Panel padding 16; row height 56; touch targets ≥ 44 |
| Shadow | Ink at 50% transparency, 4 px down, same radius |
| Motion: press | 0.06 s down, 0.14 s Back up |
| Motion: hover | 0.12 s |
| Motion: open | 0.22 s Back from 0.92 |
| Motion: close | 0.12 s Quad In |
| Motion: list stagger | 0.025 s |
| Motion: number tick | 0.35 s |

## Revision log
(filled in as the screens are built)
