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

Desert's and Snow's Index sections get much harder to finish: their one turret is a Mythic and a Divine.

## Parts in a model (what a picture has to draw)
| | Models | Mean | Most |
|---|---|---|---|
| Old turrets | 88 | 73 | 222 (The Last Shot) |
| New turrets (40 of 54) | 40 | 56 | 68 (Wanted Poster) |
| Structures | 99 | 172 | 615 (Worldsmith Fortress) |

No new turret comes near the old most, so pictures need no lighter version. Common to Rare ones have more than before (33 to 60, were 17
to 25), Epic and rarer ones fewer (50 to 68, were 77 to 175 on average).

## After it
- Keep `Data.Turrets` in the game for a while: `StandIn` reads the old odds from it. When it goes, keep a list of Id and odds.
- The trait Explosive (+30% splash radius) does nothing on a new turret: they have no `Splash`.
