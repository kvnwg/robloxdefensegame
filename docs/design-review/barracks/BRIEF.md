# Barracks: brief for the PC session (2026-12-16)

The ask from `docs/FIXES.md` (in progress):

> **2026-12-16** "Add the Barracks" (to the creative structures): a Barracks structure that trains little soldiers who
> march out and fight monsters near it; when one dies a new one is trained after a while; rarer barracks train more
> and stronger soldiers with better gear; monsters stop to fight them, so they hold a line. Few enough to keep the game
> smooth. **Check:** in Studio a barracks in a horde sends its soldiers out, they fight and die and are replaced
> (server log of their kills and damage), desktop and phone screenshots, and frame-time numbers with every barracks
> full.

Background the design follows: the user wants structures that *do* something visible ("more creative ideas than just
blocks of buildings"), asked whether turrets should become "like fantasy soldiers" (so the soldiers must look good),
and had the lanterns removed because their effect was invisible (so everything a barracks does is on screen).

**Status:** written in `src/` from a cloud session that can't reach Studio. **Nothing here has been seen in Studio
yet.**

What was checked without Studio:
- Every touched script passes the Luau syntax check (Lune).
- `lune run tools/balance/dump_data.luau` still runs: **181 items** (88 turrets + 93 structures, 14 of them barracks).
- The buildings, the soldiers and their poses were built from the real `src/` code in a Lune harness
  (`tools/barracks/harness.luau`) and drawn offline (`tools/barracks/render.py`); 3 review rounds each, with
  critiques, in `NOTE.md` and the pictures in this folder. **They are not Studio screenshots.**
- `tools/barracks/sim.luau` runs the real `BarracksService` against stand-in monsters with the game's own numbers
  (`WaveMath`): holding a lane, dying and retraining, a horde, the balance model's rebirth walls, 40 soldiers against
  300 monsters (step cost), a barracks moved and sold. Results below.

## What it does

### The items
14 barracks, structure Kind "Barracks", all numbers in `Data.Barracks` (one tier row per rarity, the items at the end).
Rarer ones are bigger and train more and stronger soldiers with better gear.

| Barracks | Tier | Odds | World | Squad | Retrain | Size (studs) | Health | Soldier HP | Squad DPS | Engage |
|---|---|---|---|---|---|---|---|---|---|---|
| Militia Camp | Common | 1 in 6 | | 2 militia | 12 s | 13 x 10 | 493 | 246 | 44 | 18 |
| Pikeman Lodge | Uncommon | 1 in 60 | | 2 militia | 11 s | 14 x 10 | 1.39K | 695 | 125 | 19 |
| Footman Hall | Rare | 1 in 2.2K | | 3 footmen | 10 s | 15 x 11 | 7.02K | 2.34K | 632 | 20 |
| Shieldbearer Garrison | Epic | 1 in 100K | | 3 footmen | 9 s | 16 x 12 | 39.1K | 13K | 3.52K | 21 |
| Sandguard Outpost | Epic | 1 in 300K | Desert | 3 footmen | 9 s | 16 x 12 | 64.1K | 21.4K | 5.77K | 21 |
| Bogwarden Lodge | Legendary | 1 in 10M | Swamp | 3 knights | 8 s | 18 x 13 | 311K | 104K | 140K | 22 |
| Knights' Hold | Legendary | 1 in 100M | | 3 knights | 8 s | 18 x 13 | 876K | 292K | 394K | 22 |
| Lionheart Barracks | Mythic | 1 in 20B | | 4 knights | 7.5 s | 20 x 15 | 9.5M | 2.38M | 4.28M | 23 |
| Frostwatch Barracks | Mythic | 1 in 120B | Snow | 4 knights | 7.5 s | 20 x 15 | 21.3M | 5.33M | 9.58M | 23 |
| Emberguard Garrison | Divine | 1 in 10T | Volcano | 4 paladins | 7 s | 22 x 16 | 156M | 39M | 70.1M | 24 |
| Gilded Paladin Hall | Divine | 1 in 60T | | 4 paladins | 7 s | 22 x 16 | 349M | 87.2M | 157M | 24 |
| Starwarden Garrison | Celestial | 1 in 80Qa | | 4 paladins | 6.5 s | 24 x 18 | 8.89B | 2.22B | 4B | 25 |
| Voidguard Legion Hall | Cosmic | 1 in 200Qi | | 5 champions | 6 s | 26 x 19 | 301B | 60.2B | 135B | 26 |
| Eternal Legion Citadel | Infinite | 1 in 120Sx | | 5 champions | 5 s | 28 x 21 | 5.35T | 1.07T | 2.41T | 28 |

(Base values, no mutation or trait. Odds sit in gaps of the item ladder, off the spiked rings' odds. Soldiers walk 13
to 18 studs a second.)

Gear by tier (`Services.SoldierModels`, 16 to 20 parts each):
- **Militia** (Common, Uncommon): linen tunic in the tier colour, steel kettle helm, spear (thrusts).
- **Footman** (Rare, Epic): mail, tabard in the tier colour, nasal helm, sword and square shield (chops).
- **Knight** (Legendary, Mythic): steel plate, tabard, great helm with a plume, longsword and heater shield (chops).
- **Paladin** (Divine, Celestial): white and gold plate, cape in the tier colour, winged helm, warhammer (smashes).
- **Champion** (Cosmic, Infinite): dark crystal plate with glowing seams, horned helm, glowing visor, greatsword
  (sweeps).
- The rarer of each pair is 6% bigger. Mutations tint the soldiers like they tint structures.

The building (`Util.BarracksModels`, 107 to 167 parts): a gabled hall in the tier colour with a gateway and portcullis,
a big crossed-swords emblem on the gable, banners beside the gate, round shields along the side walls, a weapon rack
and a training dummy in the yard; pennants from Epic, a bell tower from Legendary, torches from Rare, a glowing
crystal spire from Divine, a crown of crystals from Cosmic. World exclusives use their world's structure look.

### The squad (`Services.BarracksService`)
- A placed barracks sends out its whole squad, one soldier every `MusterSeconds` (1.2 s). After that it trains one
  soldier at a time: a fallen soldier comes back after the tier's Retrain time.
- Soldiers march out of the gate and line up at the **rally line**, `Rally.Out` (6) studs in front of the barracks,
  `RankGap` (3.3) studs apart.
- They fight **ground monsters** within the engage radius (18 to 28 studs from the rally line, the item's
  `Stats.Range`; Keen and Hawkeye widen it). Each soldier picks the nearest monster, spread out so they don't all pile
  on one (`Fight.Spread`). They chase up to `LeashExtra` (8) studs past the radius, then walk back. Flyers are ignored.
- Melee: a swing every 0.8 s (`AttackRate` 1.25, Swift and Tempest speed it up). Hits pay Coins and count kills like a
  turret's (source: the owner, Kind "Soldier", the barracks), so D22's white flash and 0.2 s stop apply.
- A soldier not hit for 3 s heals 5% of its health a second (`IdleRegen`; Mending, Ironclad and Immortal raise it).
- Soldiers keep out of placed things like monsters do (they're pushed out of every footprint), apart from each other and
  out of the monsters. No pathfinding: they steer straight.
- **They can't be hurt by world hazards** (heat, frost, eruptions, meteors, tides) **or by turrets.**
- Moving a barracks: its squad walks after it. Selling it, picking it up or losing it removes its soldiers.
  Checkpoints save the barracks, not its soldiers: on CONTINUE it musters a new squad.

### What monsters do
Monsters stop to fight soldiers near them, so a squad holds a line. A monster picks its target in this order
(`EnemyService` Barracks block, every 0.25 s):
1. a structure it touches (it is in its way),
2. a soldier within `Fight.MonsterAggro` (8 studs plus its own size). At most `MaxEngaged` (3) monsters fight one
   soldier; bosses always may,
3. a structure that lures it (a decoy's `AttractRadius`),
4. a player in reach,
5. otherwise it hunts the nearest player.

A monster that walks farther than `DropRadius` (16) from its soldier gives up on it. Monsters hit soldiers for their
`StructureDamage` (D20), the same hit a structure takes, so soldiers face each world's monsters the way walls do.

### How strong
- **Squad DPS** = `DpsFrac` (0.6) x the DPS of a single-target turret of the same odds (the D8 formula with the
  global `FireRateMult` x `DamageMult`), split over the soldiers.
- **Each soldier's health** = the building's health (after mutation and trait) x `SquadHealthFrac` (1) / squad size.
  The whole squad together has as much health as its building.
- **Mutations and traits count** (barracks have their own trait list, `item.TraitGroup` "Barracks": every trait but
  Explosive). Turret buffs (upgrade tree, Rebirth Stats, augments, manning) do not.

Simulation (`lune run tools/barracks/sim.luau all quiet`; stand-in monsters with the game's own wave numbers, one
lane, 60 s, no turrets; results move by a kill or a soldier between runs):

| Barracks | Monsters | Result |
|---|---|---|
| Militia Camp | Grasslands wave 5, one every 1.5 s | 7 killed; 5 soldiers lost, 4 trained again |
| Footman Hall | Grasslands wave 25, one every 0.8 s | 75 of 75 killed, none lost |
| Footman Hall | **Grasslands wave 45 horde, one every 0.2 s** | 27 killed, 51 walked past; **3 lost, 3 trained again** |
| Knights' Hold | Grasslands wave 99, one every 0.6 s | 98 of 98 killed, none lost |
| Knights' Hold | Desert wave 39 (the 0-rebirth wall) | 50 of 60 killed, none lost |
| Lionheart Barracks | Desert wave 87 (the 1-rebirth wall) | no kills, 8 lost: outclassed |
| Gilded Paladin Hall | Snow wave 89 (the 2-rebirth wall) | 6 killed, 4 lost |
| Starwarden Garrison | Ocean wave 89 (the 3-rebirth wall) | no kills, 9 lost: outclassed |

So a barracks is a strong early and mid holder and a speed bump at a rebirth wall, like every other item of its odds.
The Footman Hall at Grasslands wave 45 is the test case for "they fight, die and are replaced".

### On screen (`Controllers.SoldierController`, every client)
- A soldier steps out of the gate with a metal clang (`SoldierReady`).
- Walking: legs, arms and a little bob, matched to its speed. Standing: guard pose with a slow idle.
- A swing (from the server's `HitAt`): wind-up, blow (thrust, chop, smash or sweep by look), a spark at the blade and
  a light thud (`SoldierHit`). Monsters flash white and stop (D22).
- Hit: a short flinch, and a health bar over the soldier (blue, red under 40%) while it is hurt.
- Death: it tips over backwards, a dust puff in its body colour and a poof (`SoldierFall`), then fades.
- Poses are data (`Util.SoldierPoses`) written to `Motor6D.Transform` (never C0), at 30 Hz, only within 140 studs.
  The sounds reuse ids the game already plays (`Data.Audio`).

### Menus
- **Tag over a placed barracks** (`TurretTagController`): tier, squad DPS, a **SQUAD 2/3** pill whose bar fills while
  the next soldier trains (**LIMIT 2/3** in gold when a soldier cap holds training back), and the health bar.
- **Bag card:** SQUAD DPS (with mutation and trait). **Placed card:** squad DPS, soldiers, retrain time, kills.
  **Index tooltip:** health, "Trains 3 footmen", squad damage a second, retrain time. **ODDS:** the trait list for
  barracks.

### Placing
- Counts toward the structure cap. Ground only.
- Snaps flush to walls, barricades, rooms, platforms and other barracks (D9, `Connect.Kinds`), keeping the gate facing
  the way the player turned it, never into what it joins.
- **Never stacked, and nothing can be stacked on it** (it carries no turrets and gives no shelter).
- It is solid to walking monsters (D7): they can't walk in, and a monster touching it fights the building first.
  Flyers pass over it, as over a wall.

### Smooth
- Caps: `MaxPerPlayer` 15 soldiers, `MaxPerServer` 40, shared fairly between the players who own barracks (never under
  `MinPerPlayer` 6 each). Three Infinite citadels (5 each) fill one player's 15.
- Each soldier is 16 to 20 parts welded to one anchored Root; the server moves all Roots with one `BulkMoveTo` a
  frame. Soldier models stream as Atomic.
- Workspace attributes: `SoldierStepMs` (server step, average ms a frame over the last second) and `SoldiersAlive`.
- Sim stress (40 soldiers fighting, 300 monsters, about 100 of them on soldiers): **0.5 to 0.8 ms a frame on average,
  worst 2 to 4 ms**, in Lune's VM; the monsters' target checks on soldiers cost about 0.2 ms of that. The real number
  must come from Studio (see Checks).

### Logs and DEBUG
Server Output (`Data.Barracks.Log`, true; "Verbose" adds a line per kill):
- `[Barracks] <you>'s Footman Hall lost a Footman to a Grizzly Brute (2/3 left; squad so far: 14 kills, 9.8K damage, 1 lost)`
- `[Barracks] <you>'s Footman Hall trained a new Footman (3/3)`
- every 10 s while it fights: `[Barracks] <you>'s Footman Hall: 6 kills, 4.1K damage in the last 10 s (total 20 kills, 14K damage; 4 trained, 1 lost)`
- when it goes: `[Barracks] <you>'s Footman Hall is gone: 31 kills, 22K damage, 5 soldiers trained, 2 lost`

DEBUG (Studio): **Barracks kit** (every barracks into each bag, commonest first), **Soldier report** (every squad:
alive, states, DPS, soldier HP, kills, damage, trained, lost, and the step cost), **Soldier stress** (every squad keeps
3 x its soldiers and one player may fill the server cap of 40; press again to stop, then **Clear soldiers**), **Clear
soldiers** (removes every soldier; the squads muster again).

## Why it is built this way
- **Its own service.** `StructureEffectService` (spiked rings) ticks static effects every 0.25 s. Soldiers move every
  frame and have their own lives (training, marching, fighting, dying), so they get `BarracksService`. Their hits go
  through `EnemyService:Damage` with the same source fields `StructureEffectService.Hurt` uses (`Player`, `CoinBonus`,
  `Kind`, `From`, `Obj`), so Coins, kills, Lucky / Prosperous and the D22 stop all work.
- **Monsters choose soldiers through a target provider**, the same mechanism structures and players use. It goes first
  in the list, but gives way by itself when the monster touches a structure, so a structure in the way still wins.
  Contact first, then soldiers: if soldiers outranked a structure a monster was hitting, soldiers standing by a wall
  would pull monsters off it, and a monster held outside a room (D7) would never hit the room. Soldiers before lures
  and players: that is what "monsters stop to fight them, so they hold a line" means. `MaxEngaged` 3 per soldier keeps a
  small squad from swallowing a whole horde.
- **Squad DPS at 0.6 of a same-odds turret** (spiked rings: 0.35 per monster, but up to 6 to 15 at once). Soldiers
  also hold monsters still and soak hits, so they are worth more than their DPS; a full turret's worth would make
  turrets pointless.
- **Squad health = building health:** the squad stands in front of its barracks and takes the hits the barracks would
  take.
- **A wrist joint** lets a swing turn the weapon in the fist; without it the blade only moved with the arm and the
  chop read as a poke.

## What changed, file by file
New:
- `src/ReplicatedStorage/Shared/Data/Barracks.lua`: every number (tiers, strength, fight, rally, caps, log, client
  tuning) and the 14 items.
- `src/ReplicatedStorage/Shared/Util/BarracksMath.lua`: `Apply` (size, trait group, base stats; called by
  ItemCatalog) and `Squad` (one barracks' squad with mutation and trait; server, tags, menus).
- `src/ReplicatedStorage/Shared/Util/BarracksModels.lua`: the building (ItemModels hands it its helpers).
- `src/ReplicatedStorage/Shared/Util/SoldierPoses.lua`: poses and swings as data.
- `src/ServerScriptService/Services/BarracksService.lua`: squads.
- `src/ServerScriptService/Services/SoldierModels.lua`: the soldier models (a module used by BarracksService, not a
  service: it does not go in Main's ORDER).
- `src/StarterPlayer/StarterPlayerScripts/Controllers/SoldierController.lua`: animation, sparks, dust, health bars,
  sounds.
- `tools/barracks/harness.luau`, `tools/barracks/render.py`, `tools/barracks/sim.luau`: review renders and the
  simulation (not game code).

Shared files (small, self-contained changes):
- `Data/GameConfig.lua`: `Placement.Connect.Kinds` gains `Barracks = true`.
- `Data/Traits.lua`: "Barracks" added to `AppliesTo` of 14 traits (all but Explosive). This touches every trait row,
  so expect a merge conflict if another branch edited `Traits.List`: keep both sides' `AppliesTo` entries.
- `Data/Audio.lua`: `Sfx.SoldierHit`, `SoldierFall`, `SoldierReady` (ids already used by EnemyHit, EnemyDeath and a
  clang).
- `Util/ItemCatalog.lua`: loads `Data.Barracks.Items`; `BarracksMath.Apply` for Kind "Barracks".
- `Util/ItemModels.lua`: `BARRACKS_KIT` (its helpers for BarracksModels) and the Kind "Barracks" branch in `Build`.
- `Util/PlacementRules.lua`: one block in `Snap` (no stacking for or onto a barracks; the gate's facing when it snaps).
- `Services/EnemyService.lua`: **one block** after `SetHuntProvider`: `AddTargetProviderFirst`, `Solids`,
  `FX_KIND.Soldier`.
- `Services/RollService.lua`, `Services/MetaService.lua`: one line each, traits roll from
  `item.TraitGroup or item.Category`.
- `Services/RunManager.lua`: DEBUG `BarracksKit`, `SoldierReport`, `ClearSoldiers`, `SoldierStress`.
- `Controllers/DebugController.lua`: the 4 DEBUG buttons.
- `Controllers/TurretTagController.lua`: the barracks tag (squad DPS, SQUAD pill).
- `Controllers/InventoryController.lua`, `SelectController.lua`, `IndexPanel.lua`, `ShopOdds.lua`: the menu lines
  above.

## Put into Studio
1. Copy the scripts above from `src/` into Studio. New ModuleScripts:
   - `ReplicatedStorage.Shared.Data.Barracks`
   - `ReplicatedStorage.Shared.Util.BarracksMath`, `BarracksModels`, `SoldierPoses`
   - `ServerScriptService.Services.BarracksService`, `SoldierModels`
   - `StarterPlayer.StarterPlayerScripts.Controllers.SoldierController` (ClientMain starts it; nothing else needed)

   Replace the Source of the changed ones. `python tools/verify_export.py` lists the new ones as EXTRA until they
   exist in Studio.
2. In `ServerScriptService.Main`, add `"BarracksService"` to `ORDER` **right after `"StructureEffectService"`** (it
   needs EnemyService and PlacementService started first; its target provider puts itself first in EnemyService's list
   wherever it starts).
3. Add 4 buttons to `StarterGui.DebugPanel.Buttons` (copy an existing one): `Btn_Barracks kit`, `Btn_Soldier report`,
   `Btn_Soldier stress`, `Btn_Clear soldiers`. Without them the actions still work from the client command bar:
   `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("BarracksKit")` (or `"SoldierReport"`, `"ClearSoldiers"`,
   `"SoldierStress", 3`).
4. Nothing to import: the models are built in code, the sounds use ids already in the game. `workspace.Soldiers` is
   made when the server starts.

## Checks (in Studio)
1. **Clean start:** Play. No errors from ItemCatalog, ItemModels, BarracksModels, BarracksService, SoldierModels or
   SoldierController.
2. **Placing:** PLAY SOLO, pause AUTO (the kit overfills the bag, and a roll would delete the weakest items), press
   **Barracks kit**. Place a Footman Hall:
   - its gate faces the way you turned it; the build preview snaps it flush to a wall, gate facing away from the wall;
   - pointing a structure at its roof does not stack it there, and the barracks can't be stacked on anything;
   - a fourth structure is refused (cap 3).
3. **Muster:** right after placing, 3 footmen step out one by one (a clang each), walk out and line up 6 studs in front
   in guard pose. The tag counts SQUAD 0/3 up to 3/3, its bar filling before each one.
4. **In a horde** (the FIXES check): place the Footman Hall facing a road about 60 studs out. Keep your turrets back at
   the plaza, out of reach of that road (so the soldiers get the fight), and stay by them. DEBUG `SetWave` 45
   (`DebugRequest:FireServer("SetWave", 45)`), START WAVE.
   - Monsters near the squad stop and fight it (at most 3 on a soldier); the rest walk past to you.
   - Swings land with a spark and a light thud; monsters flash white, stop briefly and show damage numbers.
   - A hurt soldier shows a health bar. One that dies tips over in a puff of dust with a poof; the tag drops to SQUAD
     2/3 and its bar fills over 10 s; a new footman steps out with a clang and walks back to the line.
   - The Output shows the log lines above: deaths, retrains, 10-second totals (kills and damage). Save them.
   - Press **Soldier report**: one line per squad.
   - Repeat with a Militia Camp (2 militia, they fall fast) and an Eternal Legion Citadel (5 champions, they mow the
     wave down).
5. **Screenshots** (desktop and phone, Device emulator), saved in this folder with a round-4 critique in `NOTE.md`:
   a squad holding a lane in a horde from the player's camera; a soldier dying; the tag and the SQUAD pill up close;
   the bag card, the placed card and the Index tooltip. Judge: do the soldiers read in a crowd of monsters (the dark
   Champions especially)? Is the tag readable on a phone? Does the building look right next to the other structures
   of each world? At least 2 revision rounds (Design quality bar).
6. **Frame time with every barracks full:**
   - Solo: 3 Eternal Legion Citadels = 15 soldiers (the per-player cap) in a full horde. Read `SoldierStepMs` and
     `SoldiersAlive` on Workspace (Properties > Attributes), `Stats` HeartbeatTimeMs and PhysicsStepTimeMs, and the
     script profiler (`BarracksService` step).
   - Press **Soldier stress**: 40 soldiers (the server cap) in the same horde; read the same numbers. Press it again,
     then **Clear soldiers**.
   - Compare with no barracks. Write the numbers into `NOTE.md`. (Expect well under 1 ms a frame for the step; the sim
     measured 0.5 to 0.8 ms for 40 in Lune.)
7. **Move, sell, destroy:** move the barracks (its squad walks after it), sell it (soldiers vanish, "is gone" line),
   DEBUG **Hit structure 30%** next to one (its tag's health bar drops; soldiers keep fighting).
8. **Fliers and bosses:** bats fly past the squad untouched; a boss fights a soldier even when 3 monsters already do.
9. **Checkpoint:** place a barracks before wave 25, let the checkpoint save, **Kill me**, CONTINUE: the barracks is
   back and musters a new squad.
10. **Co-op** (Test > Clients and Servers, 2 players): each player's barracks trains its own soldiers; kills count for
    their owner; both see the same soldiers move and swing.

## Known limits and choices to confirm
- **Balance model:** `tools/balance` doesn't model soldiers (a barracks counts as a structure with health). The 14 new
  items dilute turret rolls a little: at Grasslands, turrets drop from 67% to 63% of rolls at 1x Luck, 59% to 53% at
  10x, 60% to 55% at 10K, 69% to 64% at 1B (`tools/balance/roll_share.py --kinds`); barracks take 2 to 9%. Re-run the
  model (and regenerate `tools/balance/out/data.json`) after the merge and check the rebirth timing targets (D20).
- **Strength is a guess to tune:** `DpsFrac` 0.6 and `SquadHealthFrac` 1. With `Combat.StructureDamageMult` 0.048
  (D20's re-tune) frontier monsters hit soldiers hard; at a rebirth wall a squad is a speed bump (table above). If
  barracks should matter late, raise those two.
- **Turret buffs don't apply to soldiers** (upgrade tree damage, Rebirth Stats, augments, manning). Mutations and
  traits do.
- **Run Stats** counts soldier kills in your kills (and the Lucky Coins), but its "strongest turret" and turret damage
  only list turrets. A barracks row there would be a small follow-up.
- **Falling stacks:** a piece that falls (D9) could come to rest on a barracks (`isSurface` counts every placed
  structure), as with spiked rings. Players can't stack on one.
- **Ranged monsters** fight soldiers from their own attack reach like they fight structures; not checked in the sim.
- **Soldiers are small** (4 to 5 studs, like regular monsters; the halls are 11 to 19 studs tall). Check they read in a
  horde on a phone.
- **World exclusives** follow their world's structure look but have no world motif of their own (NOTE.md).

## Merging with the other structure builders (coordinator's question)
How a monster should rank its targets, and why:
1. **A structure it touches** (in its way). Contact first, else soldiers next to a wall or a room would pull monsters
   off it, and a monster held outside a room (D7) would leave it.
2. **A soldier next to it** (within `MonsterAggro`, at most `MaxEngaged` 3 per soldier, bosses always). This is the
   "hold the line" the user asked for.
3. **A lure: a War Bell or a decoy wall's `AttractRadius`.** After soldiers, so a lured monster walking past a squad
   gets stopped by it (good for both: the bell pulls the horde, the squad intercepts part of it). `MaxEngaged` means a
   small squad can't swallow a bell's whole pull.
4. **A player in reach.**
5. **Hunt the nearest player.**

How to slot the bell in: the soldiers' provider is inserted at index 1 by `AddTargetProviderFirst` and returns nil
when the monster touches a structure, so whatever comes next (PlacementService's provider: touched structure, then
`AttractRadius` lure) decides. The bell's lure should be checked **after** the soldiers' provider and **before**
CombatService's player provider: either inside PlacementService's provider next to `AttractRadius`, or as a provider
inserted right after the soldiers' one. If the bell's service also inserts itself at index 1 and starts after
`BarracksService`, it would go before the soldiers; insert at index 2 instead (or start it before `BarracksService`).
If the bell steers the hunt (a destination, not a provider), nothing needs to change: providers are still asked every
0.25 s, so a soldier on the way still stops the monster.

## For docs/TESTING.md
```
### Barracks (2026-12-16)
1. PLAY SOLO, pause AUTO, DEBUG Barracks kit (buttons `Btn_Barracks kit`, `Btn_Soldier report`, `Btn_Soldier stress`, `Btn_Clear soldiers`, or `DebugRequest:FireServer("BarracksKit")` from the client command bar). The bag holds all 14 barracks (STRUCTURES; bag card SQUAD DPS).
2. Place a Footman Hall facing a road about 60 studs out: 3 footmen step out one by one with a clang and line up 6 studs in front. The tag shows its DPS and SQUAD 0/3 → 3/3. A structure pointed at its roof doesn't stack; it snaps flush to a wall with its gate facing away.
3. Keep your turrets back at the plaza, out of reach of that road, and stay by them. DEBUG SetWave 45, START WAVE. Monsters near the squad stop to fight it (3 at most on one soldier); swings land with sparks and a thud; monsters flash and stop. A hurt soldier shows a health bar; a dead one tips over in dust; the SQUAD pill drops, fills over 10 s and a new footman walks back to the line.
4. Output: `[Barracks] <you>'s Footman Hall lost a Footman to ...`, `... trained a new Footman (3/3)`, and every 10 s `...: N kills, X damage in the last 10 s (total ...)`. Soldier report prints every squad.
5. Frame time: 3 Eternal Legion Citadels (15 soldiers, the solo cap) in a horde, read Workspace attributes SoldierStepMs and SoldiersAlive and Stats; then Soldier stress (40 soldiers, the server cap) and read them again; press it again and Clear soldiers.
6. Move the barracks: the squad follows. Sell it: its soldiers vanish and the Output prints "is gone" with its totals. Bats fly past the squad. Checkpoint CONTINUE: the barracks comes back and musters a new squad.
```
Also update these existing lines (item counts):
- Line 529: "167 items in the game since D26" becomes "181 items in the game since D28".
- Line 759: "Grasslands: 123 items" becomes 133, "the Index (167 items)" becomes 181.

## For docs/BUILT.md
New entry:
```
- **Barracks** (2026-12-16, review `docs/design-review/barracks/`): 14 barracks (structure Kind "Barracks", `Data.Barracks`, Militia Camp to Eternal Legion Citadel, 4 world exclusives) that train soldiers. `ItemCatalog` loads `Data.Barracks.Items` and `Util.BarracksMath.Apply` (size by tier, `TraitGroup` "Barracks", squad base stats); `ItemModels` builds them through `Util.BarracksModels`. `Services.BarracksService`: one squad per placed barracks (muster, train one at a time, march to the rally line, fight ground monsters within the engage radius, return; heals when idle; one `BulkMoveTo` a frame; caps `MaxPerPlayer` 15 / `MaxPerServer` 40 shared fairly; Workspace attributes `SoldierStepMs`, `SoldiersAlive`; Output log of deaths, retrains, 10-second totals). `Services.SoldierModels`: 5 looks, 16–20 parts, Motor6D joints incl. a wrist. `EnemyService` Barracks block: the soldiers' target provider goes first (gives way to a touched structure), `Solids`, `FX_KIND.Soldier`. `Controllers.SoldierController` poses them from `Util.SoldierPoses` (`Motor6D.Transform`, 30 Hz, within 140 studs), sparks, dust, health bars, `Audio.Sfx.SoldierHit/Fall/Ready`. Tag: squad DPS and a SQUAD pill (`TurretTagController`); bag card SQUAD DPS; placed card and Index lines; ODDS trait list. `PlacementRules.Snap`: no stacking for or onto a barracks, gate faces away from what it joins. DEBUG Barracks kit, Soldier report, Soldier stress, Clear soldiers. Tools: `tools/barracks/` (harness, renderer, sim). Items: 88 turrets + 93 structures = 181.
```

## For CLAUDE.md
New decision (D26 and D27 are taken; the main session assigns the number, D28 if it is free):
```
### D28. Barracks (user request 2026-12-16, review `docs/design-review/barracks/`)
- "Add the Barracks": 14 barracks (structure Kind "Barracks", `Data.Barracks`), Common Militia Camp to Infinite Eternal Legion Citadel, 4 world exclusives. Rarer ones are bigger (13 × 10 → 28 × 21 studs) and train more and stronger soldiers with better gear: Militia (2, spear), Footman (3, sword and shield), Knight (3–4, longsword and shield), Paladin (4, warhammer), Champion (5, greatsword).
- **Squad** (`BarracksService`): a new barracks sends its squad out `MusterSeconds` apart; after that it trains one soldier at a time (`Train` 12 s Common → 5 s Infinite). Soldiers line up `Rally.Out` (6) studs in front, fight ground monsters within the engage radius (`Stats.Range`, 18–28; Keen widens it), chase up to 8 studs past it and walk back. Flyers are ignored. Idle soldiers heal. World hazards and turrets never touch them. Checkpoints keep the barracks, not the soldiers.
- **Strength:** squad DPS = `DpsFrac` (0.6) × the DPS of a single-target turret of the same Chance (D8, `FireRateMult` × `DamageMult` included), split over the soldiers; each soldier has the building's health / squad size (`SquadHealthFrac` 1). Mutations and traits count (own trait list, `item.TraitGroup`); turret buffs don't. Kills pay and count like turret kills (source: the owner, Kind "Soldier", the barracks), so D22's stop applies.
- **Monsters fight them** (`EnemyService` Barracks block): a monster picks a structure it touches > a soldier within `Fight.MonsterAggro` (at most `MaxEngaged` 3 per soldier, bosses always) > a structure luring it > a player in reach > the nearest player. Monsters hit soldiers for their `StructureDamage` (D20).
- **Smooth:** at most `MaxPerPlayer` (15) soldiers a player and `MaxPerServer` (40), shared fairly (never under 6 each); a capped barracks shows LIMIT. 16–20 parts each on an anchored Root, one `BulkMoveTo` a frame; clients pose them with `Motor6D.Transform` (`SoldierController`, `Util.SoldierPoses`).
- **On screen:** soldiers step out with a clang, swing with a spark and a thud, flinch, show a health bar when hurt and fall over in a puff of dust. The tag shows squad DPS and a SQUAD a/n pill that fills while one trains.
- **Placing:** counts toward the structure cap; snaps like D9 with its gate facing away from what it joins; never stacked and nothing stacks on it; solid to walking monsters (D7; flyers pass over), no shelter, no turrets.
```
And reword:
- D9: "(Wall, Barricade, Room, Platform)" becomes "(Wall, Barricade, Room, Platform, Barracks; a barracks never stacks, D28)".
- D11, "No traps": after "167 since D26: 88 turrets + 79 structures" add "; 181 since D28: 88 turrets + 93 structures".
- D16, under the stage: "(structures: HEALTH; spiked rings: SPIKE DPS)" becomes "(structures: HEALTH; spiked rings: SPIKE DPS; barracks: SQUAD DPS)".

## Needs the user
Nothing new. (The barracks need no assets, passes or settings.)
