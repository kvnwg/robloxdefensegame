# War bells and launch pads: brief for the PC session (2026-12-16)

The ask from `docs/FIXES.md` (in progress):

> **2026-12-16** "by the way the spiked ring was just an idea, i just need u to come up with more creative ideas thatn
> just blocks of buildings u know?": structures that do something you can see, not only walls, rooms and fortresses.
> [...] a war bell that makes every monster nearby turn on it, and a launch pad that throws players onto rooftops.
> Rarer ones bigger and stronger; no silent % boosts (the lantern lesson).

The user picked the war bell and the launch pad from the pitch. The axe arch, the lightning fence and the flame brazier
are another builder's part.

**Status:** written in `src/` from a cloud session that can't reach Studio. **Nothing here has been seen in Studio
yet.** The branch already has the Barracks and turret manning merged in (D27, D28), and the bell is ranked with the
soldiers in mind.

## What was checked without Studio
- Every `.lua` file under `src/` passes the Luau syntax check (Lune, 289 files).
- Selene (Luau rules) finds nothing new in the touched files except style warnings the codebase already has
  everywhere (several statements on one line, a mixed table of colours).
- `lune run tools/balance/dump_data.luau` still runs: **191 items** (88 turrets + 103 structures, 5 of them bells and
  5 launch pads).
- `lune run tools/gadgets/harness.luau` builds every structure (103) with the real `ItemModels`: 0 failures, 0
  problems. For bells and pads it checks that the hitbox is the footprint, nothing sticks out sideways or below, the
  visual parts are anchored and not CanQuery, the bell hangs clear of the floor and the pillars, and the pad has its
  plate, arrows and coil.
- `lune run tools/gadgets/tests.luau`: **180 checks pass.** They run the real code (whole modules, or functions cut
  out of the services):
  - **Target ranking** with the real `findTarget` and target scan (EnemyService), the real structure provider
    (PlacementService) and the real soldier provider (BarracksService), in the game's order. A lured monster takes a
    structure it touches, then a soldier next to it, then the bell; the bell beats a decoy wall and a player in reach.
    When the lure runs out it lets go (unless the bell is in reach). A dead bell is dropped. Ghosts and flyers ignore
    bells. With two bells, a monster only follows the nearer one.
  - **Launch plans** (`LaunchPadMath.Plan` with the controller's own pad spec): lands on the roof's centre; free
    flight under the pad's gravity lands within 0.1 stud of the spot; roofs behind, outside the cone, past the reach
    or too high are skipped; the nearer of two roofs wins; a tall wall makes a higher arc; an unclimbable wall is never
    flown through; a taken roof centre gives another spot; no ground gives a shorter jump or none; a crowded base
    tries at most 6 roofs.
  - **The flight** (the controller's own `stepFlight` with a fake physics loop at 60 fps, 240 fps and jittery
    frames): it follows the arc, sets the player down on the spot, and lets go when knocked off the arc.
  - **Monster throws** (`LaunchPadMath.FlingLanding`): 3000 random throws among structures, 0 unsafe landings (never in
    a structure, through a thin wall, off the map or up a cliff). A monster boxed in isn't thrown.
  - **The server handlers** (`StructureEffectService` Bell, LaunchPad and `Remotes.LaunchPad`, with fake services):
    the bell lures the crowd and the boss (shorter, never stopped), Mythic stops the others, no ring before `Every`,
    at most `MaxLured` a ring; the pad throws `Batch` monsters (no bosses, no flyers) back towards their rift, hits
    only those still alive when they land, counts kills on the pad and recharges; the remote refuses a wrong id, an
    unknown pad, a player too far away and a second launch inside the cooldown; the Studio log lines print.
- `python3 tools/gadgets/render.py` drew the models from the model code: `offline-render-bells-pads.png` and
  `offline-render-bells-pads-top.png` in this folder. **They are not Studio screenshots** (flat colours, no
  materials, lights or effects); the yellow block is a player, for scale.

## What it does

### War bells (structure Kind "Bell", `Data.Gadgets.Bell`)
While ground monsters are near, a bell rings every `Every` seconds:
- the bell swings on its axle;
- a gold shockwave runs over the ground out to its lure radius and fades;
- a deep toll sounds, with a light camera shake when you're in reach;
- a "!" pops over the 10 nearest ground monsters in reach.

Every ground monster in the radius (150 at most, nearest first) turns on the bell and attacks it for `Lure` seconds.
From Mythic up, the shockwave also stops them for a moment (no damage); a stopped monster can't be stopped by a bell
again for 2.5 s.

| Bell | Tier | Odds | World | Size (studs) | Health | Lure radius | Rings every | Lure | Stop |
|---|---|---|---|---|---|---|---|---|---|
| Watch Bell | Uncommon | 1 in 55 | | 7.5 x 11 | 2.73K | 32 | 6.5 s | 4.7 s | |
| Bronze War Bell | Rare | 1 in 3.3K | | 8 x 12 | 17.2K | 36 | 6 s | 4.9 s | |
| Dune Caller | Epic | 1 in 450K | Desert | 9 x 13.5 | 157K (+471/s) | 42 | 5.5 s | 5.1 s | |
| Thunderclap Bell | Mythic | 1 in 35B | | 11 x 16.5 | 25M (+250K/s) | 55 | 4.6 s | 5.5 s | 0.5 s |
| Starfall Bell | Celestial | 1 in 70Qa | | 13 x 19.5 | 17.1B (+342M/s) | 70 | 3.8 s | 5.9 s | 0.7 s |

(Base values, no mutation or trait. Health = 450 x Chance^0.45; walls and rooms use about 250 to 300, but the bell
draws the crowd, so it has to take a beating. The tier rows in `Data.Gadgets` go up to Infinite.)

Who hears it:
- **Bosses** turn on it for 0.35 of the lure time (1.6 s on a Watch Bell, 2.1 s on a Starfall Bell) and are never
  stopped. Why: a bell that could hold a boss would make boss waves trivial; a short turn still shows the bell working
  and buys a second or two. A boss that reaches the bell in that time keeps hitting it until a player comes within
  its reach (the same for every monster when its lure runs out at the bell).
- **Flyers and ghosts** ("Phase") don't hear it.
- **Soldiers** (Barracks) are not monsters: the shockwave leaves them alone.

**Where the bell ranks** (D28's order, agreed with the coordinator): a monster the bell called picks a structure it
touches > a soldier next to it > **the bell** > a player in reach > the nearest player. The bell counts as a structure
luring the monster, next to a decoy wall's `AttractRadius`; while the lure lasts the bell wins over a decoy. It lives
in PlacementService's structure provider (after the soldiers' provider, before CombatService's), not in a provider of
its own. When the lure runs out, the monster lets go of the bell unless the bell is in its reach.

**Two bells:** a monster answering one bell only follows another bell's call if that one is nearer. Without this, two
rare bells ringing in turn could walk monsters back and forth between them forever.

Bells are solid (D7: monsters can't walk through them, they attack them), take hazards like any structure, count
toward the structure cap, and don't snap, stack, carry turrets or shelter.

### Launch pads (structure Kind "LaunchPad", `Data.Gadgets.LaunchPad`)
A flat spring pad with arrows and a glowing rim.

**Players:** step on a pad (anyone's) and you fly in a high arc:
- onto the nearest free roof (a room's roof, a fortress room's roof or a platform deck) within 40° of the arrows and
  within the pad's reach;
- else onto open ground `GroundFrac` (0.6) x reach ahead;
- the landing spot needs room to stand (no turret or stacked piece on it), and the arc goes higher (or picks another
  roof) when something is in the way.

A dotted arc and a ring (gold: a roof, white: the ground) show where it would throw you, while you stand within 26
studs of a pad and while you place or move one. No launch while placing, manning a turret (and 0.6 s after you start
or stop), sitting, dead or anchored, nor for 0.9 s after you land.

How it works: your own client plans the throw (`Util.LaunchPadMath`) and flies your character along it with a
LinearVelocity (Roblox gives each client its own character's physics). The server checks you stood by the pad and
keeps the cooldown, logs the launch in Studio and makes every other client see the pad spring.

**Monsters** walk over pads (not solid, never attacked). Up to `Batch` ground monsters standing on a pad are thrown
back the way they came (towards their rift) with a backflip, and take a landing hit when they come down. Then the pad
recharges. Bosses and flyers are never thrown. A throw only lands on a safe spot: never inside a structure, through a
wall, off the map (460 studs from the centre) or more than 12 studs up or down. With no safe spot at least 6 studs
back, the monster isn't thrown and takes no hit.

| Pad | Tier | Odds | World | Size (studs) | Health | Reach | Highest roof | Throws monsters | At once | Recharge | Landing hit |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Spring Board | Common | 1 in 7.5 | | 7 x 1 | 545 | 40 | +26 | 16 | 3 | 2.2 s | 49 |
| Coil Pad | Rare | 1 in 1.4K | | 8 x 1.05 | 5.73K | 48 | +30 | 20 | 4 | 1.9 s | 516 |
| Gale Pad | Epic | 1 in 650K | | 9 x 1.1 | 90.8K | 54 | +32 | 23 | 4 | 1.75 s | 8.17K |
| Eruption Pad | Legendary | 1 in 45M | Volcano | 10 x 1.15 | 611K | 60 | +34 | 26 | 5 | 1.6 s | 275K |
| Comet Pad | Divine | 1 in 400T | | 12 x 1.25 | 819M | 76 | +40 | 33 | 6 | 1.4 s | 369M |

(Landing hit = 0.6 x the DPS of a turret of the same odds, with mutation and trait; the source is the owner, so kills
pay and count, and D22's white flash and stop apply.)

The throw onto a 9-stud room 0.6 x reach ahead, from the tests:

| Pad | Distance | Launch speed | In the air | Top of the arc above the pad |
|---|---|---|---|---|
| Spring Board | 24 studs | 78 studs/s | 0.85 s | 21 studs |
| Coil Pad | 28 | 86 | 0.82 s | 21 |
| Gale Pad | 32 | 92 | 0.81 s | 22 |
| Eruption Pad | 36 | 97 | 0.81 s | 23 |
| Comet Pad | 45 | 112 | 0.78 s | 24 |

**Roofs and safety:** monsters hit a player within 12 studs flat and 12 studs of height (`Combat.ReachHeight`). A
player standing on a roof 9 studs up or more (the Tower Hut, the Stone Keep, Mythic and rarer fortress rooms; towers
are taller) is out of reach of ground monsters. On a lower roof (the Timber Shack, Log Hut and Tent Camp at 8 studs,
Epic and Legendary fortress rooms at 8 to 8.6, fortress barricades below Celestial) or a platform deck they still
reach you. Flyers reach every roof.

### Looks, both kinds (`Util.GadgetModels`)
Rarer ones are bigger. Metal bands from Epic, glowing parts from Legendary, shards from Mythic, a crystal crown from
Divine, rainbow at Infinite. Each has a style: bells Wood (timber frame), Stone (stone arch), Sand, Storm, Crystal;
pads Wood (plank on springs), Metal (riveted plate), Sky, Magma, Crystal. Bells are 23 to 35 parts, pads 17 to 29.

### On screen and in menus
- Bag card: bells show HEALTH, pads LANDING HIT.
- Tag: WAR BELL / LAUNCH PAD, the tier and health.
- Select card: bell Lure, Rings every, Stops them (Mythic+) and its lure ring; pad Landing hit, Reach, Kills. Real
  icons and tooltips, no emoji.
- Index tooltip: what it does in one or two lines.
- Placing a bell shows its lure ring under the ghost; placing a pad shows its arc.

### Sounds (`Data.Audio`, stand-ins)
All five reuse sounds already in the game, re-pitched: `BellToll` (the spin chime slowed into a deep bell),
`BellBoom` (a deep reverberant boom), `PadSpring` (a metal clang, higher), `PadLaunch` (a whoosh, lower), `PadLand`
(a table impact).

## What changed, file by file
**New** (5):
- `ReplicatedStorage.Shared.Data.Gadgets`: the items and every number.
- `ReplicatedStorage.Shared.Util.GadgetMath`: fills each item's footprint, health, regen and effect stats at load.
- `ReplicatedStorage.Shared.Util.GadgetModels`: builds the bells and pads.
- `ReplicatedStorage.Shared.Util.LaunchPadMath`: the throw (arc, plan, flight) and the monsters' landing spots.
- `StarterPlayer.StarterPlayerScripts.Controllers.LaunchPadController`: launches, the flight, the dotted arc.

**Changed** (12):
- `Data.Audio`: the five sounds.
- `Util.ItemCatalog`: reads `Data.Gadgets` (module list: Turrets, Structures, Barracks, Gadgets), calls GadgetMath.
- `Util.ItemModels`: Bell and LaunchPad go to GadgetModels (its own kit table).
- `Services.EnemyService`: `Lure` and `Fling`; a thrown monster flies its arc, then lies still; monsters in the air
  skip the crowd push and the push out of structures.
- `Services.PlacementService`: `WalkOver` items (pads) aren't blockers; the bell is ranked in the structure provider.
- `Services.StructureEffectService`: the Bell and LaunchPad handlers and `Remotes.LaunchPad`.
- `Controllers.StructureFxController`: the bell's swing, shockwave and pops; the pad's spring (pooled, no
  Highlights).
- `Controllers.BuildController`: the bell's lure ring; `Preview()` for the pad's arc while placing.
- `Controllers.SelectController`, `TurretTagController`, `InventoryController`, `IndexPanel`: the labels and stats
  above.

**Tools** (not for Studio): `tools/gadgets/` (loader, harness, tests, render).

## Put into Studio
1. Copy the 12 changed scripts above from `src/` into Studio (replace their Source). `python tools/verify_export.py`
   lists them as MISMATCH until then.
2. Add 5 **new ModuleScripts** from `src/`:
   - `Gadgets` in `ReplicatedStorage.Shared.Data`;
   - `GadgetMath`, `GadgetModels` and `LaunchPadMath` in `ReplicatedStorage.Shared.Util`;
   - `LaunchPadController` in `StarterPlayer.StarterPlayerScripts.Controllers` (ClientMain starts every controller
     that has a Start, so nothing else changes).
3. **No new service and no change to `ORDER`** in `ServerScriptService.Main`. `StructureEffectService` (already in
   ORDER, after TurretService) makes `ReplicatedStorage.Remotes.LaunchPad` when it loads.
4. Nothing to delete.

## Checks (in Studio)
1. **Clean start:** Play. No errors in the Output from ItemCatalog, ItemModels, StructureEffectService,
   StructureFxController or LaunchPadController.
2. **A bell in a horde:**
   - PLAY SOLO (Grasslands), DEBUG `SetWave` 20, START WAVE.
   - Give yourself bells from the client command bar, one at a time:
     `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "WatchBell")`, then `BronzeWarBell`,
     `ThunderclapBell`, `StarfallBell`.
   - Place the Watch Bell on a road about 60 studs out. The ghost shows a 32-stud ring.
   - What should happen:
     - every ~6.5 s it swings, a gold ring runs out over the ground, a deep toll sounds, "!" pops over monsters;
     - ground monsters in the ring turn and attack the bell; after ~4.7 s those that didn't reach it go back to you;
     - flyers ignore it;
     - every 5 s the Output prints
       `[StructureEffectService] Watch Bell (Uncommon) of <you>: rang N times in 5 s, lured M monsters (B bosses briefly), stopped 0`.
   - Swap in the Thunderclap Bell: monsters also stop for half a second on each ring ("stopped" > 0).
   - On a boss wave (DEBUG `SkipToBoss`), the boss turns for ~1.6 s, then goes on, and is never stopped.
3. **The ranking:**
   - Put a wall between the bell and the monsters: monsters that touch the wall attack the wall first.
   - Put a barracks next to the bell: monsters fighting soldiers keep fighting them.
   - Put a decoy wall (one with an attract radius) on the other side: while the bell's lure lasts, the bell wins.
   - Two bells 60 studs apart: monsters go to the nearer one and don't walk back and forth.
4. **A launch pad, players:**
   - Give `SpringBoard`, `CoilPad`, `CometPad`, and two rooms (`StoneKeep`, 10 studs tall; `TimberShack`, 8).
   - Place the Stone Keep, then the Spring Board about 20 studs in front of it; rotate it (R) until the dotted arc
     ends on the roof.
   - Walk up to the pad: a dotted arc and a gold ring on the roof. Step on: you fly onto the roof and land standing,
     with a spring sound and a thud; the Output prints
     `[StructureEffectService] Spring Board (Common) of <you> threw <you> onto a roof, N studs away, +M studs up`.
   - Turn the pad away from every roof: a white ring on the ground ahead, and you land there.
   - No launch while placing, manning a turret (press E on a turret, step on the pad) or sitting.
   - Team Test with 2 players: the other player sees the pad spring and you fly.
   - On the Stone Keep's roof ground monsters can't hit you; on the Timber Shack's they can.
5. **A launch pad, monsters:** put a pad on a road in a horde. Up to 3 monsters (Spring Board) at a time are thrown
   back towards their rift with a backflip, take a hit with a damage number when they land, and the pad springs. They
   never land inside a structure or off the map. Bosses and flyers walk over it. Every 5 s the Output prints
   `[StructureEffectService] Spring Board (Common) of <you>: threw N monsters back in 5 s, D landing damage, K kills`.
6. **Menus:** the bag card, tag, select card and Index tooltip read as in "On screen and in menus" above.
7. **Screenshots and review:**
   - Desktop and phone (Device emulator) shots of the Watch Bell, Thunderclap Bell, Starfall Bell, Spring Board and
     Comet Pad in play: a bell ringing in a horde, a player mid-flight and landing on a roof, monsters thrown off a
     pad; from the player's camera, plus one close-up each.
   - Save them in this folder with a `NOTE.md` critique, and do at least 2 revision rounds (Design quality bar).
   - Things to judge:
     - does the bell read as a bell (the shape was reworked once from the offline render);
     - the shockwave: visible but not busy, also on a phone;
     - the "!" pops: size and readability;
     - the dotted arc and the landing ring;
     - does the flight feel good: speed, height, landing (no bounce, no sliding off the roof edge);
     - the pads' plates and arrows against the ground in each world (the Comet Pad's indigo plate, the Spring
       Board's wood);
     - can a player walk onto a pad from every side (its top is 1 to 1.4 studs up; the Comet Pad's corner crystals
       are about 1.8 studs tall).
8. **Frame time:** in a full horde (300 monsters) with 3 Starfall Bells and 3 Comet Pads, compare `Stats`
   HeartbeatTimeMs and the script profiler (StructureEffectService, EnemyService) with and without them. Each bell
   and pad scans the monsters 4 times a second; a ring lures at most 150. On the client, compare RenderCPUFrameTime
   while bells ring, and while standing near a pad in a crowded base (the dotted arc is re-planned 4 times a second,
   at most 6 roofs each).

## Known limits and choices to confirm
- **Roof safety:** roofs 9 studs up or more are safe from ground monsters, lower roofs and platform decks aren't,
  flyers reach every roof. That's the existing `Combat.ReachHeight` (12). Changing it is a balance call.
- **Bosses and bells:** turn for 0.35 of the lure time, never stopped (`BossLure`). Raise it if bells feel useless on
  boss waves.
- **Bell vs decoy wall:** both are lures in D28's order; the bell wins while its lure lasts (its call is the latest).
- **The launch runs on the player's client.** The server only checks distance and cooldown, and logs. A cheater can
  already move their own character, so this opens nothing new.
- **Pads aren't attacked by monsters,** but hazards (eruptions, lava, tides) can still damage and destroy them. A
  falling stack can come to rest on a pad (as on a spiked ring).
- **Turret share** (what a roll lands on; `tools/balance/roll_share.py` rules, the Grasslands pool with its own
  items, ties in odds broken by id):

  | Luck | 1 | 10 | 100 | 1K | 10K | 1M | 1B | 1T | 1Qa |
  |---|---|---|---|---|---|---|---|---|---|
  | Turrets before (Barracks branch) | 0.63 | 0.56 | 0.56 | 0.51 | 0.55 | 0.71 | 0.64 | 0.54 | 0.30 |
  | Turrets with bells and pads | 0.59 | 0.52 | 0.51 | 0.44 | 0.53 | 0.69 | 0.61 | 0.53 | 0.30 |
  | Bells and pads | 0.07 | 0.06 | 0.08 | 0.14 | 0.03 | 0.02 | 0.05 | 0.03 | 0.02 |

  The biggest dip is at Luck 1K, where the Bronze War Bell (1 in 3.3K) takes 13% of rolls. Moving its odds (6.5K or
  9K) changes the turret share there by at most 0.02: the band around 1K is structure-heavy anyway. Fewer items is the
  only real lever.
- **`roll_share.py` quirks** (not changed here): items with the same odds come out in a different order from one dump
  to the next, which moves shares between them (Hexbolt Arbalest and Bone Spike Ring at 1 in 2M swing the Desert
  turret share at Luck 1M by 0.17), and world-only items (`World` is a number) are left out of its pools. Sorting by
  (odds, id) and matching world numbers would fix both.
- **The balance model (D20)** doesn't count bells or pads.
- **Sounds** are stand-ins from the game's own library. Replace them by ear if they don't sell the moment.
- **Odds:** the Spring Board (1 in 7.5) is one of the commonest items, so new players see pads early. Bells start at
  Uncommon (1 in 55). Change `Chance` in `Data.Gadgets` if that's wrong.

## For docs/TESTING.md
```
### War bells and launch pads (2026-12-16)
1. Press Play, PLAY SOLO. DEBUG SetWave 20, START WAVE. From the client command bar give items: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "WatchBell")` (also `ThunderclapBell`, `StarfallBell`, `SpringBoard`, `CometPad`, `StoneKeep`).
2. Place the Watch Bell on a road about 60 studs out (the ghost shows a 32-stud ring). Every ~6.5 s it swings, a gold ring runs out over the ground, a deep toll sounds and "!" pops over monsters; ground monsters in the ring turn and attack it, flyers don't. Every 5 s the Output prints `[StructureEffectService] Watch Bell (Uncommon) of <you>: rang N times in 5 s, lured M monsters (B bosses briefly), stopped S`. The Thunderclap Bell also stops monsters for half a second; a boss turns for ~1.6 s, then goes on.
3. Monsters touching a wall attack the wall first; monsters fighting a barracks' soldiers keep fighting them; with two bells they go to the nearer one.
4. Place the Stone Keep, then the Spring Board about 20 studs in front of it, turned (R) until the dotted arc ends on the roof. Near the pad a dotted arc and a gold ring show the landing. Step on: you fly onto the roof and land standing; the Output prints `... threw <you> onto a roof, N studs away, +M studs up`. Facing no roof, you land on the ground ahead (white ring). No launch while placing, manning a turret or sitting.
5. A pad on a road in a horde throws up to 3 monsters (Spring Board) at a time back towards their rift with a backflip; they take a hit when they land, never inside a structure. Bosses and flyers walk over it. The Output prints `... threw N monsters back in 5 s, D landing damage, K kills` every 5 s.
6. Bag: pads show LANDING HIT. Tags: WAR BELL / LAUNCH PAD. Select card: bell Lure, Rings every, Stops them (Mythic+); pad Landing hit, Reach, Kills.
```

## For docs/BUILT.md
New entry:
```
- **War bells and launch pads** (2026-12-16, review `docs/design-review/creative-structures/`): 5 bells (structure Kind "Bell": Watch Bell to Starfall Bell, Dune Caller Desert-only) and 5 launch pads (Kind "LaunchPad": Spring Board to Comet Pad, Eruption Pad Volcano-only) in `Data.Gadgets`; `Util.GadgetMath` fills their stats at load (ItemCatalog), `Util.GadgetModels` builds them (ItemModels). Bells: the `StructureEffectService` Bell handler rings and calls `EnemyService:Lure` (state LureObj / LureUntil), ranked as a lure in PlacementService's structure provider (D28's order); `StructureFxController` swings the bell, runs the shockwave and the "!" pops (pooled). Pads: not solid (`item.WalkOver`); `LaunchPadController` plans the throw (`Util.LaunchPadMath.Plan`, at most `MaxTargets` roofs), flies the character with a LinearVelocity and draws the dotted arc (near a pad, and while placing through `BuildController.Preview`); `Remotes.LaunchPad` (made by StructureEffectService) checks distance and cooldown, logs in Studio and shows the spring to other clients. Monsters on a pad are thrown back towards their rift (`EnemyService:Fling`; `LaunchPadMath.FlingLanding` never lands them in a structure, off the map or up a cliff) and take a landing hit. Tests: `tools/gadgets/`. Items: 88 turrets + 103 structures = 191.
```

## For CLAUDE.md
New decision (the coordinator picks the number):
```
### D2Y. War bells and launch pads (user request 2026-12-16, review `docs/design-review/creative-structures/`)
- "i just need u to come up with more creative ideas thatn just blocks of buildings u know?": structures that move monsters or players where you can see it, no silent % boosts. The user picked these two from the pitch.
- **War bells** (structure Kind "Bell", `Data.Gadgets.Bell`; Watch Bell Uncommon to Starfall Bell Celestial, Dune Caller Desert-only): while ground monsters are near, a bell rings every `Every` s (6.5 → 3.8): it swings, a gold shockwave runs out to its lure radius (32 → 70 studs), it tolls, and "!" pops over the nearest monsters. Every ground monster in the radius (at most `MaxLured` 150) turns on it for `Lure` s (4.7 → 5.9). Mythic and rarer bells also stop them (0.5 → 1 s, no damage, once per `StopImmune` 2.5 s). Bosses turn on it for `BossLure` (0.35) of the time and are never stopped, so a bell can't hold a boss; flyers and "Phase" ghosts don't hear it.
  - In D28's order a bell is a structure luring the monster: after a structure it touches and a soldier next to it, before a player in reach; it beats a decoy wall's `AttractRadius` while the lure lasts (PlacementService's structure provider). When the lure runs out the monster lets go unless the bell is in reach. A monster answering one bell only follows another bell that is nearer.
  - Bells are solid (D7) and tanky (`HealthK` 450 x Chance^0.45, regen from Epic); they don't snap, stack, carry turrets or shelter.
- **Launch pads** (Kind "LaunchPad", `Data.Gadgets.LaunchPad`; Spring Board Common to Comet Pad Divine, Eruption Pad Volcano-only): a flat spring pad with arrows. A player who steps on one flies in a high arc onto the nearest free roof (rooms, fortress rooms, platform decks) within `ConeDeg` (40°) of its arrows and its `Range` (40 → 76 studs), else `GroundFrac` (0.6) x Range ahead. A dotted arc shows near a pad and while placing one. The player's client flies the character (`LaunchPadController`, `Util.LaunchPadMath`); the server checks distance and cooldown and logs it. No launch while placing, manning or sitting.
  - Monsters walk over pads (not solid, never attacked). Up to `Batch` (3 → 6) ground monsters on a pad are thrown back towards their rift (`Fling` 16 → 33 studs, a backflip), only onto a safe spot, and take a landing hit = `DpsFrac` (0.6) x a same-odds turret's DPS (source: the owner, Kind "LaunchPad", so D22's stop applies); then it recharges (2.2 → 1.4 s). Bosses and flyers are never thrown.
  - Roofs 9 studs up or more are out of reach of ground monsters (`Combat.ReachHeight` 12); lower roofs (8-stud rooms, Epic and Legendary fortresses) and platform decks aren't; flyers reach every roof.
- Both count toward the structure cap. Rarer ones are bigger and reach farther, with metal bands from Epic, glowing parts from Legendary, shards from Mythic, a crystal crown from Divine and rainbow at Infinite.
```
And reword D11, "No traps": after "(167 since D26: 88 turrets + 79 structures)" the count becomes "191 with the Barracks (D28) and the bells and pads (D2Y): 88 turrets + 103 structures" (if the other creative structures merge too, add theirs).
