# Axe arches, lightning fences, flame braziers: brief for the PC session (2026-12-16)

**Merged 2026-12-16 together with the war bells and launch pads** (`BRIEF-bell-pad.md` beside this one): this set is decision **D30** in CLAUDE.md (D29 is the bells and pads), and with both in the game has 206 items (88 turrets + 118 structures). ODDS in a Grasslands run lists 153 items; Desert 156, Snow 156, Swamp 154, Volcano 157. The counts further down are this set alone.


The ask from `docs/FIXES.md`: "by the way the spiked ring was just an idea, i just need u to come up with more creative ideas thatn just blocks of buildings u know?"

This brief covers three of the approved ideas:
- "Pendulum Axe Arch: monsters walk under it, and a giant axe swings through every couple of seconds."
- "Lightning Fence Pylons: a crackling beam between pylons; monsters crossing it get zapped."
- "Flame Brazier: it bursts into a ring of fire every few seconds."

The War Bell and the Launch Pad are another builder's.

**Status:** written in `src/` from a cloud session that can't reach Studio. **Nothing here has been seen in Studio yet.**

What was checked without Studio:
- **Syntax:** every touched script passes the Luau syntax check (Lune). Selene finds no undefined names.
- **Data:** `lune run tools/balance/dump_data.luau` still runs: 196 items (88 turrets + 108 structures), up from 181.
- **Models:** all 74 non-fortress structures build from the real `ItemModels` code in a Lune harness, each new one in every mutation. Fortresses can't be built in Lune.
  - Every part stays inside the footprint.
  - Only the legs, pylons and stand are solid.
  - The arch's opening is clear.
  - Each blade's parts are welded to its root, and it clears the legs, braces, lintel and ground through the whole swing.
  - The fence arc attachments and the brazier emitters are where the client looks for them.
- **Damage rules:** the three server handlers were run with fake monsters, and every check passes. The test drove the real items and code; the results are listed under each kind below.
- **Cost (Lune):** one tick with 300 monsters around costs 0.22 ms for an Eternal Pendulum, 0.22 ms for an Everflame Brazier and 1.35 ms for a Starcurrent Fence. Lune's Vector3 is a slow userdata, while Roblox's is a native type, so Studio should be cheaper. Measure it there (see the checks).

The images in this folder are flat-shaded renders drawn from that harness. **They are not Studio screenshots.** They only show shapes, proportions and colours.
- `traps-preview.png`: all 15. The red block is a 4 × 4 × 5 monster stand-in and the gold one a 2 × 5.2 player stand-in. Braziers are drawn with their ring of fire at full reach.
- `traps-axe-swing.png`: each arch from the front, with the blade at both ends of its swing and the path of its edge.

## What it does

### The 15 items (`Data.Traps`, structure Kinds "AxeArch", "ShockFence", "Brazier")

| Id | Name | Tier (1 in N) | World | Look | One hit |
|---|---|---|---|---|---|
| IronFireBowl | Iron Fire Bowl | Common (7) | all | iron tripod, fire bowl | 95 a burst |
| ChoppingArch | Chopping Arch | Uncommon (28) | all | timber arch, woodcutter's axe | 124 a chop |
| CopperCoilFence | Copper Coil Fence | Uncommon (55) | all | wooden poles, copper coils | 114 a zap |
| IronPendulumGate | Iron Pendulum Gate | Rare (6K) | all | stone gate, iron blade | 1.32K a chop |
| SunforgeBrazier | Sunforge Brazier | Epic (150K) | Desert | sandstone column | 7.18K a burst |
| StormPylons | Storm Pylons | Epic (600K) | all | steel pylons | 6.7K a zap |
| CinderCleaverArch | Cinder Cleaver Arch | Legendary (40M) | Volcano | basalt arch, glowing cleaver | 313K a chop |
| AuroraPylons | Aurora Pylons | Mythic (20B) | Snow | ice pylons | 3.21M a zap |
| DragonfireBrazier | Dragonfire Brazier | Mythic (90B) | all | basalt bowl, red fire | 12.6M a burst |
| TempestSpires | Tempest Spires | Divine (50T) | all | sky-stone spires | 101M a zap |
| PhoenixBrazier | Phoenix Brazier | Divine (800T) | all | marble and gold wings | 705M a burst |
| TwinMoonArch | Twin Moon Arch | Celestial (40Qa) | all | marble arch, two crescent blades | 3.32B a chop |
| StarcurrentFence | Starcurrent Fence | Cosmic (40Qi) | all | crystal pylons | 39.3B a zap |
| EternalPendulum | Eternal Pendulum | Infinite (300Sx) | all | dark violet crystal arch, two blades | 3.88T a chop |
| EverflameBrazier | Everflame Brazier | Infinite (800Sx) | all | crystal bowl, rainbow fire | 6.21T a burst |

### What they share
- **Damage per hit** = the DPS of a turret of the same Chance (`TurretRoles.Balance`, role ×1, `FireRateMult` and `DamageMult` in) × the kind's `DpsFrac` × the time between hits.
  - A monster that stays in reach takes 0.8 × that turret's DPS from an arch, 0.6 × from a fence, and 0.3 × from a brazier (× 1.5 with two rings).
  - Mutations and traits count (`ItemStats`). Turret buffs don't.
  - `Util.TrapRules` sets it in `ItemCatalog` (one hook beside the spiked rings').
- **Every hit goes through `StructureEffectService.Hurt`** with the owner as the source (Kind "AxeArch" / "ShockFence" / "Brazier"). So:
  - kills drop Coins and count like turret kills;
  - the hit stop and white flash of D22 apply;
  - the damage numbers are orange (the spiked rings' colour);
  - the structure's `Kills` attribute counts up.
- **Bosses are hurt too. Players and soldiers never are:** soldiers aren't in EnemyService's list.
- **Monsters only bump into the solid parts** (`item.Solids`, or a disc for the brazier), through `PlacementService` solids and `closest`:
  - they walk under an arch and between a fence's pylons;
  - one that walks into a leg, pylon or stand attacks it, as with any structure (D7).
  - None of them pulls monsters in.
- **On a slope** an arch or fence gets one footing under each leg or pylon (`addFoundation` reads `item.Solids`), so the way under or between stays open.
- **Limits:** they don't snap, stack or carry turrets, and they don't shelter. They count toward the structure cap, take damage from world hazards like other structures, and regenerate from Epic up.
- **Traits:** they roll structure traits (Sturdy, Ironclad, Mending, Bulwark, Immortal, Perfect).
- **Studio log:** every 5 s, each one that hit something prints `[StructureEffectService] <name> (<tier>) of <player>: X damage/s to N monsters, K kills in 5 s`.

### Pendulum axe arch (`GameConfig.Traps.AxeArch`)
- **The swing:** a heavy blade swings side to side across the opening on a fixed clock of server time (`TrapRules.AxeAngle`).
  - The server and every client compute the same angle, so nothing is sent while it swings.
  - Each placed arch starts at its own point of the swing (from its PlacedId).
  - From Mythic there are two blades, one a quarter swing behind the other, one in front of the other.
- **The chop:** four times a second the server chops each ground monster the head passes over since the last check, once per pass (one way across) per blade.
  - It checks across the opening, through the blade's depth and in height.
  - Each blade chops at most `Targets` monsters a pass. Fliers and monsters on the lintel are never chopped.
- **The opening** is exactly as wide as the swing needs: the head stops 0.35 studs short of a leg at the end of a swing.

| | Chopping Arch | Iron Pendulum Gate | Cinder Cleaver Arch | Twin Moon Arch | Eternal Pendulum |
|---|---|---|---|---|---|
| Size W × D × H (studs) | 20.5 × 4.2 × 13.4 | 21.3 × 4.4 × 14 | 24.2 × 5.2 × 16.5 | 29.8 × 6.4 × 22.5 | 34.5 × 7.2 × 25.7 |
| Opening | 15.5 | 16.1 | 18.2 | 22.6 | 26.5 |
| One pass | 1.05 s | 1 s | 0.9 s | 0.85 s | 0.8 s |
| Blades | 1 | 1 | 1 | 2 | 2 |
| Monsters a pass, each blade | 6 | 7 | 9 | 12 | 14 |
| Health | 897 | 10.3K | 559K | 6.81B | 9T |

- **Tested with fake monsters:**
  - A monster standing in the opening is chopped once a pass by each blade: 8 chops in 8 s for the Chopping Arch, 20 for the Eternal Pendulum.
  - A boss with a 3-stud radius is chopped the same.
  - A crowd of 14 never takes more than `Targets` chops a pass from one blade.
  - Every chop lands with the head over the monster.
  - Nothing beside the arch, past a leg, on the lintel or flying is chopped.

### Lightning fence (`GameConfig.Traps.ShockFence`)
- **What it is:** one item is two pylons with crackling arcs between them, from knee height up to just under the pylon tops.
- **The zap:** four times a second the server zaps each monster on the line or that crossed it since the last check. It checks from the ground up to the top arc, and **fliers count too**.
  - A zapped monster isn't zapped again for `Zap` seconds.
  - The fence zaps the monsters nearest the line first, at most `Zaps` a check.
- **Jumps:** each zap jumps on to the nearest monster within 12 studs that wasn't hit this check, × 0.7 damage each jump, `Chains` times.

| | Copper Coil Fence | Storm Pylons | Aurora Pylons | Tempest Spires | Starcurrent Fence |
|---|---|---|---|---|---|
| Size L × D × H (studs) | 20 × 2.5 × 12.8 | 24 × 2.8 × 13.6 | 28 × 3.2 × 14.8 | 31 × 3.4 × 18 | 37 × 3.8 × 19.6 |
| Gap between pylons | 15 | 18.4 | 21.6 | 24.2 | 29.4 |
| Arcs | 2 | 3 | 4 | 4 | 5 |
| Same monster again after | 0.95 s | 0.85 s | 0.75 s | 0.7 s | 0.6 s |
| Zaps a check | 5 | 7 | 9 | 10 | 12 |
| Jumps per zap | 1 | 1 | 2 | 2 | 3 |
| Health | 914 | 62.2K | 7.04M | 246M | 118B |

- **Tested with fake monsters:**
  - A monster walking across at 8 studs/s is zapped once.
  - One that jumps the line between two checks is zapped for crossing.
  - One that was seen on one side long ago and comes back on the other side, not touching the line, is not zapped (it may have walked round).
  - A flier in the arcs is zapped; one far above them, or a monster past the pylons, is not.
  - The jumps carry on at 0.7 × and 0.49 ×.
  - A monster a jump already hit isn't zapped again in the same check.
  - A crowd of 16 on the line takes at most `Zaps` direct zaps a check.
- **Jump search:** the jumps search a small grid of the monsters near the fence, built once a check, so a big horde stays cheap.

### Flame brazier (`GameConfig.Traps.Brazier`)
- **The burst:** when a monster on foot is within reach and the last burst is `Every` seconds old, it bursts. A ring of fire runs out over the ground to its reach in 0.55 s (`TrapRules.RingRadius`) and burns each monster it reaches once, at most `Targets` a ring.
- **Second ring:** from Mythic, a second ring follows 0.35 s later for half damage.
- **Who it reaches:** monsters within 3 studs above or below its foot. Fliers and monsters on roofs aren't hit.
- **No pull:** it doesn't pull monsters in. The spiked rings do that; a brazier's fire already reaches far past its stand, and one the whole horde ran at would be torn down at once.

| | Iron Fire Bowl | Sunforge Brazier | Dragonfire Brazier | Phoenix Brazier | Everflame Brazier |
|---|---|---|---|---|---|
| Width × height with the flame (studs) | 4.6 × 7.6 | 5.6 × 9.2 | 6.4 × 10.4 | 6.8 × 13.6 | 8 × 15.4 |
| Reach | 12 | 15 | 19 | 21 | 28 |
| Bursts every | 4 s | 3.4 s | 3 s | 2.8 s | 2.2 s |
| Rings | 1 | 1 | 2 | 2 | 2 |
| Monsters a ring | 6 | 9 | 11 | 12 | 15 |
| Health | 360 | 33.2K | 13.9M | 865M | 10.5T |

- **Tested with fake monsters:**
  - A monster by the stand and one at the edge of the reach are each burned once a ring, every burst. The far one is burned later, as the ring gets there.
  - With nobody in reach there is no burst; one walking in sets it off at once.
  - A crowd of 30 takes `Targets` burns a ring.
  - Rings that burned out while nobody was about don't hit a monster arriving later.

### The look (`Util.TrapModels`, chunky low-poly like the other structures)
- **Axe arch:**
  - Legs on plinths with capitals and metal straps, a lintel with a cap and a keystone, and diagonal braces.
  - Under the lintel, an axle with hangers holds the blade: a haft and a big crescent head with an edge strip. The head is built swung part way, so a still picture reads as swinging.
  - A trail draws the swoosh behind the head.
- **Lightning fence:**
  - Pylons on stepped bases with a glowing orb and four prongs on top. The Copper Coil Fence has copper coils instead.
  - Insulators (a rod, two discs and a glowing tip) face each other at every arc, with a thin glowing wire between them.
  - The client draws the arcs round the wires.
- **Flame brazier:**
  - A round plinth, then a tripod (Iron Fire Bowl) or a banded column, then a bowl with a glowing rim and coals.
  - A low-poly flame: a bulb, a core and three tongues leaning out.
  - Particle flames and embers rise from it, with a warm light. The Phoenix Brazier has gold wings.
- **Rarity, as on the other structures:**
  - Epic+ metal bands in the tier colour (and a glowing finial and keystone on arches);
  - Legendary+ glowing edges and a light;
  - Mythic+ glowing shards and sparkles (on braziers, three crystal shards rising from the coals; on blades, a gem);
  - Divine+ a crown of floating crystals;
  - Infinite rainbow.
- **Parts:** 29–67 per arch, 44–85 per fence and 31–44 per brazier. Everything is anchored except the blade parts, which are welded to one anchored root per blade.

### On screen and in your ears (`StructureFxController`)
- **Axes:** each client moves only each blade's root (`BulkMoveTo`, one call a frame for every arch, beyond 90 studs at 12 Hz, none beyond 220).
  - A heavy whoosh plays at the bottom of a swing within 70 studs, during a wave only.
  - A chop sends its hit points. The client waits until the blade reaches the monster (`TrapRules.AxeTimeTo`, at most 0.3 s), then throws sparks and plays a chop.
- **Fences:** two Beams per arc (a white-hot core and a glow) between the insulators, bent up and down at random about 14 times a second.
  - They are switched off beyond 200 studs and while the fence assembles.
  - A zap is a lightning bolt from the arc to the monster and on through its jumps (`FxController`), with a zap sound.
- **Braziers:** a burst does all of this:
  - the bowl erupts (an emitter);
  - the light flares;
  - a roar and a thump play;
  - a ring of flame tongues runs out over the ground to the reach on the server's clock, then sinks.
  - Tongues are pooled WedgeParts in `workspace.TrapFx`, moved with the axes in the same `BulkMoveTo`. At most 6 rings are drawn at once (3 with Settings > Performance).
- **Sounds:** `Audio.Sfx` AxeSwing, AxeChop, FenceZap, BrazierBurst, BrazierThump. They use ids already in the game, re-pitched, and are rate-limited.
- **Settings > Performance** (LowFx): slower crackle, fewer tongues and rings, fewer sparks.
- **No Highlight instances.**

### UI
- **Bag card:** the damage of one hit, "PER CHOP" / "PER ZAP" / "PER BURST".
- **Tag over a placed one:** tier, "1.3K PER CHOP" and health.
- **Select card:** a row per stat: the hit, how often, monsters a swing, 2 blades, jumps, "hits fliers", reach, 2 rings, and kills. A brazier also shows its reach ring on the ground.
- **Build preview:** a brazier shows its reach ring.
- **Index tooltip:** health and three short lines ("Chops monsters walking under it: 124 a chop, a swing every 1.05s / Up to 6 monsters a swing").
- **The word "trap"** appears only in code names (`Data.Traps`, `TrapRules`, `TrapModels`), never on screen.

## What changed, file by file

**New ModuleScripts**
- `ReplicatedStorage.Shared.Data.Traps`: the 15 items.
- `ReplicatedStorage.Shared.Util.TrapRules`: shapes by tier, damage, the swing / ring clocks, card and tooltip text.
- `ReplicatedStorage.Shared.Util.TrapModels`: the models (`ItemModels` hands it its part helpers).

**ReplicatedStorage.Shared**
- `Data.GameConfig`: new `GameConfig.Traps` (AxeArch, ShockFence, Brazier) after `Hunt`.
- `Data.Audio`: 5 new `Sfx`.
- `Util.ItemCatalog`: loads `Traps` and calls `TrapRules.Apply` for structures.
- `Util.ItemModels`: builds the three Kinds with `TrapModels`.

**ServerScriptService.Services**
- `StructureEffectService`: the three handlers in their own section (the spiked ring handler is unchanged).
- `PlacementService`: footings per solid (`addFoundation`); `item.Solids` in `closest` and in the monster solids.
- `EnemyService`: `FX_KIND` gives the three Kinds the orange damage numbers.

**StarterPlayer.StarterPlayerScripts.Controllers**
- `StructureFxController`: the client section above.
- `TurretTagController`: "PER CHOP" etc.
- `InventoryController`: the card stat.
- `SelectController`: the rows and the brazier's ring.
- `IndexPanel`: the tooltip.
- `BuildController`: the brazier's reach ring under the preview.
- `PlaceAssemblyController`: the copy that flies together drops WeldConstraints (all its parts are anchored and move one by one; the axe blades are the first placed models with welds).

## Put into Studio
1. **Do the earlier briefs first.** This work sits on top of the spiked rings (`docs/design-review/spike-rings/BRIEF.md`: `StructureEffectService`, `StructureFxController`) and the Barracks (`docs/design-review/barracks/BRIEF.md`). Do those first if they aren't in Studio yet.
2. **Add 3 new ModuleScripts:**
   - `Traps` in `ReplicatedStorage.Shared.Data`;
   - `TrapRules` and `TrapModels` in `ReplicatedStorage.Shared.Util`.
   - Copy each from its file in `src/`.
3. **Replace the Source of the 14 changed scripts** listed above from `src/`. `python tools/verify_export.py` then shows which ones still differ.
4. **Nothing else:** no new service, no change to `Main`'s ORDER, no new remote, nothing to delete.

## Checks (in Studio)
1. **Clean start:** Play. The Output has no errors from ItemCatalog, ItemModels, TrapModels, StructureEffectService or StructureFxController.
2. **Counts:**
   - ODDS in a Grasslands run lists 145 items (133 before); Desert 147, Snow 148, Swamp 146, Volcano 148.
   - The Index has 196.
   - A long Auto Roll gives an Iron Fire Bowl now and then.
3. **Get them:**
   - Grasslands run, DEBUG `SetWave` 20, START WAVE.
   - From the client command bar: `for _, id in ipairs({ "ChoppingArch", "CopperCoilFence", "IronFireBowl" }) do game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", id) task.wait(0.35) end`.
   - Then the rarer ones the same way: IronPendulumGate, StormPylons, CinderCleaverArch, AuroraPylons, DragonfireBrazier, TwinMoonArch, StarcurrentFence, EternalPendulum, EverflameBrazier.
4. **Axe arch in a horde.** Place the Chopping Arch across a road, turned so the road runs through the opening.
   - The blade swings smoothly side to side, never through a leg or the ground.
   - Monsters walk under it. As the head passes each one: sparks, a chop, an orange number, a white flash.
   - The Output prints `[StructureEffectService] Chopping Arch (Uncommon) of <you>: X damage/s to N monsters, K kills in 5 s`, with X about 124 per chop.
   - Monsters that walk into a leg attack the leg. Fliers pass over unhurt.
   - The Twin Moon Arch's two blades swing a quarter swing apart without touching.
   - Watch one get placed: the copy flies together, then the real blade swings, not stuck or scattered.
   - Pick it up and place it again.
5. **Lightning fence in a horde.** Place the Copper Coil Fence across a road.
   - The arcs crackle between the insulators.
   - Monsters crossing get a bolt from the arc, and the bolt jumps to one monster near them (`... damage/s to N monsters ...`).
   - With the Starcurrent Fence: up to 3 jumps, and fliers crossing at arc height are zapped.
   - Monsters walk between the pylons and only attack a pylon they walk into.
6. **Flame brazier in a horde.** Place the Iron Fire Bowl beside a road. The preview shows its reach (12).
   - When a monster comes within reach: an eruption, a flare, a roar and a thump, then a ring of flame runs out over the ground and sinks.
   - Every monster the ring reaches takes about 95.
   - The Dragonfire Brazier sends a second, smaller ring.
   - Nothing happens while no monster is in reach. Fliers are not burned.
7. **Cards and tags:**
   - Bag card: "PER CHOP" / "PER ZAP" / "PER BURST".
   - Tag over each placed one: tier, the hit and health.
   - Tap one: the select card rows, and kills counting up.
   - Index tooltip.
   - DEBUG **Hit structure 30%** next to one: the tag's health drops; Epic+ ones regenerate.
8. **Screenshots and review:**
   - Take desktop and phone (Device emulator) shots of one of each kind at Common/Uncommon and at Infinite/Cosmic, in a horde from the player's camera, plus a close-up each.
   - Save them in this folder with a `NOTE.md` critique, and do at least 2 revision rounds (Design quality bar).
   - Things to judge:
     - Does the axe read as a giant swinging axe from the play camera?
     - Do the arcs read as electricity, not as ropes?
     - Does the ring of fire read on a phone?
     - Do the tier bands, glow and crystals look like the other structures'?
     - Tag readability on a phone.
     - The swing speed and sounds: whoosh volume in a busy wave.
9. **Frame time:**
   - Place 3 Eternal Pendulums, 3 Starcurrent Fences and 3 Everflame Braziers.
   - In a full horde (wave 60+), compare with and without them:
     - `Stats` HeartbeatTimeMs;
     - the server script profiler (`StructureEffectService`);
     - the client one (`StructureFxController` step).
   - Write the numbers in `NOTE.md`. If the fence is costly, lower `MaxZaps` / `Chains` first.

## Known limits and choices to confirm
- **The fence hits fliers.** Its arcs reach the height fliers fly at (about 9–10 studs), and it gives the set one piece that answers fliers. The arch and the brazier only hurt monsters on foot.
- **No burning over time:** a brazier's ring hits once. It keeps the server's bookkeeping to one list per ring, and the burst is the thing you see.
- **Big crowds:** a fence's zaps a check and its jumps add up. In a dense crowd a Cosmic fence can hit 48 monsters a check, far more than a same-odds turret's single target, as Beam and Pierce turrets do. Tune `MaxZaps` / `Chains` / `DpsFrac` in `GameConfig.Traps` if it's too strong. The balance model (D20) counts none of the three.
- **Small monsters at the ends:** the head rides up at the ends of its swing (as a pendulum does), so monsters under about 1.5 studs tall slip under it in the outer part of the opening. The middle always hits.
- **Chop timing:** the server checks four times a second and the head is wide, so a chop's damage can show up to about 0.15 s before the blade reaches the monster. The sparks and the chop sound wait for the blade.
- **On slopes:**
  - The build preview still shows one foundation slab under the whole footprint; the real arch or fence gets a footing under each leg or pylon.
  - The ring of fire runs at the brazier's floor height, so it can float or sink a little where the ground isn't flat. The build area round the plaza is flat.
- **Line of sight:** the hitbox covers the whole footprint, the opening included, so near an arch monsters use their path instead of walking straight at a player. Every structure does this.
- **Falling stacks:** a falling stack can come to rest on top of one (like the spiked rings).
- **Traits:** structure traits only. Perfect (×1.25) and Bulwark (×0.9) change the hit. A trait group of their own (a faster swing, a longer reach) would be a follow-up.
- **World exclusives:** one per kind: Sunforge Brazier (Desert), Aurora Pylons (Snow), Cinder Cleaver Arch (Volcano). Grasslands and Swamp get none.
- **Turret rolls are diluted.** Share of rolls that are turrets, Grasslands, before → after (world exclusives counted, equal odds ordered by Id):

  | Luck | 1 | 10 | 100 | 1K | 10K | 100K | 1M | 1B | 1T |
  |---|---|---|---|---|---|---|---|---|---|
  | Turrets | 63% → 58% | 56% → 52% | 56% → 54% | 51% → 46% | 55% → 53% | 64% → 57% | 71% → 69% | 64% → 62% | 54% → 52% |

  - The new items take 9%, 7%, 4% and 3% of rolls at Luck 1, 10, 10K and 1B.
  - Making the low tiers rarer didn't help: the roll rule gives most of the share to whatever sits just above your Luck.
  - `python3 tools/balance/roll_share.py <dump> --world Grasslands` reads 63/53/55/64% → 60/50/54/62% at Luck 1, 10, 10K and 1B. The tool compares the world's name with the items' world number, so it leaves every world exclusive out; it is otherwise the same rule.
- **Not built:** a DEBUG kit command. `GiveItem` by id covers it (see check 3).

## For docs/TESTING.md
```
### Axe arches, lightning fences, flame braziers (2026-12-16)
1. Press Play, PLAY SOLO. ODDS in Grasslands lists 145 items; the Index has 196.
2. DEBUG SetWave 20, START WAVE. From the client command bar: `for _, id in ipairs({ "ChoppingArch", "CopperCoilFence", "IronFireBowl" }) do game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", id) task.wait(0.35) end` (rarer ones: IronPendulumGate, StormPylons, CinderCleaverArch, AuroraPylons, DragonfireBrazier, TwinMoonArch, StarcurrentFence, EternalPendulum, EverflameBrazier).
3. Axe arch: place it across a road so the road runs through the opening. The blade swings side to side; monsters walking under it are chopped as the head passes (sparks, a chop, orange numbers). Every 5 s the Output prints `[StructureEffectService] Chopping Arch (Uncommon) of <you>: X damage/s to N monsters, K kills in 5 s`. Monsters walk through the opening and only attack a leg they walk into. Twin Moon Arch and Eternal Pendulum have two blades a quarter swing apart.
4. Lightning fence: place it across a road. Arcs crackle between the pylons; a monster crossing gets a bolt that jumps on to a monster near it. Starcurrent Fence: 3 jumps, and fliers crossing at arc height are zapped.
5. Flame brazier: place it beside a road (the preview shows its reach). When a monster comes in reach it erupts and a ring of fire runs out over the ground, burning each monster it reaches once. Dragonfire Brazier and rarer send a second, weaker ring. No monster in reach, no burst.
6. Bag card: PER CHOP / PER ZAP / PER BURST; the tag shows tier, the hit and health; the select card lists the hit, how often and the rest; the Index tooltip says what it does.
```

## For docs/BUILT.md
New entry:
```
- **Axe arches, lightning fences, flame braziers** (2026-12-16, review `docs/design-review/creative-structures/`, D29): 15 structures that hurt monsters by doing something you can see (`Data.Traps`: Kinds "AxeArch", "ShockFence", "Brazier", 5 each, 3 world exclusives). `Util.TrapRules` (ItemCatalog hook): sizes by tier from `GameConfig.Traps`, `item.Solids` (legs / pylons) or `Round` (brazier), `Stats.Damage` = one hit = DpsFrac x a same-Chance turret's DPS x the time between hits, the swing clock (server time, phase from the PlacedId), the ring clock, card / tooltip texts. `Util.TrapModels` (ItemModels hook): the models; axe blades welded to an anchored "BladeRoot<n>". `StructureEffectService` handlers: chops once a pass per blade, zaps on touching / crossing the line with jumps (fliers too), bursts with rings of fire (2 from Mythic). `StructureFxController`: blades swung with one BulkMoveTo a frame, crackling arc Beams, lightning zaps, pooled rings of flame tongues, 5 sounds. `PlacementService`: footings per solid, `Solids` in the monster solids and `closest`. Items: 88 turrets + 108 structures = 196.
```

## For CLAUDE.md
New decision (D28 is the Barracks; use the next free number if the War Bell / Launch Pad builder took D29):
```
### D29. Axe arches, lightning fences, flame braziers (user request 2026-12-16, review `docs/design-review/creative-structures/`)
- "i just need u to come up with more creative ideas thatn just blocks of buildings": 15 structures that hurt monsters by doing something you can see (`Data.Traps`, tuning `GameConfig.Traps`, 5 per kind from Common or Uncommon up to Cosmic or Infinite; world exclusives: Sunforge Brazier Desert, Aurora Pylons Snow, Cinder Cleaver Arch Volcano). They are structures (Category "Structure"), not the mines D11 removed: "Trap" is only in the code names.
  - **Pendulum axe arch** (Kind "AxeArch"): monsters walk under it; a blade swings across the opening on a server-time clock (no network while it swings) and chops each ground monster the head passes, once a pass, up to `Targets` a pass. Two blades from Mythic. Only the legs are solid.
  - **Lightning fence** (Kind "ShockFence"): two pylons with arcs between them; a monster on the line or crossing it (fliers too) is zapped, again after `Zap` seconds, and the zap jumps on to `Chains` more within 12 studs (x0.7 each). Only the pylons are solid.
  - **Flame brazier** (Kind "Brazier"): when a monster on foot is within reach it bursts; a ring of fire runs out over the ground and burns each monster it reaches once (a second, half ring from Mythic). It doesn't pull monsters in. Its stand is a solid disc.
- One hit = `DpsFrac` (arch 0.8, fence 0.6, brazier 0.3) x the DPS of a turret of the same Chance x the time between hits; mutations and traits count, turret buffs don't. Hits go through `StructureEffectService.Hurt` (source: the owner), so kills pay, D22's stop applies and damage numbers are orange.
- Rarer ones are bigger and stronger (wider openings and gaps, longer reach, faster swings, zaps and bursts, more targets and jumps). They don't snap, stack, carry turrets or shelter; they count toward the structure cap.
- Code: `Util.TrapRules` (shapes, clocks, texts), `Util.TrapModels` (models), `StructureEffectService` and `StructureFxController` sections.
```
Also update:
- D11, "No traps": after "181 since D28: 88 turrets + 93 structures" add "; 196 since D29: 88 turrets + 108 structures".
- D26: after "New effect structures plug in as handlers." add "(D29)".
