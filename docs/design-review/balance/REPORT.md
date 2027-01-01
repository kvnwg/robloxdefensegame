# Balance report

Written by `tools/balance/report.py` from the tuned numbers in `tools/balance/out/tuned.json` (targets: `tools/balance/targets.json`). How the model works: `MODEL.md`. *Now* is the game data before the change these numbers are for: the Iron start and the monsters fitted to it, *tuned* the proposal.

## In short

- **The game now** (before the change): the reference player clears all 8 worlds in 24.1 h.

- **Tuned:** rebirths at 0.4, 3.1, 7.2, 14.1, 28.4 h (targets -, -, 7, 14, 28), all 8 worlds in 28 h. Skip a rebirth and you hit a wall (0 rebirths: Grasslands 89, 1 rebirth: Desert 89, 2 rebirths: Snow 89, 3 rebirths: Ocean 97).

- **A new player starts on the Wooden die** (your 'i thinik u just gotta decrease their starting luck buddy', 2027-01-01): x1 Luck, so the Common turrets come up: 3.0 of the 5 (0.1 before) in the 20 free rolls and 4.5 (1.7 before) by the end of the first run. Stone (500 Coins) and Iron (1,500) are the first things to save for.

- **Grasslands' first 25 waves are fitted to that player**, about as hard as before: with real dice a first run ends at wave 31 on average (27 before) for one who buys in the breaks and at wave 16 (17 before) for one who buys only after the run; 7% (33% before) and 30% (46% before) of them lose at the wave-10 boss. On average luck the first one's turrets use 30% of their damage on wave 1, 40% on wave 24 and 50% on the wave-10 boss. From wave 26 monsters grow 10.2% a wave, so a player who never rebirths still gets stuck around wave 90. One Divine or rarer turret alone still clears every Grasslands wave (section 2).

- **Grasslands nights are in the model** (2026-12-18): at night monsters spawn 1.25x tougher and walk 1.1x faster, for 40% of each 4-minute day. The model counts the night on every wave by its share of the day (40%): with average luck a new player who buys in the breaks then first loses at the wave-60 boss (by day at the wave-60 boss, with every wave at night at the wave-50 boss). The real dice above (section 1) play random clocks. One Divine or rarer turret alone is still checked at full night (section 2).

- **A turret and a structure slot every 25 waves** (your ask of 2026-12-18): the model fights waves 26–50 with one more turret, 51–75 with two and 76–100 with three, on top of what rebirths add, and the tuned numbers count them.

- **Monster variety** (your 'also i need more monster variance' and 'please balance accordingly', 2026-12-18): the model now knows who comes in each act, the two-boss waves, the wave twists and elites, and what each monster power adds to the damage a wave takes to kill (split copies, heals, wards, front shields, burrowing, boss minions; `monsters.py`, which matches the game's `WaveMath` on every wave). The tuned numbers take them in. A new cast doesn't make a wave jump in health (`Waves.MixFrom`), and a twist wave brings a normal wave's health in another shape (section 2). Bombers', ranged and slam hits on structures and players aren't in the model yet.

- **Worlds 6–8 are COMING SOON** in the game today, so until they open you get 4 rebirths (at 14.1 h) and Volcano is the end (cleared at 19.3 h) (section 1).

- **The 54 new turrets** ('replace all previous turrets with these ideas', 2026-12-31) are what the reference player rolls and places, each counted with what it was measured to do with its DPS (end of section 2).

- **What changes:** dice need rebirths (each rebirth unlocks the next group) and get new prices; every world gets a monster strength (HealthMult, growth a wave, boss health); monsters hit walls and rooms harder as they get stronger (`StructureDamageMult` 0.032); Roll Speed gets cheaper; co-op presets get the Luck a party needs.

- **Decided 2026-12-16:** the last boss takes 2 hits to kill you (section 5); the rebirth steps count your solo records only, and co-op clears still unlock worlds (section 8).

- **Still a guess until you've played it:** the model keeps every turret alive and never counts your own health, so a real first run may end sooner than the model's. Play it with the admin MONSTERS HEALTH slider and tell the terminal what felt right.


## 1. The journey: rebirths and walls

The reference player plays solo with Auto Roll and AUTO WAVE on, buys the best value die or upgrade after each run and in the breaks between waves, sells half of what they roll, continues from checkpoints, and rebirths as soon as they can. They buy nothing with Robux.

|  | Needs | Now | Target | Tuned |
| --- | --- | --: | --: | --: |
| Rebirth 1 | reach wave 50 | 0.4 h | - | 0.4 h |
| Rebirth 2 | clear Grasslands | 3.1 h | - | 3.1 h |
| Rebirth 3 | clear Desert | 6.6 h | 7 h | 7.2 h |
| Rebirth 4 | clear Swamp | 13.2 h | 14 h | 14.1 h |
| Rebirth 5 | clear Sky Realm | 24.1 h | 28 h | 28.4 h |
| Whole game | clear all 8 worlds | 24.1 h |  | 28.4 h |

The first two rebirths have no target (-): they come when the reference player reaches wave 50 and clears Grasslands, whose first 25 waves are set by how hard they are for a new player and whose climb from wave 26 puts the wall of a player with no rebirth at wave 90 (section 2).

**Ocean Islands, Haunted Forest and Sky Realm are COMING SOON in the game today** (`Data.Lobby.ComingSoon`). Until they open, Volcano is the end: the reference player has 4 rebirths at 14.1 h and clears Volcano at 19.3 h, and the next rebirth waits for the closed worlds. The numbers here are for all 8 worlds, ready for when they open.

**Walls.** From each rebirth point, the same player keeps playing without rebirthing, for up to twice as long as the next rebirth takes, or until 60 runs in a row bring nothing new. Where they end up stuck:

| Player | Played on for | Target wall | Stuck at | Best die by then | Luck |
| --- | --: | --- | --- | --- | --: |
| 0 rebirths | 5.5 h | Grasslands 90 | Grasslands 89 | Ruby | 1.87K |
| 1 rebirth | 8.5 h | Desert 90 | Desert 89 | Platinum | 480K |
| 2 rebirths | 14.2 h | Snow 90 | Snow 89 | Sunfire | 840M |
| 3 rebirths | 28.7 h | Ocean 90 | Ocean 97 | Quasar | 6.56T |

![Progress over time](progress.svg)



### A new player's first half hour

A new profile has the Wooden die (x1 Luck) and 300 Coins. The model's player spends them on Roll Speed I and Coins I. Every roll below is really rolled (1,500 first runs each, with random mutations, traits and nights; `first_run.py`), for two players: one buys in the breaks of the run, the other only after it.

| First run (5 Common turrets) | Commons seen in the 20 free rolls | in the whole run | Commons among the turrets rolled, waves 1-5 | waves 6-20 | Lost at the wave-10 boss | Half are out by | Lost at, on average |
| --- | --: | --: | --: | --: | --: | --: | --: |
| Before: buys in the breaks | 0.1 | 1.7 | 2% | 1% | 33% | wave 20 | 27 |
| Before: buys after the run | 0.1 | 0.7 | 2% | 2% | 46% | wave 19 | 17 |
| Now: buys in the breaks | 3.0 | 4.5 | 61% | 8% | 7% | wave 30 | 31 |
| Now: buys after the run | 3.0 | 4.9 | 63% | 62% | 30% | wave 18 | 16 |

In the 20 free rolls a player sees Giant Mousetrap (1 in 9) 72%, Giant Toaster (1 in 6) 82%, Spring Glove (1 in 4) 50%, Rock Goat (1 in 3) 50%, Wobbly Tube Man (1 in 2) 47% of the time.

The player who buys in the breaks gets Luck I after wave 6 (2 min, 100% of players get that far), the Stone die after wave 5 (2 min, 100%), the Iron die after wave 10 (3 min, 93%), the Gold die after wave 23 (8 min, 64%), the Emerald die after wave 36 (15 min, 39%).

The model's average player, run by run (dice and Luck upgrades only):

| When | Run | Buys on the way | Luck after it |
| --- | --- | --- | --: |
| 0 to 24 min | Grasslands, to wave 51 | Stone die, Luck 1, Luck 2, Iron die, Luck 3, Gold die, Emerald die, Luck 4, Sapphire die | x330 |
| 24 to 65 min | Grasslands, to wave 80 | Stone die, Luck 1, Luck 2, Iron die, Luck 3, Gold die, Emerald die, Luck 4, Sapphire die, Luck 5, Ruby die, Luck 6 | x2.21K |

**The Day-7 free rebirth** of the daily streak counts as a full rebirth with nothing reset (it opens the next dice group and the next rebirth needs the next step). A player who plays a little every day gets more of them before the end, so it works as a catch-up for light players (playing without it: Sky Realm at 28.4 h):

| Plays | Free rebirths on the way | Sky Realm cleared after (hours played) |
| --- | --: | --: |
| 1 h a day | 2 | 20.3 h |
| 2 h a day | 1 | 24.7 h |
| 4 h a day | 0 | 28.4 h |

## 2. Monster strength per world

Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the existing multipliers stay). **Grasslands' first 25 waves are set by how hard they are for a new player** (`Early` in `targets.json`; fitted again to the Wooden start, 2027-01-01): a fresh profile (the Wooden die, 3 turrets, buying in the breaks) uses about 30% of its turrets' damage on wave 1, 40% on wave 24 and 50% on the wave-10 boss. These shares look lower than the 30%, 60% and 65% of the Iron start because this player buys in the breaks; the real dice in section 1 show that the first run ends about where it did. That gives Grasslands health x0.584 and 13.1% more a wave. **From wave 26 its monsters grow 10.2% a wave** (`Waves.LateGrowthFrom`, `LateGrowthPerWave`), so a player without a rebirth gets stuck around wave 90 and needs the first rebirth (wave 50) to clear it. One Divine or rarer turret alone still clears every Grasslands wave (the table after this one). Every 25 waves cleared in a run add a turret slot (your ask of 2026-12-18; `Placement.Limits.WaveStep`), so waves 26, 51 and 76 on are fought with 1, 2 and 3 more turrets, and the model counts them. The other worlds climb about 5% a wave, so each run starts easy and your Luck decides how far you get. A new world starts like the last world's wave *step back* (easier than the last world's end, so a world you just unlocked is playable). Every 10 waves a boss; the last boss of a world is the toughest. Boss health is set so a boss takes about as much Luck as the waves around it (Grasslands' bosses are sized by its first boss; its last boss is fitted).

| World | Growth a wave | HealthMult | Monster wave 1 | Monster wave 99 | Last boss | Step back |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 1.091 -> 1.131, from wave 26: 1.102 | x0.584 | 272 -> 93 | 2.63M -> 2.8M | 435M -> 459M |  |
| Desert | 1.050 -> 1.050 | x971 | 296K -> 311K | 40.8M -> 42.9M | 7B -> 7.42B | 37 waves |
| Snow | 1.050 -> 1.050 | x20.6K | 13.2M -> 13.2M | 2B -> 2B | 386B -> 386B | 50 waves |
| Swamp | 1.050 -> 1.050 | x45.3K | 53.5M -> 50.7M | 9.15B -> 8.67B | 1.67T -> 1.54T | 83 waves |
| Volcano | 1.050 -> 1.050 | x147K | 220M -> 198M | 37B -> 33.2B | 6.85T -> 6.17T | 83 waves |
| Ocean Islands | 1.050 -> 1.050 | x401K | 922M -> 770M | 147B -> 123B | 23.5T -> 19.7T | 83 waves |
| Haunted Forest | 1.050 -> 1.050 | x2.72M | 7.64B -> 7.07B | 1.21T -> 1.12T | 205T -> 190T | 74 waves |
| Sky Realm | 1.050 -> 1.050 | x20.4M | 63.7B -> 65.3B | 10.1T -> 10.4T | 1.36Qa -> 1.35Qa | 73 waves |

**One turret alone on Grasslands** (your ask of 2026-12-18: "the divine to infinite turrets should be able to solo clear"). The weakest turret of each tier, alone, with no mutation, no DPS trait, no upgrade and no rebirth, against every wave, the bosses and the last boss included, at night (monsters 1.25x tougher). *Load* is how much of the turret's damage its hardest wave needs, as the model judges a wave: 1 = it just holds, above 1 the wave gets through. The tuner keeps Divine and rarer at 0.8 or less, a margin for what the model can't see.

| Tier | Turrets | Weakest | Now: hardest wave, load | Tuned: hardest wave, load | Clears alone |
| --- | --: | --- | --: | --: | --- |
| Legendary | 5 | Disco Ball | wave 100: 152.85 | wave 100: 162.14 | no |
| Mythic | 5 | Dice Thrower | wave 100: 5.01 | wave 100: 5.30 | no |
| Divine | 5 | Tornado Jar | wave 65: 0.41 | wave 65: 0.41 | yes |
| Celestial | 5 | Chess Master | wave 65: 0.29 | wave 65: 0.29 | yes |
| Cosmic | 5 | Star Bear | wave 65: 0.22 | wave 65: 0.22 | yes |
| Infinite | 5 | The Cursor | wave 65: 0.21 | wave 65: 0.21 | yes |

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
| Stone | 2 | 0 | 100 | 500 |
| Iron | 5 | 0 | 250 | 1.5K |
| Gold | 12 | 0 | 1.3K | 5.3K |
| Emerald | 30 | 0 | 7.9K | 20K |
| Sapphire | 75 | 0 | 46K | 74K |
| Ruby | 200 | 0 | 300K | 300K |
| Amethyst | 500 | 1 | 1.8M | 1.8M |
| Obsidian | 1.5K | 1 | 3.5M | 3.5M |
| Crystal | 5K | 1 | 7.2M | 7.2M |
| Platinum | 20K | 1 | 16M | 16M |
| Diamond | 100K | 2 | 24M | 24M |
| Starsteel | 500K | 2 | 36M | 50M |
| Moonstone | 3M | 2 | 54M | 150M |
| Sunfire | 20M | 2 | 81M | 460M |
| Aurora | 150M | 3 | 650M | 690M |
| Eclipse | 1.2B | 3 | 3.2B | 1.8B |
| Nebula | 10B | 3 | 11B | 6.5B |
| Quasar | 100B | 3 | 45B | 26B |
| Pulsar | 1.5T | 4 | 87B | 180B |
| Singularity | 25T | 4 | 470B | 960B |
| Chrono | 500T | 4 | 2.8T | 5.8T |
| Astral | 10Qa | 4 | 17T | 35T |
| Omniverse | 100Qa | 5 | 140T | 53T |
| Infinity | 1Qi | 5 | 850T | 80T |

**After the 5th rebirth** (the post-game) the dice of the last group are priced by carrying on the price growth of the groups before. The reference player climbs back to a Sky Realm clear 9.7 h after that rebirth, buys Omniverse 9.5 h after it, buys Infinity 10.9 h after it.

## 4. Upgrades: what a Coin buys

Defence = the damage a second of your best turrets. Your best turret's DPS grows about as the square root of (Luck x rolls) (the item data: DPS ~ rarity^0.5), so +20% Luck or +20% roll speed is worth about +9.5% defence, while +10% turret damage is +10%. *Coins per +10%* is the price of 10% more defence at that hex: lower is better value.

| Branch | Hex | Gives | Cost | Defence | Coins per +10% |
| --- | --: | --: | --: | --: | --: |
| Luck | 1 | +60% | 400 | x1.263 | 163 |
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
| Roll Speed | 1 | +8% | 80 | x1.035 | 224 |
| Roll Speed | 2 | +8% | 300 | x1.037 | 782 |
| Roll Speed | 3 | +10% | 2K | x1.051 | 3.83K |
| Roll Speed | 4 | +10% | 12K | x1.057 | 20.7K |
| Roll Speed | 5 | +12% | 80K | x1.079 | 101K |
| Roll Speed | 6 | +12% | 600K | x1.094 | 639K |

**Roll Speed is the worst buy in the tree.** A hex gives less defence than the Luck hex in the same place and costs more. *Fair* is the price at which it buys as much defence per Coin as that Luck hex; the proposal is 1.5x fair (faster rolls also feel better), rounded. The last two columns are when the reference player buys the hex, in minutes after a rebirth (the median over their cycles).

| Roll Speed hex | Gives | Cost now | Fair | Proposed | Bought after (now) | Bought after (proposed) |
| --: | --: | --: | --: | --: | --: | --: |
| 1 | +8% | 80 | 58 | 80 | 1 min | 1 min |
| 2 | +8% | 300 | 185 | 300 | 2 min | 2 min |
| 3 | +10% | 2K | 1.17K | 2K | 3 min | 3 min |
| 4 | +10% | 12K | 8.74K | 12K | 6 min | 6 min |
| 5 | +12% | 80K | 58.1K | 80K | 13 min | 13 min |
| 6 | +12% | 600K | 426K | 600K | 22 min | 22 min |

Every upgrade hex is cheap next to the dice, so the whole tree is bought again within a few hours of each rebirth either way. The new prices move Roll Speed up in that climb, next to the Luck hexes, instead of last.

## 5. How much damage monsters do

**To you.** A hit on a player = the monster's Damage x DamageGrowthPerWave^(wave - 1) x EnemyDamageMult (3) x horde 0.4 x DamageTakenMult (0.4). Your health = 100 x 1.025^(wave - 1) x the world's PlayerHealthMult. At most 5 monsters can hit you in 1.6 s. Seconds to die = standing in the middle of the horde, no upgrades, no regeneration.

| World | Wave 1 | Wave 50 | Wave 99 | Last boss now: hits to kill you | Last boss, tuned |
| --- | --: | --: | --: | --: | --: |
| Grasslands | 13 s | 12 s | 11 s | 2 (58% a hit) | 2 (58% a hit) |
| Desert | 13 s | 11 s | 9 s | 2 (64% a hit) | 2 (64% a hit) |
| Snow | 13 s | 11 s | 11 s | 2 (66% a hit) | 2 (66% a hit) |
| Swamp | 13 s | 11 s | 10 s | 2 (73% a hit) | 2 (73% a hit) |
| Volcano | 13 s | 11 s | 8 s | 2 (71% a hit) | 2 (71% a hit) |
| Ocean Islands | 13 s | 10 s | 9 s | 2 (79% a hit) | 2 (79% a hit) |
| Haunted Forest | 13 s | 10 s | 9 s | 2 (78% a hit) | 2 (78% a hit) |
| Sky Realm | 13 s | 9 s | 8 s | 2 (86% a hit) | 2 (86% a hit) |

That already scales with the waves and stays about the same through the game, so it isn't changed: the turrets decide how many monsters reach you, the walls and rooms how long you can hide.

**The last boss takes 2 hits** to kill you (your ask of 2026-12-16; targets `FinalBossHits`): its hit is 58–86% of your health in every world with no Health upgrades, so a player at full health lives through one hit. `Combat.FinalBossDamageTakenMult` 0.097 for the boss of wave 100 only; the other bosses keep `BossDamageTakenMult` 0.25. Health upgrades (the tree and Rebirth Stats) give more hits, and so does Iron Skin.

**To your walls and rooms.** Structures grow with their rarity, so monster hits on them grow with the monsters (since 2026-12-16, `WaveMath.StructureDamage`): a monster hits a structure for its damage x the same HealthMult x growth^(wave - 1) its health gets, x `Combat.StructureDamageMult`, and never less than its plain hit (so the first waves of Grasslands stay as they were). Then a structure at your frontier lasts about the same time all game. *Now* is the game's data, *tuned* the new monster strength with the new `StructureDamageMult`:

| Player at their wall | Where | Best wall or room (health) | Hit now | 10 attackers break it in | Hit tuned | 10 attackers, tuned |
| --- | --- | --: | --: | --: | --: | --: |
| 0 rebirths | Grasslands 89 | 512K | 1.35K | 38 s | 1.39K | 37 s |
| 1 rebirth | Desert 89 | 5.83M | 30.2K | 19 s | 31.7K | 18 s |
| 2 rebirths | Snow 89 | 228M | 908K | 25 s | 908K | 25 s |
| 3 rebirths | Ocean 97 | 9.27B | 56.1M | 17 s | 46.9M | 20 s |

`Combat.StructureDamageMult` = 0.032 puts the middle of that column at about 25 s.

## 6. The item ladder: turrets and structures to grow into

Your best turret is about the rarest one you roll in a run: rarity N about Luck x rolls. As your Luck grows, a new turret should come into reach every few times your Luck multiplies. Where the next turret is 15x or more rarer than the last, more Luck gives you nothing until you reach it: a flat stretch. The model looks for them along the reference player's way (from their first run in a world to their last).

**No flat stretch is left:** in every world the next turret is less than 15x rarer than the last.

## 7. What the Robux passes change

The same reference player with each pass. Hours to each rebirth (tuned numbers).

| Passes | Rebirth 1 | Rebirth 2 | Rebirth 3 | Rebirth 4 | Rebirth 5 |
| --- | --: | --: | --: | --: | --: |
| No passes | 0.4 h | 3.1 h | 7.2 h | 14.1 h | 28.4 h |
| Nonstop Rolling (R$ 1,000) | 0.4 h | 2.9 h | 6.4 h | 12.4 h | 25.7 h |
| 1.5x Luck (R$ 199) | 0.4 h | 2.6 h | 6.3 h | 11.7 h | 24.2 h |
| 3x Luck (R$ 499) | 0.3 h | 2.1 h | 4.6 h | 9.1 h | 17.9 h |
| 2x Coins (R$ 199) | 0.3 h | 1.9 h | 3.9 h | 7.8 h | 16.1 h |
| 2x Roll Speed (R$ 249) | 0.3 h | 2.6 h | 6.0 h | 11.5 h | 24.3 h |
| Double Roll + VIP (R$ 799) | 0.3 h | 1.6 h | 3.3 h | 8.8 h | 15.7 h |
| All of them | 0.2 h | 0.6 h | 1.9 h | 3.9 h | 7.9 h |

**Most time saved per Robux: 2x Coins** (12.3 h less to rebirth 5, 6.2 h per 100 Robux; the others, per 100 Robux: 3x Luck 2.1 h, 1.5x Luck 2.1 h, 2x Roll Speed 1.7 h, Double Roll + VIP 1.6 h, Nonstop Rolling 0.3 h). Coins are what the climb waits on (dice and upgrades), so more Coins beats more Luck.

A pass makes every cycle shorter, but it can't skip a rebirth: the dice of the next group stay locked, so a paying player meets the same walls, sooner.

**Jackpot rolls.** A Jackpot (x1,000) or Mega Jackpot (x10,000) roll is one item at that much Luck: about as good as the best of 1,000 or 10,000 normal rolls. Used at the start of a run, it gives you the turret you'd otherwise roll far into it. The table compares it with the best turret of your first 5 minutes, for the reference player at each wall:

| Player | Rolls in 5 min | Best turret after 5 min (DPS) | One Jackpot roll | One Mega Jackpot roll | Auto Roll to match it (Jackpot / Mega) |
| --- | --: | --: | --: | --: | --: |
| 0 rebirths at Grasslands 89 | 334 | 301K | 405K (1.3x) | 1.07M (3.6x) | 15 min / 2.5 h |
| 1 rebirth at Desert 89 | 334 | 6.54M | 6.38M (1.0x) | 15.4M (2.4x) | 15 min / 2.5 h |
| 2 rebirths at Snow 89 | 334 | 206M | 161M (0.8x) | 427M (2.1x) | 15 min / 2.5 h |
| 3 rebirths at Ocean 97 | 334 | 11.9B | 9.1B (0.8x) | 32.6B (2.7x) | 15 min / 2.5 h |

So one Jackpot is about the turret you'd have 5 minutes into a run (0.8x to 1.3x), a Mega Jackpot 2.1x to 3.6x that: a head start, not a skip, and neither moves a wall. These are averages: a single roll can miss (when no rare item hits, the roll gives a random one of the easy items).

## 8. Co-op presets

In co-op your own dice, upgrades, rebirths and passes don't count: everyone plays with the world's preset Luck, 3 turrets each and the preset's Roll Speed. A co-op run has no checkpoints, so the party must play all 100 waves in one go. *Needed* is the smallest preset Luck at which the reference player's party clears the world (each extra player adds 75% monster health and 3 turrets). The proposal is the 2-player number, rounded up: a pair has to play well, a full party has room to spare. It is never lower than today's preset, so co-op gets no harder anywhere.

| World | Preset now | Needed, 2 players | Needed, 4 players | Proposed preset | Solo, first run | Solo, at the clear |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 250K | 190K | 158K | 250K | 330 | 73.3K |
| Desert | 600M | 87.2M | 73.9M | 600M | 97.8K | 13.1M |
| Snow | 1T | 539B | 429B | 1T | 98.1M | 65.6B |
| Swamp | 15T | 11.5T | 9.39T | 15T | 547B | 569B |
| Volcano | 400T | 178T | 149T | 400T | 6.83T | 7.09T |
| Ocean Islands | 6Qa | 2.2Qa | 1.81Qa | 6Qa | 110T | 110T |
| Haunted Forest | 3Qi | 394Qa | 307Qa | 3Qi | 110T | 38.1Qa |
| Sky Realm | 75Qi | 46.1Qi | 38.9Qi | 75Qi | 38.1Qa | 788Qa |

**Decided 2026-12-16:** the rebirth steps (wave 50, clear Grasslands, Desert, Swamp, Sky Realm) count your solo records only (profile `Stats.HighestSoloWave` and `HighestSoloClearedWorld`), so a party with these presets can't carry a new player through all 8 worlds and 5 rebirths in a row, skipping every wall. A co-op clear still unlocks the next world for every member.
