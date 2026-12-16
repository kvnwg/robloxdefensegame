# Hit flash and stop: put it into Studio and check it (user request 2026-12-16)

For the Claude Code session on the PC. The user, word for word:
> enemies whjen hit should flash white and stop for 0.2 seconds

This is an open line in `docs/FIXES.md`. A cloud session built it in `src/` and tested the logic with Lune (no Studio there). **Nothing here has been seen in Studio yet.** Your job: put it into Studio, run the checks below, save the screenshots and logs in this folder, and move the line to Done with proof.

## What it does

- **The stop (server).** A hit from a turret (or anything with a player as its source) stops the monster for **0.2 s**: it doesn't walk, starts no new swing, and the crowd doesn't push it. Its attack timer waits out the stop, so a swing that was due comes 0.2 s later; it is never lost.
- **Immunity, so a horde under fire still moves.** After a stop ends the monster can't be stopped again for **0.4 s** (bosses **1.2 s**). Under steady fire a monster stands at most 1/3 of the time (bosses 1/7): it walks and swings at least 2/3 as fast as an unhurt one (bosses 6/7).
- **What doesn't stop:** hits with no source (weather, lava and other hazards; none of them hurt monsters today). Kills don't stop either (the monster dies).
- **The flash (each client).** The monster turns white at once (glowing Neon), holds 0.05 s, then eases back over 0.06 s in two steps: about 0.11 s in all. No `Highlight` instances.
  - **At most about 3 flashes a second per monster** (bosses about 2.4). A hit while it is white, or in the short gap after, doesn't start a new flash. So steady fire flickers instead of staying white, and stays within the usual safe limit of 3 flashes a second for flashing lights.
  - **Budget:** at most 6 new flashes a frame (2 with Settings > Performance, and no glow), only monsters on screen within 140 studs of the camera, at most 40 parts each.
- **The flinch (each client).** While the monster stands, its walk holds still (legs mid-step, idle motion paused) and its body rocks back a little, then settles by the end of the stop.
- **Switches and tuning:** everything is in `ReplicatedStorage.Shared.Data.HitReact`. `Enabled = false` turns the stop off; `Flash.Enabled` and `Flinch.Enabled` turn the looks off.

## What changed

| File in `src/` | New? | What it does |
|---|---|---|
| `ReplicatedStorage/Shared/Data/HitReact.lua` | new ModuleScript | All the tuning: stop 0.2 s, immune 0.4 s (bosses 1.2 s, never under 0.1 s), which sources stop (`StopKinds`), the flinch and the flash (colour, Neon, hold, fade, gap, budget). |
| `ReplicatedStorage/Shared/Util/HitReactRules.lua` | new ModuleScript | The rule both sides use: does this source stop (`SourceStops`), the new stop and immunity times (`TryStop`), the most a monster can stand (`StandShare`). No Roblox calls. |
| `ServerScriptService/Services/EnemyService.lua` | changed | `Damage` stops a monster that survives a hit from a turret or a player (`StopUntil`, `ImmuneUntil`) and pushes its attack timer back by the stop. `step` skips a stopped monster (no walk, no swing, no new path; it keeps its place and height). `separate` doesn't push a stopped monster. |
| `ServerScriptService/Services/HitReactDebug.lua` | new ModuleScript | The DEBUG log below. **Not a service:** RunManager requires it only when the command runs, so it does **not** go in Main's ORDER. |
| `ServerScriptService/Services/RunManager.lua` | changed | DEBUG command `WatchHitReact` ("seconds [poke] [boss]"). |
| `StarterPlayer/StarterPlayerScripts/Controllers/EnemyHitReactController.lua` | new ModuleScript | The flash, and the same stop rule run on the same hits (it learns of hits from the monster's `Health` attribute, which the server already sets on every hit: nothing new goes over the network). `Pose(model, now)` tells EnemyAnimController when a monster stands and how far it is rocked back. `Restore(model)` puts a monster's look back at once. |
| `StarterPlayer/StarterPlayerScripts/Controllers/EnemyAnimController.lua` | changed | While a monster stands from a hit: speed, step and idle motion pause (clips hold too), and its Body joint rocks back (`Flinch`). |
| `StarterPlayer/StarterPlayerScripts/Controllers/EnemyRagdollController.lua` | changed | A monster killed mid-flash gets its colours back before it is copied into its ragdoll, so ragdolls are never white. |
| `StarterPlayer/StarterPlayerScripts/Controllers/DebugController.lua` | changed | Buttons **Hit stop log**, **Hit stop poke**, **Hit stop boss**. |

## Put into Studio

1. Back up anything in Studio that is not in git yet (export, regenerate `tools/studio_manifest.txt`, `python tools/verify_export.py`, commit). Then pull the branch with this work.
2. **Create 4 ModuleScripts** and paste their source from `src/`:
   - `ReplicatedStorage.Shared.Data.HitReact`
   - `ReplicatedStorage.Shared.Util.HitReactRules`
   - `ServerScriptService.Services.HitReactDebug`
   - `StarterPlayer.StarterPlayerScripts.Controllers.EnemyHitReactController` (ClientMain starts it like every controller)
3. **Replace the source** of the 5 changed scripts in the table (EnemyService, RunManager, EnemyAnimController, EnemyRagdollController, DebugController).
4. **Debug buttons:** in `StarterGui.DebugPanel.Buttons`, duplicate an existing button 3 times. Name them `Btn_Hit stop log`, `Btn_Hit stop poke` and `Btn_Hit stop boss`, and set their Text to "Hit stop log", "Hit stop poke" and "Hit stop boss".
5. Regenerate `tools/studio_manifest.txt` and run `python tools/verify_export.py`: no MISMATCH, MISSING or extra lines.
6. Play once: the Output has no red, and no `[ClientMain] failed` / `[DebugController] no button` warnings.

## Checks

Proof for the fix list: the logs and screenshots below, saved in `docs/design-review/hit-react/` (write what each showed in `STUDIO.md` there). Screenshots at **desktop size and phone size** (Test > Device > iPhone).

### 1. A hit stops the monster for 0.2 s (the log the fix list asks for)

1. Press Play, PLAY SOLO (Grasslands), START WAVE 1. Stand on the plaza and wait until monsters walk in, about 30 studs away.
2. DEBUG > **Hit stop poke**. It watches the nearest monster at least 15 studs from you for 3 s and hits it every 0.1 s with a tiny hit from you (like steady turret fire). The Output shows one line a frame, for example:
   ```
   [HitReact]  0.033  speed   0.00  STOP    hp 40/40  <- hit: stopped for 0.200 s, then immune 0.400 s
   [HitReact]  0.050  speed   0.00  STOP    hp 40/40
   ...
   [HitReact]  0.217  speed  10.00  IMMUNE  hp 40/40
   ```
   then a summary.
3. **Expect:**
   - Each stop: about 12 lines at `speed 0.00` (0.2 s at 60 fps), then the monster's own speed (the first line of the log says it) in IMMUNE lines.
   - The summary's stood times are all **0.183–0.217 s** (0.2 s is 11 or 12 frames).
   - "walked X studs/s between stops (its speed Y)" with X about Y. X can be up to twice Y while the monster is more than 100 studs from every player (Rush, D11), and lower while a Frost turret slows it.
   - Lines marked ATTACK mean the monster stands at a target (you or a structure), so its speed is 0 anyway: watch one that is still walking in.
   - "standing about 27–34% ... (the rule allows at most 33%)". Below 33% because the next poke comes up to 0.1 s after the immunity ends.
   - One line at the start or end of a stop may show STOP with a speed, or IMMUNE at 0: Roblox doesn't promise which Heartbeat handler runs first.
4. Save the Output (from the "watching" line to the summary) as `log-poke.txt`.
5. DEBUG > **Hit stop log** while a turret of yours shoots monsters walking in (place one with EQUIP BEST and drag it out first): the same pattern, from real turret hits. The watched monster (the nearest one at least 15 studs away) may not be the one the turret shoots: repeat until the log shows stops. Save as `log-turret.txt`. Without hits it shows WALK at the monster's speed the whole time.

### 2. Bosses stop less

DEBUG > **Next boss**, START the wave, wait for the boss to walk in, then DEBUG > **Hit stop boss** (4 s). Expect: stops of 0.2 s with 1.2 s of walking between them, "standing about 11–15% ... (the rule allows at most 14%)". Save as `log-boss.txt`.

### 3. The white flash (screenshots the fix list asks for)

1. Place 2–3 turrets and let a big wave come in (DEBUG > **+5 waves** a few times for a bigger horde). Monsters flash white as they are hit.
2. Screenshot a horde under fire with several monsters white, at desktop and phone size: `flash-desktop.png`, `flash-phone.png`.
   - A flash lasts 0.11 s, so take several shots. If none catches it, set `Flash.HoldSeconds = 0.6` in `Data.HitReact` before pressing Play for the stills, say so in `STUDIO.md`, and set it back to 0.05.
3. Look closely and write an honest critique in `STUDIO.md`:
   - Does the white read clearly in daylight and at night (DEBUG > Toggle night), and against the snow in Snow (DEBUG > Unlock worlds)?
   - Does the Neon glow blow out with the bloom? Try `Flash.Material = false` (plain white, no glow) and compare: `flash-neon.png` and `flash-plain.png`. Keep the one that reads better and costs less (check 6).
   - Does steady fire flicker pleasantly or feel like strobing? Tune `Flash.Gap` (keep each monster at 3 flashes a second or fewer: Gap 0.23 or more).
   - Baked monsters fade back as one flat colour for two frames before their face colours return. Check it doesn't look like a colour pop. If it does, set `FadeSteps = 0` (white, then straight back).
4. Kill monsters while they flash (a strong turret, or DEBUG > Kill all during heavy fire): **no ragdoll is white**. Screenshot `ragdolls.png`.

### 4. The walk holds and the body rocks back

Watch one monster near the camera under fire (or with **Hit stop poke**): each stop freezes its legs mid-step and tips its body back a little, then it walks on smoothly. Bosses too. Nothing jitters or snaps. If the rock-back is too strong or too weak, tune `Flinch.Pitch` / `Back`. Record a short clip or two screenshots mid-stop: `flinch.png`.

### 5. The game still plays the same way

- **A horde under fire keeps coming:** no wall of frozen monsters at the edge of turret range, and waves still end.
- **No monsters vanish:** the stuck-monster clear-out (D13, silent: monsters just disappear) doesn't happen in normal waves. It counts monsters, not movement, so stops can't trigger it.
- **Monsters still hit you and your structures:** a bit slower under fire, as expected.
- **Flyers:** they stop and flash too (Grasslands Bat Swarm, from wave 8). Ghosts ("Phase") live only in the Haunted Forest, which is COMING SOON; they use the same code, so skip them.
- **Rare-pull CATACLYSM:** frozen monsters stay frozen; hits during it don't break that.

### 6. Cost with a full horde

Late wave with a 300-monster horde and several turrets firing (DEBUG > **+5 waves** until the count is high):
- **Script profiler** (`ScriptProfilerService` from the MCP): EnemyHitReactController (its Heartbeat and the `Health` handlers) should stay under about 0.5 ms a frame.
- **Rendering:** compare Stats `RenderCPUFrameTime` with `Flash.Enabled = true` and `false`, and with `Material = "Neon"` and `false`.
- **If the flash costs more than about 1 ms a frame:** lower `MaxStartsPerFrame` to 4 or switch the glow off. Write the numbers in `STUDIO.md`.
- **Server:** EnemyService's step should cost no more than before (a stopped monster skips most of it).

### 7. Settings > Performance

Turn on Settings > Performance. Monsters still flash, but fewer at once (2 new flashes a frame) and without the glow. The stop and the flinch are unchanged.

## Notes and things to know

- **The balance model (`tools/balance`, D20) doesn't simulate the stop.** Monsters under fire are now slower (up to 1/3 for regular monsters), so defences hold a little better than the model thinks. If the user wants the model to count it, give the model a walk-speed factor of about 0.67 for monsters under fire and re-run it.
- **New ways of hurting monsters must pass a source.** For example the spiked ring on the fix list: `EnemyService:Damage(state, amount, { Player = owner, Kind = "..." })`. A hit with no `Player` and no kind in `StopKinds` doesn't stop the monster on the server. Clients can't see the source, so they would still hold its walk for a moment.
- **Manned turrets** (another line on the fix list) pass the player as the source, so their hits stop monsters too.
- **No new remotes or attributes.** The clients use the `Health` attribute the server already sets on every hit, and run the same rule on it.

## For docs/TESTING.md

```
### Hit flash and stop (2026-12-16)
1. Press Play, PLAY SOLO, START WAVE 1. When monsters walk in, DEBUG > **Hit stop poke**: the Output logs the nearest monster each frame. Each stop shows about 12 lines at speed 0 (0.2 s), then it walks at its own speed while IMMUNE. The summary says each stop stood 0.183–0.217 s and it stood about 27–34% of the time (at most 33%).
2. DEBUG > **Next boss**, start the wave, then **Hit stop boss** when the boss is close: stops of 0.2 s with 1.2 s of walking between them, about 11–15% standing (at most 14%).
3. Place turrets and let a wave walk into them: every monster turns white for a moment when hit (at most about 3 times a second), its legs freeze mid-step and its body tips back a little, then it walks on. The horde still comes on under fire.
4. Kill monsters while they are white: their ragdolls have their own colours.
5. Settings > Performance on: fewer flashes at once and no glow.
```

## For docs/BUILT.md

```
- Hit flash and stop (2026-12-16, review `docs/design-review/hit-react/`): `Data.HitReact` (tuning: StopSeconds 0.2, ImmuneSeconds 0.4, BossImmuneSeconds 1.2, StopKinds, Flinch, Flash) and `Util.HitReactRules` (SourceStops / TryStop / StandShare, shared). `EnemyService:Damage` stops a surviving monster hit by a turret or a player (state `StopUntil`, `ImmuneUntil`; attack timer pushed back by the stop); `step` skips it while stopped, `separate` doesn't push it. Client `EnemyHitReactController`: hits are drops of the model's `Health` attribute; flashes the monster's own parts white (Neon; unions with `UsePartColor`) and fades back, at most `MaxStartsPerFrame` new flashes a frame, on screen within `MaxDistance`, `Gap`/`BossGap` between flashes; runs the same stop rule for `Pose(model, now)`, which `EnemyAnimController` uses to hold the walk and rock the Body joint back; `Restore(model)` is called by `EnemyRagdollController` before the ragdoll copy. DEBUG `WatchHitReact` ("seconds [poke] [boss]", `Services.HitReactDebug`, buttons Hit stop log / poke / boss) logs one monster's speed and stop state each frame and a summary.
```

## For CLAUDE.md

A design decision (the number may need to change if other work added one first):

```
### D22. Hit flash and stop (user request 2026-12-16, review `docs/design-review/hit-react/`)
- "enemies when hit should flash white and stop for 0.2 seconds": every hit from a turret (or anything with a player as its source) stops the monster for `Data.HitReact.StopSeconds` (0.2): no walking, no new swing (its attack timer waits out the stop), and the crowd doesn't push it. Hazards with no source never stop monsters.
- **A horde under fire still moves:** after a stop the monster can't be stopped again for `ImmuneSeconds` (0.4; bosses `BossImmuneSeconds` 1.2). Under steady fire it stands at most 1/3 of the time (bosses 1/7), so it walks and swings at least 2/3 as fast (bosses 6/7). The balance model (D20) doesn't count this.
- **Flash (each client, `EnemyHitReactController`):** the monster's own parts turn white (Neon) for 0.05 s and fade back over 0.06 s; at most about 3 flashes a second per monster (`Flash.Gap`), at most `MaxStartsPerFrame` (6) new flashes a frame, only on screen within 140 studs; no Highlight instances. It doesn't follow the Hit-stop setting (that is the camera freeze on boss hits); Settings > Performance lowers the budget and drops the glow.
- **How clients know:** a drop in the monster's `Health` attribute is a hit; each client runs the same rule (`Util.HitReactRules`) to hold the walk and rock the body back while the monster stands (`EnemyAnimController`). New ways of hurting monsters must pass a source (`Player` or a `StopKinds` kind).
```
