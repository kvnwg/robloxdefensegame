# Performance pass (2026-12-15)

User: "also the game is so laggy. can u make it run more optimally"

## How it was measured

- **Setup:** Studio Play, Grasslands, a solo run with 165–250 goblins and hares around the player (an invisible ForceField kept the player alive). Some runs added 3 turrets killing them.
- **Tools:** the script profiler (`ScriptProfilerService`) on the client and the server, plus the `Stats` service for physics, render CPU and GPU times.
- **No fps numbers:** whole-frame times in Studio were not usable. During part of the testing Studio held the play window at exactly 15 fps, even with no monsters at all, which is Studio throttling itself. So the table compares the cost of each piece instead.

## What was slow

1. **Monster animation on the client:** 1.48 s of every 4 s, i.e. ~370 ms a second.
   - Each joint was posed by writing `Motor6D.C0`, which costs 13 µs.
   - `Motor6D.Transform` does the same job for 0.4 µs (measured on one monster with 17 joints).
2. **Too many parts per monster:** about 75 for a Grasslands monster, up to 254 for a voxel boss.
   - The server moves every monster every frame, and that move costs about 1 µs per part.
   - Each part also costs physics and drawing on every client.
3. **Death ragdolls:**
   - 10 at once, each split into ~17 colliding pieces.
   - The pieces joined at a joint overlap and push each other, which is expensive to solve.
   - Result: ~11 ms of client physics a frame while turrets were killing.
4. **Smaller server costs:**
   - A ground raycast per monster per frame.
   - The crowd-spacing pass at 60 Hz.
5. **Lobby:** the museum exhibits, the toy train and the spinning dice were moved part by part every frame.

## What changed

- **Monster kits baked** (`ServerStorage.MapTools.MonsterKitBake`):
  - All visual parts on one bone are merged into one union. Neon parts get their own union, so they keep their glow.
  - The biggest union then replaces its invisible bone.
  - Joints keep their exact positions (C0/C1 rewritten), and names are kept, so clips, procedural animation and ragdolls work unchanged.
  - Result: 9,659 parts over 102 kits → 1,020 (average 95 → 10). A Grasslands goblin went 73 → 18 parts, the voxel golem 195 → 12.
  - The unbaked kits are in `ServerStorage.MonsterKitBackup`.
- **Animation (`EnemyAnimController`):**
  - Joints are posed with `Transform`.
  - Clips play on the 36 nearest monsters (was 60).
  - Procedural rigs update: every tick for the nearest 32, every 2nd tick for the next 64, every 4th for the rest.
  - Squash-and-stretch only on the 16 nearest hoppers.
- **Ragdolls (`EnemyRagdollController`):**
  - At most 6 pieces each (`Fx.Ragdoll.MaxChunks`); small limbs ride on the piece above them.
  - The pieces sit in a `Ragdoll` collision group that doesn't collide with itself, registered by `EnemyService:Init`. They still land on the ground and bump players.
- **Server (`EnemyService`):**
  - Ground height is cached on a 2-stud grid; the cache is cleared at each run start.
  - Crowd spacing runs at 30 Hz, with its push scaled by the time since the last pass.
  - Monsters more than 150 studs from every player move their model every 2nd frame (`GameConfig.Horde.FarMove`); they still walk every frame.
- **Lobby:**
  - The museum exhibits, train cars and dice are welded to one anchored root each on the client, and only the roots are moved.
  - The train stops when the camera is more than 260 studs away.
  - Rarity text on world plaques stops animating past 140 studs.

## Before → after (Studio, desktop PC)

| What | Before | After |
|---|---|---|
| Client: monster animation scripts | 1.48 s per 4 s | ~0.24 s per 4 s |
| Client physics, fight (3 turrets killing a horde) | 8.9–12.4 ms a frame | 3.5–4.3 ms |
| Client physics, crowd of 165 without deaths | not measured | 1.6 ms |
| Client render CPU | 17 ms | 11 ms |
| Server: enemy step per frame | 22.8 ms for 250 monsters; the server fell to ~15 fps | 5.6 ms for 165; a steady 60 fps |
| Server: cost per monster per frame | 0.091 ms | 0.034 ms |
| Lobby client scripts | 0.86 s per 4 s | 0.26 s per 4 s |

## Screenshots

| File | Shows |
|---|---|
| `01-goblin-original-left-baked-right.jpg` | the Goblin unchanged by the bake |
| `02-golem-original-left-baked-right.jpg` | the voxel golem unchanged, glow included |
| `03-originals-front-folded-back.jpg` | Goblin, Troll, golem and dragon; front row original, back row baked and folded |
| `04-goblins-animating.jpg` | goblins swinging in a run, limbs and daggers attached |
| `05-mixed-monsters-animating.jpg` | voxel golem boss, trolls, toads, skeleton archers and bats moving together |
| `06-ragdoll-six-pieces.jpg` | a goblin falling apart into body, head and limbs |
| `07-museum-exhibits.jpg` | museum exhibits turning |
| `08-dice-shop.jpg` | dice spinning |
| `09-lobby-train.jpg` | the train on its track |
| `10-phone-horde.jpg` | a 150-monster horde at iPhone size |

## Still to check

- A real phone after publishing. Studio on a PC can't show phone frame rates.
- The next lever, if a phone still struggles: build the monster visuals only on the clients, so the server moves 2 parts per monster instead of ~20.
