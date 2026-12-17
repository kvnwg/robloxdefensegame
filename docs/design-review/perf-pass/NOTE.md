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

## Second pass: is the lag Studio or the game? (2026-12-17, PC)

User: "is the game only laggy because its in studio? my mouse is so lagging"

### Short answer

Both, but mostly Studio.

- **Studio's part:**
  - **The 15 fps cap.** Roblox holds a game window that isn't the window in front at 15 fps (about a quarter of its frame rate limit). Studio's play window counts too. There is no switch to turn it off.
    - Keep the play window in front while you play.
    - Or raise Esc > Settings > Maximum Frame Rate to 240, which lifts the cap to about 60 when it isn't in front.
    - This session's measurements went from 60 fps to exactly 15 partway through with nothing in the game changing. That is this cap: the MCP's clicks don't bring the window to the front.
  - **The server runs on your PC.** In Studio your PC also runs the game server and the editor. In a 300-monster horde the server spends about 11 ms a frame on its scripts. When the game is live, that runs on Roblox's machines.
- **The game's part** (what a player feels live too) in a 300-monster horde:
  - drawing: about 12 ms of render CPU a frame;
  - scripts: about 8 ms a frame after this pass (9.6 before);
  - physics: about 1.4 ms.

  That is heavy but not a lag spike, and only the biggest hordes come near it. The lobby costs about 3 ms of scripts a frame.

### How it was measured

- **Tools:** the same as the first pass: `ScriptProfilerService` on the client and the server (one after the other: run together, the server's data came back empty), plus `Stats`.
- **Where:** the lobby; then a Grasslands run started from the admin panel at wave 60. God mode was on; 3 Pebble Shooters, a Militia Camp, a Watch Bell and a Dragonfire Brazier stood round the plaza; about 300 monsters were alive after 12 s.
- **Units:** game scripts in ms a frame, with engine calls charged to the script that made them.
- **The 15 fps cap:** from the first horde test on, the play window was held at 14–15 fps. So before and after are compared at that same rate, piece by piece.

### What the profiler showed

New since the first pass, and costing real time:

1. **Label shines (`UIKit` auto-scan):** to find the ~70 labels on screen, the scan checked 80 of the ~1,600 labels in the gui every frame (each with a walk up its parents). That cost 1.6 ms a frame, for one shine every 0.9 s.
2. **Rarity text (`RarityText`):** every 0.3 s it walked every tier label's parents twice, also for labels in closed menus. That cost 0.77 ms a frame.
3. **Lobby animations:** these moved every frame, on screen or not:
   - museum exhibits and their colour lights: 1.0 ms a frame at 15 fps;
   - toy train: 0.8 ms;
   - spinning dice: 0.44 ms.
4. **Monster animation (`EnemyAnimController`):** 3.2 ms a frame for 300 monsters. This is the biggest piece, but it was already budgeted by the first pass (the nearest monsters update often, far ones every 4th tick). In its loop:
   - two `Parent` reads per monster per frame cost 0.4 ms;
   - a new table per monster per frame;
   - monsters behind the camera still updated like those in front.

Also measured, and unchanged since the first pass: the server's monster step costs 0.032 ms per monster (the first pass measured 0.034). Gold piles, soldiers, structure effects and hit flashes each cost under 0.4 ms a frame on the client.

### What changed

- **Label shines (`UIKit`):** a full pass over the labels takes `Data.UI` `LabelMotion.Auto.ScanSeconds` (3 s) at any frame rate. Whether a label's parents let it show is worked out once per parent per frame and shared by its siblings.
- **Rarity text (`RarityText`):** the scale walk runs only for labels on screen. Checks are spread over 0.25–0.35 s so they don't all land on one frame.
- **Monster animation (`EnemyAnimController`):**
  - Monsters outside the camera's view (with 15° and their size to spare) rank after every monster in view and update every 8th tick. They catch up the moment they come into view.
  - The fallback `Parent` check runs on a slow rotation; `ChildRemoved` still drops monsters at once.
  - The per-tick lists and entries are reused.
- **Lobby (`LobbyMuseum`, `LobbyTrain`, `LobbyDiceShop`):**
  - The exhibits, train and dice move only while they are in the camera's view.
  - How often depends on distance: every frame within 50 studs, every 3rd frame within 100, every 4th farther.
  - The museum's slow colour cycle updates every 3rd frame.
  - The camera's view is worked out once a frame.

### Before → after (Studio, this PC, all at the 15 fps cap)

| What (client, ms a frame) | Before | After |
|---|---|---|
| Horde, all game scripts, facing the horde | 9.6 | 7.8 |
| Label shines (`UIKit`) | 1.6 | 0.34 |
| Rarity text | 0.77 | 0.29–0.47 |
| Monster animation, facing the horde | 3.2–3.8 | 3.1 |
| Monster animation, horde behind the camera | 3.1 | 2.2 |
| Lobby, all game scripts | 4.4 | 3.0–3.6 |
| Lobby museum | 1.0 | 0.13–0.26 |
| Lobby train | 0.81 | 0.07–0.13 |
| Lobby dice (most are in view from the spawn) | 0.44 | 0.26–0.49 |

Ranges are separate runs. Facing the horde, monster animation depends on how many monsters stand near the camera.

Checked after the change, in Studio:
- Label shines still fire: 14 in 12 s in the lobby.
- The train and the museum exhibits move while looked at and rest while not.
- Near monsters in view change pose on 81% of frames.
- No errors or warnings in the Output.

### Compare it yourself (2 minutes, Studio on your PC)

My tools can't open a second place without closing yours, so this one is yours:

1. File > New > Baseplate. It opens in its own tab, and Roll a Defense stays open.
2. Press Play, then Shift+F5 in the play window: the summary in the corner shows the frame rate.
3. Click another window: the frame rate drops to 15. Click back: it comes back.
4. Do the same in Roll a Defense: in the lobby, then in a horde (ADMIN > PLAY > Grasslands, wave 60).
5. If the Baseplate is smooth and the horde isn't, that is the game's part above. If both feel slow while Studio is in front, it's the PC with Studio (try the live game after publishing).
