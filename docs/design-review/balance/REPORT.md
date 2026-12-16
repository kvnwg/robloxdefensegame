# Balance report

Written by `tools/balance/report.py` from the tuned numbers in `tools/balance/out/tuned.json` (targets: `tools/balance/targets.json`). How the model works: `MODEL.md`. *Now* is the game data in `tools/balance/out/data.json` (dumped from `src/`), *tuned* the proposal.

## In short

- **The game now** (the data in `src/`): the reference player gets stuck at Desert 99 with 2 rebirths and never clears all 8 worlds. The data was tuned before the game changed (the Run Shop's boosts are gone, rolls happen only during waves); the tuned numbers below fix that.

- **Tuned:** rebirths at 0.3, 0.8, 6.4, 13.9, 28.5 h (targets -, -, 7, 14, 28), all 8 worlds in 29 h. Skip a rebirth and you hit a wall (0 rebirths: Desert 39, 1 rebirth: Desert 87, 2 rebirths: Snow 89, 3 rebirths: Ocean 89).

- **Grasslands stays as it is**, so every Legendary or rarer turret still clears any Grasslands round fast (your ask of 2026-12-15; section 2). The first two rebirths (wave 50, a Grasslands clear) come within the first hour, and the climb that makes rebirths necessary starts in Desert.

- **Worlds 6–8 are COMING SOON** in the game today, so until they open you get 4 rebirths (at 13.9 h) and Volcano is the end (cleared at 21.0 h) (section 1).

- **What changes:** dice need rebirths (each rebirth unlocks the next group) and get new prices; every world after Grasslands gets a monster strength (HealthMult, growth a wave, boss health); monsters hit walls and rooms harder as they get stronger (`StructureDamageMult` 0.048); Roll Speed gets cheaper; co-op presets get the Luck a party needs; 12 new items fill the flat stretches of the item ladder.

- **Decided 2026-12-16:** the last boss takes 2 hits to kill you (section 5); the rebirth steps count your solo records only, and co-op clears still unlock worlds (section 8).

- **To decide:** if you'd rather have the first wall in Grasslands after all (then one Legendary turret alone needs minutes to hours for late Grasslands).


## 1. The journey: rebirths and walls

The reference player plays solo with Auto Roll and AUTO WAVE on, buys the best value die or upgrade after each run, sells half of what they roll, continues from checkpoints, and rebirths as soon as they can. They buy nothing with Robux.

|  | Needs | Now | Target | Tuned |
| --- | --- | --: | --: | --: |
| Rebirth 1 | reach wave 50 | 0.3 h | - | 0.3 h |
| Rebirth 2 | clear Grasslands | 0.8 h | - | 0.8 h |
| Rebirth 3 | clear Desert | never | 7 h | 6.4 h |
| Rebirth 4 | clear Swamp | never | 14 h | 13.9 h |
| Rebirth 5 | clear Sky Realm | never | 28 h | 28.5 h |
| Whole game | clear all 8 worlds | never |  | 28.5 h |

The first two rebirths have no target (-): Grasslands keeps its numbers (section 2), so they come within the first hour. The climb that makes rebirths necessary starts in Desert.

**Ocean Islands, Haunted Forest and Sky Realm are COMING SOON in the game today** (`Data.Lobby.ComingSoon`). Until they open, Volcano is the end: the reference player has 4 rebirths at 13.9 h and clears Volcano at 21.0 h, and the next rebirth waits for the closed worlds. The numbers here are for all 8 worlds, ready for when they open.

**Walls.** From each rebirth point, the same player keeps playing without rebirthing, for up to twice as long as the next rebirth takes, or until 60 runs in a row bring nothing new. Where they end up stuck:

| Player | Played on for | Target wall | Stuck at | Best die by then | Luck |
| --- | --: | --- | --- | --- | --: |
| 0 rebirths | 1.1 h |  | Desert 39 | Ruby | 667 |
| 1 rebirth | 11.9 h | Desert 90 | Desert 87 | Platinum | 183K |
| 2 rebirths | 15.5 h | Snow 90 | Snow 89 | Sunfire | 312M |
| 3 rebirths | 29.3 h | Ocean 90 | Ocean 89 | Quasar | 2.44T |

A wall with no target is measured, not aimed at. With 0 rebirths you rebirth at wave 50 long before you would reach it.

![Progress over time](progress.svg)



**The Day-7 free rebirth** of the daily streak counts as a full rebirth with nothing reset (it opens the next dice group and the next rebirth needs the next step). A player who plays a little every day gets more of them before the end, so it works as a catch-up for light players (playing without it: Sky Realm at 28.5 h):

| Plays | Free rebirths on the way | Sky Realm cleared after (hours played) |
| --- | --: | --: |
| 1 h a day | 2 | 19.6 h |
| 2 h a day | 1 | 24.4 h |
| 4 h a day | 0 | 28.5 h |

## 2. Monster strength per world

Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the existing multipliers stay). **Grasslands keeps its numbers** (pinned in `targets.json`): it is the easy first world, where every Legendary or rarer turret clears any round fast (your ask of 2026-12-15, the table after this one). **Desert climbs 10% a wave**: it starts like Grasslands' wave 90 and its 100 waves cover the whole way from a player who just cleared Grasslands to a player with 2 rebirths. The other worlds climb about 5% a wave, so each run starts easy and your Luck decides how far you get. A new world starts like the last world's wave *step back* (easier than the last world's end, so a world you just unlocked is playable). Every 10 waves a boss; the last boss of a world is the toughest. Boss health is set so a boss takes about as much Luck as the waves around it.

| World | Growth a wave | HealthMult | Monster wave 1 | Monster wave 99 | Last boss | Step back |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 1.030 -> 1.030 | x1 | 160 -> 160 | 3.88K -> 3.88K | 1.17M -> 1.17M |  |
| Desert | 1.121 -> 1.097 | x28.5 | 8.32K -> 9.12K | 809M -> 110M | 3.82B -> 630M | 7 waves |
| Snow | 1.050 -> 1.050 | x9.47K | 34.7M -> 6.06M | 5.54B -> 968M | 138B -> 35.3B | 43 waves |
| Swamp | 1.050 -> 1.050 | x26.7K | 206M -> 29.9M | 33.3B -> 4.84B | 1.01T -> 147B | 80 waves |
| Volcano | 1.050 -> 1.050 | x111K | 1.23B -> 149M | 198B -> 24B | 4.03T -> 543B | 80 waves |
| Ocean Islands | 1.050 -> 1.050 | x393K | 7.45B -> 755M | 1.19T -> 120B | 9.71T -> 1.16T | 79 waves |
| Haunted Forest | 1.050 -> 1.050 | x3.51M | 88.7B -> 9.13B | 14T -> 1.44T | 390T -> 37.3T | 68 waves |
| Sky Realm | 1.050 -> 1.050 | x34.6M | 1.06T -> 111B | 169T -> 17.6T | 1.08Qa -> 120T | 68 waves |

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
| Gold | 12 | 0 | 56K | 56K |
| Emerald | 30 | 0 | 97K | 97K |
| Sapphire | 75 | 0 | 170K | 170K |
| Ruby | 200 | 0 | 300K | 300K |
| Amethyst | 500 | 1 | 1.8M | 1.8M |
| Obsidian | 1.5K | 1 | 3.5M | 3.5M |
| Crystal | 5K | 1 | 7.2M | 7.2M |
| Platinum | 20K | 1 | 16M | 16M |
| Diamond | 100K | 2 | 78M | 27M |
| Starsteel | 500K | 2 | 200M | 72M |
| Moonstone | 3M | 2 | 600M | 210M |
| Sunfire | 20M | 2 | 1.9B | 660M |
| Aurora | 150M | 3 | 1.1B | 1.1B |
| Eclipse | 1.2B | 3 | 3.7B | 3.7B |
| Nebula | 10B | 3 | 13B | 13B |
| Quasar | 100B | 3 | 53B | 53B |
| Pulsar | 1.5T | 4 | 210B | 100B |
| Singularity | 25T | 4 | 1.2T | 560B |
| Chrono | 500T | 4 | 6.9T | 3.4T |
| Astral | 10Qa | 4 | 42T | 20T |
| Omniverse | 100Qa | 5 | 63T | 30T |
| Infinity | 1Qi | 5 | 94T | 45T |

**After the 5th rebirth** (the post-game) the dice of the last group are priced by carrying on the price growth of the groups before. The reference player climbs back to a Sky Realm clear 8.5 h after that rebirth, buys Omniverse 8.3 h after it, buys Infinity 9.2 h after it.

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
| Roll Speed | 1 | +8% | 80 | x1.035 | 224 |
| Roll Speed | 2 | +8% | 600 | x1.037 | 1.56K |
| Roll Speed | 3 | +10% | 3K | x1.051 | 5.74K |
| Roll Speed | 4 | +10% | 20K | x1.057 | 34.4K |
| Roll Speed | 5 | +12% | 120K | x1.079 | 151K |
| Roll Speed | 6 | +12% | 800K | x1.094 | 852K |

**Roll Speed is the worst buy in the tree.** A hex gives less defence than the Luck hex in the same place and costs more. *Fair* is the price at which it buys as much defence per Coin as that Luck hex; the proposal is 1.5x fair (faster rolls also feel better), rounded. The last two columns are when the reference player buys the hex, in minutes after a rebirth (the median over their cycles).

| Roll Speed hex | Gives | Cost now | Fair | Proposed | Bought after (now) | Bought after (proposed) |
| --: | --: | --: | --: | --: | --: | --: |
| 1 | +8% | 80 | 56 | 80 | 16 min | 16 min |
| 2 | +8% | 600 | 382 | 600 | 16 min | 16 min |
| 3 | +10% | 3K | 2.07K | 3K | 16 min | 16 min |
| 4 | +10% | 20K | 13.7K | 20K | 22 min | 22 min |
| 5 | +12% | 120K | 83.7K | 120K | 22 min | 22 min |
| 6 | +12% | 800K | 571K | 800K | 35 min | 35 min |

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

| Player at their wall | Where | Best structure (health) | Hit now | 10 attackers break it in | Hit proposed | 10 attackers, proposed |
| --- | --- | --: | --: | --: | --: | --: |
| 0 rebirths | Desert 39 | 319K | 32 | 992 s | 566 | 56 s |
| 1 rebirth | Desert 87 | 3.84M | 110 | 3,491 s | 49K | 8 s |
| 2 rebirths | Snow 89 | 170M | 195 | 87,262 s | 676K | 25 s |
| 3 rebirths | Ocean 89 | 6.5B | 383 | 1,694,069 s | 46.6M | 14 s |

`Combat.StructureDamageMult` = 0.048 puts the middle of that column at about 25 s.

## 6. The item ladder: turrets and structures to grow into

Your best turret is about the rarest one you roll in a run: rarity N about Luck x rolls. As your Luck grows, a new turret should come into reach every few times your Luck multiplies. Where the next turret is 15x or more rarer than the last, more Luck gives you nothing until you reach it: a flat stretch. The model looks for them along the reference player's way (from their first run in a world to their last).

**No flat stretch is left:** in every world the next turret is less than 15x rarer than the last.

**12 new items fill the stretches that were flat before** (they are in the data, so every number in this report already counts them). Each is a role that hits crowds, so it raises your damage against the horde too, not only against bosses. *In reach* is when the reference player can first expect one in a run (Luck x 3,000 rolls reaches its rarity).

| Item | Category | Role / kind | Tier | Odds | In reach |
| --- | --- | --- | --- | --: | --- |
| Thunderforge Railgun | Turret | Sniper | Mythic | 1 in 2.5B | 4.6 h, Desert, 2 rebirths |
| Starbinder Arbalest | Turret | Ballista | Divine | 1 in 3T | 12.6 h, Snow, 3 rebirths |
| Stormglass Keep | Structure | Room | Divine | 1 in 3T | 12.6 h, Snow, 3 rebirths |
| Dawnward Rampart | Structure | Wall | Divine | 1 in 15T | 13.7 h, Swamp, 3 rebirths |
| Seraphfall Mortar | Turret | Mortar | Divine | 1 in 80T | 13.9 h, Swamp, 3 rebirths |
| Celestine Barricade | Structure | Barricade | Celestial | 1 in 1.2Qa | 21.0 h, Volcano, 4 rebirths |
| Comet Tail Prism | Turret | Beam | Celestial | 1 in 3.5Qa | 21.0 h, Volcano, 4 rebirths |
| Aurora Halo Lance | Turret | Sniper | Celestial | 1 in 20Qa | 21.9 h, Ocean Islands, 4 rebirths |
| Blackstar Barricade | Structure | Barricade | Cosmic | 1 in 1.5Qi | 24.0 h, Haunted Forest, 4 rebirths |
| Supernova Howitzer | Turret | Cannon | Cosmic | 1 in 2Qi | 24.0 h, Haunted Forest, 4 rebirths |
| Starstorm Coil | Turret | Tesla | Cosmic | 1 in 10Qi | 25.9 h, Haunted Forest, 4 rebirths |
| Starwheel Hall | Structure | Room | Cosmic | 1 in 10Qi | 25.9 h, Haunted Forest, 4 rebirths |

## 7. What the Robux passes change

The same reference player with each pass. Hours to each rebirth (tuned numbers).

| Passes | Rebirth 1 | Rebirth 2 | Rebirth 3 | Rebirth 4 | Rebirth 5 |
| --- | --: | --: | --: | --: | --: |
| No passes | 0.3 h | 0.8 h | 6.4 h | 13.9 h | 28.5 h |
| Nonstop Rolling (R$ 1,000) | 0.3 h | 0.8 h | 6.1 h | 14.8 h | 29.1 h |
| 1.5x Luck (R$ 199) | 0.3 h | 0.8 h | 5.6 h | 12.3 h | 25.1 h |
| 3x Luck (R$ 499) | 0.2 h | 0.9 h | 4.3 h | 10.8 h | 21.1 h |
| 2x Coins (R$ 199) | 0.3 h | 0.8 h | 3.7 h | 8.8 h | 17.5 h |
| 2x Roll Speed (R$ 249) | 0.3 h | 0.8 h | 5.8 h | 12.5 h | 25.3 h |
| Double Roll + VIP (R$ 799) | 0.2 h | 0.9 h | 3.6 h | 7.6 h | 16.2 h |
| All of them | 0.2 h | 0.7 h | 2.3 h | 5.0 h | 9.3 h |

**Most time saved per Robux: 2x Coins** (11.0 h less to rebirth 5, 5.5 h per 100 Robux; the others, per 100 Robux: 1.5x Luck 1.7 h, Double Roll + VIP 1.5 h, 3x Luck 1.5 h, 2x Roll Speed 1.3 h, Nonstop Rolling -0.1 h). Coins are what the climb waits on (dice and upgrades), so more Coins beats more Luck.

A pass makes every cycle shorter, but it can't skip a rebirth: the dice of the next group stay locked, so a paying player meets the same walls, sooner.

**Jackpot rolls.** A Jackpot (x1,000) or Mega Jackpot (x10,000) roll is one item at that much Luck: about as good as the best of 1,000 or 10,000 normal rolls. Used at the start of a run, it gives you the turret you'd otherwise roll far into it. The table compares it with the best turret of your first 5 minutes, for the reference player at each wall:

| Player | Rolls in 5 min | Best turret after 5 min (DPS) | One Jackpot roll | One Mega Jackpot roll | Auto Roll to match it (Jackpot / Mega) |
| --- | --: | --: | --: | --: | --: |
| 0 rebirths at Desert 39 | 334 | 58.4K | 84.7K (1.5x) | 234K (4.0x) | 15 min / 2.5 h |
| 1 rebirth at Desert 87 | 334 | 1.16M | 1.16M (1.0x) | 2.78M (2.4x) | 15 min / 2.5 h |
| 2 rebirths at Snow 89 | 334 | 16.3M | 20.6M (1.3x) | 60.3M (3.7x) | 15 min / 2.5 h |
| 3 rebirths at Ocean 89 | 334 | 1.61B | 1.26B (0.8x) | 3.76B (2.3x) | 15 min / 2.5 h |

So one Jackpot is about the turret you'd have 5 minutes into a run (0.8x to 1.5x), a Mega Jackpot 2.3x to 4.0x that: a head start, not a skip, and neither moves a wall. These are averages: a single roll can miss (when no rare item hits, the roll gives a random one of the easy items).

## 8. Co-op presets

In co-op your own dice, upgrades, rebirths and passes don't count: everyone plays with the world's preset Luck, 3 turrets each and the preset's Roll Speed. A co-op run has no checkpoints, so the party must play all 100 waves in one go. *Needed* is the smallest preset Luck at which the reference player's party clears the world (each extra player adds 75% monster health and 3 turrets). The proposal is the 2-player number, rounded up: a pair has to play well, a full party has room to spare. It is never lower than today's preset, so co-op gets no harder anywhere.

| World | Preset now | Needed, 2 players | Needed, 4 players | Proposed preset | Solo, first run | Solo, at the clear |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 3 | 30 | 26 | 30 | 5.5 | 828 |
| Desert | 600M | 332M | 287M | 600M | 1.1K | 31M |
| Snow | 40B | 65.2B | 55.9B | 75B | 5.25M | 2.48B |
| Swamp | 2T | 1.26T | 1.04T | 2T | 19.9B | 211B |
| Volcano | 150T | 65.4T | 53.8T | 150T | 413M | 2.63T |
| Ocean Islands | 2.5Qa | 1.18Qa | 1.04Qa | 2.5Qa | 2.63T | 41T |
| Haunted Forest | 1.5Qi | 576Qa | 490Qa | 1.5Qi | 41T | 14.1Qa |
| Sky Realm | 40Qi | 22.4Qi | 17.7Qi | 40Qi | 14.1Qa | 292Qa |

**Decided 2026-12-16:** the rebirth steps (wave 50, clear Grasslands, Desert, Swamp, Sky Realm) count your solo records only (profile `Stats.HighestSoloWave` and `HighestSoloClearedWorld`), so a party with these presets can't carry a new player through all 8 worlds and 5 rebirths in a row, skipping every wall. A co-op clear still unlocks the next world for every member.
