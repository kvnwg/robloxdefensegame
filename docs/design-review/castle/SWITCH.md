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
Pop-Up Book go up over the building when most hover there, and reach right up to the wall (`Util.ActAim` Over, Thick). Checked for all 54
with one monster alone at a time, round and over an 8 stud building: 48 reach everybody.
Left as they are, for whoever owns them:
- Log Roller, Snowball Roller and Giant Yo-Yo miss a flyer that hovers over the middle of their own roof, Chicken Coop every lone flyer near
  the building. (A new player whose three best reach no flyer: 0.3% at wave 8, none by wave 20.)
- Giant Toaster: its two slices land 5 studs apart, one on either side of where it aims, so one small monster alone that stands still is never
  hit. A slice straight at it when nobody else is near would do.
- Rewind Clock: two spots right beside the clock itself.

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
