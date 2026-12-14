# Lobby: Volcano door and tall trees (2026-12-14)

User request: "fix the volcano door and add trees". This covers two items still open in `../lobby-luxury/NOTE.md`:
- The Volcano mouth was a pile of dark cubes.
- There were no tall midground trees framing the views, as in the reference.

Screenshots are from Play with the lobby's night lighting. Desktop is 1450x772; phone is the iPhone 17 Pro in the Device emulator.

## Before
- `before_volcano_close.jpg`: the Volcano was a heap of rotated cubes around the door, with yellow dashes. It read as rubble, not a mountain.
- `before_volcano_plaza.jpg`: from the plaza it was a brown smudge between the Ocean shell and the leaderboards. The only trees were the small 13–23 stud ones (now kept in `ServerStorage.LobbyNatureTreesBackup`), and they looked like toys next to the 30-stud doors.

## Volcano (`MapTools.LobbyPortalScapes`, `BUILD.Volcano`)
- **One faceted cone:**
  - The Volcano is now a single low-poly fan mesh (triangles from wedge pairs). Rings run from the door outline out to the silhouette, with jittered vertices.
  - It is about 60 studs wide at the base and 76 tall. The cross-section is elliptical, so it doesn't eat into the leaderboards.
  - At the top is a crater with a glowing lava pool, smoke and embers.
- **Lava:** two meandering lava flows run from the crater lip down the facet edges. They are glowing seams, not outlines.
- **Door:** a glowing entry ring traces the door. At the foot there are faceted boulders and a small lava pool.
- **Colours:** dark plum-basalt at the foot, lightening to a warm crest. The niche around the door is tinted ember.

## Grove (`MapTools.LobbyPremium.Grove`, builds `workspace.Lobby.Grove`)
Every tree is hand-placed. Two kinds:
- **GrandTree:** a slender trunk that tapers and bends gently, root fins, a high soft crown of dark-teal blobs with lit tops, and optional side branches.
- **SpirePine:** seven stacked pyramid tiers.

Tall spiky leaf-blade clumps sit at the feet of the trees. Bulb strings hang between the backdrop trees, and three firefly emitters drift through the groves.

The trees are in three groups:
- **Backdrop:** five trees, 30–56 studs tall, behind the leaderboards. They give the centre of the arrival view a dark mass in the middle distance, with string lights.
- **Frame:** two trees either side of the spawn walk. They are "bare": no low branches, crown only, so the DICE SHOP sign and the ITEM INDEX inscription stay readable.
- **Spawn:** five trees behind the spawn point. They close the view back from the fountain.

`require(Grove)({ DryRun = true })` lists problems without building anything: a trunk on or near a walkway, a canopy across a portal sightline, or a trunk inside another object. The first layout had 13 problems: trunks in the cove cliffs, the Grasslands railway, the museum walls and the Dice Shop rock. All were fixed by moving or dropping those trees. There are none now. `{ Restore = true }` puts the old small trees back.

## Rounds
- **r1, volcano (Edit):**
  - The cone sat inside the cove cliffs, so only a gatehouse showed.
  - Then the cone was too narrow: a hooded doorway with the crater only 18 studs above the door.
  - Then the lava ran parallel to the silhouette and read as an outline.
  - So the cone was rebuilt bigger and the lava rerouted along facet edges.
- **r1, Play** (`r1_volcano.jpg`, `r1_boards.jpg`): the crater light (range 44, brightness 3) and the door glow washed the whole cone flat red, so no facets showed. The light is now 30 / 1.6 and the door glow 18 / 1.2 (`r2_boards.jpg`: the facets read, and the seams glow against dark rock).
- **r1, trees** (`r1_arrival.jpg`):
  - Trunks were four stepped cylinders, so they now have eight segments with small steps.
  - Root stubs poked out like pipes; they are now sloping wedge fins.
- **r2–r3, frame trees** (`r3_arrival.jpg`):
  - Moving the left tree out put its trunk over the DICE SHOP sign.
  - Moving it back put a low branch cluster over the sign.
  - The right trunk covered the ITEM INDEX inscription.
  - Fix: the frame trees lost their low branches (crown only), the left one sits just right of the sign, and the right one moved to the edge of the view.
- **Final:**
  - `final_arrival.jpg`: both signs are readable, the trunks frame the walk, the crowns overhang the top corners, and the volcano sits in the middle distance.
  - `final_spawn_grove.jpg`: looking back toward the spawn, it is a small forest with the Grasslands and Sky Realm doors either side.

## Finals
`final_arrival.jpg`, `final_volcano_close.jpg`, `final_boards.jpg`, `final_plaza_reverse.jpg`, `final_spawn_grove.jpg`, `final_phone_arrival.jpg`, `final_phone_boards.jpg`. No errors in the Output.

## Still open
- From the plaza, the right frame tree's crown covers the last letter of "GRASSLANDS" (`final_plaza_reverse.jpg`). Moving it would put it back over the ITEM INDEX inscription on arrival, so it was kept.
- On the phone, the Claim pill covers the Swamp title when the camera looks at the leaderboards (`final_phone_boards.jpg`). That comes from the HUD and the camera angle, not the world.
- The Dice Shop's dice wall is still bright and busy in the foreground.
- There are no portal descriptions and no NPCs yet.
