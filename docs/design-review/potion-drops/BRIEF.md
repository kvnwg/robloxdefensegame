# Potion drops, the flash and the buff tray (2026-12-16)

The user's words (each is a line in `docs/FIXES.md`):
> allow for a 0.1% chance for mobs to drop like a quick 60 second luck potion, or a 60 second roll speed potion that
> auto applies

> it should flash in the user's face that that's being applied

> make sure taht's written as a buffer somewhere on the screen that makes sense (manning a turret: that builder shows
> its buff through the buff tray below)

Built in `src/` by a builder with no Studio. **Nothing here has been seen in Studio yet**: the checks below are still
to do, with screenshots.

## What changed

**Drops (server, `Services.RunBuffService`, tuning `Data.PotionDrops`)**
- Every kill (`EnemyService.Died` with killed = true) gives every player in the run their own chance of a drop:
  `Chance` 0.001 (0.1%). One random number per player per kill, nothing else.
- What drops (`Pool`, by weight): half a **Luck potion** (2x Luck), half a **Roll Speed potion** (2x roll speed:
  reveal time x0.5, like the 2x Roll Speed pass). 60 s of real time each (`Seconds`).
- It applies itself at once: no bag, no USE button. Another drop of one you already have adds its 60 s, up to
  `MaxSeconds` (5 minutes). A potion whose timer has less than half a drop of room left (`MinRoomShare`) isn't
  picked; the other one is, or nothing drops.
- **Works in co-op too**, unlike the potions you buy (D5): these are run bonuses. `LuckService:GetLuck` and
  `LuckService:RevealSeconds` multiply by `RunBuffService:Mult` in solo and in co-op.
- Luck and roll speed change at once (the player attributes `Luck` and `RevealSeconds` are synced when a buff starts,
  grows or ends; the auto roller reads LuckService live).
- Buffs end with their timer, or with the run (game over, world clear, back to the lobby). They are never saved, not
  even in a checkpoint.
- For the client: player attribute `RunBuff_Luck` / `RunBuff_RollSpeed` = when it ends
  (`workspace:GetServerTimeNow()`), and the remote `Remotes.PotionDrop` `{ Id, EndsAt, Added, From }` to the player
  who got it (made by the service at start).
- **Log:** every drop prints `[PotionDrops] <name> got a Luck Potion (+60s, 1043 kills since their last drop)`.

**The moment (client, `Controllers.PotionDropController`, tuning `PotionDrops.Moment`)**, only on the screen of the
player who got it, and it never takes input:
1. The bottle pops up out of the monster (a light beam and sparkles in the potion's colour, a chime there).
2. It arcs into you in 0.6–1.0 s (faster when far, `Fly`), with a trail.
3. The flash in your face: a tint over the screen, a glow along the edges (shallower at the top, where the roll slot
   is), the bottle big in the middle with rays and a ring, "LUCK POTION!" / "ROLL SPEED POTION!" and "2x Luck · 60s"
   ("+60s" when it extends a timer, "MAX" when the timer was full), the Power Up sound (it also buzzes on phones and
   gamepads), a small shake. About 0.85 s.
4. The bottle shrinks into its new slot in the buff tray (0.35 s), which pops in.
- While a rare-pull cutscene or its build-up plays, the bottle part is skipped and the flash waits until it ends; a
  cutscene starting during the flash ends the flash at once.
- Two drops close together play one after another; a second drop of a potion whose moment is still on its way only
  adds to the timer.

**Buff tray (`Controllers.BuffTray`, shown in the HUD's bottom-right tray, tuning `Data.UI.Hud.BuffTray`)**
- Any controller can show a buff:
  ```lua
  local BuffTray = require(script.Parent.BuffTray)
  BuffTray.Set(id, { Icon = "<Data.Icons key>" or Image = "<image id>", Color = Color3, Title = "tooltip",
      Text = "1.5x", EndsAt = <server time>|nil })
  BuffTray.Clear(id)
  ```
- A slot is the icon on a dark disc in a ring of the buff's colour (bought potions have no ring). With `EndsAt` it
  shows m:ss under the icon and `Text` as a badge on it, blinks red in the last 10 s and removes itself at 0; without
  it, `Text` sits under the icon. Hover (or long-press on phones) shows `Title`.
- Order from the screen corner: the Luck chain, then run buffs, then the bought potions (in their old order). The
  tray is now a grid: when a row would reach the roll bar or the turret hotbar it wraps upward (2–8 a row), and the
  right column (featured offer, Lucky Spin) makes room.

**DEBUG** (`RunManager` DEBUG, `DebugController`): `Potion drops 100%` (toggles 100% / 0.1%, with a toast), `Drop
Luck potion`, `Drop Speed potion` (as if the nearest monster dropped it; in front of you when there is none; plays even
when the timer is full).

**Files:** new `Data/PotionDrops.lua`, `Services/RunBuffService.lua`, `Controllers/BuffTray.lua`,
`Controllers/PotionDropController.lua`; changed `Services/LuckService.lua`, `Services/RunManager.lua`,
`Data/UI.lua`, `Controllers/HUDController.lua`, `Controllers/DebugController.lua`.

## Put into Studio
1. **New ModuleScripts** (copy the code from `src/`):
   - `ReplicatedStorage.Shared.Data.PotionDrops`
   - `ServerScriptService.Services.RunBuffService`
   - `StarterPlayer.StarterPlayerScripts.Controllers.BuffTray`
   - `StarterPlayer.StarterPlayerScripts.Controllers.PotionDropController`
2. **Changed scripts.** Other builders change some of the same files, so here is every edit, small enough to apply by
   hand on a merge:
   - `LuckService`: one header comment line; `local RunBuffService = require(script.Parent.RunBuffService)` under
     the DataService require; first line of `GetLuck`:
     `runMult = (runMult or 1) * RunBuffService:Mult(player, "LuckMult")`; in `RevealSeconds` after the Speed potion
     line: `mult *= RunBuffService:Mult(player, "RevealMult")`.
   - `RunManager`: DEBUG entries `PotionChance` and `DropPotion` after `LuckBoost`.
   - `DebugController`: three `actions` after `["Luck x1M"]`.
   - `Data.UI`: `Hud.BuffTray` after `Hud.Boosts`.
   - `HUDController`, bottom-right tray only: the tray's UIListLayout became a UIGridLayout from the bottom-right
     corner; LayoutOrders (chain 1, potions 101+); `fitTray`; `BuffTray.Attach(tray, ...)`; `refreshBoosts` calls
     `fitTray()`; `layout()` sets the row length (`trayPerRow`) and counts the tray's rows for the right column;
     `relayout = layout` and a `TurretLimit` hook. Header comment updated.
3. **Main:** add `"RunBuffService"` to `ORDER` right after `"CoinDropService"`. (LuckService requires it, so it loads
   early anyway; `Init` makes `Remotes.PotionDrop` and hooks the kills. It has no top-level service requires, which
   keeps it out of the RunPlayerService → LuckService require loop.)
4. **Debug buttons** in `StarterGui.DebugPanel.Buttons` (copy an existing button, rename it and set its Text):
   `Btn_Potion drops 100%`, `Btn_Drop Luck potion`, `Btn_Drop Speed potion`.
5. Nothing else to build: `workspace.PotionDropFx` and `PlayerGui.PotionFlash` are made by the client.

## Checks
Run in Studio with the Output open. Screenshots go in this folder (`docs/design-review/potion-drops/`).
1. Play. Output clean; `ReplicatedStorage.Remotes.PotionDrop` exists; no `[PotionDrop] Remotes.PotionDrop is
   missing` warning.
2. Solo Grasslands run, wave 1, monsters on the way. Note the roll bar's Luck and the player attributes `Luck` and
   `RevealSeconds`. Press **Drop Luck potion**:
   - the bottle pops out of the nearest monster in green light, arcs into you, the green flash with "LUCK POTION!"
     and "2x Luck · 60s", the Power Up sound, a small shake; the bottle shrinks into a new ringed slot next to the
     corner with "2x" and 1:00 counting down;
   - Output: `[PotionDrops] <you> got a Luck Potion (+60s, N kills since their last drop, debug)`;
   - `RunBuff_Luck` = server time + 60, `Luck` doubled at once (the Luck chip too).
   - **Screenshots:** `desktop-bottle.png` (the bottle flying), `desktop-flash.png` (the flash at its peak),
     `desktop-tray.png` (the slot counting down).
3. Wait it out: the timer blinks red in the last 10 s, the slot shrinks away at 0:00, `RunBuff_Luck` is gone,
   `Luck` is back to what it was.
4. **Drop Speed potion**: blue flash "ROLL SPEED POTION!", `RevealSeconds` halves (1.2 → 0.6 with no Roll Speed
   upgrades). Count auto rolls for 20 s with and without it: about 1.7x as many with it (the 0.25 s pause after each
   reveal stays, as with the 2x Roll Speed pass).
5. Press **Drop Luck potion** twice more: the flashes say "+60s" and the timer adds up; at 5:00 a debug drop says
   "2x Luck · MAX" and adds nothing.
6. **Potion drops 100%** (toast "Potion drops: 100% a kill (debug)"), then fight: kills drop potions for you, one
   moment per potion while its moment is on the way, both timers fill to 5:00, then drops stop (the log stops).
   Press it again: "Potion drops: 0.1% a kill".
7. At 0.1%: play a few waves of a horde (or KillAll a few full waves). The log's "kills since their last drop" should
   average about 1,000 (outside Studio, a Lune test of `RunBuffService` with 200,000 kills gave 195 and 229 drops
   for two players).
8. Rare pull: press **Pull 1K** and right after **Drop Luck potion**: no bottle in the world under the cutscene; the
   flash plays as soon as the cutscene ends and the slot pops in then. Press **Drop Luck potion** and then **Pull
   1K** while it flashes: the flash goes at once and the slot just shows.
9. End the run (Kill me, then let it end, or back to the lobby): the slots go, `RunBuff_*` are gone, `Luck` is back.
   CONTINUE from a checkpoint: no potions carried over.
10. Co-op (Test > Local Server, 2 players, a party run): each player's drop plays only on their own screen; the
    player who got a Luck potion has 2x the co-op preset Luck (other personal boosts are still ignored).
11. **Phone** (Device emulator, a landscape phone such as 844 × 390): the flash card fits between the roll slot and
    the roll bar and doesn't cover the roll slot after the flash; the tray slot sits above the jump button beside the
    Luck chain. With the Luck chain, both drop buffs and two bought potions on, the tray wraps to a second row
    instead of running into the roll bar. **Screenshots:** `phone-flash.png`, `phone-tray.png`.
12. Desktop with many buffs (chain + 2 drops + 5 potions): one row while it fits, no overlap with the hotbar or the
    STRUCTURES button.
13. **Two visual rounds** (Design quality bar): after each round write the critique and the fix in `NOTE.md` here.
    Things to look at first: the tint strength on bright worlds (`Flash.Wash`), the title's gradient over a light
    tint, the badge text at the smallest HUD scale, the bottle's size far away (`Pop.Size`, `MinPixels`), whether the
    ring tells a drop from a bought potion of the same icon.

## For docs/TESTING.md
### Potion drops (2026-12-16)
1. Solo run, wave 1. DEBUG **Drop Luck potion**: a bottle pops out of the nearest monster, flies into you, flashes
   "LUCK POTION!" / "2x Luck · 60s", then counts down in a ringed slot in the bottom-right tray. The Luck chip
   doubles at once and drops back when the timer ends. Output: `[PotionDrops] ... got a Luck Potion (+60s, ...)`.
2. **Drop Speed potion**: "ROLL SPEED POTION!", rolls come faster for 60 s. A second drop of one you have says "+60s"
   and adds to its timer (at most 5:00).
3. **Potion drops 100%**, then fight: kills drop potions until both timers are near 5:00. Press it again for 0.1%:
   the log shows about 1,000 kills between drops.
4. Drop one right after **Pull 1K**: the flash waits for the cutscene. Game over or the lobby clears the buffs.
5. Co-op: drops work in co-op too, only on the screen of the player who got it.

## For docs/BUILT.md
- **Potion drops** (2026-12-16, `docs/design-review/potion-drops/`): `Services.RunBuffService` (run buffs:
  `Give`, `Mult(player, field)`, `EndsAt`, `Clear`, `ClearAll`; listens to `EnemyService.Died`, each run player rolls
  `Data.PotionDrops.Chance` per kill; player attributes `RunBuff_<id>` = end time in server time; remote
  `Remotes.PotionDrop` `{ Id, EndsAt, Added, From }`; cleared at GameOver / Cleared / Idle; not saved; DEBUG
  `PotionChance`, `DropPotion`). `LuckService:GetLuck` and `RevealSeconds` multiply by its `LuckMult` /
  `RevealMult` in solo and co-op. `Controllers.PotionDropController`: the bottle (client-only parts in
  `workspace.PotionDropFx`: a beam, sparkles, a PointLight, a trail, an AlwaysOnTop billboard), the flash
  (`PlayerGui.PotionFlash`, DisplayOrder 28), waits for `PullCutscene` / `CutsceneUp` / RollUI `BuildupUntil`.
  Tuning `Data.PotionDrops` (Pool, Buffs, Moment).
- **Buff tray** (2026-12-16): `Controllers.BuffTray` (`Set`, `Clear`, `Has`, `Hold`, `Reveal`, `Target`, `Attach`)
  fills the HUD's bottom-right tray, now a UIGridLayout from the corner (Luck chain, run buffs, bought potions) that
  wraps upward before the roll bar / turret hotbar (`HUDController` fitTray, layout). Tuning `Data.UI.Hud.BuffTray`.

## For CLAUDE.md
### D22. Potion drops (user request 2026-12-16, review `docs/design-review/potion-drops/`)
- "allow for a 0.1% chance for mobs to drop like a quick 60 second luck potion, or a 60 second roll speed potion that
  auto applies", and "it should flash in the user's face that that's being applied".
- Every kill gives every player in the run their own 0.1% chance (`Data.PotionDrops`): half a Luck potion (2x Luck),
  half a Roll Speed potion (2x roll speed), 60 s of real time, applied at once. Another drop of the same kind adds
  its 60 s, up to 5 minutes. They end with the run and are never saved.
- **Drop buffs work in co-op too, unlike the potions you buy (D5):** they are run bonuses (`RunBuffService`, read by
  `LuckService:GetLuck` and `RevealSeconds`).
- The moment, on that player's screen only: the bottle pops out of the monster, flies into you, flashes in your face
  (name, "2x Luck · 60s", a sound and a buzz) and shrinks into its slot in the buff tray. It waits for a rare-pull
  cutscene.
- **Buff tray:** run buffs (dropped potions, manning a turret) show in the bottom-right tray through
  `Controllers.BuffTray` (`Set(id, spec)` / `Clear(id)`), with a countdown when they have one.
