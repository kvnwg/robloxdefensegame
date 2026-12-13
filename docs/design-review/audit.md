# Design audit (2026-12-13)

Judged against the Design quality bar in CLAUDE.md and `docs/reference-notes.md`.
Screenshots: `docs/design-review/audit/` (desktop 1450×812; phone = iPhone 17 Pro landscape, 750×381 viewport).

Each problem has a severity: **S1** = the game looks cheap or AI-made at a glance, **S2** = clearly below a top-10 game, **S3** = polish.
The list is sorted worst first.

## 1. Typography and visual language (whole UI): S1
Screenshots: every one.
- **FredokaOne everywhere**: titles, buttons, labels, numbers and toasts all use the same bubbly font. It is the single biggest "AI Roblox game" tell. There is no type hierarchy beyond size.
- **Every element is the same rounded glossy box**: top pills, left tiles, roll-bar chips, panel rows, tabs and buy buttons all share the radius, the dark-stroke outline and the gradient. Nothing is primary or secondary.
- **Panel styles don't match each other**:
  - Shop, Dice, Quests and Spin: purple gradient header.
  - Rebirth and Settings: grey header.
  - Index: blue header.
  - Daily: red header.

  That is four different panel families.
- **Colour is everywhere, so nothing stands out**: tile backgrounds are purple, red, blue, orange, green and teal, and the pills are yellow, purple, blue and green. The bar asks for sparse colour coding.
- **No tokens**: colours, radii and strokes are hard-coded in each controller. `UIKit` has a theme table, but screens bypass it.

## 2. HUD layout and hierarchy: S1
Screenshots: `01_lobby_hud_desktop`, `12_run_hud_chain`, `13_run_roll_slot`, `16_phone_lobby`, `17_phone_run_hud`.
- **The eye doesn't go to Roll, Coins and health first.**
  - The loudest things on screen are the 7 left tiles, the 4 top pills, the "OP!" offer and the Lucky Spin orb.
  - Coins (5.17K) sit in a small chip, smaller than the AUTO toggle next to it.
  - Health is a thin bar inside the wave card.
- **Cash is tiny bottom-left** ("$0 / Luck x1"), with no frame, floating over the world.
- **Right side clutter**: the featured offer ("+20 Slots TEST / OP!") and the Lucky Spin orb sit directly under the toasts, and toasts overlap the offer (`12`, `14`).
- **The DEBUG button** is the first thing top-left. It is Studio-only, but it is still in every screenshot and pushes the tiles down.
- **Emoji icons**: 📅 on Claim, ⚙ on the gear, and emoji in toasts. This is against the rules.
- **Phone** (`16`, `17`):
  - The left tile grid takes about 25% of the screen height.
  - The roll bar overlaps the thumbstick zone.
  - The RUN button covers the offer.
  - The chain badges (X2, X3) cover the player name.
  - The DEBUG and Claim pills crowd the top bar.
  - Labels on the roll bar ("UPGRADES", "ODDS") fall below ~10 px.
- **Roll-bar chips**: the UPGRADES chip text is unreadably small even on desktop.

## 3. Menus: S1 / S2
- **Shop** (`02`, `03`):
  - The yellow TEST buttons are the largest element, bigger than the offer itself.
  - Rows are plain text on a dark slab, with no price hierarchy.
  - Panel padding is uneven (big empty bottom on Passes).
- **Dice Shop** (`06`):
  - Every die uses the same rainbow star icon, so the dice don't look different from each other.
  - BUY buttons carry a chest icon that means nothing.
  - Rarity is shown only by row tint.
- **Index** (`05`):
  - Mutation buttons float outside the panel on the left and category tabs float on the right. Three disconnected pieces.
  - The silhouettes are fine, but the "?" circles are noisy.
- **Rebirth** (`04`):
  - Grey panel with green money bags reads as default and unstyled.
  - The current ➜ next comparison has no arrow or emphasis.
  - The ⬆ button gives no clue what it does.
- **Quests** (`07`):
  - Rewards are hidden; they are cut off at the top-right of each row ("300 Cash" is clipped).
  - Four tabs of identical weight.
- **Spin** (`08`):
  - Flat wheel with text rotated at different angles, hard to read.
  - Large empty right column.
- **Upgrades tree** (`09`): the hex map is the strongest screen. Problems:
  - The "?" hexes dominate the screen.
  - The Close button is a big red pill in the middle-bottom, covering hexes.
  - The cost colour is red even when it is affordable.
- **Daily** (`10`):
  - Reasonable layout.
  - The red header clashes with every other panel.
  - "Reward Ready!" floats outside the panel as loose text.
- **Settings** (`11`):
  - The list scrolls with the last row cut off.
  - The ON/OFF pills are fine but use a different style from every other toggle (for example AUTO).
- **Bag** (`14`):
  - The panel collides with the roll slot (the hex gem sits over the title and tabs).
  - The close button is a blank red square, with no X.
  - Cards are walls of small text (name, tier, category, trait, value, PLACE).
  - A tooltip hangs under the panel.

## 4. Roll reveal: S2
Screenshots: `12`, `13`, `14`.
- The slot (hex gem with the 3D item, tilted "1 in N") is a decent idea. However:
  - The pale hexagon on a bright sky has weak contrast.
  - "1 in 9" uses the same bubbly font.
  - The name has a heavy stroke.
- The X2 / X3 luck badges are blobby four-lobed shapes in saturated blue. They cover the player and look clip-art.
- The rare reveal (glow, cutscene) could not be captured in this pass: a full bag paused auto roll. It needs a dedicated check in the reveal pass.
- The wave banner (`15`) is a clean black card with yellow text, but it is centred over gameplay and its font doesn't match the HUD.

## 5. Lobby: S1 / S2
Screenshots: `01`, `02`–`11` (backgrounds), `16`.
- **Saturation everywhere** (against reference note 1):
  - rainbow string-light bulbs
  - neon pad squares (pink, yellow, cyan)
  - a purple and orange Dice Shop
  - saturated pink and teal trees
  - cyan crystals
- **Light pools don't read**: lamps are everywhere and the scene is evenly lit purple-blue, so there is no focal point. The portals should be the brightest things; instead the pads and bulbs are.
- **The flagstone floor** has a pink-lavender cast and oversized grout. Up close, at the player's own camera, it looks like flat placeholder parts.
- **Leaderboards** are flat blue screens with tiny, unreadable text from the plaza.
- **The mountain ring** (cove) works in silhouette. The walls are fine.
- **The Desert and Snow portal walks** use orange pots and saturated props. They need toning to a restrained palette.

## 6. World assets: S2
Screenshots: `12`–`15` (Grasslands). Other worlds are pending; see "World capture" below.
- **Grasslands arena**:
  - The plaza is orange and yellow checkered tiles in loud mixed hues, with a cyan spawn pad (pure placeholder colour).
  - The bright saturated grass and candy-pink trees clash with the stone walls.
  - The Grasslands art-kit rework (separate agent) addresses this; its review is in `docs/design-review/grasslands-arena/`.
- **Worlds 2–8**: built in the earlier speed phases with procedural props; same issues expected (scatter, saturation). They are audited when the world-assets pass reaches them.

## Fix order
1. **Tokens + typography** (`UIKit`): palette, radii, strokes, 8 px grid, shadows, motion. Type study with 3 pairings on the real HUD.
2. **HUD**: hierarchy (Roll, Coins, health), one frame language, icons without emoji, compact left menu, phone layout.
3. **Menus**: one panel family; then each panel from the worst-first list above (Bag, Shop, Dice, Index, Rebirth, Quests, Spin, Settings, Daily, Upgrades).
4. **Roll reveal**: slot contrast, badges, rare build-up check.
5. **Lobby**: palette pass (desaturate props, fix pad colours, one warm light family), leaderboards, floor.
6. **World assets**: Grasslands first (agent rework), then worlds 2–8.
