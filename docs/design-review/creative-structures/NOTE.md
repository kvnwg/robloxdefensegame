# Creative structures: Studio review

## War bells and launch pads (Part O of the 2026-12-16 batch, 2026-12-17, PC)
The checks of `BRIEF-bell-pad.md`, run in Studio in a Grasslands solo run (in-memory saves, debug items).

### Checks
| # | Check | Result |
|---|---|---|
| 1 | Clean start | No errors from ItemCatalog, ItemModels, StructureEffectService, StructureFxController or LaunchPadController, in any session. |
| 2 | A bell in a horde | Watch Bell at wave 20: lured 20 to 36 a ring, stopped 0, flyers ignored it. Thunderclap: stopped 13 of 75. Starfall: up to 150 a ring (the cap), every one stopped. Boss wave: "lured 150 (1 bosses briefly), stopped 149"; the boss turned and went on. An Uncommon bell dies in about 40 s at wave 20 under the crowd it draws. |
| 3 | The ranking | **A wall in front:** a fence 14 studs in front of the bell went from 252 to 7 health in 14 s; monsters touching it hit it first. **A barracks in front** (Footman Hall, wave 46): 34 monsters were fighting soldiers when the bell rang; 2.5 s later 25 were still at them, 5 had died, 3 had left for the bell (more than the 3 a soldier holds, or just passing). **A decoy:** an Iron Gate Barricade (attract radius 40) by the road held about 25 monsters and lost 5,899 health in 25 s. A Starfall Bell 60 studs behind it pulled all but the 2 touching it away within 6 s; the decoy then lost 922 in 30 s. **Two bells 60 studs apart:** of 61 monsters that reached a bell, 53 reached the one nearer when they first came in range; the other 8 started almost equally far from both. None walked from one bell to the other and back (two flagged by the first, rougher count were crowd shoves at the edge of one bell). |
| 4 | Pads, players | No pad threw the test avatar at first: fixed, see below. Then: a gold arc onto the Stone Keep roof, 27 studs, 22.5 studs high, landed standing; turned away from every roof, a white arc and a landing on the ground 0.6 x the range ahead. From all four sides. No launch in build mode, on a Seat over the pad, or getting off a manned turret beside it. Comet Pad: 50 studs onto the keep roof. Team Test (two players) not run. |
| 5 | Pads, monsters | Spring Board 1 to 5 thrown per 5 s; Coil Pad 5 thrown, 1,216 damage, 2 kills; Comet Pad 3 thrown, 1,295 damage, 4 kills. Next to the player at wave 30 the Comet Pad threw 249 and killed 249. The boss over two pads and 3,233 Gnat Swarm samples over a pad: never thrown. No thrown monster was seen landing in a structure or off the road (not checked one by one). |
| 6 | Menus | Bag: bells HEALTH (Starfall 22.2B), pads LANDING HIT (Comet Pad 369M); "Celestial · War Bell", "Divine · Launch Pad". Tags: tier over WAR BELL / LAUNCH PAD. Select card, bell: 70 lure, rings every 3.8s, stops them 0.7s, regen. Pad: 369M landing hit, 76 reach, regen, 0 kills. Index tooltip: one or two lines on what it does (fixed, see below). Index Structures: 118. The ghost of a bell carries its lure ring (the Watch Bell's disc and edge, radius 32); screen captures don't draw handle adornments, so it isn't in the shots. |
| 7 | Screenshots | Two rounds plus phone, below. |
| 8 | Frame time | Table below. |

### Fixed during the check
- **No pad threw a smaller avatar** (commit 694fed0). The box swept along the arc sat a fixed 0.2 studs under the root, right
  for a root 3 studs up. The test avatar's root is 2.2 up, so the box reached below its feet, the roof it lands on
  blocked every arc, no arc showed and stepping on did nothing. It now sits 0.8 studs above the feet for the avatar's
  own root height.
- **Index tooltip lines at mixed sizes** (commit 8c8e6fd). Each stat line scaled itself to its row, so a bell's or a pad's
  long line read at 12 px beside 16 px ones, a role blurb at about 7. Now every line takes one size, the largest at which
  each fits (a stat line on one row, a sentence on two), 14 down to 11 px, and the card is 260 wide (230).
- **The Thunderclap Bell read purple and pink** (commit 1422d09, round 2 below).
- **The arc's dots were too small on a phone** (round 2 below): `Gadgets.LaunchPad.Preview.DotSize` 0.5 to 0.8.

### Round 1 (`studio-r1-*`)
- `watch-bell-ring`: the Watch Bell reads as a bell (timber frame, bronze bell); its gold shockwave runs out clearly over
  the grass. Good.
- `thunderclap-ring-night`, `thunderclap-horde-night`, `thunderclap-day`: the Thunderclap was slate blue-grey on Basalt
  with the Mythic pink glow. At night it was dark on dark; by day the worlds' warm grading turned it purple and plum with a
  hot-pink lip. Its text says "storm iron and blue fire". Worst item of the set.
- `pad-arc-roof`, `landed-on-roof`, `pad-arc-ground`: the gold arc and the gold landing ring read on desktop; the white
  ground arc too. Flight: fast, high, no bounce, no slide off the roof.
- `fling-boar`, `fling-goblin`: the backflip reads; the thrown monster is clearly airborne.
- `bag-cards`, `bag-select`, `index-pad-tooltip`: the round-1 tooltip had lines at three sizes (fixed above).

### Round 2 (`studio-r2-*`)
- `thunderclap-try1`: own glow colour (electric blue) for the lip, clapper, finial and light, a bluer bell. The blue fire
  reads, but close up the iron and bell still went violet.
- `thunderclap-final`, `bells-day`: navy iron with a little green, a storm-blue bell (52, 112, 168), a Slate plinth (Basalt
  read plum). Now the three bells read as three materials: timber and bronze, storm iron, crystal. Rarity stays on the
  tier-coloured bands and shards, as on every structure.
- `bells-horde-day`, `starfall-ring-day`: in a horde the bells disappear in the crowd they pull; the gold shockwave and the
  light column still mark them. Expected for a lure.
- `comet-pad-arc`, `comet-pad-flight`, `comet-pad-landed`: 50 studs onto the keep roof; a clean arc of gold dots.
- `select-card-bell`, `select-card-pad`: every line the brief asks for, readable.
- `spring-board-arc` (after the dot change): the arc reads from the player's view and isn't busy. `spring-board-close`:
  wood plate, gold rim, cream arrows, clean on the plaza. On Grasslands' tall terrain grass a pad (1 stud high) is half
  hidden; the grass is the terrain's decoration, not the pad.
- `bell-ghost`: the ghost and "Good spot!"; its lure ring exists but isn't drawn by the capture (see check 6).

### Phone (iPhone 17 Pro, `studio-phone-*`)
- `bell-ring`: the shockwave is a thin gold ring sweeping the plaza: visible, not busy.
- `horde-on-player`: a horde on the player fills the screen; nothing to fix for bells.
- `pad`, `pad-arc-dots05`, `pad-arc-dots085`: at 0.5 the arc's dots were about 3 px and lost against the hills and the
  gold coin piles; bigger dots read better (now 0.8). They are still gold like the coins.
- The phone Index tooltip wasn't shot: in the simulator, scripted clicks land off target.

### Frame time (Studio, server and client on one PC, Grasslands wave 65 to 69, about 300 monsters)
| Setup | Server Heartbeat (avg / max) | StructureEffectService (self) | EnemyService step (incl.) | Client Heartbeat |
|---|---|---|---|---|
| Nothing placed | 8.42 / 9.33 ms | 0 | 8.13 ms | 1.85 ms |
| 3 Starfall Bells | 6.76 / 7.83 ms | 0.010 ms | 6.49 ms | 2.27 ms (bells ringing) |
| 3 Comet Pads | 8.85 / 9.74 ms | 0.018 ms | 8.24 ms | 2.14 ms (standing by the pads) |

Bells and pads cost next to nothing on the server: StructureEffectService is about 0.01 to 0.02 ms a frame. Bells lower
the total, because lured monsters stop hunting the player (fewer paths, less line-of-sight work). On the client a ringing
bell or a pad's arc adds about 0.3 to 0.4 ms. The structure cap (3) means 3 bells and 3 pads can't stand at once; they
were measured apart. RenderCPUFrameTime reads 0 in the Studio client, so the client column is its Heartbeat.

### For the user
- **The five sounds** (toll, spring, thud, fling, landing) are stand-ins from the game's library: judge them by ear.
- **Roof safety:** roofs 9 studs up or more are out of reach for ground monsters with a standard avatar; with the smaller
  test avatar a roof needs about 9.8. In practice monsters attack the building under you first, and a low roof is as safe as
  a high one until the building falls (seen on the Timber Shack and the Stone Keep).
- **A bell holds a boss in reach** of it: the boss turns for a moment, and once at the bell it keeps hitting it until a
  player comes near.
- **An Uncommon bell dies fast** (about 40 s at wave 20) under the crowd it draws; that is its job, but it may feel short.
- **A Divine pad kills everything it throws in Grasslands** (249 of 249 at wave 30).
- **Pads roll health traits** (Sturdy, Ironclad), which only matter against world hazards: monsters never attack pads.
- **The pad log's landing damage** counts the damage that landed (capped at each monster's health).
- **The balance model** (D20) doesn't count bells or pads.
- **Not run:** Team Test (another player sees the pad spring and you fly); the phone Index tooltip.
