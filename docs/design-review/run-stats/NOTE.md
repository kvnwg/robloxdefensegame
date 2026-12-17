# Run Stats: Studio check and review (2026-12-17, PC)

The Run Shop is gone and RUN STATS is in its place (CLAUDE D12, D24). Brief: `BRIEF.md`. Studio already had the
batch's scripts from the sync (`RunUpgradeRequest`, `RunUpgrades`, `RunUpgradeService` and `RunShopPanel` gone;
`RunStats`, `RunStatsService` and `RunStatsPanel` there; Main's ORDER lists `RunStatsService`).

## Checks

| # | Check | Result |
|---|---|---|
| 1 | Play, Output, lobby rail | Pass. The server log has only the in-memory saves warning; the client log is clean; no "Infinite yield". The lobby rail shows Rebirth and no Run Shop tile. |
| 2 | No Run Shop left in the scripts | Pass. `RunUpgrade`, `RunShop` and `Run Shop` appear only in comments (ProgressionService:269, RunStatsPanel:1, Data.RunStats:1, RunStatsService:2); `Field Repair` appears nowhere. |
| 3 | Stats tile and toast | Pass. PLAY SOLO: the gold Stats tile tops the rail and Rebirth hides; the toast "Your Coins are kept after the run for Dice and Upgrades. Tap STATS to see this run's numbers." came 6.4 s in. (The bounce wasn't caught in a still.) |
| 4 | Open it two ways; numbers before wave 1 | Pass. The Stats tile and the Coin chip both open it, and a second tap on the chip closes it. Luck x1, Coins 0, "No damage yet", tiles 0, ROLLS 7; BEST PULL Mint Frost Fountain "1 in 65", the item's own odds (Index at x1). |
| 5 | Live numbers | Pass. Kills and damage climbed live while it was open (t+4.5 s: 5 kills, 915 damage; t+7.5 s: 40, 8.4K; t+9 s: 50, 10K). "+100 on the ground"; after walking over the 18 piles, COINS MADE went 30 → 130 and the line became "a minute". |
| 6 | Top 3, in bag, gone | Pass. Thorn Vine Launcher picked up: "in bag"; Spark Coil sold: "gone"; both kept their damage. Placed again, Thorn Vine's record carried on (3,400 → 11,271). |
| 7 | Luck chain and tooltip | Pass. "x2 CHAIN" while an x2 badge waited; the tooltip read "Wooden die x1 / Luck x1 / Luck badges x2: your next roll is at x2 Luck". |
| 8 | Server log matches | Pass. `[RunStats] <player>: Coins made 131 (0 on the ground), kills 50, rolls 7, deaths 0, turret damage 10,000 ... #1 Gale Fan Cannon: damage 6,006, kills 32, Placed / #2 Thorn Vine Launcher: damage 3,400, kills 17, Bag / #3 Spark Coil: damage 594, kills 1, Gone`, the same moment as `r1_desktop_luck_tooltip.jpg` (131, 50, 10K, 6.01K / 32, 3.4K / 17, 594 / 1). |
| 9 | Run end | Pass. Kill me: Output clean, the Stats tile hides, DEBUG prints "ended: GameOver", and the time stays at 5:08 across two prints 3 s apart. |
| 10 | Caps without the shop | Pass. 3/3; the 4th turret got "Turret limit reached (3/3). Rebirth for more, or pick one up."; 100/100 health at wave 1. |
| 11 | Checkpoint | Pass. Wave 25 checkpoint, Kill me, CONTINUE: wave 25, the three turrets back, every number from zero, Output clean. **Old checkpoint with Run Shop levels:** the new Studio-only DEBUG action `OldCheckpoint` writes the old shop's levels (TurretDamage 3, FireRate 2, Vitality 2, ExtraTurret 1, FieldRepair 1, RollDiscount 1) into the checkpoint; CONTINUE loaded it at wave 25 with the cap still 3 and nothing in the Output. |
| 12 | Co-op | Not run (needs two Studio clients). |
| 13 | Screenshots, two rounds | Below. |

## Round 1 (desktop 1450 × 772, phone iPhone 17 Pro landscape)

- `r1_desktop_wave0_tile_wrap.jpg`, `r1_desktop_live_wave1.jpg`: **the fifth tile (DEATHS) wrapped onto a second
  row, hidden under BEST PULL**; only its caption peeked out. The grid cells were 1/5 of the row minus 6.4 px, but a
  UDim offset is a whole number, so it became -6: five cells and four gaps came to 604 px in a 602 px row.
  Fix: round the offset up (`-math.ceil(gap * (cols - 1) / cols)`), in the first build and in `layout()`.
  `r1_desktop_tiles_fixed_live.jpg` is the live grid with the fix.
- `r1_desktop_runners_bag_gone.jpg`: a runner line read "593.63 damage · 1 kills". Damage is fractional and
  `NumberFormat.Short` keeps two decimals under 1,000. Fix: numbers under 1,000 round to whole numbers everywhere
  in the panel (tiles, turret card, Coins, the a-minute line), and "1 kill" is singular.
- `r1_desktop_luck_tooltip.jpg`: the tooltip is clear; it covers the Coins card's lower line while it shows, which
  is fine for a hover.
- `r1_phone_top_pill_peeks.jpg`: the window fits the phone and scrolls. **The "Rolling resumes next wave" pill and
  its KEEP ROLLING tag stuck out at the bottom edge**: it rides above the roll bar, and the bar only slides down far
  enough to hide itself. Fix (`RollGateController`): the pill hides while any menu is open (player attribute
  `MenuOpen`).
- `r1_phone_scrolled_tiles.jpg`: five tiles fit in one row on the phone too (the body is 616 px wide there).

## Round 2 (after the fixes, pushed to Studio)

- `final_desktop.jpg`: every row shows without scrolling; five tiles in one row; "640 damage · 4 kills · gone",
  "3.59K damage · 23 kills"; BEST PULL Tesla Teapot "1 in 2,500". The window keeps about 18 px of spare space under
  BEST PULL; left as a margin.
- `final_phone_top.jpg`, `final_phone_turrets.jpg`, `final_phone_tiles_pull.jpg`: no pill under the window; the
  turret card's model, the runners and the tiles read at phone size; captions at 13 px are small but legible with
  their strokes.
- Section 3's points: the sword on the Stats tile reads as "fight numbers" next to the Shop/Dice tiles and is kept;
  the turret model fits its stage; the colour washes keep the cards apart without shouting.

## Left as they are

- After a run ends the Stats tile hides with the run, so the game-over card has no way into the numbers (they stay
  on the server; DEBUG prints them). A STATS button on the game-over card would be a small follow-up.
- `RollService.lua` still has one comment about "the base shop range".
- Balance: without the Run Shop the model's player never clears Desert (`BRIEF.md` section 5); Part L of the batch
  re-tunes it.
