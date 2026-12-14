# Lobby luxury pass (2026-12-14)

User request: "actually look at what the lobby looks like, compare it to the video, and realize why one looks so luxurious and this looks so cheap". The diagnosis is in `DIAGNOSIS.md` (8 reasons, with comparisons `compare_1/2/3_*.jpg`). This note covers what was changed, each round's critique, and what is still open.

Final comparison, same kind of view (reference on top): `compare_final_arrival.jpg`.

## What changed (the diagnosis, in its order)
1. **Ground:**
   - The paved flagstone disc (3.7K Slate parts, now `ServerStorage.LobbyFloorBackup`) is replaced by smooth **terrain** (`MapTools.LobbyPremium.Ground`).
   - The terrain is a flat plaza ring, soft rolling mounds rising toward the cliffs, and tall frosted grass (`Terrain.GrassLength` 0.5 in the lobby; runs keep 0.45).
   - Curving walkways (Salt material, tinted lavender-grey) lead from the plaza to the spawn, the Dice Shop, the Index, the leaderboards and each pair of portals.
   - Props were re-seated on the new ground, and the 158 part grass tufts are gone (`LobbyTuftsBackup`).
2. **One palette:**
   - A cool moonlit mood: lavender-white grass, lavender paths, cooler ambient, a soft blue tint.
   - Bloom is down from 0.9 / threshold 1.4 to 0.55 / 1.9.
   - Terrain colours switch per mode (`Data.Lobby.Lighting.TerrainColors`); the run maps keep their own.
3. **Materials:**
   - `LobbyPremium.Smooth.Apply` turns every realistic texture in the lobby (Slate, Marble, Basalt, Sandstone, Wood, ...) into SmoothPlastic. That was 2,620 parts, plus 1,560 in the Cove; each keeps the attribute `OrigMaterial`.
   - The Desert mesa and the Volcano mouth had their block colours calmed toward two tones (`Smooth.Calm`), so they read as one mass instead of voxel noise.
4. **Declutter:** the 30 tall lamp posts and 12 straight string lights are gone (kept in `LobbyLampsBackup`).
5. **Warm accents** (`LobbyPremium.Lights`): every path mouth at the plaza has a light gate. Each gate is two slim wooden posts with amber lanterns and a sagging string of coloured bulbs, so the cool meadow gets warm pools of light.
6. **Depth:** the cove's back mountains are now night-blue with soft lavender caps instead of white, so the bright doors and signs pop against a dark backdrop, as in the reference.
7. **Doors** (`LobbyPortals.drawArt`, colours in `Data.Lobby.Portals`):
   - Each door is now a glowing window into its world. The sky fades to a bright horizon glow; the biome shows as layered silhouettes (far ridge, mid motif, near ground), with a path of light leading in and a vignette.
   - Locked doors show a quiet dark pill ("LOCKED / Clear World N") instead of big red text.
8. **Guidance and life** (`LobbyPremium.Meadow`):
   - Glowing cyan chevrons on the spawn walk point to the fountain, and more chevrons start the Dice Shop and Index paths.
   - The meadow flanks get frost-capped boulders, glowing crystal clusters and a flower bush. They are kept low, so the landmarks stay visible from the spawn.

## Rounds
- **r1–r4, ground:**
  - The terrain floor showed lavender patches where a thin top voxel let the material below show through. The surface material now goes 5 voxel layers deep.
  - Paths vanished under the grass at eye level, so they were widened.
  - The Snow material glittered and Ground looked pebbly, so paths use Salt.
  - Grass 0.9 was too tall and too dark teal, so it went to 0.6 with a near-white tint.
- **r5, doors:**
  - The Grasslands (and Haunted) arch had its mortar backing 0.3 studs in front of the door, which hid it completely (`r5_grasslands_door_blocked.jpg`). The mortar now sits behind it (`r5_grasslands_door_glowing.jpg`).
  - The swirl ring was too heavy, so it is thinner and fainter.
- **r6–r7, lights:**
  - The light gates read as stanchions with tiny bulbs (`r6_light_gates.jpg`).
  - Pastel neon washed out to white under bloom (`r7_bulbs_washed_out.jpg`). Bulbs are now saturated colours, lanterns deep amber, and the lanterns are bigger with brighter lights.
- **r8, depth:** the white snow caps of the back mountains competed with everything (`r7_bright_peaks.jpg`), so they were made night-blue.
- **r9–r10, meadow:**
  - The chevrons were too thin to read from the player camera.
  - The mossy boulders sank into the grass as dark blobs (`r9_buried_boulders.jpg`). The chevrons are now 1.5x bigger, and the boulders larger with frosted caps (`r10_frosted_boulders_chevrons.jpg`).
  - The locked Desert door bled red hill shapes past its frame (`r10_desert_red_bleed.jpg`): SurfaceGuis don't clip, so the art now sits in a clipping frame.
- **Phone (iPhone 17 Pro):** at grass 0.6 the tall grass filled most of the phone screen (`r10_phone_tall_grass.jpg`). At 0.5 there is more ground and the big chevron leads the eye (`final_phone_arrival.jpg`).
- **Run round trip:** started a Grasslands run, then game over, then back to the lobby. The lobby terrain survives because `MapService` no longer clears all terrain (it only pastes the run map region), and the frosted look and grass length come back (`final_lobby_after_run.jpg`). No Output errors.

## Finals
`final_arrival.jpg`, `final_desert_grasslands_doors.jpg`, `final_ocean_volcano_doors.jpg`, `final_phone_arrival.jpg`, `final_lobby_after_run.jpg`, `compare_final_arrival.jpg`.

## Still open
- ~~The Volcano mouth is still a pile of dark cubes~~ (done: a faceted cone, see `../lobby-volcano-trees/`). The Dice Shop's dice wall is still bright and busy in the foreground; it would need reshaping, not just recolouring.
- ~~The reference has tall dark trees in the midground that frame each view~~ (done: `LobbyPremium.Grove`, see `../lobby-volcano-trees/`).
- There's no one-line description under each portal title yet, and no entry rings at the doors.
- No NPCs.
