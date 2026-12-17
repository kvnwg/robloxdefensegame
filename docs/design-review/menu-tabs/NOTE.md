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
