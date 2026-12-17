# Upgrades screen and the Magnet branch: Studio check (2026-12-17, PC)

Batch Part I (`docs/design-review/batch-2026-12-16/BRIEF.md`), checks from `BRIEF.md` here. Studio window 1450 × 772
(desktop) and the Device emulator's iPhone 17 Pro, landscape (phone). Studio held the play window at 15 fps the whole
time (see CLAUDE.md, Performance rules).

## What was wrong and is fixed

| Found | Why | Fix (commit) |
|---|---|---|
| A double click on Roll Speed I's exact middle logged "click on empty space" twice (9 of 10 double clicks bought) | `pick` rounds the axial coordinate with `math.round`; just left of or above a hex's middle in the Start hex's row or column it gives `-0`, and `-0 .. ""` is `"-0"`, so the key `"1,-0"` missed `"1,0"` | `if rx == 0 then rx = 0 end` (same for the row) puts `-0` back to `0`; the empty-space log now names the pointer and the hex it rounded to (c18a967) |
| On the phone a tap on Roll Speed I's middle opened Start's card (one hex to the left) | Touches were read as Position + the top bar inset (0, 58), but on a phone with a notch the gui's corner is the safe area (62, 78), so every tap was read 62 px left and 20 px up | Every pointer (click, touch, hover, wheel) is now the input's `Position` minus the tree's `AbsolutePosition` (c3e3daa). Desktop reads the same as before (801,431 for a click at 801,373) |
| A fling never glided (`glides on at 0 px/s`) | "Still moving when let go" needed a move within 0.06 s; at 15 fps the last move and the release land a frame (0.067 s) apart | The test allows 1.6 frames (smoothed frame time) (9162421). Now 130 px/s on desktop, 66 px/s on the phone; a 0.4 s hold still stops dead |
| Hex names printed through the hint line when the tree was dragged or zoomed under it | The hint had no backing | A dark band behind the Coins bar and hint (`UI.TopScrim`) the tree slides under (9162421) |
| The bottom "?" hex ran into CLOSE; Damage IV's "45K" peeked out beside it | The fresh tree is 593 px tall, the free area 586 px: at the 0.8x minimum it doesn't fit, so the next hexes are centred | The same band under CLOSE (`UI.BottomScrim`) (9a5e1df); the tree now fades under it |
| A level-1 card said "+3 studs pickup range / After: +3 studs pickup range" | The small line repeated the effect | A small line equal to the effect becomes "Level 1 of N" (9162421) |
| The phone's RUN button showed sharp through the tree's dim | The dim is 45% see-through and the blur only softens the 3D world | `SprintController` hides the RUN button while `MenuOpen` (c3e3daa) |

## Checks

### 3a. Magnet

| Step | Result |
|---|---|
| 1 | Magnet is a "?" beside Sell I ("Locked / Buy Sell I first"). After Coins I and Sell I it is grey, 150. Bought: blue, "+3", OWNED; the next hex shows 1K. `buy Magnet 1 (150 Coins) -> ... ok (0.06 s)`. `magnet-branch.jpg` |
| 3 | `gold pickup radius 9 studs (Magnet +0)`; ring at 10–31 studs, radius 9, no pickups |
| 4 | Radius 18: picked up 16, 13, 10 (desktop and again on the phone) |
| 5 | Radius 30: seven pickups 28 … 10; the pile at 31 stays |
| 6 | Server attribute `GoldPickupRadius` = 30 |
| 7 | `magnet-ring-radius18.jpg` (piles left at 19–31), `magnet-ring-radius30.mp4` (desktop video, not reviewed by me: no video tools here), `phone-magnet-ring-radius18.jpg`, `phone-magnet-ring-radius30.jpg` (the gold flying into the player) |
| 8 | Co-op not run (needs a 2-player local server) |

### 3b. Double clicks

| Step | Result |
|---|---|
| 10 quick double clicks (desktop), each 4 px above-left of the hex's middle, through the Start hex's row and column | 10 of 10 `-> ok (0.06 s)`, in order: Roll Speed I–II, Coins I–II, Damage I–II, Luck I–II, Sell I, Magnet I. Coins 1,000,300 → 995,220: spent 5,080 = 80 + 600 + 200 + 1.2K + 250 + 1.5K + 150 + 800 + 150 + 150 exactly (this is also the Part K check) |
| After the pointer change (desktop) | 6 of 6 `-> ok`, Coins down by exactly 1,130 (the six prices) |
| Phone (emulator) | 5 of 5 double taps `-> ok` (Roll Speed I, Luck I, Storage I, Walkspeed I, Coins I) |
| Fast chain Luck III, IV, V | three buys in order, all `-> ok`, nothing refused (`check-fast-chain-luck5.jpg`) |
| "?" hex double click | `(locked) -> card` twice, nothing sent; card "Locked / Buy Wave Bonus I first" (`check-locked-double-click.jpg`) |
| Red price (Luck VII, 4M, 271K owned) | `-> not enough Coins (271K left, costs 4M)`; hex price red, card "Not enough Coins" in red, BUY greyed (`check-red-price-card.jpg`). The shake can't be judged in a still |
| BUY button | `BUY button on Storage:1` → `ok`, Coins down by 150 |
| Owned hex double click | `(bought) -> card` twice, nothing sent |

Pointer check (asked by the BRIEF): `pointer 645,249  input.Position 645,191  tree corner 0,-58  top bar inset 58`
on desktop and `tree corner -62,-78` on the phone. The corner is negative: Roblox measures AbsolutePosition (and
InputObject.Position) from below the top bar, and on a phone from the safe area's corner. So the **UIKit tooltips**
(`showTip`'s hover check) are the ones that assume the opposite and may sit off by the top bar (not
`CoinFlyController.FlyFrom`). Not changed here.

### 3c. Dragging

| Step | Result |
|---|---|
| 1 | Follows the pointer 1:1 after the slop (a 250 px drag moved Start 237 px, no jump). Fling: glides on (after the fix). Hold 0.4 s before letting go: `glides on at 0 px/s` |
| 2 | Hard up: the tree's bottom stops at y 547, CLOSE at 644 (about 80 px of the free area left empty, as `PanSlack` allows). The tree is narrower than the screen, so sideways it stays inside the free area ± 80 px (`axisRange`): 62 px of it past the edge each way |
| 3 | A press that moved 4 px opened Damage III's card; a 2 s press opened Roll Speed III's. Phone: an 8 px move opened Luck II's |
| 4 | Wheel: 0.45x at the bottom, 1.6x at the top; at 1.0x the hex under the pointer stays under it (805,378 for a pointer at 805,377). Near the tree's edge the clamp pulls the tree back, so the hex drifts there |
| 5 | Phone: drag 1:1, fling glides (66 px/s), hold stops. Pinch can't be done in the emulator: **not checked** (try it on a real phone after publishing) |
| 6 | No gamepad, not checked |
| 7 | `drag-before.jpg`, `drag-after.jpg`, `phone-drag-before.jpg`, `phone-drag-after.jpg` |

## Look: review rounds

**Round 1** (`round1-*.jpg`):
- The hint line has no backing: dragged or zoomed under it, hex names print through it (`round1-edge-up-hint-over-hexes.jpg`, `round1-zoom-1.6-hint-over-hexes.jpg`).
- The bottom "?" hex runs into CLOSE.
- A level-1 card repeats its effect in the small line.
- Otherwise:
  - Faces line up: icon, name and bottom line on the middle line, one name size.
  - Prices green or red; bought hexes show their value.
  - Cards dock away from the hex.

**Round 2** (`round2-*.jpg`, after the top band and the level line):
- The hint reads on dark, and hexes under it are dimmed rather than fighting it.
- Cards: right for a left-half hex (02), left for a right-half hex (03), "Level 1 of 8" / "Level 1 of 10".
- Hover grows the hex 5% and raises it (checked: Health `Hover` 1.05, ZIndex 2).
- Locked and Start cards read cleanly (05, 06).
- Left: the bottom hexes still poke out beside CLOSE ("45K" under Damage IV in 04).

**Round 3** (`round3-01-fresh-bottom-band.jpg`, phone shots): with the band under CLOSE the bottom of the tree fades
out above the button.

Phone (`phone-01` … `phone-06`):
- Opens at 0.85x with the touch hint ("Pinch to zoom · Tap a hex").
- Coins bar, CLOSE and the cards sit inside the safe area; CLOSE is 144 × 44 px and BUY about 47 px tall.
- The cards never cover the tapped hex.

Gold "e" in a card title in some shots: that is the label shine (`LabelShine`, from the label-animation pass) caught
mid-sweep, not a bug.

Icons: Walkspeed's lightning reads well. The pack has no magnet. The tornado (`Icons.Magnet`, shared with Reroll) reads
on grey and is a little pale on a bought (blue) hex; kept. A custom magnet PNG would need an upload (the user's call).

## Left as they are

- Roblox's own thumbstick and jump button show faintly through every menu's dim on phones. Hiding TouchGui under a
  menu would touch `ManningHud`, which also changes it, so it is a follow-up for all menus, not this screen.
- On a 1450 × 772 window the fresh tree is 7 px too tall to fit at 0.8x, so the view centres on the next hexes
  instead of fitting the whole tree; the bands make the cut edges look intended.
- Pinch zoom and the gamepad are not checked (emulator, no gamepad); co-op Magnet not run.

## Studio check 2026-12-17: Magnet and Walkspeed 3x

"magnet upgrades should be 3 x stronger, same with speed upgrades"
- **Hex cards:** owned Magnet hexes read +9; the next reads "Magnet IV +12 studs pickup range, After: +39";
  Walkspeed hexes read +3 (`studio_magnet_walkspeed_3x_cards.jpg`).
- **Magnet, all hexes:** the server prints "gold pickup radius 72 studs (Magnet +63)". The DEBUG gold ring's piles
  at 10 to 64 studs flew in; the one at 73 studs stayed.
- **Walkspeed, all hexes:** speed went from 24 to 42 (+18).
- **Co-op:** the 9 studs comes from reading the code (`CoinDropService:PickupRadius` takes no upgrades in co-op);
  not run.
