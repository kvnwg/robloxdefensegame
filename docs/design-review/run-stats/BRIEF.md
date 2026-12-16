# Run Shop removed, Run Stats in its place (user requests 2026-12-16)

For the Claude Code session on the PC. The user, word for word:
> the run shop is ridiculously broken. that needs to be removed asap.
> replace runshjop with current stats, like how much ur luck is currently at, how much uve made. ur strongest turret so far in terms of amage done, how many mobs u killed. stuff like that

Both are Open lines in `docs/FIXES.md`. Everything below is built in `src/` and checked with a syntax check and a stub test outside Studio. **Nothing has been seen in Studio yet.** Your job: put it into Studio, run the checks, take the screenshots, and move the two lines to Done with proof.

**Read section 5 before you close the lines.** The balance model counted on the Run Shop. Without it, the model's player can't clear Desert.

## 1. What changed

### Removed (delete these in Studio too)
| Studio object | Was |
|---|---|
| `ReplicatedStorage.Shared.Data.RunUpgrades` (ModuleScript) | the Run Shop's upgrades and prices |
| `ServerScriptService.Services.RunUpgradeService` (ModuleScript) | buying and the levels; Field Repair |
| `StarterPlayer.StarterPlayerScripts.Controllers.RunShopPanel` (ModuleScript) | the RUN SHOP window |
| `ReplicatedStorage.Remotes.RunUpgradeRequest` (RemoteFunction) | its remote (it was a Studio object, not made in code) |
| `RunUpgrade_*` attributes on `ReplicatedStorage.RunState` | only if Studio saved any (they were set while playing) |

Every effect of the Run Shop is gone:

| Upgrade | Where it worked | Now |
|---|---|---|
| Hot Ammo (turret damage) | `TurretService` fire | removed |
| Long Barrels (range) | `TurretService` tick | removed |
| Rapid Fire (fire rate) | `TurretService` tick | removed |
| Vitality (max health) | `CombatService` bonusMult | removed |
| Extra Turret / Extra Wall (caps) | `LuckService:PlaceLimits` | removed: caps are 3 + rebirths again (D4) |
| Fortune Boost (Luck) | `RunUpgradeService` run Luck | removed with the service |
| Coin Magnet (Coins) | `RunPlayerService` kill and wave Coins | removed |
| Roll discount | `RunPlayerService:RollCost` | removed |
| Field Repair | `RunUpgradeService` + `PlacementService:DamagedCount/RepairAll` | removed (both functions deleted). Nothing repairs placed things any more except augments; fallen fortress rooms stay down for the run. |
| Saves | `ProgressionService` checkpoints | no longer saved; old checkpoints still hold `RunUpgrades`, which is ignored |

No augment depended on the Run Shop (only a comment in `Data.Augments` mentioned it).

### New
| From `src/` | What it does |
|---|---|
| `ReplicatedStorage/Shared/Data/RunStats.lua` | Every number of the panel: refresh rate, top-3 turrets, sizes, colours, the five tiles. |
| `ServerScriptService/Services/RunStatsService.lua` | Counts this run's numbers on the server. Each placed turret gets a record; `TurretService` adds the damage that landed (never more than the monster's health left, so no overkill) and the kill on every hit. The record follows the turret when it is moved, falls, or is picked up and placed again (its bag entry keeps `RunStatId`), and it stays after the turret is sold or destroyed. Also counts kills (yours and the team's), bosses, Coins made (everything `RunPlayerService:AddCoins` pays, plus the world-clear bonus), rolls, deaths in a run, wave reached, time, and your best pull (the rarest item by its own odds, as rolls show them). Everything starts from zero when a run starts and stays until the next one. The open panel asks for numbers once a second on the `RunStats` RemoteEvent (made by the server; rate-limited) and gets a snapshot back. DEBUG `RunStats` prints everyone's numbers to the Output. |
| `StarterPlayer/StarterPlayerScripts/Controllers/RunStatsPanel.lua` | The RUN STATS window (see section 3). |

### Changed
| From `src/` | What changed |
|---|---|
| `ServerScriptService/Services/TurretService.lua` | No Run Shop damage, range or fire rate. `hit()` adds the landed damage and the kill to the turret's record (one table add per hit). |
| `ServerScriptService/Services/LuckService.lua` | `PlaceLimits` without Extra Turret / Extra Wall. Comment. |
| `ServerScriptService/Services/CombatService.lua` | No Vitality. |
| `ServerScriptService/Services/RunPlayerService.lua` | No roll discount, no Coin Magnet. |
| `ServerScriptService/Services/PlacementService.lua` | Cap messages say "Rebirth for more" (no "buy Extra Turret"). `DamagedCount` and `RepairAll` deleted. Picked-up and swapped turrets keep `RunStatId` in the bag. |
| `ServerScriptService/Services/ProgressionService.lua` | Checkpoints don't save Run Shop levels and ignore old ones. The world-clear bonus counts in Run Stats. |
| `ServerScriptService/Services/RunManager.lua` | `StartRun` resets Run Stats (where it reset the Run Shop); `StopToIdle` no longer touches it. DEBUG `RunStats`. Comment: roll station. |
| `ServerScriptService/Services/RollService.lua` | Every rolled item (and a Double Roll twin) is offered to Run Stats as a best pull. The co-op toast says ROLL STATION. |
| `ServerScriptService/Services/CoinDropService.lua` | New `GroundTotal(player)`: the gold still lying on the ground. |
| `ServerScriptService/Services/CoopService.lua`, `Wallet.lua` | Comments only. |
| `StarterPlayer/StarterPlayerScripts/Controllers/ProgressMenuController.lua` | The left rail's first tile is now **Stats** (gold, during a run, where the Run Shop tile was; no badge). Coins tooltip and the first-run toast no longer mention the Run Shop. |
| `StarterPlayer/StarterPlayerScripts/Controllers/RollController.lua` | Tapping the Coin chip opens Run Stats (button `OpenRunStats`). |
| `StarterPlayer/StarterPlayerScripts/Controllers/BaseShopController.lua` | The co-op hut is the **ROLL STATION** (billboard, hint texts). Its button reads RUN STATS and opens the panel. |
| `StarterPlayer/StarterPlayerScripts/Controllers/PanelKit.lua` | Header colour for "RUN STATS"; the "RUN SHOP" and "RUN UPGRADES" titles are gone. |
| `StarterPlayer/StarterPlayerScripts/Controllers/DebugController.lua` | `["Run stats"] = { "RunStats" }`. |
| `ReplicatedStorage/Shared/Data/UI.lua` | Tile colour, icon motion and header colour keys `RunShop` → `RunStats`; two loading tips rewritten. |
| `ReplicatedStorage/Shared/Data/GameConfig.lua`, `Worlds.lua`, `Augments.lua` | Comments only. |
| `tools/balance/` (`dump_data.luau`, `model.py`, `sim.py`, `report.py`, `tune.py`) and `docs/design-review/balance/MODEL.md` | The model runs without the Run Shop. The tuning was **not** re-run (section 5). |

## 2. Put into Studio

1. Delete the four objects of "Removed" above.
2. Make the three new ModuleScripts (`Data.RunStats`, `Services.RunStatsService`, `Controllers.RunStatsPanel`) and replace the source of every changed script with the file from `src/`.
3. **`Main.server.lua`** (the main session changes this in `src/`): in `ORDER`, replace `"RunUpgradeService"` with `"RunStatsService"` (same place: after `"CoopService"`, before `"RunManager"`). A deleted service left in `ORDER` makes Main wait for it forever.
4. DEBUG button: copy a button in `StarterGui.DebugPanel.Buttons` (for example `Btn_Toggle night`), name it **`Btn_Run stats`**, text "Run stats". Without it the Output warns "no button Btn_Run stats" after 10 seconds.
5. The co-op hut models `ServerStorage.CoopShops.<style>` (one per world): if a model has a sign that says BASE SHOP, change it to ROLL STATION. The billboard over the counter is made in code and already says ROLL STATION.
6. Back up: regenerate `tools/studio_manifest.txt` (`tools/studio_manifest.luau`), run `python tools/verify_export.py`, commit.

## 3. The panel (plan for the review rounds)

Opened by the gold **Stats** tile at the top of the left rail during a run, by tapping the Coin chip on the roll bar, and in co-op by the RUN STATS button at the roll station. PanelKit window, up to 640 × 540 (other menus 640 × 480) so a desktop shows every row without scrolling; phones scroll.

| Row | Shows |
|---|---|
| header line | world · wave reached · time in the run (· "Co-op, N players"); "Run over" / "World cleared!" after the end |
| LUCK / COINS MADE | two cards with big numbers. Luck: your Luck right now (the roll bar's number), its biggest parts under it ("Gold die x12 · Rebirths x2 · Potions x2"), a pink "x6 CHAIN" pill when Luck badges wait for the next roll; the tooltip lists every part. Coins: what this run paid you, "+N on the ground" while gold lies uncollected (else Coins a minute). |
| STRONGEST TURRET | the turret with the most damage this run: its 3D model on a stage in its tier colour (the bag's stage), mutation chip, IN BAG / GONE chip, name in tier colours, tier and role, damage (with its share of all your damage) and kills. Beside it: NEXT STRONGEST, #2 and #3 (below it in narrow windows). One ViewportFrame only, rebuilt only when #1 changes. |
| tiles | KILLS · BOSSES · DAMAGE · ROLLS · DEATHS (co-op: "KILLS · TEAM N", "DAMAGE · TEAM N") |
| BEST PULL | your rarest roll: name in tier colours, tier · role · mutation, and its own "1 in N" (at no Luck, as rolls show odds) |

Things to judge in the screenshots: the sword icon on the Stats tile (the icon set has no chart; Trophy is Quests'); the tile captions at 13 px on a phone; that the 3D model fits its stage; that nothing overflows at 640 × 540 on desktop; the colour washes on the cards.

## 4. Checks

1. **Start:** Play. The Output has no error and no "Infinite yield" on `RunStats` or `RunUpgradeRequest`. The lobby's left rail has no Run Shop tile.
2. **No Run Shop anywhere:** search all scripts in Studio (Ctrl+Shift+F) for `RunUpgrade`, `RunShop`, `Run Shop` and `Field Repair`. Only comments remain (`RunStatsService`, `RunStatsPanel`, `Data.RunStats`, `ProgressionService` "older checkpoints also hold RunUpgrades").
3. **Tile and toast:** PLAY SOLO. A gold **Stats** tile tops the left rail (Rebirth is hidden). After a few seconds a toast: "Your Coins are kept after the run for Dice and Upgrades. Tap STATS to see this run's numbers." The Stats tile bounces.
4. **Open it three ways:** the Stats tile, then the Coin chip on the roll bar (each tap toggles it). Before wave 1: Luck equals the roll bar's Luck chip, Coins 0, "No damage yet", tiles 0. Auto Roll runs: ROLLS counts up and BEST PULL shows the rarest item with the same "1 in N" as its Index entry at x1 Luck.
5. **Live numbers:** place a turret, START WAVE 1, keep the panel open. KILLS and DAMAGE climb about once a second; the strongest turret card shows its model, name in tier colours, damage, kills. Leave gold on the ground: COINS MADE shows "+N on the ground"; walk over it: the number moves into COINS MADE.
6. **Top 3:** place three turrets. #2 and #3 appear under NEXT STRONGEST. Pick one up: "in bag" (or IN BAG on the big card). Sell it: "gone", its damage stays.
7. **Luck:** when a Luck badge (x2 ...) waits in the roll slot, the Luck card shows "x2 CHAIN". Hover the Luck card: the tooltip lists die, upgrades, rebirths, Index, potions, augments and "your next roll is at xN Luck".
8. **Server log matches:** press DEBUG **Run stats** (or from the client command bar `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("RunStats")`). The Output prints `[RunStats] ...` lines: the run, then per player Luck and its parts, Coins made and gold on the ground, kills, rolls, deaths, turret damage, best pull, and the top turrets. Every number matches the panel (the panel rounds: 12,345 shows as 12.3K). Save the log and the screenshot of the panel taken at the same moment.
9. **Run end:** DEBUG Kill me. The Output stays clean; the Stats tile hides with the run (the game-over screen has no way into the panel). DEBUG Run stats still prints the ended run ("ended: GameOver", time frozen). PLAY AGAIN: every number starts from zero.
10. **Caps and health without the shop:** the cap reads Turrets 0/3 · Structures 0/3 with no rebirths; a 4th turret says "Turret limit reached (3/3). Rebirth for more, or pick one up." In Grasslands the wave card shows 100 max health at wave 1 with no Health upgrades.
11. **Checkpoints:** reach wave 25 (DEBUG +5 waves), DEBUG Kill me, CONTINUE: the run comes back, Output clean. **Old checkpoint with Run Shop levels:** only possible on the published place with Studio access to API services and a profile that saved a checkpoint before this change (or the live game): CONTINUE it, the Output stays clean. Turrets placed thanks to Extra Turret come back placed even over the cap (nothing breaks; the player can't place more until they pick some up).
12. **Co-op** (Test > Clients and Servers, 2 players, a party from PLAY > WITH OTHERS): the hut's billboard says ROLL STATION; away from it the hint says "Roll at the ROLL STATION"; near it a RUN STATS button above the roll bar opens the panel. The header ends "Co-op, 2 players"; the KILLS and DAMAGE captions show the team's totals; the Luck card shows "Co-op start xN".
13. **Screenshots:** the panel open mid-run with real numbers (a few turrets, kills, a Luck chain if you can), at desktop size and at phone size (Device emulator, a landscape phone). At least two review rounds: critique each round honestly (section 3's list), fix, screenshot again. Save them in `docs/design-review/run-stats/` (`desktop-r1.png`, `phone-r1.png`, `desktop-r2.png`, ...) with a `NOTE.md`: what each round changed and why.

## 5. Balance: the Run Shop was a big part of the player's power

The balance model's reference player spent 30% of each run's Coins in the Run Shop. By the Desert clear it had 2 extra turrets (7 instead of 5), turret damage x2.8, fire rate x2.0, Luck x2.6 and +170% kill Coins: about 8 times the turret damage per second of a player without it. The tuned numbers (D20) assumed all of that.

With the shop gone (same data, `python3 tools/balance/sim.py`, no tuning):

| | with the Run Shop | without it |
|---|---|---|
| 1st rebirth (wave 50) | 0.25 h | 0.27 h |
| 2nd rebirth (Grasslands clear) | 0.67 h | 0.78 h |
| 3rd rebirth (Desert clear) | 6.48 h | **never**: after 80 h the player is stuck at Desert wave 98 |

So Desert and later worlds need a re-tune before they are playable. The tools now model the game without the shop; re-run the tuner (`docs/design-review/balance/MODEL.md` has the commands) and apply its numbers. `REPORT.md` and `out/data.json` still show the game with the Run Shop until then.

## 6. For docs/TESTING.md

- **Replace** the section "One currency: Coins and the Run Shop (D12, D17)" steps 2, 3, 5, 6, 8 and 9:
  - 2. PLAY SOLO. The bottom-left Coins hide; the roll bar's Coin chip shows the same number. A gold **Stats** tile sits at the top of the left rail, where Rebirth was. After a few seconds a toast says Coins are kept for Dice and Upgrades.
  - 3. (gone: there is no Run Shop.)
  - 5. (gone.)
  - 6. At game over or back in the lobby the Stats tile goes away, Rebirth returns and the bottom-left Coins show your new total.
  - 8. With a checkpoint (wave 25), CONTINUE restores the wave, bag and placed things; your Coins stay as they are now.
  - 9. Co-op (2 players): each player has their own Coins and both get the full kill Coins.
  Rename the section "One currency: Coins (D17)".
- Line "Solo runs have no BASE SHOP stall" (Grasslands map steps), the Auto Roll step, the co-op steps of the rolling section and the PLAY menu step: BASE SHOP → ROLL STATION.
- "CONTINUE FROM WAVE 25 ... and Run Shop levels": drop "and Run Shop levels".
- "In a solo run, the gold Run Shop tile ... (buy Vitality ...)": replace with "In a run, the gold Stats tile in the left rail (or a tap on the Coin chip) opens RUN STATS."
- Co-op step "the BASE SHOP button opens the RUN SHOP, paid from the shared pile": "the RUN STATS button at the ROLL STATION opens Run Stats".
- Falling stacks, new structures and fortress steps: drop "Buy Extra Wall in the Run Shop if the structure cap stops you" (place at most 3 structures, or pick one up first). Drop the two Field Repair steps (platform tag: "Field Repair ... hides again"; fortress: "Field Repair with a room down"): nothing repairs placed things any more.
- Sword icon: drop "The Run Shop's Hot Ammo row shows the same sword."
- Sell unused step 6 ("Buy Extra Turret in the Run Shop"): drop it.
- Left menu icon motion: "Shop / Dice / Boosts / Run Shop take turns" → "Shop / Dice / Boosts / Stats take turns".
- **Add** a section "Run Stats (2026-12-16)" with checks 3–9 and 12 of section 4.

## 7. For docs/BUILT.md

- Reward swell line: "power-up (boost, Run Shop, PLAY SOLO)" → "power-up (boost, PLAY SOLO)".
- Left menu icon motion: "Run Shop hop" → "Stats hop".
- **Add:** "**Run Stats panel** (2026-12-16, in the place of the removed Run Shop; review `docs/design-review/run-stats/`): `Services.RunStatsService` counts this run's numbers (turret records keyed by the bag entry's `RunStatId`, landed damage and kills added in `TurretService` hit(); kills, bosses, Coins made, rolls, deaths, wave, time, best pull by base odds); reset by `RunManager:StartRun`, kept until the next run. Remote `RunStats` (RemoteEvent, made by the server): the open panel sends "Get" every `Data.RunStats.RefreshSeconds`, the server answers with a snapshot (rate limit `MinRequestGap`). Client `Controllers.RunStatsPanel` (PanelKit, max 640 × 540): LUCK / COINS MADE cards, STRONGEST TURRET with one `UIKit.modelIcon` and #2–#3, five tiles, BEST PULL. Opened by the left rail's Stats tile (in a run), the Coin chip and the co-op ROLL STATION button. DEBUG `RunStats` prints every player's numbers. Tuning: `Data.RunStats`."
- **Add** a line where the Run Shop was described (if any): "Run Shop removed 2026-12-16 (user: 'ridiculously broken'): `Data.RunUpgrades`, `RunUpgradeService`, `RunShopPanel`, `Remotes.RunUpgradeRequest`, Field Repair (`PlacementService:DamagedCount/RepairAll`) are gone."

## 8. For CLAUDE.md

- **D12:** replace the section body with: "**Removed 2026-12-16** (user: 'the run shop is ridiculously broken. that needs to be removed asap'). The Run Shop, its tile, the Coin-chip shortcut, the co-op terminal button, all its upgrades (Hot Ammo, Rapid Fire, Long Barrels, Vitality, Field Repair, Extra Turret, Extra Wall, Fortune Boost, Coin Magnet, the roll discount) and their saves are gone. Old checkpoints still hold `RunUpgrades`; it is ignored. Its place in the left rail and on the Coin chip is Run Stats (D22)."
- **D17:** "Spent on: Dice (Dice Shop and lobby pedestals), the Upgrade tree, and rolls if `RollCost` is ever above 0." Coin multiplier: drop "and the Run Shop's Coin Magnet". Drop the "Run Shop prices" line.
- **D5:** "Coins in co-op": drop "Run Shop levels are still shared by the run; the player who buys one pays for it at the base terminal. In solo, the Run Shop opens anywhere." The terminal bullet: "**Co-op roll station (the base terminal, was the base shop):** a small chunky wooden hut ... (unchanged) ... Co-op players roll only near it (D3). A ROLL STATION billboard sits over its counter; near it a RUN STATS button above the roll bar opens Run Stats (`BaseShopController`)." Same rename in D3 ("go to the ROLL STATION") and in the Map rules ("Co-op roll station").
- **D3a:** "Coins are spent on run upgrades" → "Coins are spent on Dice and the upgrade tree".
- **D6:** checkpoints save "wave, items, placed structures, augments" (no Run Shop levels).
- **D7:** Health bonuses: drop `run upgrade "Vitality"`.
- **D19:** "Field Repair raises fallen rooms again" → "fallen rooms stay down for the rest of the run (Field Repair went with the Run Shop)"; drop "Field Repair" from the "health bars, tags, Field Repair and checkpoints" list.
- "Where these land": drop `RunUpgrades` from Phase 1.
- **New D22. Run Stats (user request 2026-12-16, review `docs/design-review/run-stats/`):** "'replace runshop with current stats, like how much ur luck is currently at, how much uve made. ur strongest turret so far in terms of damage done, how many mobs u killed'. The RUN STATS window shows this run's numbers, live while it is open: your Luck right now (its parts in the tooltip, and the chain of Luck badges waiting), Coins made (and gold still on the ground), your strongest turret by damage done (3D model, tier, mutation, damage, kills, and the next two), kills (co-op: and the team's), bosses, total turret damage, rolls, deaths, wave reached, time, and your best pull with its own '1 in N'. The server counts everything (`RunStatsService`; turret damage is the damage that landed, no overkill, and a turret keeps its numbers when moved, picked up, sold or destroyed). Numbers start from zero when a run starts. Opened by the gold Stats tile at the top of the left rail during a run, the Coin chip, and the co-op ROLL STATION. DEBUG `RunStats` prints them to the Output. Tuning: `Data.RunStats`."

## 9. Not done, or unsure

- Nothing was seen in Studio: no screenshots, no playtest log (checks 1–13).
- After a run ends the Stats tile hides with the run, as the Run Shop tile did, so the game-over screen has no way into the numbers (they stay on the server until the next run; DEBUG prints them). A STATS button on the game-over card would be a small follow-up.
- `RollService.lua` still has one comment saying "the base shop range" (the auto-roll loop). Left alone because the roll-gating work edits that loop.
- The balance re-tune (section 5).
