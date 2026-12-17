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

## Axe arches, lightning fences and flame braziers (Part P of the 2026-12-16 batch, 2026-12-17, PC)
The checks of `BRIEF-traps.md`, run in Studio in a Grasslands solo run (in-memory saves, debug items, the player kept
alive with the pull shield). Shots `studio-p-r1-*` (round 1), `studio-p-r2-*` (round 2) and `studio-p-r2-phone-*`.

### Checks
1. **Clean start:** no errors from the trap scripts in the server or client Output.
2. **Counts:** 206 items. The world pools are Grasslands 153 (12 traps, 8 bells and pads), Desert 156, Snow 156,
   Swamp 154 and Volcano 157. The brief's numbers (145 to 148, Index 196) are from before the bells and pads. The
   ODDS list has 153 rows with the trap names, and the Index's Structures page counts 118. At Luck 1, 20,000 rolls gave
   an Iron Fire Bowl 1 in 21.7, a Chopping Arch 1 in 39 and a Copper Coil Fence 1 in 65. The Index says 1 in 7 for the
   bowl, its own odds; the rarest-first roll (D1) makes every Common rarer than its "1 in N". Auto Roll rolled a bowl
   and an arch in a run, and both showed up in the Index (3 / 118).
3. **Give and place:** the 12 that roll in Grasslands placed (the 3 world exclusives weren't). An arch picked up
   and placed again swings again.
4. **Axe arch:** the blade swings ±35° on a smooth sine (0 frozen frames at 15 fps). Its lowest point is 1.01 studs
   up, and it passed through a leg in 0 of 61 frames. Each chop is about 124 (Chopping Arch). 10 chops of the Iron
   Pendulum Gate made sparks and 13 damage numbers, and the chop flashes white at night. On the Twin Moon Arch the
   blades swing a quarter swing apart, 2.82 studs apart at the closest, and touched in 0 of 91 frames. Monsters that
   brush a leg attack it (DashHares 2.6–3.7 studs from a leg's edge, about 6 a hit). Fliers pass over the arch.
5. **Lightning fence:** the Copper Coil zapped 25 times in 30 s, and 24 zaps jumped to one more monster. The
   Starcurrent made chains of up to 5 (3 jumps) and zapped 8 GnatSwarms crossing at 9.7 studs up ("120.4 damage/s
   to 8 monsters, 8 kills"): fences zap fliers, as D30 says.
6. **Flame brazier:** no bursts with nothing near (0 in 8 s). A monster in reach sets off the eruption, flare and
   ring, about 95 to each monster it reaches. The Dragonfire Brazier's second ring is there: 30 flames out at 18 studs
   while 30 more run behind at 6. 8 GnatSwarms flew through both reaches: none was hurt and no brazier burst. Monsters
   aren't pulled in.
7. **Menus:**
   - Bag cards say PER CHOP / PER ZAP / PER BURST (124, 39.3B, 12.6M, 3.88T) and the kind ("Axe Arch",
     "Lightning Fence", "Flame Brazier").
   - Tags show the tier and the hit, plus a health bar once the trap is hurt.
   - Select cards: the Dragonfire's reads "12.6M a burst, every 3s, 19 reach, 2 rings, 83.4K/s regen", and its kills
     counted up live (0 to 70 in 18 s). The Eternal Pendulum's reads "3.88T a chop, swing 0.8s, up to 14, 2 blades".
   - Index tooltip: Iron Fire Bowl "Health 360 / Bursts in a ring of fire: 95 to each monster, every 4s / Reach 12,
     up to 6", every line one size.
   - DEBUG Hit structure 30%: the Dragonfire went 100 to 70%, was at 72% 5 s later and back to full (Mythic regen).
8. **Looks:** two rounds on desktop and on a phone (below).
9. **Frame time:** below.

### Fixed during the check
- **Commit ff779ba:**
  - **Lightning arcs:** they read as sagging white ropes. Now each one is a zigzag of short beams, re-jagged many
    times a second.
  - **Zap height:** zaps left 6.4 studs above their wire. Now they start on the wire.
  - **Lime disc:** arches and fences sat in a 22-stud lime disc. It's gone.
  - **Effect log:** it said "to 0 monsters" when the monsters it hit had died. Now it counts every monster hit.
- **This commit: the ring of fire** read as a ring of yellow playing cards in daylight (`studio-p-r1-fire-ring-before`).
  Its flames were flat wedges facing out, all one height, in two pale colours that Neon washes to yellow by day.
  - **Now:** each flame is a wedge seen edge on (a flame tip), every other one mirrored. Heights vary from 0.7 to 1.2x,
    transparency varies a little, and a third colour is added: a deep red-orange between the style's two flame colours.
  - **How it was picked:** I tried it live on the placed bowl (`fire-ring-try`), then checked it in a horde
    (`r2-fire-ring-crown-horde`), on the Magma-style Dragonfire (`r2-dragonfire-outer-ring`, `two-rings`) and on the
    Infinite rainbow one by phone (`r2-phone-everflame-ring`). The bowl's own flame is drawn the same way, so the ring
    reads as fire from the same bowl.

### Round 1 (`studio-p-r1-*`)
- `lime-discs-before`: the lime discs under the arch and the fence.
- `arch-fence-bowl`, `arch-crowd`, `arch-leg-bashers`: the arch reads as a giant axe close up. From the play camera
  the Common and Uncommon arches are small next to a horde, and monsters at the legs hide the blade.
- `fence-arcs-before`: the ropes. `fence-zigzag-try1-night`: the first zigzag, too ribbon-like (glow 0.75).
- `fire-ring-before`: the yellow cards. `fire-ring-try`: the flame tips.
- `bag-cards`, `tags-three`, `brazier-select-kills`, `brazier-hit-night`, `index-bowl-tooltip`: the menus. The tags
  read, and the health bar shows once the trap is hurt.

### Round 2 (`studio-p-r2-*`)
- `fence-zigzag-close`, `fence-zigzag-far`, `fence-crowd`: the arcs read as electricity close up and from the play
  camera.
- `fire-ring-crown-horde`, `dragonfire-outer-ring`, `dragonfire-two-rings`: the ring reads as fire in a crowd, and
  the Magma colours go red and yellow.
- `six-on-the-road`: one of each kind at low and high tier along the north road. The Infinite Eternal Pendulum
  (34 × 28 studs) is huge and hides what is behind it from low angles; from the play camera it reads as a gate.
  The flames' lower half sinks into Grasslands' tall grass, but the tips read.

### Phone (iPhone 17 Pro, `studio-p-r2-phone-*`)
- `six-wide`: the tags read (124 PER CHOP, 39.3B PER ZAP, 6.21T PER BURST). From this angle the Eternal Pendulum's
  tag, which floats high over its 28-stud frame, sits by the RUN button.
- `low-tiers-crowd`, `low-tiers-destroyed`: a group of 45 at wave 7 destroyed the Copper Coil Fence and the Iron Fire
  Bowl in seconds (both "destroyed" toasts on screen).
- `high-tiers-horde-night`: at night the pendulum, the zigzag arcs and the rainbow ring all read at phone size.
- `everflame-ring`: the Infinite ring is wider than a phone screen close up, which suits the top tier.

### Frame time (Studio, server and client on one PC, Grasslands wave 62)
The structure cap was raised to 9 in Studio only for this, and put back after (GameConfig matches git again).

| Setup | Server HeartbeatTimeMs | EnemyService | StructureEffectService | Client StructureFxController |
|---|---|---|---|---|
| 3 Eternal Pendulums, 3 Starcurrent Fences, 3 Everflame Braziers (79 to 56 monsters alive) | 2.28 ms | 2.02 ms a frame | 0.088 ms a frame | 3.7 ms a second (0.06 ms a frame at 60 fps) |
| Nothing placed (300 alive, the cap) | 10.63 ms | 9.65 ms a frame | 0 | 0 |

Nine top-tier traps cost under 0.1 ms a frame on the server, and they keep the horde so small that the server's frame
is about a fifth of what it is without them. The 120 pooled flame parts cost the client next to nothing. Studio held
the play window at 15 fps both ways (66.7 ms frames), so whole frames say nothing; these are profiler numbers.

### For the user
- **Common and Uncommon traps fall fast in a crowd.** Monsters brushing a leg, pylon or stand attack it from outside
  the blade's reach. An Uncommon arch lasted about 40–56 s at waves 5–8. A fence went from full to 44% in 30 s at
  wave 9. A group of 45 destroyed a Copper Coil Fence and an Iron Fire Bowl (360 health) in seconds at wave 7. That is
  their health by design: 0.8x a wall of the same odds for arches, 0.6x for fences and braziers.
- **Red damage numbers** are big hits (a quarter of a monster's health or more), so trap hits at low waves show red.
  Orange is below that.
- **Fences zap fliers; arches and braziers don't.** Braziers don't pull monsters in (D30).
- **The damage shares** (arch 0.8, fence 0.6, brazier 0.3 of a same-odds turret) are guesses, and the balance model
  (D20) doesn't count traps.
- **The sounds** (whoosh, chop, zap, roar, thump) are stand-ins: judge them by ear.
- **Not run:** Team Test, and the phone Index tooltip (scripted clicks land off target in the simulator).

## Studio check 2026-12-17: launch pads with no cooldown

"for launch board structures, anyone who steps on it getse launched, no cool down"
- **Players:** I was launched 10 times in a row by walking straight back onto the pad. Each lift-off came 0.12 s
  after landing; each flight took 0.77 s and landed 24 studs on.
- **Monsters:** in wave 12, all 26 ground monsters that touched the pad were thrown, the slowest 0.41 s after
  stepping on. The pad's log reads "threw 42 monsters back in 5 s"
  (`pad_nocooldown_wave14_boar_midflip.jpg`: a boar mid-flip over the pad, night, wave 14).
- **Server cost:** Heartbeat over the busy wave averaged 17.0 ms, worst 34.3 ms.
- **Owner check:** none in the code, so any player's pad throws anyone.
- **Output:** clean.
