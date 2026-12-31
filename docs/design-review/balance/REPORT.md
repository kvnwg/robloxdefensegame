# Balance report

Written by `tools/balance/report.py` from the tuned numbers in `tools/balance/out/tuned.json` (targets: `tools/balance/targets.json`). How the model works: `MODEL.md`. *Now* is the game data before the change these numbers are for: the old turrets and the monsters fitted to them, *tuned* the proposal.

## In short

- **The game now** (before the change): the reference player clears all 8 worlds in 29.1 h.

- **Tuned:** rebirths at 0.8, 3.3, 7.0, 14.3, 27.4 h (targets -, -, 7, 14, 28), all 8 worlds in 27 h. Skip a rebirth and you hit a wall (0 rebirths: Grasslands 89, 1 rebirth: Desert 89, 2 rebirths: Snow 89, 3 rebirths: Ocean 89).

- **Grasslands' first 25 waves are harder** (your 'make waves 1-25 harder now', 2026-12-18): a new player's turrets use about 30% of their damage on wave 1 and 60% on wave 24 (13% and 20% before), so the first bosses are a real test. A new player starts with the Iron die (your 'sure', 2026-12-18) and spends the 300 starting Coins on upgrades; the model's first run then ends at the wave-30 boss (counting the nights by their share of the day: the same as by day; in a run where every wave falls at night, at the wave-20 boss). From wave 26 monsters grow 9.9% a wave, so a player who never rebirths still gets stuck around wave 90. One Divine or rarer turret alone still clears every Grasslands wave (section 2).

- **Grasslands nights are in the model** (2026-12-18): at night monsters spawn 1.25x tougher and walk 1.1x faster, for 40% of each 4-minute day. When a wave falls in a night depends on how long the waves take and when START is pressed, so the model counts the night on every wave by its share of the day (40%). A run doesn't average: a boss spawns at its wave's start, in the day or at night. Played through 3,000 random clocks (`night_spread.py`), a new player's first run ends at the wave-20 boss in 71%, wave 29 in 13% and the wave-30 boss in 16% of runs when START is pressed by hand, and at wave 29 in 87% and the wave-30 boss in 13% with AUTO WAVE on; the model's share says the wave-30 boss. One Divine or rarer turret alone is still checked at full night (section 2).

- **A turret and a structure slot every 25 waves** (your ask of 2026-12-18): the model fights waves 26–50 with one more turret, 51–75 with two and 76–100 with three, on top of what rebirths add, and the tuned numbers count them.

- **Monster variety** (your 'also i need more monster variance' and 'please balance accordingly', 2026-12-18): the model now knows who comes in each act, the two-boss waves, the wave twists and elites, and what each monster power adds to the damage a wave takes to kill (split copies, heals, wards, front shields, burrowing, boss minions; `monsters.py`, which matches the game's `WaveMath` on every wave). The tuned numbers take them in. A new cast doesn't make a wave jump in health (`Waves.MixFrom`), and a twist wave brings a normal wave's health in another shape (section 2). Bombers', ranged and slam hits on structures and players aren't in the model yet.

- **Worlds 6–8 are COMING SOON** in the game today, so until they open you get 4 rebirths (at 14.3 h) and Volcano is the end (cleared at 22.1 h) (section 1).

- **The 54 new turrets** ('replace all previous turrets with these ideas', 2026-12-31) are what the reference player rolls and places, each counted with what it was measured to do with its DPS (end of section 2).

- **What changes:** dice need rebirths (each rebirth unlocks the next group) and get new prices; every world gets a monster strength (HealthMult, growth a wave, boss health); monsters hit walls and rooms harder as they get stronger (`StructureDamageMult` 0.032); Roll Speed gets cheaper; co-op presets get the Luck a party needs.

- **Decided 2026-12-16:** the last boss takes 2 hits to kill you (section 5); the rebirth steps count your solo records only, and co-op clears still unlock worlds (section 8).

- **Still a guess until you've played it:** the Studio bot (the free Wooden die, no upgrades) died at waves 22 to 31 on the old, easier numbers, sooner than the model said. A fresh profile starts on Iron now, as the model's does, but a real first run may still end sooner than the model's. Play it with the admin MONSTERS HEALTH slider and tell the terminal what felt right.


## 1. The journey: rebirths and walls

The reference player plays solo with Auto Roll and AUTO WAVE on, buys the best value die or upgrade after each run, sells half of what they roll, continues from checkpoints, and rebirths as soon as they can. They buy nothing with Robux.

|  | Needs | Now | Target | Tuned |
| --- | --- | --: | --: | --: |
| Rebirth 1 | reach wave 50 | 0.7 h | - | 0.8 h |
| Rebirth 2 | clear Grasslands | 2.9 h | - | 3.3 h |
| Rebirth 3 | clear Desert | 6.7 h | 7 h | 7.0 h |
| Rebirth 4 | clear Swamp | 15.2 h | 14 h | 14.3 h |
| Rebirth 5 | clear Sky Realm | 29.1 h | 28 h | 27.4 h |
| Whole game | clear all 8 worlds | 29.1 h |  | 27.4 h |

The first two rebirths have no target (-): they come when the reference player reaches wave 50 and clears Grasslands, whose first 25 waves are set by how hard they are for a new player and whose climb from wave 26 puts the wall of a player with no rebirth at wave 90 (section 2).

**Ocean Islands, Haunted Forest and Sky Realm are COMING SOON in the game today** (`Data.Lobby.ComingSoon`). Until they open, Volcano is the end: the reference player has 4 rebirths at 14.3 h and clears Volcano at 22.1 h, and the next rebirth waits for the closed worlds. The numbers here are for all 8 worlds, ready for when they open.

**Walls.** From each rebirth point, the same player keeps playing without rebirthing, for up to twice as long as the next rebirth takes, or until 60 runs in a row bring nothing new. Where they end up stuck:

| Player | Played on for | Target wall | Stuck at | Best die by then | Luck |
| --- | --: | --- | --- | --- | --: |
| 0 rebirths | 5.5 h | Grasslands 90 | Grasslands 89 | Ruby | 1.87K |
| 1 rebirth | 8.1 h | Desert 90 | Desert 89 | Platinum | 480K |
| 2 rebirths | 15.0 h | Snow 90 | Snow 89 | Sunfire | 840M |
| 3 rebirths | 26.4 h | Ocean 90 | Ocean 89 | Quasar | 6.56T |

![Progress over time](progress.svg)



**The Day-7 free rebirth** of the daily streak counts as a full rebirth with nothing reset (it opens the next dice group and the next rebirth needs the next step). A player who plays a little every day gets more of them before the end, so it works as a catch-up for light players (playing without it: Sky Realm at 27.4 h):

| Plays | Free rebirths on the way | Sky Realm cleared after (hours played) |
| --- | --: | --: |
| 1 h a day | 2 | 17.8 h |
| 2 h a day | 1 | 24.5 h |
| 4 h a day | 0 | 27.4 h |

## 2. Monster strength per world

Monster health = the data's health x the world's **HealthMult** x **growth**^(wave - 1) (all the existing multipliers stay). **Grasslands' first 25 waves are set by how hard they are for a new player** (`Early` in `targets.json`; your 'make waves 1-25 harder now' of 2026-12-18): a fresh profile (the die its starting Coins buy, 3 turrets) uses about 30% of its turrets' damage on wave 1, 60% on wave 24 and 65% on the wave-10 boss. Until then Grasslands kept its 2026-12-15 numbers, where the same player used 13%, 20% and 43%. That gives Grasslands health x1.7 and 9.1% more a wave. **From wave 26 its monsters grow 9.9% a wave** (`Waves.LateGrowthFrom`, `LateGrowthPerWave`), so a player without a rebirth gets stuck around wave 90 and needs the first rebirth (wave 50) to clear it. One Divine or rarer turret alone still clears every Grasslands wave (the table after this one). Every 25 waves cleared in a run add a turret slot (your ask of 2026-12-18; `Placement.Limits.WaveStep`), so waves 26, 51 and 76 on are fought with 1, 2 and 3 more turrets, and the model counts them. The other worlds climb about 5% a wave, so each run starts easy and your Luck decides how far you get. A new world starts like the last world's wave *step back* (easier than the last world's end, so a world you just unlocked is playable). Every 10 waves a boss; the last boss of a world is the toughest. Boss health is set so a boss takes about as much Luck as the waves around it (Grasslands' bosses are sized by its first boss; its last boss is fitted).

| World | Growth a wave | HealthMult | Monster wave 1 | Monster wave 99 | Last boss | Step back |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 1.052 -> 1.091, from wave 26: 1.099 | x1.7 | 461 -> 272 | 2.3M -> 2.63M | 66.2M -> 435M |  |
| Desert | 1.050 -> 1.050 | x924 | 259K -> 296K | 35.7M -> 40.8M | 1.74B -> 7B | 38 waves |
| Snow | 1.050 -> 1.050 | x20.6K | 7.42M -> 13.2M | 1.12B -> 2B | 140B -> 386B | 49 waves |
| Swamp | 1.050 -> 1.050 | x47.8K | 33.9M -> 53.5M | 5.8B -> 9.15B | 273B -> 1.67T | 83 waves |
| Volcano | 1.050 -> 1.050 | x164K | 157M -> 220M | 26.4B -> 37B | 825B -> 6.85T | 83 waves |
| Ocean Islands | 1.050 -> 1.050 | x480K | 735M -> 922M | 117B -> 147B | 3.32T -> 23.5T | 83 waves |
| Haunted Forest | 1.050 -> 1.050 | x2.94M | 6.86B -> 7.64B | 1.08T -> 1.21T | 63.9T -> 205T | 75 waves |
| Sky Realm | 1.050 -> 1.050 | x19.9M | 64.6B -> 63.7B | 10.3T -> 10.1T | 173T -> 1.36Qa | 75 waves |

**One turret alone on Grasslands** (your ask of 2026-12-18: "the divine to infinite turrets should be able to solo clear"). The weakest turret of each tier, alone, with no mutation, no DPS trait, no upgrade and no rebirth, against every wave, the bosses and the last boss included, at night (monsters 1.25x tougher). *Load* is how much of the turret's damage its hardest wave needs, as the model judges a wave: 1 = it just holds, above 1 the wave gets through. The tuner keeps Divine and rarer at 0.8 or less, a margin for what the model can't see.

| Tier | Turrets | Weakest | Now: hardest wave, load | Tuned: hardest wave, load | Clears alone |
| --- | --: | --- | --: | --: | --- |
| Legendary | 5 | Disco Ball | wave 100: 133.25 | wave 100: 153.04 | no |
| Mythic | 5 | Dice Thrower | wave 100: 5.83 | wave 100: 5.01 | no |
| Divine | 5 | Tornado Jar | wave 100: 0.81 | wave 65: 0.41 | yes |
| Celestial | 5 | Chess Master | wave 95: 0.43 | wave 65: 0.28 | yes |
| Cosmic | 5 | Star Bear | wave 65: 0.44 | wave 65: 0.22 | yes |
| Infinite | 5 | The Cursor | wave 95: 0.35 | wave 65: 0.21 | yes |

### The new turrets

A new turret's DPS is all the damage it does a second, over everything it hits (`Data.TurretActRules`), while an old one's was for one monster. `Dps.Crowd` in it was fitted so the best new turrets of a bag do as much to a horde as the best old ones did (`act_fit.py`), so monsters, walls, barracks and spiked rings keep their place next to them. How much of its DPS each turret gets done was measured with the game's own code (`act_share.luau`): less on monsters it kills at a touch, about all of it on tough ones. *Health* is a monster's health in seconds of the turret's DPS; 130 monsters stand at the base here, about a wave 25 to 30 that is only just held.

| Tier | Turrets | DPS | Health 0.07 | Health 0.25 | Health 1 | Health 4 | Lone boss |
| --- | --: | --: | --: | --: | --: | --: | --: |
| Common | 5 | 86 to 169 | 0.22 | 0.46 | 0.92 | 1.07 | 0.80 |
| Uncommon | 5 | 238 to 536 | 0.74 | 0.92 | 1.18 | 1.20 | 0.80 |
| Rare | 5 | 708 to 4.71K | 0.87 | 1.07 | 1.17 | 1.13 | 0.77 |
| Epic | 6 | 10.2K to 57.8K | 0.87 | 1.13 | 1.23 | 1.23 | 0.81 |
| Legendary | 6 | 356K to 6.62M | 1.02 | 1.21 | 1.27 | 1.28 | 0.80 |
| Mythic | 6 | 12.4M to 173M | 0.90 | 1.08 | 1.21 | 1.15 | 0.78 |
| Divine | 6 | 285M to 3.98B | 1.02 | 1.17 | 1.24 | 1.25 | 0.79 |
| Celestial | 5 | 7.86B to 110B | 0.97 | 1.12 | 1.24 | 1.23 | 0.74 |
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
| Diamond | 100K | 2 | 24M | 24M |
| Starsteel | 500K | 2 | 60M | 36M |
| Moonstone | 3M | 2 | 180M | 54M |
| Sunfire | 20M | 2 | 550M | 81M |
| Aurora | 150M | 3 | 820M | 650M |
| Eclipse | 1.2B | 3 | 1.2B | 3.2B |
| Nebula | 10B | 3 | 2.2B | 11B |
| Quasar | 100B | 3 | 8.8B | 45B |
| Pulsar | 1.5T | 4 | 70B | 87B |
| Singularity | 25T | 4 | 560B | 470B |
| Chrono | 500T | 4 | 4.5T | 2.8T |
| Astral | 10Qa | 4 | 36T | 17T |
| Omniverse | 100Qa | 5 | 290T | 140T |
| Infinity | 1Qi | 5 | 2.1Qa | 850T |

**After the 5th rebirth** (the post-game) the dice of the last group are priced by carrying on the price growth of the groups before. The reference player climbs back to a Sky Realm clear 9.6 h after that rebirth, buys Omniverse 9.3 h after it, buys Infinity 23.1 h after it.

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
| 1 | +8% | 30 | 22 | 30 | 11 min | 11 min |
| 2 | +8% | 300 | 185 | 300 | 11 min | 11 min |
| 3 | +10% | 2K | 1.17K | 2K | 11 min | 11 min |
| 4 | +10% | 12K | 8.74K | 12K | 16 min | 16 min |
| 5 | +12% | 80K | 58.1K | 80K | 42 min | 42 min |
| 6 | +12% | 600K | 426K | 600K | 72 min | 72 min |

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
| 0 rebirths | Grasslands 89 | 512K | 2.04K | 25 s | 1.35K | 38 s |
| 1 rebirth | Desert 89 | 5.83M | 47.1K | 12 s | 30.2K | 19 s |
| 2 rebirths | Snow 89 | 228M | 911K | 25 s | 908K | 25 s |
| 3 rebirths | Ocean 89 | 9.27B | 54M | 17 s | 38M | 24 s |

`Combat.StructureDamageMult` = 0.032 puts the middle of that column at about 25 s.

## 6. The item ladder: turrets and structures to grow into

Your best turret is about the rarest one you roll in a run: rarity N about Luck x rolls. As your Luck grows, a new turret should come into reach every few times your Luck multiplies. Where the next turret is 15x or more rarer than the last, more Luck gives you nothing until you reach it: a flat stretch. The model looks for them along the reference player's way (from their first run in a world to their last).

**No flat stretch is left:** in every world the next turret is less than 15x rarer than the last.

## 7. What the Robux passes change

The same reference player with each pass. Hours to each rebirth (tuned numbers).

| Passes | Rebirth 1 | Rebirth 2 | Rebirth 3 | Rebirth 4 | Rebirth 5 |
| --- | --: | --: | --: | --: | --: |
| No passes | 0.8 h | 3.3 h | 7.0 h | 14.3 h | 27.4 h |
| Nonstop Rolling (R$ 1,000) | 0.7 h | 2.9 h | 6.4 h | 13.3 h | 24.7 h |
| 1.5x Luck (R$ 199) | 0.8 h | 3.0 h | 5.9 h | 11.5 h | 22.2 h |
| 3x Luck (R$ 499) | 0.6 h | 2.3 h | 4.8 h | 9.6 h | 17.3 h |
| 2x Coins (R$ 199) | 0.5 h | 2.1 h | 4.2 h | 8.5 h | 15.8 h |
| 2x Roll Speed (R$ 249) | 0.7 h | 2.9 h | 6.2 h | 13.5 h | 24.4 h |
| Double Roll + VIP (R$ 799) | 0.6 h | 2.1 h | 4.5 h | 9.3 h | 16.2 h |
| All of them | 0.5 h | 1.1 h | 2.6 h | 4.9 h | 9.5 h |

**Most time saved per Robux: 2x Coins** (11.6 h less to rebirth 5, 5.8 h per 100 Robux; the others, per 100 Robux: 1.5x Luck 2.6 h, 3x Luck 2.0 h, Double Roll + VIP 1.4 h, 2x Roll Speed 1.2 h, Nonstop Rolling 0.3 h). Coins are what the climb waits on (dice and upgrades), so more Coins beats more Luck.

A pass makes every cycle shorter, but it can't skip a rebirth: the dice of the next group stay locked, so a paying player meets the same walls, sooner.

**Jackpot rolls.** A Jackpot (x1,000) or Mega Jackpot (x10,000) roll is one item at that much Luck: about as good as the best of 1,000 or 10,000 normal rolls. Used at the start of a run, it gives you the turret you'd otherwise roll far into it. The table compares it with the best turret of your first 5 minutes, for the reference player at each wall:

| Player | Rolls in 5 min | Best turret after 5 min (DPS) | One Jackpot roll | One Mega Jackpot roll | Auto Roll to match it (Jackpot / Mega) |
| --- | --: | --: | --: | --: | --: |
| 0 rebirths at Grasslands 89 | 334 | 300K | 403K (1.3x) | 1.06M (3.5x) | 15 min / 2.5 h |
| 1 rebirth at Desert 89 | 334 | 6.52M | 6.38M (1.0x) | 15.4M (2.4x) | 15 min / 2.5 h |
| 2 rebirths at Snow 89 | 334 | 206M | 161M (0.8x) | 427M (2.1x) | 15 min / 2.5 h |
| 3 rebirths at Ocean 89 | 334 | 11.9B | 9.1B (0.8x) | 32.6B (2.7x) | 15 min / 2.5 h |

So one Jackpot is about the turret you'd have 5 minutes into a run (0.8x to 1.3x), a Mega Jackpot 2.1x to 3.5x that: a head start, not a skip, and neither moves a wall. These are averages: a single roll can miss (when no rare item hits, the roll gives a random one of the easy items).

## 8. Co-op presets

In co-op your own dice, upgrades, rebirths and passes don't count: everyone plays with the world's preset Luck, 3 turrets each and the preset's Roll Speed. A co-op run has no checkpoints, so the party must play all 100 waves in one go. *Needed* is the smallest preset Luck at which the reference player's party clears the world (each extra player adds 75% monster health and 3 turrets). The proposal is the 2-player number, rounded up: a pair has to play well, a full party has room to spare. It is never lower than today's preset, so co-op gets no harder anywhere.

| World | Preset now | Needed, 2 players | Needed, 4 players | Proposed preset | Solo, first run | Solo, at the clear |
| --- | --: | --: | --: | --: | --: | --: |
| Grasslands | 250K | 168K | 140K | 250K | 8.8 | 73.3K |
| Desert | 600M | 79M | 67.2M | 600M | 77.1K | 61.2M |
| Snow | 1T | 540B | 431B | 1T | 10.1M | 52.1B |
| Swamp | 7.5T | 13.4T | 11.1T | 15T | 65.6B | 569B |
| Volcano | 400T | 218T | 185T | 400T | 8.13B | 7.09T |
| Ocean Islands | 6Qa | 3.19Qa | 2.68Qa | 6Qa | 110T | 110T |
| Haunted Forest | 3Qi | 493Qa | 382Qa | 3Qi | 1.84Qa | 38.1Qa |
| Sky Realm | 75Qi | 45Qi | 37.9Qi | 75Qi | 38.1Qa | 788Qa |

**Decided 2026-12-16:** the rebirth steps (wave 50, clear Grasslands, Desert, Swamp, Sky Realm) count your solo records only (profile `Stats.HighestSoloWave` and `HighestSoloClearedWorld`), so a party with these presets can't carry a new player through all 8 worlds and 5 rebirths in a row, skipping every wall. A co-op clear still unlocks the next world for every member.
