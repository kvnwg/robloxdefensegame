# Balance report

Written by `tools/balance/report.py` from the tuned numbers in `tools/balance/out/tuned.json` (targets: `tools/balance/targets.json`). How the model works: `MODEL.md`. *Now* is the game data in `tools/balance/out/data.json` (dumped from `src/`), *tuned* the proposal.

## In short

- **The game now** (the data in `src/`): the reference player clears all 8 worlds in 27.9 h.

- **Tuned:** rebirths at 0.3, 0.8, 6.6, 16.9, 27.9 h (targets -, -, 7, 14, 28), all 8 worlds in 28 h. Skip a rebirth and you hit a wall (0 rebirths: Desert 45, 1 rebirth: Desert 88, 2 rebirths: Snow 89, 3 rebirths: Ocean 89).

- **Grasslands stays as it is**, so every Legendary or rarer turret still clears any Grasslands round fast (your ask of 2026-12-15; section 2). The first two rebirths (wave 50, a Grasslands clear) come within the first hour, and the climb that makes rebirths necessary starts in Desert.

- **Worlds 6–8 are COMING SOON** in the game today, so until they open you get 4 rebirths (at 16.9 h) and Volcano is the end (cleared at 22.2 h) (section 1).

- **What changes:** dice need rebirths (each rebirth unlocks the next group) and get new prices; every world after Grasslands gets a monster strength (HealthMult, growth a wave, boss health); monsters hit walls and rooms harder as they get stronger (`StructureDamageMult` 0.034); Roll Speed gets cheaper; co-op presets get the Luck a party needs; 12 new items fill the flat stretches of the item ladder.

- **Decided 2026-12-16:** the last boss takes 2 hits to kill you (section 5); the rebirth steps count your solo records only, and co-op clears still unlock worlds (section 8).

- **To decide:** if you'd rather have the first wall in Grasslands after all (then one Legendary turret alone needs minutes to hours for late Grasslands).


## 1. The journey: rebirths and walls

The reference player plays solo with Auto Roll and AUTO WAVE on, buys the best value die or upgrade after each run, sells half of what they roll, continues from checkpoints, and rebirths as soon as they can. They buy nothing with Robux.

|  | Needs | Now | Target | Tuned |
| --- | --- | --: | --: | --: |
| Rebirth 1 | reach wave 50 | 0.3 h | - | 0.3 h |
| Rebirth 2 | clear Grasslands | 0.8 h | - | 0.8 h |
| Rebirth 3 | clear Desert | 6.6 h | 7 h | 6.6 h |
| Rebirth 4 | clear Swamp | 16.9 h | 14 h | 16.9 h |
| Rebirth 5 | clear Sky Realm | 27.9 h | 28 h | 27.9 h |
| Whole game | clear all 8 worlds | 27.9 h |  | 27.9 h |

The first two rebirths have no target (-): Grasslands keeps its numbers (section 2), so they come within the first hour. The climb that makes rebirths necessary starts in Desert.

**Ocean Islands, Haunted Forest and Sky Realm are COMING SOON in the game today** (`Data.Lobby.ComingSoon`). Until they open, Volcano is the end: the reference player has 4 rebirths at 16.9 h and clears Volcano at 22.2 h, and the next rebirth waits for the closed worlds. The numbers here are for all 8 worlds, ready for when they open.

**Walls.** From each rebirth point, the same player keeps playing without rebirthing, for up to twice as long as the next rebirth takes, or until 60 runs in a row bring nothing new. Where they end up stuck:

| Player | Played on for | Target wall | Stuck at | Best die by then | Luck |
| --- | --: | --- | --- | --- | --: |
| 0 rebirths | 1.0 h |  | Desert 45 | Ruby | 1.96K |
| 1 rebirth | 12.1 h | Desert 90 | Desert 88 | Platinum | 480K |
| 2 rebirths | 21.1 h | Snow 90 | Snow 89 | Sunfire | 840M |
| 3 rebirths | 22.5 h | Ocean 90 | Ocean 89 | Quasar | 6.56T |

A wall with no target is measured, not aimed at. With 0 rebirths you rebirth at wave 50 long before you would reach it.

![Progress over time](progress.svg)



**The Day-7 free rebirth** of the daily streak counts as a full rebirth with nothing reset (it opens the next dice group and the next rebirth needs the next step). A player who plays a little every day gets more of them before the end, so it works as a catch-up for light players (playing without it: Sky Realm at 27.9 h):

| Plays | Free rebirths on the way | Sky Realm cleared after (hours played) |
| --- | --: | --: |
| 1 h a day | 2 | 17.3 h |
| 2 h a day | 1 | 22.3 h |
| 4 h a day | 0 | 27.9 h |

## 2. Monster strength per world

Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the existing multipliers stay). **Grasslands keeps its numbers** (pinned in `targets.json`): it is the easy first world, where every Legendary or rarer turret clears any round fast (your ask of 2026-12-15, the table after this one). **Desert climbs 10% a wave**: it starts like Grasslands' wave 90 and its 100 waves cover the whole way from a player who just cleared Grasslands to a player with 2 rebirths. The other worlds climb about 5% a wave, so each run starts easy and your Luck decides how far you get. A new world starts like the last world's wave *step back* (easier than the last world's end, so a world you just unlocked is playable). Every 10 waves a boss; the last boss of a world is the toughest. Boss health is set so a boss takes about as much Luck as the waves around it.

| World | Growth a wave | HealthMult | Monster wave 1 | Monster wave 99 | Last boss | Step back |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 1.030 -> 1.030 | x1 | 160 -> 160 | 3.88K -> 3.88K | 1.17M -> 1.17M |  |
| Desert | 1.101 -> 1.101 | x28.5 | 9.12K -> 9.12K | 158M -> 158M | 688M -> 688M | 7 waves |
| Snow | 1.050 -> 1.050 | x17.9K | 11.5M -> 11.5M | 1.83B -> 1.83B | 60.4B -> 60.4B | 38 waves |
| Swamp | 1.050 -> 1.050 | x48.5K | 54.3M -> 54.3M | 8.79B -> 8.79B | 244B -> 244B | 81 waves |
| Volcano | 1.050 -> 1.050 | x194K | 261M -> 261M | 42B -> 42B | 695B -> 695B | 80 waves |
| Ocean Islands | 1.050 -> 1.050 | x658K | 1.26B -> 1.26B | 202B -> 202B | 1.45T -> 1.45T | 79 waves |
| Haunted Forest | 1.050 -> 1.050 | x5.29M | 13.8B -> 13.8B | 2.17T -> 2.17T | 66T -> 66T | 70 waves |
| Sky Realm | 1.050 -> 1.050 | x47.1M | 151B -> 151B | 24T -> 24T | 212T -> 212T | 69 waves |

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
| Gold | 12 | 0 | 1.3K | 1.3K |
| Emerald | 30 | 0 | 7.9K | 7.9K |
| Sapphire | 75 | 0 | 46K | 46K |
| Ruby | 200 | 0 | 300K | 300K |
| Amethyst | 500 | 1 | 1.8M | 1.8M |
| Obsidian | 1.5K | 1 | 3.5M | 3.5M |
| Crystal | 5K | 1 | 7.2M | 7.2M |
| Platinum | 20K | 1 | 16M | 16M |
| Diamond | 100K | 2 | 33M | 33M |
| Starsteel | 500K | 2 | 86M | 86M |
| Moonstone | 3M | 2 | 250M | 250M |
| Sunfire | 20M | 2 | 790M | 790M |
| Aurora | 150M | 3 | 1.2B | 1.2B |
| Eclipse | 1.2B | 3 | 1.8B | 1.8B |
| Nebula | 10B | 3 | 2.7B | 2.7B |
| Quasar | 100B | 3 | 8.8B | 8.8B |
| Pulsar | 1.5T | 4 | 66B | 66B |
| Singularity | 25T | 4 | 360B | 360B |
| Chrono | 500T | 4 | 2.2T | 2.2T |
| Astral | 10Qa | 4 | 13T | 13T |
| Omniverse | 100Qa | 5 | 20T | 20T |
| Infinity | 1Qi | 5 | 30T | 30T |

**After the 5th rebirth** (the post-game) the dice of the last group are priced by carrying on the price growth of the groups before. The reference player climbs back to a Sky Realm clear 6.1 h after that rebirth, buys Omniverse 5.9 h after it, buys Infinity 6.1 h after it.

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
| 1 | +8% | 30 | 22 | 30 | 16 min | 16 min |
| 2 | +8% | 300 | 185 | 300 | 16 min | 16 min |
| 3 | +10% | 2K | 1.17K | 2K | 16 min | 16 min |
| 4 | +10% | 12K | 8.74K | 12K | 16 min | 16 min |
| 5 | +12% | 80K | 58.1K | 80K | 22 min | 22 min |
| 6 | +12% | 600K | 426K | 600K | 35 min | 35 min |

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
| 0 rebirths | Desert 45 | 525K | 37 | 1,401 s | 822 | 64 s |
| 1 rebirth | Desert 88 | 5.83M | 113 | 5,164 s | 52.3K | 11 s |
| 2 rebirths | Snow 89 | 228M | 195 | 116,993 s | 906K | 25 s |
| 3 rebirths | Ocean 89 | 9.27B | 383 | 2,417,478 s | 55.3M | 17 s |

`Combat.StructureDamageMult` = 0.034 puts the middle of that column at about 25 s.

## 6. The item ladder: turrets and structures to grow into

Your best turret is about the rarest one you roll in a run: rarity N about Luck x rolls. As your Luck grows, a new turret should come into reach every few times your Luck multiplies. Where the next turret is 15x or more rarer than the last, more Luck gives you nothing until you reach it: a flat stretch. The model looks for them along the reference player's way (from their first run in a world to their last).

**No flat stretch is left:** in every world the next turret is less than 15x rarer than the last.

**12 new items fill the stretches that were flat before** (they are in the data, so every number in this report already counts them). Each is a role that hits crowds, so it raises your damage against the horde too, not only against bosses. *In reach* is when the reference player can first expect one in a run (Luck x 3,000 rolls reaches its rarity).

| Item | Category | Role / kind | Tier | Odds | In reach |
| --- | --- | --- | --- | --: | --- |
| Thunderforge Railgun | Turret | Sniper | Mythic | 1 in 2.5B | 4.0 h, Desert, 2 rebirths |
| Starbinder Arbalest | Turret | Ballista | Divine | 1 in 3T | 16.2 h, Snow, 3 rebirths |
| Stormglass Keep | Structure | Room | Divine | 1 in 3T | 16.2 h, Snow, 3 rebirths |
| Dawnward Rampart | Structure | Wall | Divine | 1 in 15T | 16.2 h, Snow, 3 rebirths |
| Seraphfall Mortar | Turret | Mortar | Divine | 1 in 80T | 16.2 h, Snow, 3 rebirths |
| Celestine Barricade | Structure | Barricade | Celestial | 1 in 1.2Qa | 16.9 h, Swamp, 3 rebirths |
| Comet Tail Prism | Turret | Beam | Celestial | 1 in 3.5Qa | 22.2 h, Volcano, 4 rebirths |
| Aurora Halo Lance | Turret | Sniper | Celestial | 1 in 20Qa | 22.2 h, Volcano, 4 rebirths |
| Blackstar Barricade | Structure | Barricade | Cosmic | 1 in 1.5Qi | 24.2 h, Haunted Forest, 4 rebirths |
| Supernova Howitzer | Turret | Cannon | Cosmic | 1 in 2Qi | 24.2 h, Haunted Forest, 4 rebirths |
| Starstorm Coil | Turret | Tesla | Cosmic | 1 in 10Qi | 25.4 h, Haunted Forest, 4 rebirths |
| Starwheel Hall | Structure | Room | Cosmic | 1 in 10Qi | 25.4 h, Haunted Forest, 4 rebirths |

## 7. What the Robux passes change

The same reference player with each pass. Hours to each rebirth (tuned numbers).

| Passes | Rebirth 1 | Rebirth 2 | Rebirth 3 | Rebirth 4 | Rebirth 5 |
| --- | --: | --: | --: | --: | --: |
| No passes | 0.3 h | 0.8 h | 6.6 h | 16.9 h | 27.9 h |
| Nonstop Rolling (R$ 1,000) | 0.3 h | 0.8 h | 6.3 h | 18.1 h | 30.6 h |
| 1.5x Luck (R$ 199) | 0.3 h | 0.8 h | 6.5 h | 16.2 h | 26.3 h |
| 3x Luck (R$ 499) | 0.2 h | 0.9 h | 4.6 h | 11.5 h | 19.9 h |
| 2x Coins (R$ 199) | 0.3 h | 0.8 h | 3.6 h | 9.4 h | 17.3 h |
| 2x Roll Speed (R$ 249) | 0.3 h | 0.8 h | 6.5 h | 16.3 h | 26.6 h |
| Double Roll + VIP (R$ 799) | 0.2 h | 0.9 h | 3.6 h | 9.5 h | 17.2 h |
| All of them | 0.2 h | 0.7 h | 2.3 h | 5.4 h | 9.6 h |

**Most time saved per Robux: 2x Coins** (10.6 h less to rebirth 5, 5.3 h per 100 Robux; the others, per 100 Robux: 3x Luck 1.6 h, Double Roll + VIP 1.3 h, 1.5x Luck 0.8 h, 2x Roll Speed 0.5 h, Nonstop Rolling -0.3 h). Coins are what the climb waits on (dice and upgrades), so more Coins beats more Luck.

A pass makes every cycle shorter, but it can't skip a rebirth: the dice of the next group stay locked, so a paying player meets the same walls, sooner.

**Jackpot rolls.** A Jackpot (x1,000) or Mega Jackpot (x10,000) roll is one item at that much Luck: about as good as the best of 1,000 or 10,000 normal rolls. Used at the start of a run, it gives you the turret you'd otherwise roll far into it. The table compares it with the best turret of your first 5 minutes, for the reference player at each wall:

| Player | Rolls in 5 min | Best turret after 5 min (DPS) | One Jackpot roll | One Mega Jackpot roll | Auto Roll to match it (Jackpot / Mega) |
| --- | --: | --: | --: | --: | --: |
| 0 rebirths at Desert 45 | 334 | 123K | 127K (1.0x) | 408K (3.3x) | 15 min / 2.5 h |
| 1 rebirth at Desert 88 | 334 | 1.72M | 1.6M (0.9x) | 3.36M (2.0x) | 15 min / 2.5 h |
| 2 rebirths at Snow 89 | 334 | 29M | 30.7M (1.1x) | 102M (3.5x) | 15 min / 2.5 h |
| 3 rebirths at Ocean 89 | 334 | 2.52B | 1.88B (0.7x) | 6.68B (2.7x) | 15 min / 2.5 h |

So one Jackpot is about the turret you'd have 5 minutes into a run (0.7x to 1.1x), a Mega Jackpot 2.0x to 3.5x that: a head start, not a skip, and neither moves a wall. These are averages: a single roll can miss (when no rare item hits, the roll gives a random one of the easy items).

## 8. Co-op presets

In co-op your own dice, upgrades, rebirths and passes don't count: everyone plays with the world's preset Luck, 3 turrets each and the preset's Roll Speed. A co-op run has no checkpoints, so the party must play all 100 waves in one go. *Needed* is the smallest preset Luck at which the reference player's party clears the world (each extra player adds 75% monster health and 3 turrets). The proposal is the 2-player number, rounded up: a pair has to play well, a full party has room to spare. It is never lower than today's preset, so co-op gets no harder anywhere.

| World | Preset now | Needed, 2 players | Needed, 4 players | Proposed preset | Solo, first run | Solo, at the clear |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 30 | 30 | 26 | 30 | 5.5 | 1.79K |
| Desert | 600M | 555M | 487M | 600M | 2.39K | 78.5M |
| Snow | 200B | 183B | 154B | 200B | 12.8M | 52.1B |
| Swamp | 5T | 4.4T | 3.59T | 5T | 452B | 452B |
| Volcano | 250T | 201T | 153T | 250T | 1.08B | 7.09T |
| Ocean Islands | 2.5Qa | 2.17Qa | 1.95Qa | 2.5Qa | 7.09T | 110T |
| Haunted Forest | 2Qi | 1.52Qi | 1.31Qi | 2Qi | 1.84Qa | 38.1Qa |
| Sky Realm | 75Qi | 60.9Qi | 51.1Qi | 75Qi | 38.1Qa | 788Qa |

**Decided 2026-12-16:** the rebirth steps (wave 50, clear Grasslands, Desert, Swamp, Sky Realm) count your solo records only (profile `Stats.HighestSoloWave` and `HighestSoloClearedWorld`), so a party with these presets can't carry a new player through all 8 worlds and 5 rebirths in a row, skipping every wall. A co-op clear still unlocks the next world for every member.
