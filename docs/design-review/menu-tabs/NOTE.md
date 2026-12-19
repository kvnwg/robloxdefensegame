# Menus as tabs (2026-12-17)

User asks: "put ur stats information into index", "put quests into a tab in index as well", "boosts and spin should
be in the same icon, different tabs", "same with dice and upgrades", "we shouldn't have lucky spin twice, like on the
top right." (D33 in CLAUDE.md, BUILT entry "Menus as tabs, slim wave card, phone run".)

## Plan
- The reference menus keep one window per topic and switch pages with pills in the window's own title bar, so the
  window never moves or re-pops when you switch. Our windows already have a coloured title bar with an icon and an X:
  the pills replace the title text there instead of adding a second row (no extra height, no generic tab strip).
- Active pill: white with the game's lip, text in the bar's deep colour. Idle: the bar's colour pushed 45% to black,
  white text. A red "!" dot per pill, the same dot as the rail tiles. One token block: `Data.UI.Theme.GroupTabs`.
- The upgrade screen has no title bar, only its dark top bar with the Coins chip: the pills sit there, left of the
  chip, centred as one row (`Mode = "Dark"`, grey idle pills).
- The rail loses four tiles (Stats, Quests, Boosts, Dice); its unfull last row is centred instead of left-aligned.

## Round 1 (desktop)
`r1_desktop_*.jpg`: Index | Quests, Lucky Spin | Boosts, Upgrades | Dice in the lobby; Index | Stats | Quests in a
run. Every tab works, the tile toggles its window, buys in the Dice tab and on the tree both land after switching.
- Critique: on the tree's top bar the pills and the Coins chip are placed as one centred row (`OnStrip`); the pill
  height there had an operator-precedence bug (`ChipHeight - x or 38`), fixed.
  The Dice tab is a 640 x 480 window centred in the free area under the bar (`UpgradeTree.UI.DiceWindow`), so the
  bar, the pills and CLOSE stay where they are when you switch.

## Round 2 (phone, iPhone 17 Pro landscape)
`r2_phone_*.jpg`. The pills fit every bar on the phone (28 px tall, the same as the windows' other tabs and the X).
- Found: a dark strip stuck out left of the Index window (`r2_phone_index_quests_shadow_bug.jpg`). Every window's
  drop shadow was scaled twice: `UIKit.shadow` copied the panel's on-screen size into offsets inside the phone's
  UIScale (0.74), so the shadow came out 0.74 the size and shifted 23 px left. It now divides by the UIScales above
  it. This was on every window on phones since the shadows were added; desktop runs at scale 1 and never showed it.
- The lobby rail on a phone: 3 + 2 tiles, the second row centred (`r2_phone_lobby_rail.jpg`); the top right has only
  Claim and the gear (one Lucky Spin entry, on the rail).

## Round 3 (phone, in a run) and round 4 (desktop flows)
- `r3_phone_run_index.jpg`, `r3_phone_run_stats.jpg`, `r3_phone_run_quests_shadow_fixed.jpg`: real taps on the
  tile and the pills; the shadow sits under the window.
- `r3_phone_index_dot_no_toast.jpg`: after waves of rolling new items and finishing "Reach wave 15", the only toast
  logged was "Bag full: the weakest item is deleted"; the Index tile has its red dot and Claim counts 2.
- `r3_phone_claim_opens_quests.jpg`: with the daily claimed and a quest waiting, Claim opens the Index window on
  Quests ("Reach wave 15 · CLAIM", "!" on the Quests pill).
- `r4_desktop_spin_spun.jpg` (the wheel turned, "Next spin in 23:59:53"), `r4_desktop_boosts_potion_drunk.jpg`
  (USE: "Luck Potion active!", Luck x2, the timer in the tray), `r4_desktop_coinchip_opens_stats.jpg` (the Coin chip
  opens the Index window on Stats), `r4_desktop_quest_claimed.jpg` (CLAIMED, Coins +1,750, "Quest reward" toast).

## Left as is
- The lobby's Dice pill still walks you to the Dice Shop cave (its pedestals buy and equip there); it never opened a
  menu, and the Upgrade tile's Dice tab is one tap from anywhere.
- The pills are 28 px tall on a phone, like the windows' X and their other tabs. Wider than tall, they were easy to
  hit in the emulator.

## Rebirth tab (2026-12-18)
User ask (2026-12-18): "where do i even rebirth anymore? it should be a tab in upgrades" (D33, D14; TESTING "Rebirth
tab in the Upgrade menu"). The Rebirth tile is gone from the rail. Rebirth is the third pill on the upgrade screen's
top bar (Upgrades | Dice | Rebirth, beside the Coins chip), in the lobby and in runs. Rebirth Stats opens inside the
tab.

**Measured** (`../day-2026-12-17/STUDIO.md` Part 13 item 4):
- Lobby: no Rebirth tile, and the three pills fit beside the Coins chip on desktop. The tab reads "Reach wave 50 solo"
  and "Solo: wave 0/50", with a grey REBIRTH button. Rebirth Stats opens inside the tab and fits.
- After clearing wave 50 solo, `RebirthReady` was set, and the red dot showed on both the Upgrade tile and the Rebirth
  pill. During that run (wave 50 live) the button read "Finish run", greyed. After the clear the run counts as over,
  and it read REBIRTH.

**Round 1 (desktop):**
- `upgrade-three-tabs-desktop-r1.jpg`: lobby, the three pills beside the Coins chip (300), with a gap between them and
  the chip; the tree and its hint line under them.
- `rebirth-tab-lobby-desktop-r1.jpg`: "1x Luck > 1.5x Luck", "1x Coins > 1.5x Coins", the step in gold, the bar
  "Solo: wave 0/50", a grey REBIRTH and the purple Rebirth Stats button. Hovering the pill shows "Rebirth: reset Coins,
  dice and upgrades for a permanent Luck and Coins bonus".
- `rebirth-tab-run-desktop-r1.jpg`: the same tab in a Grasslands run. The step isn't met, so the button is a grey
  REBIRTH, as in the lobby (it reads "Finish run" only once the step is met).
- `rebirth-stats-in-tab-desktop-r1.jpg`: Rebirth Stats inside the tab: its own red title bar and X, the rows Luck,
  Coins, Damage and Health (+0%, Lv. 0, a + button), "Rebirth Points: 0" and Reset.
- **Critique:**
  - The requirement line wrapped "(back" / "to Iron)." and had a double space after "solo". Fixed in 7e66303: the
    step and what resets have their own lines (rounds in `../iron-start/NOTE.md`).
  - The tab's dark box has empty bands above the Luck row and under REBIRTH, so the content floats in the middle of a
    large box. Left as is.
  - Rebirth Stats is a window inside a window: a second frame, a second title bar, and an X next to the screen's own
    CLOSE. Its fifth row is cut by the list's bottom edge (the list scrolls). It fits, so left as is.

**Round 2 (phone, lobby):** `../iron-start/rebirth-tab-phone-r1.jpg` and `rebirth-tab-phone-r2.jpg`.
- The three pills fit beside the Coins chip on the phone and don't touch it.
- Round 1 on the phone: the requirement text was too small to read. 0db12fe made its box taller and its text cap 22 px
  (was 16); round 2 reads. Details in `../iron-start/NOTE.md`.

**Round 3 (in a run, desktop and phone, after clearing wave 50 solo, `RebirthReady` set):**
- Desktop, Grasslands break after wave 76: `upgrade-tile-dot-run-desktop.jpg` (the red "!" on the Upgrade tile),
  `rebirth-dot-run-desktop.jpg` (Upgrades | Dice | Rebirth with the "!" on the Rebirth pill) and
  `rebirth-tab-run-finish-desktop.jpg`: "Reach wave 50 solo to rebirth. / Resets Coins, upgrades and dice (back to
  Iron).", a full green bar "Wave 50 reached solo", a grey "Finish run" and the purple Rebirth Stats button; the pill's
  tooltip reads "Rebirth: reset Coins, dice and upgrades for a permanent Luck and Coins bonus".
- Phone, the break after wave 50: `upgrade-tile-dot-run-phone.jpg`, `rebirth-dot-run-phone.jpg`,
  `rebirth-tab-run-finish-phone.jpg`. The same, at phone size.
- **Critique (phone):** the tab is scaled to fit the window's height (about 0.52 on this phone), so "Finish run" came
  out 114 x 29 px and Rebirth Stats 29 x 29 px, under the 44 px touch rule. The two requirement lines are about 12 px
  each: small but they read.
- **Fix (eb51e24):** on touch screens each button gets an invisible hit area behind it that reaches 44 px on screen
  (`RebirthPanel` touchHit / sizeHits, as the roll gate pill does); the look doesn't change, and a tap on the button
  itself still presses it. Measured on the phone: REBIRTH 114 x 44.5 px, Rebirth Stats 44.5 x 44.5 px. A tap just
  under the visible REBIRTH button showed "Reach wave 50 solo to rebirth" (`rebirth-tab-hit-phone.jpg`, lobby), and a
  tap just under Rebirth Stats opened it.
- **Left:** Rebirth Stats' own + buttons and X are small on a phone too (about 22 px), and its rows are too close
  together for a 44 px area each. That needs a phone layout of its own; it was like this before the tab and isn't
  changed here.
