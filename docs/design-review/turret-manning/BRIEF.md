# Turret manning (2026-12-16)

The user's words (each is a line in `docs/FIXES.md`):
> u should be able to press e on a turret to man that turret. and press e to dismount

> when manning -ur automatically and only in first person, u shoot 1.5x faster and do 1.5x more damage

> make sure taht's written as a buffer somewhere on the screen that makes sense

Built in `src/` by a builder with no Studio. **Nothing here has been seen in Studio yet**: the checks below are still
to do, with screenshots. Done outside Studio: every changed file parses (Lune), a scope check finds no unknown names,
and a Lune unit test of `Util.ManningAim` passes (37 cases: aim assist, the ground, range clamp, reach to roofs, eye
height for R6 and R15). A test merge of this branch into `claude/practical-archimedes-kd7my4` (at `dca5a17`) had no
conflicts, and the merged files parse.

## How it plays
- **Getting on.** Next to one of your own placed turrets (on the ground, on a roof or on a wall) a MAN TURRET card
  shows over it: a gold key cap (E on a keyboard, the X button on a gamepad, a turret icon on phones, where the whole
  card is the button) and "1.5x FIRE RATE · 1.5x DAMAGE". A turret on a roof can be manned from the ground beside the
  room: you must be within `Reach` 7 studs of the turret's or its structure's side, and at most 14 studs below or 8
  above its floor. Other players' turrets get no card, and the server refuses them.
- **On the gun.** The camera eases into first person behind the gun (0.22 s) and locks there: no zooming out
  (`CameraMode.LockFirstPerson`). You stand behind the barrel, anchored; your body turns around the gun's axis with
  your aim, so you always stand behind it. Jumping is off. Turret parts right in front of your eye turn see-through
  (only on your screen).
- **Firing.** The turret now fires only while you hold left click (gamepad R2, the FIRE button on phones), at what
  your crosshair is on, **1.5x as often and 1.5x as hard** (`Data.Manning.FireRateMult`, `DamageMult`). It never
  picks its own targets while manned. It turns to your aim at once on your screen and smoothly for everyone else.
- **What a shot hits** (the server decides, `ManningService` pickFor + `TurretService` fire):

  | Role | Manned shot |
  |---|---|
  | Single-target (Gatling, Blaster, Archer, Laser) | the monster on your aim (aim assist below); overkill spills on as usual |
  | Cannon, Rocket, Mortar, Frost (splash) | the blast lands on the monster you aim at, else where your aim meets the ground |
  | Ballista, Sniper (pierce) | the line runs along your aim to the end of the range (Sniper: the blast where you aim) |
  | Beam (aura) | everything in range, as always (you choose when it fires) |
  | Tesla (chain) | the chain starts from the monster you aim at |

  Aim assist: a monster within 3.5° of the crosshair, or 1.5 studs of the aim line (whichever is more), counts as
  aimed at; monsters behind the ground your aim meets don't. Aimed past the turret's range, a blast lands on the
  ground at the range's edge, a pierce line still cuts along your aim to the edge, and a single-target or chain shot
  flies to the edge and hits nothing.
- **On screen** (`Controllers.ManningHud`): a crosshair in the middle (white ticks round a dot, dark outline; gold
  while a monster is on your aim; dimmed with OUT OF RANGE past the range; it kicks on every shot; a hitmarker on
  hits, gold and bigger on kills). Under it the **MANNING** caption: "1.5x FIRE RATE · 1.5x DAMAGE" on a dark pill
  with a gold edge, then the keys (CLICK HOLD TO FIRE, E GET OFF; gamepad images on a gamepad; SPACE / Y START WAVE
  while a break waits for you). After 2.5 s it settles a little smaller and the keys dim. It moves above the
  crosshair when the roll bar or the turret hotbar would be in the way. A **Manning slot in the buff tray** (turret
  icon, gold ring, "1.5x", tooltip "Manning: 1.5x fire rate, 1.5x damage") pops in with the tray's punch when the
  camera locks in.
- **Phones:** FIRE (gold, bottom left, where the left thumb is) fires while held, and dragging on it aims too; drag
  anywhere else to aim as usual. GET OFF sits where the jump button is.
- **Getting off.** E again (gamepad X, GET OFF on phones). It also happens by itself when you die or leave, the turret
  goes (destroyed, sold, picked up, moved, fell, or dropped off a destroyed structure), the run ends, you open build
  mode or photo mode, or something moves you off the gun (a falling stack pushing you out). You are put down beside
  the turret on its floor (behind where you aimed, else to the sides, else in front), clear of other placed things,
  and the camera eases back out to your own zoom.
- Works the same in solo and co-op (it is a run mechanic, not a personal boost). Nothing about manning is saved: a
  continued run starts with nobody on a gun.

## Choices and why
1. **Gamepad X to get on and off:** it is the standard ProximityPrompt button on gamepads, so Roblox players know it,
   and the game uses X only in photo mode, which gets you off first. R2 fires (the shooter standard), the right stick
   aims (the camera). **Y** starts the next wave in a break (free outside photo mode).
2. **Phones:** FIRE mirrors the jump button on the left, so the right thumb keeps aiming; dragging on FIRE also aims,
   so one thumb can do both. GET OFF takes the jump button's spot because jumping is off while manning (which should
   hide the jump button). Sizes: FIRE 104 px, GET OFF at least 70 px or the jump button's size; at the smallest HUD
   scale (0.72) that is 75 px and 50 px, over the 44 px minimum. The MAN TURRET card is 232 x 56 px.
3. **Menus while manning:** you stay on the gun. Some menus open by themselves (the augment pick after a boss), and
   being knocked off by them would be annoying. While a menu is open the mouse is freed (a Modal button; first person
   locks the mouse otherwise), the crosshair and the phone buttons hide, and the turret doesn't fire. When the menu
   closes you are back on the gun with the mouse locked.
4. **Breaks between waves:** with the mouse locked in first person the HUD's START WAVE can't be clicked, so Space
   (gamepad Y) starts the wave while you man a turret, and the key row says so while the break waits for you. Phones
   tap the HUD's button as usual. It sends the same `RunRequest("NextWave")` as the button.
5. **Buff display: both.** The caption under the crosshair is where a first-person player looks, so it is the main
   one. The buff tray slot is where every other buff lives (the potions), so manning reads as a buff there too. The
   tray module is loaded guarded (`pcall`, `WaitForChild("BuffTray", 5)`): without it only the caption shows.
6. **Body turn and step:** the server keeps the gunner anchored at the gun's rest seat; every client turns them around
   the gun's yaw axis with the gun (your own client from your camera, others from the gun's yaw), so the gunner
   always stands behind the barrel. Big guns put the eye high: the gunner then stands on a small step (a plate with a
   rim in the turret's colour on a post, client-side parts in `workspace.ClientFx`) so nobody floats.
7. **Rate:** manned shots stay on TurretService's exact clock (`period / FireRateMult`). The turret loop checks 30
   times a second, so a turret firing more than 20 shots a second on its own can't reach the full 1.5x (no turret
   does without augments).
8. **Server authority:** the client only sends where it aims (eye, direction, about 15 a second on an unreliable
   remote) and whether the trigger is held. The server checks the types, the size and a flood limit, moves an aim
   that doesn't start within 10 studs of the gunner's real eye to that eye, picks what is hit and fires; a trigger
   with no aim update for 1 s counts as let go.

## Not done, or not sure
- Nothing seen in Studio (no screenshots).
- Assumptions to confirm in the checks: turning off the Jumping state hides the phone jump button (TouchJump);
  ProximityPrompt `Style = Custom` with our own BillboardGui card; the client turning its own anchored root part every
  frame while `LockFirstPerson` follows the head; a visible Modal button frees the mouse in `LockFirstPerson`; the
  server's anchor and move of the character arrive before or with the `Manning` attribute (the client waits up to
  2 s for the turret's seat attributes).
- **Question for the user:** gold drops (D21) wait on the ground. While you man a turret you can't walk to them:
  piles within your pickup radius of the gun are collected, others vanish 90 s after their last drop
  (`Data.CoinDrops.LifeSeconds`). Not changed here.
- Phones: the movement thumbstick stays on while manning (it does nothing; you are anchored). If its ring shows under
  FIRE, turn the movement controls off while manning (`PlayerModule:GetControls():Disable()`), minding
  `PullCutscene` and `PhotoModeController`, which turn them off and on too.

## Files
- New: `ReplicatedStorage.Shared.Data.Manning` (all tuning), `ReplicatedStorage.Shared.Util.ManningAim` (shared aim
  and reach maths), `ServerScriptService.Services.ManningService` (getting on and off, aim, checks, DEBUG),
  `StarterPlayer.StarterPlayerScripts.Controllers.ManningController` (prompt, camera, input, aim, the gunner's body
  turn and step, the watchdog), `StarterPlayer.StarterPlayerScripts.Controllers.ManningHud` (crosshair, caption, phone
  buttons, the prompt card).
- Changed: `Services/TurretService.lua`, `Services/RunManager.lua`, `Controllers/TurretAimController.lua`,
  `Controllers/SelectController.lua`, `Controllers/TurretTagController.lua`, `Controllers/WaveCameraController.lua`,
  `Controllers/DebugController.lua`.

## Put into Studio
1. **New ModuleScripts** (copy the code from `src/`):
   - `ReplicatedStorage.Shared.Data.Manning`
   - `ReplicatedStorage.Shared.Util.ManningAim`
   - `ServerScriptService.Services.ManningService`
   - `StarterPlayer.StarterPlayerScripts.Controllers.ManningController`
   - `StarterPlayer.StarterPlayerScripts.Controllers.ManningHud` (it has no `Start`; ClientMain skips that)
2. **Changed scripts.** Copy them from `src/`. Every edit, small enough to apply by hand on a merge:
   - `TurretService`: two header comment lines; after `local turrets = {}` and its blank line, the `manned`, `tally`
     and `shotWatch` locals; after `hit()`, a wrapper that counts a manned shot's hits and kills; `fire()` takes
     `aim, man` (aim replaces `target.Position`; target may be nil for a shot at the ground: the Aura, splash and
     Slow lines are nil-safe and an `elseif not target then` branch before the Spill branch draws only the tracer),
     `if man then dmg *= man.DamageMult end` after `local bossMult`, and it returns `dmg`; in `tickTurrets`:
     `tally = nil`, manned turrets skip unless `Firing` and ignore `NextScan`, `t.Range = range` before
     `local list`, the `enemy, aimAt` pick (`man.Pick` for manned) with `local target = enemy or aimAt`,
     `if man then period /= man.FireRateMult end` before the clock line, and the shot call with the tally and the
     debug watch; new `SetManned`, `Aim`, `RangeOf`, `WatchShots` before `Init`; `manned[obj] = nil` in `OnRemoved`.
   - `TurretAimController`: header lines; in `step()` a manned turret aims at `st.ManAim` with no smoothing; new
     `SetManned`, `PoseNow`, `YawOf`; the Heartbeat loop skips a turret posed by `PoseNow` in the last 0.1 s.
   - `SelectController`: clicks don't select while you man a turret (they fire it).
   - `TurretTagController`: the tag of the turret you man hides (on your screen only).
   - `WaveCameraController`: no wave camera sweep while manning.
   - `RunManager`: DEBUG `ManNearest` and `ManLog` after `SpawnEnemy`.
   - `DebugController`: two actions after `["Toggle night"]`.
3. **Main:** add `"ManningService"` to `ORDER` right after `"CombatService"`. It requires PlacementService and
   TurretService (loaded before it); `Init` makes the remotes and hooks placed turrets and the run state.
4. **Debug buttons** in `StarterGui.DebugPanel.Buttons` (copy an existing button, rename it and set its Text):
   `Btn_Man nearest turret`, `Btn_Man log`.
5. **Buff tray:** uses `Controllers.BuffTray` (from the potion drops builder) when it is there; nothing to do.
6. Made in code, nothing to build: remotes `ManRequest` (RemoteEvent), `ManAim` and `ManShot`
   (UnreliableRemoteEvents); `PlayerGui.ManningUI`; `ManPromptUI` billboards; a `ManPrompt` ProximityPrompt on each of
   your turrets' hitboxes; `workspace.ClientFx.GunnerStep` parts.

## Checks
Run in Studio with the Output open. Screenshots go in this folder (`docs/design-review/turret-manning/`).
1. Play. Output clean; `ReplicatedStorage.Remotes` has `ManRequest`, `ManAim`, `ManShot`.
2. Solo Grasslands run. Place a ground turret and walk up to it: the MAN TURRET card shows over it with the E key cap.
   Walk 8+ studs away: it goes. Place it again elsewhere: the card follows. **Screenshot:** `desktop-prompt.png`.
3. Press **E**: a short whir, the camera eases into first person behind the gun and locks with a clank; the
   crosshair, the MANNING caption and the tray slot (punch) pop in. The mouse wheel and I / O don't zoom out. Player
   attributes `Manning` = the turret's PlacedId and `ManningRange` = its range; the turret model has `MannedBy` = your
   UserId, `ManPivot`, `ManSeat`. Its tag is hidden for you. **Screenshot:** `desktop-manning.png`.
4. Wait for monsters. The turret doesn't fire by itself. Hold left click: it fires where the crosshair is, the
   crosshair kicks, hitmarkers show on hits (gold on kills); the crosshair turns gold on a monster. Let go: it stops.
   With a Cannon or Mortar, aim at the ground: the blast lands there. Aim past the range: the crosshair dims with
   OUT OF RANGE. **Screenshot:** `desktop-firing.png` (gold crosshair and a hitmarker).
5. **Man log** (DEBUG), let a turret fire on its own for about 10 s, man it and hold fire on monsters for about 10 s,
   then press **Man log** again. Output:
   `[Manning] ---- shot log: on its own vs manned (expected x1.5 fire rate, x1.5 damage) ----` and for that turret
   `[Manning] <you>'s <turret> (<rarity> <role>): on its own X shots/s, Y dmg/shot (n shots) | manned ... |
   x1.50 fire rate, x1.50 damage` (fire rate within about 0.05). Do it for a Gatling (fast) and a Mortar (slow).
6. Press **E**: you are put down beside the turret, the camera eases back to your zoom, jumping works, the card comes
   back after a moment.
7. **Roof turret:** place a platform or room, mount a turret on its roof, stand on the ground beside the room: the
   card shows. Get on: you stand on the roof behind the gun. Get off: you land on the roof beside it.
   **Screenshot:** `desktop-roof.png`.
8. **Big gun:** man a Legendary or rarer turret (roll one with **Luck x1M**): you stand on a step if the eye is high,
   the barrel is below the crosshair, nothing blocks the view (parts in front turn see-through).
   **Screenshot:** `desktop-big.png`.
9. **Getting off by itself**, each with a clean Output, your camera mode back and jumping on: press **B** (build
   mode); open photo mode; **Kill me** (the camera comes back after the respawn); man a roof turret and **Break
   structure** the room under it (the turret drops, you are off); a world clear while you are on the gun (`SetWave`
   100 from the command bar, or **+5 waves** to 95 and **Next boss**, then kill the boss while manning): you are off
   when WORLD CLEARED starts. **Man nearest turret** with no turret placed: toast "Place a turret first".
10. **Menus:** man a turret, **Next boss**, kill it: the augment pick opens while you are on the gun; the mouse cursor
    shows and picks a card; the crosshair is hidden and holding click doesn't fire. After the pick the crosshair is
    back and the mouse locked.
11. **Break:** AUTO WAVE off, man a turret after a wave: the key row reads SPACE START WAVE; Space starts the wave.
12. **Gamepad:** X gets on and off, R2 fires, the right stick aims, Y starts the wave in a break; the key row shows
    the gamepad buttons.
13. **Co-op** (Test > Local Server, 2 players, a party run): player 2 sees no card on player 1's turrets. While player
    1 mans a turret, player 2 sees player 1's body turn with the gun, smoothly, and on a step on a big gun. Both can
    man their own turrets at once.
14. **Phone** (Device emulator, a landscape phone such as 844 x 390): the card shows a turret icon; tap it to get on.
    FIRE bottom left, GET OFF where the jump button was (is the jump button hidden?), drag on the screen to aim, hold
    and drag on FIRE to fire and aim. The caption doesn't overlap the roll bar (it moves above the crosshair when it
    would). **Screenshots:** `phone-prompt.png`, `phone-manning.png`.
15. **Two visual rounds** (Design quality bar): after each round write the critique and the fix in `NOTE.md` here.
    Things to look at first: the crosshair on sky, grass and sand; the caption's size on phones; the card next to the
    HUD's other prompts; the step's look; how much the parts in front fade (`Camera.FadeTo`); the thumbstick under
    FIRE on phones (see "Not done, or not sure").
- Warnings that mean something went wrong: `[ManningService] aim:`, `[ManningService] check:`,
  `[ManningService] get off:`.

## For docs/TESTING.md
### Manning a turret (2026-12-16)
1. Solo run, place a turret, walk up to it: a MAN TURRET card with E shows over it (gamepad X; tap it on phones).
   Other players' turrets get none.
2. Press E: first person behind the gun, no zooming out; crosshair, MANNING caption ("1.5x FIRE RATE · 1.5x DAMAGE")
   and a Manning slot in the buff tray.
3. Hold left click (R2, FIRE on phones): it fires where you aim; it doesn't fire on its own. Gold crosshair on a
   monster, hitmarkers on hits.
4. DEBUG **Man log** before and after manning: the Output shows x1.50 fire rate and x1.50 damage for that turret.
5. E (X, GET OFF) gets you off beside the turret. Build mode, photo mode, dying, the turret going and the run ending
   get you off too.
6. A roof turret can be manned from the ground beside its room. In a break, Space (gamepad Y) starts the wave while
   you man a turret. Menus that open while manning free the mouse and stop firing.

## For docs/BUILT.md
- **Turret manning** (2026-12-16, review `docs/design-review/turret-manning/`): `Services.ManningService` (remotes
  `ManRequest` Mount/Dismount, `ManAim` and `ManShot` unreliable; checks own turret, reach with roofs via the host
  structure, nobody else on it, alive, run on; anchors the gunner at the gun's rest seat, `ManPivot`/`ManSeat`/
  `MannedBy` on the turret, `Manning`/`ManningRange` on the player; aim checks; picks the hit per role; gets you off by
  itself; check loop every 0.25 s; DEBUG `ManNearest`, `ManLog`). `TurretService` `SetManned` (fires only while
  `Firing`, at the gunner's aim, `period / FireRateMult`, `dmg * DamageMult`; shots may have no monster), `Aim`,
  `RangeOf`, `WatchShots`. Client `Controllers.ManningController` (the ProximityPrompt `ManPrompt` per own turret,
  camera ease into `LockFirstPerson`, CAS `ManFire` MouseButton1/ButtonR2, `ManGetOff` E/ButtonX, `ManStartWave`
  Space/ButtonY in a break, aim at 15 Hz, see-through parts, the gunners' body turn and step, watchdog) and
  `Controllers.ManningHud` (crosshair, caption, phone FIRE / GET OFF, the prompt card). `TurretAimController`
  `SetManned`/`PoseNow`/`YawOf`. Shared `Util.ManningAim`, tuning `Data.Manning`. The buff shows under the crosshair
  and as a `BuffTray` slot "Manning".

## For CLAUDE.md
### D27. Manning a turret (user requests 2026-12-16, review `docs/design-review/turret-manning/`)
- "u should be able to press e on a turret to man that turret. and press e to dismount", "when manning -ur
  automatically and only in first person, u shoot 1.5x faster and do 1.5x more damage", "make sure taht's written as a
  buffer somewhere on the screen that makes sense".
- **Getting on:** next to one of your own placed turrets (ground, roof or wall; a roof turret from the ground beside
  its room) a MAN TURRET card shows: E, gamepad X, tap on phones. Only your own turrets; one gunner per turret; only
  during a run.
- **On the gun:** first person, locked (no zooming out), behind the barrel; jumping off. The turret fires only while
  you hold left click / R2 / FIRE, at what you aim at (aim assist 3.5°), `Data.Manning.FireRateMult` (1.5) as often
  and `DamageMult` (1.5) as hard; it never picks its own targets. Blasts land where you aim, pierce lines run along
  your aim, Beam still hits everything in range. Solo and co-op alike.
- **The buff on screen:** the MANNING caption under the crosshair ("1.5x FIRE RATE · 1.5x DAMAGE" and the keys) and a
  Manning slot in the buff tray.
- **Menus** keep you on the gun with the mouse freed and no firing; in a break Space (gamepad Y) starts the wave.
- **Getting off:** E / X / GET OFF, or by itself: death, the turret going, the run ending, build or photo mode, being
  moved off the gun. You are put down beside the turret.
