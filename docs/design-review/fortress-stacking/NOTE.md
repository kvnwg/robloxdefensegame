# Fortress stacking: Studio check (2026-12-17, PC)

Studio playtests of the BRIEF's checks 1-8, solo Grasslands, desktop (1450 × 772) and phone (iPhone 17 Pro in
the device emulator, landscape). Shots from a camera locked on the stack (the player's own camera follows the
player and would hide most of it), so they look down a bit more than play does. The light changes between shots
because the day/night cycle runs.

## The checks

| # | What | Result | Shot |
|---|---|---|---|
| 1.1 | Granite Keep (Epic) on Moonstone Hall (Mythic) | Pass. The ghost sits on the deck with the towers shown cut down, "Good spot!". Placed: `MoonstoneHall: rooms 1,2,3,4,5,6 cut down to the deck`; report `GraniteKeep floor 9.0 top 17.0 \| on MoonstoneHall \| blocks monsters: false` | `01-preview-desktop`, `01-epic-on-mythic-desktop`, `-phone` |
| 1.2 | Eternity Citadel on Eternity Citadel (Infinite) | Pass. `rooms 1..9 cut down`; the upper one at floor 12, top 24 (deck) | `02-infinite-on-infinite-desktop`, `-phone` |
| 1.3 | Wooden Fence on Magma Rampart, then moved over an end tower | Pass. `rooms 2 cut down`, fence floor 9; the move logged `rooms 3 cut down` and `rooms 2 grown back` | `03-fence-on-rampart-desktop`, `-phone`, `03-fence-over-tower-desktop` |
| 1.4 | Sunstone Palace (Legendary) on a Timber Shack | Pass. `SunstonePalace floor 8.0 \| on TimberShack \| blocks monsters: false`, overhanging the shack | `04-palace-on-shack-desktop`, `-phone` |
| 2 | A shack across the Hall's two middle rooms, then each falls | Pass. `rooms 2,5 cut down`; the first hit: `a room of MoonstoneHall fell under 1 stacked piece(s)`, the shack stays up; the second: `TimberShack fell 9.0 studs onto the ground`, health 481 → 373 (22.5%) | `05-room-fell-piece-stays`, `06-last-room-piece-fell` |
| 3 | Break the Hall under Keep + fence + turret | Pass. The turret on the Keep pad under the fence was refused ("A connected structure blocks that slot"); another pad took it. `GraniteKeep fell 9.0 studs onto the ground`, then `WoodenFence fell 9.0 studs onto GraniteKeep`; the Keep `on the ground \| blocks monsters: true \| turrets: 1`; EQUIP BEST still counts the turret | `07-base-broken-stack-fell` |
| 4 | Pick the Keep up | Pass. `rooms 1,2,3,4,5,6 grown back`, towers, flags and banners back. The spring itself wasn't caught in a still | `08-before-pickup`, `08-picked-up-rooms-grow-back` |
| 5 | A turret on a corner tower; the shack stacked 3 studs toward it, then picked up | Pass. `rooms 2,3,5,6 cut down`, the turret went from y 14.5 to 11.5 with its tower; picked up: `rooms 2,3,5,6 grown back`, turret back at 14.5 | `09-turret-slid-down`, `09-turret-back-up` |
| 6 | Monsters at a Palace stacked on a Shack, player inside | Pass. 25 Thistle Walkers crowded under the overhang and hit the shack only (481 → 428 → ...), the palace stayed at 1,233,700. When the shack went: `SunstonePalace fell 8.0 studs onto the ground` (986,334 left, -20%), the player was moved out to the front (z 34.4), report `blocks monsters: true` | `10-monsters-under-palace`, `10-palace-fell-blocks-monsters` |
| 7 | Checkpoint at wave 25 | Pass. Hall + Keep + fence + turret; "Checkpoint saved at wave 25"; Kill me, CONTINUE: the Hall came back already cut down (the restore logged `GraniteKeep: rooms 1 cut down`, `MoonstoneHall: rooms 1..6 cut down`; nothing springing up on screen), Stack report the same three lines as before | `11-checkpoint-restored` |
| 8 | Output and speed | Output clean through all of it: only `[Stacking]` lines, no `[FortressFx]`, `[PlaceAssembly]`, warnings or errors. Speed below | |

**Speed (server Heartbeat, Studio, 120 monsters alive, the player's own camera).** Placing an Eternity Citadel
on another: three frames over 50 ms (92, 72 and 98 ms) as the 9 lower rooms are rebuilt and the new citadel is
built, then 16.7 ms on average (25 ms at most) over the next 4 s. Picking it up (9 rooms grow back) gave one
82 ms frame; placing a Citadel on the plain ground gave one 53 ms frame. So stacking costs a short hitch of
about 2 to 3 times a plain fortress placing, once, and nothing after. Measured with Heartbeat times, not the
script profiler. If it shows up in live servers, `rebuildCell` could rebuild a few rooms a frame.

## Round 1: what looked wrong

- **PLACE dropped the Keep on the ground** (`round1-place-button-dropped-keep-on-ground.jpg`). Pointing the Keep
  at the deck showed "Good spot!", but moving the mouse down to the PLACE button dragged the ghost along the
  ground under the pointer, so PLACE put the Keep on the ground in front of the Hall. Not stacking's fault, but it
  makes stacking with the mouse feel broken. Clicking in the world placed it right.
- The Keep's dark skirt band at the deck reads as a plinth. It is the foundation look every stacked piece has;
  it reads fine from the player's height, so it stays.
- The structure tags float a bit high over a stack (the top piece's tag over a 17-31 stud stack).
- After one middle room falls, the shack's front half hangs over rubble (correct by the rules: one room still
  holds it). It looks odd for a moment, then the second fall makes sense of it.
- The thin magenta and red streaks on the ground round the Hall are the Mythic tier's ground effect, not stacking.

## Round 2: the fix

`BuildController`: when the mouse is over a button (PLACE, ROTATE, CANCEL, the GRID toggle, any HUD button), the
ghost goes back to where the pointer last rested for 0.2 s (`REST_SECONDS`) and stays there. ROTATE still
turns it there; the mouse back in the world takes over again. Touch and gamepad are unchanged (they never had the
problem: touch places where you tapped, gamepad aims at the screen centre).

- A first try only held the ghost once the pointer was on the button. That wasn't enough: the way down to PLACE
  crosses the ground in front of the Hall, so the ghost was already off the deck
  (`round2a-hold-on-button-only-ghost-dragged.jpg`).
- With the rested spot: pointer on PLACE, the ghost back on the deck, "Good spot!"
  (`round2-pointer-on-place-ghost-back-on-deck.jpg`); PLACE put the Keep on the deck, report
  `GraniteKeep floor 9.0 top 17.0 (deck) | on MoonstoneHall` (`round2-place-button-keep-on-deck.jpg`).
- ROTATE with the pointer on it turned a Timber Shack 90° at its rested spot
  (`round2-rotate-keeps-rested-spot.jpg`), and a click in the world placed it there (-40, 40, turned 90°).
- Tested with real mouse input (Studio's mouse tool), not scripted placing.

## Left as is / not checked

- The press and spring of the rooms (0.3 s) wasn't caught in a still; the logs show it runs, and it looked right
  in play. Its strength (`Fortress.DeckFx`) is unjudged.
- The tags over a tall stack float high (above).
- The phone shots were placed with the server remote, not by touch (the emulator doesn't turn Studio's clicks
  into taps); touch placing on a deck wasn't tried.
