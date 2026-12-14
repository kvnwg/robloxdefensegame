# Item Index hall: museum rebuild (user request 2026-12-14)

> "item index area needs to be fixed. its so bright in there and there's nothing else interesting that makes it
> actually look like a museum. please look at images of museums and model it after that. also when u leave the area
> the index should automatically close"

## Before
`before_entrance.jpg`, `before_inside.jpg`: a bare tunnel of beige faceted rock, a pale lavender floor, a flat red
wall at the far end and two marble pedestals. Everything is light-coloured and evenly lit by the lobby's ambient
light, so nothing stands out. Nothing in it says "museum" except the pedestals.

## What makes real museum galleries look premium (photo study: dark galleries with showcase lighting, jewel and
treasury rooms, classical picture galleries with velvet-rope centrepieces)
1. **Dark room, lit objects.** Walls, floor and ceiling are dark (charcoal, navy, oxblood). Light comes almost only
   from focused spots on the exhibits, so each object sits in its own pool of light. The contrast is the luxury.
2. **Glass cases on dark plinths**, lit from inside or from the lid, so the object glows. Thin metal corner frames.
3. **One centrepiece** on a raised round plinth under glass, ringed by gold stanchions with red velvet rope, with a
   strong spotlight from above and its own label stand.
4. **Gold-framed paintings** on deep red or green walls, each with a small picture light and a label.
5. **Architecture:** dark wood wainscot, gold rail, a heavy cornice, a coffered or vaulted ceiling.
6. **Polished dark floor** that catches the light pools, plus a red runner leading to the centrepiece.
7. **Rest and orientation:** benches facing the walls, brass plaques at eye level, a title over the entrance.

## Plan
- A gallery room built inside the cave (`MapTools.LobbyPremium.Museum` → `workspace.Lobby.Museum.Hall`):
  58 x 43 studs, oxblood walls with a walnut wainscot and gold rail, a walnut cornice, and a navy barrel vault with
  gold coffer ribs and rosettes. The floor is a dark polished checker with a red runner from the door.
- A marble front wall fills the cave mouth behind the portico columns. It has a grand doorway (pilasters, lintel,
  pediment, "HALL OF RARITIES" frieze), so from the plaza you see one lit doorway with the centrepiece glowing
  straight ahead.
- **Centrepiece:** the rarest turret in a glass cylinder on a black marble drum, under a ceiling spotlight, ringed
  by six gold stanchions with velvet rope, and a brass lectern label in front. A red velvet drape hangs behind it.
- **Six glass vitrines** (Legendary → Infinite, rarer the deeper you walk) on walnut plinths. Each is lit from its
  lid, has a tier-coloured glow pad and a black-and-gold label.
- **Eight gold-framed paintings**, one per world, using the same art as the world doors. Each has a brass picture
  light and a brass label.
- A rarity-scale panel (10 tier gems) in the lunette above the drape, and two leather benches.
- **Lighting:** dark materials and only local light sources (spots, case lights, picture lights, two weak fill
  lights).
- **Index menu:** it opens a few steps inside the door and closes as soon as you walk back out.

## Round 1 (`r1_inside.jpg`, `r1_front.jpg`)
Inside it already reads as a museum: the room is dark, the exhibits are lit and the frames are gold. Critique:
- The vault's full grid of gold ribs looked like a greenhouse cage.
- The vitrine glass was milky and the items in it were small.
- Long tier names on the rarity scale shrank to an unreadable size.
- The Infinite ring was a flat white disc.

Outside: the wall behind the portico was a big pale blank, and the doorway looked tiny and lost in it.

## Round 2 / final (`final_front.jpg`, `final_inside.jpg`, `final_side.jpg`, `final_walk_in_index_opens.jpg`)
- **Vault:** transverse gold arches plus one crown spine with rosettes. It reads as a barrel vault, not a cage.
- **Cases:** clearer glass (0.9 transparency) and larger exhibits.
- **Centrepiece:** the Infinite ring and its light cycle through the rainbow.
- **Rarity scale:** two rows of five, each tier a gem with its name and odds beside it, all at one text size.
- **Front:** a darker stone wall in the portico's shadow. Over the door is a glowing amber half-moon fanlight with gold
  glazing bars and a marble arch, with "HALL OF RARITIES" on the frieze. Two red exhibition banners with tier gems
  hang either side, and two warm brass sconces flank the door. The lit doorway shows the red runner leading straight
  to the glowing centrepiece.
- **Paintings:** brightness and picture lights were toned down. Sky Realm stays the palest canvas because its art
  is a pale sky.
- **Index menu:** opens six studs inside the door and closes as soon as you walk back out. Checked in a playtest:
  walking in opened it; walking out to the portico closed it and cleared the blur and `MenuOpen`.
- **Phone:** the hall is a 3D scene with no screen-space layout of its own. The player-camera shot with the HUD shows
  the vault, scale panel, cases and runner framed with nothing important at the edges.
