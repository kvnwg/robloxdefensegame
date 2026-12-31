# Turrets in the air (2026-12-19)

User report (cloud chat, 2026-12-19): "there''s three turrets in the skym remove them". Found by the agent sky-turret-hunter
in the cloud session (no Studio there), merged in 5784189. The FIXES line stays open until the PC session has found and
deleted the three in Studio and the TESTING steps "Turrets in the air" pass.

## What it most likely is
The three are probably **models saved in the place**, not turrets the game placed:
- earlier sessions built Edit-mode previews (`docs/design-review/balance/items/NOTE.md`: "previews in Edit ... built with
  `ItemModels.Build` in a row on the plaza"; `TierVfxController.PreviewStatic`; every ArtKit `Preview` defaults to sky
  height, `Vector3.new(0, 300, 4000)`, into `workspace.ArtKitPreview`);
- saved models survive every playtest: `PlacementService:Init` only empties `workspace.Placed`.

No code can remove those: they have to be found in Edit mode and deleted, then the place saved. `sky_list.luau` in this
folder lists every turret-looking model in the Workspace with its height, what is under it and whether the game placed
it; `sky_delete.luau` deletes the paths pasted into it (Edit mode only).

## Real bugs found and fixed
- **Swamp mud left turrets hanging in the air.** `Mechanics/Sinking.lua` moved only a ground structure's own model
  (2.5 studs over about 2 minutes), never the turrets mounted on it or the pieces stacked on it, and never the server's
  records. Roof and wall turrets hung up to 2.5 studs over their sunk roofs, and falls, turret drops and fortress rubble
  worked from the old heights. Now `PlacementService:Sink` moves a sinking structure with everything resting on it,
  records too; a stacked piece goes down only as far as the least of its supports (one also on a platform stays).
  Checkpoints save the spot before the mud (`sunkBy`), so a continued run starts out of the mud as before. Health loss
  is unchanged (stacked pieces still lose health in the mud, as the code always did; the old header said otherwise and
  was corrected).
- **A CATACLYSM's giant item could stay in the sky** on one player's screen: `PullWorldFx.Giant` put it into the world
  before it was fully built, so an error while building left it there with nothing to remove it. It is parented only
  once built now.
- **Side bug: skipping a CATACLYSM played its ending twice** (two flights into the bag button). The skip marked the
  events before `ReturnAt` done, ran the Return, and the Return scheduled at `ReturnAt` fired again on the next step.
  `PullCutscene` now marks `<= ReturnAt` (fixed in the cloud session after the agent's report).

## Ruled out (with the code read)
- Selling, picking up and RECALL ALL: `TakeOff` removes the mounted turrets and then the structure in the same frame;
  `DropTurret` runs deferred and only lands on structures that are still placed and alive, so never on the one just
  taken away; `RecallAll` takes the whole batch off the map first.
- `Fall` rebuilds mounted turrets on the landed piece, `Remount` drops a turret whose slot no longer fits, `Restore`
  sends a turret it can't place back to the bag, `CollapseCell` drops the turrets of a fallen fortress room.
- Client copies: falling copies are destroyed on every exit (`PlaceAssemblyController`), the build ghost is one model,
  roll-slot, bag, hotbar and Index models live in ViewportFrames, tier VFX follow the live hitboxes.
- Only `PlacementService` (spawnPlaced) parents anything into `workspace.Placed`.

## The safety net
`PlacementService:FloatingTurrets(fix)` lists every placed turret with nothing under it (model gone or more than 0.75
studs off its record, host or slot gone, its fortress room fallen, more than 0.75 studs over or under its slot, a ground
turret more than 0.75 studs over the terrain under it) and every model in `workspace.Placed` the server no longer
tracks. With fix (during a run): a turret whose slot is still good is mounted on it again, any other drops like one off
a destroyed structure, an untracked model is removed. It runs with fix at the start of every wave (an Output warning
`[PlacementService] floating check: ...` per find: each one points at a bug path worth chasing) and from ADMIN > TOOLS >
Structures "Floating turrets" (lists only) and "Drop floating turrets" (fixes). It acts on everyone's turrets.

Checked in review (cloud): mounted turrets sit with their hitbox bottom on the slot attachment
(`PlacementRules.SlotPlacement`: `a.WorldCFrame * CFrame.new(0, size.Y / 2, 0)`, every slot upright), a turret inside a
spiked ring stands on the ring's floor, which is the ground or the top of the ring's foundation (a foundation under the
turret reaches the lowest ground), Move respawns the turrets at their new slots and a fortress room cut down to a deck
remounts its turrets: none of these should trip the check.

## Studio steps (PC)
1. Sync the files (brief Part 20).
2. **Edit mode (no playtest):** run `sky_list.luau` (command bar or the MCP's code runner). In Edit mode every
   turret-looking model is saved in the place (real placed turrets exist only during a run). Note the paths marked
   "NOT placed by the game" and the top-level list (`ArtKitPreview`, item-named models, anything high up).
3. If Edit mode shows none: a solo run, `sky_list.luau` on the Server and then on the Client. A placed one that floats:
   ADMIN > TOOLS > "Floating turrets" lists it with the reason, "Drop floating turrets" puts it down. A client-only one
   (in `PullFx`, `AssemblyFx`, `ClientBuild`, `ClientFx` or the lobby museum's `Showcase`): note its path and how it was
   made; it goes away when the playtest stops.
4. Paste the strays' paths into `sky_delete.luau`, run it in Edit mode, run `sky_list.luau` again (none left), and take
   a screenshot of where the three were, before and after.
5. `save_place`, and ask the user to save the place file too (File > Save to File).

## Studio check (PC, 2026-12-31)
**What the user saw:** `sky_list.luau` in Edit mode found `Workspace.IdxPreview` holding 4 turret models that the game
never placed: Tin Can Tosser (0, 400, 0), Gumball Gun (30, 400, 0), Pebble Shooter (60, 400, 0) and Mud Flinger
(90, 400, 0). Their floor was at 397.5, about 397 studs over the plaza, and none had an owner.
- **Where they came from:** a script run from the command bar (an Index preview) left them in the saved place, so
  they showed in every playtest.
- **Removed:** deleted in Edit mode and the place saved (`before-*.jpg`, `after-*.jpg`).
- **Checked again 2026-12-31:** `sky_list` reads "0 turret-looking models in workspace".
- **Left alone:** the only other stray at the top level is "Goblin Raider Test" in the lobby (a monster model, not a
  turret; `lobby-goblin-raider-test.jpg`). It waits for the user's word.

| Step | Result |
|---|---|
| 1 | PASS (Part 19 "falls"): sell, pick up and RECALL ALL each drop every roof turret to the ground; none stays in the air, none goes to the bag. |
| 2 | PASS. Two Stone Keeps stacked, 2 Prism Lancers on the top one: selling the top keep put both onto the lower keep's roof slots (10-stud drop, 20–25% fall damage). With 2 turrets on the top keep and 2 on the bottom keep's wall slots, selling the bottom keep: the top keep fell 10 studs with both Lancers still mounted, and the 2 wall turrets landed on the ground beside it. |
| 3 | PASS. "[Placement] floating turrets: 0 (listed only)". |
| 4 | PASS. A roof turret and a ground turret lifted 20 studs: listed ("its model is 20.0 studs off its spot"); Drop floating turrets: the roof one "mounted on its slot again", the ground one "dropped" (it took fall damage); then 0. |
| 5 | PASS. A lifted turret and START WAVE: one warning, "[PlacementService] floating check: PrismLancer ... mounted on its slot again". At the next wave start no warning, with turrets on a keep's wall slot, inside a spiked ring, on all 4 rooms of a Marble Fortress and beside a wall stacked on a fortress room ("[Stacking] MarbleFortress: rooms 4 cut down to the deck"). |
| 6 | PASS. Swamp, 2 minutes of mud (`step6-swamp-mud-0s.jpg`, `step6-swamp-mud-120s.jpg`): the keeps on the ground sank the full 2.5 studs; all 3 roof turrets stayed flush on their slots (gap 0.000 studs); the stacked keep went down with the keep under it; the keep on the Stilt Platform stayed at its height. Floating turrets: 0. **See "Found" below about its health.** |
| 7 | PASS. The wave-25 checkpoint, the lobby, CONTINUE: everything came back at its first height, the stacked keep on its support, the 3 turrets on their slots (gap 0.000), and each kept its damage (27–28%). Floating turrets: 0. (CONTINUE needs the world unlocked: on a fresh Studio profile the request is refused silently, since toasts are off.) |
| 8 | PASS. A Marble Fortress with a turret on 3 of its 4 rooms: Hit structure 30% felled room 1; its turret moved to the free roof slot of room 2. Floating turrets: 0. |
| 9 | PASS. Two CATACLYSM pulls (Pull 1 in 10K): afterwards `workspace.PullFx` is empty. The second was tapped to skip 0.5 s after the glass shattered: one catch at the bag button (one halo, one core), 8.1 s in instead of 9.3 s (`step9-cataclysm-skip.mp4`, `-frames.jpg`). A tap before the glass breaks doesn't skip. |
| 10 | PASS. Edit mode: `sky_list` finds none. |
| 11 | PASS. No errors on the server or the client. |

**Found** (not changed: a design call for the user):
- **The mud hurts structures on a platform too.** The keep on the Stilt Platform lost 0.4% of its health a second,
  the same as the ones on the ground: 46% after 2 minutes. The design says structures "sink and lose health unless
  built on raised platforms". `Mechanics/Sinking` spares only the platform itself; its comment says "stacked pieces
  too, as before".
- **Swamp structures don't last.** Structures no longer heal (D4). So in Swamp every structure is gone about 4
  minutes after it is placed (250 s at 0.4% a second), between waves too.
