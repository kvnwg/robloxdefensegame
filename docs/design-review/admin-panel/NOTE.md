# Admin panel: Studio check (2026-12-17, D32)

The cloud session built the panel in `src/` (day brief Part 11). This is the check in Studio on PC: desktop, then the
iPhone 17 Pro emulator in landscape, three rounds. Every TESTING "Admin panel" step was run except step 11, which needs
a published game.

## What was checked, and what it showed

| Step | What | Result |
| --- | --- | --- |
| 1 | ADMIN pill under the left rail, the window, five tabs, X | Works in the lobby and in runs, desktop and phone (`r1_desktop_lobby_pill`, `r2_desktop_run_pill`, `r2_phone_run_pill`). The pill hides while a menu is open. |
| 2 | Infinite Coins | ON: the chip reads ∞. With 5 rebirths, bought the Infinity die (30T) and all ten Luck hexes (2.78B): Coins stayed ∞, real balance 300. OFF: 300; buying Stone made it 200. |
| 3 | SET / ADD / chips | 1.5M SET gave 1,500,000; 2,500 ADD gave 1,502,500; +1B chip gave 1,001,502,500; `abc` gave "Type an amount first". |
| 4 | Coins earned by a wave | Grasslands, break before 82: the picker starts at 82, "waves 1-81", 1.11M; SET COINS TO set 1,109,828, the balance model's number to the coin. Volcano Cleared + earlier worlds: 26,927,053,956, as computed. Hand check waves 1 to 5: waves 1 and 2 paid exactly the panel's numbers; waves 3 to 5 paid 7 to 14% more kill gold (a real wave picks monsters at random, the panel uses the average mix). |
| 5 | ITEMS | "thorn" + STRUCTURES + Infinite + Void + x5: "Void Endless Thornwheel x5 in your bag". x10 into a full bag: "Bag full". CLEAR BAG (tap again within 4 s): "Bag cleared (30 items)". A Void The Last Shot: EQUIP BEST showed it at 76.2T DPS, placed, cleared wave 60 and its boss in 6 s. |
| 6 | PROGRESS | Every branch 0, Wooden, 0 rebirths: Luck x1.1 (the extra x1.1 is the Index reward of the sections my rolls had filled), caps 3/3, a wave of Auto Roll gave 8 rolls, all Common and Uncommon. Every branch MAX, Infinity, 5 rebirths: Run Stats Luck = 1e18 (die) x 17.5 (upgrades) x 3.5 (rebirths) x 1.1 (Index), caps 8/5, a wave gave 15 rolls, 12 of them Cosmic. UNLOCK EVERY WORLD: PLAY menu worlds 1-5 open, 6-8 COMING SOON. SET AS NEW PLAYER: 300 Coins, Wooden, 0 rebirths, worlds kept. RESTORE: worlds back to 1 (the state before my first admin change); a second tap says "Nothing to restore". |
| 7 | PLAY | Lobby, Volcano 82, START: Volcano run in the break before 82; once started, wave 82 with Volcano monsters. JUMP TO WAVE 40: boss wave 40. BACK TO LOBBY (tap again): lobby. |
| 8 | God mode, HEAL, KILL ALL, NEXT BOSS | God on before a Volcano wave 82: 25 s in a crowd of up to 209 monsters within 12 studs, health never below full. HEAL: 540 to 720/720. KILL ALL cleared the wave. NEXT BOSS: 40 to 50 to 60. |
| 9 | TOOLS | "Hurt me 25%": 107 to 84.5 (god mode filled it again within 1.5 s). "Pull 1 in 10K": the CATACLYSM. "Drop Luck potion": Luck 1 to 2, the potion in the buff tray. |
| 10 | Not an admin | In Studio with `Data.Admin.Studio` set to false for one playtest (then set back; the module's hash matches the manifest again): no AdminUI at all, and State, SetCoins, Infinite, StartRun and Tool all came back "Admins only"; Coins stayed 300, the server stayed in the lobby; the Output printed `[AdminService] refused <player> (<id>): not an admin (State)` once (throttled). |

Luck 3x (TESTING "Luck hexes 3x"): the Luck I card reads "+60% Luck" at 150 Coins (`r2_desktop_luck1_card_60pct`); buying it
took Luck from 1 to 1.6. Run Stats' upgrade part reads x2.2 at Luck 2 and x17.5 at Luck 10. The hex values are exactly 3x
the old ones (0.20 to 1.20 became 0.60 to 3.60), prices unchanged.

## Critique and fixes

Round 1 (desktop) found three bugs, fixed in `Controllers.AdminController` and rechecked in round 2:

1. **Rows wrapped when a button was hovered.** The Amount row (box, SET, ADD), the ITEMS search row and the CLEAR BAG row
   filled their line to the pixel. A hovered button grows 3% (8% when a gamepad selects it), and the layout then put
   its last button on a new line (`r1_desktop_setcoins_add_wrapped`, `r1_desktop_items_tapagain_wrapped`). Each row
   now leaves 12 px spare (`SLACK`). Round 2: SET hovered is 119.5 px wide and ADD stays on the row
   (`r2_desktop_set_hover_no_wrap`).
2. **Coins by wave was one wave short in a break.** In the break before wave 82, RunState `Wave` is still 81, so the
   picker said 81 and left out wave 81's pay (`r1_desktop_picker_break_bug81`). It now starts at the wave about to
   start (`upcomingWave`, which the PLAY tab's wave picker uses too) (`r2_desktop_picker_break82`).
3. **The ADMIN pill jumped between two spots about 900 times a second.** UIKit's press effect centres a button's
   AnchorPoint (`UIKit.centerPivot`) and shifts later Position writes by half its size, while `placePill` set the
   AnchorPoint back to 0,0 and wrote the corner. Each change set off the other through the pill's own AbsolutePosition
   hook. The pill is now made centre-anchored and only its centre is written: 0 writes a second, also while hovered,
   desktop and phone.

Round 3 (text):

- The ITEMS rows showed the code names of structure kinds ("AxeArch", "LaunchPad"). They now use the name the game's
  cards use (`item.RoleLabel`: "Axe Arch", "Launch Pad").
- "Bag 30/30" showed twice on ITEMS (status line and beside CLEAR BAG). The status line now shows what you can still
  place ("Placed: turrets 0/3 • structures 0/3"); the bag count stays beside CLEAR BAG (`r3_desktop_items_labels`).

Phone (round 2): the window is 735 x 310 in a 750 x 323 safe area and every page scrolls to its last card
(`r2_phone_coins`, `r2_phone_items`, `r2_phone_items_list`, `r2_phone_play`). Rows keep 44 px buttons. Only about two
item rows show at a time on a phone, which is fine for a test tool.

Left as they are:

- The tab icons stick out of their pills a little. That is the same break-out look as the HUD tiles.
- The lock on locked worlds (PLAY) reads more like a small chest than a padlock at phone size. It sits beside the world
  name and says the same thing in words ("locked for you: admins can play it anyway").

## Not checked here

- Step 11, the live start through a teleport, and step 10 with a second account in a live server: both need the
  published game.
