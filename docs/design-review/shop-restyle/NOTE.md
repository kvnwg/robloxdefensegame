# Shop restyle (2026-12-15)

Asks (docs/FIXES.md): "use that as the format and theme for the shop, look at the animations, how requent they are,
the spash of colours" (a shop recording on Drive), plus the product list: Jackpot / Mega Jackpot spins, Double Roll
with VIP, and the 1.5x Luck, 3x Luck, 2x Coins and 2x Roll Speed passes.

## What the recording does (study)
Taken from the recording; its style only, none of its art, names or text.
- **Format:** one tall scrolling window. A column of section tabs sits outside the window's right edge (icon over a
  label); tapping one scrolls to its section, and the highlight follows the scroll. Sections are split by small dark
  pill titles on a thin rule.
- **Colour:** every offer is a big saturated card in its own colour (purple, gold, green, blue), not one panel colour.
  Price buttons are always the same bright green with the Robux glyph, so the eye finds "what does it cost" at once.
  The header is a warm orange banner.
- **Hierarchy:** the top offer is a wide hero card with a ribbon, glowing rays behind its picture and a list of
  perks. Bundles of the same thing sit three in a row, the bigger packs with bigger piles and a tag on top
  ("best value" style, one of them in rainbow).
- **Motion, and how often:** always something moving, never everything at once. Rays turn slowly (a full turn in
  about 20 s), the pictures bob gently (about 3 px over 2.4 s, out of step with each other), one price button at a
  time gets a light sweep about every 2.6 s, and rainbow tags and titles slide their colours slowly. Opening the shop
  pops the first cards in one after another.

## What was built
- `ShopPanel` (client): Featured (Double Roll hero), Jackpot Spins, Mega Jackpot, Passes, Extras; the tab rail;
  green Robux price buttons (OWNED in grey); the motion above, running only while the window shows.
  All sizes, colours, icons and timings are in `Data.UI.Shop`.
- `Data.Monetization`: the passes and products with the asked prices (Mega = 9.5x, rounded: 466 / 2,271 / 4,741).
- Jackpot spins are stored charges (`Jackpots`, `MegaJackpots`). USE (in the shop, or the gold x1K / violet x10K
  buttons on the roll bar during a run) lands a x1000 / x10,000 Luck badge, so the next roll is made with it.
- Double Roll: every roll gives a second item at the same Luck; the rarer one is the main result. The second one
  pops in on a smaller gem to the right of the slot with a gold "DOUBLE ROLL" tag (`RevealController` twinCard).
  VIP: a gold "[VIP]" chat tag (`ChatTagController`), a gold trail, 1.5x Coins and 1.5x Luck.
- Luck and Coins passes count in solo only (D5: co-op ignores personal boosts); 2x Roll Speed counts everywhere.

## Critique rounds
1. **Round 1** (`r1_desktop_featured.jpg`, `r1_desktop_passes.jpg`): the header was green, not the reference's warm
   orange; the clover bag icon was on the Jackpot band, both Luck passes and the Extras potion, so four offers
   looked like one; the 1, 5 and 10 spin cards looked the same; the pass descriptions shrank to different sizes.
   Fixed: orange header (`Headers.Shop`), rainbow gem for Mega, rainbow / orange flames for x3 / x1.5 Luck, piles of
   1 / 2 / 3 icons, one fixed description size.
2. **Round 2, phone** (`r2_phone_rail_overflow.jpg`): the tab rail ran off the bottom of the screen (Passes and
   Extras unreachable) and sat bare over the HUD's right column. Fixed: the rail sizes its tabs to the window
   height and drops the labels when they don't fit, on a dark rounded backing.
3. **Round 3, phone:** with the labels gone, the gold label was the only sign of the active tab. Fixed: a gold pill
   behind the active tab (`final_phone_passes.jpg`).

Final: `final_desktop_featured.jpg`, `final_desktop_mega.jpg`, `final_phone_featured.jpg`, `final_phone_jackpot.jpg`,
`final_phone_passes.jpg`, `final_phone_extras.jpg`; in a run: `double_roll_twin.jpg`, `jackpot_x1k_badge.jpg`,
`mega_x10k_badge.jpg`.

## Checked in the playtest (TEST grants, Studio)
- Double Roll: every item roll sent a `Twin` (e.g. Golden Chill Lantern + Golden Boomerang Thrower), shown beside
  the slot. Luck in the run 1 -> 1.5 (VIP). The chat line came back prefixed "[VIP] koldion5:", and `VipTrail` is on
  the character.
- Jackpot: the x1K button showed "1", USE landed a X1K badge with "Jackpot! x1,000 Luck on your next roll", the count
  went to 0 and the button hid; the next roll was made at x1,500 Luck (Jolly Cracker Cannon, 1 in 7.5K). Mega: X10K
  badge, next roll at x15,000 (Thornwood Wall, 1 in 700K, Epic). Using one in the lobby says "Use it during a run".
- Passes: Luck 1.5 -> 4.5 (3x Luck) -> 6.75 (1.5x Luck); RevealSeconds 1.2 -> 0.6 (2x Roll Speed); 100 kills plus the
  wave-1 bonus paid 390 Coins, 3x the 130 they pay with no pass (1.5 VIP x 2 Coins).

## Known
- The 3D world and the item models drew black in these shots: Studio's 3D view wasn't rendering during the session
  (GPU frame time 0), the GUI was. The models in the gems are the same views as before.
- 10 spins cost 49.9 Robux each, a little more than 1 spin (49), as asked, so that card says "Most Spins", not
  "Best Value"; 5 spins (47.8 each) is the Best Value.

## Paid random items: ODDS and the region block (Roblox policy)
Jackpot spins, the Luck passes and potions, Double Roll (a second random item) and Trait Rerolls are paid random
items under Roblox's rules. Those rules ask for:
- every outcome's odds as percentages that add up to 100%, shown before buying, behind a button with a word on it
  (not a bare info icon);
- for a luck boost, its effect in numbers, with odds that follow the boosts you have;
- no sale where `PolicyService` says paid random items are restricted.

What was built:
- **ODDS buttons** (blue pill, the header colour of the window) on the 9 offers they apply to: the Double Roll card,
  the Jackpot and Mega bands, x3 Luck, x1.5 Luck, both Luck Potions and both Trait Reroll packs (`odds_buttons_r1.jpg`).
- **The window** (`ShopOdds`, numbers from `Shared.Util.RollOdds`), worked out from your live Luck and the world
  you're in:
  - Jackpot: every item tier at your Luck x1,000 / x10,000 (`odds_jackpot_r1.jpg`).
  - Luck boosts: every result "Now" and "With it" (`odds_luck3x_r1.jpg`).
  - Every item roll: the mutation chances.
  - Trait Rerolls: each trait.
  - Under the list, the rounding note.
- **Region block:** the server checks the policy on join and refuses `Prompt` / `TestGrant` for these items while
  restricted. Their price buttons read UNAVAILABLE (`restricted_passes.jpg`) and the HUD's featured offer skips them.

Checked:
- The odds math against 200,000 simulated rolls at Luck 1 and 1,500. Every tier matched within sampling noise, e.g.
  Rare 61.52% vs 61.42% at Luck 1,500, and the Luck badge 18.65% vs 18.61%. Every list sums to 1.
- With `ForcePaidRandomRestricted` on: a Jackpot TEST grant and a 3x Luck prompt were refused with "Sorry, this item
  is unavailable in your region", while 2x Coins was granted.

Round 1 critique and fixes:
- The Mega title ran under the band's ODDS button. Its title and line now stop short of ODDS and USE.
- Tiny odds printed as a row of zeros ("0.000000000008610%") that the text shrank to fit. Below 0.000001% they now
  read "8.610e-12%".
- "Luck badge (x2 to x1,000 on your next roll)" wrapped onto two lines in a one-line row. Now each badge has its own
  line ("Luck badge x2" ... "x1,000"), which is also more complete, with one line above the table saying what a
  badge does.
- The Jackpot intro said "now x1 x 1,000 = x1K"; it now reads "Luck x1 becomes x1K".


Round 2 critique and fixes (desktop `final_desktop_odds_luck3x.jpg`, `odds_luck3x_lower_r2.jpg`, `final_desktop_mega_odds_btn.jpg`):
- "With it" was green on every row, even where the chance goes down (a Luck boost makes Commons rarer). Now it is
  green when it goes up, red when it goes down and grey when it stays (the Luck badges don't change with Luck).
- Percentages ended in strings of zeros ("50.000000%"). Trailing zeros are trimmed ("50%", "0.1%", "32.66%").

Round 3 critique and fixes (phone `final_phone_odds_luck3x.jpg`, `final_phone_odds_tiers.jpg`):
- On a phone the window showed mostly intro text and one row. The intro is one short line now, the window is 94% of
  the screen tall, and five rows show at once; it ends 10 px above the screen edge.

## Jackpot rework, seen working (desktop and phone)
- A spin now makes the very next roll a jackpot roll: the x1,000 / x10,000 Luck badge lands first
  (`jackpot_rework_mega_badge.jpg`, `phone_jackpot_badge.jpg`, `phone_mega_badge.jpg`), then the next roll always
  gives an item at that Luck. At Luck 15 the Mega roll pulled a 1 in 26,667 item (the CATACLYSM cutscene,
  `jackpot_rework_cataclysm.jpg`); on the phone a 1 in 66,667 and a 1 in 166,667 (`phone_jackpot_cataclysm.jpg`,
  `phone_mega_cataclysm.jpg`). The count under x1K / x10K went down by one each time (`phone_jackpot_buttons.jpg`).
- TEST buys of 5 and 10 spins added 5 and 10 (15 of each).
- In co-op the x1K / x10K buttons hide and the server refuses a spin ("Jackpots work in solo runs (kept for later)").

## Double Roll on phones
The second item (right of the slot) had two problems on a phone:
- it ran under the Claim button (`phone_double_roll_r1_under_claim.jpg`);
- once moved down, its name ran into the main item's name by 13 px (`phone_double_roll_r2_names_overlap.jpg`).

Now, every frame while it shows, the card drops below any shown button of the top-right HUD it would cover, and moves
right until its name clears the main name by 10 px (`RollPresentation.Slot.Twin` Avoid, AvoidPad, NameGap). The slot
is scaled down on phones (about 0.62), so screen pixels are divided by that scale before they become offsets.
Toasts that would cover the twin drop below it as well (`NotifyController`). `phone_double_roll_final.jpg`.

Its gem was also often empty for its first second, on desktop too (`desktop_double_roll_r1_empty_gem.jpg`). The 3D
view sat inside the card's pop scale (0 to 1), so it was resized while it popped and lost its picture until its next
draw turn. The view now sits beside the card at its final size; it is built, transparent, when the result arrives, so
it has drawn during the ticker, and it fades in with the pop (`desktop_double_roll_final.jpg`).
