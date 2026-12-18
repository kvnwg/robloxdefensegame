# Monster variety: one-turret checks for Studio (balance)

Written by `tools/balance/variety_checks.py` from the data in `src/` (re-run it after the data changes). The balance model now counts the monster powers (split copies, heals, wards, front shields, burrowing, elites, boss minions; `tools/balance/monsters.py`), partly from first guesses. These checks test those guesses in the game.

**How:** admin PLAY the world at the wave (by day: in Grasslands TOOLS "Toggle night" until it is day), god mode on, ITEMS: the turret (no mutation, trait None) at the plaza centre, nothing else placed; stand 9 studs south of it; START the wave. Write down the wave's time, whether monsters piled up on you, and the play log row of that wave (`PLAYLOG,`). *Load* is how much of the turret's damage the wave needs as the model judges it: under 1 it should clear the wave with few monsters reaching you; above 1 monsters should pile up on you (with god mode on the wave may still end, slowly). The waves are plain ones of acts 2, 3 and 4 (no boss, no twist; a wave the admin start lands on may still roll elites). Each row lists the wave's share of monsters with each power, so a surprise can be traced to a power.

| World | Wave | Turret | Load | Model says | Powers add | Front shields | Other powers (share of monsters) |
| --- | --: | --- | --: | --- | --: | --: | --- |
| Grasslands | 33 | Hexbolt Arbalest (`HexboltArbalest`, Legendary, Ballista) | 0.72 | should hold | +10% | 15% | Charge 17%, Ranged 11%, Explode 8% |
| Grasslands | 33 | Gale Fan Cannon (`GaleFanCannon`, Rare, Rocket) | 2.16 | should fail | +10% | 15% | Charge 17%, Ranged 11%, Explode 8% |
| Grasslands | 58 | Starbinder Arbalest (`StarbinderArbalest`, Divine, Ballista) | 0.60 | should hold | +23% | 14% | Charge 15%, Leap 15%, Explode 8% |
| Grasslands | 58 | Longshot Railgun (`LongshotRailgun`, Epic, Sniper) | 1.54 | should fail | +23% | 14% | Charge 15%, Leap 15%, Explode 8% |
| Grasslands | 83 | Starbinder Arbalest (`StarbinderArbalest`, Divine, Ballista) | 0.59 | should hold | +21% | 16% | Leap 23%, Ranged 15% |
| Grasslands | 83 | Meteor Hammer (`MeteorHammer`, Legendary, Cannon) | 1.38 | should fail | +21% | 16% | Leap 23%, Ranged 15% |
| Desert | 33 | Gravity Well Launcher (`GravityWellLauncher`, Mythic, Rocket) | 0.66 | should hold | +13% | 14% | Ranged 11% |
| Desert | 33 | Nebula Needler (`NebulaNeedler`, Mythic, Laser) | 2.65 | should fail | +13% | 14% | Ranged 11% |
| Desert | 58 | Starbinder Arbalest (`StarbinderArbalest`, Divine, Ballista) | 0.72 | should hold | +28% | 14% | Charge 14%, Ranged 11%, Leap 11% |
| Desert | 58 | Storm Spire (`StormSpire`, Mythic, Tesla) | 1.86 | should fail | +28% | 14% | Charge 14%, Ranged 11%, Leap 11% |
| Desert | 83 | Comet Tail Prism (`CometTailPrism`, Celestial, Beam) | 0.43 | should hold | +51% | 15% | Charge 19%, Leap 15% |
| Desert | 83 | Frozen Time Clock (`FrozenTimeClock`, Mythic, Frost) | 2.92 | should fail | +51% | 15% | Charge 19%, Leap 15% |

*Powers add* is how much more damage the wave takes to kill than its plain health (copies of splitters, heals, wards, burrowing, elites); *front shields* the share of its health behind a front shield (single shots from the front do 60% less). The other powers (charge, leap, explode, ranged) don't change the damage it takes, but bombers and ranged monsters can break the turret: if the turret is destroyed, write that down too (the model doesn't count turret losses yet).
