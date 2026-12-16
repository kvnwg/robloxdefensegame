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
| `report.py` | Writes `REPORT.md` and `progress.svg` from the tuned numbers, next to the game as it is now (the data in `out/data.json`). Also works out the Roll Speed prices, the structure damage scale and the co-op presets (`out/report_extra.json`). |
| `apply.py` | Writes the tuned numbers into the data in `src/`: dice prices and rebirths, each world's monster strength and co-op preset, the Roll Speed prices, `Combat.StructureDamageMult`. |
| `spot_check.luau` | Runs the game's own `WaveMath` on the data in `src/` and prints the monster health and hits a Studio playtest should show. |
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

The tuner takes about 7 minutes, the report about 2. The second dump makes `out/data.json` the applied game, so the next report compares against it. Check it: a simulated player on the applied data with no tuning on top reaches the same rebirth hours as the tuned one (it did on 2026-12-16: 1.02, 3.09, 7.26, 14.23, 27.56 h both ways).

## 1. Rolls

A roll works as `RollMath` does it:
- Items are checked from rarest to most common. Each has a chance of Luck / N.
- Items with N at or below your Luck are skipped (D1).
- Luck multiplier badges chain (D2).
- Mutations and traits multiply the stats.

From that the model knows, for any Luck, the chance of every item on one roll. Over a run of R rolls, your best turret is about the rarest one you hit, which is about rarity Luck x R.

## 2. Your defence

- **Turrets.** You place your best N turrets, where N is your placement cap (3, +1 per rebirth, +Run Shop slots).
- **DPS.** Each turret's DPS comes from the item data. It grows with rarity: DPS ~ rarity^0.5. Then the bonuses multiply it:
  - mutations and traits;
  - the upgrade tree's Damage branch;
  - Rebirth Stats;
  - the Run Shop.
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

## 4. The reference player

The simulated player is a steady, average player:
- **Plays:** solo, with Auto Roll and AUTO WAVE on.
- **Between runs:** buys the best value die or upgrade hex.
- **In a run:** spends 30% of the run's Coins in the Run Shop and sells half of what they roll.
- **After a loss:** continues from the checkpoint.
- **Rebirths:** as soon as they can.
- **Where they play:**
  - They push the newest world when a run there would beat their record.
  - Otherwise they farm the world that pays the most Coins an hour.
- **Robux:** none.

The report also plays the same player with each Robux pass, and a player who skips a rebirth.

## 5. The targets (`tools/balance/targets.json`)

You can edit these. Then run the tuner and the report again.

| Target | Value | Meaning |
|---|---|---|
| `RebirthHours` | 1, 3, 7, 14, 28 | Hours from a fresh profile to each of the 5 rebirths. The 5th needs a Sky Realm clear, so the whole game takes about 28 hours. |
| `Walls` | Grasslands 88, Desert 50, Snow 90, Ocean Islands 90 | Where a player who doesn't rebirth gets stuck, for 0 to 3 rebirths. Each wall sits after the next rebirth step but before the one after it, so you can always earn the next rebirth, but you can't skip it. |
| `FirstLossTarget` | 25 | A new player's first run ends around Grasslands wave 25. |
| `DiceGates` | Ruby, Platinum, Sunfire, Quasar, Astral, Infinity | The best die you can buy with 0, 1, 2, 3, 4 and 5 rebirths. |
| `BossSpike`, `FinalBossSpike` | 2.5, 6 | How much harder a boss is than the waves around it, and the last boss of a world. |
| `Growth` | 1.05 | How much stronger monsters get each wave (Grasslands' growth is fitted to the first loss). |

## 6. What the tuner changes

Only these numbers change. Everything else stays as the data has it.

- **Dice:**
  - `Rebirths`: rebirths needed before you can buy the die. This is what makes rebirths necessary: without one, your Luck stops growing while the monsters keep growing.
  - `Price`: set so each rebirth comes at its target hour. Prices only climb within a group of dice. A new group can start cheaper than the last group's best die, because a rebirth sets your Coins to 0.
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
   - **Anchor players:** a fresh profile, and the strongest player of each cycle between rebirths.
   - **Each anchor must get stuck at its wall:** the monster numbers of each world are fitted so that this happens.
   - **Bosses:** fitted so a player at wave 10 needs BossSpike times the Luck of wave 9.
2. **Dice prices.** For each rebirth, a bisection on the full player simulation finds the price level at which that rebirth comes at its target hour.
3. **Walls.** From every rebirth point, a copy of the player keeps playing without rebirthing, to see where they get stuck.
4. **Next round.** The anchors become those simulated players, and everything is fitted again.

It keeps the round that misses the targets least.

## 8. What is still a guess

A few constants can't be read from the data, so they are first guesses:
- how crowded the kill zone is (how many monsters a blast or a laser hits);
- the 20 seconds of slack;
- the 25 seconds a boss is under fire;
- how much each world's weather or darkness cuts your defence.

The PC session can measure them in Studio with a probe script (see `BRIEF.md`) and write `tools/balance/calibration.json`. Then the tuner runs again with real numbers.

The reference player is also only one kind of player. Someone who plays better, or buys passes, goes faster (the report shows how much). Someone who never opens the upgrade tree goes slower.
