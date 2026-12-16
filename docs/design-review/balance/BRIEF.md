# Balance model: put it into Studio and check it (user request 2026-12-16)

> **Ready to start (2026-12-16).** The first tuning made late Grasslands far tougher, which clashed with the open "strong turrets" line in `docs/FIXES.md`. The cloud session re-tuned it so both asks hold: **Grasslands keeps exactly the numbers it has today** (monster health, bosses, hits), and the climb that needs rebirths starts in Desert. The user can still ask for the first wall in Grasslands; then the model is re-run, not edited by hand.

For the Claude Code session on the PC. The user, word for word:
> i need a system thats genuinely smart to balance the strength of monsters against the strenght of turrets and how to still make it a challenge where u need to rebirth in order to stay in teh game. need to balance things like roll speed upgrades, cost of that against how much monsters give and how much damage tehy do so on so forth. are u able to make a complex system taht takes in all those things?
> alongside of course, additional turets and structures as they start doing better and better

These are two Open lines in `docs/FIXES.md`. The cloud session built the model (`tools/balance/`, explained in `MODEL.md`), ran it (`REPORT.md`) and wrote its numbers and a few script changes into `src/`. Your job: put them into Studio, check them in playtests, give the new turrets their looks, and move the two lines to Done with proof. Check 3f also closes a third line, "please test all of the strong turrets".

**Don't change the tuned numbers by hand.** If a playtest disagrees with this brief, write down what you measured (in `docs/design-review/balance/STUDIO.md`) and tell the user. The fix is a re-run of the model (`MODEL.md` has the commands), so the numbers stay consistent with each other.

**Read first:**
- `REPORT.md`, "In short" and sections 1–3: what changes and why.
- CLAUDE.md, **D20**.

## 1. Sync

1. Back up anything in Studio that is not in git yet: export, regenerate `tools/studio_manifest.txt`, run `python tools/verify_export.py`, commit.
2. `git pull origin claude/practical-archimedes-kd7my4`.
3. Run `python tools/verify_export.py`. Its MISMATCH lines are the scripts in the table below. Studio does not have them yet.

## 2. Put the scripts into Studio

Replace each script's source with the file from `src/` (same paths, Rojo naming).

| From `src/` | What changed |
|---|---|
| `ReplicatedStorage/Shared/Util/WaveMath.lua` | Monster health x the world's `HealthMult` (new), the last boss x `FinalBossMult` (new). New `StructureDamage`: a monster's hit on placed things grows with the world's monster strength, never less than today's hit. |
| `ServerScriptService/Services/RunManager.lua` | `spawnEnemy` gives each monster its `StructureDamage`. |
| `ServerScriptService/Services/EnemyService.lua` | The monster's state keeps `StructureDamage`. |
| `ServerScriptService/Services/PlacementService.lua` | Hits on structures and turrets use `StructureDamage`. |
| `ServerScriptService/Services/ProgressionService.lua` | `BuyDie` refuses a die whose `Rebirths` is above yours: "Unlocks at N rebirths". |
| `StarterPlayer/StarterPlayerScripts/Controllers/DicePanel.lua` | Dice you can't buy yet show a grey **REBIRTH N** button with the lock icon; tapping it says "Unlocks at N rebirths". |
| `StarterPlayer/StarterPlayerScripts/Controllers/LobbyDiceShop.lua` | The same on the lobby pedestals: "Unlocks at Rebirth N (price then: X Coins)" and a REBIRTH N button. |
| `ReplicatedStorage/Shared/Data/Dice.lua` | Every die has `Rebirths` (0 up to Ruby, 1 Amethyst–Platinum, 2 Diamond–Sunfire, 3 Aurora–Quasar, 4 Pulsar–Astral, 5 Omniverse, Infinity) and a new price. |
| `ReplicatedStorage/Shared/Data/Worlds.lua` | Each world's `Waves`: `HealthMult` and `FinalBossMult` (new), `HealthGrowthPerWave`, `BossHealthMult`; each `CoopPreset.Luck`. Grasslands keeps today's values (`HealthMult` 1, growth 1.03, `BossHealthMult` 2.5, `FinalBossMult` 1, co-op Luck 3). |
| `ReplicatedStorage/Shared/Data/UpgradeTree.lua` | Roll Speed hex prices: 80, 600, 3K, 20K, 120K, 800K. |
| `ReplicatedStorage/Shared/Data/GameConfig.lua` | `Combat.StructureDamageMult` = 0.0079. |
| `ReplicatedStorage/Shared/Data/Turrets.lua` | 7 new turrets ("Expansion 4" at the end). |
| `ReplicatedStorage/Shared/Data/Structures.lua` | 5 new structures ("Expansion 4" at the end). |
| `ReplicatedStorage/Shared/Data/TurretDesigns.lua` | The design and variant of each new turret. |

If verify_export lists another script, it changed in the merge: bring it over too. Play once and fix anything red in the Output before the checks.

## 3. Check it in playtests

Each check needs proof for the fix list: a screenshot path or what the Output showed. Write them all in `docs/design-review/balance/STUDIO.md`.

### 3a. Dice need rebirths

- **Fresh profile:**
  - In the DICE SHOP panel, the dice up to Ruby show their price and BUY.
  - Amethyst and every die after it shows **REBIRTH 1** to **REBIRTH 5**, grey with the lock.
  - Tapping one flashes "Unlocks at N rebirths".
  - A lobby pedestal of a locked die says "Unlocks at Rebirth N" and shows the REBIRTH button.
- **The server refuses too.** Fire `ShopRequest("BuyDie", "Amethyst")` with enough Coins: it answers "Unlocks at 1 rebirth".
- **After one rebirth** (DEBUG `UnlockWorlds`, then REBIRTH in the Rebirth menu), Amethyst to Platinum show BUY. Diamond and up still show REBIRTH 2 and higher.
- **Looks:**
  - This is a visual change, so take screenshots of the panel and a locked pedestal card, at desktop and phone size.
  - Do at least 2 critique rounds (Design quality bar): the REBIRTH N text must fit the button on a phone.
  - Save the screenshots in `docs/design-review/balance/dice-lock/` with a NOTE.md.

### 3b. Monster health matches the model

The numbers below are the game's own `WaveMath` on the new data (`lune run tools/balance/spot_check.luau`), so a monster in the game must show exactly these.
- **Health:** each enemy model's `MaxHealth` attribute (`workspace` enemies).
- **Time of day:** at daytime; Grasslands at night is x1.25.
- **Waves:** jump with DEBUG `SetWave n`, `SkipToBoss`.

| World | Monster | Wave 1 | Wave 25 | Wave 50 | Wave 99 | Boss wave 10 | Boss wave 50 | Last boss (wave 100) |
|---|---|---|---|---|---|---|---|---|
| Grasslands | Goblin Raider | 80 | 162 | 340 | 1.45K | Elder Treant 19.6K | Elder Treant 63.8K | Verdant Colossus 1.17M |
| Desert | Dune Scuttler | 4.16K | 64.8K | 1.13M | 308M | Emperor Scorpion 191K | Emperor Scorpion 18.6M | Sunscorched Minotaur 4.13B |
| Snow | Frost Crawler | 22M | 71M | 240M | 2.63B | Frostmaw Alpha 435M | Frostmaw Alpha 3.07B | Glacier Giant 215B |
| Swamp | Bog Lurker | 111M | 358M | 1.21B | 13.2B | Rotting Willow 1.7B | Rotting Willow 12B | Heart of the Bog 1.07T |
| Volcano | Cinder Imp | 566M | 1.82B | 6.18B | 67.5B | Magma Drake 3.42B | Magma Drake 24.1B | Inferno Titan 3.98T |
| Ocean Islands | Tide Crab | 2.91B | 9.38B | 31.8B | 347B | Deepwater Maw 86.3B | Deepwater Maw 608B | Tide Leviathan 8.8T |
| Haunted Forest | Wisp Wanderer | 39.4B | 127B | 430B | 4.7T | Dread Knight 340B | Dread Knight 2.4T | Crypt Sovereign 316T |
| Sky Realm | Cloud Slime | 536B | 1.73T | 5.85T | 63.9T | Stormcaller Drake 3.1T | Stormcaller Drake 21.8T | Celestial Warden 1.1Qa |

- **Grasslands** must show exactly today's numbers. Check waves 1, 25 and 50, the wave-10 boss and the wave-100 boss.
- **Desert** is where the change starts. Check waves 1 and 50 and the wave-10 boss.

**Outside Grasslands, bosses are relatively weaker now and hordes tougher.** At Desert wave 10 the boss has about 16x a regular monster's health (today about 190x, as Grasslands still has). The model found the hordes are what stop a player, so a boss now needs about 2.5x the Luck of the wave before it. Watch whether a Desert boss still reads as a boss in play, and say so in STUDIO.md either way.

### 3c. Monsters hit walls and rooms harder as they grow

Read a structure's `Health` attribute before and after one monster's hit (or watch its tag).

| Where | A regular monster's hit on a structure | The last boss's hit |
|---|---|---|
| Grasslands wave 1 / 50 / 99 | 3 / 10.06 / 33.73 (today's hits) | 6.92K (today's) |
| Desert wave 1 / 50 / 99 | 5.1 / 284.87 / 77.5K | 17.4M |

The hit on a player is unchanged (Grasslands wave 50: 4.02 per hit; the last boss 1.73K against your 1.15K health, so it kills in one hit. That's an open question for the user, don't change it).

### 3d. A fresh profile's first run

- **The run:** a fresh profile, solo Grasslands, Auto Roll and AUTO WAVE on, no DEBUG help.
- **Expected:** Grasslands plays as today, so the model has no game over in the first run: wave 50 (the 1st rebirth step) in about 15 minutes, and all 100 waves in about 40 minutes if you play on. Write the wave you reach and the minutes.
- **Upgrades:** Roll Speed hex 1 now costs 80 Coins. Note whether it is affordable after the first run.
- **Dice:** the first dice after Iron cost more than today (Gold 56K, Ruby 300K), and Amethyst and up need a rebirth. Note whether the first run's Coins (the model: about 170K by wave 50) buy Emerald or Sapphire.

### 3e. The new turrets and structures

| Item | Kind | Tier | Odds | Comes into reach (model) |
|---|---|---|---|---|
| Thunderforge Railgun | Sniper turret | Mythic | 1 in 2.5B | Desert, 2 rebirths |
| Starbinder Arbalest | Ballista turret | Divine | 1 in 3T | Snow, 3 rebirths |
| Stormglass Keep | Room | Divine | 1 in 3T | Snow, 3 rebirths |
| Dawnward Rampart | Wall | Divine | 1 in 15T | Swamp, 3 rebirths |
| Seraphfall Mortar | Mortar turret | Divine | 1 in 80T | Swamp, 3 rebirths |
| Celestine Barricade | Barricade | Celestial | 1 in 1.2Qa | Volcano, 4 rebirths |
| Comet Tail Prism | Beam turret | Celestial | 1 in 3.5Qa | Volcano, 4 rebirths |
| Aurora Halo Lance | Sniper turret | Celestial | 1 in 20Qa | Ocean Islands, 4 rebirths |
| Blackstar Barricade | Barricade | Cosmic | 1 in 1.5Qi | Haunted Forest, 4 rebirths |
| Supernova Howitzer | Cannon turret | Cosmic | 1 in 2Qi | Haunted Forest, 4 rebirths |
| Starstorm Coil | Tesla turret | Cosmic | 1 in 10Qi | Haunted Forest, 4 rebirths |
| Starwheel Hall | Room | Cosmic | 1 in 10Qi | Haunted Forest, 4 rebirths |

- **Turrets:** each has a design and a new variant in `Data.TurretDesigns`:
  - Railgun / Thunder;
  - ArcaneBallista / Star;
  - BoilerMortar / Seraph;
  - PrismEmitter / Comet;
  - AngelLance / Halo;
  - ClockworkCannon / Nova;
  - TeslaTower / Starstorm.

  The variants don't exist yet: until you build them, `Util.TurretDesigns` draws each design's base look, so two turrets would look the same. Build each variant in its builder's variant switch, following the turret designs that are there (`docs/design-review/turret-designs/`). Each needs:
  - a look that fits its name and its tier (Mythic to Cosmic: the rarest looks in the game);
  - nothing copied from a real game.
- **Structures:** the five are Divine and rarer, so they are built as fortresses (D19) in the look `ItemModels` picks from their names (Keep, Rampart, Barricade, Hall). Check each one placed, and fix a look that is off.
- **How:** give yourself each item with DEBUG `GiveItem <Id>`, place it in a run, and look at it in the bag and the Index too.
- **Proof:**
  - screenshots in context from the player's camera, at desktop and phone size;
  - at least 2 critique rounds;
  - saved in `docs/design-review/balance/items/` with a NOTE.md.

### 3f. Strong turrets still clear Grasslands fast

The open fix-list line: "please test all of the strong turrets. they should all be able to clear any round within grasslands increidbly fast". Grasslands keeps today's numbers, so this is the rerun that line waits for, on the new data.
- **How:** the test in `docs/design-review/turret-hordes/NOTE.md`: one turret at the plaza, Grasslands wave 99 and then the wave-100 boss, for every Legendary or rarer turret (`GiveItem` reaches the world-exclusive ones too).
- **Expected:** the model, one turret alone, counting only the seconds of damage (the wave also takes as long as its monsters need to walk in):

| Tier | Turrets in the Grasslands pool | Wave 99, slowest turret | Last boss, slowest turret |
|---|---|---|---|
| Legendary | 7 | 56 s | 10 s |
| Mythic | 6 | 41 s | under 1 s |
| Divine | 5 | 31 s | under 1 s |
| Celestial | 4 | 14 s | under 1 s |
| Cosmic | 5 | 22 s | under 1 s |
| Infinite | 3 | 6 s | under 1 s |

- **Proof:** each turret's clear time for wave 99 and the boss, in the table of `turret-hordes/NOTE.md`. Flag any turret that is far slower than its tier's row.

### 3g. Walls at rebirth 1 and rebirth 3

The fix-list check for the balance line: Studio playtests at 3 points (a fresh profile, rebirth 1, rebirth 3) end within 5 waves of the model's prediction. 3d is the fresh profile; these are the other two.

Set up a profile as the model's player has it when they hit their wall, then play **one fresh run** of the world (wave 1, Auto Roll and AUTO WAVE on), placing your best turrets with EQUIP BEST as they come. **Don't open the Run Shop** in this run (the prediction is without it) and use a profile with an empty Index.

| Player | Rebirths | Die | Upgrade tree (Luck, Damage, Roll Speed, Coins, Wave Bonus, Health, Fortune) | Rebirth Stats | World | Game over after (model) |
|---|---|---|---|---|---|---|
| Rebirth 1 | 1 | Platinum | 9, 9, 6, 8, 8, 8, 0 | Damage 1 | Desert | wave 67, about 31 min |
| Rebirth 3 | 3 | Quasar | 10, 10, 6, 8, 8, 8, 3 | Damage 3 | Ocean Islands | wave 29, about 11 min |

- **Set up:** DEBUG `UnlockWorlds` lets you rebirth; `AddCoins` gives at most 1B a call, so for Quasar (53B) set the wallet from the command bar (`Wallet.Set`). The tree's data ids are `Luck`, `TurretDamage`, `RollSpeed`, `Money`, `StartingCoins`, `CoreHealth`, `Fortune` (`ShopRequest("BuyUpgrade", id)` buys the next hex). Spend each rebirth's Rebirth Stat point on Damage.
- **Why these walls are earlier than the report's** (Desert 89, Ocean 89): the model's player also spends 30% of each run's Coins in the Run Shop, and that matters a lot (Extra Turret, Hot Ammo levels). Leaving it out makes the run easy to repeat.
- **Proof:** the wave and minutes of each run in STUDIO.md, next to the prediction. If a run ends more than 5 waves away, note what stopped it (the horde, a boss, the weather) and tell the user: the model's guessed constants (section 4) need measuring, then a re-run.

## 4. Optional: measure the model's guesses

`MODEL.md` section 8 lists the constants the model had to guess:
- how many monsters a blast or a laser hits;
- the slack seconds;
- the seconds a boss is under fire;
- how much each world's weather cuts your defence.

If you have time after the checks:
1. **Measure in Studio.** For a few turret roles, run a wave with one turret at the plaza and log the kills per shot and the seconds to kill the wave-10 boss.
2. **Write the results** to `tools/balance/calibration.json`, as `model.py` reads it.
3. **Tell the user** that a re-run of the tuner will use them.

## 5. Done

- **Move to Done:** the two fix-list lines (the balance system and the extra turrets and structures), and the strong-turrets line (3f). Each needs the proof from 3a–3g and the commit.
- **Back up and push:** copy every changed script back to `src/`, run `python tools/verify_export.py`, commit and push.
- **Tell the user** the first-run wave (3d), whether Desert bosses still read as bosses (3b), the slowest strong turret on Grasslands (3f), the two wall runs against the model (3g), and anything that disagreed with this brief.
