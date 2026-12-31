# The castle rework: proposal (2026-12-31, waiting for the user's yes)

User, 2026-12-31: "the structures don't work togther and neither do the turrets, i want them to compliment eachother",
"it has to make sense, like a turret that drops logs that roll is increased damage by being higher up", "i want it to
feel like a gaem where u can actualyl build a sick looking castle with the stuctures u get. if u have to twist the rules
of how structures get used, how they are rolled, propose them to me".

Pictures: `grow.jpg` (one castle growing through a run) and `combos.jpg` (the combos). They are concept pictures drawn
outside the game (`concept/`: `npm i three@0.169`, then `node shot.js`), not screenshots.

## Why it feels lame now
- You may place 3 structures, and each is already a finished building. Nobody can build a castle out of 3 buildings.
- A turret on a Marble Fortress does the same as one on a Timber Shack: nothing about a structure changes a turret.
- Roles hit in different ways, but no turret sets anything up for another.

## The five rule changes
| | Now | Proposed |
|---|---|---|
| 1. What a structure roll gives | one finished building, placed once | a castle part, yours for the run: build it as many times as your castle size allows |
| 2. How much you can build | 3 structures, +1 every 25 waves | castle size: 12 parts, +1 every 2 waves, 60 at the end. The old 3 slots (+1 every 25 waves) become slots for special rooms |
| 3. What a rarer roll does | a different, bigger building | a better material. One tap rebuilds your whole castle in it, part by part. A part you already have gets a level (tougher), so no roll is wasted |
| 4. When a part breaks | gone for good | gone until the wave ends; you can put it back in the break. Its place in the castle size stays used until then, so you can't spam walls in a fight |
| 5. Where monsters go | straight at you, through whatever is in the way | to your gate, if your walls close. No gate: the weakest wall. So you choose where the fight happens |

Rolling itself (odds, Luck, tiers, cutscenes) and the turret slots (3, +1 every 25 waves, +1 a rebirth) don't change.

## The parts
All on one 12-stud grid, so everything lines up, joins and stacks: **Wall**, **Tower** (stack floors, any top: roof,
battlements, spire), **Gate**, **Keep** (2 x 2, the heart), **Bridge** (joins towers up high).

The **material** is the rarity, and it does something you can see:

| Material | Tier | What it does |
|---|---|---|
| Timber | Common | cheap; burns, so keep fire away |
| Stone | Uncommon | plain and tough |
| Iron | Rare | carries lightning along every joined iron part |
| Ice | Epic | chills whoever hits it; melts next to a Forge |
| Obsidian | Legendary | fire can't hurt it; attackers burn |
| Marble | Mythic | the toughest wall for its tier; heavy hits do less |
| Bone | Divine | ghosts can't walk through it |
| Crystal | Celestial | splits lasers |
| Starsteel | Cosmic | carries lightning and shrugs off fire |
| Astral | Infinite | all of it |

World-only materials take the places of the world exclusives (Sandstone, Coral, Cloud ...).

## Special rooms: what makes turrets work together
You roll them like everything else and hold 3 at a time (+1 every 25 waves). Each does one thing you can guess from
looking at it.

| Room | What happens | Works with |
|---|---|---|
| **Forge** | turrets on it or touching it shoot burning logs, arrows, bolts and bullets | Log Roller, Archer, Ballista, Gatling, Blaster |
| **Tar Kettle** (over the gate) | tips tar on whoever is at the gate: they slow down, and any fire sets the tar alight | Forge, Beam |
| **Water spout** | soaks monsters below the wall: lightning jumps to twice as many, frost freezes them solid. It also puts fires out | Tesla, Frost, Storm Spire |
| **Storm Spire** | must be the highest point. Lightning strikes it and runs through every joined iron wall into what touches them | Iron, Water spout, Tesla |
| **Crystal Tower** | aim a laser at it and it splits into four | Laser, Sniper, Beam |
| **Powder Store** | cannons, mortars and rockets touching it make blasts twice as wide. If it breaks, it blows a hole in your own castle | Cannon, Mortar, Rocket |
| **Barracks** | soldiers walk your walls as archers; with a Forge their weapons burn | Walls, Forge |
| **Bell Tower** | calls monsters to itself, so put it behind the gate | Gate, Tar Kettle, Blade Gate |
| **Blade Gate** | a gate with the swinging axe | Bell Tower, Tar Kettle |
| **Spike Moat** | spikes round the foot of the walls | Harpoon, Wind Fan |

## Turrets
- **Height matters, and differently for each.** Logs roll further, faster and harder for every floor they drop. Arrows
  and bolts reach further. Frost sinks, so from high up it spreads wider. Flames and beams want to be low, at the gate.
  Mortars don't care.
- **Three new turret kinds:**
  - **Log Roller:** drops logs that roll out through the horde. On the ground they barely move. They stop at walls.
  - **Harpoon Winch:** drags a big monster to the wall, into the spikes or under the blade.
  - **Wind Fan:** blows monsters back, and blows fire and frost further.
- **Turrets set each other up:**
  - soaked + lightning: the shock jumps twice as far;
  - soaked + frost: frozen solid;
  - frozen + a cannonball, a log or a hammer: it shatters and the shards hit the others;
  - tar or swamp gas + fire: it all goes up;
  - fire + wind: it spreads to the next monsters.

Every combo shows in the world (the wall sparks, the log burns, the beam splits). Placing something that will combo
draws a line to what it works with, so you see it before you drop it.

## Three castles this allows
- **Fire:** a Log Roller on a tall tower over a Forge, a Tar Kettle on the gate, a Wind Fan behind it.
- **Storm:** a ring of iron walls, a Storm Spire on the keep, water spouts all round.
- **Crystal:** one great laser and Crystal Towers at the corners.

## What happens to what we have
- 19 boring structures are already gone (2026-12-31): 9 props, 5 braziers, 5 launch pads.
- The other walls, barricades, rooms and platforms become materials: Crystal Bastion turns into crystal parts, Magma
  Rampart into obsidian ones. Their names and odds stay where they fit; the Index changes to parts x materials.
- Barracks, bells, axe arches and spiked rings become special rooms. The two-pylon lightning fences go: the Storm Spire
  and iron walls do that job and look better.
- Falling stacks, rooms you can walk through, turrets needing a clear line (D38) and manning a turret stay.

## Order of work
1. The parts, materials, castle size, the gate rule and rebuilding in the break. The castle look comes first: screenshots
   and critique rounds before any combo.
2. Log Roller, Forge, Tar Kettle and the height rule.
3. Water spout, Storm Spire, iron and frost (soaked, frozen, shattered).
4. Crystal Tower, Powder Store, Harpoon Winch, Wind Fan, archers on the walls.
5. Re-tune the balance model (D20) to the new rules: it knows nothing about combos or castles yet.

## Risks, and how each is handled
- **Lag:** 60 parts must not cost more than today's biggest set-ups (three Infinite fortresses are 27 big rooms). Parts are
  few-block models, and each step is measured in Studio at 300 monsters.
- **Too strong:** rebuilding for free and combos both help the player, so numbers stay low until step 5.
- **Old checkpoints:** a run saved before the change can't be turned into a castle. Its structures are removed and its
  turrets go back to the bag.
