# Lobby portals integrated into the map (user request 2026-12-14)

Reference: the user's second lobby video (a licensed game; feel and composition only, no names, characters or buildings).
Frames: `ref_train_hill.jpg`, `ref_ice_cave.jpg`, `ref_paths_grass.jpg`.

## What makes the reference look premium
1. **Landscape, not a plaza.** Rolling ground covered in dense tall stylized grass (chunky pale blades in clumps,
   knee to waist high, in the foreground of almost every shot), with soft winding paths and big flat stepping stones.
2. **Every destination is a landmark grown into the land.** The train runs through a tunnel in a grassy hill with trees
   on top; the upgrade shop is an ice-cave mouth in a crystal mountain; the market is tents with bunting; fishing is a
   pond with a glowing ring. You never see a free-standing gate on a flat floor.
3. **Floating titles only:** big coloured title (each its own colour) + one small white line, no sign boards.
4. **Glowing entry pads** (cyan / yellow / red when locked) at each entrance, and **chevron arrows** on the ground.
5. **One palette with warm accents:** night blue/lavender world, string lights with coloured bulbs, torches, props.
6. **Huge silhouettes** frame the background (mountains, giant trees, a castle), so each view has depth.

## Our lobby now (`before_topdown.jpg`)
A flat paved disk with 8 straight paved spokes ending at identical free-standing arches in front of the cliff ring.

## Plan
Builder `ServerStorage.MapTools.LobbyPortalScapes` (Build / Restore). Each portal keeps its `Screen` (biome art) and
`Seal` (lock, used by `LobbyPortals`); its plain `Frame` moves to `ServerStorage.LobbyPortalBackup` and a landmark is
built around the screen, merging into the cliff behind it:

| World | Landmark |
|---|---|
| 1 Grasslands | tunnel through a grassy hill with trees on top; a little train loops out of the hill along a track and back in |
| 2 Desert | gate carved into a sandstone mesa, sand spilling out, cacti, sun-faded cloth awnings |
| 3 Snow | ice-crystal cave mouth with icicles in a frosty peak |
| 4 Swamp | doorway in the trunk of a giant hollow tree, root arch, glowing mushrooms, lily pond |
| 5 Volcano | basalt arch with glowing lava cracks and a small lava fall |
| 6 Ocean Islands | giant seashell / coral arch over a little lagoon with palms |
| 7 Haunted Forest | crooked crypt gate in a mound of dead trees, gravestones, wisps |
| 8 Sky Realm | marble arch floating on clouds with small floating islets |

Then the ground: tall stylized grass clumps, stepping-stone paths, glowing entry pads in each world's colour,
chevrons from the plaza to each pad, floating titles instead of boards. Screenshots per portal, desktop + phone.
