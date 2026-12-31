# Turret sight (D38): Studio check (2026-12-31)

FIXES line (2026-12-19): "make it so that turrets cant shoot through walls, except for the structure they're standing
on, make sure their range indicator shows their blind spots". Brief Part 20c, TESTING "Turret sight".

Setup: a solo Grasslands admin run at waves 29–48, god mode on, the wave clock off from the second run on, monsters at
HP x2–x5 (x50 for the cost run). The turret is a Legendary Prism Lancer (Laser, single target, range 103). A server
script logged every drop in a monster's Health with where the monster stood, then counted each hit inside or outside
the wall's shadow: the 2D wedge behind the wall's hitbox, as the turret sees it.

## What happened, step by step
| Step | Result |
|---|---|
| 2 | PASS. The ring shades a wedge from the Magma Rampart (a row of 3 fortress rooms, 6 studs north) to the ring's edge; round the wall's ends the ring is clear. `r1-*`, `r2-*` |
| 3 | PASS. Standing 25 studs behind the wall: **202 hits, all outside the shadow; 95 monsters stood in the shadow within range, none hurt.** The nearest hits were 0.1 studs outside the shadow's edge (the turret starts firing as a monster crosses the edge). Clip `step3-behind-the-wall.mp4` (from above). |
| 4 | PASS, with a note. Common Clay Brick Wall (10 × 5 studs) 9 studs north: while it stood, the only hits inside its shadow were flyers (27, bats 8–10 studs up), Grizzly Brutes whose heads show over it (2) and Sappers close behind it (3). **The shadow is not short for this turret:** its eye (4.99) is under the wall's top (5.24), so a 5-stud monster stays hidden all the way out, and the ring is right to shade the wedge to its edge (`step4-common-wall-desktop.jpg`). A turret whose eye is above a low wall's top gets the short shadow the step describes. The wall broke after 17.7 s, and from then on the turret shot everything (structures are gone for good). |
| 5 | Ballista PASS: 273 hits, none behind the wall (its line ends at the wall). Cannon PASS: 3 blast hits behind the wall, each 7–8 studs from a monster it could see, hit at the same moment. Tesla: 15 s with monsters only behind the wall, no hits at all (it doesn't shoot through), but it had no visible target to start a chain from, so "lightning jumps over the wall" wasn't shown. |
| 6 | PASS. Mortar Maw: its tooltip lists "LOBS: Fires over walls: its shells arc over anything in the way" (`step6-mortar-tooltip-lobs-desktop.jpg`); its ring has no shadow behind the rampart (`step6-mortar-ring-no-shade-desktop.jpg`); it killed the 34 monsters the Tesla couldn't reach in about 1.5 s (25 ground hits behind the wall + 15 on flyers). Clip `step6-mortar-arc.mp4`: from the side the shells are small, a white puff over the wall and the blasts on the lane. |
| 7 | PASS for its own room. The Lancer on a Stone Keep's roof: while the keep stood, 81 hits, 75 of them on the keep's far sides, where the line goes down through its own room. Monsters hugging the room were hit (closest 3.6 studs from its wall). The keep broke after 13.9 s and the Lancer dropped to the ground. A stacked room and a joined neighbour room weren't tested. |
| 8 | Not tested: none of the turrets in the bag can mount on a wall slot ("Hexbolt Arbalest can't be mounted on a wall"). |
| 9 | PASS. Marble Fortress (2 × 2 rooms) between the turret and the lane: DEBUG Hit structure 30% felled room 4, and **the shade changed 0.75 s after the room fell** (`step9-before-room-falls.jpg`, `step9-after-room-fell.jpg`). |
| 10, 12, 13 | Not tested (platform, ring, arch and fence shadows; manning behind a wall; Swamp mud). |
| 11 | Dragging a hotbar card past the fortress: the shade follows the ghost (`r2-drag-from-hotbar-desktop.jpg`). The ghost's ring is drawn with handle adornments, which screen captures don't draw (as noted in `creative-structures/NOTE.md`), so only the shade shows in that shot; in the game the ring is there (checked: two CylinderHandleAdornments, radius 103, visible). |
| 14 | See "Cost". No "[TurretService] sight: a look reached Sight.MaxTests" warning. |
| 15 | Phone (iPhone 17 Pro landscape): `r2-clicked-phone-landscape.jpg`. The shade shows behind the fortress, between the wave card and the turret card. World taps and hotbar drags didn't register through the simulator from the MCP, so the turret was selected at desktop size and the simulator switched on after. Dragging smoothness on a phone wasn't checked. |
| 16 | PASS. No errors from the game (the one server error in the log came from my own test command, reading a wall the monsters had just destroyed). |

## Critique and changes (design bar)
- **Round 1** (`r1-clicked-desktop.jpg` from above, `r1-clicked-day-desktop.jpg` at the play angle,
  `r1-clicked-night-desktop.jpg`, `r1-night-top-fortress-050.jpg`):
  - At the play angle by day the shade reads as the wall's cast shadow.
  - **Too faint from above and at night:** the ring's disc is Neon, and its glow washes the 50% black shade into a
    slightly darker cyan, which looks like uneven lighting rather than "can't shoot here".
  - Its edges are straight and clean (Simplify 0.25 is fine), and the ring's bright edge line stays on top of it.
  - Grass blades poke through the shade, as they do through the ring itself; it sits 0.12 studs over the ground,
    under the grass. Lifting it over the grass would make it float, so Lift stays.
- **Change:** `GameConfig.Placement.Sight.Ring.Transparency` 0.5 → **0.35** (Color stays near-black 0C0C0E).
- **Round 2** (`r2-clicked-day-desktop.jpg`, `r2-clicked-top-desktop.jpg`, `r2-night-top-fortress-035.jpg`,
  `r2-drag-from-hotbar-desktop.jpg`, `r2-clicked-phone-landscape.jpg`):
  - The wedge reads at a glance from above, at the play angle and at night, and is still see-through (the grass shows).
  - On a phone it is smaller and partly under the HUD, but it reads where it shows.
  - The round-2 shots of this session were taken with the new value forced on the shade parts, because the playtest
    had started with the old module; the new value is in Studio and src.

## Cost (step 14)
13 Legendary turrets (Laser, Cannon, Tesla, Ballista; no Mortar, it doesn't look), 6 structures (Magma Rampart, Marble
Fortress, 2 Stone Keeps, Clay Brick Wall, Stilt Platform), monsters at HP x50 so the horde stays. Server script
profiler, 16 s, starting 9 s into the wave.

| | Avg monsters | TurretService | TurretSight | PlacementService | EnemyService |
|---|---|---|---|---|---|
| Sight on (wave 48) | 287 | 26.2 ms/s | 8.0 ms/s | 30.6 ms/s | 363 ms/s |
| Sight off (`Sight.Enabled = false`, a new playtest, wave 47) | 252 | 32.4 ms/s | — | 19.1 ms/s | 225 ms/s |

- **What sight costs:** TurretSight's own 8.0 ms/s, about 0.13 ms of a 60 Hz server frame.
- **TurretService itself** is lower with sight on, because turrets look over fewer monsters.
- **The two scenes aren't equal:** with sight on, hidden monsters live longer, so there were more of them (287 against
  252). They also stand at walls and hit them, which is why PlacementService (structure hits, solids) and EnemyService
  are higher. Those differences come from the horde, not from the sight code.
- **Unit:** the server profiler reports microseconds; the numbers are divided by 1000 here.
