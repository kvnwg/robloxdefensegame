# Fortress review (2026-12-16)

The ask (2026-12-15): "the more rare the structure, generally the bigger it is. no more tiny walls that are infinite tier. it should be a large structure with multiple rooms, and the monster need to get through each room to actually topple it." The fortresses (D19) were built; this is the visual review: every tier on desktop and phone, three rounds of fixes, and a room collapse.

Studio's catalog has 29 fortresses: Epic 5, Legendary 5, Mythic 6, Divine 5, Celestial 2, Cosmic 3, Infinite 3. Each tier was staged in a row on the Grasslands plaza and shot from a raised view like the zoomed-out player camera (HUD hidden for the desktop rows, shown on the phone).

## Before (`before-desktop-*.jpg`)

What looked cheap:

1. **A row of houses, not a castle.** Every room of a grid is the same box with the same door, so a 3 × 3 fortress reads as a block of flats (`before-desktop-infinite.jpg`).
2. **Towers and keep barely stand out.** They are only 1.35x and 1.6x the height of the other rooms, in the same colour.
3. **Birthday candles.** Every pillar cap of every room carried a crystal, and Divine and up also a tier crystal on top: 72 neon sticks on an Infinite fortress (`before-desktop-infinite-close.jpg`).
4. **Weak flags.** The flags are small, and Infinite's are white, so they look like sheets of paper. The Cosmic "halo" was a thin neon line across the roof that reads as a glitch.
5. **Celestial to Infinite look like Divine in another colour.** Nothing new appears above Divine.
6. **Nothing ties the rooms together.** There is no footing under the grid.

## Round 1

- **Towers:** walls shaded towards the frame colour, plus an overhanging gold parapet on corbels (towers and the keep).
- **Banners:** a hanging banner on each tower's outer side wall and on the keep's front, above the rooms before it.
- **Clutter:** pillar crystals only on the lead rooms.
- **Crown:** from Celestial up, a ring of crystals over the room that carries the light (the keep, else a tower), instead of the halo line.
- **Skirt:** one stepped footing around the whole grid. It stays when rooms fall.

Critique (`round1-desktop-infinite-close.jpg`):

- The parapets work.
- The lead-room crystals still read as candles (20 of them).
- The side banners can't be seen from the front at all.

## Round 2

- **Crystals:** fortress rooms carry no pillar crystals at all; the crown is the tier's mark.
- **Front banners:** a tall banner beside each corner tower's door, on the corner's side, so the front of a fortress is framed by two banners.
- **Flags:** in the banner colour.

Critique (`round2-desktop-infinite-banners-hidden.jpg`): the banners were there but invisible. Infinite's banner colour was a pale version of its own white wall, and Paradox Barrier's navy on navy.

## Round 3

- **Contrast rule:** deepen the banner on light walls, brighten it on dark ones.
- **Infinite:** rainbow stripes.

Critique (`round3-desktop-divine-olive.jpg`): Divine's pale gold turned olive when darkened.

## Round 4 (final)

- **Cloth:** banners keep the bright tier colour.
- **Backing:** a dark frame behind the cloth and its pointed tail makes them read on any wall. A dark tier colour is only lifted on a dark wall, where the frame doesn't show.
- **Emblem:** the diamond is glowing white on a deep cloth and dark on a bright one.
- **Material:** cloth in smooth plastic, since Fabric dulled the colours at a distance.
- **Flags:** Infinite flags cycle through the rainbow instead of all being red.

## Result

| Tier | What it looks like now | Shots |
|---|---|---|
| Epic | 2 joined rooms on a footing (walls 2 × 1, rooms 2 × 2) | `after-desktop-epic.jpg` |
| Legendary | 2 × 2 rooms. Magma Rampart (3 × 1) is the first with towers | `after-desktop-legendary.jpg` |
| Mythic | 3-wide grids: corner towers with gold parapets and crimson banners framing the doors | `after-desktop-mythic.jpg`, `after-phone-mythic.jpg` |
| Divine | 3 × 3: towers plus a taller keep with its own banner | `after-desktop-divine.jpg`, `after-phone-divine.jpg` |
| Celestial | the keep gets a floating crown of crystals | `after-desktop-celestial.jpg` |
| Cosmic | crown of 7 crystals; deep violet banners | `after-desktop-cosmic.jpg`, `after-phone-celestial-cosmic-night.jpg` |
| Infinite | rainbow banners on every tower and the keep, rainbow crown, rainbow flags | `after-desktop-infinite.jpg`, `after-desktop-infinite-player-view.jpg`, `after-phone-infinite.jpg` |

The hierarchy now climbs tier by tier: more rooms, then towers, then a keep, then a crown, then rainbow. The banners make the corner towers read even on a phone (`after-phone-infinite.jpg`) and at night (`after-phone-epic-legendary-night.jpg`).

Part counts: an Infinite 3 × 3 went from 517 to 616 parts. Epic and Legendary 2 × 2 rooms went down from 175 to 171, since they lost their crystals and gained only the footing.

## Room collapse (`after-desktop-collapse-*.jpg`, `after-*-collapse-sheet.png`)

How it was tested:

1. An Eternity Citadel was placed the real way (debug GiveItem, then PlaceRequest).
2. It was hit for 12% of its health from the front three times (debug HitStructure). A room is 10% here: 9 rooms, the keep counts double.

What happened:

- Each hit dropped the nearest room. The toasts counted "8 of 9 left", "7 of 9", "6 of 9".
- The room's blocks tipped outwards and fell in dust, leaving a mound of rubble on its floor slab.
- With the front room gone, the keep's banner and door show behind it (`after-desktop-collapse-crumble.jpg`).
- A falling corner tower takes its banner and parapet down with it.
- No errors in Output.

## Not changed

- **Heights:** tower and keep heights are `GameConfig.Placement.Fortress` (TowerHeight 1.35, KeepHeight 1.6). That file is on the balance hold (src ahead of Studio), so the silhouette comes from parapets, banners and the crown, not height.
- **Roofs:** towers keep flat crenellated roofs; a pointed roof would block the roof turret slot.
- **Big flat roofs:** a 3 × 3 is still mostly grey roof from high above. They are the turret platforms; the player's camera sees walls more.
