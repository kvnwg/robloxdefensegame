# Monsters start from one side

The user, 2026-12-31: "right now the monsters just rush in from 4 different poihnts on the map, but i feel like it's just kind
of brain dead with no strategy", then "sure we cna do that" to "Should early waves come from only one side of the map?".

Built in `src/` (cloud session, no Studio). Tests: `lune run tools/waves/sides_tests.luau`. Drawing: `sides.jpg` (drawn from
the code's own numbers on older screenshots, not a screenshot of this).

## How it plays

| Waves | Sides open | New with it |
|---|---|---|
| 1 to 25 | 1 | |
| 26 to 50 | 2 | your 4th turret and structure slot (D4), the second cast of monsters (D35) |
| 51 to 75 | 3 | the 5th slots, the third cast |
| 76 to 100 | 4 | the 6th slots, the last cast |

- **Which side first** is drawn anew each run. Each next side is a neighbour of the open ones (left or right, drawn too), so
  the open sides are always one stretch of the map's edge. You widen your front; nothing opens behind you out of nowhere,
  and no draw is harder than another. There are 16 orders.
- **A side that opened stays open** for the run, also when a lost wave gamble goes back to earlier waves. It would be odd to
  see a rift close, and what you built there keeps its use.
- **Everything comes from the open sides:** bosses, flyers, ghosts, elites, packs. Each monster picks one of them at random.
- **CONTINUE** has the same sides in the same order. A checkpoint from before this gets a fresh order and its wave's number.
- **Co-op** and every world play by the same waves.

### Why the last side stays at wave 76

An earlier fourth side (say 61) would come without a new slot to hold it, in the middle of a cast, and leave only ten waves of
three. At 76 there are still 25 waves with all four, and a player without a rebirth, who gets stuck around wave 90, sees them
too. It is one number to change: `GameConfig.Sides.OpenAt = { 1, 26, 51, 76 }`; a world can have its own
(`Worlds.<w>.Waves.SidesOpenAt`).

## What you see

- **Closed side:** no rift. Its gate at the map's edge is dark: dull portal, no light, no sparks.
- **Open side:** the glowing rift as before, and now a soft pillar of light over it (70 studs), so you can see from the plaza
  where they come from. The lit gate stands behind it.
- **A side opens** in the break before its first wave: a ring runs over the ground from the rift, the pillar flares, sparks, a
  low crack of rock, the gate lights up. A red pin with a monster's eyes points at it for 6 seconds: from the edge of the
  screen while the rift is out of view (down = behind you), over the rift while it is in view. The 6 seconds only run while
  you can see it (not behind a menu, a cutscene or the loading screen). No text, no toast (D34); it never takes a tap.
- **At the start of a run** the first side is shown the same way, on CONTINUE all the open ones.
- **The camera sweep** at the start of a wave (`WaveCameraController`) frames the open rifts, with one side the stretch from
  the map's centre to it. It used to frame all four gates.

Drawing, round 1: the skull of the wave card was a dark blob at this size, the point too weak, the pin stood in the middle of
the scene as if it marked something there, and touched the roll bar on phones. Round 2: eyes made of plain shapes, a drop with
the point in one line with the head, out at the side of the screen, clear of the roll bar. On phones an admin's ADMIN pill
touches the pin's ring at one angle; players don't have that pill.

## How it works

- `Util.SideRules` (shared, no state): the opening waves, the order, a saved order, where the pin goes.
- `Services.SpawnSides` (server): draws the order when a run starts, opens sides, lights gates, places rifts. RunState
  `SideOrder` ("Spawn3,Spawn4,Spawn2,Spawn1"), `SidesOpen`, `Side1At` to `Side4At` (where each open rift is; a closed side's
  is empty, so nothing gives it away). Checkpoints: `Sides = { Order, Open }`.
- `RunManager` opens the next wave's sides at the start of every break and picks each monster's spawn from
  `SpawnSides:Open()`. An admin wave jump sets exactly what that wave has in a normal run (it may close sides).
- `WaveGamble` opens the sides of the wave you jump to when you press, before it moves the checkpoint: leaving and losing
  give the same sides.
- `EnemyService` no longer places rifts; the routes are worked out for all four sides at the start, as before.

## One rift for a whole horde: does it jam?

Measured with the game's own RunManager and EnemyService on a flat field (`lune run tools/waves/arrival.luau`), against the
same wave from four sides. "Last in" = seconds until the last monster is within 60 studs of the centre when a strong defence
kills them there; "held" = the wave's length when a defence just keeps up (the wave clock is 120 s); neighbours = monsters
within 7 studs of a monster near the base.

| World | Wave | Sides | Monsters | Last in, s (4 sides) | Held, s (4 sides) | Most at one rift (4 sides) | Neighbours (4 sides) |
|---|---|---|---|---|---|---|---|
| Grasslands | 5 | 1 | 110 | 8.3 (7.8) | 73 (73) | 25 (7) | 7.9 (2.1) |
| Grasslands | 20 | 1 | 220 | 17.1 (16.5) | 75 (75) | 35 (12) | 8.3 (2.9) |
| Grasslands | 25 | 1 | 185 | 16.4 (16.2) | 75 (74) | 23 (7) | 6.1 (1.9) |
| Grasslands | 26 | 2 | 270 | 15.4 (15.2) | 75 (75) | 22 (17) | 5.2 (2.9) |
| Grasslands | 60 | 3 | 580 | 23.3 (23.3) | 75 (75) | 17 (13) | 3.7 (3.0) |
| Grasslands | 99 | 1 (stress) | 900 | 34.8 (33.7) | 76 (76) | 38 (13) | 8.6 (3.0) |
| Desert | 5 | 1 | 138 | 9.0 (8.5) | 73 (74) | 26 (7) | 8.8 (2.3) |
| Desert | 20 | 1 | 250 | 17.1 (17.1) | 75 (75) | 39 (13) | 9.1 (3.0) |
| Desert | 25 | 1 | 214 | 15.6 (15.5) | 75 (75) | 25 (8) | 7.1 (2.2) |
| Desert | 26 | 2 | 310 | 16.5 (16.4) | 75 (75) | 21 (15) | 4.9 (3.0) |
| Desert | 60 | 3 | 650 | 25.5 (25.0) | 76 (76) | 18 (14) | 3.9 (3.1) |
| Desert | 99 | 1 (stress) | 950 | 36.6 (33.8) | 76 (76) | 40 (16) | 8.2 (3.0) |
| Snow | 5 | 1 | 151 | 7.9 (7.3) | 73 (73) | 35 (14) | 11.1 (3.2) |
| Snow | 20 | 1 | 260 | 16.9 (16.8) | 75 (75) | 36 (13) | 8.0 (2.7) |
| Snow | 25 | 1 | 228 | 16.0 (15.9) | 74 (74) | 27 (9) | 7.1 (2.3) |
| Snow | 26 | 2 | 330 | 16.4 (16.5) | 74 (74) | 19 (11) | 4.6 (2.8) |
| Snow | 60 | 3 | 680 | 26.7 (26.5) | 75 (75) | 16 (13) | 3.8 (3.1) |
| Snow | 99 | 1 (stress) | 1000 | 39.3 (38.1) | 77 (77) | 38 (16) | 9.7 (3.4) |
| Swamp | 5 | 1 | 164 | 7.9 (7.4) | 73 (73) | 35 (14) | 10.9 (3.1) |
| Swamp | 20 | 1 | 280 | 16.7 (16.7) | 75 (75) | 36 (13) | 8.6 (2.9) |
| Swamp | 25 | 1 | 242 | 16.3 (15.8) | 74 (74) | 26 (8) | 6.9 (2.3) |
| Swamp | 26 | 2 | 350 | 17.0 (16.7) | 74 (74) | 19 (13) | 4.8 (2.9) |
| Swamp | 60 | 3 | 720 | 26.9 (26.7) | 75 (75) | 16 (13) | 3.8 (3.0) |
| Swamp | 99 | 1 (stress) | 1050 | 38.6 (36.8) | 76 (76) | 37 (15) | 8.2 (2.9) |
| Volcano | 5 | 1 | 179 | 8.2 (7.7) | 73 (73) | 34 (14) | 10.9 (3.1) |
| Volcano | 20 | 1 | 300 | 16.7 (16.5) | 75 (75) | 35 (13) | 8.7 (2.9) |
| Volcano | 25 | 1 | 256 | 16.9 (16.7) | 75 (75) | 25 (14) | 7.0 (2.4) |
| Volcano | 26 | 2 | 370 | 16.7 (17.1) | 74 (74) | 19 (11) | 5.0 (2.9) |
| Volcano | 60 | 3 | 760 | 27.8 (27.7) | 75 (75) | 17 (13) | 3.8 (3.0) |
| Volcano | 99 | 1 (stress) | 1100 | 39.0 (37.9) | 75 (75) | 38 (14) | 10.0 (3.2) |

- **No jam.** At most 0.1% of the monsters' time was spent stuck, in any wave. The last one is in at most 0.6 s later than from
  four sides (stress test: all of wave 99 from one rift, which never happens in a run, 1.1 to 2.8 s later).
- **Well inside the clock:** a wave that is just held ends after 73 to 77 s with one side as with four.
- **Fast spawns for strong defences (D11 Rush)** work as before: a strong defence is done after 9 to 19 s up to wave 26.
- So spawn spread, group size and spacing stay as they are. The crowd is the point: it is 3 to 4 times as dense with one side.

## For whoever tunes the balance (nothing was re-tuned here)

- **The monsters of a wave stand closer together:** against four sides about x3.2 with one side open, x1.75 with two, x1.25
  with three (mean of five worlds; within 7 studs x3.0 to 3.6, x1.7, x1.25; within 11 studs a little more).
- **The model's crowd numbers were measured with four sides** (`calibration.json` BlastDensity 0.035, LineDensity 0.013,
  AuraDensity 0.0016, Grasslands wave 10; the bench's four-side crowd agrees with them). They need measuring again in Studio
  with one side, or a factor per number of open sides; `horde_factor` already takes one (`crowd`).
- **The 88 old turrets** against monsters that take many shots, one side against four: Beam x3.2, Sniper x2.8, Mortar x2.5 to
  2.7, Cannon x2.1 to 2.5, Ballista x2.1 to 2.3, Rocket x2.3, Frost x1.75 to 2.0; Archer, Blaster, Gatling, Laser and Tesla
  unchanged. With two sides x1.3 to 1.75, with three x1.1 to 1.25.
- **In the model's first run of a new player** (Grasslands, old turrets, that factor put in): the defence is worth x1.6 to
  2.3 on plain waves up to 25, x1.1 to 1.25 on boss waves, x1.1 to 1.2 from 26 to 50, x1.0 to 1.1 after. Wave 1 takes 18% of
  its damage (was 30%), wave 24 32% (was 59%), the wave-10 boss 58% (was 65%). The run still ends at the wave-30 boss.
  "Make waves 1-25 harder now" (the user, 2026-12-18) is partly undone until the early waves are fitted again.
- **The new turrets hardly care:** their DPS is shared out over what they hit, and a bigger crowd only moves them from Low
  (0.8) towards High (1.25) (`TurretActRules.Purse`): about x1.15 to 1.3 with one side. Once the 54 are in, the crowd factors
  matter much less than now.
- Not in any of these numbers: a short-range turret used to see a quarter of the horde until it reached you; now it can stand
  on the one lane. That helps every turret the player places well, which is what the user asked for.

## Only Studio can show

- The real ground: hills, bends and bridges of each lane, with 300 monsters from one rift (waves 20 and 25, each world).
- Frame times with the whole horde in one place, on a phone.
- The pillar's brightness by day, by night and in each world's colours; the dark gates; the opening with its sound.
- Building right at the only open rift: there is no no-build zone round rifts (there never was), and with one side it pays
  more. If it feels cheap, a no-build circle round open rifts is the fix.
