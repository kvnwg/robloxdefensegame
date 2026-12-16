# Upgrades screen and the Magnet branch: put it into Studio and check it (user requests 2026-12-16)

For the Claude Code session on the PC. A cloud session built this in `src/`; nothing here has been seen in Studio yet.
The user, word for word (four Open lines in `docs/FIXES.md`):
> add upgrade for magnet - which is the pick up area for coins
> i should be able to drag the upgrade screen to move it
> also the upgrade screen is wonky and doesnt always work when i double click
> and also its not aligned

Your job: put the scripts into Studio, run the checks below, take the screenshots, do at least two review rounds on
the look, and move the four lines to Done with proof (screenshot paths and Output lines).

**Already tried outside Studio** (a test script ran the new panel's code with stand-ins for Roblox; nothing drawn):
10 quick double clicks gave 10 buys; a fast chain on one branch, a slow (0.8 s) and a wobbly double click, a double
tap, a one-finger drag, a pinch, the gamepad stick, A and B, two "Slow down" answers (tried again, then ok) and a
refusal (put back, bought on the next try) all worked, with both ways Roblox might measure positions. It can't show
how the screen looks or prove Roblox's real input numbers: that is what the checks below are for.

## 1. What changed

| File in `src/` | What it does now |
|---|---|
| `ReplicatedStorage/Shared/Data/UpgradeTree.lua` | **New Magnet branch** (6 hexes, after Sell I, in the free row just above the Sell branch): each hex adds studs to the radius that picks up your gold: 9 → 12, 15, 18, 22, 26, 30 studs; prices 150, 1K, 7K, 45K, 300K, 2M Coins. Walkspeed uses the lightning icon (`Speed`) instead of a shoe emoji. The `UI` block is new: the opening fit (`Fit`), dragging (`TapSlop`, `Inertia`, `GlideMax`, `GlideStop`, `PanSlack`), gamepad speeds, `RoomDelay`, buying (`BuyGap`, `BuyRetries`), the hex face layout (`Face`), the top bar, CLOSE and the card (`Bar`, `CloseSize`, `CloseBottom`, `Card`, `TouchMinScale`), and two new colours (`Selected` outline, `BoughtValue`). `ZoomStart` and `PanMargin` are gone (nothing else read them). |
| `ReplicatedStorage/Shared/Data/Icons.lua` | `Magnet` (the tornado pulling leaves in: the pack has no magnet; it is also the Reroll picture) and `Speed` (the lightning, also FireRate). |
| `ServerScriptService/Services/CoinDropService.lua` | Your gold pickup radius = `Data.CoinDrops.PickupRadius` (9) + your Magnet total (`LuckService:UpgradeValue(player, "Magnet")`), read again at most once a second. Player attribute `GoldPickupRadius` shows it; the Output prints `[CoinDrops] <name> gold pickup radius N studs (Magnet +M)` whenever it changes. In co-op it is always 9: co-op ignores personal upgrades (D5) and the presets have no Magnet. New DEBUG helper `DebugRing` (below). `Drop` returns the new pile. |
| `ServerScriptService/Services/RunManager.lua` | DEBUG commands `SetUpgrade` ("Magnet 3" = own the first 3 Magnet hexes, "All 0" = every branch back to 0) and `GoldRing`. |
| `StarterPlayer/StarterPlayerScripts/Controllers/DebugController.lua` | Six buttons for those (below). |
| `StarterPlayer/StarterPlayerScripts/Controllers/UpgradesPanel.lua` | **Rewritten.** Details in section 5. |

`LuckService` was not changed (another builder is changing it); CoinDropService only calls its `UpgradeValue`.
The Run Shop was not touched (it is being removed by another builder).

## 2. Put it into Studio

1. Sync as usual (back up Studio first, pull, `python tools/verify_export.py`): the six files above show as MISMATCH.
2. Replace each script's source with the file from `src/` (same paths, Rojo naming).
3. In `StarterGui.DebugPanel.Buttons`, add six TextButtons like the others (copy `Btn_+1K coins` and rename):
   `Btn_+1M coins`, `Btn_Reset upgrades`, `Btn_Magnet 0`, `Btn_Magnet 3`, `Btn_Magnet 6`, `Btn_Gold ring`.
   (DebugController warns `no button Btn_...` in the Output for any it can't find.)
4. Play once; fix anything red in the Output before the checks.

The tree's full-screen dim covers the DEBUG panel and takes its clicks: **close the tree before pressing a DEBUG
button**, then open it again.

## 3. Checks

Write what you saw in `docs/design-review/upgrades-screen/NOTE.md` (screenshots, Output lines, your critique).
Screenshots go in `docs/design-review/upgrades-screen/`. Do every look check at **desktop size and phone size**
(Device emulator, a landscape phone such as iPhone 14, 844 x 390).

### 3a. Magnet (the pickup radius)

1. Close the tree, press `Btn_Reset upgrades`, then `Btn_+1M coins`. Open Upgrades.
   **Expect:** Magnet is a "?" next to Sell I (left of the Coins branch). Buy Sell I: the Magnet hex next to it turns
   grey with a coin and "150". Buy it: blue, "+3". Screenshot `magnet-branch.png` with its card open.
2. Start a solo run (Grasslands) and stand still on the flat plaza.
3. `Btn_Magnet 0`, wait 2 s, `Btn_Gold ring`. **Expect** in the Output:
   `[CoinDrops] <you> gold ring around <you>: piles at 10-31 studs, pickup radius 9 studs` and **no** "picked up"
   lines (the nearest pile is 10 studs away).
4. `Btn_Magnet 3`, wait 2 s, `Btn_Gold ring` (each ring clears the last one). **Expect:** radius 18; the piles at 10,
   13 and 16 studs fly into you at once; three lines `picked up the ring pile at 10/13/16 studs (radius 18)`.
5. `Btn_Magnet 6`, wait 2 s, `Btn_Gold ring`. **Expect:** radius 30; seven pickups (10 to 28 studs); the pile at 31
   stays on the ground.
6. Select your Player in the Explorer (server view): attribute `GoldPickupRadius` = 30.
7. Screenshot `magnet-ring.png` right after step 5 (gold flying in from far away), desktop and phone.
8. Co-op (only if you can run a 2-player local server): the radius log says 9 whatever your Magnet is.

Proof for the Magnet line: the Output lines of steps 3–5 (the radius per level) and the two screenshots.

### 3b. Double clicks (the "wonky, doesn't always work" line)

Every tap and buy prints an `[Upgrades]` line in Studio. Keep the Output open.

1. Close the tree, `Btn_Reset upgrades`, `Btn_+1M coins`, open Upgrades.
2. The first two presses print `[Upgrades] pointer check: pointer x,y input.Position x,y tree corner x,y top bar
   inset N`. **Write the line down** in NOTE.md (it shows how Roblox measures positions in this kind of gui; see
   section 6).
3. Double-click 10 grey hexes in a row, quickly (any branches; follow each branch outwards). **Expect for each:**
   ```
   [Upgrades] click on Luck:1 (next) -> card
   [Upgrades] click on Luck:1 (next, card open) -> buy
   [Upgrades] buy Luck 1 (150 Coins) -> shown bought, sent to the server
   [Upgrades] buy Luck 1 -> ok (0.05 s)
   ```
   10 of 10, every time: the hex flips to blue with a white flash and sparkles **on the second click** (not when the
   server answers), the next hex of the branch appears at once, and the Coins chip drops at once.
4. Fast chain: double-click Luck II, III and IV as fast as you can (6 clicks in about 2 s). **Expect:** three buys in
   order, three `-> ok` lines, no `refused`. If you see `server busy, trying again`, that is fine: it must still end
   in `ok`.
5. Double-click a "?" hex: **expect** the card says "Buy <hex> first", nothing is bought.
6. Buy along one branch until a grey hex shows its price in red (you can't pay it; with 1M Coins that is Luck VII at
   4M), then double-click it. **Expect** a shake, the error sound and "Not enough Coins" in red on the card, and
   `-> not enough Coins` in the Output; nothing is sent.
7. Click a hex and then the BUY button: bought the same way.
8. Click a bought hex twice: **expect** `-> card` lines only (it shows OWNED), never a second buy.

Proof for the line: the 10 double-click logs (copy them into NOTE.md) and the counts (10 of 10).

### 3c. Dragging

1. Desktop: press anywhere on the tree (on a hex or between hexes) and drag. **Expect:** the tree follows the
   pointer 1:1 once it has moved 6 px (no jump). Let go while moving: it glides on and slows to a stop
   (`[Upgrades] drag N px -> glides on at M px/s`). Hold still before letting go: it stops at once (glide 0).
2. Drag hard towards each edge: the tree stops so it never leaves more than about 80 px of empty space past the area
   between the Coins bar and CLOSE. A small tree (fresh profile, big screen) can only move a little around the
   middle.
3. A click that moves under 6 px still selects a hex. A slow click (hold 2 s, no movement) still selects.
4. The mouse wheel zooms around the pointer (0.45x to 1.6x).
5. Phone (Device emulator): drag with the mouse acts as one finger: same as 1 and 3 (12 px allowance). Pinch zoom
   can't be done in the emulator: try it on a real phone after publishing, or mark it as not checked.
6. Gamepad (only if one is plugged in): either stick moves the tree, RT/LT zoom, the white ring in the middle marks
   the hex A picks; A on a grey hex shows it, A again buys; B closes. Otherwise write "no gamepad, not checked".
7. Screenshots `drag-before.png` and `drag-after.png` (desktop) and `phone-drag-before.png` / `phone-drag-after.png`.

### 3d. Alignment and look (at least two review rounds)

Screenshots, desktop and phone each (prefix `phone-` for phone):
- `01-fresh.png`: fresh profile (`Btn_Reset upgrades`), nothing selected.
- `02-card-right.png`: a grey hex on the left half selected (card bottom-right); `03-card-left.png`: one on the right
  half (card bottom-left).
- `04-mid.png`: about 20 hexes bought, mouse hovering a hex.
- `05-locked-card.png`: a "?" hex selected.
- `06-start-card.png`: the gold Start hex selected.

What to look at (compare with the old `docs/design-review/coins-merge/04-round1-upgrade-tree.jpg`):
- Every hex face: icon, name and bottom line on the hex's middle line; **all branch names the same text size**; the
  coin + price group centred under the name; nothing touching the hex's edge; bought hexes show their value
  ("+25%", "+3"), grey ones their price (green if you can pay, red if not, gently pulsing when green).
- The opening view: centred between the Coins bar and CLOSE. On a big screen a fresh tree fits whole; when it doesn't,
  the grey hexes you can buy next are in the middle, at a zoom where text stays readable (at least 0.8x, 0.85x on
  touch).
- The selected hex has a gold outline and sits on top; the hovered one grows a little.
- The card: docked in a bottom corner on the side away from the hex, never over the tapped hex, above CLOSE if they
  would meet; title, description (up to two lines), effect, small line, price well + BUY (or OWNED). Same style as
  the other menus.
- Phone: Coins bar and CLOSE inside the safe area (not under the notch); BUY and CLOSE at least 44 px tall; hint text
  readable.
- The Magnet (tornado) and Walkspeed (lightning) icons: do they read at hex size next to the others? If not, pick
  better ones from `Data/Icons.lua` and note why.

Tuning lives in `Data/UpgradeTree.lua` `UI` (`Face` for the hex face, `Card`, `Bar`, `Fit`, `Colors`): adjust there,
not in the panel. Write each round's critique and what you changed in NOTE.md, then screenshot again.

## 4. For docs/TESTING.md

Add under the upgrade tree:

> **Upgrades screen (drag, taps, card) and the Magnet branch** (2026-12-16)
> 1. Open Upgrades. Drag the tree with the mouse (or a finger): it follows the pointer and glides on when let go while
>    moving; it can't be dragged away. Wheel or pinch zooms.
> 2. Click a hex: its card opens in a bottom corner, away from the hex. Click it again (or BUY): it turns blue at once,
>    the next hex appears, the Coins chip drops. The Output (Studio) shows `[Upgrades]` lines for every tap and buy.
> 3. Double-click 10 hexes in a row: 10 buys, each with `-> ok`.
> 4. Magnet: DEBUG `Magnet 0/3/6` then `Gold ring` in a solo run, standing still: the Output shows the radius (9 / 18
>    / 30 studs) and which ring piles were picked up (none / 10–16 / 10–28 studs).

## 5. For docs/BUILT.md

> **Upgrades screen** (`Controllers/UpgradesPanel`, rewritten 2026-12-16; tuning `Data.UpgradeTree.UI`). A full-screen
> hex tree over a dimmed, blurred game. Hex faces use one layout (`UI.Face`): icon, branch name (one text size for
> every name, the biggest that fits the longest name), and a bottom line (coin + price, or the hex's value).
> - **View:** pointers are read in screen px (mouse location, or touch position + the top bar inset), the same space
>   as the full-screen gui, so a tap lands on the hex under it. On every open the tree is fitted between the Coins bar
>   and CLOSE (`UI.Fit`) and centred; if it doesn't fit at a readable zoom, the next hexes are centred.
> - **Drag:** 1:1 after `TapSlop` px (6 mouse, 12 touch); a fling glides (`Inertia`, `GlideMax`, `GlideStop`); the tree
>   can't leave more than `PanSlack` px of empty space past the free area. Wheel and pinch zoom around the pointer.
>   Gamepad: sticks move, triggers zoom, A taps the hex under the ring, B closes (ContextActionService, bound only
>   while open).
> - **Taps:** a tap shows the hex's card; a tap on the shown grey hex (so a double click) or BUY buys it. The card is
>   docked bottom-left or bottom-right, away from the hex; if the hex would still sit under it, the tree slides up
>   after `RoomDelay` (never between the two clicks of a double click).
> - **Buying:** a buy shows at once (blue flip, flash, sparkles, next hex, Coins chip) and is sent to the server one
>   request at a time, `BuyGap` s apart; "Slow down" answers are retried (`BuyRetries`); a refusal puts the hex back
>   and the card says why. The buy sound comes from AudioController when the profile update arrives.
> - Studio logs: `[Upgrades] ...` for taps, buys, drags and the first two pointer positions.
>
> **Magnet** (upgrade branch, 2026-12-16): `CoinDropService:PickupRadius(player)` = `CoinDrops.PickupRadius` + the
> Magnet total (9 → 30 studs), player attribute `GoldPickupRadius`. Solo only (co-op presets have no Magnet). DEBUG
> `SetUpgrade` ("Magnet 3", "All 0") and `GoldRing` (8 single Coins 10–31 studs around you; each pickup logs its
> distance).

## 6. For CLAUDE.md

Add to **D21** (gold on the ground):

> - **Magnet** (user request 2026-12-16, "add upgrade for magnet - which is the pick up area for coins"): an upgrade
>   tree branch after Sell I; each hex widens your pickup radius (9 → 12, 15, 18, 22, 26, 30 studs). Solo only, like
>   every upgrade (D5): co-op uses 9.

And a short new decision (or a line under the Design quality bar's UI rules):

> **Upgrades screen controls** (user requests 2026-12-16): the tree drags (mouse, finger, gamepad sticks) and glides;
> a tap shows a hex's card, a second tap on it (a double click) or BUY buys it; buys show at once and go to the server
> one at a time. The tree has no connector lines: a branch is a chain of touching hexes.

**Also worth a note** (from the pointer check in 3b): if the `tree corner` y in the log is negative (minus the top
bar), Roblox measures AbsolutePosition from below the top bar even in IgnoreGuiInset guis; then
`UIKit` tooltips (`showTip` hover check) assume the opposite and may hide or sit off by the top bar. If it is 0,
`CoinFlyController.FlyFrom` is the one that is off. Not part of this job; tell the user which.
