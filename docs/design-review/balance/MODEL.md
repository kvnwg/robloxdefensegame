# How the balance model works

The balance model is a set of Python tools in `tools/balance/`. It reads the game's real data, plays a simulated player from a fresh profile to the end of the game, and tunes the numbers so the game hits targets you set. The results are in `REPORT.md` next to this file.

The user's ask: "a system thats genuinely smart to balance the strength of monsters against the strenght of turrets and how to still make it a challenge where u need to rebirth in order to stay in teh game".

## The parts

| File | What it does |
|---|---|
| `loader.luau` | Loads the game's own modules from `src/ReplicatedStorage` outside Studio with Lune (Roblox types are stubbed). |
| `dump_data.luau` | Runs the game's own data modules (and `ItemCatalog`, which fills in turret stats) and writes `out/data.json`. The model never copies a number by hand. |
| `model.py` | Turns data into numbers: what a roll gives, how strong your best turrets are, how strong a wave is. |
| `monsters.py` | What comes at each wave (acts, wave twists, elites, boss pairs) and what the monster powers add to the damage a wave takes to kill. `python3 tools/balance/monsters.py --check` compares it with the game's own `WaveMath` (through `check_monsters.luau`). |
| `sim.py` | The reference player: plays runs, buys dice and upgrades, rebirths. |
| `first_run.py` | A new player's first Grasslands run with every roll, mutation, trait and night rolled: which Commons they see, when they buy which die, where the run ends. `--start`, `--die`, `--hex`, `--coins`, `--odds` and `--waves` try other numbers. |
| `tune.py` | Changes the tunable numbers until the reference player hits the targets in `targets.json`. Writes `out/tuned.json`. |
| `report.py` | Writes `REPORT.md` and `progress.svg` from the tuned numbers, next to the game as it is now (the data in `out/data.json`). Also works out the Roll Speed prices, the structure damage scale, the last boss's hit on you and the co-op presets (`out/report_extra.json`). |
| `apply.py` | Writes the tuned numbers into the data in `src/`: dice prices and rebirths, each world's monster strength and co-op preset, the Roll Speed prices, `Combat.StructureDamageMult` and `Combat.FinalBossDamageTakenMult`. `apply.py castle` writes what is different with castles: `Data/CastleNumbers.lua` and `Castle.Tough` `Base` and `Start`. |
| `apply_tests.py` | Checks the castle numbers in `src/` against the fit, and that the game with the switch off is the one in `out/data.json`. |
| `spot_check.luau` | Runs the game's own `WaveMath` on the data in `src/` and prints the monster health and hits a Studio playtest should show. |
| `roll_share.py` | What share of rolls lands on turrets and on each structure Kind at a given Luck. Run it before adding items: every new structure dilutes turret rolls. |
| `act_share.luau`, `act_share.py` | Measure what each new turret gets done of its DPS, with the game's own code, and write `measured/act_share.json` ("New turrets" below). |
| `act_wave.luau` | Plays one real wave (the game's RunManager, EnemyService and turrets) and says how long it took: the check on the model's load. |
| `castle_wave.luau` | Plays one real wave against a castle (the game's RunManager, EnemyService, CastleHunt, CastleState and monster powers) and finds the weakest defence that still holds it ("Castles" below). |
| `first_run_real.luau`, `castle_player.luau` | Plays a new player's whole first run on the game's own server code (rolls, placing, waves, a castle or none), 10 s to a minute a run: the check on `first_run.py`. `castle_player.luau` is the player who knows their way about a castle, shared with `castle_wave.luau`. |
| `first_run_check.py` | How hard the model thinks each of those waves was for the very turrets that stood in it, next to whether it was held. |
| `castle.py` | How tough a castle is for the reference player and how many hits a wall takes. |
| `combos.py` | How much combos are worth to players who don't plan them and to those who do ("Combos" below). |
| `act_fit.py` | Fits the new turrets' DPS per tier (`Data.TurretActRules` `Dps.Crowd`) so they do as much to a horde as the old ones did. |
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

**The game with castles** (`GameConfig.Castle.On`) has monsters, dice and a wall's toughness of its own, in `Data/CastleNumbers.lua` and `Castle.Tough`; `Data.Worlds` and `Data.Dice` put them over their numbers only while the switch is on. It is fitted beside the other one (`out/tuned_castle.json`, `REPORT-CASTLE.md`), with the extra targets in `targets.json` `Castle`. Fit the game without castles first:

```bash
lune run tools/balance/dump_data.luau new castle combos > tools/balance/out/castle_data.json
```

```bash
BALANCE_DATA=tools/balance/out/castle_data.json python3 tools/balance/tune.py 8
```

```bash
BALANCE_DATA=tools/balance/out/castle_data.json python3 tools/balance/report.py tools/balance/out/data.json
```

```bash
python3 tools/balance/apply.py castle
```

```bash
python3 tools/balance/apply_tests.py
```

(`out/castle_data.json` isn't kept in git.) While the switch is on, write `out/data.json` with `dump_data.luau nocastle nocombos`.

The tuner takes about 20 minutes, the report about 5. The second dump makes `out/data.json` the applied game, so the next report compares against it. Check it: a simulated player on the applied data with no tuning on top reaches the same rebirth hours as the report (it did on 2026-12-31, with the new turrets: 0.82, 3.33, 6.96, 14.34, 27.40 h on both). The tuner saves its numbers rounded as `apply.py` writes them, so the report runs exactly the game's numbers: rounding alone (Desert monsters 0.4% weaker) once moved the 3rd rebirth from 7.2 to 6.5 h.

## 1. Rolls

A roll works as `RollMath` does it:
- Items are checked from rarest to most common. Each has a chance of Luck / N.
- Items with N at or below your Luck are skipped (D1).
- Luck multiplier badges chain (D2).
- Mutations and traits multiply the stats.
- **When rolls happen (D3, since 2026-12-16):** a run starts with the First Round Buff (`AutoRoll.FirstRoundRolls`, 20 rolls). Since 2026-12-18 the first wave waits for all of them (at most `FirstRoundHoldMax`, 120 s), then counts `Run.FirstWaveDelay` (15 s); a Nonstop Rolling owner doesn't hold it and rolls through `FirstWaveDelay` instead (`sim.py` pre_wave_rolls, pre_wave_seconds). After that, rolls happen only while a wave is live: the wave's time minus the break. The Nonstop Rolling pass (a report variant) rolls in the breaks too.
- **Potion drops (D23):** each kill gives each player a `PotionDrops` chance (0.1%) of a 60 s potion, half 2x Luck and half 2x roll speed, stacking up to 5 minutes. The model works out the expected time each one is running in every wave (more kills, more of it; the time left carries into the next wave) and scales that wave's rolls and Luck by it.

From that the model knows, for any Luck, the chance of every item on one roll. Over a run of R rolls, your best turret is about the rarest one you hit, which is about rarity Luck x R.

## 2. Your defence

- **Turrets.** You place your best N turrets, where N is your placement cap (3, +1 per rebirth, +1 for every 25 waves cleared in the run: waves 26-50 +1, 51-75 +2, 76-100 +3; `sim.wave_slots`, the game's `LuckService:WaveSlots`, the user's ask of 2026-12-18).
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

### New turrets (since 2026-12-31, `GameConfig.NewTurrets`)

The model reads whichever turrets the game has. `dump_data.luau old` or `new` writes the data with the switch the other way, and `BALANCE_DATA=<file>` makes every tool read that file instead of `out/data.json`, so both games can be compared without touching the switch. Turrets that are in the list of `TURRET-BUILD.md` but have no data module yet are added with their odds and the middle range of their tier (`Planned`); they drop out of that by themselves once the module exists.

- **What their DPS means.** An old turret's DPS was for one monster, and a blast or a line did it to each monster it hit. A new turret's DPS is all it does a second, over everything it hits (`Data.TurretActRules`).
- **What it gets done of it** was measured, not guessed: `act_share.luau` runs the game's own EnemyService, TurretService and acts, one turret at a time on a building in the middle, against monsters of 0.02 to 4 seconds of its DPS each, and against a lone boss. The model reads each turret's own curve (`model.act_share`); one that wasn't measured gets the middle of its tier.
  - **Weak monsters** (0.02 seconds of its DPS or less) cost a turret most of its DPS: a hit takes no more than a monster has. On tough ones it does about all of it. Weak ones were measured with new monsters at the edge of its reach the moment there was room (`flood`); walking in, they come slower than a strong turret kills them, and that says nothing about the turret.
  - **The pile:** a wave that is only just held is at your base within half a minute and then stands there until the last one dies (`tools/waves/arrival.luau`, "held"). How many stand there decides most of what a turret gets done, so it was measured for piles of 25, 50, 130 and 300; the model uses the wave's average, half its monsters (at most 300 are alive at once).
  - **The sides** monsters come from (`GameConfig.Sides`) hardly change it: with the same pile, one side gave the new turrets about what four did. The old ones' blasts, lines and auras count a denser crowd with fewer sides (`SideCrowd`: x3.2, x1.75, x1.25, x1).
- **Ranking:** the best N are picked by the DPS on the card, as EQUIP BEST does (`Util.TurretPower`: no crowd factor for new turrets).
- **Front shields** stop single shots only; the new turrets hit with blasts, lines and touches, so shields don't count for them.
- **Traits:** Explosive is +10% damage on them (and 30% wider blasts, which isn't counted).
- **`Dps.Crowd`** (one number a tier) is fitted by `act_fit.py`: it plays the reference player of the old game and asks what the new turrets need to do as much, in that player's best N, as the model counted for the old ones on every wave that cost them 35% to 150% of their damage. So monsters keep about the strength they had, and spiked rings, barracks, traps and walls keep their place next to the turrets.
- **The old turrets were counted too low.** Their crowd numbers (`BlastDensity` and so on) were measured on waves that were easily held. In a pile at the base the same bench gives blasts 1.5 to 3 times what the model counted, pierce lines 3 to 5 times, auras 5 to 15 times (single shots and lightning agree). So the real game near a wall was easier than the model said ("the game is still way too easy"). The new turrets are counted by what they were measured to do, so the targets below now hold in the game too.

- **Turrets that live off the others** (Copycat, Instant Replay) pay every hit from their own DPS. Measured beside each other and beside Boss on a Leash (`act_share.luau <Id> with=<Id>,<Id>`), none did more of its DPS than alone (Instant Replay 1.21 and 1.25 alone, 1.05 and 1.21 with both; Copycat 1.13 and 1.19 alone).

Run it all again when turrets are added or their acts change, before the tuner (about an hour for 54 turrets; only the new ones can be measured by naming them instead of `new`):

```bash
lune run tools/balance/act_share.luau new boss > boss.jsonl; for p in 25 50 130; do lune run tools/balance/act_share.luau new sides=1 alive=$p health=0.07,0.25,1,4 seconds=30 > p$p.jsonl; done; lune run tools/balance/act_share.luau new sides=4 alive=300 health=0.02,0.07,0.25,1,4 seconds=30 > p300.jsonl; lune run tools/balance/act_share.luau new flood health=0.002,0.02 seconds=20 > flood.jsonl
```

```bash
python3 tools/balance/act_share.py boss.jsonl p25.jsonl p50.jsonl p130.jsonl p300.jsonl flood.jsonl
```

```bash
lune run tools/balance/dump_data.luau old > old.json; lune run tools/balance/dump_data.luau new > new.json; python3 tools/balance/act_fit.py old.json new.json write
```

To check the model against the game, play a wave: `lune run tools/balance/act_wave.luau Grasslands 90 BabyVolcano,GiantCat,PartyCake [mult=2] [night=1]` prints the seconds until its last monster and its boss were dead (no elites, powers or hits on the turrets; `mult` stands for mutations and upgrades). The model's kill time was within a third of it for loadouts that only just hold or just don't; a strong one also has to wait for the monsters to walk in.

A place is kept free for piloting turrets: `calibration.json` `Pilot` {`Share` 0, `Mult` 1} is a player who sits on their best turret `Share` of the time and makes it do `Mult` x as much. As it stands it changes nothing.

### Castles (since 2027-01-01, `GameConfig.Castle.On`)

With the switch on the model counts a castle; `dump_data.luau castle` or `nocastle` writes the data with the switch the other way. What a castle is worth isn't the health of its parts but the time it buys, and that was measured: `castle_wave.luau` plays one real wave (who comes, when, from which sides, how they walk round and in or through a part, their powers and elites, what breaks and what falls are the game's own code). Made up are only the defence, so much damage a second spread over the monsters nearest to the player, and the player: looks round every two seconds and goes where the fewest monsters get at them, into a room, up on a wall, over the yard; takes damage and heals as in the game. It looks for the weakest defence that still holds the wave.

- **A castle lives until the clock runs out.** Everything is whole again after each wave, so a castle of one's best structure loses 1 to 27 of its 16 to 60 parts in two minutes. What ends the wave is the wave clock (D36). So the model gives a wave the clock less `Castle.Late` (25) seconds of the defence's full fire (the first monsters have to walk there, the last ones are few), 95 s, instead of the spawn time and about 24 s more: 2.5 times as long on wave 9, 1.6 times on wave 29, 1.1 times from wave 60 on.
- **More monsters get there.** On late waves `Horde.Rush` sends the groups faster until 30 of them stand at the walls, so more of the wave comes inside its 60 seconds than at the normal pace. The model adds `Castle.Rush` (0.5) x `MaxAlive` to them: 1.16 times on wave 60, 1.3 on wave 99.
- **Bosses** break in sooner than the clock runs out: they are under fire for `Castle.Boss` (40) seconds instead of 27, the last one for `Castle.LastBoss` (60; measured with its health as it was and with three times as much). What they call and heal meanwhile has to be killed within the whole wave.
- **How well that fits.** Measured need over the model's: 0.95 to 1.1 on seven of ten waves; on Grasslands 75 and 100 and on Snow 90 the model asks for 20 to 50% more than the bench did, on none for much less.
- **Nobody knows the button yet on wave 1.** In Grasslands the model's player only gets `Learn.From` (50%) of that on wave 1, more with every wave and all of it from wave `Learn.Full` (20) on, and the first waves are fitted to that (`Early`). The bench agrees: with nothing rolled yet (a wall takes 25 hits) a castle is worth about half as much on wave 1, later more. The targets (`targets.json` `Castle.Early`) are chosen with real dice (`first_run.py --castle <use>`) so that somebody halfway between the model's castle and one half as good loses at the wave-10 boss about as often as a new player does in the game without castles. Who never builds mostly loses there (`REPORT-CASTLE.md` section 1).
- **Two prices.** Waves last longer behind a castle, and more rolls come with them, so the first two groups of dice would come at other hours: `Castle.PriceLevels` lowers the second one (Amethyst to Platinum), `Castle.KeepPrices` keeps the others as they are in the game without castles, so that the shop is the same with both.
- **Late growth may be slower.** A castle buys early waves, which spawn in less time than it holds, far more than late ones. So the tuner may let Grasslands' monsters grow less a wave after wave 25 than before it (`fit_late`).
- **Shape.** A ring of walls with a gate, a compact keep, two long walls with a tower between them and a castle thrown together at random need the same defence within 15% on almost every wave, and within 10% of the middle on average over fifteen waves (the table is in `REPORT-CASTLE.md`, the numbers in `measured/castle_waves.json`). No rule was added for it: it is the clock that ends the wave, and it is the same for all. What does count is one place to get into, a room, a gate or a tower: long walls without any need 40% more defence on wave 49, when two sides are open and archers and flyers come. And a roof: on wave 15 only flyers come (SWARM), and a ring or long walls need about twice the defence that rooms do. Both can be seen and guessed.
- **How much a wall takes** (`Castle.Tough`): like a turret's DPS it grows with the odds ^ 0.45 and steps up x 5 at Legendary, as monsters are fitted to the turrets. Then a wall takes about the same number of hits at wave 5, 30 and 90 for one who goes on rolling better structures (four in five waves within x 1.5 of the middle), and far fewer on old ones. `report.py` sets `Base` so that the middle is `WallHits` (1,200): the first part falls 25 to 45 seconds after the first hit. Because the clock ends the wave, a third of that toughness (400 hits) holds a wave just as well; then the first part goes after about 10 seconds. At 100 hits, the walls of structures one rolled 25 waves ago, a castle comes down: on wave 49 a ring loses 10 of 36 parts and needs 15% more defence, a keep loses nearly all and needs 70% more.

```bash
lune run tools/balance/castle_wave.luau Grasslands 49 ring,keep,line,sprawl hits=1200 need=find bears=1 power=1.11
```

(`power`: how much more there is to kill than the monsters' own health, `power_mult` of `Threat.wave`. About a minute a layout.)

### Combos (since 2027-01-01, `GameConfig.Combos`)

Monsters aren't fitted to combos. `combos.py` plays the waves the reference player only just holds with a few hundred players' rolls and all eight special rooms. Who places their strongest turrets and puts rooms anywhere has something working in two games out of three, worth 1 to 5% of the whole defence; who picks the team and the rooms for it gets about 1.28 times as much, 1.37 at best. That moves the walls by up to five waves and skips no rebirth (the table at the end of `REPORT-CASTLE.md` section 5). The purse caps what one turret gets out of it: 1.3 times with one combo, 1.6 with more, whatever one builds.

The factors in `combos.py` are for a team on one horde, where one turret's extra damage is partly another one's kill: fitted to the four castles of `tools/turrets/castle_bench.luau` (`python3 tools/balance/combos.py --check` with the castle data: at most 0.11 above what was measured, on one of them 0.01 below). `tools/turrets/combo_bench.luau` measures a pair or a room by itself, which is more. Measure the castles again when a room, a coat or the purse changes.

## 3. The monsters

For every world and wave, the model works out, as `WaveMath` and `RunManager` do:
- monster health: the world's HealthMult x growth^(wave - 1); Grasslands (since 2026-12-18) grows `HealthGrowthPerWave` a wave up to wave 25 and `Waves.LateGrowthPerWave` a wave after it (`WaveMath` strength, `Threat.growth_factor`);
- who comes (since the monster variety, 2026-12-18, `monsters.py`): the act in play (each roster entry from `FirstWave` to `LastWave`), the wave's twist (waves 15, 25, ..., 95) and the share of elites. From wave 26 a regular monster's health is x `MixScale`, so a change of cast doesn't make the difficulty jump (`Waves.MixFrom`);
- how many monsters spawn and how fast (a twist wave: more or fewer, spawned as much faster, with what the count's limit cut off in each monster's health);
- the boss, or the pair of bosses;
- the Coins they pay (split copies, elites and summoned minions included).

**What the monster powers add** (`monsters.py`; the numbers it can't read from the data are first guesses in `DEFAULT_POWERS`, measured values go in `calibration.json` "Powers"):

| Power | How the model counts it |
|---|---|
| Split | the copies' health (and their Coins), as `WaveMath.SplitFactor` |
| Heal | a healer reaches up to 8 monsters a pulse, gets 3 pulses off, and half of what it heals is used: about +5% on a wave with healers in it |
| Ward | a warder shields up to 8 monsters (and itself) with 40% of their health, used 1.25 times: +10 to 25% on a wave with warders in it |
| Shielded | a front shield blocks 60% of single shots, 75% of which come from the front: single-target turrets do 1 / (1 - 0.45) less to that share of the wave; blasts, lines, auras and chains do full damage |
| Tank | can't be hit-stopped: that share of the wave gets no hit-stop slack |
| Burrow | +25% health for the time in range it spends underground |
| Summon | the minions a boss calls during its fight, killed by your horde damage while you fight the boss |
| Enrage | a boss fight is shorter by its rage (it speeds up under half health) |
| Elites | 4x health and 4x Coins, Armored and Regenerating counted |
| Charge, Leap, Explode, Ranged, Slam | hit structures and players harder; the model has no structure losses yet (task #42), so these are listed, not counted |

**Twist waves** carry the same monster health as a normal wave. On a Swarm or Stampede wave the crowd is up to 3x denser, so blasts, pierce lines and auras catch that many more monsters (the crowd densities were measured on normal waves). Single-target turrets that kill with every shot need as many more shots: a Swarm wave is where one strong single-target turret struggles.

**A wave holds** (without a castle; with one see "Castles") when your turrets kill the wave's monster health within the spawn window plus 20 seconds of slack, and the boss within 25 seconds (the minions it calls, and the heals and shields it gives, within the same 25 seconds by your horde damage).

**Hit stop (D22):** every hit stops a monster for 0.2 s, and then it can't be stopped again for 0.4 s (bosses 1.2 s). Under steady fire a monster walks and swings at least 2/3 as fast (a boss 6/7). Slower monsters reach your base later, so the model gives the defence more slack (`HitStopSlack`) and a boss more time under fire (`HitStopBoss`). Since the new turrets, stops, holds and pushes are all paid from one budget a monster (Grit, `Data.Grit`), tighter in later waves and for bosses: worked out from its numbers that is 15% more slack and 8% more time (1.15 and 1.08 in `calibration.json`; 1.2 and 1.15 before). Not measured in Studio yet.

**Night (Grasslands, since 2026-12-18):** monsters that spawn at night have `NightEnemyHealthMult` (1.25) x health and walk `NightEnemySpeedMult` (1.1) x as fast, for `NightFraction` (40%) of the 240 s day (`Mechanics.DayNight`; a run starts at 10% of the day, so the first night comes 2 minutes in). A wave's night load is the same wave with 1.25x monster health (so fewer of them die to one shot, worked out again by `Defence.best`) and the slack and the boss's time under fire divided by 1.1 (they reach you sooner). The model counts every wave as 40% night (`Sim.daynight`, `Sim.wave_check`, `tune_lib.hold`): load = 0.6 x the day load + 0.4 x the night load. Why a share: when a wave falls at night depends on how long the waves take and when START is pressed, so it is random, and the share is the waves' average. A run doesn't average: a boss spawns at its wave's start, all in the day or all at night, so a wave near load 1 that falls in a night is lost and one by day held. `tools/balance/night_spread.py` plays the model's day and night loads through random clocks (section 8): a run ends at the first wave over load 1 in the day or the night it falls in. `calibration.json` "NightShare" replaces the 40% once the play log's `night` column has measured it. `SoloClear` is checked at full night (the worst case).

## 4. The reference player

The simulated player is a steady, average player:
- **Starts** as every new profile does since 2027-01-01 (`Data.Dice.Start`): the Wooden die (x1 Luck) and 300 Coins, which buy nothing that gives Luck (Luck I 400, Stone 500, Iron 1,500; set by hand, `StarterDice`). Before its first run it spends them on Roll Speed I and Coins I. A rebirth puts it back on the Wooden die. (From 2026-12-18 until then: the Iron die, x5.)
- **Plays:** solo, with Auto Roll and AUTO WAVE on.
- **After each run and in the breaks between waves** (since 2027-01-01, `Policy.shop_in_run`; before, only after a run): buys the best value die or upgrade hex. The Upgrade menu is open during a run, and on the Wooden start the first purchases count for most of a new player's strength; later on it makes little difference (the rebirths of the numbers before came 3 to 12% sooner). The rolls made so far are counted at the new Luck, as at a CONTINUE. The branches it buys are Damage, Luck, Roll Speed, Coins, Wave Bonus, Fortune and Health (`sim.py` VALUE), each only once the hex it grows out of is owned, as the game's `UpgradeTree.CanBuy` asks (Wave Bonus after Coins II, Fortune after Luck X, Health after Damage I; until 2026-12-18 the model skipped this). It never buys Magnet (it already picks up 85% of the gold), Walkspeed, Sell or Storage.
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
| `Early` | Grasslands: up to wave 25, load 0.3 on wave 1 and 0.4 on wave 24, 0.5 on the wave-10 boss | Worlds whose first waves are fitted to how much of a fresh profile's damage they take (the model's new player: the start die, the hexes its starting Coins buy, 3 turrets, buying in the breaks), then climb by a late growth the tuner fits (`Waves.LateGrowthFrom`, `LateGrowthPerWave`), so the strongest cycle walled there stops at its wall. `Load`: HealthMult from the first wave, HealthGrowth from the last, the waves between climb evenly; `BossLoad`: BossHealthMult from that boss wave. Its last boss is fitted. The numbers changed with the Wooden start (2027-01-01) so that real first runs end where they did on the Iron start (`first_run.py`, and the text at `_Early` in `targets.json`): 0.3, 0.6 and 0.65 were the loads of a player on Iron who buys nothing during a run. |
| `Keep` | none (Grasslands from 2026-12-18 until `Early` the same day: up to wave 25, HealthMult 1, growth 1.03, BossHealthMult 2.5) | Worlds that keep fixed numbers up to wave `UpTo`, then climb by a fitted late growth as `Early` does. |
| `SoloClear` | Grasslands, from Divine, load at most 0.8, at night | One turret alone must still clear every wave of the world, bosses and the last boss included (the user's ask of 2026-12-18, "the divine to infinite turrets shuold be able to solo clear"): every pool turret from that tier up, with no mutation, DPS trait, upgrade or rebirth, against night monsters. Its load (`tune_lib.solo_load`, the hold test for one turret: 1 = just holds) may be at most `MaxLoad`, a margin for what the model can't see. The tuner caps the late growth and the last boss by it; the report's section 2 shows each tier. |
| `Pinned` | none (Grasslands until 2026-12-18) | Worlds the tuner leaves alone. |
| `RebirthHours` | -, -, 7, 14, 28 | Hours from a fresh profile to each of the 5 rebirths. The 5th needs a Sky Realm clear, so the whole game takes about 28 hours. "-" is no target: measured, not aimed at. The first two (wave 50, a Grasslands clear) come at about 0.4 and 3.1 h (since 2027-01-01 the player also buys in the breaks; before that the same model said 0.8 and 3.3 h). |
| `Walls` | Grasslands 90, Desert 90, Snow 90, Ocean Islands 90 | Where a player who doesn't rebirth gets stuck, for 0 to 3 rebirths. Each wall sits after the next rebirth step but before the one after it, so you can always earn the next rebirth, but you can't skip it. "-" is no target. |
| `StepBack` | 10 | Only for a world right after a pinned world (none since 2026-12-18): it starts like that world's wave 90 and climbs steeply, its growth fitted so its wall lands where `Walls` says. |
| `BossCycles` | Grasslands: -1, 1; Desert: 1, 2 | Which cycle's player a world's first boss (wave 10) and last boss (wave 100) are fitted for (-1: a fresh profile). Default: the cycle that plays the world first. Grasslands: its first boss is sized for a new player (`Early` BossLoad), its last boss for the 1-rebirth player who clears it. |
| `PriceLevels` | group 0: 56K, group 1: 1.8M | The price level of a dice group whose rebirth has no hour target. |
| `StarterBridge` | true | The first group's dice climb one smooth curve from the last starter die (Iron, 1,500) to its top die (Ruby): Gold 5,300, Emerald 20,000, Sapphire 74,000, Ruby 300,000 (the user's ask of 2026-12-17: "how does dice price go from 100 to 250 to 56000???"). |
| `StarterDice`, `StartCoins` | Wooden, Stone, Iron; 300 | The dice whose price the data sets by hand, and the Coins a new profile has. Both keep the first 20 rolls at x1 Luck, where the Common turrets come up (the user's "i thinik u just gotta decrease their starting luck buddy", 2027-01-01): a new player's first run pays about 540 Coins by wave 4 and 2,500 by wave 10. |
| `DiceStep` | Min 1.5, Max 8 | In shop order every die costs Min to Max times the die before it, across the rebirth groups too, so the shop never reads a cheaper die after a dearer one (Sunfire 1B then Aurora 400M before 2026-12-17) or a giant jump. |
| `FirstLossTarget` | - | Only for a Grasslands neither pinned nor in `Keep` or `Early`: where a new player's first run should end. Unused since 2026-12-18: `Early` sets how hard the first 25 waves are instead (`first_run.py` shows where real first runs end; the Studio bot died at 22 to 31 at the numbers before 2026-12-18), until the play log measures real players. |
| `DiceGates` | Ruby, Platinum, Sunfire, Quasar, Astral, Infinity | The best die you can buy with 0, 1, 2, 3, 4 and 5 rebirths. |
| `BossSpike`, `FinalBossSpike` | 2.5, 6 | How much harder a boss is than the waves around it, and the last boss of a world. |
| `Growth` | 1.05 | How much stronger monsters get each wave, from Desert on (Grasslands' early growth and late growth are fitted, see `Early`). |
| `WallHits` | 1,200 | How many hits of a regular monster a castle wall takes on the waves one only just holds ("Castles"). `report.py` picks `Castle.Tough.Base` for it, no re-tune is needed. |
| `FinalBossHits` | 2 | Hits of the last boss (wave 100) that kill a player with no Health upgrades, in every world (the user's ask of 2026-12-16). Not a tuning target: `report.py` reads it from `targets.json` and picks `Combat.FinalBossDamageTakenMult`, so changing it needs only the report and `apply.py`, no re-tune. |

## 6. What the tuner changes

Only these numbers change. Everything else stays as the data has it.

- **Dice:**
  - `Rebirths`: rebirths needed before you can buy the die. This is what makes rebirths necessary: without one, your Luck stops growing while the monsters keep growing.
  - `Price`: set so each rebirth comes at its target hour. The first group bridges from the starter dice (`StarterDice`: Wooden, Stone and Iron, the first things a new player saves for, priced by hand in the data) to its top die in one smooth curve (`StarterBridge`; until 2026-12-17 it started at its level, so the shop read 100, 250, then 56,000). Then the whole ladder is put in shop order: every die costs `DiceStep` Min (1.5) to Max (8) times the die before it (until 2026-12-17 a new group could start cheaper than the last group's best die, so the shop read Sunfire 1B, then Aurora 400M).
  - The dice of the last group (5 rebirths: Omniverse, Infinity) are the post-game: no target covers them. Their prices carry on the growth of the groups before (a straight line through the last three groups' price levels) and start above the last die before them.
- **Worlds (`Waves`):**
  - `HealthMult` (new): all monster health in the world.
  - `HealthGrowthPerWave`: how fast monsters grow.
  - `LateGrowthFrom`, `LateGrowthPerWave` (new, Grasslands): the faster growth after the early waves (`Early`).
  - `BossHealthMult`: the bosses.
  - `FinalBossMult` (new): the last boss.
- **Proposed by the report:**
  - Roll Speed hex prices.
  - The structure damage scale (`Combat.StructureDamageMult`): a monster hits walls and rooms for its damage x the world's monster strength x this, never less than the hit before the model (so the first waves of Grasslands are unchanged).
  - The co-op preset Luck.

## 7. How the tuner works

It repeats rounds until the walls and rebirth hours are close:

1. **Difficulty curve.**
   - **Pinned worlds** keep their numbers (none since 2026-12-18).
   - **Early worlds** (`Early`, Grasslands): HealthMult, HealthGrowth and BossHealthMult are bisected so a fresh profile's load on the given waves is what `Load` and `BossLoad` say (`fit_early`); then the late growth is fitted by bisection so the strongest cycle walled there gets stuck at its wall, at most as steep as `SoloClear` allows (one turret of `FromTier` alone holds every wave at `MaxLoad`) (`fit_late`). The last boss is fitted and then capped the same way. **Kept worlds** (`Keep`, none now) keep their numbers up to `UpTo` and get only the late fit (`fit_keep`).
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
- how much the hit stop slows a wave down (`HitStopSlack` 1.15, `HitStopBoss` 1.08);
- with castles, how a real player moves in theirs: `castle_wave.luau`'s player looks round every two seconds, never panics and never repairs a bad castle;
- the potions: the model counts their expected time running, while a real player gets them in lucky streaks;
- how many monsters stand in reach of each structure that fights (`structure_dps.py`; the model leaves those structures out, section 4);
- what the monster powers add (section 3): how many monsters a healer or warder reaches and how much of it gets used, how often a front shield faces the shot, what burrowing costs. The admin TOOLS "Power log" counts how often each power goes off in a run; the play log rows show how hard the waves with them were;
- how far a real new player gets. The model's fresh player has the average roll every time: on the Wooden start (2027-01-01) it buys Luck I and Stone after wave 5, Iron after the wave-10 boss, and first loses at the Grasslands wave-60 boss. A real first run ends much sooner, because real bags are often worse than the average one. `tools/balance/first_run.py` rolls everything (items, chains, mutations, traits, the night clock, START pressed by hand or AUTO WAVE) for two players: one who buys in the breaks ends at wave 30 at the median, 31 on average, and 8% of them at the wave-10 boss; one who buys only after the run at wave 18, 16 on average, and 31% at the wave-10 boss. On the Iron start it was wave 20 and 27 (33% at the boss) and wave 19 and 17 (46%). The `Early` loads are chosen so that these two lines stay about as they were. (`tools/balance/night_spread.py` keeps the average bag and only plays the clocks.) On the numbers before 2026-12-18 the Studio bot (Wooden, Luck 1 to 3, no upgrades) lost at waves 22 to 31 (2026-12-17) and 16 and 26 (2026-12-18). The play log (`Services.PlayLog`, D20) records real runs wave by wave, with the share of each wave's monsters that spawned at night (`night`).
- **the same first run in the game's own code** (2027-01-01, `first_run_real.luau`, by day, a player who buys nothing and never mans a turret). The model is right about whether turrets can kill a wave: below load 0.3 a player who keeps moving holds 97 to 100% of the waves, in the time the load says, above 1 they lose nearly all. In between it is too kind, because it leaves out two things: monsters destroy turrets that stand on the grass, and they kill a player who stands still.

  | Player, no castle in the game: runs lost by wave 5 / by wave 10 (with the boss) | Now: Wooden start, first twist on wave 15 | Wooden start, twist on wave 5 | Iron start, twist on wave 5 (until 2027-01-01) |
  | --- | --: | --: | --: |
  | stands still in the middle | 48% / 95% | 75% / 98% | 68% / 92% |
  | runs round their turrets | 8% / 55% | 30% / 69% | 10% / 40% |
  | runs beside them, so that the horde passes the turrets by | 15% / 55% | 15% / 38% | 2% / 42% |

  (40 runs each, 64 for the one that runs round with the twist on wave 5: read them as about ±15%.)
  **The first twist comes on wave 15** (`WaveTwists.From`). Wave 5 used to be a STAMPEDE of nothing but Dash Hares, which charge: it destroyed 1.7 turrets a run (the waves before it 0.2, wave 5 now 0.5), and since the Wooden start, whose Common turrets have little health, a player who runs round them lost 30% of their runs by then. Up to wave 5 the start is now as hard as on the Iron die, and easier for who stands still. Only the one that runs beside loses more: 5 of their 6 runs end on wave 1, when the horde follows them out of the short reach of weak turrets. By wave 10 a player who buys nothing still loses a little more often than on the Iron die, which had five times the Luck for nothing; Luck I and the Stone die cost 900 Coins together.
  With castles on, a ring of walls with the turrets by its gate: none of 24 runs lost by wave 5, 20 by wave 10 (83%; before the twist moved 2 and 16), 4 still standing after wave 11. So with a castle the first waves are safer than without one, and waves 9 and 10 look harder.
  **A low castle of rooms loses 15 of 16 runs to the clock**, nearly all on waves 7 to 10. It isn't because the monsters are hidden (D38), as it looked at first: 100 seconds into the waves that were lost, 61% of the monsters left stood in sight of a turret, 8% were hidden behind a wall, and for 31% no turret stood any more. The turrets were too weak for them, and behind walls the player lives until the clock runs out. So turrets that see and hit through walls while the red alert is on (`Placement.Sight.Alert`, castle only, off) save no run: 15 of 16 lost with it too. It opens no loophole either: a ring whose turrets stand in its yard and see out nowhere loses 14 of 16 runs without it and all 16 with it.
- the night share. Every Grasslands wave carries `NightShare` (default `NightFraction`, 40%) of the night penalty. Real waves fall in the day or at night by the run's clock (see above); a share measured from play logs (`night` column) goes in `calibration.json` "NightShare".
- where players really die. Recomputed with the model's own formula, the bot's run 2 (2026-12-18, old numbers) died at a load of only 0.41 (0.73 at its real spawn pace), and its run 1 died at wave 16 after monsters destroyed 6 of its turrets. The model keeps every turret and doesn't count the player's own health, so load 1 comes later than real deaths. Task: count turret losses (and calibrate the load at which players die) from play logs.

What the model leaves out (found 2026-12-18; night has been counted since the Iron re-tune, the rest not yet):
- **the Rush** (D11). While a defence holds, a wave spawns about 5x faster (the bot's waves came in 1.4 to 7.7 s). The load uses the normal spawn window, so the waves that feel easy are harder than their load says.
- **the Index's "every trait" bonus** (+10% Luck) is counted from the first roll. It really needs the Perfect trait, roughly 150 or more items in, so early loads read 3 to 5% low.
- **turrets that are destroyed, and the player's own health** (above). The next step for the model would be a share of turrets lost a wave, measured with `first_run_real.luau`.
- **twist waves.** The wave-25 SIEGE is about 50% harder than wave 24 for the new player, and the `Early` fit pins wave 24 only.

The PC session can measure them in Studio with a probe script (see `BRIEF.md`) and write `tools/balance/calibration.json`. Then the tuner runs again with real numbers.

The model is exact, not random. Where a cycle ends at a boss, a player who arrives a few % weaker than the reference (fewer Luck upgrades, say) can sit at that boss until their next Luck source. In real play the randomness of rolls smooths this out; in the report it can show as a pass or a free rebirth that seems to cost time. Before trusting such a number, trace that player's runs (`sim.py` events and samples). The hours move in steps for the same reason, so read them as about ±10%.

The reference player is also only one kind of player. Someone who plays better, or buys passes, goes faster (the report shows how much). Someone who never opens the upgrade tree goes slower.
