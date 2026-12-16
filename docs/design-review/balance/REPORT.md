# Balance report

Written by `tools/balance/report.py` from the tuned numbers in `tools/balance/out/tuned.json` (targets: `tools/balance/targets.json`). How the model works: `MODEL.md`. *Now* is the game data in `tools/balance/out/data.json` (dumped from `src/`), *tuned* the proposal.

## In short

- **The game now:** the reference player clears all 8 worlds in 5.7 h and nothing ever stops them. Monster health climbs a fixed few % a wave, but turret DPS climbs with Luck, which multiplies with every die, so the player outgrows every world.

- **Tuned:** rebirths at 0.2, 0.7, 6.5, 13.3, 27.8 h (targets -, -, 7, 14, 28), all 8 worlds in 28 h. Skip a rebirth and you hit a wall (0 rebirths: Desert 49, 1 rebirth: Desert 89, 2 rebirths: Snow 99, 3 rebirths: Ocean 89).

- **Grasslands stays as it is**, so every Legendary or rarer turret still clears any Grasslands round fast (your ask of 2026-12-15; section 2). The first two rebirths (wave 50, a Grasslands clear) come within the first hour, and the climb that makes rebirths necessary starts in Desert.

- **Worlds 6–8 are COMING SOON** in the game today, so until they open you get 4 rebirths (at 13.3 h) and Volcano is the end (cleared at 18.6 h) (section 1).

- **What changes:** dice need rebirths (each rebirth unlocks the next group) and get new prices; every world after Grasslands gets a monster strength (HealthMult, growth a wave, boss health); monsters hit walls and rooms harder as they get stronger (`StructureDamageMult` 0.005); Roll Speed gets cheaper; co-op presets get the Luck a party needs; 12 new items fill the flat stretches of the item ladder.

- **Decided 2026-12-16:** the last boss takes 2 hits to kill you (section 5); the rebirth steps count your solo records only, and co-op clears still unlock worlds (section 8).

- **To decide:** if you'd rather have the first wall in Grasslands after all (then one Legendary turret alone needs minutes to hours for late Grasslands).


## 1. The journey: rebirths and walls

The reference player plays solo with Auto Roll and AUTO WAVE on, buys the best value die or upgrade after each run, spends 30% of a run's Coins in the Run Shop, sells half of what they roll, continues from checkpoints, and rebirths as soon as they can. They buy nothing with Robux.

|  | Needs | Now | Target | Tuned |
| --- | --- | --: | --: | --: |
| Rebirth 1 | reach wave 50 | 0.2 h | - | 0.2 h |
| Rebirth 2 | clear Grasslands | 0.7 h | - | 0.7 h |
| Rebirth 3 | clear Desert | 1.6 h | 7 h | 6.5 h |
| Rebirth 4 | clear Swamp | 3.0 h | 14 h | 13.3 h |
| Rebirth 5 | clear Sky Realm | 5.7 h | 28 h | 27.8 h |
| Whole game | clear all 8 worlds | 5.7 h |  | 27.8 h |

The first two rebirths have no target (-): Grasslands keeps its numbers (section 2), so they come within the first hour. The climb that makes rebirths necessary starts in Desert.

**Ocean Islands, Haunted Forest and Sky Realm are COMING SOON in the game today** (`Data.Lobby.ComingSoon`). Until they open, Volcano is the end: the reference player has 4 rebirths at 13.3 h and clears Volcano at 18.6 h, and the next rebirth waits for the closed worlds. The numbers here are for all 8 worlds, ready for when they open.

**Walls.** From each rebirth point, the same player keeps playing without rebirthing, for up to twice as long as the next rebirth takes, or until 60 runs in a row bring nothing new. Where they end up stuck:

| Player | Played on for | Target wall | Stuck at | Best die by then | Luck |
| --- | --: | --- | --- | --- | --: |
| 0 rebirths | 1.2 h |  | Desert 49 | Ruby | 805 |
| 1 rebirth | 11.9 h | Desert 90 | Desert 89 | Platinum | 183K |
| 2 rebirths | 14.3 h | Snow 90 | Snow 99 | Sunfire | 312M |
| 3 rebirths | 29.2 h | Ocean 90 | Ocean 89 | Quasar | 2.44T |

A wall with no target is measured, not aimed at. With 0 rebirths you rebirth at wave 50 long before you would reach it.

![Progress over time](progress.svg)



**The Day-7 free rebirth** of the daily streak counts as a full rebirth with nothing reset (it opens the next dice group and the next rebirth needs the next step). A player who plays a little every day gets more of them before the end, so it works as a catch-up for light players (playing without it: Sky Realm at 27.8 h):

| Plays | Free rebirths on the way | Sky Realm cleared after (hours played) |
| --- | --: | --: |
| 1 h a day | 2 | 20.0 h |
| 2 h a day | 1 | 24.3 h |
| 4 h a day | 0 | 27.8 h |

## 2. Monster strength per world

Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the existing multipliers stay). **Grasslands keeps its numbers** (pinned in `targets.json`): it is the easy first world, where every Legendary or rarer turret clears any round fast (your ask of 2026-12-15, the table after this one). **Desert climbs 12% a wave**: it starts like Grasslands' wave 90 and its 100 waves cover the whole way from a player who just cleared Grasslands to a player with 2 rebirths. The other worlds climb about 5% a wave, so each run starts easy and your Luck decides how far you get. A new world starts like the last world's wave *step back* (easier than the last world's end, so a world you just unlocked is playable). Every 10 waves a boss; the last boss of a world is the toughest. Boss health is set so a boss takes about as much Luck as the waves around it.

| World | Growth a wave | HealthMult | Monster wave 1 | Monster wave 99 | Last boss | Step back |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 1.030 -> 1.030 | x1 | 160 -> 160 | 3.88K -> 3.88K | 1.17M -> 1.17M |  |
| Desert | 1.032 -> 1.121 | x26 | 320 -> 8.32K | 9.39K -> 809M | 2.83M -> 3.82B | 11 waves |
| Snow | 1.034 -> 1.050 | x54.2K | 640 -> 34.7M | 22.7K -> 5.54B | 6.85M -> 138B | 37 waves |
| Swamp | 1.036 -> 1.050 | x184K | 1.12K -> 206M | 48.6K -> 33.3B | 14.9M -> 1.01T | 77 waves |
| Volcano | 1.038 -> 1.050 | x917K | 1.34K -> 1.23B | 70.1K -> 198B | 21.1M -> 4.03T | 77 waves |
| Ocean Islands | 1.040 -> 1.050 | x3.88M | 1.92K -> 7.45B | 120K -> 1.19T | 36.4M -> 9.71T | 76 waves |
| Haunted Forest | 1.042 -> 1.050 | x34.1M | 2.6K -> 88.7B | 194K -> 14T | 58.7M -> 390T | 69 waves |
| Sky Realm | 1.044 -> 1.050 | x332M | 3.2K -> 1.06T | 290K -> 169T | 85.2M -> 1.08Qa | 68 waves |

**Strong turrets on Grasslands.** One turret alone, the slowest of each tier: seconds of damage to kill all of wave 99's monsters, and the last boss (wave 100). The wave also takes as long as its monsters need to walk in, so the real clear time is at least that.

| Tier | Turrets | Wave 99, slowest turret | Last boss, slowest turret |
| --- | --: | --: | --: |
| Legendary | 7 | 28 s -> 28 s | 10 s -> 10 s |
| Mythic | 6 | 20 s -> 20 s | 0 s -> 0 s |
| Divine | 5 | 16 s -> 16 s | 0 s -> 0 s |
| Celestial | 4 | 7 s -> 7 s | 0 s -> 0 s |
| Cosmic | 5 | 11 s -> 11 s | 0 s -> 0 s |
| Infinite | 3 | 3 s -> 3 s | 0 s -> 0 s |

## 3. Dice: each rebirth unlocks the next group

A die now needs a number of rebirths before you can buy it. That is the ceiling that makes a rebirth necessary: without one, your Luck stops growing and the monsters keep getting stronger. Prices climb inside a group so each rebirth comes at its target hour.

| Die | Luck | Rebirths needed | Price now | Price tuned |
| --- | --: | --: | --: | --: |
| Wooden | 1 | 0 | 0 | 0 |
| Stone | 2 | 0 | 100 | 100 |
| Iron | 5 | 0 | 250 | 250 |
| Gold | 12 | 0 | 1.2K | 56K |
| Emerald | 30 | 0 | 3.5K | 97K |
| Sapphire | 75 | 0 | 10K | 170K |
| Ruby | 200 | 0 | 30K | 300K |
| Amethyst | 500 | 1 | 90K | 1.8M |
| Obsidian | 1.5K | 1 | 300K | 3.5M |
| Crystal | 5K | 1 | 1M | 7.2M |
| Platinum | 20K | 1 | 3.5M | 16M |
| Diamond | 100K | 2 | 12M | 78M |
| Starsteel | 500K | 2 | 40M | 200M |
| Moonstone | 3M | 2 | 3M | 600M |
| Sunfire | 20M | 2 | 10M | 1.9B |
| Aurora | 150M | 3 | 40M | 1.1B |
| Eclipse | 1.2B | 3 | 140M | 3.7B |
| Nebula | 10B | 3 | 500M | 13B |
| Quasar | 100B | 3 | 1.8B | 53B |
| Pulsar | 1.5T | 4 | 6B | 210B |
| Singularity | 25T | 4 | 20B | 1.2T |
| Chrono | 500T | 4 | 100B | 6.9T |
| Astral | 10Qa | 4 | 400B | 42T |
| Omniverse | 100Qa | 5 | 1.2T | 63T |
| Infinity | 1Qi | 5 | 3T | 94T |

**After the 5th rebirth** (the post-game) the dice of the last group are priced by carrying on the price growth of the groups before. The reference player climbs back to a Sky Realm clear 7.3 h after that rebirth, buys Omniverse 7.3 h after it, buys Infinity 8.0 h after it.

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

**Roll Speed is the worst buy in the tree.** A hex gives less defence than the Luck hex in the same place and costs more. *Fair* is the price at which it buys as much defence per Coin as that Luck hex; the proposal is 1.5x fair (faster rolls also feel better), rounded. The last two columns are when the reference player buys the hex, in minutes after a rebirth (the median over their cycles).

| Roll Speed hex | Gives | Cost now | Fair | Proposed | Bought after (now) | Bought after (proposed) |
| --: | --: | --: | --: | --: | --: | --: |
| 1 | +8% | 300 | 56 | 80 | 25 min | 25 min |
| 2 | +8% | 2K | 382 | 600 | 25 min | 25 min |
| 3 | +10% | 15K | 2.07K | 3K | 25 min | 25 min |
| 4 | +10% | 120K | 13.7K | 20K | 38 min | 38 min |
| 5 | +12% | 1M | 83.7K | 120K | 38 min | 38 min |
| 6 | +12% | 10M | 571K | 800K | 71 min | 38 min |

Every upgrade hex is cheap next to the dice, so the whole tree is bought again within a few hours of each rebirth either way. The new prices move Roll Speed up in that climb, next to the Luck hexes, instead of last.

## 5. How much damage monsters do

**To you.** A hit on a player = the monster's Damage x DamageGrowthPerWave^(wave - 1) x EnemyDamageMult (3) x horde 0.4 x DamageTakenMult (0.4). Your health = 100 x 1.025^(wave - 1) x the world's PlayerHealthMult. At most 5 monsters can hit you in 1.6 s. Seconds to die = standing in the middle of the horde, no upgrades, no regeneration.

| World | Wave 1 | Wave 50 | Wave 99 | Last boss now: hits to kill you | Last boss, tuned |
| --- | --: | --: | --: | --: | --: |
| Grasslands | 13 s | 11 s | 11 s | 1 (150% a hit) | 2 (58% a hit) |
| Desert | 13 s | 11 s | 10 s | 1 (165% a hit) | 2 (64% a hit) |
| Snow | 13 s | 11 s | 10 s | 1 (171% a hit) | 2 (66% a hit) |
| Swamp | 13 s | 10 s | 9 s | 1 (188% a hit) | 2 (73% a hit) |
| Volcano | 13 s | 10 s | 9 s | 1 (184% a hit) | 2 (71% a hit) |
| Ocean Islands | 13 s | 10 s | 9 s | 1 (204% a hit) | 2 (79% a hit) |
| Haunted Forest | 13 s | 10 s | 9 s | 1 (200% a hit) | 2 (78% a hit) |
| Sky Realm | 13 s | 9 s | 8 s | 1 (221% a hit) | 2 (86% a hit) |

That already scales with the waves and stays about the same through the game, so it isn't changed: the turrets decide how many monsters reach you, the walls and rooms how long you can hide.

**The last boss takes 2 hits** to kill you (your ask of 2026-12-16; targets `FinalBossHits`): its hit is 58–86% of your health in every world with no Health upgrades, so a player at full health lives through one hit. `Combat.FinalBossDamageTakenMult` 0.097 for the boss of wave 100 only; the other bosses keep `BossDamageTakenMult` 0.25. Health upgrades (the tree, Rebirth Stats, Vitality) give more hits, and so does Iron Skin.

**To your walls and rooms.** Today a monster hits a structure for its raw damage (no growth with your progress), while structures grow with their rarity. A frontier structure is soon out of reach: nothing can break an Epic room after the first worlds. The proposal: a monster hits structures for its damage x the same HealthMult x growth^(wave - 1) its health gets, x `Combat.StructureDamageMult`, and never less than today's hit (so the first waves of Grasslands stay as they are). Then a structure at your frontier lasts about the same time all game:

| Player at their wall | Where | Best structure (health) | Hit now | 10 attackers break it in | Hit proposed | 10 attackers, proposed |
| --- | --- | --: | --: | --: | --: | --: |
| 0 rebirths | Desert 49 | 376K | 42 | 907 s | 379 | 99 s |
| 1 rebirth | Desert 89 | 3.74M | 116 | 3,229 s | 36.5K | 10 s |
| 2 rebirths | Snow 99 | 165M | 251 | 65,814 s | 657K | 25 s |
| 3 rebirths | Ocean 89 | 5.98B | 383 | 1,560,484 s | 48M | 12 s |

`Combat.StructureDamageMult` = 0.005 puts the middle of that column at about 25 s.

## 6. The item ladder: turrets and structures to grow into

Your best turret is about the rarest one you roll in a run: rarity N about Luck x rolls. As your Luck grows, a new turret should come into reach every few times your Luck multiplies. Where the next turret is 15x or more rarer than the last, more Luck gives you nothing until you reach it: a flat stretch. The model looks for them along the reference player's way (from their first run in a world to their last).

**No flat stretch is left:** in every world the next turret is less than 15x rarer than the last.

**12 new items fill the stretches that were flat before** (they are in the data, so every number in this report already counts them). Each is a role that hits crowds, so it raises your damage against the horde too, not only against bosses. *In reach* is when the reference player can first expect one in a run (Luck x 3,000 rolls reaches its rarity).

| Item | Category | Role / kind | Tier | Odds | In reach |
| --- | --- | --- | --- | --: | --- |
| Thunderforge Railgun | Turret | Sniper | Mythic | 1 in 2.5B | 3.2 h, Desert, 2 rebirths |
| Starbinder Arbalest | Turret | Ballista | Divine | 1 in 3T | 12.3 h, Snow, 3 rebirths |
| Stormglass Keep | Structure | Room | Divine | 1 in 3T | 12.3 h, Snow, 3 rebirths |
| Dawnward Rampart | Structure | Wall | Divine | 1 in 15T | 13.1 h, Swamp, 3 rebirths |
| Seraphfall Mortar | Turret | Mortar | Divine | 1 in 80T | 13.3 h, Swamp, 3 rebirths |
| Celestine Barricade | Structure | Barricade | Celestial | 1 in 1.2Qa | 18.6 h, Volcano, 4 rebirths |
| Comet Tail Prism | Turret | Beam | Celestial | 1 in 3.5Qa | 18.6 h, Volcano, 4 rebirths |
| Aurora Halo Lance | Turret | Sniper | Celestial | 1 in 20Qa | 19.6 h, Ocean Islands, 4 rebirths |
| Blackstar Barricade | Structure | Barricade | Cosmic | 1 in 1.5Qi | 21.5 h, Haunted Forest, 4 rebirths |
| Supernova Howitzer | Turret | Cannon | Cosmic | 1 in 2Qi | 21.5 h, Haunted Forest, 4 rebirths |
| Starstorm Coil | Turret | Tesla | Cosmic | 1 in 10Qi | 24.4 h, Haunted Forest, 4 rebirths |
| Starwheel Hall | Structure | Room | Cosmic | 1 in 10Qi | 24.4 h, Haunted Forest, 4 rebirths |

## 7. What the Robux passes change

The same reference player with each pass. Hours to each rebirth (tuned numbers).

| Passes | Rebirth 1 | Rebirth 2 | Rebirth 3 | Rebirth 4 | Rebirth 5 |
| --- | --: | --: | --: | --: | --: |
| No passes | 0.2 h | 0.7 h | 6.5 h | 13.3 h | 27.8 h |
| 1.5x Luck (R$ 199) | 0.2 h | 0.7 h | 5.8 h | 11.6 h | 23.6 h |
| 3x Luck (R$ 499) | 0.2 h | 0.6 h | 4.0 h | 9.0 h | 18.4 h |
| 2x Coins (R$ 199) | 0.2 h | 0.7 h | 3.8 h | 7.9 h | 14.8 h |
| 2x Roll Speed (R$ 249) | 0.2 h | 0.7 h | 5.8 h | 11.5 h | 22.4 h |
| Double Roll + VIP (R$ 799) | 0.2 h | 0.6 h | 3.0 h | 7.1 h | 13.9 h |
| All of them | 0.2 h | 0.6 h | 2.1 h | 4.8 h | 9.6 h |

**Most time saved per Robux: 2x Coins** (13.1 h less to rebirth 5, 6.6 h per 100 Robux; the others, per 100 Robux: 2x Roll Speed 2.2 h, 1.5x Luck 2.1 h, 3x Luck 1.9 h, Double Roll + VIP 1.7 h). Coins are what the climb waits on (dice and upgrades), so more Coins beats more Luck.

A pass makes every cycle shorter, but it can't skip a rebirth: the dice of the next group stay locked, so a paying player meets the same walls, sooner.

**Jackpot rolls.** A Jackpot (x1,000) or Mega Jackpot (x10,000) roll is one item at that much Luck: about as good as the best of 1,000 or 10,000 normal rolls. Used at the start of a run, it gives you the turret you'd otherwise roll far into it. The table compares it with the best turret of your first 5 minutes, for the reference player at each wall:

| Player | Rolls in 5 min | Best turret after 5 min (DPS) | One Jackpot roll | One Mega Jackpot roll | Auto Roll to match it (Jackpot / Mega) |
| --- | --: | --: | --: | --: | --: |
| 0 rebirths at Desert 49 | 334 | 66.9K | 93.4K (1.4x) | 264K (4.0x) | 15 min / 2.5 h |
| 1 rebirth at Desert 89 | 334 | 1.16M | 1.04M (0.9x) | 2.81M (2.4x) | 15 min / 2.5 h |
| 2 rebirths at Snow 99 | 334 | 16.3M | 20.5M (1.3x) | 60.5M (3.7x) | 15 min / 2.5 h |
| 3 rebirths at Ocean 89 | 334 | 1.61B | 1.28B (0.8x) | 3.77B (2.3x) | 15 min / 2.5 h |

So one Jackpot is about the turret you'd have 5 minutes into a run (0.8x to 1.4x), a Mega Jackpot 2.3x to 4.0x that: a head start, not a skip, and neither moves a wall. These are averages: a single roll can miss (when no rare item hits, the roll gives a random one of the easy items).

## 8. Co-op presets

In co-op your own dice, upgrades, rebirths and passes don't count: everyone plays with the world's preset Luck, 3 turrets each and the preset's Roll Speed. A co-op run has no checkpoints, so the party must play all 100 waves in one go. *Needed* is the smallest preset Luck at which the reference player's party clears the world (each extra player adds 75% monster health and 3 turrets). The proposal is the 2-player number, rounded up: a pair has to play well, a full party has room to spare. It is never lower than today's preset, so co-op gets no harder anywhere.

| World | Preset now | Needed, 2 players | Needed, 4 players | Proposed preset | Solo, first run | Solo, at the clear |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 3 | 2.2 | 1.9 | 3 | 5.5 | 1.7 |
| Desert | 8 | 572M | 500M | 600M | 33.4K | 38.2M |
| Snow | 15 | 38.4B | 31.6B | 40B | 6.45M | 2.48B |
| Swamp | 40 | 1.76T | 1.5T | 2T | 19.9B | 211B |
| Volcano | 100 | 140T | 115T | 150T | 254B | 2.63T |
| Ocean Islands | 300 | 2.2Qa | 1.97Qa | 2.5Qa | 2.63T | 41T |
| Haunted Forest | 800 | 1.46Qi | 1.27Qi | 1.5Qi | 41T | 14.1Qa |
| Sky Realm | 2.5K | 37.2Qi | 30.3Qi | 40Qi | 292Qa | 292Qa |

**Decided 2026-12-16:** the rebirth steps (wave 50, clear Grasslands, Desert, Swamp, Sky Realm) count your solo records only (profile `Stats.HighestSoloWave` and `HighestSoloClearedWorld`), so a party with these presets can't carry a new player through all 8 worlds and 5 rebirths in a row, skipping every wall. A co-op clear still unlocks the next world for every member.
