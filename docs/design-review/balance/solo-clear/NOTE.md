# One turret alone on Grasslands at night (PC, 2026-12-18)

The asks:
- "yes i agree, with that rule but i still think the divine to infinite turrets shuold be able to solo clear"
- then, while this ran: "please start from the lowest and go up, if the lowest can clear it, the higher ones def can
  too", and "keep going lower until u hit one that actually struggles".

**Data:** Studio synced to the re-tune of 89de4dd (Grasslands climbs 11.8% a wave from wave 26). Manifest commit
663a08d; `verify_export` 300/0.

**The test** (TESTING "Grasslands climb and the one-turret clear", steps 2 and 3):
- **Setup:** admin PLAY Grasslands at wave 98, god mode on, one turret at the plaza centre, the player 9 studs south of
  it. TOOLS "Toggle night" before each wave.
- **Waves:** wave 99, then wave 100 with the Verdant Colossus (114M, 142.8M at night).
- **The turret:** given with no mutation and the trait Lucky. Every item has a trait; Lucky changes only Coins, not
  damage, fire rate or range.
- **Script:** `_G.SCRUN` in the Client DM. It samples the monsters alive and the closest one every 5 s, and ends a
  wave with admin "Kill all" past its time cap.

## Results

| Turret | Tier | Damage a shot / DPS | Wave 99 | Last boss dead | Wave 100 | Monsters at the player |
|---|---|--:|--:|--:|--:|---|
| Starbinder Arbalest | Divine, the weakest | 15.3M / 61.2M | 29.7 s | 9.3 s in | 30.3 s | a few, for a few seconds a wave |
| Comet Tail Prism | Celestial, the weakest | 204M / 1.63B | 36.2 s | 18.4 s in | 36.2 s | none closer than 31 studs |
| Event Horizon Emitter | Cosmic, the weakest | 15.1B / 121B | 36.3 s | 17.8 s in | 36.7 s | none closer than 35 studs |
| Omega Paradox Engine | Infinite, the weakest | 148B / 1.18T | 36.3 s | 17.6 s in | 35.2 s | none closer than 37 studs |
| **Frozen Time Clock** | **Mythic, the strongest** | 3.03M / 10.6M | **56.4 s** | 23.0 s in | **60.3 s** | **the horde stood on you 40 s of wave 99, 46 s of wave 100** |
| Nebula Needler | Mythic, the model's weakest | 1.07M / 6.4M | not cleared | | | 300 on you from 10 s; the horde destroyed it about 100 s in (168 left) |
| Hexbolt Arbalest | Legendary, the weakest | | not cleared | | | 300 on you from 10 s; destroyed |

- **Omega Paradox Engine** ran with a random trait, before "start from the lowest" came in. Comet Tail Prism and Event
  Horizon Emitter were also run once with a random trait, with the same times. So were Starbinder with Swift (29.8 s,
  boss 9.2 s) and with Keen (29.4 s, boss 6.6 s).
- **Nebula Needler and Hexbolt Arbalest** ran with random traits; they fail either way.

## With god mode off: does the player live?

| Turret | Wave 99 | Wave 100 |
|---|---|---|
| Starbinder Arbalest, the weakest Divine | hurt from 12.6 s; lowest health 86%; alive | lowest health 75%; alive. **Grasslands cleared** |
| Frozen Time Clock, the strongest Mythic | hurt from 14.1 s; **dead 23.4 s in: game over** | |

**Where the line falls:** exactly between Divine and Mythic.
- **Divine and up:** the weakest Divine clears wave 99 and the last boss alone at night, and the player lives through
  both.
- **Mythic:** the strongest Mythic still kills the whole wave with god mode on, but the horde reaches the player and
  kills them, so a real run ends at wave 99.

**Why:** at night a wave-99 Grizzly Brute has 6.85M health, a Shield Beetle 3.42M, a Spitter Slime 2.28M and a
Goblin Raider 1.52M (`WaveMath` in the Play server).
- **Starbinder** (Ballista) hits for 15.3M, so one shot kills any of them (the cloud's "2.2x to spare"). Its shot
  pierces every monster on a 162-stud line, so one shot kills a whole file of them.
- **Frozen Time Clock** (Frost) hits the monster it aims at for 8.66M (3.03M x its `PrimaryMult` 2.86), which also
  kills anything. But its blast (8.5 studs) hits the rest for 3.03M, which leaves beetles and brutes standing. Its
  reach is 51 studs, so the horde is already close when it starts firing. At 3.5 shots a second it can't keep up
  with 900 monsters, and they reach the player.

**Why Divine and up take 30 to 36 s:**
- **The floor:** about 28 s to spawn the wave's 900 monsters at the rush pace and walk them in.
- **The Divine Ballista** kills them on the way in and ends at about 30 s; a few walk round its line.
- **The Beam turrets** (Comet Tail, Event Horizon, Omega) hold the horde at the edge of their range (35–40 studs)
  until the last groups are in, then melt it, at about 36 s.

## Monster health in game (TESTING step 1 and 5): as the cloud's numbers

Daytime; `MaxHealth` of spawned monsters, and `WaveMath` in the Play server.

| | In game | Expected |
|---|--:|--:|
| Grasslands Goblin Raider, wave 25 | 325 | 325 (as before) |
| wave 50 | 5,240 | 5.24K (was 682) |
| wave 99 | 1,217,324 | 1.22M (was 2.9K) |
| Elder Treant, wave 50 | 491,297 | 491K |
| Verdant Colossus, wave 100 | 114,259,245 | 114M |
| Desert Dune Scuttler, wave 1 | 198,720 | 199K (was 9.12K) |

## Screenshots

From a camera 55 studs up, south of the plaza.
- `1-starbinder-arbalest-divine-wave99-night.jpg`: the Divine alone; the plaza stays clear, the horde dies on its
  way in.
- `2-comet-tail-prism-celestial-wave99-night.jpg`: the Celestial Beam holds the horde at the edge of its range.
- `3-nebula-needler-mythic-wave99-swamped.jpg`: the weakest Mythic under 300 monsters.
- `4-frozen-time-clock-mythic-wave99-overrun.jpg`: the strongest Mythic, 15 s into wave 99, the horde on the
  player.
