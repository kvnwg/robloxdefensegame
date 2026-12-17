# Rolling only during waves, First Round Buff, Nonstop Rolling: Studio check (2026-12-17, PC)

Checked in Studio on the PC: a solo Grasslands run, the roll log on (workspace attribute `RollLog`), desktop 1450 × 772 and Test > Device > iPhone 17 Pro landscape (750 × 381). The checks are those of `BRIEF.md` section 3.

## Checks

| Check | Result |
|---|---|
| 3a.1 wave 1 rolls | START WAVE 1: "First Round Buff closed", "wave 1 STARTED (rolling)", roll #21 `via=Wave` 0.01 s later, then one roll every ~1.47 s. |
| 3a.2 break | "wave 1 OVER (break: rolling waits)" at t=2954.16, then **no roll line for 73 s** (until the pass was granted). The pill read "Rolling resumes next wave" (`r1_pill_desktop_next.jpg`). |
| 3a.3 next wave | START WAVE 2: "wave 2 STARTED (rolling)", rolls `via=Wave`; the pill was hidden during the wave. |
| 3a.4 AUTO WAVE | The pill counted down with the wave button: "Rolling resumes in 4s" beside "WAVE 3 IN 4s" (`r1_pill_desktop_countdown.jpg`). |
| 3a.5 boss wave | Wave 10's boss died at t=3153.12 ("wave 10 OVER"); the last roll was #64 at t=3152.16, and nothing rolled while the augment cards were up (18 s). `r1_pill_desktop_augment.jpg`. |
| 3a.6 AUTO off in a break | The pill hides with AUTO off and comes back with AUTO on. |
| 3a.7 game over | The pill and the counter are both gone on the Defeated card (`r1_gameover_desktop.jpg`). |
| 3b.1 buff | "First Round Buff open: 20 rolls each", rolls #1 to #20 `via=Buff`, buffLeft 19 → 0, then no #21 for 35+ s. |
| 3b.2 wave 1 closes it | See 3a.1; the counter hid and `FirstRoundRolls` went nil. |
| 3b.3 start early | After a CONTINUE, START WAVE 26 with 17 buff rolls left: "First Round Buff closed", "wave 26 STARTED (rolling)", rolls go on `via=Wave`, `FirstRoundRolls` nil. |
| 3b.4 Double Roll | With the pass (TEST grant) and Buff 3: two rolls each gave a twin (`MintFrostFountain + twin PepperSpitter`, `FrostBloom + twin SpringBoard`), the third a Luck badge; the counter went 3 → 2 → 1 → 0, one per roll. |
| 3b.5 checkpoint | "Checkpoint saved at wave 25", Kill me, PLAY AGAIN with CONTINUE: "First Round Buff open: 20 rolls each", `FirstRoundRolls` 20 at wave 25. |
| 3b.6 Buff 3 in a break | "First Round Buff set to 3", three rolls `via=Buff` (buffLeft 2, 1, 0), then nothing for 11 s. |
| 3c counter | Desktop at 20, 12 and 0, phone at 20, 14, 12 and 0 (below). |
| 3d pill | Desktop: next wave, countdown, at wave 1; phone: at wave 1, with the hotbar, after a CONTINUE. Click/tap opens the SHOP at NONSTOP ROLLING with a gold outline (stroke read back as 255, 230, 90). |
| 3e shop | Desktop and phone. TEST grant: "Test: pass granted", OWNED (`r1_shop_desktop_owned.jpg`). In the break that followed, rolls #30–#42 `via=Nonstop` (state=Intermission, live=false). DEBUG Nonstop pass: "[RunManager] DEBUG pass NonstopRolling OFF for <player>", then no rolls for 13 s. The HUD offer (top right) shows "Nonstop Rolling" in its rotation (`r1_gameover_desktop.jpg`). |
| 3f co-op | **Not run** (needs Test > Clients and Servers with 2 players). |
| 3g.1 Jackpot in a break | `UseJackpot` → false, "Jackpots roll during waves: start the next wave"; the spin stayed (Jackpots 1). |
| 3g.2 Jackpot in the buff | Buff 3, AUTO off, USE 1: "Jackpot ready!", two rolls `via=Buff` (buffLeft 2, 1), counter 3 → 1, Jackpots 0. |
| 3g.3 too few buff rolls | "Not enough First Round Buff rolls left: use it when wave 1 starts" (after a CONTINUE: "... wave 26 starts", see Round 1). |
| 3g.4 Jackpot as a wave ends | Optional, not run. |
| 3g.5 x1K button | Same server check: in a break during a CONTINUE it gave the buff toast (`r1_x1k_desktop_break.jpg`). |

The emulator doesn't pass Studio's mouse clicks on as taps, so the phone presses (EQUIP BEST, the pill) were made with the keyboard: `GuiService.SelectedObject` on the button, then Return. That runs the button's own Activated handler. Not checked on the phone for that reason: the 44 px tap target above the pill (a tap a little above it counts, a tap on a hotbar card never does). The desktop hover grow was not looked at either.

Log quirk: at run start the log prints "wave 0 OVER (break: rolling waits)" once. Harmless (the run starts in a break), but it reads oddly.

## Round 1 critique

- **Desktop counter** (`r1_chip_desktop_20/12.jpg`): on the top row left of Claim, the same height, quieter than Claim (dark pill, small caption), the gold number reads at a glance. The roll slot and the toasts keep clear. Good.
- **Phone counter** (`r1_chip_phone_20/12/0.jpg`): under the Claim row, right edge 8 px left of the right column (Lucky Spin), so its left edge sits 40 px left of Claim's. It can't line up with Claim on either side: Claim is wider than the space left of the right column. Accepted. The roll slot (gem 365–430 in the shot) stays clear of it (441); a long item name runs under the counter's bottom, not into it.
- **Pill** (`r1_pill_desktop_*`, `r1_chip_phone_0.jpg`, `r1_pill_phone_hotbar.jpg`): one line, centred over the bar; with the hotbar it moves up above the cards. Fine.
- **Bug: after a checkpoint CONTINUE the texts said "wave 1"** (`r1_pill_desktop_continue_bug.jpg`, `r1_x1k_desktop_break.jpg`): the pill read "Rolling resumes at wave 1" and the buff toasts said "use it when wave 1 starts" while the next wave was 27. **Fixed:** `UI.RollGate.Status.Texts.AtWave` "Rolling resumes at wave %d" with RunState Wave + 1 (`RollGateController`), the same for the three RollService texts (`nextWave()`), and the counter's tooltip says "before the first wave of the run".
- **Shop on the phone** (`r1_shop_phone_cut.jpg`): the pill opened the SHOP at NONSTOP ROLLING, but the card was scrolled 40 px under the top, so its bottom row of perks was cut off. Double Roll's VIP ribbon is fine (`r1_shop_phone_double.jpg`; the ribbon is cut there only because the shot was scrolled by hand).

## Round 2

- **CONTINUE texts:** "Rolling resumes at wave 26" (`r2_pill_phone_continue.jpg`); `UseJackpot` gives "First Round Buff used up: use it when wave 26 starts" and "Not enough First Round Buff rolls left: use it when wave 26 starts".
- **Shop scroll, first try:** 40 px of room above the card, less on short screens. On the phone it still cut the card: the scroll runs 0.05 s after opening, while the shop's open pop (OpenScale 0.82) and the card's pop-in (ListScale 0.8) are still running. A UIListLayout places its children by their scaled size, so every card sat higher than it would end up (logged: card top 27 px under the list top at 0.02 s, 37 px from 0.36 s on).
- **Shop scroll, second try:** `ShopPanel.Focus` keeps the quick scroll and, 0.5 s later (after the pop-ins, unless the player has scrolled), glides 0.2 s to the exact spot. On the phone the card then sits whole (card 92–284 inside the list's 84–292, `final_shop_phone.jpg`).
- **But on desktop** that glide moved the list 11 px and cut the "Featured" heading in half (`r2_shop_desktop_heading_cut.jpg`). Rule added: a card that already fits from the top keeps the list at the top. Desktop is back to the round-1 framing with the heading whole (`final_shop_desktop.jpg`); the phone takes the other branch (its card doesn't fit from the top).
- **Seen on the phone, not part of this work:** toasts from the roll (Index entries, "Your Coins are kept...") stack on the right over the open shop and cover part of the Nonstop price button for a few seconds (`final_shop_phone.jpg`). Same family as the toast over the delete caption noted in Part E: toasts on phones need a rule for open menus.

## Final shots

- `final_chip_desktop_20.jpg`, `final_chip_phone_20.jpg` (with a Luck badge in the slot: the counter keeps clear of it), `r1_chip_desktop_12.jpg`, `r1_chip_phone_12.jpg`, `r1_pill_desktop_wave1.jpg` and `r1_chip_phone_0.jpg` (at 0: grey number, dim gem). Unchanged since round 1.
- `final_pill_phone_hotbar.jpg`; the desktop pill is unchanged since round 1 (`r1_pill_desktop_next/countdown/wave1.jpg`); after a CONTINUE `r2_pill_phone_continue.jpg`.
- `final_shop_desktop.jpg`, `final_shop_phone.jpg`, `r1_shop_desktop_owned.jpg`, `r1_shop_phone_double.jpg`.
