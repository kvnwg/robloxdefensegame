# Rolling only during waves, the First Round Buff and Nonstop Rolling (user requests 2026-12-16)

For the Claude Code session on the PC. The user, word for word:
> also it should only roll when a wave is ongoing. except for the first round. for the first round you can roll up to 20 times without starting the round - called the first round buff. and it ticks down on ur screen from 20 down to zero, put it somewhere not important, like to the left of the claim button. add a purchasable, this should be the most important purchasable that costs 1000 robux, and the upgrade is taht it continues rolling even between rounds

These are four Open lines in `docs/FIXES.md` (the ones quoting "only roll when a wave is ongoing", "first round buff", "ticks down on ur screen" and "most important purchasable"). The cloud session built them in `src/`. **Nothing has been seen in Studio yet.** Your job: put the scripts into Studio, run the checks below, do the review rounds, and move the four lines to Done with their proof.

**How it works, in short:**
- **Rolling waits for waves.** Rolls happen from the moment a wave starts until its last monster dies (new RunState attribute `WaveLive`). In the break between waves they wait.
- **First Round Buff.** Before the first wave of a run, every player gets 20 rolls. A small counter left of the Claim pill counts them down. Unused ones are gone when wave 1 starts.
- **The status pill.** While Auto Roll waits, a dark pill above the roll bar says when rolling resumes. Its gold KEEP ROLLING tag opens the SHOP at the new pass.
- **Nonstop Rolling** (game pass, R$ 1,000). Auto Roll keeps going between waves too. It is the first and biggest card in the SHOP.

The server decides all of this; the client only shows it.

## 1. What changed

| File in `src/` | What it does now |
|---|---|
| `ReplicatedStorage/Shared/Util/RollGate.lua` | **New.** The rules in one place, used by the server and the client. `Check(ctx)` returns ok and why: `Wave` (a wave is fought), `Nonstop` (break, with the pass), `Buff` (before wave 1, buff rolls left), or refused with `BuffUsed`, `Break` or `NoRun`. `Spend(left, why)`: only a `Buff` roll uses one. |
| `ServerScriptService/Services/RollService.lua` | `Roll()` asks the new `CanRoll(player)` first, so every roll path waits for the wave: Auto Roll, `RollRequest` and Jackpots. A Jackpot that was already on its way when the wave ended still finishes. A refused manual roll says why in a toast (at most every `BreakNoteSeconds`); Auto Roll just waits. New: `OpenFirstRoundBuff`, `CloseFirstRoundBuff`, `SetFirstRoundRolls(n)` (debug) and `SetLog(on)` (debug). Each player's buff is counted on the server and sent in the player attribute `FirstRoundRolls` (nil once the buff is closed). A player who joins while the buff is open gets it too. `QueueJackpot` is refused in a break ("Jackpots roll during waves: start the next wave"). During the buff a Jackpot needs 2 buff rolls, its badge and its item, so the buff stays exactly 20 rolls. Roll log lines start with `[RollLog]`. |
| `ServerScriptService/Services/RunManager.lua` | `WaveLive`: set true in `runWave`, false when the wave's last monster dies (`runLoop`), in `endRun`, `StartRun` and `StopToIdle`. Opens the buff in `StartRun`, which covers a checkpoint continue too. Closes it when the first wave starts (`runWave`), in `endRun` and in `StopToIdle`. New DEBUG commands: `TogglePass(key)` (default NonstopRolling, for the player who pressed it), `RollLog()`, `FirstRoundBuff(n)`. |
| `ReplicatedStorage/Shared/Data/GameConfig.lua` | `AutoRoll.FirstRoundRolls = 20`, `AutoRoll.BreakNoteSeconds = 4`, comments. |
| `ReplicatedStorage/Shared/Data/Monetization.lua` | New pass `NonstopRolling` (Id 0, Price 1000, Order 0, Section Featured, `KeepRolling = true`, not Random). New `Monetization.PassHas(owned, field)`. Price labels now have thousands commas ("R$ 1,000", "R$ 2,271"). |
| `ReplicatedStorage/Shared/Data/UI.lua` | New `UI.RollGate` (the counter and the pill), new `UI.Shop.Nonstop` (the hero card), a loading tip, and Nonstop Rolling first in `UI.Hud.Offer.Items`. Double Roll's ribbon changed from "BEST" to "VIP", so the new card is clearly the top one. |
| `StarterPlayer/StarterPlayerScripts/Controllers/RollGateController.lua` | **New.** The counter `HUD.TopRight.FirstRoundBuff` and the pill `RollUI.Bar.RollGateNote`. Loaded by ClientMain like every controller. |
| `StarterPlayer/StarterPlayerScripts/Controllers/ShopPanel.lua` | The NONSTOP ROLLING hero card, the first card of Featured, above Double Roll. |
| `StarterPlayer/StarterPlayerScripts/Controllers/NotifyController.lua` | Toasts drop below anything tagged `ToastAvoid` (the counter) that they would cover. |
| `StarterPlayer/StarterPlayerScripts/Controllers/MonetizationController.lua` | The AUTO button's tooltip says Auto Roll rolls while a wave is fought. |
| `StarterPlayer/StarterPlayerScripts/Controllers/DebugController.lua` | Three new buttons: Nonstop pass, Roll log, Buff 3. |

**What the counter and the pill do**

- **The counter** (`HUD.TopRight.FirstRoundBuff`):
  - **Look:** "FIRST ROUND BUFF" over the Roll gem, a big gold number and "ROLLS".
  - **When it shows:** in the break before the first wave, while the player attribute `FirstRoundRolls` is set and you don't own the pass.
  - **Each roll:** the number punches (1.35 to 1) and flashes white back to gold.
  - **At 0:** the number turns grey and the gem dims.
  - **Where it sits:** left of the Claim pill ("Row" mode) when the roll slot, with one Luck badge beside it, leaves room there. Otherwise ("Under" mode, phones) it sits under the top row, right-aligned, left of the right column.
  - **Others keep clear:** toasts drop below it, and the Double Roll twin card avoids it (it avoids TopRight's children).
- **The pill** (`RollUI.Bar.RollGateNote`):
  - **When it shows:** while Auto Roll is on but waits.
  - **Texts:** "Rolling resumes next wave", "Rolling resumes in 5s" (counting down while AUTO WAVE counts down) or "Rolling resumes at wave 1" (buff used up).
  - **Where it sits:** above the roll bar, the turret hotbar and the co-op BASE SHOP hint, whichever is highest.
  - **KEEP ROLLING tag:** shows while the pass can be bought (its Id is set, or in Studio). The whole pill is then a button: it opens the SHOP scrolled to Nonstop Rolling, outlined in gold (`ShopPanel.Focus`).
  - **Tap target:** at least 44 px tall on touch screens. It grows upward only, so it never covers the hotbar.

**Merge notes.** Other builders changed some of the same files on 2026-12-16:
- The Run Shop removal touches `RunManager.lua` (`StopToIdle`, `StartRun`) and `UI.lua` tips.
- The boost tray work touches `HUDController.lua` and the HUD offer.
- The roll slot fix touches `RevealController.lua`.

If a file has conflicts, keep both changes. Mine are only the lines named in the table above.

The counter repeats RevealController's slot sums to decide Row or Under (`slotRightEdge` in RollGateController). If the roll slot fix changed how the slot is placed, make the same change there.

## 2. Put into Studio

1. Back up anything in Studio that is not in git yet: export, run `python tools/verify_export.py`, commit. Pull the branch with this work and run `python tools/verify_export.py` again. The scripts below show up as MISMATCH lines, and the two new ones as EXTRA (not in Studio); other cloud work can show up there too.
2. **New ModuleScripts:**
   - `ReplicatedStorage.Shared.Util.RollGate`, from `src/ReplicatedStorage/Shared/Util/RollGate.lua`.
   - `StarterPlayer.StarterPlayerScripts.Controllers.RollGateController`, from `src/StarterPlayer/StarterPlayerScripts/Controllers/RollGateController.lua`.
3. **Replace the source** of each changed script in the table in section 1 with the file from `src/` (same paths, Rojo naming).
4. **Debug buttons:** in `StarterGui.DebugPanel.Buttons`, copy an existing button (for example `Btn_Daily day 7`) three times. Name the copies `Btn_Nonstop pass`, `Btn_Roll log` and `Btn_Buff 3`, with Text "Nonstop pass", "Roll log" and "Buff 3". Without them the Output warns "[DebugController] no button Btn_... in StarterGui.DebugPanel" 10 s after joining.
5. **Optional:** set a boolean attribute `RollLog` = true on `Workspace`. The roll log is then on from the first second of the server, so you don't have to press Roll log each playtest. Remove it before publishing.
6. Play once. Fix anything red in the Output before the checks.
7. After the checks, export again and regenerate `tools/studio_manifest.txt` so `verify_export.py` is clean.

## 3. Checks

Each check needs proof for the fix list: a screenshot path or the Output lines.

- **Where proof goes:** save screenshots in `docs/design-review/roll-gating/`, and write a `NOTE.md` there with each review round.
- **Screenshot names:** `r1_...` for the first round, `final_...` for the last.
- **Sizes:** desktop is the normal Studio window. Phone is Test > Device > iPhone.

**The log.** Press DEBUG > **Roll log** (or use the workspace attribute). A fresh solo run should print this (times and names will differ):
```
[RollLog] on: one line per roll, plus wave starts and ends
[RollLog] t=1234.50 First Round Buff open: 20 rolls each
[RollLog] t=1235.90 Player1 roll #1  state=Intermission wave=0 live=false via=Buff buffLeft=19 auto=true
...
[RollLog] t=1263.40 Player1 roll #20  state=Intermission wave=0 live=false via=Buff buffLeft=0 auto=true
(no roll lines until START WAVE 1)
[RollLog] t=1290.00 First Round Buff closed
[RollLog] t=1290.00 wave 1 STARTED (rolling)
[RollLog] t=1290.20 Player1 roll #21  state=Wave wave=1 live=true via=Wave buffLeft=nil auto=true
...
[RollLog] t=1350.70 wave 1 OVER (break: rolling waits)
(no roll lines until START WAVE 2)
[RollLog] t=1371.10 wave 2 STARTED (rolling)
```
- "First Round Buff closed" and "wave 1 STARTED" can print in either order.
- `buffLeft` is what is left after that roll.
- A rare pull pauses Auto Roll for its cutscene, so the gaps vary.

### 3a. Rolling only during waves (fix line "only roll when a wave is ongoing")

1. Roll log on. Press Play, PLAY SOLO, keep Auto Roll on and AUTO WAVE off. Let the buff run out (3b), then press START WAVE 1.
   - **Expected:** the roll lines go on with `via=Wave` within a second of "wave 1 STARTED".
2. Let wave 1 end (or DEBUG > **Kill all**).
   - **Expected:** "wave 1 OVER (break: rolling waits)", then **no roll lines** for the whole break. Wait at least 20 s.
   - **Expected:** a dark pill above the roll bar reads "Rolling resumes next wave".
3. Press START WAVE 2.
   - **Expected:** "wave 2 STARTED (rolling)", the pill pops away, and rolls go on at once.
4. Tick AUTO WAVE and let a wave end.
   - **Expected:** the pill reads "Rolling resumes in 5s" and counts down with the START WAVE button. There are no roll lines until the wave starts.
5. A boss wave (DEBUG > **Next boss**, kill it).
   - **Expected:** no rolls while the augment cards are up.
6. Pause AUTO in a break.
   - **Expected:** the pill hides; nothing rolls.
7. Game over (DEBUG > **Kill me**, let the revive offer run out).
   - **Expected:** the pill and the counter are gone and nothing rolls.

**Proof for the fix line:** the Output lines of steps 1–3 (a wave start, the end, the silent break, the next start).

### 3b. First Round Buff (fix line "first round buff")

1. Roll log on. Press Play, PLAY SOLO, keep Auto Roll on, don't press START WAVE 1.
   - **Expected:** "First Round Buff open: 20 rolls each", then exactly roll #1 to #20 with `via=Buff` (buffLeft 19 down to 0).
   - **Expected:** no roll #21 until START WAVE 1, even after waiting 30 s more.
   - **Expected:** the pill reads "Rolling resumes at wave 1".
2. Press START WAVE 1.
   - **Expected:** "First Round Buff closed" and roll #21 with `via=Wave`.
   - **Expected:** the counter pops away and doesn't come back in later breaks.
3. Press START WAVE 1 early, with buff rolls left.
   - **Expected:** the counter goes away and the left-over rolls are gone. The log shows `via=Wave` from then on.
4. With the Double Roll pass (SHOP TEST grant), a roll that lands an item gives two.
   - **Expected:** the counter still drops by one per roll.
5. Checkpoint: DEBUG > **+5 waves** until wave 25, **Kill all** ("Checkpoint saved at wave 25"), then **Kill me**, then CONTINUE FROM WAVE 25.
   - **Expected:** "First Round Buff open: 20 rolls each" and the counter at 20 again, in the break before wave 26.
6. DEBUG > **Buff 3** in any break.
   - **Expected:** the counter shows 3, three rolls with `via=Buff`, then it waits.
   - The next wave closes it, the same way wave 1 closes the real buff.

**Proof for the fix line:** the Output of step 1 (#1–#20 via=Buff, nothing until START WAVE 1, then via=Wave).

### 3c. The counter (fix line "ticks down on ur screen")

1. Get a still counter at 20: in any run press AUTO (AUTO: OFF), then end the run (DEBUG > **Kill me**, let the revive offer run out) and press PLAY AGAIN.
   - **Expected:** the counter reads 20 and stays there. The AUTO setting is saved, so it stays off.
2. Screenshot it: `r1_chip_desktop_20.png`.
3. Press AUTO, watch it tick, and press AUTO again at about 12: `r1_chip_desktop_12.png`.
4. Let it run to 0: `r1_chip_desktop_0.png`.
5. Repeat all three in Test > Device > iPhone: `r1_chip_phone_20.png`, `_12`, `_0`.
6. **What to look for:**
   - **Desktop:** the counter is on the top row, left of the Claim pill, the same height, 8 px apart, centred on the same line.
   - **Phone:** under the top row, at its right end.
   - **It must never touch:** the roll slot or its first Luck badge (roll until a Luck badge lands), the Double Roll twin card, or a toast. Toasts drop below it.
   - **It must read as secondary:** quieter than Claim, Coins, Roll and health. The number reads at a glance; the caption reads on the phone.
   - **The tick:** a short punch and white flash per roll, not busy.
   - **At 0:** a grey number and a dim gem, until wave 1 starts.
   - **Going away:** it pops away when wave 1 starts. It never shows with the pass.
7. **Tuning, all in `Data.UI.RollGate.Chip`:**
   - Caption too small on the phone: raise `CaptionSize` to 15 and `Width` to 184.
   - Wrong mode: change `AllowBadges` or `Margin`.
   - Spacing: `Gap` and `UnderGap`.
8. At least 2 review rounds: screenshot, write an honest critique in NOTE.md, fix, screenshot again. Save the last set as `final_chip_*`.

**Proof for the fix line:** the desktop and phone screenshots at 20, partway and 0.

### 3d. The status pill (part of "only roll when a wave is ongoing": the roll bar says so)

1. **Desktop screenshots** of the pill:
   - in a break: `r1_pill_desktop_next.png`
   - with AUTO WAVE counting down: `r1_pill_desktop_countdown.png`
   - after the buff ran out before wave 1: `r1_pill_desktop_wave1.png`
2. **Phone screenshots:**
   - `r1_pill_phone_next.png`
   - with the turret hotbar filled (EQUIP BEST): `r1_pill_phone_hotbar.png`
3. **What to look for:**
   - It is one line, centred over the roll bar, above the hotbar cards, and covers nothing.
   - The KEEP ROLLING tag reads as a button.
   - Hover on desktop grows it a little, and a press dips it.
   - It pops in and out (Back easing, about 0.2 s).
4. **Tap the pill.**
   - **Expected:** the SHOP opens scrolled to NONSTOP ROLLING, and the card's outline flashes gold.
   - **On the phone:** a tap a little above the pill also counts (the 44 px tap target); a tap on a hotbar card below it never does.
5. **Co-op** (see 3f), away from the terminal in a break.
   - **Expected:** the pill sits above the "roll at the BASE SHOP" hint.
6. **Tuning:** `Data.UI.RollGate.Status`.
7. At least 2 review rounds, as in 3c. Save the last set as `final_pill_*`.

### 3e. Nonstop Rolling (fix line "most important purchasable")

1. Open the SHOP: `r1_shop_desktop.png`, then on the phone `r1_shop_phone.png`.
   - **Expected:** NONSTOP ROLLING is the first card under "Featured" and the biggest in the shop (192 px tall, Double Roll is 168).
   - **Look:** a sliding rainbow frame, turning rays behind an Auto icon with two Roll gems, the title, "Keep rolling between waves!", four gold perks, a red "MUST HAVE" ribbon and a green price button "(Robux) 1,000".
   - **Double Roll** now carries a "VIP" ribbon.
2. **What to look for:**
   - Nothing clips on the phone: title, perks, ribbon.
   - It is clearly the top offer without making Double Roll look broken.
   - Motion is calm.
   - If the phone is too tight, tune `UI.Shop.Nonstop`: `Height`, `Price`, `Perks`.
3. Press its price button (Studio TEST grant).
   - **Expected:** "Test: pass granted", and the button reads OWNED: `r1_shop_desktop_owned.png`.
4. Close the shop and play a wave with the roll log on.
   - **Expected:** in the break after it, the roll lines go on with `via=Nonstop`.
   - **Expected:** no pill, and no counter in the next run.
5. DEBUG > **Nonstop pass** takes the pass away: "[RunManager] DEBUG pass NonstopRolling OFF for Player1".
   - **Expected:** rolling waits in the breaks again, and the shop shows the price again. Press it again to give the pass back.
6. **HUD offer** (bottom right, if the boost tray work kept it):
   - **Expected:** Nonstop Rolling is the first offer, "R$ 1,000".
   - **Expected:** tapping it opens the shop at the card.
7. At least 2 review rounds for the card. Save the last set as `final_shop_*`.

**Proof for the fix line:** the shop screenshots (desktop and phone), and the Output with `via=Nonstop` in a break. Its real id comes later (section 6).

### 3f. Co-op

Use Test > Clients and Servers with 2 players: one creates a party in PLAY > WITH OTHERS, the other JOINs, the leader presses START.

1. **Expected:** each player has their own counter at 20, and it counts only their own rolls.
2. **Expected:** a player away from the BASE SHOP doesn't roll and keeps their buff rolls (the D3 terminal rule).
3. **Expected:** after wave 1 starts, both counters are gone. In a break neither player rolls.
4. Press **Nonstop pass** on player 1's client only.
   - **Expected:** in a break, only player 1 rolls (`via=Nonstop`, at the terminal).

### 3g. Jackpots

Solo only: in co-op the USE button reads SOLO RUNS ONLY. Buy one Jackpot Spin with its TEST button first.

1. In a break after wave 1, SHOP > Jackpot > USE 1.
   - **Expected:** a toast "Jackpots roll during waves: start the next wave". The spin is kept.
2. During the buff, pause AUTO and press DEBUG > **Buff 3**, then USE 1.
   - **Expected:** the badge, then the item; the counter drops from 3 to 1.
3. Press USE 1 again.
   - **Expected:** "Not enough First Round Buff rolls left: use it when wave 1 starts".
4. Optional: USE 1 during a wave just as its last monster dies.
   - **Expected:** both Jackpot rolls still happen (`via=Jackpot` in the log).
5. The gold x1K button on the roll bar (right of the Luck chip) uses the same server check.
   - **Expected:** in a break it gives the same toast as step 1.

## 4. For docs/TESTING.md

Add this section:

```
### Rolling only during waves, First Round Buff, Nonstop Rolling (2026-12-16)
1. DEBUG > **Roll log** (Output "[RollLog] on"). Press Play, PLAY SOLO, keep Auto Roll on and don't press START WAVE 1. Top right, left of the Claim pill (on a phone: under the top row), a small FIRST ROUND BUFF counter reads 20 and ticks down with each roll. The Output shows roll #1 to #20 with via=Buff, then no more rolls.
2. At 0 the number turns grey. Above the roll bar a dark pill says "Rolling resumes at wave 1" with a gold KEEP ROLLING tag.
3. Press START WAVE 1: the counter and the pill pop away, the Output shows "wave 1 STARTED (rolling)", and rolls go on (via=Wave).
4. When wave 1 ends ("wave 1 OVER (break: rolling waits)") nothing rolls until START WAVE 2. The pill says "Rolling resumes next wave" (with AUTO WAVE: "Rolling resumes in 5s", counting down).
5. Tap the pill: the SHOP opens at NONSTOP ROLLING, the first and biggest card (rainbow frame, 1,000 Robux), outlined in gold. Press its price button (TEST grant in Studio): OWNED. Back in the run, rolling goes on in breaks (via=Nonstop) and the pill is gone. DEBUG > **Nonstop pass** takes it away and gives it back.
6. DEBUG > **Buff 3** in a break: the counter shows 3, three rolls follow, then rolling waits.
7. Jackpots: USE 1 in a break says "Jackpots roll during waves: start the next wave". During the buff a Jackpot uses 2 buff rolls; with 1 left it says "Not enough First Round Buff rolls left".
8. CONTINUE from a checkpoint: the counter starts at 20 again before the first wave.
9. Co-op (2 players): each player has their own counter; rolls only happen at the BASE SHOP; the pass helps only its owner.
10. Test > Device > iPhone: the counter sits under the top row and touches nothing; the pill sits above the turret hotbar.
```

## 5. For docs/BUILT.md

Add this entry under "Built so far" (change "not yet in Studio" once it is):

```
- **Rolling only during waves, First Round Buff, Nonstop Rolling** (2026-12-16; cloud session, not yet in Studio: `docs/design-review/roll-gating/BRIEF.md`):
  - **Rules:** `Shared.Util.RollGate` (`Check(ctx)` → ok, why: Wave / Nonstop / Buff / BuffUsed / Break / NoRun; `Spend`), used by the server and the client.
  - **Wave state:** RunState `WaveLive` (`RunManager`: true from a wave's start until its last monster dies; false in breaks, at the end of a run and in StopToIdle).
  - **Server gate:** `RollService:Roll` asks `CanRoll` first, so Auto Roll, `RollRequest` and Jackpots all wait. A Jackpot already on its way finishes in a break (why "Jackpot"); a refused manual roll gets a toast at most every `AutoRoll.BreakNoteSeconds`.
  - **First Round Buff:** `AutoRoll.FirstRoundRolls` (20) per player, counted on the server, player attribute `FirstRoundRolls` (nil once closed). `OpenFirstRoundBuff` in StartRun (a checkpoint continue too; late joiners get it), `CloseFirstRoundBuff` when the first wave starts or the run ends. A Jackpot in the buff needs 2 buff rolls.
  - **Pass:** `Data.Monetization.GamePasses.NonstopRolling` (R$ 1,000, `KeepRolling`, solo and co-op; `Monetization.PassHas`).
  - **Client:** `Controllers/RollGateController`.
    - The counter `HUD.TopRight.FirstRoundBuff`: Row mode left of Claim when the roll slot plus one Luck badge leaves room, else Under (below the top row, left of RightColumn). Tag `ToastAvoid`: NotifyController drops toasts below it.
    - The pill `RollUI.Bar.RollGateNote`: above the hotbar and the BASE SHOP hint. Its KEEP ROLLING tag opens the SHOP at the pass (`ShopPanel.Focus`). The tap target is 44 px on touch and grows upward only.
    - Tuning: `Data.UI.RollGate`.
  - **SHOP:** the NONSTOP ROLLING hero card is first in Featured (`UI.Shop.Nonstop`); Double Roll's ribbon is now "VIP". It is also first in the HUD offer list. Price labels have thousands commas.
  - **DEBUG:** Nonstop pass (`TogglePass`), Roll log (`RollLog`, "[RollLog]" lines; the workspace attribute `RollLog` = true turns it on at start), Buff 3 (`FirstRoundBuff` n).
```

## 6. For CLAUDE.md

**D3 (Auto Roll).** Replace its first two bullets with:

```
- **Auto Roll is free: on by default, pausable, server-paced (user decision 2026-12-13).** There is no Auto Roll pass or product; the Nonstop Rolling pass below only lets it roll between waves.
- **Rolls happen only during waves** (user requests 2026-12-16, review `docs/design-review/roll-gating/`): from the moment a wave starts until its last monster dies (RunState `WaveLive`), the server rolls for each player once per reveal (`RevealSeconds` + `GameConfig.AutoRoll.GapSeconds`, so Roll Speed and Quick Roll speed it up). In the break between waves it waits. Every roll path asks `RollService:CanRoll` (`Shared.Util.RollGate`); a Jackpot already on its way still finishes.
  - **First Round Buff:** before the first wave of a run (a checkpoint continue too) each player gets `AutoRoll.FirstRoundRolls` (20) rolls. A small FIRST ROUND BUFF counter left of the Claim pill (under the top row on phones) counts them down (player attribute `FirstRoundRolls`). Unused ones are gone when wave 1 starts. A Jackpot during the buff uses 2.
  - **Nonstop Rolling** (game pass, R$ 1,000, the first and biggest card in the SHOP): Auto Roll keeps rolling between waves too, in solo and co-op.
- The AUTO button in the roll bar pauses/resumes it (profile `Settings.AutoRollOn`, player attribute `AutoRollOn`).
```

Keep the "Rare pulls" and "Co-op" bullets as they are.

**D3a.** Add to its first bullet:

```
While rolling waits for a wave, a dark pill above the roll bar says when it resumes ("Rolling resumes next wave" / "in Ns" / "at wave 1"); its gold KEEP ROLLING tag opens the SHOP at Nonstop Rolling (`RollGateController`, `Data.UI.RollGate`).
```

**D15.** Add to the toasts sentence: "They also drop below the First Round Buff counter (tag `ToastAvoid`)."

**Needs the user, Monetization ids.** Add "Nonstop Rolling 1,000" to the front of the game pass list, and add this line:

```
- **Nonstop Rolling pass:** create the game pass "Nonstop Rolling" at 1,000 Robux on the Creator Dashboard after publishing and put its id in `ReplicatedStorage.Shared.Data.Monetization` `GamePasses.NonstopRolling.Id` (0 now: the shop shows a TEST grant in Studio and "Coming soon" live).
```

## 7. Choices the user may want to change

Tell the user about these when you report:

- **Double Roll's ribbon:** it changed from "BEST" to "VIP", so it doesn't compete with "MUST HAVE".
- **Checkpoint continue:** continuing from a checkpoint gives the First Round Buff again. Rolls are free, so the gain is small.
- **Jackpots in a break:** they wait for the next wave, with a toast. One already on its way finishes.
- **The pass in co-op:** it works there too, like 2x Roll Speed. Personal Luck boosts don't count in co-op, but this only changes when rolls happen.
- **Placement of the counter:** "to the left of the claim button" holds on desktop. On phones there is no room left of Claim (the roll slot is there), so it sits just under the Claim row.
