# What makes the turrets and the castle work together (plan, 2026-12-31)

User, 2026-12-31: "the structures don't work togther and neither do the turrets, i want them to compliment eachother ... like a
sepcific type of turret might be buffed by a certain type of tower ... but it has to make sense". It takes the place of the material,
room and turret tables in `PROPOSAL.md`, which were made for the old turrets. **Built so far: step 1, the coats and what sets them off
(part 10), behind `GameConfig.Combos = false`, and all eight rooms (parts 11 and 12), behind that and `Castle.On`.** What the engine had
before is marked *(is there)*.

Three rules carry all of it:
1. **Look at it and you can guess it.** An animal gets fed by the Kitchen, metal takes the lightning, wet and cold makes ice.
2. **Things touch, no layout.** A room works for turrets that stand on it, on its sides, on a part joined to it, or on the ground right up
   against it. No distances to learn, no fixed plan to copy.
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
| **Tar Kettle** (sits on a gate or wall) | every 8 s it tips over the edge, 14 studs: tarred | a black kettle on a wooden crane over the battlements, slow bubbles |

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

Rolled out with the game's own rules (Luck badges too), in Grasslands, for a new player on the Wooden die (Luck 1, since 2027-01-01):

| After | Kitchen | Windmill | Forge | Water Spout | Ice House | Storm Spire | Tar Kettle |
|---|---|---|---|---|---|---|---|
| the 20 free rolls | 81% | 75% | 52% | 24% | 6% | 1% | 1% |
| 60 rolls | 99% | 99% | 89% | 55% | 17% | 5% | 1% |
| 400 rolls (about ten waves), still at Luck 1 | 100% | 100% | 100% | 99% | 72% | 27% | 11% |
| 400 rolls at Luck 5 | 100% | 100% | 100% | 100% | 99% | 80% | 42% |

More Luck brings the last three; the Observatory comes from Luck 100M on, about when turrets from the sky do.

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
| **Common:** Wobbly Tube Man | Windmill | Giant Toaster | he is a fan: a slap blows the fire on to the next two. **With the toaster one of the first combos there are** |
| Rock Goat | Kitchen | a tall tower *(is there)*; snow | goats eat anything; boulders break ice |
| Spring Glove | Forge | Giant Toaster | punches a burning one into its friends |
| Giant Toaster | Storm Spire | Popcorn Pot | it's a metal box with a plug; its fire cooks the corn |
| Giant Mousetrap | Kitchen, Storm Spire | Banana Monkey; your gate | more cheese; a steel bar; it snaps shut on the heap that slipped |
| **Uncommon:** Log Roller | Forge | a tall tower, Tornado Jar *(both are there)*; snow | burning logs |
| Popcorn Pot | Forge, Windmill | Giant Toaster | heat pops it, wind scatters it |
| Banana Monkey | Kitchen | Hot Potato | eats; those that slipped lie close together when it goes off |
| Giant Yo-Yo | Forge | a tall tower *(is there)*; snow | breaks ice on the way out, hits the rest on the way back |
| Chicken Coop | Kitchen | Giant Toaster | corn; an egg beside a fire goes off |
| **Rare:** Snowball Roller | Water Spout | Log Roller, Rock Goat | wet ones freeze through, heavy things break them |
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

**The first ten minutes** belong to the Commons. In the 20 free rolls a new player sees 3.2 of the five, after 60 rolls 4.7, and 99% of players
have at least one combo in the bag before the first wave, 79% one that needs no room:

| The first combos | After 20 rolls | After 60 |
|---|---|---|
| **Kitchen** with goat, mousetrap, monkey or chickens | 76% | 99% |
| **Giant Toaster** with popcorn, chickens or glove: what burns goes off, or is punched into its friends | 67% | 99% |
| **Windmill** with Tube Man or popcorn | 56% | 97% |
| **Forge** with logs, goat or glove | 48% | 89% |
| **Giant Toaster + Tube Man**: he slaps the fire on to the next two | 42% | 89% |
| **Snowball Roller** with something heavy (logs, goat, mousetrap): white monsters, a boulder, crash | 14% | 38% |

So the toaster is the heart of waves 1 to 10 (it lights, four others set it off), the Kitchen the first room, and ice the thing for the second run.
Four of the five Commons have a room *and* a partner among what comes up with them; the toaster's room (Storm Spire) comes later, but it is everybody's
partner. Measured at wave 5 in part 12.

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
**That top is a hard one, not an average:** what combos paid can never be more than 0.6 of what the turret did by itself, plus the 0.5 s it
starts with; the purse has nothing else to give. Every bench run and the tests of all 54 stop with an error if it is ever more. The bench
compares two different fights, with and without, so its number has noise: one horde of Windmill + Water Spout + Weather Jar said 1.62, four said 1.58.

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

They can be equal because all have the same top (1.6x). **Measured** (`tools/turrets/castle_bench.luau`, three hordes each: three rooms and six turrets a castle,
every turret with the same DPS, against the same horde with and without combos):

| Castle | with / without combos | of its turrets' DPS that comes down, with and without |
|---|---|---|
| The High Crag | 1.19 | 1.20 / 1.01 |
| The Hot Gate | 1.29 | 1.09 / 0.85 |
| The Storm Yard | 1.15 | 1.15 / 1.00 |
| Everything at once: one of each of the eight rooms | 1.49 | 1.41 / 0.95 |

The combos of the best of the three are worth 12% more than those of the least (aim: 10 at most, and 9% until the Forge left something behind, part 15: the Hot Gate has the Dragon Egg, for which a
Forge did nothing before). I leave it, because the Hot Gate is the one that needs it: without a combo the three do 0.85 to 1.01 of their DPS, 19% apart; with combos 1.09 to 1.20, 10% apart. So the
combos bring the three closer together. **Late, with seven or eight rooms of their own kind** (`-big`): Crag 1.33, Gate 1.40, Yard 1.33, so 5% apart. "Everything at once" also has eight rooms and comes to 1.50, 7%
more than the best of the three and 13% more than the least: its six turrets were picked so that each has two rooms, while a volcano and a Weather Jar in the others have one or none. So what counts is that every turret has two
things that go with it, not one certain castle. Never over 1.6, and eight structure slots are wave 76 with four rebirths (a player starts with three, has six from wave 76 on).
Not measured here: "no combos, just pretty" against real waves (that is the balance model's: `tools/balance/combos.py`).

## 8. What is thin

- **Heavy + ice carries about 20 of the 54.** It is the easiest to understand, but the same crash. Better one good one than 20 poor ones; the
  shards should look different by size at least.
- **Frosted monsters still walk and tarred ones aren't slower.** Players will expect both. A freeze would have to be paid from Grit
  like any hold; I'd leave it out until one sees whether it's missed.
- **Tar has one source** (the Kettle), and the Haunted Organ only its room. Party Cake cream could be a second tar later.
- **A room does the same to every turret it serves,** so the 12th hot thing may feel like the first. *Looked at again with the Forge standing:*
  the thing itself glows, so a log, a boulder and a popped corn don't look alike, and corn (all of it bursts as it lands) and snow (melts, bursts as warm
  water) act differently. A glove, a yo-yo, dice and a steel ball all left the same thing behind: a monster that burns. Now each leaves its own on the
  ground: part 15. The other four rooms still do one thing each, whoever they serve.
- **The Commons are a matter of the first two runs.** New players start on the Wooden die (Luck 1), so they see all five; but rolls skip whatever is
  easier than your Luck, so with the first Luck upgrade goat, glove and Tube Man get rare (at Luck 2, 150 rolls: 62%, 76%, 39%) and from Luck 15 on
  hardly one of the five comes up. Their combos are the ones that teach the game; later turrets have to bring the same ideas again (Hot Potato and Disco Ball
  the fire, Tornado Jar the wind, Junk Cannon the heavy things), and they do.
- **Measured with a made-up horde** (parts 6, 11 and 12), not in Studio. Coats on 300 monsters on a real phone is the biggest open question.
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

## 11. The first four rooms: what is built (2026-12-31)

Kitchen, Forge, Windmill and Water Spout, in plain boxes. They need `GameConfig.Castle.On` **and** `GameConfig.Combos`. With either off everything is
as it was: a Marble Fortress is the old fortress on its card, in the bag and on the ground, and an old checkpoint loads.

**What a player does.** Rolls a Marble Fortress: the reveal and the card say KITCHEN and show one. PLACE opens the castle's build screen with it in the
hand. Lines of cubes run from it to the turrets it would feed, both ends glow. It joins, opens, crumbles and stands again like any part, and it takes a
structure slot. With no spot left for another part, point at a plain room of yours: it becomes the Kitchen. With no slot left, point at a special room of the same shape: the two swap.
Take it down and it's in the bag again.

| Room | Numbers |
|---|---|
| Whom they serve | turrets on them, on their sides, on a part joined to them, or on the ground right up against them (`Beside`, 3 studs); Common to Rare 2 of them, Epic to Mythic 3, Divine and up 4, nearest first (Water Spout: so many of its outer sides). Two Kitchens at one turret count once |
| Kitchen | a snack every 8 s for each; its next go hits harder and comes twice. Nobody eats without a monster to shoot at |
| Forge | what the turret hits with glows, and 0.32 of the hit burns on over 3 s; snow from there is warm water. Since part 15: 0.22, and the rest lies on the ground |
| Windmill | what came down light is blown up again and comes down 10 studs farther out, for 0.2 of what it did; at most every 1.6 s |
| Water Spout | every 6 s, 16 studs out from each free wall: wet for 5 s. No damage |
| Mutation, trait | count for the castle's toughness only, never for the combo |
| A room that falls | its combos stop at once; it stands again when the wave ends |

**Measured** (`tools/turrets/combo_bench.luau`, walls 0, 8 and 24, with the turrets' strength since the switch; one turret to serve; one horde each, so
± 0.05, the last one of the table over four). Alone a room should be worth 1.2 to 1.25, together with a pair at most 1.6:

| Room | with one turret |
|---|---|
| Kitchen | Rock Goat 1.21, Chicken Coop 1.20, Banana Monkey 1.25, Dragon Egg 1.28, Land Whale 1.15, Two Doors 1.18, Boss on a Leash 1.21 |
| Forge (new numbers since part 15) | Log Roller 1.24, Rock Goat 1.24, Yo-Yo 1.27, Popcorn 1.18, Spring Glove 1.18, Snowball Roller 1.20; all of them in part 15 |
| Windmill | Tube Man 1.20, Paint Popper 1.20, Weather Jar 1.22, Popcorn 1.23 |
| Two rooms or a room and a pair | Kitchen + Ice House + Goat 1.48, Forge + Ice House + Logs 1.46, Forge + Kitchen + Ice House + Goat 1.58, Windmill + Toaster + Tube Man 1.54, Forge + Windmill + Toaster + Popcorn 1.54, Kitchen + Toaster + Chickens 1.49, Windmill + Water Spout + Weather Jar 1.58 |

A room holds and moves nobody itself. A fed turret that throws or trips monsters has more goes, so it does that more often too (Boss on a Leash moves them
38% more studs, Banana Monkey 15%; Two Doors holds them 2.6% of the time instead of 2.3%). Each monster pays every one of them from its own
Grit, with the same limit as ever. **A boss** isn't held or moved longer by a fed turret (`combo_bench boss`, a wave-90 boss for 60 s, three times each, with
and without the room): Boss on a Leash stands it still for 5.3 s (5.3 without the Kitchen), Banana Monkey 4.6 (4.9), Two Doors 5.1 (4.9), Giant Cat 5.1 (5.1), Frog King
1.0 (0.9), Monster Flinger 2.6 (2.7), Hungry Chest 4.9 (4.9); Forge + Spring Glove 4.9 (4.9), + Log Roller 5.0 (4.9); Windmill + Tornado Jar 5.0 (5.0), + Tube Man
5.1 (5.1). Nobody moves a boss at all, fed or not (`Data.Grit`). So a fed go needs no rule of its own against bosses.

| Where | What |
|---|---|
| `Shared/Data/CastleRooms` | the 55, the rooms and all their numbers, what the cook throws whom, how the lines look |
| `Shared/Util/RoomRules` | whom a room serves, where the water goes, what the lines show |
| `Shared/Util/RoomModels` | what is loose on a room (cook, plates, bellows, chimney, sails, lions, tank), each a group of its own, apart from the walls: draw them anew here |
| `Shared/Util/CastleStyle` | which looks one has (from the Index, no new save field), and which of the four stands in for one that isn't drawn yet |
| `Services/CastleRooms`, `Services/Combos` | the cook, the lions; red hot, blown on |
| `Controllers/CastleRoomsController` + `CastleRoomFx` | what moves on them, what falls off them, the bowl, embers or pinwheel beside each turret they serve |
| `Controllers/CastleLinks` | the lines |

**What one sees.** Before placing: the lines, the water's reach on the ground. On the building: a plate on the sill for each it feeds, embers in the stones
and beside the turret, a pinwheel. While it happens: the cook swings and throws, the bellows go down and sparks fly, the sails speed up
half a second before the gust, the lions fill their cheeks. Over the heads: a popped corn as big as a head, a flame that leans over to the next one.
Inside each has furniture of its own: a kitchen, a forge, the mill's workshop, the spout's bath.

**Looks.** Every part of the castle can wear any look one has: four for everybody, and one more for each of the 55 ever rolled. The LOOK button shows
them, the rarest first. A look never changes strength. The next new part wears the look picked last. Each of the 55 is the walls of the nearest of the four
with a roof, battlements, colours and a sign of its own (`Data.CastleTrims` Outfits; `BUILD.md` Part G "LOOK"). Walls of its own for one means adding it to
`Data.CastleParts` `Styles` under its item id, nothing else changes.
Every room is known from afar by one big thing on its roof (soup pot, glowing chimney, sails, tank with a duck, thundercloud, violet dome, a crown of ice
with a penguin) or, the Tar Kettle, by the skull on its pot and two crows. Awning and sails have the colour of the banners: `room-looks/NOTE.md`, with pictures and films.

**What the 55 are now.**

| Structure (its look) | Odds | Room | Looks like, until it is drawn |
|---|---|---|---|
| Timber Shack | Common, 1 in 4 | **Kitchen** | Timber |
| Wildflower Wall | Uncommon, 1 in 25 (Grasslands) | **Kitchen** | Timber |
| Cactus Thorn Wall | Rare, 1 in 700 (Desert) | **Kitchen** | Sandstone |
| Cypress Raft | Rare, 1 in 1.5K (Swamp) | **Kitchen** | Timber |
| Barn Fortress | Rare, 1 in 7K (Grasslands) | **Kitchen** | Timber |
| Marble Fortress | Epic, 1 in 150K | **Kitchen** | Marble |
| Driftwood Pontoon | Epic, 1 in 250K (Ocean) | **Kitchen** | Timber |
| Moonstone Hall | Mythic, 1 in 70B | **Kitchen** | Marble |
| Galaxy Hall | Celestial, 1 in 200Qa | **Kitchen** | Stone |
| Clay Brick Wall | Uncommon, 1 in 18 | **Forge** | Sandstone |
| Granite Keep | Epic, 1 in 40K | **Forge** | Stone |
| Cobalt Bastion | Legendary, 1 in 8M | **Forge** | Stone |
| Magma Rampart | Legendary, 1 in 30M (Volcano) | **Forge** | Stone |
| Cinder Citadel | Mythic, 1 in 50B (Volcano) | **Forge** | Stone |
| Prismatic Rampart | Celestial, 1 in 20Qa | **Forge** | Marble |
| Starforged Bulwark | Cosmic, 1 in 60Qi | **Forge** | Sandstone |
| Worldsmith Fortress | Infinite, 1 in 60Sx | **Forge** | Marble |
| Log Hut | Common, 1 in 5 | **Windmill** | Timber |
| Tower Hut | Uncommon, 1 in 50 | **Windmill** | Timber |
| Thornwood Wall | Epic, 1 in 700K | **Windmill** | Timber |
| Sky Citadel | Mythic, 1 in 550B | **Windmill** | Marble |
| Celestine Barricade | Celestial, 1 in 1.2Qa | **Windmill** | Marble |
| Cloudbreak Platform | Celestial, 1 in 30Qa (Sky) | **Windmill** | Marble |
| Starwheel Hall | Cosmic, 1 in 10Qi | **Windmill** | Stone |
| Sandstone Bulwark | Uncommon, 1 in 40 (Desert) | **Water Spout** | Sandstone |
| Stone Keep | Uncommon, 1 in 85 | **Water Spout** | Stone |
| Stilt Platform | Rare, 1 in 3.2K | **Water Spout** | Timber |
| Boardwalk Pier | Epic, 1 in 60K (Swamp) | **Water Spout** | Timber |
| Coral Reef Hold | Legendary, 1 in 40M (Ocean) | **Water Spout** | Sandstone |
| Sunstone Palace | Legendary, 1 in 60M | **Water Spout** | Sandstone |
| Tidewall Bastion | Mythic, 1 in 40B (Ocean) | **Water Spout** | Stone |
| Sunken Cathedral | Divine, 1 in 80T | **Water Spout** | Stone |
| Eternity Citadel | Infinite, 1 in 30Sx | **Water Spout** | Marble |
| Watchtower Post | Rare, 1 in 1.5K | **Storm Spire** | Timber |
| Iron Colossus Wall | Mythic, 1 in 8B | **Storm Spire** | Stone |
| Stormglass Keep | Divine, 1 in 3T | **Storm Spire** | Stone |
| Haunted Mausoleum | Divine, 1 in 5T (Haunted Forest) | **Storm Spire** | Stone |
| Thunderhead Barricade | Divine, 1 in 500T (Sky) | **Storm Spire** | Marble |
| Cumulus Spire Hall | Cosmic, 1 in 8Qi (Sky) | **Storm Spire** | Marble |
| Pulsar Barricade | Cosmic, 1 in 400Qi | **Storm Spire** | Stone |
| Aurora Deck | Mythic, 1 in 40B | **Observatory** | Marble |
| Aegis Wall of Dawn | Divine, 1 in 200T | **Observatory** | Sandstone |
| Halo Deck | Celestial, 1 in 5Qa | **Observatory** | Marble |
| Nebula Dais | Cosmic, 1 in 500Qi | **Observatory** | Stone |
| Scaffold Deck | Rare, 1 in 400 | **Ice House** | Timber |
| Ice Block Fort | Rare, 1 in 600 (Snow) | **Ice House** | Marble |
| Snow Igloo | Rare, 1 in 1.8K (Snow) | **Ice House** | Marble |
| Crystal Bastion | Legendary, 1 in 220M | **Ice House** | Marble |
| Dawnward Rampart | Divine, 1 in 15T | **Ice House** | Sandstone |
| Blackstar Barricade | Cosmic, 1 in 1.5Qi | **Ice House** | Stone |
| Iron Gate Barricade | Rare, 1 in 5K | **Tar Kettle** | Stone |
| Obsidian Spike Wall | Epic, 1 in 200K (Volcano) | **Tar Kettle** | Stone |
| Dragonbone Barricade | Mythic, 1 in 200B | **Tar Kettle** | Sandstone |
| Gravebone Barricade | Divine, 1 in 300T (Haunted Forest) | **Tar Kettle** | Stone |
| Paradox Barrier | Infinite, 1 in 200Sx | **Tar Kettle** | Stone |

**Pictures** in `combos/`: `rooms.jpg` (the four, desktop), `rooms-phone.jpg`; `four.mp4` and `four-phone.mp4`, a small castle with all four in a fight, `kitchen.mp4`,
`forge.mp4`, `windmill.mp4`, `water-spout.mp4`, each also as `-phone.mp4`; `rooms-build.jpg` (the build screen, desktop and phone). They are drawn from the real scripts, not in Studio.
How to look: `Castle:<scene>` in `tools/turrets/film.luau`, scenes in `tools/castle/rooms_scenes.luau`; `tools/castle/room_shots.luau` + `screen.js`.

First round of criticism: the lines were too thin to follow, LOOK's last page had a hole in it, a turret in the hand vanished under a pointed roof,
gust and food drowned in the crowd, the Forge glowed only at its mouth. Second round: lines of nearly double size, dents as on the shelf, the roof
comes off under the turret, one clear mark over the heads, embers in the stones. Still weak: with four rooms and four turrets at work a fight
is busy, and one follows one or two of them at a time; whether that is fun or noise only Studio tells.

## 12. The last four rooms: what is built (2027-01-01)

Storm Spire, Observatory, Ice House and Tar Kettle, behind the same two switches. Whom they serve, slots, lines, falling and standing again are as in part 11;
none of the 55 is without a room now.

| Room | Numbers |
|---|---|
| Storm Spire | every 7 s for each turret it serves: 0.8 s the cloud swells, 0.35 s the spark runs down the wire; the turret's next hit (within 5 s) jumps on to 5 monsters it didn't hit, at most 13 studs from one to the next, for 0.8 of what is in the combo purse. A wet one takes it twice |
| Observatory | every hit comes down a third wider: who stands on the rim gets 0.8 of it. Nobody there: the light gathers in the middle, 0.3 of it once more |
| Ice House | every 7 s, 16 studs out from each side it uses: frosted for 6 s. No damage |
| Tar Kettle | every 8 s, 14 studs out: tarred for 7 s. No damage. Tar on one that burns already flares up at once, in the name of whoever lit it |

**Measured** (`combo_bench`, walls 0, 8 and 24, one turret to serve; one horde each, so ± 0.05, those with a * over two or more):

| Room | with one turret |
|---|---|
| Storm Spire | Giant Toaster 1.30, Mousetrap 1.27, Jack-in-the-Box 1.27, Junk Cannon 1.27, Human Cannonball 1.28, Disco Ball 1.27, Hungry Chest 1.27, Pinball Cannon 1.31, Wanted Poster 1.29, Genie Lamp 1.28, Ghost Train 1.29, Rewind Clock 1.28, Flying Saucer 1.28, The Cursor 1.26*, Boss on a Leash 1.30; Giant Bathtub 1.46 (two combos: it wets them itself) |
| Observatory | Genie Lamp 1.29, Shrink Lamp 1.28, Weather Jar 1.30*, Moon Winch 1.31, Flying Saucer 1.30, Star Bear 1.24, Pocket Black Hole 1.30, Playtime 1.30, Instant Replay 1.30 |
| Ice House | Rock Goat 1.22, Log Roller 1.31, Frog King 1.25, Moon Winch 1.26 |
| Tar Kettle | Giant Toaster 1.26, Hot Potato 1.25, Disco Ball 1.22, Baby Volcano 1.25, Party Cake 1.24, Dragon Egg 1.28 |
| Two or three together (1.6 at most) | Storm Spire + Water Spout + Junk Cannon 1.32, Storm Spire + Kitchen + Hungry Chest 1.37, Storm Spire + Forge + Ice House + Ghost Train 1.57, Storm Spire + Kitchen + Ice House + Boss on a Leash 1.50, Observatory + Ice House + Moon Winch 1.57, Observatory + Storm Spire + Ice House + Genie Lamp 1.57, Observatory + Windmill + Water Spout + Weather Jar 1.61 (of its own it got exactly 0.60: the cap), Forge + Tar Kettle + Log Roller 1.36 |

The kettle was the weak one at first (Hot Potato 1.11, Dragon Egg 1.06, Baby Volcano 1.06, Disco Ball 1.02): its pool was smaller than the reach of those fires, and a
flare was as big as the hit that lit it, which is nothing for a beam that ticks. Now the pool is 14 studs, and a spark is enough (`SetOff.Flare.Least`, 0.3 s of DPS).

**The first combos at wave 5** (what a new player has): Toaster + Tube Man 1.28, + Popcorn Pot 1.31, + Chicken Coop 1.30, + Spring Glove 1.11; Snowball Roller + Rock Goat 1.29,
+ Mousetrap 1.28; Kitchen + Rock Goat 1.15, + Mousetrap 1.18; Windmill + Tube Man 1.19; Forge + Spring Glove 1.19. All five Commons get something out of it.

**A boss** of wave 90 is held, stopped and moved no longer with these rooms than without (60 s in reach, two hordes each): Storm Spire + Hungry Chest 4.9 s (5.0 without), + Disco
Ball 4.8 (4.7), Storm Spire + Kitchen + Boss on a Leash 4.6 (4.7), Observatory + Flying Saucer 4.2 (4.3), + Pocket Black Hole 4.9 (4.9), Ice House + Frog King 0.9 (0.9),
Tar Kettle + Water Spout + Two Doors 4.9 (5.0). Nobody moves a boss. Of its Grit one monster lost 37% at most with a fed Boss on a Leash (28% without).

**What one sees.** Storm Spire: a cloud with a face over a copper coil, a sagging copper wire to every turret it serves. The cloud goes black and comes down, flashes
white, lightning into the coil, three sparks run down the wire, which lights up behind them, the turret crackles until its next hit, and from there crooked yellow
lightning goes from head to head. Yellow on purpose: blue lightning is the one on a wet monster. Observatory: a dark blue dome with a long gold telescope that looks at the
sky until something comes down, then swings over and sends a violet ray; the blow itself is a third bigger (fist, moon, anvil, its ring and shadow) and a ring of
standing stars marks the rim. Ice House: an arch of ice blocks with double doors, a penguin on top that flaps when they open; the cold rolls out and everybody in it is white with snow. Tar
Kettle: a black kettle between two beams over the gate, a crow on it; it rocks, tips, the tar comes down in a sheet and lies there as a black pool.

**A busy fight.** All eight in one castle, with six turrets and 90 monsters. What is the most important thing shows first:
1. **Turns on the server** (`Data.CastleRooms` `Turns`): the rooms with a clock of their own start at least 0.4 s apart; none waits more than 1.6 s for that.
2. **One budget with the turrets** (`Data.TurretShow` `Budget`, `TurretFx.Director`): a room is a guest there and pays by the same rules. In the middle of its one action it
   counts 1,500 points more than one that only turns or smokes, so smoke and idling go first, then other players' things, then yours.
3. **Loose cubes:** smoke, flakes and drips get at most 40% of a room's cubes, the crumbs of a set-off at most 70% of theirs. So the one thing a combo is known by
   (the flying corn, the jump, the ring of stars, the flare) always has room. With more than half of them in the air a set-off shows that one thing and no crumbs.

| Parts moved in a frame (mean, 99% of the frames, most) | Scene | Budget |
|---|---|---|
| desktop | 350, 521, 628 | 900 |
| phone | 318, 460, 528 | 500 |
| Settings > Performance | 295, 428, 488 | 400 |

The few frames over it are the ones something begins in; the Director gives them back a quarter of a second later. Frames a second on a real phone have to be measured in Studio.

**Built where:** as in part 11, and `Controllers/TurretFx/SetOffs` (the jump, the rim), `TurretFx/Stage` (wider things), `Services/Combos` (Charge, Jump, Rim, Poured).

**Pictures** in `combos/`: `rooms2.jpg` and `rooms2-phone.jpg` (the four), `rooms2-build.jpg` (the build screen, desktop and phone); films `storm-spire.mp4`, `observatory.mp4`,
`ice-house.mp4`, `tar-kettle.mp4`, `eight.mp4` (all eight), each also as `-phone.mp4`. Drawn from the real scripts, not in Studio.

First round of criticism: the lightning was pale blue on a blue sky and hidden in its own glowing ball; the dome looked like a camera; the breath like boxes of glass; the
crowd died before one saw a second action. Second round (phone): a black cloud gave no flash, so the strike was easy to miss: it lights up now; the spire's blue lines and the
kettle's brown ones were lost on stone and roofs while placing: yellow and fire orange, and the ground under the kettle is dark. Two faults of the film tool came to light:
coats never showed on the monsters of a castle scene, and a part that changed its colour kept the last one instead of its own (pale monsters after a hit). Both are fixed and the first four
rooms are filmed again. Still weak: in a castle with all eight one follows two or three things at a time, the others are there to be found; whether that is rich or too much
only a fight in Studio tells.

## 13. On the cards: what works together, and what it did (2027-01-01)

Part 5's first and last point, with `GameConfig.Combos` only (the rooms' ones with the castle too).

**Little pictures on the cards of the bag** (`Controllers/ComboSigns`, `Util/RoomRules` `Signs`, `Data/Combos` `Signs`). There are nine: the five rooms that serve turrets (chef's
hat, anvil, sails, lightning, star) and the four coats (flame, drop, snowflake, tar). The same picture on two cards: those two work together. Filled: it brings that (the
Kitchen its hat, the toaster its flame). Hollow: it can use it. Bright as soon as one owns something that goes with it, in the bag or placed, and it hops once then; dark
until that day, so a dark one says what to look out for. A turret has one to four of them in a row under its quirk (its card is 24 px higher), a room one on its
picture. Only the Copycat has none. The tooltip says it in words ("A Kitchen feeds it"). They are drawn from small squares like the castle's other pictures, in the
room's or coat's colour; no icon of the pack fits. Where the card of a room said "TURRETS CHARGED" under PLACE it says "TURRETS" now.

**"260K of it with ..."** on the card of a placed turret (`Services/Combos` `Book`, `RunStatsService` attribute `DealtWith`, `SelectController`): of all it has dealt this run,
how much came from working together with the one it did the most with, and that one's picture. Counted is what the purse paid, what a charge or a snack made of a hit
and what burns on afterwards. Nothing together yet: no line.

**Your best pair** in Run Stats (`RunStatsPanel`): both pictures, both names and what they did together. No pair yet: no line, the window is as it was.

**Pictures** in `combos/`: `cards.jpg` (desktop), `cards-phone.jpg` (phone); tool `tools/castle/panel_shots.luau`. In them the icons of Roblox are missing, the quirk tags stand too
far right and the shadows behind windows are too big: the tool can't draw those.

First round of criticism: every picture was dark (they were lit before the panel opened); the badge lay over the penguin and the sails: it sits top left now; "TURRETS CHARGED" ran
under PLACE; the star looked like a plus, the drop like a ball. Second round (phone): the frames touched each other, and thin lines ran through the pictures at a phone's
scale: the blocks they are made of overlap now. Still weak: on a phone the pictures are about 20 px, their words only come by holding the card; whether a new
player gets "same picture = goes together" without a word, only somebody who plays can tell.

## 14. A new player's first run, walked through (2027-01-01)

Both switches on, Wooden die, 300 Coins, 12 parts, toughness 150, one side open. `tools/castle/first_run_tests.luau` plays it on the game's own server code
(`tools/castle/whole_run.luau`: rolling, bag, placing, castle, rooms, turrets, monsters, checkpoints, lobby): the 20 free rolls, the first Kitchen and goat, a wave
with a part that breaks, RECALL ALL, a checkpoint at wave 25, a lost jump, game over, the lobby, a second run, CONTINUE in a fresh server, a checkpoint from before
there were castles, two players, and each of the 99 structures put up once. `tools/castle/panel_tests.luau` reads the STRUCTURES panel.

| What went wrong | Now |
|---|---|
| A goat on the grass, his nose against the Kitchen, got nothing: only what stood on the castle counted | right up against it on the ground counts too (rule 2) |
| A Kitchen in the hand and the goats across the yard: nothing showed that they belong together | who is hungry has an edge in the Kitchen's colour, however far off; and the other way round, with a goat in the hand, the Kitchen that has a place free (`RoomRules.Wants`; picture `combos/hungry.jpg`) |
| All slots taken, a better Kitchen rolled: "take one back first", and how? | it comes into the hand and takes the place of a room of the same shape; the old one goes into the bag |
| RECALL ALL: "Recall all 2", and the Kitchen stayed (or "None placed") | it brings the special rooms back too, plain ones stand in their place, the turrets on them stay up; one step to take back |
| SELL UNUSED didn't count the rooms that stand, so it kept too many | it does |
| A Kitchen's trait said "+30% health", and a golden one nothing | "+30% castle toughness", "x2 castle toughness": that is all they do there |
| Loading tips spoke of walls that pull monsters and of fortress rooms | with the castle on they say what is true of it |

**Looked at and right:** nothing of a run stays behind in the lobby or the next run; CONTINUE gives the same castle, turrets, toughness and size; old rooms and walls come out of an old
checkpoint into the bag, their turrets too; after a lost jump the castle stands whole and keeps its size; each player of two has their own slots, undo and RECALL ALL, and one player's Kitchen
feeds the other's goat. Parts and rooms count for the "Place 10 structures" quest (read, not played).

**For somebody to decide** (nothing was changed):
- A full bag throws out the weakest item, and that is the Kitchen (Common) before any Uncommon. The bag is full by wave 2 or 3. A new one comes soon (81% in 20 rolls), so this may stay.
- A click on the castle outside the build screen does nothing, a click on a turret or a bell opens its card. It could open the build screen with that part chosen; on a phone that would happen by accident in a fight.

**Not in reach of the simulators:** sound, how it feels, touch on a real phone, streaming, Highlights, real saving and teleports, day, night and weather.

## 15. What a hot thing leaves behind (2027-01-01)

With both switches on. Out of the Forge a turret hits as before, and whom it hits burns. New: the place where it hit glows on for 3 to 3.5 seconds, in the shape of what did it,
and whoever comes over it on foot later catches fire too, once for each place. So where you send your logs matters: across the way they walk in, not along behind them.

| Leaves (`Data.Combos` `SetOff.Forge.Leaves`) | Who | What one sees |
|---|---|---|
| **Row** | Log Roller, Ghost Train, Dragon Egg (its breath) | a furrow of glowing clods all along its way; a spot where the log bursts |
| **Chip** | Rock Goat, Giant Yo-Yo, Junk Cannon, Pinball Cannon, Dice Thrower, a dragon's sparks, a train's ghosts | the ground is cracked where it hit, one place at every bounce |
| **Ring** | Castle Giant | a ring of fire round his fist. In its middle nothing burns |
| **Split** | Grave Digger, Chess Master | a crack in a zigzag, the way the stone or the piece came |
| **Fist** | Spring Glove | the print of a fist, where the one it threw comes down |
| as before | Popcorn Pot (all of it bursts as it lands), Snowball Roller (melts, warm water) | |

Part 8 promised the moon the ring of fire. No Forge serves the moon (it is a thing of the sky, its room is the Observatory), so the giant has it.

**A gap found on the way:** the Forge served the Dragon Egg and its card said so, but did nothing for it: the Forge lights what hits, and its hits are fire already.
Now "keep it warm" means something: its fire stays on the ground.

**The rules** (`Services/Combos`, `SETTLE.Hot`, `LEAVE`): the server decides who stands in it, four times a second. It costs nothing until somebody does; then it comes out of the same purse,
with the same top (0.3 for one combo, 0.6 for all). Empty purse: one only looks as if one burned. Whom the thing itself hit doesn't get it once more from the same place.
Wet ones only dry on it, frosted ones thaw, tar goes up in flames, so Water Spout, Ice House and Kettle matter there as well. Flyers and whoever is under the ground don't feel it. It holds, slows and
moves nobody. At most 8 places a turret; a new hit close by lights the old place again.

**How much is drawn:** at most 0.4 of the 90 loose pieces (phone 50, Performance 24), so that there is always something left for what goes off on them. First what glows, then the burnt earth
round it; a ring or a print is drawn whole or not at all.

**Measured** (`tools/turrets/combo_bench.luau`, the same made-up horde as in part 6; room alone 1.1 to 1.3, everything together 1.6 at most):

| | |
|---|---|
| Forge alone | Log Roller 1.24, Rock Goat 1.24, Giant Yo-Yo 1.27, Spring Glove 1.18, Grave Digger 1.19, Dice Thrower 1.18, Junk Cannon 1.14, Pinball Cannon 1.17, Ghost Train 1.27, Chess Master 1.25, Castle Giant 1.29, Dragon Egg 1.14, Popcorn 1.18, Snowball Roller 1.20 |
| With others | + Ice House + Logs 1.48, + Tar Kettle + Logs 1.44, + Kitchen + Ice House + Goat 1.51, + Storm Spire + Ice House + Ghost Train 1.57, + Windmill + Toaster + Popcorn 1.55, + Tar Kettle + Dragon 1.45, + Kitchen + Tar Kettle + Dragon 1.56, + Storm Spire + Junk Cannon 1.38, + Storm Spire + Ice House + Pinball 1.43 |
| Castles | part 7: Crag 1.19, Gate 1.29, Yard 1.15, late in the game 1.33, 1.40, 1.33; everything at once 1.49 |

Three get it hotter (`Hotter` in their line): the dragon, because most of its fire isn't a hit, and junk and steel balls, because they hit the same ones again and again and one only burns once.
Without that they were at 1.11, 1.10 and 1.12.

**Pictures** in `combos/`: `embers.jpg` (the five, close by, and a furrow that has cooled down), `embers-fight.jpg` and `embers-phone.jpg` (real fights), `forge.mp4`, `forge-phone.mp4` (new: logs and popcorn), `anvil.mp4` (goat,
glove, grave digger), `furnace.mp4` (giant, train, dragon). Scenes `Castle:Forge`, `Castle:Anvil`, `Castle:Furnace` and `Embers` in `tools/turrets/film.luau`.

First round of criticism: black rectangles like roof tiles, yellow bars like planks, and at the end everything shrank into small tiles. Now: burnt earth instead of black, clods askew, yellow only
in the middle, the glow cools down to earth and sinks in. Second round (real fights, desktop and phone): furrows had edges like carpets, half rings when three big turrets shared the
pieces, and the hand's black plate was bigger than the hand. Still weak: in a dense crowd at the wall one sees little of the ground; there one sees the monsters burn.
