# Balance report

Written by `tools/balance/report.py` from the tuned numbers in `tools/balance/out/tuned.json` (targets: `tools/balance/targets.json`). How the model works: `MODEL.md`. *Now* is the game data in `tools/balance/out/data.json` (dumped from `src/`), *tuned* the proposal.

## In short

- **The game now** (the data in `src/`): the reference player gets stuck at Haunted 79 with 4 rebirths and never clears all 8 worlds. The data was tuned before the model's latest inputs (the Studio measurements in `calibration.json`: since 2026-12-17, laser lines and auras hit far fewer monsters than the model guessed, and the game changes since); the tuned numbers below take them in.

- **Tuned:** rebirths at 0.5, 2.5, 6.8, 19.8, 27.9 h (targets -, -, 7, 14, 28), all 8 worlds in 28 h. Skip a rebirth and you hit a wall (0 rebirths: Grasslands 89, 1 rebirth: Desert 89, 2 rebirths: Snow 89, 3 rebirths: Ocean 89).

- **Grasslands gets harder** (your 'yes' of 2026-12-18): waves 1 to 25 stay as they were, then monsters grow 11.8% a wave instead of 3%, so a player who never rebirths gets stuck around wave 90, and the first rebirth (at wave 50) is what gets you through it. One Divine or rarer turret alone still clears every Grasslands wave; Legendary and Mythic turrets no longer do (section 2).

- **Worlds 6–8 are COMING SOON** in the game today, so until they open you get 4 rebirths (at 19.8 h) and Volcano is the end (cleared at 25.8 h) (section 1).

- **What changes:** dice need rebirths (each rebirth unlocks the next group) and get new prices; every world gets a monster strength (HealthMult, growth a wave, boss health); monsters hit walls and rooms harder as they get stronger (`StructureDamageMult` 0.057); Roll Speed gets cheaper; co-op presets get the Luck a party needs; 12 new items fill the flat stretches of the item ladder.

- **Decided 2026-12-16:** the last boss takes 2 hits to kill you (section 5); the rebirth steps count your solo records only, and co-op clears still unlock worlds (section 8).

- **Still a guess until your play log comes in:** the model's new player is stronger than the Studio bot (it first loses at wave 39, where the bot died at waves 22 to 31), so the first 25 waves are held where the game has them, not where the model would put them.


## 1. The journey: rebirths and walls

The reference player plays solo with Auto Roll and AUTO WAVE on, buys the best value die or upgrade after each run, sells half of what they roll, continues from checkpoints, and rebirths as soon as they can. They buy nothing with Robux.

|  | Needs | Now | Target | Tuned |
| --- | --- | --: | --: | --: |
| Rebirth 1 | reach wave 50 | 0.3 h | - | 0.5 h |
| Rebirth 2 | clear Grasslands | 0.9 h | - | 2.5 h |
| Rebirth 3 | clear Desert | 11.0 h | 7 h | 6.8 h |
| Rebirth 4 | clear Swamp | 28.8 h | 14 h | 19.8 h |
| Rebirth 5 | clear Sky Realm | never | 28 h | 27.9 h |
| Whole game | clear all 8 worlds | never |  | 27.9 h |

The first two rebirths have no target (-): they come when the reference player reaches wave 50 and clears Grasslands, whose climb from wave 26 puts the wall of a player with no rebirth at wave 90 (section 2).

**Ocean Islands, Haunted Forest and Sky Realm are COMING SOON in the game today** (`Data.Lobby.ComingSoon`). Until they open, Volcano is the end: the reference player has 4 rebirths at 19.8 h and clears Volcano at 25.8 h, and the next rebirth waits for the closed worlds. The numbers here are for all 8 worlds, ready for when they open.

**Walls.** From each rebirth point, the same player keeps playing without rebirthing, for up to twice as long as the next rebirth takes, or until 60 runs in a row bring nothing new. Where they end up stuck:

| Player | Played on for | Target wall | Stuck at | Best die by then | Luck |
| --- | --: | --- | --- | --- | --: |
| 0 rebirths | 4.2 h | Grasslands 90 | Grasslands 89 | Ruby | 1.87K |
| 1 rebirth | 8.6 h | Desert 90 | Desert 89 | Platinum | 480K |
| 2 rebirths | 26.4 h | Snow 90 | Snow 89 | Sunfire | 840M |
| 3 rebirths | 16.4 h | Ocean 90 | Ocean 89 | Quasar | 5.91T |

![Progress over time](progress.svg)



**The Day-7 free rebirth** of the daily streak counts as a full rebirth with nothing reset (it opens the next dice group and the next rebirth needs the next step). A player who plays a little every day gets more of them before the end, so it works as a catch-up for light players (playing without it: Sky Realm at 27.9 h):

| Plays | Free rebirths on the way | Sky Realm cleared after (hours played) |
| --- | --: | --: |
| 1 h a day | 2 | 17.7 h |
| 2 h a day | 1 | 20.4 h |
| 4 h a day | 0 | 27.9 h |

## 2. Monster strength per world

Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the existing multipliers stay). **Grasslands keeps its numbers up to wave 25** (`Keep` in `targets.json`): the Studio bot runs of 2026-12-17 ended a new player's first run at waves 22 to 31, so that stays as it is. **From wave 26 its monsters grow 11.8% a wave** (`Waves.LateGrowthFrom`, `LateGrowthPerWave`), so a player without a rebirth gets stuck around wave 90 and needs the first rebirth (wave 50) to clear it (your 'yes' of 2026-12-18 to dropping the rule that every Legendary or rarer turret clears any Grasslands round fast). One Divine or rarer turret alone still clears every Grasslands wave (the table after this one). The other worlds climb about 5% a wave, so each run starts easy and your Luck decides how far you get. A new world starts like the last world's wave *step back* (easier than the last world's end, so a world you just unlocked is playable). Every 10 waves a boss; the last boss of a world is the toughest. Boss health is set so a boss takes about as much Luck as the waves around it (Grasslands' bosses keep their size next to the waves; its last boss is fitted).

| World | Growth a wave | HealthMult | Monster wave 1 | Monster wave 99 | Last boss | Step back |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 1.030 -> 1.030, from wave 26: 1.118 | x1 | 160 -> 160 | 3.88K -> 1.63M | 1.17M -> 114M |  |
| Desert | 1.101 -> 1.050 | x621 | 9.12K -> 199K | 158M -> 31.7M | 688M -> 1.08B | 30 waves |
| Snow | 1.050 -> 1.050 | x10.7K | 11.5M -> 6.85M | 1.83B -> 1.09B | 60.4B -> 74.7B | 52 waves |
| Swamp | 1.050 -> 1.050 | x28.5K | 54.3M -> 31.9M | 8.79B -> 5.16B | 244B -> 196B | 81 waves |
| Volcano | 1.050 -> 1.050 | x112K | 261M -> 151M | 42B -> 24.2B | 695B -> 594B | 80 waves |
| Ocean Islands | 1.050 -> 1.050 | x376K | 1.26B -> 722M | 202B -> 115B | 1.45T -> 2.52T | 80 waves |
| Haunted Forest | 1.050 -> 1.050 | x2.44M | 13.8B -> 6.34B | 2.17T -> 1T | 66T -> 57.7T | 74 waves |
| Sky Realm | 1.050 -> 1.050 | x17.5M | 151B -> 56B | 24T -> 8.91T | 212T -> 169T | 73 waves |

**One turret alone on Grasslands** (your ask of 2026-12-18: "the divine to infinite turrets should be able to solo clear"). The weakest turret of each tier, alone, with no mutation, no DPS trait, no upgrade and no rebirth, against every wave, the bosses and the last boss included, at night (monsters 1.25x tougher). *Load* is how much of the turret's damage its hardest wave needs, as the model judges a wave: 1 = it just holds, above 1 the wave gets through. The tuner keeps Divine and rarer at 0.8 or less, a margin for what the model can't see.

| Tier | Turrets | Weakest | Now: hardest wave, load | Tuned: hardest wave, load | Clears alone |
| --- | --: | --- | --: | --: | --- |
| Legendary | 7 | Hexbolt Arbalest | wave 100: 1.29 | wave 100: 97.95 | no |
| Mythic | 6 | Nebula Needler | wave 100: 0.28 | wave 100: 4.18 | no |
| Divine | 5 | Starbinder Arbalest | wave 100: 0.55 | wave 100: 0.62 | yes |
| Celestial | 4 | Comet Tail Prism | wave 100: 0.28 | wave 100: 0.28 | yes |
| Cosmic | 5 | Event Horizon Emitter | wave 100: 0.24 | wave 100: 0.24 | yes |
| Infinite | 3 | Omega Paradox Engine | wave 100: 0.22 | wave 100: 0.22 | yes |

## 3. Dice: each rebirth unlocks the next group

A die now needs a number of rebirths before you can buy it. That is the ceiling that makes a rebirth necessary: without one, your Luck stops growing and the monsters keep getting stronger. Prices climb inside a group so each rebirth comes at its target hour.

| Die | Luck | Rebirths needed | Price now | Price tuned |
| --- | --: | --: | --: | --: |
| Wooden | 1 | 0 | 0 | 0 |
| Stone | 2 | 0 | 100 | 100 |
| Iron | 5 | 0 | 250 | 250 |
| Gold | 12 | 0 | 1.3K | 1.3K |
| Emerald | 30 | 0 | 7.9K | 7.9K |
| Sapphire | 75 | 0 | 46K | 46K |
| Ruby | 200 | 0 | 300K | 300K |
| Amethyst | 500 | 1 | 1.8M | 1.8M |
| Obsidian | 1.5K | 1 | 3.5M | 3.5M |
| Crystal | 5K | 1 | 7.2M | 7.2M |
| Platinum | 20K | 1 | 16M | 16M |
| Diamond | 100K | 2 | 33M | 39M |
| Starsteel | 500K | 2 | 86M | 100M |
| Moonstone | 3M | 2 | 250M | 300M |
| Sunfire | 20M | 2 | 790M | 940M |
| Aurora | 150M | 3 | 1.2B | 1.4B |
| Eclipse | 1.2B | 3 | 1.8B | 2.1B |
| Nebula | 10B | 3 | 2.7B | 3.2B |
| Quasar | 100B | 3 | 8.8B | 4.8B |
| Pulsar | 1.5T | 4 | 66B | 12B |
| Singularity | 25T | 4 | 360B | 65B |
| Chrono | 500T | 4 | 2.2T | 390B |
| Astral | 10Qa | 4 | 13T | 2.4T |
| Omniverse | 100Qa | 5 | 20T | 3.6T |
| Infinity | 1Qi | 5 | 30T | 5.4T |

**After the 5th rebirth** (the post-game) the dice of the last group are priced by carrying on the price growth of the groups before. The reference player climbs back to a Sky Realm clear 5.5 h after that rebirth, skips Omniverse (it can afford the next die by then), buys Infinity 5.5 h after it.

## 4. Upgrades: what a Coin buys

Defence = the damage a second of your best turrets. Your best turret's DPS grows about as the square root of (Luck x rolls) (the item data: DPS ~ rarity^0.5), so +20% Luck or +20% roll speed is worth about +9.5% defence, while +10% turret damage is +10%. *Coins per +10%* is the price of 10% more defence at that hex: lower is better value.

| Branch | Hex | Gives | Cost | Defence | Coins per +10% |
| --- | --: | --: | --: | --: | --: |
| Luck | 1 | +60% | 150 | x1.263 | 61 |
| Luck | 2 | +60% | 800 | x1.171 | 482 |
| Luck | 3 | +90% | 4K | x1.186 | 2.24K |
| Luck | 4 | +90% | 20K | x1.135 | 15K |
| Luck | 5 | +120% | 100K | x1.139 | 73.1K |
| Luck | 6 | +150% | 600K | x1.134 | 454K |
| Luck | 7 | +180% | 4M | x1.126 | 3.22M |
| Luck | 8 | +240% | 30M | x1.132 | 23.1M |
| Luck | 9 | +300% | 250M | x1.128 | 197M |
| Luck | 10 | +360% | 2.5B | x1.121 | 2.08B |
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
| Roll Speed | 1 | +8% | 30 | x1.035 | 84 |
| Roll Speed | 2 | +8% | 300 | x1.037 | 782 |
| Roll Speed | 3 | +10% | 2K | x1.051 | 3.83K |
| Roll Speed | 4 | +10% | 12K | x1.057 | 20.7K |
| Roll Speed | 5 | +12% | 80K | x1.079 | 101K |
| Roll Speed | 6 | +12% | 600K | x1.094 | 639K |

**Roll Speed is the worst buy in the tree.** A hex gives less defence than the Luck hex in the same place and costs more. *Fair* is the price at which it buys as much defence per Coin as that Luck hex; the proposal is 1.5x fair (faster rolls also feel better), rounded. The last two columns are when the reference player buys the hex, in minutes after a rebirth (the median over their cycles).

| Roll Speed hex | Gives | Cost now | Fair | Proposed | Bought after (now) | Bought after (proposed) |
| --: | --: | --: | --: | --: | --: | --: |
| 1 | +8% | 30 | 22 | 30 | 7 min | 7 min |
| 2 | +8% | 300 | 185 | 300 | 7 min | 7 min |
| 3 | +10% | 2K | 1.17K | 2K | 7 min | 7 min |
| 4 | +10% | 12K | 8.74K | 12K | 7 min | 7 min |
| 5 | +12% | 80K | 58.1K | 80K | 41 min | 41 min |
| 6 | +12% | 600K | 426K | 600K | 46 min | 46 min |

Every upgrade hex is cheap next to the dice, so the whole tree is bought again within a few hours of each rebirth either way. The new prices move Roll Speed up in that climb, next to the Luck hexes, instead of last.

## 5. How much damage monsters do

**To you.** A hit on a player = the monster's Damage x DamageGrowthPerWave^(wave - 1) x EnemyDamageMult (3) x horde 0.4 x DamageTakenMult (0.4). Your health = 100 x 1.025^(wave - 1) x the world's PlayerHealthMult. At most 5 monsters can hit you in 1.6 s. Seconds to die = standing in the middle of the horde, no upgrades, no regeneration.

| World | Wave 1 | Wave 50 | Wave 99 | Last boss now: hits to kill you | Last boss, tuned |
| --- | --: | --: | --: | --: | --: |
| Grasslands | 13 s | 11 s | 11 s | 2 (58% a hit) | 2 (58% a hit) |
| Desert | 13 s | 11 s | 10 s | 2 (64% a hit) | 2 (64% a hit) |
| Snow | 13 s | 11 s | 10 s | 2 (66% a hit) | 2 (66% a hit) |
| Swamp | 13 s | 10 s | 9 s | 2 (73% a hit) | 2 (73% a hit) |
| Volcano | 13 s | 10 s | 9 s | 2 (71% a hit) | 2 (71% a hit) |
| Ocean Islands | 13 s | 10 s | 9 s | 2 (79% a hit) | 2 (79% a hit) |
| Haunted Forest | 13 s | 10 s | 9 s | 2 (78% a hit) | 2 (78% a hit) |
| Sky Realm | 13 s | 9 s | 8 s | 2 (86% a hit) | 2 (86% a hit) |

That already scales with the waves and stays about the same through the game, so it isn't changed: the turrets decide how many monsters reach you, the walls and rooms how long you can hide.

**The last boss takes 2 hits** to kill you (your ask of 2026-12-16; targets `FinalBossHits`): its hit is 58–86% of your health in every world with no Health upgrades, so a player at full health lives through one hit. `Combat.FinalBossDamageTakenMult` 0.097 for the boss of wave 100 only; the other bosses keep `BossDamageTakenMult` 0.25. Health upgrades (the tree and Rebirth Stats) give more hits, and so does Iron Skin.

**To your walls and rooms.** Today a monster hits a structure for its raw damage (no growth with your progress), while structures grow with their rarity. A frontier structure is soon out of reach: nothing can break an Epic room after the first worlds. The proposal: a monster hits structures for its damage x the same HealthMult x growth^(wave - 1) its health gets, x `Combat.StructureDamageMult`, and never less than today's hit (so the first waves of Grasslands stay as they are). Then a structure at your frontier lasts about the same time all game:

| Player at their wall | Where | Best wall or room (health) | Hit now | 10 attackers break it in | Hit proposed | 10 attackers, proposed |
| --- | --- | --: | --: | --: | --: | --: |
| 0 rebirths | Grasslands 89 | 513K | 62 | 829 s | 1.01K | 51 s |
| 1 rebirth | Desert 89 | 5.83M | 116 | 5,033 s | 31.4K | 19 s |
| 2 rebirths | Snow 89 | 228M | 195 | 116,993 s | 908K | 25 s |
| 3 rebirths | Ocean 89 | 8.84B | 383 | 2,305,368 s | 53M | 17 s |

`Combat.StructureDamageMult` = 0.057 puts the middle of that column at about 25 s.

## 6. The item ladder: turrets and structures to grow into

Your best turret is about the rarest one you roll in a run: rarity N about Luck x rolls. As your Luck grows, a new turret should come into reach every few times your Luck multiplies. Where the next turret is 15x or more rarer than the last, more Luck gives you nothing until you reach it: a flat stretch. The model looks for them along the reference player's way (from their first run in a world to their last).

**No flat stretch is left:** in every world the next turret is less than 15x rarer than the last.

**12 new items fill the stretches that were flat before** (they are in the data, so every number in this report already counts them). Each is a role that hits crowds, so it raises your damage against the horde too, not only against bosses. *In reach* is when the reference player can first expect one in a run (Luck x 3,000 rolls reaches its rarity).

| Item | Category | Role / kind | Tier | Odds | In reach |
| --- | --- | --- | --- | --: | --- |
| Thunderforge Railgun | Turret | Sniper | Mythic | 1 in 2.5B | 6.5 h, Desert, 2 rebirths |
| Starbinder Arbalest | Turret | Ballista | Divine | 1 in 3T | 19.1 h, Snow, 3 rebirths |
| Stormglass Keep | Structure | Room | Divine | 1 in 3T | 19.1 h, Snow, 3 rebirths |
| Dawnward Rampart | Structure | Wall | Divine | 1 in 15T | 19.1 h, Snow, 3 rebirths |
| Seraphfall Mortar | Turret | Mortar | Divine | 1 in 80T | 19.1 h, Snow, 3 rebirths |
| Celestine Barricade | Structure | Barricade | Celestial | 1 in 1.2Qa | 19.8 h, Swamp, 3 rebirths |
| Comet Tail Prism | Turret | Beam | Celestial | 1 in 3.5Qa | 25.8 h, Volcano, 4 rebirths |
| Aurora Halo Lance | Turret | Sniper | Celestial | 1 in 20Qa | 25.8 h, Volcano, 4 rebirths |
| Blackstar Barricade | Structure | Barricade | Cosmic | 1 in 1.5Qi | 26.5 h, Ocean Islands, 4 rebirths |
| Supernova Howitzer | Turret | Cannon | Cosmic | 1 in 2Qi | 26.5 h, Ocean Islands, 4 rebirths |
| Starstorm Coil | Turret | Tesla | Cosmic | 1 in 10Qi | 27.1 h, Haunted Forest, 4 rebirths |
| Starwheel Hall | Structure | Room | Cosmic | 1 in 10Qi | 27.1 h, Haunted Forest, 4 rebirths |

## 7. What the Robux passes change

The same reference player with each pass. Hours to each rebirth (tuned numbers).

| Passes | Rebirth 1 | Rebirth 2 | Rebirth 3 | Rebirth 4 | Rebirth 5 |
| --- | --: | --: | --: | --: | --: |
| No passes | 0.5 h | 2.5 h | 6.8 h | 19.8 h | 27.9 h |
| Nonstop Rolling (R$ 1,000) | 0.5 h | 2.5 h | 6.8 h | 17.4 h | 24.5 h |
| 1.5x Luck (R$ 199) | 0.5 h | 2.3 h | 6.7 h | 17.2 h | 24.3 h |
| 3x Luck (R$ 499) | 0.6 h | 1.9 h | 5.2 h | 15.5 h | 22.6 h |
| 2x Coins (R$ 199) | 0.5 h | 2.0 h | 5.0 h | 12.6 h | 18.5 h |
| 2x Roll Speed (R$ 249) | 0.5 h | 2.5 h | 6.6 h | 17.3 h | 23.8 h |
| Double Roll + VIP (R$ 799) | 0.6 h | 1.4 h | 4.0 h | 10.8 h | 17.2 h |
| All of them | 0.3 h | 1.0 h | 2.5 h | 5.7 h | 9.8 h |

**Most time saved per Robux: 2x Coins** (9.4 h less to rebirth 5, 4.7 h per 100 Robux; the others, per 100 Robux: 1.5x Luck 1.8 h, 2x Roll Speed 1.7 h, Double Roll + VIP 1.3 h, 3x Luck 1.1 h, Nonstop Rolling 0.3 h). Coins are what the climb waits on (dice and upgrades), so more Coins beats more Luck.

A pass makes every cycle shorter, but it can't skip a rebirth: the dice of the next group stay locked, so a paying player meets the same walls, sooner.

**Jackpot rolls.** A Jackpot (x1,000) or Mega Jackpot (x10,000) roll is one item at that much Luck: about as good as the best of 1,000 or 10,000 normal rolls. Used at the start of a run, it gives you the turret you'd otherwise roll far into it. The table compares it with the best turret of your first 5 minutes, for the reference player at each wall:

| Player | Rolls in 5 min | Best turret after 5 min (DPS) | One Jackpot roll | One Mega Jackpot roll | Auto Roll to match it (Jackpot / Mega) |
| --- | --: | --: | --: | --: | --: |
| 0 rebirths at Grasslands 89 | 334 | 125K | 148K (1.2x) | 397K (3.2x) | 15 min / 2.5 h |
| 1 rebirth at Desert 89 | 334 | 1.66M | 1.72M (1.0x) | 3.36M (2.0x) | 15 min / 2.5 h |
| 2 rebirths at Snow 89 | 334 | 39.6M | 30.7M (0.8x) | 102M (2.6x) | 15 min / 2.5 h |
| 3 rebirths at Ocean 89 | 334 | 2.12B | 1.84B (0.9x) | 6.33B (3.0x) | 15 min / 2.5 h |

So one Jackpot is about the turret you'd have 5 minutes into a run (0.8x to 1.2x), a Mega Jackpot 2.0x to 3.2x that: a head start, not a skip, and neither moves a wall. These are averages: a single roll can miss (when no rare item hits, the roll gives a random one of the easy items).

## 8. Co-op presets

In co-op your own dice, upgrades, rebirths and passes don't count: everyone plays with the world's preset Luck, 3 turrets each and the preset's Roll Speed. A co-op run has no checkpoints, so the party must play all 100 waves in one go. *Needed* is the smallest preset Luck at which the reference player's party clears the world (each extra player adds 75% monster health and 3 turrets). The proposal is the 2-player number, rounded up: a pair has to play well, a full party has room to spare. It is never lower than today's preset, so co-op gets no harder anywhere.

| World | Preset now | Needed, 2 players | Needed, 4 players | Proposed preset | Solo, first run | Solo, at the clear |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 30 | 220K | 187K | 250K | 5.5 | 57.8K |
| Desert | 600M | 167M | 140M | 600M | 23.1K | 13.1M |
| Snow | 200B | 400B | 282B | 500B | 3.27M | 52.1B |
| Swamp | 5T | 4.11T | 3.5T | 5T | 452B | 452B |
| Volcano | 250T | 125T | 104T | 250T | 1.08B | 106T |
| Ocean Islands | 2.5Qa | 3.88Qa | 3.36Qa | 4Qa | 1.84Qa | 1.84Qa |
| Haunted Forest | 2Qi | 2.16Qi | 1.65Qi | 2.5Qi | 38.1Qa | 38.1Qa |
| Sky Realm | 75Qi | 54.3Qi | 48.4Qi | 75Qi | 788Qa | 788Qa |

**Decided 2026-12-16:** the rebirth steps (wave 50, clear Grasslands, Desert, Swamp, Sky Realm) count your solo records only (profile `Stats.HighestSoloWave` and `HighestSoloClearedWorld`), so a party with these presets can't carry a new player through all 8 worlds and 5 rebirths in a row, skipping every wall. A co-op clear still unlocks the next world for every member.
