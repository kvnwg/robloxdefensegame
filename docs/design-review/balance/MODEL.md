# How the balance model works

The balance model is a set of Python tools in `tools/balance/`. It reads the game's real data, plays a simulated player from a fresh profile to the end of the game, and tunes the numbers so the game hits targets you set. The results are in `REPORT.md` next to this file.

The user's ask: "a system thats genuinely smart to balance the strength of monsters against the strenght of turrets and how to still make it a challenge where u need to rebirth in order to stay in teh game".

## The parts

| File | What it does |
|---|---|
| `loader.luau` | Loads the game's own modules from `src/ReplicatedStorage` outside Studio with Lune (Roblox types are stubbed). |
| `dump_data.luau` | Runs the game's own data modules (and `ItemCatalog`, which fills in turret stats) and writes `out/data.json`. The model never copies a number by hand. |
| `model.py` | Turns data into numbers: what a roll gives, how strong your best turrets are, how strong a wave is. |
| `sim.py` | The reference player: plays runs, buys dice and upgrades, rebirths. |
| `tune.py` | Changes the tunable numbers until the reference player hits the targets in `targets.json`. Writes `out/tuned.json`. |
| `report.py` | Writes `REPORT.md` and `progress.svg` from the tuned numbers, next to the game as it is now (the data in `out/data.json`). Also works out the Roll Speed prices, the structure damage scale, the last boss's hit on you and the co-op presets (`out/report_extra.json`). |
| `apply.py` | Writes the tuned numbers into the data in `src/`: dice prices and rebirths, each world's monster strength and co-op preset, the Roll Speed prices, `Combat.StructureDamageMult` and `Combat.FinalBossDamageTakenMult`. |
| `spot_check.luau` | Runs the game's own `WaveMath` on the data in `src/` and prints the monster health and hits a Studio playtest should show. |
| `roll_share.py` | What share of rolls lands on turrets and on each structure Kind at a given Luck. Run it before adding items: every new structure dilutes turret rolls. |
| `calibration.json` (optional) | Replaces the model's guessed constants with numbers measured in Studio. |

To run everything again after a data change, from the repo root:

```bash
lune run tools/balance/dump_data.luau > tools/balance/out/data.json
```

```bash
python3 tools/balance/tune.py 8
```

```bash
python3 tools/balance/report.py
```

```bash
python3 tools/balance/apply.py
```

```bash
lune run tools/balance/dump_data.luau > tools/balance/out/data.json
```

```bash
lune run tools/balance/spot_check.luau
```

The tuner takes about 7 minutes, the report about 2. The second dump makes `out/data.json` the applied game, so the next report compares against it. Check it: a simulated player on the applied data with no tuning on top reaches the same rebirth hours as the report (it did on 2026-12-16, after the re-tune for the half-size hordes and the gold on the ground: 0.25, 0.67, 6.48, 13.32, 27.83 h on both). The tuner saves its numbers rounded as `apply.py` writes them, so the report runs exactly the game's numbers: rounding alone (Desert monsters 0.4% weaker) once moved the 3rd rebirth from 7.2 to 6.5 h.

## 1. Rolls

A roll works as `RollMath` does it:
- Items are checked from rarest to most common. Each has a chance of Luck / N.
- Items with N at or below your Luck are skipped (D1).
- Luck multiplier badges chain (D2).
- Mutations and traits multiply the stats.
- **When rolls happen (D3, since 2026-12-16):** a run starts with the First Round Buff (`AutoRoll.FirstRoundRolls`, 20 rolls, or fewer if the first wave starts sooner). After that, rolls happen only while a wave is live: the wave's time minus the break. The Nonstop Rolling pass (a report variant) rolls in the breaks too.
- **Potion drops (D23):** each kill gives each player a `PotionDrops` chance (0.1%) of a 60 s potion, half 2x Luck and half 2x roll speed, stacking up to 5 minutes. The model works out the expected time each one is running in every wave (more kills, more of it; the time left carries into the next wave) and scales that wave's rolls and Luck by it.

From that the model knows, for any Luck, the chance of every item on one roll. Over a run of R rolls, your best turret is about the rarest one you hit, which is about rarity Luck x R.

## 2. Your defence

- **Turrets.** You place your best N turrets, where N is your placement cap (3, +1 per rebirth).
- **DPS.** Each turret's DPS comes from the item data. It grows with rarity: DPS ~ rarity^0.5. Then the bonuses multiply it:
  - mutations and traits;
  - the upgrade tree's Damage branch;
  - Rebirth Stats.

  (The Run Shop also raised damage, fire rate, the cap, Luck and Coins in a run until it was removed on 2026-12-16; the model no longer counts it.)
- **Against a horde**, area turrets count for more: Aura, Pierce, Splash, Chain and overkill Spill hit several monsters at once.
- **Against a boss**, only the hit on the boss counts.

Because DPS ~ rarity^0.5 and rarity ~ Luck x rolls, your defence grows about as the square root of (Luck x rolls):
- +20% Luck is about +9.5% defence.
- Twice the roll speed is about +41%.

## 3. The monsters

For every world and wave, the model works out, as `WaveMath` and `RunManager` do:
- monster health;
- how many monsters spawn and how fast;
- the boss;
- the Coins they pay.

**A wave holds** when your turrets kill the wave's monster health within the spawn window plus 20 seconds of slack, and the boss within 25 seconds.

**Hit stop (D22):** every hit stops a monster for 0.2 s, and then it can't be stopped again for 0.4 s (bosses 1.2 s). Under steady fire a monster walks and swings at least 2/3 as fast (a boss 6/7). Slower monsters reach your base later, so the model gives the defence 20% more slack (`HitStopSlack` 1.2) and a boss 15% more time under fire (`HitStopBoss` 1.15).

## 4. The reference player

The simulated player is a steady, average player:
- **Plays:** solo, with Auto Roll and AUTO WAVE on.
- **Between runs:** buys the best value die or upgrade hex. The branches it buys are Damage, Luck, Roll Speed, Coins, Wave Bonus, Fortune and Health (`sim.py` VALUE). It never buys Magnet (it already picks up 85% of the gold), Walkspeed, Sell or Storage.
- **Its defence is turrets only:** it doesn't count the structures that fight (spiked rings D26, barracks D28, launch pads D29, axe arches, lightning fences and flame braziers D30), and it doesn't man turrets (D27). So it is the floor: a real player who uses them is ahead of the model's hours.
  - **How far ahead** (`tools/balance/structure_dps.py`, checked 2026-12-16 with all 206 items): in a horde at the model's own crowd density, one of these structures deals about 0.15 (barracks, launch pads) to 0.3 (spiked rings), 0.45 (axe arches, fences) or 0.9 (braziers) of the crowd damage of a typical turret of the same tier. With the monsters packed shoulder to shoulder at a choke, an axe arch or a fence reaches about 2x.
  - **What that does to the walls:** with every structure slot holding one of them, a player has roughly +30 to 50% damage against the horde (about +90% with braziers in every slot; less later on, as turret slots grow faster than structure slots). That moves the wall later: in Desert, where monsters grow about 10% a wave, by 3 to 7 waves, still short of the Desert clear the next rebirth needs (the wall is 11 waves before it); from Snow on, at 5% a wave, by 5 to 13 waves, while the next rebirth step there is a whole world or more past the wall. So the rebirths are still needed, a little later. Only a choke stacked with high-tier arches and fences (about 2x packed) could break the Desert wall. The real numbers come from Studio (`BRIEF.md` section 4).
  - **Why not count them:** how many monsters stand in reach of each structure is a guess until it is measured, and counting it would make monsters stronger for players who build turrets only.
- **In a run:** sells half of what they roll and picks up 85% of the gold that kills drop (D21; calibration `PickupShare`).
- **After a loss:** continues from the checkpoint.
- **Rebirths:** as soon as they can.
- **Where they play:**
  - They push the newest world when a run there would beat their record. They weigh a fresh run against continuing from the checkpoint with a dry run of each.
  - Otherwise they farm the world that pays the most Coins an hour.
- **Robux:** none.
- **The Day-7 free rebirth** (for the report's light players): +1 rebirth and its Rebirth Stat point, nothing reset, as `ProgressionService:FreeRebirth` does.

The report also plays the same player with each Robux pass, and a player who skips a rebirth.

## 5. The targets (`tools/balance/targets.json`)

You can edit these. Then run the tuner and the report again.

| Target | Value | Meaning |
|---|---|---|
| `Pinned` | Grasslands: HealthMult 1, growth 1.03, BossHealthMult 2.5, FinalBossMult 1 | Worlds the tuner leaves alone. Grasslands keeps the numbers it had before the model, so every Legendary or rarer turret clears any Grasslands round fast (the user's ask of 2026-12-15). |
| `RebirthHours` | -, -, 7, 14, 28 | Hours from a fresh profile to each of the 5 rebirths. The 5th needs a Sky Realm clear, so the whole game takes about 28 hours. "-" is no target: measured, not aimed at. The first two (wave 50, a Grasslands clear) come from the pinned Grasslands, within the first hour. |
| `Walls` | -, Desert 90, Snow 90, Ocean Islands 90 | Where a player who doesn't rebirth gets stuck, for 0 to 3 rebirths. Each wall sits after the next rebirth step but before the one after it, so you can always earn the next rebirth, but you can't skip it. "-" is no target. |
| `StepBack` | 10 | A world right after a pinned world (Desert) starts like that world's wave 90 and climbs steeply: its growth is fitted so its wall lands where `Walls` says. |
| `BossCycles` | Desert: 1, 2 | Which cycle's player a world's first boss (wave 10) and last boss (wave 100) are fitted for. Default: the cycle that plays the world first. |
| `PriceLevels` | group 0: 56K, group 1: 1.8M | The price level of a dice group whose rebirth has no hour target. |
| `StarterBridge` | true | The first group's dice climb one smooth curve from the last starter die (Iron, 250) to its top die (Ruby): Gold 1,300, Emerald 7,900, Sapphire 46,000, Ruby 300,000 (the user's ask of 2026-12-17: "how does dice price go from 100 to 250 to 56000???"). |
| `DiceStep` | Min 1.5, Max 8 | In shop order every die costs Min to Max times the die before it, across the rebirth groups too, so the shop never reads a cheaper die after a dearer one (Sunfire 1B then Aurora 400M before 2026-12-17) or a giant jump. |
| `FirstLossTarget` | - | Only for a fitted Grasslands: where a new player's first run should end. With Grasslands pinned, a fresh profile clears it on its first run. |
| `DiceGates` | Ruby, Platinum, Sunfire, Quasar, Astral, Infinity | The best die you can buy with 0, 1, 2, 3, 4 and 5 rebirths. |
| `BossSpike`, `FinalBossSpike` | 2.5, 6 | How much harder a boss is than the waves around it, and the last boss of a world. |
| `Growth` | 1.05 | How much stronger monsters get each wave, from Snow on (Desert's growth is fitted, see `StepBack`). |
| `FinalBossHits` | 2 | Hits of the last boss (wave 100) that kill a player with no Health upgrades, in every world (the user's ask of 2026-12-16). Not a tuning target: `report.py` reads it from `targets.json` and picks `Combat.FinalBossDamageTakenMult`, so changing it needs only the report and `apply.py`, no re-tune. |

## 6. What the tuner changes

Only these numbers change. Everything else stays as the data has it.

- **Dice:**
  - `Rebirths`: rebirths needed before you can buy the die. This is what makes rebirths necessary: without one, your Luck stops growing while the monsters keep growing.
  - `Price`: set so each rebirth comes at its target hour. The first group bridges from the starter dice (Wooden, Stone, Iron: what a new profile's Coins buy, priced in the data) to its top die in one smooth curve (`StarterBridge`; until 2026-12-17 it started at its level, so the shop read 100, 250, then 56,000). Then the whole ladder is put in shop order: every die costs `DiceStep` Min (1.5) to Max (8) times the die before it (until 2026-12-17 a new group could start cheaper than the last group's best die, so the shop read Sunfire 1B, then Aurora 400M).
  - The dice of the last group (5 rebirths: Omniverse, Infinity) are the post-game: no target covers them. Their prices carry on the growth of the groups before (a straight line through the last three groups' price levels) and start above the last die before them.
- **Worlds (`Waves`):**
  - `HealthMult` (new): all monster health in the world.
  - `HealthGrowthPerWave`: how fast monsters grow.
  - `BossHealthMult`: the bosses.
  - `FinalBossMult` (new): the last boss.
- **Proposed by the report:**
  - Roll Speed hex prices.
  - The structure damage scale (`Combat.StructureDamageMult`): a monster hits walls and rooms for its damage x the world's monster strength x this, never less than the hit before the model (so the first waves of Grasslands are unchanged).
  - The co-op preset Luck.

## 7. How the tuner works

It repeats rounds until the walls and rebirth hours are close:

1. **Difficulty curve.**
   - **Pinned worlds** keep their numbers.
   - **Anchor players:** a fresh profile, and the strongest player of each cycle between rebirths (a player who gets stuck before the rebirth step is that cycle's anchor).
   - **Each anchor must get stuck at its wall:** the monster numbers of each world are fitted so that this happens. The world after a pinned one starts where `StepBack` says, and its growth a wave is fitted to its wall; the other worlds grow by `Growth` and their HealthMult is fitted.
   - **Bosses:** fitted so a player at wave 10 needs BossSpike times the Luck of wave 9 (the last boss: FinalBossSpike times the Luck of wave 99).
2. **Dice prices.** For each rebirth, a bisection on the full player simulation finds the price level at which that rebirth comes at its target hour. A rebirth with no target keeps its group's `PriceLevels`.
3. **Walls.** From every rebirth point, a copy of the player keeps playing without rebirthing, to see where they get stuck.
4. **Next round.** The anchors become those simulated players, and everything is fitted again.

It keeps the round that misses the targets least.

## 8. What is still a guess

A few constants can't be read from the data, so they are first guesses:
- how crowded the kill zone is (how many monsters a blast or a laser hits);
- the 20 seconds of slack;
- the 25 seconds a boss is under fire;
- how much each world's weather or darkness cuts your defence;
- how much of the gold on the ground a player picks up (85%);
- how much the hit stop slows a wave down (`HitStopSlack` 1.2, `HitStopBoss` 1.15);
- the potions: the model counts their expected time running, while a real player gets them in lucky streaks;
- how many monsters stand in reach of each structure that fights (`structure_dps.py`; the model leaves those structures out, section 4).

The PC session can measure them in Studio with a probe script (see `BRIEF.md`) and write `tools/balance/calibration.json`. Then the tuner runs again with real numbers.

The model is exact, not random. Where a cycle ends at a boss, a player who arrives a few % weaker than the reference (fewer Luck upgrades, say) can sit at that boss until their next Luck source. In real play the randomness of rolls smooths this out; in the report it can show as a pass or a free rebirth that seems to cost time. Before trusting such a number, trace that player's runs (`sim.py` events and samples). The hours move in steps for the same reason, so read them as about ±10%.

The reference player is also only one kind of player. Someone who plays better, or buys passes, goes faster (the report shows how much). Someone who never opens the upgrade tree goes slower.
