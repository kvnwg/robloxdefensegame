# Balance report

Written by `tools/balance/report.py` from the tuned numbers in `tools/balance/out/tuned.json` (targets: `tools/balance/targets.json`). How the model works: `MODEL.md`.

## 1. The journey: rebirths and walls

The reference player plays solo with Auto Roll and AUTO WAVE on, buys the best value die or upgrade after each run, spends 30% of a run's Coins in the Run Shop, sells half of what they roll, continues from checkpoints, and rebirths as soon as they can. They buy nothing with Robux.

|  | Needs | Now | Target | Tuned |
| --- | --- | --: | --: | --: |
| Rebirth 1 | reach wave 50 | 0.6 h | 1 h | 1.0 h |
| Rebirth 2 | clear Grasslands | 1.1 h | 3 h | 2.9 h |
| Rebirth 3 | clear Desert | 1.8 h | 7 h | 6.9 h |
| Rebirth 4 | clear Swamp | 3.2 h | 14 h | 14.6 h |
| Rebirth 5 | clear Sky Realm | 5.9 h | 28 h | 27.6 h |
| Whole game | clear all 8 worlds | 5.9 h |  | 27.6 h |

**Walls.** From each rebirth point, the same player keeps playing without rebirthing for twice as long as the next rebirth takes. Where they end up stuck:

| Player | Played on for | Target wall | Stuck at | Best die by then | Luck |
| --- | --: | --- | --- | --- | --: |
| 0 rebirths | 4.0 h | Grasslands 88 | Grasslands 85 | Ruby | 770 |
| 1 rebirths | 8.1 h | Desert 50 | Desert 59 | Platinum | 183K |
| 2 rebirths | 15.4 h | Snow 90 | Snow 89 | Sunfire | 312M |
| 3 rebirths | 9.7 h | Ocean 90 | Ocean 79 | Quasar | 2.19T |

![Progress over time](progress.svg)



## 2. Monster strength per world

Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the existing multipliers stay). Every world now climbs about 5% a wave, so each run starts easy and your Luck decides how far you get. A new world starts like the last world's wave *step back* (it is easier than the last world's end, so a world you just unlocked is playable). Bosses: every 10 waves a boss needs about BossSpike x the Luck of the wave before; the last boss of a world FinalBossSpike x.

| World | Growth a wave | HealthMult | Monster wave 1 | Monster wave 99 | Last boss | Step back |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 1.030 -> 1.110 | x3.26 | 80 -> 261 | 1.94K -> 9.73M | 1.17M -> 560M |  |
| Desert | 1.032 -> 1.050 | x16.4K | 160 -> 2.62M | 4.69K -> 418M | 2.83M -> 7.07B | 24 waves |
| Snow | 1.034 -> 1.050 | x43.5K | 320 -> 13.9M | 11.3K -> 2.22B | 6.85M -> 340B | 80 waves |
| Swamp | 1.036 -> 1.050 | x143K | 560 -> 80.4M | 24.3K -> 13B | 14.9M -> 1.17T | 78 waves |
| Volcano | 1.038 -> 1.050 | x698K | 672 -> 469M | 35.1K -> 75.5B | 21.1M -> 2.92T | 77 waves |
| Ocean Islands | 1.040 -> 1.050 | x2.88M | 960 -> 2.76B | 60K -> 441B | 36.4M -> 9.96T | 76 waves |
| Haunted Forest | 1.042 -> 1.050 | x29M | 1.3K -> 37.7B | 97.1K -> 5.95T | 58.7M -> 382T | 66 waves |
| Sky Realm | 1.044 -> 1.050 | x322M | 1.6K -> 516B | 145K -> 82.1T | 85.2M -> 1.02Qa | 66 waves |

## 3. Dice: each rebirth unlocks the next group

A die now needs a number of rebirths before you can buy it. That is the ceiling that makes a rebirth necessary: without one, your Luck stops growing and the monsters keep getting stronger. Prices climb inside a group so each rebirth comes at its target hour.

| Die | Luck | Rebirths needed | Price now | Price tuned |
| --- | --: | --: | --: | --: |
| Wooden | 1 | 0 | 0 | 0 |
| Stone | 2 | 0 | 100 | 100 |
| Iron | 5 | 0 | 250 | 250 |
| Gold | 12 | 0 | 1.2K | 8.1K |
| Emerald | 30 | 0 | 3.5K | 14K |
| Sapphire | 75 | 0 | 10K | 24K |
| Ruby | 200 | 0 | 30K | 44K |
| Amethyst | 500 | 1 | 90K | 1.4M |
| Obsidian | 1.5K | 1 | 300K | 2.8M |
| Crystal | 5K | 1 | 1M | 5.7M |
| Platinum | 20K | 1 | 3.5M | 13M |
| Diamond | 100K | 2 | 12M | 6.7M |
| Starsteel | 500K | 2 | 40M | 18M |
| Moonstone | 3M | 2 | 3M | 52M |
| Sunfire | 20M | 2 | 10M | 160M |
| Aurora | 150M | 3 | 40M | 2.2B |
| Eclipse | 1.2B | 3 | 140M | 7.7B |
| Nebula | 10B | 3 | 500M | 27B |
| Quasar | 100B | 3 | 1.8B | 110B |
| Pulsar | 1.5T | 4 | 6B | 120B |
| Singularity | 25T | 4 | 20B | 670B |
| Chrono | 500T | 4 | 100B | 4.1T |
| Astral | 10Qa | 4 | 400B | 24T |
| Omniverse | 100Qa | 5 | 1.2T | 1Qi |
| Infinity | 1Qi | 5 | 3T | 4Qi |

## 4. Upgrades: what a Coin buys

Defence = the damage a second of your best turrets. Your best turret's DPS grows about as the square root of (Luck x rolls) (the item data: DPS ~ rarity^0.5), so +20% Luck or +20% roll speed is worth about +9.5% defence, while +10% turret damage is +10%. *Coins per +10%* is the price of 10% more defence at that hex: lower is better value.

| Branch | Hex | Gives | Cost | Defence | Coins per +10% |
| --- | --: | --: | --: | --: | --: |
| Luck | 1 | +20% | 150 | x1.095 | 158 |
| Luck | 2 | +20% | 800 | x1.080 | 995 |
| Luck | 3 | +30% | 4K | x1.101 | 3.95K |
| Luck | 4 | +30% | 20K | x1.084 | 23.6K |
| Luck | 5 | +40% | 100K | x1.095 | 105K |
| Luck | 6 | +50% | 600K | x1.099 | 608K |
| Luck | 7 | +60% | 4M | x1.098 | 4.08M |
| Luck | 8 | +80% | 30M | x1.108 | 27.9M |
| Luck | 9 | +100% | 250M | x1.110 | 229M |
| Luck | 10 | +120% | 2.5B | x1.107 | 2.35B |
| Damage | 1 | +10% | 250 | x1.100 | 250 |
| Damage | 2 | +10% | 1.5K | x1.091 | 1.64K |
| Damage | 3 | +15% | 8K | x1.125 | 6.47K |
| Damage | 4 | +15% | 45K | x1.111 | 40.7K |
| Damage | 5 | +20% | 250K | x1.133 | 190K |
| Damage | 6 | +20% | 1.5M | x1.118 | 1.29M |
| Damage | 7 | +25% | 10M | x1.132 | 7.71M |
| Damage | 8 | +30% | 75M | x1.140 | 54.7M |
| Damage | 9 | +40% | 600M | x1.163 | 378M |
| Damage | 10 | +50% | 5B | x1.175 | 2.95B |
| Roll Speed | 1 | +8% | 300 | x1.035 | 840 |
| Roll Speed | 2 | +8% | 2K | x1.037 | 5.22K |
| Roll Speed | 3 | +10% | 15K | x1.051 | 28.7K |
| Roll Speed | 4 | +10% | 120K | x1.057 | 207K |
| Roll Speed | 5 | +12% | 1M | x1.079 | 1.26M |
| Roll Speed | 6 | +12% | 10M | x1.094 | 10.7M |

**Roll Speed is the worst buy in the tree.** Each hex gives less defence than a Luck hex and costs more, so the reference player buys it last. Priced at the same Coins per +10% defence as the Luck hex in the same place, it would cost:

| Roll Speed hex | Gives | Cost now | Fair cost | Now too dear by |
| --: | --: | --: | --: | --: |
| 1 | +8% | 300 | 56 | 5.4x |
| 2 | +8% | 2K | 380 | 5.3x |
| 3 | +10% | 15K | 2.1K | 7.1x |
| 4 | +10% | 120K | 14K | 8.6x |
| 5 | +12% | 1M | 84K | 11.9x |
| 6 | +12% | 10M | 570K | 17.5x |

Roll Speed also makes the game feel faster (more reveals a minute), so a fair price is the floor, not too generous. The proposal uses the fair costs.

## 5. How much damage monsters do

**To you.** A hit on a player = the monster's Damage x DamageGrowthPerWave^(wave - 1) x EnemyDamageMult (3) x horde 0.2 x DamageTakenMult (0.4). Your health = 100 x 1.025^(wave - 1) x the world's PlayerHealthMult. At most 5 monsters can hit you in 1.6 s. Seconds to die = standing in the middle of the horde, no upgrades, no regeneration.

| World | Wave 1 | Wave 50 | Wave 99 | Last boss alone |
| --- | --: | --: | --: | --: |
| Grasslands | 27 s | 23 s | 23 s | 2 s |
| Desert | 27 s | 21 s | 20 s | 2 s |
| Snow | 27 s | 21 s | 20 s | 1 s |
| Swamp | 27 s | 20 s | 18 s | 1 s |
| Volcano | 27 s | 21 s | 19 s | 1 s |
| Ocean Islands | 27 s | 20 s | 17 s | 1 s |
| Haunted Forest | 27 s | 20 s | 17 s | 1 s |
| Sky Realm | 27 s | 19 s | 16 s | 1 s |

That already scales with the waves and stays about the same through the game, so it isn't changed: the turrets decide how many monsters reach you, the walls and rooms how long you can hide.

**To your walls and rooms.** Today a monster hits a structure for its raw damage (no growth with your progress), while structures grow with their rarity. A frontier structure is soon out of reach: nothing can break an Epic room after the first worlds. The proposal: a monster hits structures for its damage x the same HealthMult x growth^(wave - 1) its health gets, x `Combat.StructureDamageMult`. Then a structure at your frontier lasts about the same time all game:

| Player at their wall | Where | Best structure (health) | Hit now | 10 attackers break it in | Hit proposed | 10 attackers, proposed |
| --- | --- | --: | --: | --: | --: | --: |
| 0 rebirths | Grasslands 85 | 338K | 28 | 1,205 s | 1.26K | 27 s |
| 1 rebirths | Desert 59 | 3.68M | 27 | 13,710 s | 28.5K | 13 s |
| 2 rebirths | Snow 89 | 137M | 97 | 141,143 s | 550K | 25 s |
| 3 rebirths | Ocean 79 | 5.19B | 145 | 3,565,561 s | 37.1M | 14 s |

`Combat.StructureDamageMult` = 0.017 puts the middle of that column at about 25 s.

## 6. The item ladder: turrets and structures to grow into

Your best turret is about the rarest one you roll in a run: rarity N about Luck x rolls. As your Luck grows, a new turret should come into reach every few times your Luck multiplies. Where the next turret is 15x or more rarer than the last, more Luck gives you nothing until you reach it: a flat stretch. The rows below are the stretches the reference player crosses (from their first run in a world to their last).

| World | Last turret before the gap | Next turret | Gap | Rarity you reach there |
| --- | --- | --- | --: | --- |
| Grasslands | AuroraBeamTower (1 in 600M) | GravityWellLauncher (1 in 10B) | x17 | 4.95K to 3.39B |
| Desert | AuroraBeamTower (1 in 600M) | GravityWellLauncher (1 in 10B) | x17 | 2B to 619B |
| Desert | FrozenTimeClock (1 in 500B) | SolarFlareArray (1 in 20T) | x40 | 2B to 619B |
| Snow | FrozenTimeClock (1 in 500B) | SolarFlareArray (1 in 20T) | x40 | 94.5B to 73.1T |
| Snow | SolarFlareArray (1 in 20T) | TempestChoir (1 in 300T) | x15 | 94.5B to 73.1T |
| Swamp | SolarFlareArray (1 in 20T) | TempestChoir (1 in 300T) | x15 | 73.1T to 634T |
| Swamp | DawnChoirLance (1 in 600T) | StarfallBattery (1 in 100Qa) | x167 | 73.1T to 634T |
| Volcano | SolarFlareArray (1 in 20T) | TempestChoir (1 in 300T) | x15 | 91.3T to 118Qa |
| Volcano | DawnChoirLance (1 in 600T) | StarfallBattery (1 in 100Qa) | x167 | 91.3T to 118Qa |
| Ocean Islands | ConstellationCannon (1 in 300Qa) | EventHorizonEmitter (1 in 50Qi) | x167 | 123Qa to 2.05Qi |
| Haunted Forest | WraithChimeTower (1 in 300Qa) | EventHorizonEmitter (1 in 50Qi) | x167 | 42.4Qi to 42.4Qi |

## 8. Co-op presets

In co-op your own dice and upgrades don't count; everyone plays with the world's preset Luck. Next to it, the Luck the reference player has when they first play that world solo, and when they clear it.

| World | Co-op preset Luck | Solo, first run | Solo, at the clear |
| --- | --: | --: | --: |
| Grasslands | 3 | 5.5 | 121K |
| Desert | 8 | 667K | 206M |
| Snow | 15 | 31.5M | 24.4B |
| Swamp | 40 | 24.4B | 211B |
| Volcano | 100 | 30.4B | 39.5T |
| Ocean Islands | 300 | 41T | 41T |
| Haunted Forest | 800 | 14.1Qa | 14.1Qa |
| Sky Realm | 2.5K | 292Qa | 292Qa |
