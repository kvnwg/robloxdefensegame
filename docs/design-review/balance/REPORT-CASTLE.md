# Balance report: the game with castles

Written by `tools/balance/report.py` from `tools/balance/out/tuned_castle.json` (targets: `targets.json`, `Castle`). These numbers are in `Data/CastleNumbers.lua` and only count while `GameConfig.Castle.On` is true; with the switch off the game has the numbers of `REPORT.md`. *Now* and *before* are the game without castles, *tuned* is the game with them.

## In short

- **Rebirths** at 1.0, 3.6, 7.7, 14.8, 29.7 h (without castles 0.4, 3.1, 7.2, 14.1, 28.4; targets -, -, 7, 14, 28). Skip a rebirth and you hit a wall (0 rebirths: Grasslands 88, 1 rebirth: Desert 89, 2 rebirths: Snow 89, 3 rebirths: Ocean 94).

- **A castle buys time, so monsters are tougher early on.** It holds them off until the wave clock runs out, and longer waves bring more rolls. In Grasslands they have 1.8x the health on wave 1, 3.7x on wave 25, 2.4x on wave 50 and 1.0x on wave 99; in the other worlds about the same as without castles, with last bosses about 2.5x as big (there is time to fight them; section 2).

- **A new player's first run** (real dice; one who buys in the breaks, and one who buys only after it). Lost at the wave-10 boss: 0% and 17% who build as the model does, 11% and 51% whose castle is half as good, 7% and 30% without castles in the game. The run ends on average at waves 30 and 18, 22 and 14, and 31 and 16 without castles. One who never builds loses at that boss in 64% and 73% of runs, at wave 13 and 10 on average.

- **Walls:** `Castle.Tough.Base` 170, `Start` 260: a wall of your best structure takes about 1,200 hits all game if you go on rolling better ones (section 4). Which shape you build hardly matters.

- **Combos are a bonus:** monsters aren't tougher for them (section 5).

- **Played through on the game's own code** (`first_run_real.luau`, a new player who buys nothing): a ring with the turrets by its gate loses 8% of runs by wave 5 and 67% by the wave-10 boss; the same kind of player without castles in the game 30% and 69%. Turrets far from the gate or high on a keep lose more, to the clock (`MODEL.md` section 8).

- **Still a guess until it is played:** the model's player stands where the fewest monsters get at them and repairs nothing during a wave; how fast people learn to build is a guess (`calibration.json`, Castle.Learn).

## 1. The journey: rebirths and walls

The reference player plays solo with Auto Roll and AUTO WAVE on, buys the best value die or upgrade after each run and in the breaks between waves, sells half of what they roll, continues from checkpoints, and rebirths as soon as they can. They buy nothing with Robux.

|  | Needs | Now | Target | Tuned |
| --- | --- | --: | --: | --: |
| Rebirth 1 | reach wave 50 | 0.4 h | - | 1.0 h |
| Rebirth 2 | clear Grasslands | 3.1 h | - | 3.6 h |
| Rebirth 3 | clear Desert | 7.2 h | 7 h | 7.7 h |
| Rebirth 4 | clear Swamp | 14.1 h | 14 h | 14.8 h |
| Rebirth 5 | clear Sky Realm | 28.4 h | 28 h | 29.7 h |
| Whole game | clear all 8 worlds | 28.4 h |  | 29.7 h |

The first two rebirths have no target (-): they come when the reference player reaches wave 50 and clears Grasslands, whose first 25 waves are set by how hard they are for a new player and whose climb from wave 26 puts the wall of a player with no rebirth at wave 90 (section 2).

**Ocean Islands, Haunted Forest and Sky Realm are COMING SOON in the game today** (`Data.Lobby.ComingSoon`). Until they open, Volcano is the end: the reference player has 4 rebirths at 14.8 h and clears Volcano at 20.0 h, and the next rebirth waits for the closed worlds. The numbers here are for all 8 worlds, ready for when they open.

**Walls.** From each rebirth point, the same player keeps playing without rebirthing, for up to twice as long as the next rebirth takes, or until 60 runs in a row bring nothing new. Where they end up stuck:

| Player | Played on for | Target wall | Stuck at | Best die by then | Luck |
| --- | --: | --- | --- | --- | --: |
| 0 rebirths | 5.3 h | Grasslands 90 | Grasslands 88 | Ruby | 1.87K |
| 1 rebirth | 8.7 h | Desert 90 | Desert 89 | Platinum | 480K |
| 2 rebirths | 14.4 h | Snow 90 | Snow 89 | Sunfire | 840M |
| 3 rebirths | 30.8 h | Ocean 90 | Ocean 94 | Quasar | 6.56T |

![Progress over time](progress-castle.svg)



### A new player's first half hour

A new profile has the Wooden die (x1 Luck) and 300 Coins. The model's player spends them on Roll Speed I and Coins I. Every roll below is really rolled (1,500 first runs each, with random mutations, traits and nights; `first_run.py`), for two players: one buys in the breaks of the run, the other only after it.

| First run (5 Common turrets) | Commons seen in the 20 free rolls | in the whole run | Commons among the turrets rolled, waves 1-5 | waves 6-20 | Lost at the wave-10 boss | Half are out by | Lost at, on average |
| --- | --: | --: | --: | --: | --: | --: | --: |
| Without castles: buys in the breaks | 3.0 | 4.5 | 61% | 8% | 7% | wave 30 | 31 |
| Without castles: buys after the run | 3.0 | 4.9 | 63% | 62% | 30% | wave 18 | 16 |
| Builds as the model does: buys in the breaks | 3.0 | 4.8 | 58% | 7% | 0% | wave 30 | 30 |
| Builds as the model does: buys after the run | 3.1 | 5.0 | 63% | 62% | 17% | wave 18 | 18 |
| Half as good a castle: buys in the breaks | 3.1 | 4.5 | 58% | 8% | 11% | wave 20 | 22 |
| Half as good a castle: buys after the run | 3.0 | 5.0 | 62% | 62% | 51% | wave 10 | 14 |
| Never builds: buys in the breaks | 3.0 | 4.4 | 60% | 17% | 64% | wave 10 | 13 |
| Never builds: buys after the run | 3.0 | 4.8 | 62% | 63% | 73% | wave 10 | 10 |

In the 20 free rolls a player sees Giant Mousetrap (1 in 9) 74%, Giant Toaster (1 in 6) 82%, Spring Glove (1 in 4) 51%, Rock Goat (1 in 3) 47%, Wobbly Tube Man (1 in 2) 45% of the time.

The player who buys in the breaks gets Luck I after wave 3 (2 min, 100% of players get that far), the Stone die after wave 5 (3 min, 100%), the Iron die after wave 10 (6 min, 99%), the Gold die after wave 20 (12 min, 65%), the Emerald die after wave 32 (23 min, 37%).

The model's average player, run by run (dice and Luck upgrades only):

| When | Run | Buys on the way | Luck after it |
| --- | --- | --- | --: |
| 0 to 42 min | Grasslands, to wave 50 | Stone die, Luck 1, Luck 2, Iron die, Gold die, Luck 3, Emerald die, Luck 4, Sapphire die | x330 |

**The Day-7 free rebirth** of the daily streak counts as a full rebirth with nothing reset (it opens the next dice group and the next rebirth needs the next step). A player who plays a little every day gets more of them before the end, so it works as a catch-up for light players (playing without it: Sky Realm at 29.7 h):

| Plays | Free rebirths on the way | Sky Realm cleared after (hours played) |
| --- | --: | --: |
| 1 h a day | 3 | 23.1 h |
| 2 h a day | 1 | 25.2 h |
| 4 h a day | 1 | 28.9 h |

## 2. Monster strength per world

Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the existing multipliers stay). **Grasslands' first 25 waves are set by how hard they are for a new player** (`Early` in `targets.json`; fitted again to the Wooden start, 2027-01-01): a fresh profile (the Wooden die, 3 turrets, buying in the breaks) uses about 20% of its turrets' damage on wave 1, 40% on wave 24 and 45% on the wave-10 boss. These shares look lower than the 30%, 60% and 65% of the Iron start because this player buys in the breaks; the real dice in section 1 show that the first run ends about where it did. That gives Grasslands health x1.08 and 16.5% more a wave. **From wave 26 its monsters grow 8.3% a wave** (`Waves.LateGrowthFrom`, `LateGrowthPerWave`), so a player without a rebirth gets stuck around wave 90 and needs the first rebirth (wave 50) to clear it. One Divine or rarer turret alone still clears every Grasslands wave (the table after this one). Every 25 waves cleared in a run add a turret slot (your ask of 2026-12-18; `Placement.Limits.WaveStep`), so waves 26, 51 and 76 on are fought with 1, 2 and 3 more turrets, and the model counts them. The other worlds climb about 5% a wave, so each run starts easy and your Luck decides how far you get. A new world starts like the last world's wave *step back* (easier than the last world's end, so a world you just unlocked is playable). Every 10 waves a boss; the last boss of a world is the toughest. Boss health is set so a boss takes about as much Luck as the waves around it (Grasslands' bosses are sized by its first boss; its last boss is fitted).

| World | Growth a wave | HealthMult | Monster wave 1 | Monster wave 99 | Last boss | Step back |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 1.131 -> 1.165, from wave 26: 1.083 | x1.08 | 93 -> 173 | 2.8M -> 2.7M | 459M -> 1.33B |  |
| Desert | 1.050 -> 1.050 | x870 | 311K -> 278K | 42.9M -> 38.4M | 7.42B -> 18.4B | 58 waves |
| Snow | 1.050 -> 1.050 | x18.2K | 13.2M -> 11.6M | 2B -> 1.76B | 386B -> 966B | 66 waves |
| Swamp | 1.050 -> 1.050 | x40.4K | 50.7M -> 45.2M | 8.67B -> 7.74B | 1.54T -> 3.9T | 87 waves |
| Volcano | 1.050 -> 1.050 | x133K | 198M -> 179M | 33.2B -> 30B | 6.17T -> 14.7T | 87 waves |
| Ocean Islands | 1.050 -> 1.050 | x371K | 770M -> 712M | 123B -> 114B | 19.7T -> 47.6T | 88 waves |
| Haunted Forest | 1.050 -> 1.050 | x2.56M | 7.07B -> 6.66B | 1.12T -> 1.05T | 190T -> 457T | 78 waves |
| Sky Realm | 1.050 -> 1.050 | x19.6M | 65.3B -> 62.7B | 10.4T -> 9.98T | 1.35Qa -> 3.26Qa | 78 waves |

**One turret alone on Grasslands** (your ask of 2026-12-18: "the divine to infinite turrets should be able to solo clear"). The weakest turret of each tier, alone, with no mutation, no DPS trait, no upgrade and no rebirth, against every wave, the bosses and the last boss included, at night (monsters 1.25x tougher). *Load* is how much of the turret's damage its hardest wave needs, as the model judges a wave: 1 = it just holds, above 1 the wave gets through. The tuner keeps Divine and rarer at 0.8 or less, a margin for what the model can't see.

| Tier | Turrets | Weakest | Now: hardest wave, load | Tuned: hardest wave, load | Clears alone |
| --- | --: | --- | --: | --: | --- |
| Legendary | 5 | Disco Ball | wave 100: 162.14 | wave 100: 169.85 | no |
| Mythic | 5 | Dice Thrower | wave 100: 5.30 | wave 100: 5.61 | no |
| Divine | 5 | Tornado Jar | wave 65: 0.41 | wave 65: 0.39 | yes |
| Celestial | 5 | Chess Master | wave 65: 0.29 | wave 65: 0.27 | yes |
| Cosmic | 5 | Star Bear | wave 65: 0.22 | wave 65: 0.21 | yes |
| Infinite | 5 | The Cursor | wave 65: 0.21 | wave 65: 0.20 | yes |

### The new turrets

A new turret's DPS is all the damage it does a second, over everything it hits (`Data.TurretActRules`), while an old one's was for one monster. `Dps.Crowd` in it was fitted so the best new turrets of a bag do as much to a horde as the best old ones did (`act_fit.py`), so monsters, walls, barracks and spiked rings keep their place next to them. How much of its DPS each turret gets done was measured with the game's own code (`act_share.luau`): less on monsters it kills at a touch, about all of it on tough ones. *Health* is a monster's health in seconds of the turret's DPS; 130 monsters stand at the base here, about a wave 25 to 30 that is only just held.

| Tier | Turrets | DPS | Health 0.07 | Health 0.25 | Health 1 | Health 4 | Lone boss |
| --- | --: | --: | --: | --: | --: | --: | --: |
| Common | 5 | 86 to 169 | 0.27 | 0.68 | 0.91 | 1.07 | 0.80 |
| Uncommon | 5 | 238 to 536 | 0.58 | 0.91 | 1.20 | 1.21 | 0.80 |
| Rare | 5 | 708 to 4.71K | 0.87 | 1.07 | 1.18 | 1.13 | 0.77 |
| Epic | 6 | 10.2K to 57.8K | 0.97 | 1.16 | 1.22 | 1.23 | 0.80 |
| Legendary | 6 | 356K to 6.62M | 1.00 | 1.21 | 1.27 | 1.28 | 0.80 |
| Mythic | 6 | 12.4M to 173M | 0.90 | 1.08 | 1.21 | 1.15 | 0.78 |
| Divine | 6 | 285M to 3.98B | 1.02 | 1.17 | 1.24 | 1.25 | 0.79 |
| Celestial | 5 | 7.86B to 110B | 0.97 | 1.15 | 1.24 | 1.23 | 0.74 |
| Cosmic | 5 | 176B to 2.46T | 0.90 | 0.95 | 1.10 | 1.02 | 0.81 |
| Infinite | 5 | 3.54T to 49.5T | 1.00 | 1.08 | 1.13 | 1.11 | 0.78 |

### Monster variety: acts, powers, twists and bosses

Each world's monsters change through the run: four acts (waves 1-25, 26-50, 51-75, 76-100) with their own cast, a different boss every boss wave (two at once on some), a twist on waves 5, 15, ..., 95, and elites from wave 21. From wave 26 a regular monster's health is scaled so a change of cast doesn't make the difficulty jump (`Waves.MixFrom`, `WaveMath.MixScale`): the world's curve above sets the climb. *Powers add* is how much more damage the act's waves take to kill than their plain health, from the monster powers the model counts (`monsters.py`, MODEL.md section 3): copies of splitters, heals, shields, burrowing and elites. *Front shields* is the share of the health behind a front shield (single shots do 45% less to it). *Hits harder* lists the powers that hit structures and players harder, which the model doesn't count yet.

| World | Waves | Monsters | Powers add | Front shields | Hits harder (share of monsters) |
| --- | --- | --- | --: | --: | --- |
| Grasslands | 1-25 | 5: Goblin Raider, Wild Boar, Bat Swarm, Spitter Slime, Shield Beetle | +1% | 7% | Charge 20%, Ranged 8% |
|  | 26-50 | 9: Goblin Raider, Wild Boar, Bat Swarm, Spitter Slime, Shield Beetle, Grizzly Brute, Goblin Shaman, Goblin Sapper, Giant Rat | +10% | 14% | Charge 15%, Ranged 10%, Explode 6% |
|  | 51-75 | 10: Goblin Raider, Wild Boar, Shield Beetle, Grizzly Brute, Goblin Shaman, Goblin Sapper, Giant Rat, Timber Wolf, Hornet Swarm, Puffcap | +21% | 15% | Leap 17%, Explode 8%, Charge 6% |
|  | 76-100 | 8: Grizzly Brute, Giant Rat, Timber Wolf, Hornet Swarm, Puffcap, Rusted Knight, Barrow Archer, Ruin Gargoyle | +22% | 16% | Leap 22%, Ranged 15% |
| Desert | 1-25 | 5: Dune Scuttler, Sand Jackal, Scarab Wasps, Tomb Archer, Tomb Guard | +1% | 7% | Ranged 8% |
|  | 26-50 | 9: Dune Scuttler, Sand Jackal, Scarab Wasps, Tomb Archer, Tomb Guard, Tomb Behemoth, Sand Wyrm, Sun Priest, Bone Jackal | +12% | 14% | Ranged 11%, Charge 2% |
|  | 51-75 | 12: Dune Scuttler, Sand Jackal, Scarab Wasps, Tomb Archer, Tomb Guard, Tomb Behemoth, Sand Wyrm, Sun Priest, Bone Jackal, Tomb Mimic, Dust Devil, Quicksand Slime | +32% | 14% | Charge 16%, Ranged 13%, Leap 13% |
|  | 76-100 | 9: Tomb Archer, Tomb Behemoth, Sand Wyrm, Sun Priest, Bone Jackal, Tomb Mimic, Dust Devil, Quicksand Slime, Jackal Sentinel | +48% | 16% | Charge 21%, Leap 17%, Ranged 3% |
| Snow | 1-25 | 5: Frost Crawler, Icicle Dasher, Flurry Sprites, Sleet Slinger, Glacier Shell | +1% | 7% | Leap 54%, Ranged 8% |
|  | 26-50 | 9: Frost Crawler, Icicle Dasher, Flurry Sprites, Sleet Slinger, Glacier Shell, Rime Ogre, Ice Slime, Snow Yeti, Frost Imp | +14% | 12% | Leap 25%, Ranged 10%, Charge 6%, Explode 3% |
|  | 51-75 | 12: Frost Crawler, Icicle Dasher, Flurry Sprites, Sleet Slinger, Glacier Shell, Rime Ogre, Ice Slime, Snow Yeti, Frost Imp, Rime Wraith, Frost Eye, Frozen Draugr | +36% | 15% | Ranged 13%, Charge 10%, Explode 10%, Leap 5% |
|  | 76-100 | 8: Rime Ogre, Ice Slime, Snow Yeti, Frost Imp, Rime Wraith, Frost Eye, Frozen Draugr, Snow Spirit | +61% | 31% | Ranged 22%, Explode 15%, Charge 10% |
| Swamp | 1-25 | 5: Bog Lurker, Mire Leech, Marsh Midges, Spore Sprayer, Bog Beetle | +4% | 7% | Ranged 9% |
|  | 26-50 | 9: Bog Lurker, Mire Leech, Marsh Midges, Spore Sprayer, Bog Beetle, Mud Hulk, Bog Rat, Bloater, Bog Hag | +32% | 12% | Ranged 10%, Explode 6% |
|  | 51-75 | 12: Bog Lurker, Mire Leech, Marsh Midges, Spore Sprayer, Bog Beetle, Mud Hulk, Bog Rat, Bloater, Bog Hag, Fen Spider, Marsh Wraith, Toxic Slime | +57% | 12% | Leap 16%, Explode 8%, Ranged 4% |
|  | 76-100 | 9: Mud Hulk, Bog Rat, Bloater, Bog Hag, Fen Spider, Marsh Wraith, Toxic Slime, Mud Crab, Bog Fishman | +70% | 14% | Leap 24%, Ranged 16%, Explode 12% |
| Volcano | 1-25 | 5: Cinder Imp, Magma Hound, Ember Wisps, Ember Hurler, Fire Ant Soldier | +10% | 6% | Charge 20%, Ranged 8% |
|  | 26-50 | 9: Cinder Imp, Magma Hound, Ember Wisps, Ember Hurler, Fire Ant Soldier, Basalt Juggernaut, Lava Wyrm, Ash Acolyte, Cinder Bomb | +21% | 13% | Charge 16%, Ranged 10%, Explode 5% |
|  | 51-75 | 12: Cinder Imp, Magma Hound, Ember Wisps, Ember Hurler, Fire Ant Soldier, Basalt Juggernaut, Lava Wyrm, Ash Acolyte, Cinder Bomb, Ember Jelly, Obsidian Gargoyle, Ash Cloud | +40% | 15% | Leap 14%, Ranged 11%, Explode 10%, Charge 6% |
|  | 76-100 | 9: Fire Ant Soldier, Basalt Juggernaut, Lava Wyrm, Ash Acolyte, Cinder Bomb, Ember Jelly, Obsidian Gargoyle, Ash Cloud, Hellfire Knight | +37% | 27% | Leap 23%, Explode 14%, Ranged 14% |

**Twist waves** bring a normal wave's monster health in a different shape: the count changes (x, 0.3 to 3 times as many) and what that limit cuts off goes into each monster's health (`WaveMath.TwistCountMult`, `TwistHealthMult`). The number after each twist is the damage it takes to kill the twist wave over the same wave without its twist, powers counted (1.00 = the same). Under 1 is a short breather: a twist that leaves the healers and warders out.

| World | Twist waves: count, kill effort vs a normal wave |
| --- | --- |
| Grasslands | 5 Stampede x1.4: 1.00 · 15 Swarm x2.8: 1.00 · 25 Siege x0.7: 1.00 · 35 Brutes x0.4: 0.96 · 45 Elite Wave x0.7: 1.06 · 55 Stampede x1.6: 0.96 · 65 Swarm x3.0: 0.95 · 75 Siege x1.0: 1.00 · 85 Brutes x0.5: 1.00 · 95 Elite Wave x0.7: 1.05 |
| Desert | 5 Stampede x1.4: 1.00 · 15 Swarm x1.8: 1.00 · 25 Siege x0.7: 1.00 · 35 Brutes x0.4: 0.93 · 45 Elite Wave x0.7: 1.06 · 55 Stampede x1.6: 0.94 · 65 Siege x0.8: 0.78 · 75 Siege x0.9: 0.81 · 85 Brutes x0.5: 0.78 · 95 Elite Wave x0.7: 1.05 |
| Snow | 5 Stampede x1.0: 1.00 · 15 Swarm x1.8: 1.00 · 25 Siege x0.7: 1.00 · 35 Brutes x0.4: 1.00 · 45 Elite Wave x0.7: 1.06 · 55 Stampede x1.6: 0.91 · 65 Swarm x3.0: 0.85 · 75 Siege x1.1: 0.85 · 85 Brutes x0.5: 0.74 · 95 Elite Wave x0.7: 1.05 |
| Swamp | 5 Stampede x1.4: 1.18 · 15 Swarm x2.9: 0.96 · 25 Siege x0.7: 0.98 · 35 Brutes x0.3: 0.99 · 45 Elite Wave x0.7: 1.06 · 55 Stampede x2.0: 1.01 · 65 Swarm x3.0: 0.84 · 75 Siege x0.9: 0.84 · 85 Brutes x0.4: 0.80 · 95 Elite Wave x0.7: 1.05 |
| Volcano | 5 Stampede x1.4: 1.00 · 15 Swarm x3.0: 1.00 · 25 Siege x0.5: 1.00 · 35 Brutes x0.4: 0.93 · 45 Elite Wave x0.7: 1.06 · 55 Stampede x2.2: 0.85 · 65 Swarm x3.0: 0.81 · 75 Siege x1.0: 0.77 · 85 Brutes x0.6: 0.79 · 95 Elite Wave x0.7: 1.05 |

**Bosses**, one per boss wave (two at 60% health each where a pair is listed):

| World | Boss waves |
| --- | --- |
| Grasslands | 10 Tusk Matriarch · 20 Elder Treant · 30 Goblin Chief · 40 Brood Mother · 50 Grizzly Alpha · 60 Orc Warlord · 70 Slime Monarch · 80 Scarecrow King · 90 Orc Warlord + Goblin Chief · 100 Verdant Colossus |
| Desert | 10 Emperor Scorpion · 20 Great Mimic · 30 Tomb King · 40 Sun Djinn · 50 Great Sand Wyrm · 60 Pharaoh Sentinel · 70 Pharaoh Lich · 80 Emperor Scorpion + Tomb King · 90 Mummy Lord · 100 Sunscorched Minotaur |
| Snow | 10 Frostmaw Alpha · 20 Yeti King · 30 Ice Slime King · 40 Frost Wyrm · 50 Draugr Lord · 60 Blizzard Warden · 70 The Frost Watcher · 80 Frostmaw Alpha + Yeti King · 90 Rime Warlord · 100 Glacier Giant |
| Swamp | 10 Rotting Willow · 20 Bloat Lord · 30 Fen Queen · 40 Leech King · 50 Swamp Lich · 60 Mire Queen · 70 Zombie Brute · 80 Rotting Willow + Mire Queen · 90 Rat King · 100 Heart of the Bog |
| Volcano | 10 Magma Drake · 20 Great Lava Wyrm · 30 Imp King · 40 Hellhound Alpha · 50 Magma Crab · 60 Caldera Tyrant · 70 Ash Minotaur · 80 Magma Drake + Hellhound Alpha · 90 Fire Ant Queen · 100 Inferno Titan |

## 3. Dice: each rebirth unlocks the next group

A die now needs a number of rebirths before you can buy it. That is the ceiling that makes a rebirth necessary: without one, your Luck stops growing and the monsters keep getting stronger. Prices climb inside a group so each rebirth comes at its target hour.

| Die | Luck | Rebirths needed | Price now | Price tuned |
| --- | --: | --: | --: | --: |
| Wooden | 1 | 0 | 0 | 0 |
| Stone | 2 | 0 | 500 | 500 |
| Iron | 5 | 0 | 1.5K | 1.5K |
| Gold | 12 | 0 | 5.3K | 5.3K |
| Emerald | 30 | 0 | 20K | 20K |
| Sapphire | 75 | 0 | 74K | 74K |
| Ruby | 200 | 0 | 300K | 300K |
| Amethyst | 500 | 1 | 1.8M | 1.2M |
| Obsidian | 1.5K | 1 | 3.5M | 2.3M |
| Crystal | 5K | 1 | 7.2M | 4.8M |
| Platinum | 20K | 1 | 16M | 11M |
| Diamond | 100K | 2 | 24M | 24M |
| Starsteel | 500K | 2 | 50M | 50M |
| Moonstone | 3M | 2 | 150M | 150M |
| Sunfire | 20M | 2 | 460M | 460M |
| Aurora | 150M | 3 | 690M | 690M |
| Eclipse | 1.2B | 3 | 1.8B | 1.8B |
| Nebula | 10B | 3 | 6.5B | 6.5B |
| Quasar | 100B | 3 | 26B | 26B |
| Pulsar | 1.5T | 4 | 180B | 180B |
| Singularity | 25T | 4 | 960B | 960B |
| Chrono | 500T | 4 | 5.8T | 5.8T |
| Astral | 10Qa | 4 | 35T | 35T |
| Omniverse | 100Qa | 5 | 53T | 53T |
| Infinity | 1Qi | 5 | 80T | 80T |

**After the 5th rebirth** (the post-game) the dice of the last group are priced by carrying on the price growth of the groups before. The reference player climbs back to a Sky Realm clear 10.6 h after that rebirth, buys Omniverse 10.5 h after it, buys Infinity 11.8 h after it.

## 4. Your castle

Monsters go round it and in, or have to break through a part, and it is whole again after every wave. Measured with the game's own wave, monster, power and castle code (`castle_wave.luau`): somebody inside a castle of their best structure lives until the wave clock runs out. So a castle doesn't add damage, it buys the whole clock: about 95 s of your turrets' full fire a wave (the last wave 125 s) instead of the spawn time and about 24 s more, and a boss is under fire for about 40 s instead of 27 s. The monsters below are fitted to somebody who builds one (in Grasslands bit by bit: 50% of it on wave 1, all of it from wave 20).

| Grasslands, a new player | Load wave 1 | Wave 10 (boss) | Wave 24 | First run ends at | Rebirths (h) |
| --- | --: | --: | --: | --: | --: |
| Castle as the model builds it | 20% | 45% | 39% | wave 50 | 1.0, 3.6, 7.7, 14.8, 29.7 |
| A whole castle from wave 1 | 13% | 43% | 40% | wave 50 | 1.0, 3.6, 7.7, 14.7, 29.7 |
| Half as good a castle | 27% | 51% | 45% | wave 50 | 1.2, 4.3, 8.5, 15.8, then none until 56 |
| Never builds | 44% | 61% | 51% | wave 30 | 1.5, 4.8, 9.7, 19.2, then none until 56 |

**Shape is taste.** The same waves, parts and toughness, four ways to build; 1 = the middle of the four, 1.10 = holds with a tenth less damage (one run each, so one wave says little by itself, about 0.1 is luck; waves 1, 5, 10, 15 and 19 with the walls a new player has by then, the others with 900 hits):

| Wave | Ring of walls and a gate | Compact keep, three storeys | Long walls with one tower | Thrown together (random) |
| --- | --: | --: | --: | --: |
| Grasslands 1 | 0.85 | 0.81 | 1.26 | 1.26 |
| Grasslands 5 | 0.78 | 1.38 | 0.85 | 1.21 |
| Grasslands 9 | 1.00 | 1.00 | - | - |
| Grasslands 10 | 0.81 | 1.05 | 1.01 | 1.20 |
| Grasslands 15 | 0.69 | 1.79 | 0.79 | 1.38 |
| Grasslands 19 | 0.92 | 1.00 | 1.05 | 1.05 |
| Grasslands 29 | 0.99 | 1.08 | 0.99 | 0.95 |
| Grasslands 30 | 1.04 | 0.99 | 1.13 | 0.87 |
| Grasslands 49 | 0.98 | 0.98 | 1.02 | 1.02 |
| Grasslands 60 | 0.93 | 0.93 | 1.06 | 1.11 |
| Grasslands 75 | 1.08 | 1.03 | 0.95 | 0.95 |
| Grasslands 99 | 1.03 | 0.99 | 0.91 | 1.08 |
| Grasslands 100 | 0.96 | 1.04 | 0.96 | 1.04 |
| Snow 90 | 0.85 | 1.10 | 1.01 | 1.10 |
| Volcano 75 | 0.74 | 1.20 | 1.01 | 1.20 |
| **On average** | **0.91** | **1.09** | **1.00** | **1.10** |

Two things do count, and both can be seen and guessed. Something to get into (a room, a gate or a tower): the same long walls without one lose to archers and flyers when two sides are open (they need about 40% more damage on wave 49). And a roof: on the flying SWARM wave (15) open walls are worth little, rooms still hold.

**A wall takes about as many hits all game** if you go on rolling better structures: `Castle.Tough.Base` 170 puts the middle at 1,200 hits of a regular monster (four in five waves 694 to 2,166); then the first part falls 25 to 45 s after the first hit. On old structures it falls much sooner. The waves the reference player only just holds, the first for each world and rebirth:

| When | Where | Wall's toughness | Hits it takes | One in ten players | Hits of the boss |
| --- | --- | --: | --: | --: | --: |
| 0.0 h, 0 rebirths | Grasslands 21 | 10.3K | 1,068 | 665 | - |
| 1.0 h, 1 rebirth | Grasslands 21 | 11K | 1,143 | 760 | - |
| 4.6 h, 2 rebirths | Grasslands 90 | 4.3M | 2,475 | 875 | 52 |
| 4.9 h, 2 rebirths | Desert 57 | 6.76M | 1,320 | 933 | - |
| 7.7 h, 3 rebirths | Grasslands 25 | 12.8K | 654 | 468 | - |
| 8.1 h, 3 rebirths | Desert 37 | 3.04M | 1,598 | 742 | - |
| 8.8 h, 3 rebirths | Snow 1 | 1.74M | 178 | 10 | - |
| 14.4 h, 3 rebirths | Swamp cleared | 13.8B | 3,245 | 1,708 | 36 |
| 14.8 h, 4 rebirths | Grasslands 29 | 16.7K | 1,224 | 837 | - |
| 15.5 h, 4 rebirths | Snow 25 | 15.4M | 262 | 161 | - |
| 16.3 h, 4 rebirths | Swamp 37 | 261M | 1,382 | 876 | - |
| 16.3 h, 4 rebirths | Volcano 21 | 228M | 827 | 526 | - |
| 20.8 h, 4 rebirths | Ocean cleared | 141B | 2,814 | 1,653 | 32 |
| 20.8 h, 4 rebirths | Haunted 77 | 180B | 1,278 | 959 | - |
| 24.6 h, 4 rebirths | Sky 85 | 3.02T | 757 | 571 | - |

## 5. Combos and special rooms

A turret one thing works for (another turret's coat, a special room) does up to 1.3x as much, 1.6x with two or more: the combo purse gives no more than that, whatever one builds (`combos.py`). Played for the waves the reference player only just holds: many players' rolls, their strongest turrets placed (*by chance*), and the best team they could make of the same bag (*planned*); how much stronger the whole defence is:

| Turrets | Waves | By chance | Planned | Planned, best wave | Have one working by chance | Could have one |
| --- | --: | --: | --: | --: | --: | --: |
| 4 | 2 | x1.11 | x1.36 | x1.37 | 92% | 100% |
| 5 | 1 | x1.01 | x1.34 | x1.34 | 57% | 100% |
| 6 | 10 | x1.03 | x1.27 | x1.37 | 67% | 100% |
| 7 | 17 | x1.02 | x1.26 | x1.34 | 63% | 100% |
| 8 | 19 | x1.03 | x1.27 | x1.33 | 58% | 100% |
| 9 | 27 | x1.05 | x1.28 | x1.36 | 76% | 100% |
| 10 | 24 | x1.05 | x1.29 | x1.36 | 76% | 100% |

By chance it is x1.04: too little to fit monsters to, so they aren't, and nobody is punished for not using combos. Planning is a real reward, and less than a rebirth is worth. Somebody whose every team is planned that well, who never rebirths, gets stuck here (100 would mean they can skip it):

| Turrets | 0 rebirths | 1 rebirth | 2 rebirths | 3 rebirths |
| --- | --- | --- | --- | --- |
| No combos | Grasslands 88 | Desert 89 | Snow 89 | Ocean 94 |
| Planned: x1.28 | Grasslands 89 | Desert 94 | Snow 94 | Ocean 99 |
| Planned, always as good as the best wave: x1.37 | Grasslands 89 | Desert 94 | Snow 94 | Ocean 99 |

**All eight special rooms are counted**, as `castle_bench.luau` measured them in a team (one room for six turrets helps less than for one). A room takes one of the structure slots: 3 on wave 5, 4 on wave 30 and 6 on wave 90 with no rebirth, 5, 6 and 8 with four or five. So all eight at once (1.50x) need wave 76 and four rebirths; the three big castles measured with seven or eight rooms gave 1.34 to 1.38x.

## 6. Co-op presets

In co-op your own dice, upgrades, rebirths and passes don't count: everyone plays with the world's preset Luck, 3 turrets each and the preset's Roll Speed. A co-op run has no checkpoints, so the party must play all 100 waves in one go. *Needed* is the smallest preset Luck at which the reference player's party clears the world (each extra player adds 75% monster health and 3 turrets). The proposal is the 2-player number, rounded up: a pair has to play well, a full party has room to spare. It is never lower than today's preset, so co-op gets no harder anywhere.

| World | Preset now | Needed, 2 players | Needed, 4 players | Proposed preset | Solo, first run | Solo, at the clear |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 250K | 234K | 192K | 250K | 330 | 293K |
| Desert | 600M | 86.8M | 73.5M | 600M | 97.8K | 13.1M |
| Snow | 1T | 524B | 419B | 1T | 510K | 65.6B |
| Swamp | 15T | 11.1T | 9.05T | 15T | 547B | 569B |
| Volcano | 400T | 169T | 142T | 400T | 163M | 7.09T |
| Ocean Islands | 6Qa | 2.14Qa | 1.76Qa | 6Qa | 110T | 110T |
| Haunted Forest | 3Qi | 398Qa | 308Qa | 3Qi | 110T | 38.1Qa |
| Sky Realm | 75Qi | 46.4Qi | 39.1Qi | 75Qi | 38.1Qa | 788Qa |

**Decided 2026-12-16:** the rebirth steps (wave 50, clear Grasslands, Desert, Swamp, Sky Realm) count your solo records only (profile `Stats.HighestSoloWave` and `HighestSoloClearedWorld`), so a party with these presets can't carry a new player through all 8 worlds and 5 rebirths in a row, skipping every wall. A co-op clear still unlocks the next world for every member.
