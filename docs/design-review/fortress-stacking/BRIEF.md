# Fortress stacking: put it into Studio and check it (user request 2026-12-16)

For the Claude Code session on the PC. The user, word for word:
> i cant place large fortresses ontop of eacother. but i should be able to

This is an Open line in `docs/FIXES.md`. The cloud session built it in `src/` (not yet in Studio). Your job: put the scripts into Studio, run the checks below, take the screenshots, review them at least twice, and move the line to Done with the proof.

## How it works now

- **The deck.** A fortress (D19) has a deck: the roof height of its plain rooms (`item.Fortress.Deck`, e.g. 9 studs for Moonstone Hall, 12 for Eternity Citadel). Pieces stack on the deck, not on top of the towers.
- **Both ways.** Any structure can stack on a fortress (walls, rooms, platforms, other fortresses), and a fortress can stack on any structure (a small room, another fortress). The build preview and the server pick the same spot (`PlacementRules.Snap`, shared `Util.FortressDeck`). On a fortress the piece snaps to room centres and room sides.
- **Rooms under a piece are cut down.** Every standing room of the fortress under the piece is built again at deck height with a flat roof: no taller storey, no pillar caps, battlements, rails, flags, parapets, banners or crown, so nothing pokes into the piece above. When the piece goes (picked up, sold, moved, destroyed or fallen off), the rooms grow back. Clients see a short press down or spring up with dust and a clunk. The player who placed the piece already saw the rooms cut down in the build preview, so it doesn't play again for them.
- **Room by room.** A piece on a fortress stands while at least one standing room is under it. When a room under it falls, it stays up if another room still holds it. When the last one falls, it falls (D9: straight down, fall damage, players moved out of the way).
- **A stacked fortress falls as a whole,** with its rooms' health, its fallen rooms, its cut-down rooms and its turrets. What stood on it falls onto it again.
- **Turrets.** Roof slots keep working. A slot under a stacked piece refuses turrets ("A connected structure blocks that slot"). A turret on a room that is cut down or grows back slides down or up with the roof.
- **Monsters.** Stacked pieces (fortresses too) don't block monsters on the ground and aren't attacked by them. The fortress underneath blocks them as before.
- **Max height.** `Connect.MaxStackHeight` stays 40: Infinite on Infinite tops out at 31 studs.
- **Passages** (doorways, hatches, ladders) stay off for fortresses.
- **Checkpoints** keep the stacks: the ground first, then up the stacks, then the turrets. Rooms under a piece come back already cut down.

## What changed

| File in `src/` | What changed |
|---|---|
| `ReplicatedStorage/Shared/Util/FortressDeck.lua` | **New ModuleScript.** The deck maths shared by the server and the build preview: a box's footprint in a fortress's frame, how much of a room it covers, the standing rooms under it. |
| `ReplicatedStorage/Shared/Util/ItemCatalog.lua` | `item.Fortress.Deck` (the plain rooms' height). |
| `ReplicatedStorage/Shared/Util/ItemModels.lua` | Fortress rooms are built by `fortressRoom` (same look as before). Model attribute `Deck`. New `ItemModels.FortressCell(item, mutation, index, decked, frame)` builds one room again, cut down or at full height. `buildRoom` builds a cut-down room with a flat roof (cornice flush, no pillar caps or roof trim, no tower parts). The mutation colour wash is its own function, so a rebuilt room gets it too. |
| `ReplicatedStorage/Shared/Util/PlacementRules.lua` | `Snap` stacks on fortresses (deck height, magnets at room centres and sides, only over standing rooms) and lets fortresses stack. `Overlaps(cf, size, ignore, deckY)`: a fortress whose deck is at or below the piece's floor doesn't block it (its rooms under it get cut down). |
| `ReplicatedStorage/Shared/Data/GameConfig.lua` | `Placement.Fortress.DeckFx` (client press and spring), a comment on `MaxStackHeight`. |
| `ServerScriptService/Services/PlacementService.lua` | Decks: which rooms something stands over (`wantedDecks`), rebuilding them (`rebuildCell`, `FlushDecks` one frame after a change), turrets on them moved to the new roof height (`Remount`). Support and landing on a fortress go room by room (`restsOn`, `landingFor`). A falling room lets the pieces on it settle (`CollapseCell`). A falling fortress keeps its cut-down rooms (`Fall`). Restore order for checkpoints. Seams use the standing rooms at their current height. Corner posts only count as doubled side by side at the same height (a stacked piece keeps its own posts; before, an upper room lost its corner posts). Old copies of pieces rebuilt elsewhere get attribute `Replaced`. `StackReport()`. Studio-only Output lines starting with `[Stacking]`. |
| `ServerScriptService/Services/RunManager.lua` | DEBUG `StackKit` (gives every player the test pieces below) and `StackReport` (prints every placed structure). |
| `StarterPlayer/StarterPlayerScripts/Controllers/BuildController.lua` | Deck preview: the ghost sits on the deck and the rooms under it are shown cut down (local copies; the real rooms are hidden for you meanwhile). After placing, the preview stays until the server's rooms arrive. |
| `StarterPlayer/StarterPlayerScripts/Controllers/FortressFxController.lua` | A rebuilt room presses down or springs up from its old height for 0.3 s, with dust and a clunk (and a small haptic on your own). |
| `StarterPlayer/StarterPlayerScripts/Controllers/PlaceAssemblyController.lua` | A turret carried up by a room growing back eases up (`FallDrop` below 0). Parts added to a model while it animates stay hidden until it shows. |
| `StarterPlayer/StarterPlayerScripts/Controllers/TurretTagController.lua` | A structure with another structure stacked on it hides its tag while it is undamaged (the top piece's tag shows); when it is hit, its tag rises above the stack. |
| `StarterPlayer/StarterPlayerScripts/Controllers/TierVfxController.lua` | A rebuilt room's sparkles and light hide under the live tier effects too. |
| `StarterPlayer/StarterPlayerScripts/Controllers/AudioController.lua` | No "pickup" sound when the server rebuilds one of your pieces elsewhere (a fall, a turret carried by a room). |
| `StarterPlayer/StarterPlayerScripts/Controllers/DebugController.lua` | Buttons **Stack kit** and **Stack report**. |

## Put into Studio

1. After the main session merges this and you pull, run `python tools/verify_export.py`. It lists the 13 changed scripts as MISMATCH and the new `FortressDeck.lua` as EXTRA (not in Studio yet). Replace each changed script's source with the file from `src/`.
2. **New ModuleScript:** `ReplicatedStorage.Shared.Util.FortressDeck` with the source of `src/ReplicatedStorage/Shared/Util/FortressDeck.lua`.
3. **Two debug buttons:** in `StarterGui.DebugPanel.Buttons`, copy an existing button twice and name the copies `Btn_Stack kit` and `Btn_Stack report` (Text "Stack kit" and "Stack report"). Without them the Output warns "no button Btn_Stack kit". You can also fire them from the client command bar: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("StackKit")` and `("StackReport")`.
4. Play once and fix anything red in the Output before the checks.

## Checks

Start a solo Grasslands run and press **Stack kit**. Your bag gets: Moonstone Hall (Mythic room fortress, 3 × 2 rooms, 39 × 26, towers 12 high, deck 9), Granite Keep (Epic room fortress, 2 × 2, 22 × 22, 8 high), 2 Eternity Citadels (Infinite room fortress, 3 × 3, 51 × 51, keep 19, towers 16, deck 12), Magma Rampart (Legendary wall fortress, 3 rooms in a row, towers 12 at both ends, deck 9), Wooden Fence (Common wall), Sunstone Palace (Legendary room fortress, 2 × 2, 24 × 24, 9 high), Timber Shack (Common room, 12 × 12 × 8) and a Pebble Shooter. The structure cap is 3, so pick pieces up between checks (press Stack kit again for fresh ones).

Rooms are numbered from the front row: Moonstone Hall 1–3 front (1 and 3 are towers, 2 is the middle room), 4–6 back (4 and 6 towers, 5 middle). Eternity Citadel 1–9 (1, 3, 7, 9 towers, 5 the keep). Watch the Output for `[Stacking]` lines and press **Stack report** after each step: it prints one line per structure (floor, top or deck, what holds it up, whether it blocks monsters, rooms cut down, rooms fallen, turrets, health).

Screenshots go in `docs/design-review/fortress-stacking/`, from the player's real camera, at desktop size and at phone size (Test > Device, an iPhone). Write a short `NOTE.md` there with what each shows and an honest critique: what looks cheap, wrong or broken (gaps or z-fighting at the deck, rooms poking through, floating pieces, tags piling up, the press too strong or too weak). Fix and shoot again: at least 2 review rounds (`round1-...`, `round2-...`, final without a prefix).

### 1. The four stacks (visual)

1. **Epic on Mythic.** Place Moonstone Hall. Take Granite Keep and point at the middle of the Hall's roof: the ghost sits on the deck (9 up), the towers under it show cut down, "Good spot!". Place it. The Keep stands on the Hall, all four towers are cut down to the deck, the middle rooms lose their roof trim, nothing pokes into the Keep. Output: `[Stacking] MoonstoneHall: rooms 1,2,3,4,5,6 cut down to the deck`. Stack report: GraniteKeep `floor 9.0 ... on MoonstoneHall | blocks monsters: false`. Shots: `01-epic-on-mythic-desktop.jpg`, `01-epic-on-mythic-phone.jpg`, plus the build preview before placing: `01-preview-desktop.jpg`.
2. **Infinite on Infinite.** Place an Eternity Citadel and the second one centred on it. The upper one stands on the deck at 12, the lower keep and towers are cut down, its top is 31 studs up. Output: `EternityCitadel: rooms 1,2,3,4,5,6,7,8,9 cut down to the deck`. Shots: `02-infinite-on-infinite-desktop.jpg`, `-phone.jpg`.
3. **Common wall on a Legendary wall fortress.** Place Magma Rampart, then the Wooden Fence on its middle room: `MagmaRampart: rooms 2 cut down to the deck` (same height, flat roof). MOVE the fence onto an end tower: that tower is pressed down to 9 and the middle room gets its trim back (`rooms 1 cut down`, `rooms 2 grown back`, or 3 for the other end). Shots: `03-fence-on-rampart-desktop.jpg`, `-phone.jpg`, `03-fence-over-tower-desktop.jpg`.
4. **Legendary fortress on a Common room.** Place the Timber Shack, then Sunstone Palace on it: the 24-stud palace stands on the 12-stud shack's roof at 8, overhanging it. Stack report: SunstonePalace `on TimberShack | blocks monsters: false`. Shots: `04-palace-on-shack-desktop.jpg`, `-phone.jpg`.

### 2. Room by room

1. Moonstone Hall, and the Timber Shack stacked on its middle (point at the Hall's centre): it stands across the two middle rooms. Output: `MoonstoneHall: rooms 2,5 cut down to the deck`; the towers stay full height.
2. Stand on the ground in front of the middle door of one long side and press **Hit structure 30%** once. That middle room crumbles ("A room of your Moonstone Hall fell! 5 of 6 left"), Output `a room of MoonstoneHall fell under 1 stacked piece(s)`, and **the shack stays up** on the other middle room. Stack report: the Hall shows `rooms fallen: 2` (or 5), the shack still `on MoonstoneHall`. Shot: `05-room-fell-piece-stays.jpg`.
3. Walk round to the other long side and press it again in front of the other middle door. That room falls and **the shack drops** about 9 studs to the ground between the towers, with a thud: `TimberShack fell 9.0 studs onto the ground` (on uneven ground the numbers in these lines differ a little). It lost about 22% of its health (9 studs × 2.5%). Shot: `06-last-room-piece-fell.jpg`.

### 3. Break the base: everything above falls

1. Moonstone Hall, Granite Keep centred on it, the Wooden Fence across the middle of one of the Keep's rooms, and the Pebble Shooter on another Keep room's roof pad (build mode). The pad the fence covers refuses the turret ("A connected structure blocks that slot").
2. Stand on the ground beside the Hall (closer to it than to the Keep) and press **Break structure**. The Hall is gone ("was toppled!"). The Keep drops 9 studs to the ground with its turret still on it, and the fence lands on the Keep again. Output: `GraniteKeep fell 9.0 studs onto the ground`, then `WoodenFence fell 9.0 studs onto GraniteKeep`. Stack report: the Keep `on the ground | blocks monsters: true | turrets: 1`, the fence `on GraniteKeep`. EQUIP BEST still counts the turret. Shot: `07-base-broken-stack-fell.jpg`.

### 4. Pick up the upper piece: rooms grow back

1. Moonstone Hall with Granite Keep centred on it. Select the Keep and PICK UP. The four towers spring back up with dust and a clunk, the middle rooms get their trim back: `MoonstoneHall: rooms 1,2,3,4,5,6 grown back`. Shot (mid-spring if you can): `08-picked-up-rooms-grow-back.jpg`.

### 5. A turret rides its room down and up

1. Moonstone Hall, the Pebble Shooter on a corner tower's roof pad (room 3).
2. Stack the Timber Shack on the Hall, about 3 studs off centre toward that tower (on the deck it moves in 2-stud steps; within 1.5 studs of a room's centre or side it snaps there): the preview shows the tower cut down and the shack clear of the turret ("Good spot!"; too close and the turret is in the way). Place it. The tower is pressed down from 12 to 9 and the turret slides down 3 studs with it and keeps firing (`MoonstoneHall: rooms 2,3,5,6 cut down to the deck` with the turret on room 3).
3. Pick up the shack: the tower grows back and the turret eases up with it (`rooms 2,3,5,6 grown back`). Shots: `09-turret-slid-down.jpg`, `09-turret-back-up.jpg`.

### 6. Monsters

1. Timber Shack with Sunstone Palace on it. Stand inside the shack (monsters can't get into rooms, D7, so they come for the shack) and START WAVE, or spawn some from the client command bar: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("SpawnEnemy", "ThistleWalker 25")`. The monsters walk under the palace's overhang and attack the shack only; the palace's health bar stays full. Stack report: palace `blocks monsters: false`.
2. When the shack is destroyed, the palace falls 8 studs to the ground (`SunstonePalace fell 8.0 studs onto the ground`) and you are moved out beside it. From then on it blocks monsters like any fortress (Stack report: `blocks monsters: true`). Shot: `10-monsters-under-palace.jpg`.

### 7. Checkpoint

1. Build Moonstone Hall, Granite Keep centred on it, the Wooden Fence on a Keep room and the Pebble Shooter on another Keep room. Press **Stack report** and keep the lines.
2. Jump to wave 25 from the client command bar: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("SetWave", 25)` (or DEBUG **+5 waves** / **+1 wave** until wave 25 starts). Then press **Kill all** until the wave ends (monsters keep spawning for a while): "Checkpoint saved at wave 25".
3. DEBUG **Kill me**, then CONTINUE FROM WAVE 25. The stack is back at once: the Hall's towers already cut down under the Keep (no towers poking through, nothing springing up), the fence on the Keep, the turret on its room.
4. **Stack report** again: the same lines as in step 1 (health can differ if it was hit). Shot: `11-checkpoint-restored.jpg`.

### 8. Output and speed

- The Output stays clean through all of the above (no red, no `[FortressFx]` or `[PlaceAssembly]` warnings).
- Cutting rooms down or growing them back only happens when a stack changes. It costs about what placing a fortress costs (each rebuilt room is one room's parts, about 70 for an Infinite room). With a horde on screen, check in the script profiler that placing a piece on an Infinite Citadel gives one short spike and nothing after.

## For docs/TESTING.md

### Fortress stacking (2026-12-16)
1. Start a solo Grasslands run and press DEBUG **Stack kit** (needs the buttons `Btn_Stack kit` and `Btn_Stack report`, or fire `DebugRequest("StackKit")` from the client command bar). The structure cap is 3: pick pieces up between steps.
2. Place Moonstone Hall, then point Granite Keep at the middle of its roof: the ghost sits on the deck and the four towers show cut down. Place it: the Keep stands on the Hall and the towers under it are pressed down to the deck. **Stack report** prints one line per structure.
3. Pick the Keep up: the towers spring back up with dust and a clunk.
4. Place an Eternity Citadel and another centred on it: the top one stands at 12 studs, the keep and towers under it are cut down.
5. Stack a Timber Shack across the Hall's two middle rooms. In front of one middle door press **Hit structure 30%**: that room falls and the shack stays up. Do the same on the other side: the shack drops to the ground.
6. Hall, Keep on it, Wooden Fence on the Keep, Pebble Shooter on a Keep room. Beside the Hall press **Break structure**: the Keep falls with its turret and the fence lands on it again.
7. A Pebble Shooter on a Hall tower, then the shack on the Hall a little toward it: the tower is cut down and the turret slides down with it. Pick the shack up: both come back up.
8. Sunstone Palace on a Timber Shack. Stand inside the shack and START WAVE: monsters walk under the palace and only hit the shack. When the shack goes, the palace falls and blocks them.
9. Build a stack before wave 25, let the checkpoint save, Kill me, CONTINUE: the stack comes back the same (Stack report before and after).

## For docs/BUILT.md

- **Fortress stacking** (user request 2026-12-16, review `docs/design-review/fortress-stacking/`): fortresses carry stacked pieces on their deck (`item.Fortress.Deck`, model attribute `Deck`: the plain rooms' roof height) and stack on anything themselves. Shared `Util.FortressDeck` (RectIn, Overlap, Of, Under, Covered) keeps `PlacementRules.Snap` (deck height, room-centre and room-side magnets, only over standing rooms) and the server the same; `PlacementRules.Overlaps(..., deckY)` lets a fortress whose deck is at or under the piece's floor through. `PlacementService` DECKS: `wantedDecks` (any structure whose floor is between the deck and a standing room's roof, over that room), `queueDecks` → `FlushDecks` one frame later, `rebuildCell` (`ItemModels.FortressCell`, `c.Deck`, model attribute `Decked`, folder attributes `DeckAt` / `DeckFrom`, the room's roof slot moves), `Remount` (turrets on a changed room, `FallDrop` below 0 = up). Support and landing go room by room (`onDeck`, `restsOn`, `landingFor`); `CollapseCell` settles the pieces on a falling room; `Fall` keeps a fortress's cut-down rooms (`result.Decks`) and marks the old copy `Leaving`; `Restore` restores up the stacks and cuts rooms down before the turrets. Seams use standing rooms at their current height; posts only double side by side at the same height. Clients: `BuildController` deck preview (and hand-off after placing, local attributes `DeckSeen` / `DeckSeenAt`), `FortressFxController` press and spring (`Fortress.DeckFx`), `PlaceAssemblyController` rise, `TurretTagController` (a structure carrying a structure hides its tag while undamaged), `TierVfxController` (rebuilt rooms' baked decor), `AudioController` (`Replaced`: no pickup sound). DEBUG `StackKit`, `StackReport` (`PlacementService:StackReport`); Studio Output lines `[Stacking]`.

## For CLAUDE.md

**D19, replace the "Rules:" line with:**
- **Rules:** fortresses stack like other pieces (user request 2026-12-16, "i cant place large fortresses ontop of eacother. but i should be able to"; review `docs/design-review/fortress-stacking/`): a fortress carries pieces on its deck (the plain rooms' roof, `item.Fortress.Deck`) and stands on anything itself, within `Connect.MaxStackHeight` (Infinite on Infinite tops out at 31). Its rooms under a piece are built again cut down to the deck with a flat roof (`ItemModels.FortressCell`) and grow back when the piece goes; turrets on those rooms slide down or up with them, and a slot under a piece refuses turrets. A piece on a fortress stands while a standing room is under it and falls when the last one falls; a stacked fortress falls as a whole with its rooms' health. They get no wall slots (one roof slot per room); they shelter like rooms (`ShelterService`); `refreshPassages` leaves them alone.

**D9, Stacking:** after "pointing inside a placed structure's footprint puts the piece on top of it", add: "(on a fortress: on its deck, over at least one standing room, D19)".

**D9, Seams:** after "the later of two pieces drops a post that doubles its neighbour's (`obj.Order`)", add: "(side by side at the same height only: a stacked piece keeps its own posts)".
