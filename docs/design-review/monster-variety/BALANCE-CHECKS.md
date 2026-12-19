# Monster variety: one-turret checks for Studio (balance)

Written by `tools/balance/variety_checks.py` from the data in `src/` (re-run it after the data changes). The balance model now counts the monster powers (split copies, heals, wards, front shields, burrowing, elites, boss minions; `tools/balance/monsters.py`), partly from first guesses. These checks test those guesses in the game.

**How:** admin PLAY the world at the wave (by day: in Grasslands TOOLS "Toggle night" until it is day), god mode on, ITEMS: the turret (no mutation, trait None) at the plaza centre, nothing else placed; stand 9 studs south of it; START the wave. Write down the wave's time, whether monsters piled up on you, and the play log row of that wave (`PLAYLOG,`). *Load* is how much of the turret's damage the wave needs as the model judges it: under 1 it should clear the wave with few monsters reaching you; above 1 monsters should pile up on you (with god mode on the wave may still end, slowly). The waves are plain ones of acts 2, 3 and 4 (no boss, no twist; a wave the admin start lands on may still roll elites). Each row lists the wave's share of monsters with each power, so a surprise can be traced to a power.

| World | Wave | Turret | Load | Model says | Powers add | Front shields | Other powers (share of monsters) |
| --- | --: | --- | --: | --- | --: | --: | --- |
| Grasslands | 33 | Hexbolt Arbalest (`HexboltArbalest`, Legendary, Ballista) | 0.72 | should hold | +10% | 15% | Charge 17%, Ranged 11%, Explode 8% |
| Grasslands | 33 | Glacier Cannon (`GlacierCannon`, Epic, Frost) | 1.75 | should fail | +10% | 15% | Charge 17%, Ranged 11%, Explode 8% |
| Grasslands | 58 | Starbinder Arbalest (`StarbinderArbalest`, Divine, Ballista) | 0.60 | should hold | +23% | 14% | Charge 15%, Leap 15%, Explode 8% |
| Grasslands | 58 | Longshot Railgun (`LongshotRailgun`, Epic, Sniper) | 4.67 | should fail | +23% | 14% | Charge 15%, Leap 15%, Explode 8% |
| Grasslands | 83 | Nebula Needler (`NebulaNeedler`, Mythic, Laser) | 0.64 | should hold | +21% | 16% | Leap 23%, Ranged 15% |
| Grasslands | 83 | Meteor Hammer (`MeteorHammer`, Legendary, Cannon) | 2.98 | should fail | +21% | 16% | Leap 23%, Ranged 15% |
| Desert | 33 | Gravity Well Launcher (`GravityWellLauncher`, Mythic, Rocket) | 0.70 | should hold | +13% | 14% | Ranged 11% |
| Desert | 33 | Nebula Needler (`NebulaNeedler`, Mythic, Laser) | 2.65 | should fail | +13% | 14% | Ranged 11% |
| Desert | 58 | Starbinder Arbalest (`StarbinderArbalest`, Divine, Ballista) | 0.72 | should hold | +28% | 14% | Charge 14%, Ranged 11%, Leap 11% |
| Desert | 58 | Storm Spire (`StormSpire`, Mythic, Tesla) | 1.99 | should fail | +28% | 14% | Charge 14%, Ranged 11%, Leap 11% |
| Desert | 83 | Comet Tail Prism (`CometTailPrism`, Celestial, Beam) | 0.43 | should hold | +51% | 15% | Charge 19%, Leap 15% |
| Desert | 83 | Frozen Time Clock (`FrozenTimeClock`, Mythic, Frost) | 3.11 | should fail | +51% | 15% | Charge 19%, Leap 15% |

*Powers add* is how much more damage the wave takes to kill than its plain health (copies of splitters, heals, wards, burrowing, elites); *front shields* the share of its health behind a front shield (single shots from the front do 60% less). The other powers (charge, leap, explode, ranged) don't change the damage it takes, but bombers and ranged monsters can break the turret: if the turret is destroyed, write that down too (the model doesn't count turret losses yet).

## Results in Studio (2026-12-18, PC)

Run as above, on the Iron-start numbers (Part 18 in Studio, commit e3e4b2f): admin PLAY, god mode, one turret at the plaza centre, the player 9 studs south. Times, counts and night shares are from each wave's play log row (`tools/balance/measured/play-2026-12-18-variety.csv`, the rows are below). *Near* is the row's `near` column: monsters that came within 12 studs of the player. A capped wave was ended with Kill all after about 150 s.

| World | Wave | Turret | Model says | Wave time | Killed | Near | Turret | Night | Verdict |
| --- | --: | --- | --- | --: | --: | --: | --- | --: | --- |
| Grasslands | 33 | Hexbolt Arbalest | hold | 16.4 s | 325/326 | 4 | kept | 0.00 | held, as the model says |
| Grasslands | 33 | Glacier Cannon | fail | 151.1 s (capped) | 305/326 | 215 | kept | 0.54 | failed, as the model says |
| Grasslands | 58 | Starbinder Arbalest | hold | 21.1 s | 556/556 | 1 | kept | 0.00 | held, as the model says |
| Grasslands | 58 | Longshot Railgun | fail | 151.3 s (capped) | 318/556 | 370 | destroyed | 0.14 | failed, as the model says |
| Grasslands | 83 | Nebula Needler | hold | 149.7 s | 537/537 | 611 | kept | 0.28 | **struggled: the model is off.** Every monster died, but only after 150 s, with the horde piled on the player for about 2 minutes |
| Grasslands | 83 | Meteor Hammer | fail | 150.9 s (capped) | 154/448 | 319 | destroyed (at about 23 s) | 0.25 | failed, as the model says |
| Desert | 33 | Gravity Well Launcher | hold | 41.6 s | 376/376 | 225 | kept | 0.00 | **cleared, but many came close.** The wave was done in 42 s, but 225 of 376 monsters reached the player first: more than the "few" the model means |
| Desert | 33 | Nebula Needler | fail | 144.5 s | 374/374 | 290 | kept | 0.00 | failed (with god mode the wave ended, slowly), as the model says |
| Desert | 58 | Starbinder Arbalest | hold | 25.8 s | 626/626 | 28 | kept | 0.00 | held, as the model says |
| Desert | 58 | Storm Spire | fail | 150.9 s (capped) | 54/353 | 234 | destroyed (at about 27 s) | 0.00 | failed, as the model says |
| Desert | 83 | Comet Tail Prism | hold | 41.3 s | 876/876 | 0 | kept | 0.00 | held, as the model says |
| Desert | 83 | Frozen Time Clock | fail | 150.6 s (capped) | 258/556 | 383 | destroyed (at about 51 s) | 0.00 | failed, as the model says |

**10 of 12 match the model.** Every "should fail" run failed, and four of the six turrets were destroyed (the model doesn't count turret losses yet).

The two misses are both Mythic turrets the model rated "should hold" (load 0.64 and 0.70), and both waves carried many ranged and leaping monsters:
- **Grasslands 83, Nebula Needler (Laser):** 5,572 ranged shots, 142 leaps and 65 front shields in its row.
- **Desert 33, Gravity Well Launcher (Rocket):** 526 ranged shots, 35 burrows and 40 heals in its row.

No number was changed. The model is re-calibrated from these rows (`calibration.json` "Powers"), and that will show which power costs more than its first guess.

**Grasslands climb, one turret at night** (TESTING "Grasslands climb and the one-turret clear" steps 2 and 3, the new casts):

| Wave | Turret | Result |
| --- | --- | --- |
| 99 | Starbinder Arbalest (the weakest Divine) | 31.9 s, all 893 dead, 19 came near, night 1.00 (TESTING: 27–49 s) |
| 100 | Starbinder Arbalest | the Verdant Colossus died 7.8 s into its wave, and the wave was done in 33.3 s (TESTING: within about 26 s) |
| 99 | Nebula Needler (the weakest Mythic) | piled up: the 300-monster cap was hit and Kill all ended it at 121 s, 478 came near, the turret was destroyed at about 46 s |
| 99 | Hexbolt Arbalest (the weakest Legendary) | piled up: the cap was hit and Kill all ended it at 121 s, 193 came near, the turret was destroyed at about 10 s |

Comet Tail Prism (Celestial) wasn't run. The weakest Divine already clears both waves, so a Celestial does too (the user's rule: test the weakest first and stop once it passes). The "destroyed at" times are from the test script, which watched the turret. The play log only counts the loss.

<details><summary>The play log rows</summary>

```
PLAYLOG,1,1,7.35,Grasslands,33,0,1,0,god+ClearBag+Give+God+SetWave+StartRun+Tool,5.5,0,Iron,326,325,4272,16.4,9.2,189,4.82,6.51,0.997,1.00,,2.3,4,0.000,0.564,0,1,"L",91530,HexboltArbalest,0,"",1,0.001,0,0,189,18882,14,6000,,,1,0,"Charge 1;ChargeHit 1;Elite 1;Explode 1;Explosive 1;Heal 1;Swarm 16",1.00,1.00,1.00,1.00,0.00
PLAYLOG,1,1,7.65,Grasslands,33,0,1,0,god+ClearBag+Give+God+SetWave+StartRun+Tool,5.5,0,Iron,326,305,4360,151.1,12.1,303,48.15,142.92,0.272,3.66,,0.0,215,0.000,1.000,0,1,"E",2786,GlacierCannon,0,"",692,0.689,0,0,676,19558,117,3200,,,8,0,"Armored 1;Charge 56;ChargeHit 53;Elite 8;Explode 21;Explosive 2;Heal 178;Pop 5;Ranged 3157;Swarm 15",1.00,1.00,1.00,1.00,0.54
PLAYLOG,1,1,12.90,Grasslands,58,0,1,0,god+ClearBag+Give+God+SetWave+StartRun+Tool,5.5,0,Iron,556,556,4.794e+04,21.1,15.8,138,3.31,4.34,1.000,1.00,,3.6,1,0.000,1.000,0,1,"D",73440000,StarbinderArbalest,0,"",0,0.000,0,0,377,24653,16,90,,,8,142,"Elite 8;Explosive 4;Minion 142;Split 71;Swarm 47",1.00,1.00,1.00,1.00,0.00
PLAYLOG,1,1,10.34,Grasslands,58,0,1,0,god+ClearBag+Give+God+SetWave+StartRun+Tool,5.5,0,Iron,556,318,4.787e+04,151.3,35.1,305,11.50,19.89,0.000,6.16,,0.0,370,0.000,0.539,0,1,"E",14520,LongshotRailgun,0,"",376,1.000,1,0,4718,24276,137,5000,,,9,82,"Armored 1;Charge 70;ChargeHit 53;Elite 9;Explode 27;Heal 206;Leap 75;Minion 82;Pop 1;Regenerating 6;Split 41;Swarm 52",1.00,1.00,1.00,1.00,0.14
PLAYLOG,1,1,13.28,Grasslands,83,0,1,0,god+ClearBag+Give+God+SetWave+StartRun+Tool,5.5,0,Iron,537,537,5.195e+05,149.7,59.6,306,54.31,119.77,0.801,1.26,,0.0,611,0.000,0.539,0,1,"M",6420000,NebulaNeedler,0,"",2992,0.306,0,0,54735,79388,118,7000,,,14,198,"Elite 14;Explosive 3;Leap 142;Minion 198;Ranged 5572;Shielded 65;Split 99;Swarm 24",1.00,1.00,1.00,1.00,0.28
PLAYLOG,3,1,5.04,Grasslands,83,0,1,0,god+ClearBag+Give+ToLobby+Tool,5.5,0,Iron,448,154,5.004e+05,150.9,26.7,303,12.46,17.75,0.019,3.73,,0.0,319,0.485,1.000,0,1,"L",229200,MeteorHammer,0,"",134,1.000,1,0,13155,1493504,101,7500,,,7,32,"Elite 7;Leap 110;Minion 32;Ranged 5485;Split 16;Swarm 24",1.00,1.00,1.00,1.00,0.25
PLAYLOG,1,1,15.91,Grasslands,99,0,1,0,god+ClearBag+Give+God+SetWave+StartRun+Tool,5.5,0,Iron,893,893,2.833e+06,31.9,25.6,161,3.72,5.17,0.988,1.02,,0.3,19,0.000,0.673,0,1,"D",61200000,StarbinderArbalest,0,"",0,0.000,0,0,3524,82912,29,40000,,,28,358,"Elite 28;Explosive 6;Leap 1;Minion 358;Split 179;Swarm 44",1.00,1.00,1.00,1.00,1.00
PLAYLOG,1,1,16.48,Grasslands,100,0,1,0,god+ClearBag+Give+God+SetWave+StartRun+Tool,11,0,Iron,896,896,2.909e+06,33.3,25.6,168,3.85,5.32,0.991,1.01,,0.6,10,0.000,0.976,0,1,"D",76500000,StarbinderArbalest,0,"",0,0.000,0,0,41204,124116,34,7000,Cleared,,30,326,"Elite 30;Enrage 1;Explosive 6;Minion 326;Ranged 1;Split 163;Swarm 56",1.00,1.00,1.00,1.00,0.37
PLAYLOG,3,1,0.91,Grasslands,99,0,1,0,god+ClearBag+Give+ToLobby+Tool,5.5,0,Iron,432,436,2.925e+06,120.8,45.6,305,79.85,118.52,0.823,1.23,,0.0,478,0.000,0.305,0,1,"M",6420000,NebulaNeedler,0,"",929,1.000,1,0,22601,1459985,118,100000,,,15,26,"Elite 15;Leap 172;Minion 26;Ranged 3926;Shielded 6;Split 13;Swarm 25",1.00,1.00,1.00,1.00,0.76
PLAYLOG,3,1,2.98,Grasslands,99,0,1,0,god+ClearBag+Give+ToLobby+Tool,5.5,0,Iron,296,296,2.686e+06,121.2,8.3,300,116.91,120.22,0.520,3.65,,0.0,193,0.000,1.000,0,1,"L",101700,HexboltArbalest,0,"",9,1.000,1,0,20364,1480349,81,7500,,,15,0,"Elite 15;Leap 65;Ranged 3185;Regenerating 3;Swarm 23",1.00,1.00,1.00,1.00,0.76
PLAYLOG,4,1,0.53,Desert,33,0,1,0,god+ClearBag+Give+StartRun+ToLobby,5.775,0,Iron,376,376,1.675e+06,41.6,13.7,306,13.75,23.50,0.314,2.21,,0.6,225,0.000,0.976,0,1,"M",3640000,GravityWellLauncher,0,"",257,0.279,0,0,15488,1508992,48,3000,,,6,0,"Burrow 35;Elite 6;Heal 40;Ranged 526;Swarm 35",1.00,1.00,1.00,1.00,0.00
PLAYLOG,4,1,1.26,Desert,33,0,1,0,god+ClearBag+Give+StartRun+ToLobby,5.775,0,Iron,374,374,1.463e+06,144.5,20.9,306,57.47,127.29,0.326,2.20,,0.0,290,0.000,1.000,0,1,"M",6420000,NebulaNeedler,0,"",4432,2.302,0,0,25742,1534734,112,100000,,,6,0,"Burrow 44;Elite 6;Explosive 1;Heal 136;Ranged 2940;Shielded 83;Swarm 38",1.00,1.00,1.00,1.00,0.00
PLAYLOG,4,1,7.47,Desert,58,0,1,0,god+ClearBag+Give+StartRun+ToLobby+Tool,5.775,0,Iron,626,626,5.657e+06,25.8,16.3,194,4.67,9.16,0.896,1.11,,1.0,28,0.854,1.000,0,1,"D",61200000,StarbinderArbalest,0,"",5,0.001,0,0,17313,1565223,27,800,,,10,0,"Burrow 63;Charge 2;ChargeHit 1;Elite 10;Explosive 2;Heal 9;Regenerating 2;Swarm 60;Ward 20",1.00,1.00,1.00,1.00,0.00
PLAYLOG,4,1,3.95,Desert,58,0,1,0,god+ClearBag+Give+StartRun+ToLobby+Tool,5.775,0,Iron,353,54,6.14e+06,150.9,27.6,308,12.65,19.33,0.019,4.50,,0.0,234,0.000,0.539,0,1,"M",5355000,StormSpire,0,"",704,1.000,1,0,8743,1543477,101,3200,,,3,0,"Armored 1;Burrow 39;Charge 133;ChargeHit 94;Elite 3;Heal 130;Leap 31;Ranged 4336;Swarm 26;Ward 48",1.00,1.00,1.00,1.00,0.00
PLAYLOG,4,1,6.49,Desert,83,0,1,0,god+ClearBag+Give+StartRun+ToLobby+Tool,5.775,0,Iron,876,876,1.637e+07,41.3,26.3,303,9.33,10.77,0.999,1.00,,13.6,0,0.000,0.539,0,1,"Ce",2040000000,CometTailPrism,0,"",0,0.000,0,0,4433,1547910,40,2500,,,25,276,"Burrow 111;Charge 8;Elite 25;Explosive 7;Leap 69;Minion 276;Split 138;Ward 48",1.00,1.00,1.00,1.00,0.00
PLAYLOG,4,1,7.93,Desert,83,0,1,0,god+ClearBag+Give+StartRun+ToLobby+Tool,11.55,0,Iron,556,258,1.665e+07,150.6,52.2,304,20.57,33.23,0.008,5.48,,0.0,383,0.000,0.539,0,1,"M",10605000,FrozenTimeClock,0,"",577,1.000,1,0,5403,1570626,131,30000,,,14,64,"Burrow 89;Charge 149;ChargeHit 131;Elite 14;Heal 238;Leap 82;Minion 64;Regenerating 1;Split 32;Ward 204",1.00,1.00,1.00,1.00,0.00
```
</details>
