# The switch: old turrets out, new ones in (2026-12-31)
The user: "replace all previous turrets with these ideas". The switch is one line, `GameConfig.NewTurrets = true`, and it goes in
together with the monster numbers the balance model fits to the new turrets (part B below). Tests: `lune run tools/turrets/switch_tests.luau`
(works whichever way the switch stands).

## What the line does
- **Lists:** the 88 old turrets are only in `ItemCatalog.Old`. `Get`, `ById`, `All` and `Everything` don't know them any more, so no roll,
  Index page, bag, museum stand or admin list can show one. With the switch off nothing is different from before.
- **Saves:** on a player's next join (`RemovedItemsVersion` 3) old turrets leave the checkpoints' bags, the Index and its mutation pages. A
  rarest pull that was an old turret becomes the rarest thing left in the Index. The clean-up waits for the switch.
- **Turrets standing in a checkpoint** come back as the new turret of that world with the nearest odds, on the same spot, with their
  mutation, trait and sell value (`ItemCatalog.StandIn`). If the new one doesn't fit there it goes to the bag, as always. Why: the ones
  standing are the player's best; a run continued at wave 75 without them would be lost at once.
- **Index rewards** already claimed stay, and their rows read full. Sections not claimed yet count the new turrets.
- **Rarest-pull board:** a row names its item by a number made from the item's Id (`Util.PullCode`), not by its place in a list. Rows from
  before show their odds without a name until their player joins again.
- **Button:** the TURRETS button and its panel show the Frog King (`turrets/turrets-button.jpg`: one big green shape on the orange, its
  face still reads on a phone; the glove's red head stands above the tile, the cannonball and the elephant fall apart when small).

## Turrets that only one world has
| World | Old | New | Structures |
|---|---|---|---|
| 1 Grasslands | Clover Slinger 25, Dandelion Mortar 50, Sunflower Gatling 3K | Garden Gnomes 40K (Epic) | 2 |
| 2 Desert | Scorpion Stinger 150, Sunbeam Mirror 400, Quicksand Mortar 90K | Genie Lamp 25B (Mythic) | 5 |
| 3 Snow | Icicle Launcher 900, Snowdrift Slinger 1.2K, Aurora Ice Spire 300M | Snow Globe 25T (Divine) | 5 |
| 4 Swamp | Bog Blaster 14K, Toadstool Mortar 60K, Mire Eel Coil 3B | The Frog King 160K (Epic) | 4 |
| 5 Volcano | Magma Mortar 3.5M, Lava Lance 20M, Cinderstorm Battery 500B | Baby Volcano 40M (Legendary) | 6 |
| 6 to 8 (paused) | 3 each | none | 3 each |

Known point, left as it is: Desert's and Snow's Index sections get much harder to finish, because their one turret is a Mythic and a Divine.

## Parts in a model (what a picture has to draw)
| | Models | Mean | Most |
|---|---|---|---|
| Old turrets | 88 | 73 | 222 (The Last Shot) |
| New turrets | 54 | 57 | 68 (Copycat, The Cursor) |
| Structures | 99 | 172 | 615 (Worldsmith Fortress) |

No new turret comes near the old most, so pictures need no lighter version. Common to Rare ones have more than before (33 to 60, were 17
to 25), Epic and rarer ones fewer (50 to 68, were 77 to 175 on average).

## Flyers
Hornets and gnats hover about 9 studs up, and everything that works along the ground (logs, toast, waves, breath, the trap) passed under
them. In the real wave code Haunted Organ, Chess Master, Moon Winch, Dragon Egg and Tornado Jar ran out of the 2 minutes on Grasslands
wave 65 alone, with only flyers left. Now what rolls or lands under a flyer reaches it (`TurretActs` `touches`), for every turret; one
that rises over a castle stays out of reach of things on the ground. The Tornado Jar also climbs over its own building to a crowd on the
other side or over the roof; other walls still stop it.

Two that lay something big beside the building missed whoever was over its roof or pressed against its wall: the Chess Master's board and the
Pop-Up Book go up over the building when most hover there, and reach right up to the wall (`Util.ActAim` Over, Thick). The last seven had
holes of their own; now all 54 reach everybody, checked with one monster alone at a time, round and over an 8 stud building:
- Log Roller, Snowball Roller, Giant Yo-Yo: what they send rolls across their own roof when most hover over it (`ActAim.Deck`); the string
  runs out along the roof and back.
- Chicken Coop: a hen that can't reach a flyer flutters up under it and drops an egg, which explodes there (`Flutter`).
- Giant Toaster: with one small monster in reach, one of the two slices goes straight at it; they roll over roofs too.
- Rewind Clock: its dial lies over the roof when its target is up there, and reaches right up to the clock.
- Spring Glove: it punched ahead of a monster by the pace on its card, but in a crowd they get on far slower, so most punches went past. It now
  watches them for `Watch` (0.3 s) and leads by the pace it saw: in the test 18 to 22 of 22 punches land (1 to 3 before).

## The trait Explosive
On a new turret it is +10% damage, and its blasts reach 30% wider (old ones: +30% splash radius). The shows still draw the blast in its
normal size.

## When `Data.Turrets` can go
It stays in the game after the switch. Before it can be deleted:
- `ItemCatalog.StandIn` needs the old odds: keep a short list of Id and Chance (`PlacementService` calls it for checkpoints).
- `ProgressionService:MigrateRemovedItems` needs the old Ids (`ItemCatalog.Old`), as long as saves from before the switch exist.
- With it go `Data.TurretDesigns`, `Util.TurretDesigns` and their part of `ItemModels`, the old firing code in `TurretService`,
  `TurretAimController` and `TierVfxController`, and the shots in `Data.Fx`.
- `Data.TurretRoles` `Balance` stays: `TurretRules`, `TrapRules`, `BarracksMath`, `GadgetMath` and `TurretPower` count with it.

# Part B: the numbers that go in with the line
All fitted by the balance model (`docs/design-review/balance/MODEL.md` "New turrets", `REPORT.md`); nobody typed one in. The new turrets
were first measured in the game's own wave code (`tools/balance/act_share.luau`), because what a chicken or a whale gets done of its DPS
can't be read off a card.

## Why a factor on the DPS and not weaker monsters
An old turret's DPS was for one monster, a new one's is all it does together, so each tier has a factor for the crowd
(`TurretActRules.Dps.Crowd`). The first guess was too low up to Celestial: the fit made it 1.9 for Common, then 2.2, 2.5, 4.1, 4.2, 4.9, 5.6
and 6.2 from Celestial on (1.2 to 1.5 times the guess; Infinite a little less). Now a bag of new turrets does as much as the model counted for a
bag of old ones. Weaker monsters would have done the same for the turrets, but then spiked rings, barracks, axe arches, fences and walls
would all have become that much stronger next to them. The cards read 86 (Tube Man) to 49.5T (Boss on a Leash), and a rarer turret always has more.

## Before and after (model)
"Before" is today's game with today's one-side waves: they made it easier than was asked, and this fit takes that back too. (`REPORT.md`'s "Now" column reads 0.7 to 29.1 h: it counts the new turrets'
smaller hit stop for both.)

| | Before | After | Asked for |
|---|---|---|---|
| New player's turrets busy: wave 1 / 24 / wave-10 boss | 18% / 32% / 58% | 29% / 58% / 65% | 30% / 60% / 65% |
| First run ends at | wave-30 boss | wave-30 boss | wave-30 boss |
| Rebirths 1 to 5 | 0.5, 2.6, 6.5, 14.5, 28.5 h | 0.8, 3.3, 7.0, 14.3, 27.4 h | 3rd to 5th at 7, 14, 28 h |
| Stuck without the next rebirth | 89, 179, 286, 584 | 89, 189, 289, 589 | 90 of Grasslands, Desert, Snow, Ocean |
| Grasslands monster, wave 1 / 99 / last boss (health) | 461 / 2.3M / 66M | 272 / 2.6M / 435M | |
| A monster's hit on what you built (`StructureDamageMult`) | 0.057 | 0.032 of a stronger monster | same walls last as long |

- Other worlds' regular monsters have 1.1 to 1.8 times the health (Sky Realm the same), their last bosses 3 to 8 times: a new
  turret puts nearly all of its DPS on a boss that stands alone, an old one's crowd factor did nothing there. The dice prices from Starsteel on moved to keep the hours.
- **With real dice** (not the average bag): half of the first runs end by wave 20, a third at the wave-10 boss (a fifth today).
- **Rolls:** 50 turrets instead of 67 can come up in Grasslands, so more rolls are structures early on (turrets are 38% of the items at Luck 10,
  56% before; the same from Luck 10K on). 95.5% of new players still have 3 turrets or more after the First Round Buff (99.4% before).
- **Strong turrets without rebirths:** somebody who gets lucky uses 6 to 20% of a Divine turret on waves 90 to 100 (9 to 78% before) and
  5 to 13% of a Celestial to Infinite one (7 to 42% before). The weakest ones caught up; the best were no challenge before either. The chance of a
  Divine or rarer turret on one roll at that Luck is 1 in 850M (1 in 1.3B before).
- **Old blasts, lines and auras** did 1.3 to 15 times what the model counted in a crowd standing at the wall. That is a part of why the game felt easy.
- **Piloting** isn't in the fit (`Pilot` in `calibration.json`). Somebody always on a turret and good at it (2.25x) comes to the rebirths at
  0.5, 2.6, 5.8, 11.2, 20.7 h; half the time 0.7, 2.9, 5.9, 11.5, 22.5 h. The walls hardly move (Snow 95 instead of 89, Ocean 98).

## One Divine or rarer turret alone on Grasslands
**Wave code** (`tools/balance/act_wave.luau`: the game's own waves, monsters and acts; no upgrades, mutation or trait, at night, 2:00 a wave
and 2:30 for the last). Waves 15 and 65 send the most flyers. The player on the roof and on the ground behind the building, 1 to 6 seeds:
321 runs, all cleared. Seconds a wave took, fastest to slowest:

| Turret | 15 | 65 | 99 | 100 | its boss dead at |
|---|---|---|---|---|---|
| Castle Giant | 16 | 52 to 55 | 45 | 45 to 46 | 22 to 24 |
| Ghost Train | 13 | 42 to 43 | 35 | 35 to 36 | 21 to 23 |
| Snow Globe | 14 to 15 | 46 | 36 to 38 | 38 to 39 | 21 to 22 |
| Two Doors | 12 | 44 to 49 | 36 to 37 | 35 to 39 | 22 to 24 |
| Haunted Organ | 14 to 15 | 39 to 45 | 36 to 37 | 33 to 37 | 17 to 21 |
| Tornado Jar | 14 | 50 to 56 | 45 to 62 | 42 to 51 | 16 to 20 |
| Dragon Egg | 14 | 48 to 52 | 41 to 46 | 40 to 46 | 18 to 20 |
| Rewind Clock | 12 | 60 to 66 | 43 to 48 | 48 to 55 | 14 to 19 |
| Weather Jar | 15 | 46 to 48 | 36 to 40 | 37 to 40 | 18 to 20 |
| Pop-Up Book | 22 | 48 to 50 | 80 to 94 | 40 to 45 | 17 to 21 |
| Moon Winch | 11 to 12 | 36 to 40 | 31 to 34 | 33 to 34 | 14 to 17 |
| Land Whale | 13 | 50 | 41 to 43 | 42 to 43 | 17 to 20 |
| Copycat | 12 to 13 | 46 | 38 to 40 | 39 to 43 | 18 to 21 |
| Flying Saucer | 13 to 14 | 50 to 56 | 44 | 41 to 44 | 12 to 18 |
| Star Bear | 11 to 12 | 51 to 52 | 51 to 52 | 45 to 51 | 16 to 20 |
| The Cursor | 13 | 56 to 57 | 42 to 45 | 42 to 45 | 17 to 21 |
| Pocket Black Hole | 14 | 42 | 38 | 34 to 38 | 14 to 16 |
| Playtime | 12 | 38 to 46 | 35 to 37 | 38 | 15 |
| Instant Replay | 11 | 48 to 51 | 39 to 42 | 42 to 44 | 10 to 14 |
| Boss on a Leash | 16 | 52 to 57 | 41 to 42 | 42 to 51 | 20 |
| Chess Master | 13 to 14 | 50 to 58 | 41 to 52 | 42 to 57 | 14 to 23 |

Not a promise for every run: before its last fix the Chess Master ran out of time about once in forty, with two monsters left. The Pop-Up
Book is the slowest on wave 99, where its page is the knight (the page goes by the wave).

**Model** (every wave from 1 to 100, the weakest of each tier, how much of its damage the hardest wave needs; over 1 = lost), before and after:
Legendary 133 and 153 (no), Mythic 5.8 and 5.0 (no), Divine 0.81 and 0.41, Celestial 0.43 and 0.28, Cosmic 0.44 and 0.22, Infinite 0.35 and 0.21.

## Not measured
Hits on turrets, elites and most powers aren't in that wave code; how much hits hold monsters up (`HitStopSlack`, `HitStopBoss`) is worked out
from Grit's numbers, not timed in Studio. The play log is what will say whether the first 25 waves feel as asked.
