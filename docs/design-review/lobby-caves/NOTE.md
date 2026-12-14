# Lobby caves (Dice Shop + Item Index carved into the cliff wall)

Reference: the user's lobby video. A huge arched cave mouth that is part of the cliff, an icicle
fringe, a glowing ice lining, snow on the tops and big glowing labels floating in the mouth.

Built by `ServerStorage.MapTools.LobbyCaves` (`Build()` / `Restore()`), into `workspace.Lobby.Caves`.
The building roofs, signs and awnings moved to `ServerStorage.LobbyShellBackup`.

- r1 (`r1_masonry.jpg`): the structure works, but the face reads as a brick wall, the cave is see-through above the shop, the icicles look like a comb and the label is missing.
- r2: an ice vault and back wall were added. The label is tiny because TextScaled caps at 100 px.
- r3 (`r3_dice_day.jpg`): two passes of slabs plus faceted chunks (corner wedges like the cove), snow-capped peaks and a 9 px/stud label.
- r4 (`r4_overview.jpg`): the massifs swallowed 4 portals and some path lamps. Each cave is now a promontory: the front is as wide as the mouth and the sides recede steeply, so the portals flank each cave. The rim stones are calmer.
- Final, lobby dusk lighting: `final_dice_dusk.jpg`, `final_index_dusk.jpg`.

Open: per-portal integration with the map (user's newer video, pending), phone check.

## Themes per area (user request 2026-12-14)
"Each area should have its own theme; the Index is a museum, showing only one or two extreme items; going there opens the menu on the HUD."

- `LobbyCaves` THEMES: Ice (default), **Museum** (Item Index) and **Dice** (Dice Shop). The snowy cliff around them stays shared, so both still sit inside the wall.
- Museum: marble voussoir arch with a gold keystone medallion and gold inner trim, columns with gold bands, a marble wall between them, entablature + cornice + pediment with a gold medallion, red banners with gold emblems, "ITEM INDEX" in gold serif letters on the entablature, warm marble vault, deep red drapes at the back.
- Dice: an arch of giant tumbled dice (mostly white, red accents, real pip layouts toward the plaza), gold marquee bulbs, a smooth purple velvet vault, tumbled dice at the foot.
- Hall contents: the rows of item stands are gone. `LobbyMuseum` shows the `Lobby.Museum.ShowcaseCount` (2) rarest turrets (The Last Shot, Singularity Prism) turning slowly on marble pedestals with tier rings and "1 in N" plaques. Walking into the hall (`OpenZone`) opens the Index panel (`museum_opens_index.jpg`).
- r1 critique: the dice rim looked like candy-cane stripes and the rock face showed through the temple front; dice were made bigger and rarer, and rock is cleared behind the temple. Museum r1 (`museum_r1_overexposed.jpg`) was blown out with small turrets: the hall lights were lowered, the lining darkened, the pedestals moved forward and apart (clear of the path lamps), and neon on the showcase models became lit colour.
- Finals: `theme_final_overview.jpg`, `theme_final_index_front.jpg`, `theme_final_dice.jpg`, `museum_final_showcase.jpg`.
