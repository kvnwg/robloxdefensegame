# What makes the turrets and the castle work together (plan, 2026-12-31)

User, 2026-12-31: "the structures don't work togther and neither do the turrets, i want them to compliment eachother ... like a
sepcific type of turret might be buffed by a certain type of tower ... but it has to make sense". It takes the place of the material,
room and turret tables in `PROPOSAL.md`, which were made for the old turrets. **Built so far: step 1, the coats and what sets them off
(part 10), behind `GameConfig.Combos = false`.** The rooms aren't. What the engine had before is marked *(is there)*.

Three rules carry all of it:
1. **Look at it and you can guess it.** An animal gets fed by the Kitchen, metal takes the lightning, wet and cold makes ice.
2. **Things touch, no layout.** A room works for turrets that stand on it, on its sides, or on a part joined to it. No distances to
   learn, no fixed plan to copy.
3. **A combo is an extra hit you can see,** never a silent %, paid from a small purse of its own with a hard top (part 6). No combo
   holds, slows or moves anybody: only Grit does that, as today.

## 1. Eight things, four coats

A monster wears **one coat at a time**; a new one takes the old one's place. Who sets a coat off gets the extra damage.

| Thing | Who brings it | On the monster (coat, 5 to 6 s) | What sets it off | What ends it |
|---|---|---|---|---|
| **Fire** | Toaster, Potato, Disco Ball, Volcano, Cake, Dragon, Forge | **Burning** *(is there)*: flames | **wind** blows it on to the two behind; **food** next to it goes off at once | water, cold |
| **Water** | Bathtub, Whale, Water Spout | **Wet** *(is there)*: drips, darker | **lightning** hits twice as hard *(is there)*; **cold** freezes it through | fire dries it in a puff of steam (it doesn't burn yet) |
| **Cold** | Snowball, Snow Globe, Weather Jar, Ice House | **Frosted** (new): white and glittering | **heavy** breaks the ice: shards hit everybody within 6 studs (11 if it was wet before) | fire: it's wet then |
| **Sticky** | Tar Kettle | **Tarred** (new): black, dripping | **fire** flares up over everybody within 6 studs | water |
| **Lightning** | Weather Jar, Storm Spire, lightning fences | none | (sets off Wet) | |
| **Heavy** | whatever falls, rolls or slams: 26 of the 54 | none | (sets off Frosted) | |
| **Wind** | Tube Man, Tornado Jar, Weather Jar, Windmill | none | (sets off Burning) | |
| **Food** | popcorn, eggs, potato | none | (set off by Burning) | |

One more that needs no table: **a monster that is thrown takes its coat along.** Spring Glove, Monster Flinger, Fisherman, Flying
Saucer and Two Doors set a crowd alight by throwing a burning one into it.

Fire and water on the same side of the castle work against each other. That is wanted: with sides opening one by one (D41), one
side can be your hot side and the next your wet one.

## 2. Eight special rooms

They come out of normal rolls, lie on the ROLLED side of the shelf, and take one of today's structure slots (3, +1 every 25 waves),
so nobody has all of them. They are castle parts: they join, open into each other, carry turrets, crumble.

**Five that serve the turrets beside them:**

| Room | Its one action | Whom it serves | What it looks like |
|---|---|---|---|
| **Kitchen** | every 8 s the cook throws a snack up to a turret; its next go is a double one | whoever eats or is food: goat, monkey, chickens, hornets, frog, elephant, cat, whale, bear, dragon, the boss (a bone); bait for the Fisherman, cheese for the Mousetrap, another potato, cream for the cake | fat smoking chimney, copper pots in the window, a cook with a white hat in the hatch |
| **Forge** | what leaves it is red hot: whom it hits burns | solid things: boulders, logs, the glove, yo-yo, steel ball, dice, gravestones, stone fists, chessmen; coal for the train | dark stone, a glowing mouth, bellows that breathe, sparks from a square chimney |
| **Windmill** | its wind carries light things on: they come down a second time, 10 studs farther out | tube man, popcorn, paint, snowflakes, notes, paper, tornado, weather | round tower with four big cloth sails that really turn |
| **Storm Spire** | every 7 s lightning strikes its needle and runs down a copper wire into the turrets: their next hit jumps on to 4 more | metal: toaster, mousetrap bar, jack's spring, cannons, guns, bathtub, chest, lamp, rails, clock, saucer, computer, chain | thin dark tower, a copper needle, blue sparks running up |
| **Observatory** | its lens makes what comes from the sky a third wider | moon, stars, saucer, black hole, giant hand, genie's fist, the lamp's light, the replay | square tower, a dome with a slit, a huge glass lens that turns to the crowd |

**Three that put a coat on the monsters before them** (they do no damage; useless without somebody who sets it off):

| Room | Its one action | What it looks like |
|---|---|---|
| **Water Spout** | every 6 s its lion heads spit over the ground out to 16 studs: wet | blue-tiled tank on top, a stone lion's head in every outer wall |
| **Ice House** | every 7 s its doors open and a cold breath rolls out 16 studs: frosted | white ice blocks, low round door, icicles, blue light inside |
| **Tar Kettle** (sits on a gate or wall) | every 9 s it tips over the edge, 10 studs: tarred | a black kettle on a wooden crane over the battlements, slow bubbles |

The four you asked about, at the **Forge**: *Popcorn Pot*: the kernels are hot already, all pop as they land. *Snowball*: melts on
the way and bursts as warm water (wet, not frosted), so it is a bad neighbour and you see it dripping. *Fisherman's bucket*:
nothing; his room is the Kitchen. *Party Cake*: nothing, its candles burn already; it wants the Kitchen or a Tar Kettle.

**Odds: the 55 walls, rooms, barricades and platforms we have become the rooms.** With the castle on they only count for toughness,
so more than half of our structures would be dull to roll. Each keeps its id, odds, world and toughness, and becomes one of the
eight. No new items, and every room comes in several rarities, which it needs: a room with one fixed odds nearly stops coming once
your Luck has outgrown it (1 in 35 at Luck 1,000: 4% in 400 rolls). By odds; W = only in that world:

| Room | Which of today's structures |
|---|---|
| Kitchen | Timber Shack 4, Wildflower Wall 25 (W1), Barn Fortress 7K (W1), Marble Fortress 150K, Moonstone Hall 70B, Galaxy Hall 200Qa; W2, W4, W6 one each |
| Forge | Clay Brick Wall 18, Granite Keep 40K, Cobalt Bastion 8M, Prismatic Rampart 20Qa, Starforged 60Qi, Worldsmith 60Sx; W5 two |
| Windmill | Log Hut 5, Tower Hut 50, Thornwood 700K, Sky Citadel 550B, Celestine 1.2Qa, Starwheel 10Qi; W8 one |
| Storm Spire | Watchtower Post 1.5K, Iron Colossus 8B, Stormglass 3T, Pulsar 400Qi; W7 one, W8 two |
| Observatory | Aurora Deck 40B, Aegis Wall 200T, Halo Deck 5Qa, Nebula Dais 500Qi |
| Water Spout | Stone Keep 85, Stilt Platform 3.2K, Sunstone Palace 60M, Sunken Cathedral 80T, Eternity 30Sx; W2, W4 one each, W6 two |
| Ice House | Scaffold Deck 400, Crystal Bastion 220M, Dawnward 15T, Blackstar 1.5Qi; W3 two |
| Tar Kettle | Iron Gate 5K, Dragonbone 200B, Paradox 200Sx; W5, W7 one each |

Worked out from the game's own roll rules, in Grasslands: after the 20 free rolls of a new player (Luck 5) 71% have a Kitchen, 63%
a Forge, 68% a Windmill, 73% a Water Spout. After 400 rolls (about ten waves) every room has a 47% chance or better at any Luck from
5 to 100Qi, mostly over 90% (the Observatory from Luck 100M on, about when turrets from the sky come).

**A rarer one is not stronger, it serves more turrets:** 2 (Common to Rare), 3 (Epic to Mythic), 4 (Divine and up), nearest first;
for the three coat rooms: that many sides. Two of the same room beside one turret count once. Mutations count for toughness only.

## 3. Materials: none

Stone, timber, sandstone and marble stay looks. No material does something with the new turrets that one can see and a room
doesn't do better, and a material with a strength makes everybody build in the same colour. What the *shape* does is enough:
- **Height** *(is there)*: goat, logs and Fisherman hit harder from higher up (0.8x on the ground, 1.25x from two storeys, 24 studs),
  the Yo-Yo's string gets longer. It's in the DPS on their cards already, so it isn't counted as a combo.
- **A gate** *(is there)*: monsters go for it, so that's where they stand thickest: Mousetrap, Cat and Tar Kettle belong there.
- **Walls** *(is there)*: pinball and boulders bounce off them, they stop logs and the train.

## 4. All 54 turrets

"Snow" = anything that frosts, "fire" = anything that burns. *(is there)* = works today.

| Turret | Room | Also goes with | Because |
|---|---|---|---|
| **Common:** Wobbly Tube Man | Windmill | Giant Toaster | he is a fan: a slap blows the fire on to the next two |
| Rock Goat | Kitchen | a tall tower *(is there)*; snow | goats eat anything; boulders break ice |
| Spring Glove | Forge | Giant Toaster | punches a burning one into its friends |
| Giant Toaster | Storm Spire | Popcorn Pot | it's a metal box with a plug; its fire cooks the corn |
| Giant Mousetrap | Kitchen, Storm Spire | Banana Monkey; your gate | more cheese; a steel bar; it snaps shut on the heap that slipped |
| **Uncommon:** Log Roller | Forge | a tall tower, Tornado Jar *(both are there)*; snow | burning logs |
| Popcorn Pot | Forge, Windmill | Giant Toaster | heat pops it, wind scatters it |
| Banana Monkey | Kitchen | Hot Potato | eats; those that slipped lie close together when it goes off |
| Giant Yo-Yo | Forge | a tall tower *(is there)*; snow | breaks ice on the way out, hits the rest on the way back |
| Chicken Coop | Kitchen | Giant Toaster | corn; an egg beside a fire goes off |
| **Rare:** Snowball Roller | Water Spout | Log Roller, Rock Goat | wet ones freeze through, heavy things break them. **The first combo most players find** |
| The Fisherman | Kitchen | a tall tower *(is there)*; Snowball Roller | bait; a frosted one shatters where he drops it |
| Jack-in-the-Box | Storm Spire | Baby Volcano, lightning fence | a spring of steel; they run back through the lava and the line |
| Paint Popper | Windmill | Hungry Chest, war bell | paint flies on; three of one colour need to stand close |
| Hornet Hive | Kitchen | Popcorn Pot | syrup; it grows by kills, corn finishes the weak ones |
| **Epic:** Junk Cannon | Storm Spire, Forge | snow | pans and boots are metal and heavy |
| Garden Gnomes (W1) | Kitchen | snow | they steal the pie when you don't look; flowerpots break ice |
| Hot Potato | Kitchen | Tar Kettle | another potato; a tarred catcher flares up |
| Frog King (W4) | Kitchen | snow | eats; the belly flop breaks a whole pond of ice |
| Monster Flinger | Kitchen | Giant Toaster | peanuts; throws a burning one into the crowd |
| Human Cannonball | Storm Spire | snow | an iron barrel; you land with a slam |
| **Legendary:** Disco Ball | Storm Spire | Tar Kettle | runs on electricity; its beams light tar |
| Giant Cat | Kitchen | snow; your gate | fish; lies down on frosted ones |
| Baby Volcano (W5) | Tar Kettle | Tube Man, Rewind Clock | lava lights tar, the fan spreads it, time walks them through it twice |
| Hungry Chest | Kitchen, Storm Spire | anything wide: Cat, Mousetrap | hungry; it gathers the crowd for the others *(is there)* |
| Pinball Cannon | Storm Spire, Forge | many walls *(is there)*; snow | a steel ball |
| Party Cake | Kitchen | Tar Kettle | baked; rockets light tar |
| **Mythic:** Dice Thrower | Forge | snow | a red-hot die, one bang after another |
| Wanted Poster | Storm Spire | your strongest single hitter *(is there)* | guns; he pays the same again for every hit on the wanted one |
| Genie Lamp (W2) | Observatory, Storm Spire | snow | a fist from the sky; anvils; a brass lamp |
| Giant Bathtub | Storm Spire | Weather Jar *(is there)*; Snowball Roller | a copper tub: its wave is live |
| Shrink Lamp | Observatory | everybody *(is there)* | a lens for a lamp; tiny ones take 1.5x from all |
| Grave Digger | Forge | Cat, Mousetrap at your gate *(is there)* | a glowing shovel; he raises who dies near him |
| **Divine:** Castle Giant | Forge | a second Castle Giant *(is there)*; snow | red-hot fists |
| Ghost Train | Forge, Storm Spire | snow | coal for the boiler; rails |
| Snow Globe (W3) | Windmill | Moon Winch, any heavy one | snow drifts on; everything in the lane is ready to break |
| Two Doors | Kitchen | Baby Volcano | the door bites; put the blue door where they land in the lava |
| Haunted Organ | Windmill | (only its room) | wind in its pipes: every note once more |
| Tornado Jar | Windmill | fire, water, snowballs, logs *(all are there)* | wind on wind |
| **Celestial:** Dragon Egg | Forge, Kitchen | Tar Kettle | "keep it warm"; its fire lights tar |
| Chess Master | Forge | snow | iron men, red hot; the knight lands hard |
| Rewind Clock | Storm Spire | Baby Volcano, rings, axe arches *(is there)* | brass wheels; they walk through all of it again |
| Weather Jar | Windmill, Observatory | Water Spout | its thunder wants them wet; it can frost them too |
| Pop-Up Book | Windmill | snow | paper; the dinosaur stamps on ice |
| **Cosmic:** Moon Winch | Observatory | Snow Globe | the biggest hammer for the most ice |
| Land Whale | Kitchen | Weather Jar *(is there)*; whatever a Storm Spire charges | a bucket of fish; it wets a whole lane |
| Copycat | its neighbour's room | its neighbour *(is there)* | what serves the one it copies serves it too |
| Flying Saucer | Observatory, Storm Spire | snow; fire | drops cows on ice, and burning ones on the rest |
| Star Bear | Observatory, Kitchen | snow | made of stars, and it's a bear: honey |
| **Infinite:** The Cursor | Storm Spire | snow | a computer; the error windows fall over hard |
| Pocket Black Hole | Observatory | Party Cake, anything wide | draws them into one heap *(is there)* |
| Playtime | Observatory | snow | the hand comes from the sky; blocks are heavy |
| Instant Replay | Observatory | everything *(is there)* | a camera has a lens; more to film |
| Boss on a Leash | Kitchen, Storm Spire | snow | a bone; an iron chain |

**The first ten minutes.** A new player has the 20 free rolls and two or three waves. After 60 rolls 93% or more have a Snowball
Roller, and as many something heavy (logs, Fisherman): white monsters, a log, crash. That needs no room at all. Next come the Kitchen
with monkey or chickens, and the Forge with logs.

## 5. How one sees it (no text, no pop-ups, D34)

- **Before placing.** From the ghost of a turret or room a line of small cubes runs to each thing it would work with, in the
  colour of the room or coat, always from the giver to the taker; both ends glow at the edges. Out of touch: no line. A room that has
  its 2 turrets shows no line to a third. On its card, turret or room, small pictures under the stage show what it goes with.
- **Afterwards on the building,** something real joins them: a copper wire from the needle to the toaster, a red glow in the
  stones beside the Forge, a plate on the Kitchen's sill.
- **While it happens.** Monsters wear their coat. Every set-off has its own look and sound: shards, a flare, a blue arc, steam.
  The cook throws, the kettle tips, the sails speed up a moment before. Coats are drawn in cubes on the 40 nearest monsters, the
  rest only change colour (first guess for phones, must be measured).
- **Afterwards.** The card of a placed turret shows "1.2M dealt" today; under it "260K of it with" and the picture of the room or
  turret. Run Stats gets one line: your best pair.

## 6. How strong

Every turret gets a second, small **combo purse**. It fills with 0.3 s of the turret's own DPS a second for each combo that works
for it, **0.6 s a second at most**, and holds 3 s. Every extra hit is paid from it; when it's empty the hit is just a normal hit. The
hit limit (1.5 s; elite 3, boss 6) stands. So one combo can't be more than 1.3x and all together not more than 1.6x of what the bench
measures without them, whatever players come up with. A cheap turret can't lend an expensive one more than that either.

| Combo | What the extra hit is | Aim in the bench (crowd) |
|---|---|---|
| Kitchen | the next go again, at once | 1.25 |
| Forge | 3 s of burning on whom it hits | 1.2 |
| Windmill | the same hit again, a little weaker, 10 studs on | 1.2 |
| Storm Spire | a jump to 4 more; wet ones twice as hard | 1.2, wet 1.3 |
| Observatory | a third wider, everybody on the rim too | 1.2 |
| Frosted + heavy | shards: half the hit to all within 6 studs | 1.25 |
| Wet + lightning | twice as hard (today outside any purse; moves into this one) | 1.3 |
| Burning + wind, food or a throw | the fire on two more; all kernels or eggs at once | 1.15 |
| Tarred + fire | burns 2 s more, and everybody within 6 studs with it | 1.25 |
| Coat rooms | nothing by themselves | 1.0 |

- **Under 1.1 is thrown out or made stronger:** then nobody sees it. **Over 1.3** fails the bench, everything at once over 1.6 too.
- **Grit:** the bench runs each combo with and without; time held, slowed and moved may not go up.
- **Piloting** (up to 2.25x) doesn't fill the combo purse faster: 2.25 + 0.6 at most, not 2.25 x 1.6.
- **The balance model** gets one number, the share a normal player's castle adds at a wave (my guess: 1.05 at wave 10, 1.15 at 50,
  1.25 at 99; to be measured). I would let monsters grow by half of it, so that a castle built only for its looks still gets through.
- When a room falls its combos stop at once: a reason to care where it stands.

## 7. No best castle

| | **The High Crag** | **The Hot Gate** | **The Storm Yard** |
|---|---|---|---|
| Shape | two or three narrow, very tall towers | one long low wall with a single gate | a wide ring of low towers round an open yard |
| Rooms | Ice House, Kitchen | Tar Kettle over the gate, Forge, Windmill | Storm Spire in the middle, Water Spouts facing out |
| Turrets | goat, logs, Fisherman, cat, moon | toaster, popcorn, cake, volcano, dragon | toaster, pinball, bathtub, train, saucer |
| How it feels | cracks and falling things | everything in front of the gate burns | blue flashes from tower to tower |
| Weak spot | little at its own feet; few walls to break | anything that flies; a second side opening | nothing works until it has two rooms; few turrets per side |

They can be equal because all have the same top (1.6x). That will be checked, not believed: the three run the same waves in the bench
with turrets of the same odds, and none may do over 10% more than another. A fourth, "no combos, just pretty", must still hold the
waves the model gives a normal player.

## 8. What is thin

- **Heavy + ice carries about 20 of the 54.** It is the easiest to understand, but the same crash. Better one good one than 20 poor ones; the
  shards should look different by size at least.
- **Frosted monsters still walk and tarred ones aren't slower.** Players will expect both. A freeze would have to be paid from Grit
  like any hold; I'd leave it out until one sees whether it's missed.
- **Tar has one source** (the Kettle), and the Haunted Organ only its room. Party Cake cream could be a second tar later.
- **A room does the same to every turret it serves,** so the 12th hot thing may feel like the first.
- **Four Commons are hardly ever seen.** New players start with the Iron die (Luck 5), and rolls skip whatever is easier than your
  Luck: after 100 rolls only 1 to 2% of players have seen the Tube Man, the Goat or the Glove; the Toaster 95% at Luck 5, but 2% once
  the first Luck upgrade is bought. Their combos are real, but not the first ones. That is about the rolling, not this plan.
- **All strengths are aims,** nothing is measured. Coats on 300 monsters on a phone is the biggest open question.
- **Left out on purpose:** a Powder Store (its turrets all have a better room; "blows up when it falls" may come back), a Crypt
  (Grave Digger and Instant Replay do it already), a Music Room, anything that pays Coins.

## 9. Needed from others, and the order

**Turret builders:** (a) two words in each turret's data: `Goes` (Eats, Solid, Light, Metal, Sky) and `Hits` (Heavy, Wind, Food; Fire,
Water, Snow, Ice and Lightning are in the hits already); I hand over the list for all 54. (b) three calls from `TurretActs` into a new
`Services/Combos`: when a hit lands, when a blast or share is done, when an act asks for its budget. With that, the rooms need no
change in any act. (c) only in four acts: popcorn, eggs and potato ask whether a fire is beside them; the Snowball Roller melts at the
Forge. (d) in the shows: a turret can be "hot", "live" or "fed" (its loose cubes glow, spark, or it chews).
**Looks builder:** the eight rooms from the lines in part 2, and the wire, glow and plate from part 5.
**A rule to agree on:** rolled structures that are destroyed are gone for good today. These rooms are castle parts, so I'd have them
stand again when the wave ends like the rest of the castle. Barracks, bells, arches and rings stay as they are.

**Order, behind `Castle.On`:** 1. the coats (Frosted, then Tarred), the combo purse and its tests: the whole table of part 1, limits,
Grit. 2. Kitchen, Forge, Windmill, Water Spout as plain boxes: the four a new player meets first, and one of each sort. 3. the lines in
the ghost, the cards. 4. the bench for each combo and the three castles. 5. Storm Spire, Ice House, Tar Kettle, Observatory.

## 10. Step 1: what is built (2026-12-31)

Everything waits for `GameConfig.Combos = true`. It needs no castle. With it off no line of `Services/Combos` runs (tested for all 54).
The special rooms will need `Castle.On` as well.

| Where | What |
|---|---|
| `Shared/Data/Combos` | all numbers: coats, purse, set-offs, `Goes` / `Hits` / `Break` for the 54 turrets, how coats look, how much may be drawn |
| `Services/Combos` | the coats, the combo purse, what sets a coat off |
| `Services/TurretActs` | only calls it: where a hit lands, a blast is over, something is lit, soaked or thrown; new for acts: `t:FireAt`, `t:Cooked` |
| `Controllers/TurretFx/Coats` | the colour of every coated monster in view, cubes on the nearest 26 (phone 14, Performance 8) |
| `Controllers/TurretFx/SetOffs` | ice that breaks, flare, gust, bolt, steam, food; 90 pieces at once at most (phone 50, Performance 24) |

**How ice breaks** (`Break` in the data, so the 26 heavy ones don't all look the same): **Row**, a log ploughs through: spikes of ice
stand up to both sides behind it; **Ring**, the moon, the whale: a crown of spikes jumps up all round; **Chip**, boulder, yo-yo: one
after another, and its spikes run on behind each; **Split**, the mousetrap: the whole block falls apart in two halves.

**Food:** a kernel beside a burning monster sets off its whole handful in a rattle; an egg there goes off at once; a potato can't be thrown on
by one that burns already and goes off in its hands, as wide as with all its throws. The fire has to be somebody else's.

**Measured** (`tools/turrets/combo_bench.luau`: the same hordes with and without, walls 0, 8 and 24):

| Pair | times as strong | aim |
|---|---|---|
| Snowball + Log Roller / Rock Goat / Yo-Yo / Mousetrap | 1.30 / 1.29 / 1.32 / 1.31 | 1.25, 1.3 at most |
| Ice House (made up in the bench) + Log Roller / Rock Goat / Frog King | 1.25 / 1.25 / 1.29 | 1.25 |
| Snow Globe + Moon Winch | 1.34 | 1.25 |
| Tar Kettle (made up) + Toaster / Hot Potato | 1.18 / 1.21 | 1.25 |
| Toaster + Tube Man / Popcorn / Chickens / Hot Potato / Spring Glove | 1.27 / 1.30 / 1.29 / 1.23 / 1.15 | 1.15 |
| Water Spout (made up) + Weather Jar on thunder | 1.30 | 1.3 |

The purse is the hard top: a combo pays out 0.30 of what the turret does by itself, whoever plays it; a little over 1.3 is kills that waste
less. Monsters are held, slowed and moved no more than without (the bench checks it). Changed after measuring: the first flare was only
worth 1.07, so now it hits at once and then burns; a thrown burning monster lights 4 instead of 3.

**Many monsters** (`coat_cost.luau`, 300 walking, 60 new coats a second): desktop about 137 cubes on monsters and 53 property changes a
frame, phone 66 and 46, Performance 23 and 32; all 300 frosted in one frame: at most 154. The cubes are welded to the monster, so no script moves them.
They come off the budget of the turrets' shows. **What Lune can't say:** what welding a cube to a walking monster costs in Roblox. That is the
first thing to measure in Studio.

**Stays as it was:** the white flash of a hit goes over the coat and back to it (D22), a dying monster falls in its coat, elites keep
their ring and badge (D35), the red glow of the clock lies over it (D36; it is a Highlight and doesn't touch colours).

Pictures: `combos/snowball-log.jpg`, `combos/toaster-tar.jpg`, each also `-phone.jpg`; `combos/ice.jpg` the four ways
(row, ring, chip, split); `combos/set-offs.jpg` flare, gust, bolt, steam, food; `combos/coats.jpg`, also with the white flash of a hit.
How to look: `COMBOS=1` with `tools/turrets/pictures.sh`; scenes `Coats` and `SetOffs` in `film.luau`.

First round of criticism: icicles like antennas, tar like a belt, shards so small that nobody saw them. Second round: the flame looked
like a party hat, lightning on a wet one was nearly invisible, the trail of a boulder's ice began beside the wrong monster, flares hid each
other when a whole lane goes up. All changed. Still weak: the gust on a single monster is small, and one hardly sees food go off behind a
crowd; both have to be judged in Studio.

**The legs of a bridge** (they are drawn, one walks through them): left that way. They stand on the walk of the part below, a pair of
1.5 studs with 1.5 studs between them. Solid, they would shut the walk under the bridge for a player, and with it a way the castle rules
count as open.
