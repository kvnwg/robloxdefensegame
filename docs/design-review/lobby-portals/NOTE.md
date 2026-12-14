# Lobby portals grown into the landscape

The goal, from the reference video: each world door should be part of the scenery, not a flat arch with a board. Every portal now has its own landmark built around the existing Screen (biome art) and Seal, made by `ServerStorage.MapTools.LobbyPortalScapes` (`Build(only)` / `Restore()`).

| World | Landmark |
|---|---|
| Grasslands | Stone tunnel dug into a grassy hill with a grass lip, vines, kit trees; a toy train loops on the lawn through two little tunnel mouths (`LobbyTrain` moves it on the client) |
| Desert | Gate carved into a striped sandstone mesa: pillars with teal bands, lintel, gold sun disc, awnings, jars, cacti, dunes |
| Snow | Ice arch with icicles in a slate peak, glacier crystal shards behind, snow drifts, frosted pines, blue glow |
| Swamp | Doorway in a giant hollow tree: roots, moss canopy, hanging moss, glowing mushrooms, lily pond, fireflies |
| Volcano | Basalt mouth with glowing lava cracks, a lava fall into a pool with embers, smoke from the top |
| Ocean Islands | Giant seashell fan with a coral rim and a pearl, lagoon, coral, starfish, palms |
| Haunted Forest | Crypt gate with a gable in an earth mound, dead trees, graves, green lanterns, wisps, ground fog |
| Sky Realm | Marble and gold arch on a cloud bank, winged columns with glowing orbs, floating islets, wind |

Each has a floating title (world colour + "World N").

## Rounds
1. **r1:** the Desert, Snow, Ocean and Haunted portals sat directly behind the Item Index temple and the Dice Shop arch, so from the plaza you couldn't see them at all (`r1_*_hidden_behind_*.jpg`).
2. **r2:** narrowed the museum front (columns and banners pulled in) and tucked in the tumbled dice. Still blocked.
3. **r3 (final):** rotated those four portals 10° away from the caves and 15 studs closer to the plaza, together with their paths and lamps. The two walk-path vignettes that sat on the new spots moved to `ServerStorage.LobbyLayoutBackup` (the old layout is kept there too). Lobby props under each landmark are cleared into `ServerStorage.LobbyPortalBackup.Cleared` (`Restore()` puts them back). The ocean shell's ribs were widened into one continuous fan. Leaderboards pulled back 13 studs.

Final shots: `final_*.jpg`. Every portal is now readable from the plaza, and at night (Play) the mouths glow in their world colour (`final_plaza_night_play.jpg`).

## Still to improve
- Volcano reads smaller than the others; its lava fall is on the side facing away from the plaza.
- The leaderboard boards (dark rectangles) still feel heavy next to the landmarks.
- Ground pass from PLAN.md (tall grass clumps, stepping stones, glowing entry pads) not done yet.
