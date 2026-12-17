# Barracks: design review (2026-12-16)

The ask: "Add the Barracks" (docs/FIXES.md). The barracks building, its soldiers and their poses were reviewed in
three rounds each. There was no Studio on the machine that built them, so every picture here is an **offline render**:
`tools/barracks/harness.luau` builds the real models from `src/` with Lune (the same code Studio runs) and
`tools/barracks/render.py` draws them. The renderer gets shapes, sizes, colours and part counts right, but not Roblox's
lighting, materials or Neon bloom. **Final sign-off needs Studio screenshots** (desktop and phone): see BRIEF.md, Test.

How to read the sheets: every model on one sheet is drawn at the same scale, so sizes compare. "parts" is the real
part count of the model.

## The building

### Round 1 (`round1-buildings.jpg`)
A gabled hall per tier, 13 to 28 studs wide, 99 to 139 parts.

Critique:
- It read as a **generic cottage**: a house with a door, not a place soldiers come from.
- The open door leaves stuck out of the front like flaps and looked broken.
- Common to Epic differed only by colour and size.
- The crossed swords on the gable were thin lines; from the game camera they vanished.
- The crystals on the roof of the rarer tiers looked like candles, and the sparkles around the Cosmic and Infinite
  ones read as confetti.
- A dark step in front of the plinth looked like a hole.
- Common was brown walls under a brown roof: no contrast.

### Round 2 (`round2-buildings.jpg`, `round2-buildings-close.jpg`)
Fixes: a gateway with pillars and a lintel and a portcullis hanging in it (no door leaves); round shields along the
side walls; a thatched roof for Common; a big emblem disc with chunky crossed swords on the gable; pennants from Epic,
a bell tower from Legendary, a glowing crystal spire from Divine, a crown of crystals from Cosmic (no more confetti).
The weapon rack and the training dummy on the porch stayed from round 1.

Critique:
- Much more of a barracks: the gate, the shields and the dummy say "soldiers live here".
- **The rack and the dummy stood in front of the banners**, so spears crossed the banner emblems: cluttered.
- The Legendary roof turned **brown** in shade (the roof is a darker shade of the tier colour, and darkened orange is
  brown).
- Every tier is the same gabled-hall silhouette; rarity shows in colour, size and what grows on the roof.

### Round 3 (`round3-buildings.jpg`, `round3-buildings-close.jpg`): current
Fixes: the rack and the dummy moved to the front edge of the porch (a small training yard), clear of the banners;
orange and yellow roofs keep their brightness. The sheet now shows all 14, the world exclusives included.

Critique (honest, what is still weak):
- Banners, emblem and gate now read cleanly; the roofs read as their tier colour.
- **The silhouette is still one gabled hall for every tier.** Size, the bell tower, the spire and the crown carry the
  rarity. I kept it: a barracks is a building the player recognises at a glance, and the rarer ones are clearly bigger
  and taller (the Infinite citadel is 28 x 21 studs, more than twice the Common camp).
- **The world exclusives differ from their tier siblings mostly in wall colour and material** (Sandguard: sandstone,
  Bogwarden: dark swamp wood, Frostwatch: pale ice, Emberguard: basalt). They follow each world's structure look, so
  they match the other structures of that world, but they have no world motif of their own (no domes, icicles or lava
  cracks).
- Legendary (orange-gold roof) and Divine (bright gold metal roof) are close in colour; the Divine spire tells them
  apart.
- The weapon rack is small: from far away it reads as a little fence.

## The soldiers

### Round 1 (`round1-soldiers.png`)
Five looks in the voxel monsters' proportions (big head, short body, stubby legs), dressed by tier: Militia (Common,
Uncommon), Footman (Rare, Epic), Knight (Legendary, Mythic), Paladin (Divine, Celestial), Champion (Cosmic, Infinite).

Critique:
- Weapons stuck straight out in front and were hairline thin: spears and swords disappeared at game distance.
- The Footman's and Knight's shields covered the whole front, so each read as a coloured box with a head.
- The Militia's iron hat read as a **fedora**.
- The Paladin had almost no tier colour (white and gold only).
- The Champion's greatsword was too thin to feel "great".

### Round 2 (`round2-soldiers.png`)
Fixes: weapons held upright at the side, thicker, with bigger spear heads and wider blades; shields moved to the side
on the left arm, so the tabard in the tier colour shows on the chest; a smaller Militia hat; a tabard and cape in the
tier colour on the Paladin; a wide greatsword with a glowing edge for the Champion.

Critique:
- Tier colours read on every look; the five families are easy to tell apart.
- The Militia hat **still read as a hat**, not a helmet.
- The **Infinite Champion's glows were mixed rainbow colours** on different parts (yellow and cyan shoulders, red edge):
  random rather than deliberate.

### Round 3 (`round3-soldiers.png`): current
Fixes: the Militia wears a round steel kettle helm (a dome on a wide brim) seated on the top of the head; the Infinite
Champion glows in one mirrored palette (cyan edge and chest gem, violet shoulder crystals, a gold belt).

Critique:
- The Militia now reads as a soldier at a glance.
- The Champions are dark (dark crystal plate). On grass they read well thanks to the glow; **in a crowd of dark monsters
  they may read less well**. Their health bar (blue) and glowing edges help. Check in Studio.
- 16 parts (Militia) to 20 parts (all others): within the 20-part budget.

## Poses (`round1-poses.jpg`, `round2-poses.png`, `round3-poses.jpg`)
Each look in its key poses from `Util.SoldierPoses`: rest, walk, guard, wind-up, blow, hit taken. Posed the way
Roblox does it (Motor6D `Transform`), so this is exactly what SoldierController writes. A wrist joint turns the weapon
in the fist, so the blade angle is part of every swing.

Round 1 critique:
- Footman and Knight **wind-up hid the blade behind the head**: no readable "raise".
- Their chop blow was **too flat**: it looked like a poke, not a chop.
- The Paladin's wind-up **hid the hammer behind his back**.

Round 2 fixes: the sword is raised and tipped back over the shoulder in the wind-up and comes down about 25 degrees
below level in the blow; the hammer goes high over the shoulder and slams down in front.

Round 3 (`round3-poses.jpg`, current code with the round-3 helm and colours): every swing reads as wind-up then blow.
Still weak: the **hit-taken flinch is small** (a short recoil; on screen it lasts 0.24 s), and the Champion's sweep is
foreshortened from this camera angle.

## Squads at their barracks (`squads.jpg`)
Five barracks with their full squads at the rally line, 6 studs in front, as BarracksService lines them up (guard pose).

Critique:
- The squad clearly belongs to its barracks: same tier colours.
- **Soldiers are small next to the building** (about 4 to 5 studs tall, like the regular monsters; the halls are 11 to
  19 studs tall). That fits "little soldiers", but it means they need their tier colours, the health bar and the hit
  sparks to read in a horde. Check this on a phone in Studio.

## Studio check (2026-12-17, PC)

The models above were built offline; this is the first time they ran in Studio (Grasslands, solo, in-memory saves).
Every check in BRIEF.md except co-op (10, needs 2 players) was run. Pictures are `studio-*.jpg` in this folder.

### Checks
| # | Check | Result |
|---|---|---|
| 1 | Clean start | No errors from the barracks scripts; the Barracks kit put all 14 into the bag. |
| 2 | Placing | A Footman Hall turned 0 faces its gate to -Z (rally 9 studs out). A Militia Camp pointed past a fence's side snapped flush and faced away from it. A barracks at a shack's centre and a fence at a barracks' centre were refused ("Something is in the way"). A 4th structure was refused (cap 3/3). |
| 3 | Muster | Militia Camp: soldier 1 at 1.3 s, soldier 2 at 2.5 s, the pill counting SQUAD 0/2, 1/2, 2/2. A Footman Hall lined its 3 up 9 studs out. |
| 4 | In a horde | Footman Hall on the south road, waves 45 and 46: 37 kills, 43.2K damage, 1 lost and retrained, then the hall was knocked down late in wave 46. Militia Camp on the east road at wave 47: no kills, both lost, camp destroyed (militia are a speed bump that late). Eternal Legion Citadel: 54 kills in its first 10 s, then 45 to 60 every 10 s, none lost. Every log line type showed (trained, lost, 10-second totals, is gone, report). |
| 5 | Screenshots | Two rounds, below. |
| 6 | Frame time | Table below. |
| 7 | Move, sell, hit | Moved hall: the squad walked after it (about 3 s). Sold camp: it and its soldiers went, +1 Coin (debug items carry SellValue 1); no "is gone" line, because that line only prints for a squad that killed or lost someone. Hit structure 30% by the Citadel: 100% to 70% on its tag's bar, all 5 soldiers kept fighting. |
| 8 | Fliers, bosses | 8 Gnat Swarms passed within 22 studs of a squad untouched, while all 33 ground monsters near it were hit. The wave-60 boss walked into the Citadel's squad and died there (171.6K to 0, no turret in reach). "A boss fights a soldier even when 3 already do" can't be seen from outside. |
| 9 | Checkpoint | Knights' Hold placed at wave 65; wave 75 cleared (checkpoint), killed, back to the lobby, CONTINUE: wave 75, the hall stood where it was and mustered 3 new knights. |
| 10 | Co-op | Not run (needs 2 players). |

### A bug the check found (fixed, commit fec4315)
Every kill of a monster that was fighting a soldier threw "tables cannot be cyclic" in `EnemyService` remove: the
Died BindableEvent copied the monster's state, whose Target looped back (soldier, squad, soldiers). The kill paid
nothing and stopped the soldiers' step for that frame (0 kills, 14.3K damage in 30 s). Died now carries only the
fields its listeners read; after the fix: 15 kills in 20 s, gold dropped from soldier kills, clean Output. The same
loop can happen for a monster hitting a room that carries turrets (Children, Host); that case follows from the code
and is fixed by the same change, but it wasn't seen. The same commit made the cap message say "Structure limit"
(it said "Wall limit" for rooms, rings and barracks too).

### Round 1 (`studio-r1-*.jpg`)
- `studio-r1-lane-night.jpg`, `studio-r1-citadel-night.jpg`: footmen at their hall in a night horde; the citadel's
  champions mustering.
- `studio-r1-champions-black.jpg`: **the Champions were flat black boxes in the sun.** 6 of their 20 parts were
  #282834 Metal; Metal renders that dark as black with no shading, so the shape vanished and they read as holes
  among dark monsters (the round-3 worry above, confirmed).
- `studio-r1-champion-study.jpg`: 4 recolours on the live squad (indigo Metal, indigo SmoothPlastic, violet
  SmoothPlastic, slate SmoothPlastic, plus the original). Metal flattened every colour; the SmoothPlastic ones show
  the shapes. Picked deep indigo (Cosmic: a deep violet from its cloth), SmoothPlastic, with lighter pauldrons
  (`SoldierModels` LOOK.Champion, commit 77aee0f).
- `studio-r1-citadel-hit.jpg`: the tag "INFINITE 2.4T DPS SQUAD 5/5" with the health bar at 70%.

### Round 2 (`studio-r2-*.jpg`, after the recolour)
- `studio-r2-infinite-champions.jpg`, `studio-r2-cosmic-champions.jpg`: the plate now reads as indigo armour with
  visible arms, belt and pauldrons; the cyan seams and greatsword edges stay the accent. Cosmic reads violet-blue
  against its violet hall.
- `studio-r2-lane-day.jpg`: a Rare hall's footmen in a day horde from behind the line: the squad reads by its steel and
  blue, and the tag "RARE 632 DPS SQUAD" sits over the roof.
- `studio-r2-militia-hurt.jpg`: a hurt militia with its blue health bar over its head, at night.
- `studio-r2-soldier-falls.jpg`: a militia tipping over in a puff of dust in its own brown, while a Grizzly Brute
  stands over it; the camp's tag above reads "COMMON 44 DPS SQUAD 1/2" with the orange training bar.
- `studio-r2-knights-tag.jpg`: the Knights' Hold and its tag "LEGENDARY 394K DPS SQUAD 3/3", readable at 30 studs.
- `studio-r2-bag-cards.jpg`: bag cards "Barracks" with a SQUAD DPS caption and a big number (2.41T for the Citadel).
- `studio-r2-index-tooltip.jpg`: an uncollected barracks in the Index: a hall silhouette, "???", "Not collected yet",
  "1 in 6".

Critique:
- Fixed: the Champions no longer vanish. In the sun they are the clearest soldiers on the field.
- The fall reads (tip over, dust in the soldier's colour), but in a crowd it is quick (0.9 s) and small; it is a
  detail you catch, not a beat you feel. Kept: a louder death would fight the monsters' own deaths for attention.
- When a barracks is destroyed or sold, its soldiers disappear at once instead of falling. The brief asks for
  "soldiers vanish" on a sale; for a destroyed barracks a fall would be nicer. Left as is (a follow-up if wanted).
- The bag cards show every barracks as the same hall in different colours (the world exclusives too): the open point
  from round 3 stands.

### Phone (`studio-phone-lane.jpg`, `studio-phone-squads.jpg`, iPhone 17 Pro emulator)
- The two halls and their tags read well from the player's camera; "MYTHIC 4.28M DPS SQUAD 4/4" is readable.
- **The soldiers are small on a phone**: about 12 to 16 px tall from the default camera, the size of the player and
  the regular monsters. They read by colour and by the health bars, not by their gear. Making them bigger would
  break the scale with the monsters they fight, so I left them.
- A barracks on the left of the lane puts its tag under the left rail (Index, Quests tiles); tags are world
  billboards under the HUD, so this depends on where you stand.

### Frame time (Studio, server and client on one PC)
| Setup | Soldier step (avg / max) | Server Heartbeat (avg / max) | Physics | Client Heartbeat |
|---|---|---|---|---|
| No barracks, about 207 monsters | - | 6.53 / 10.11 ms | 0.31 ms | 3.55 ms (271 monsters) |
| 15 soldiers (3 Citadels, the per-player cap), about 188 monsters | 0.52 / 0.66 ms | 6.24 / 9.12 ms | 0.30 ms | - |
| 40 soldiers (Soldier stress, the server cap), about 194 monsters | 1.32 / 1.70 ms | 6.94 / 10.69 ms | 0.29 ms | 3.63 ms |

The per-player cap costs about 0.5 ms a frame. The server cap costs 1.3 ms, above the "well under 1 ms" the brief
expected (Lune measured 0.5 to 0.8). The server's Heartbeat stays inside the noise of the horde itself. The script
profiler wasn't run; `--!native` on BarracksService is the first thing to try if 40 soldiers ever matter (only a
4-player co-op run can reach it).

## Studio check 2026-12-17: harder hits and longer reach

**Damage** ("barrack soldiers should also do more damage").
- **Live data:** `Data.Barracks.DpsFrac` reads 1.2. Squad DPS doubled with it: Militia Camp 88.7 (was 44.3),
  Pikeman Lodge 250 (was 125), Knights' Hold 788K (was 394K), Eternal Legion Citadel 4.81T (was 2.41T).
- **Live attribute:** a placed Knights' Hold (Keen) carries SquadDps 787,500, and its tag reads "788K DPS, SQUAD 3/3".
- **Kills:** 17 to 38 kills per 10 s in waves 14 to 16.
- **Not measured:** a before/after kill rate. The 0.6 version is no longer in Studio, and the hit size comes from the
  same number the tag shows.

**Range** ("barracks should have bigger range for the soldiers to walk up to enemies and fight them").
- **Live data:** Engage 36 to 56, `Fight.LeashExtra` 16.
- **In wave 15:** a Knights' Hold soldier went 40.7 studs out from its line (132 kills). The old maximum was
  22 + 8 = 30.
- **Capture:** `range_doubled_knight_out_at_horde_wave16.jpg` shows a knight fighting at the horde well in front of
  the barracks.
- **Militia Camp:** went at most 14.3 studs out (few monsters came near it) and was then destroyed by monsters.
- **Output:** clean.
