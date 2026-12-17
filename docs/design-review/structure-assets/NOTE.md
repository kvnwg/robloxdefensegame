# Creator Store kits against our structures (Studio check, 2026-12-17, PC)

The ask: "also use roblox assets for really nice structures that we can use". `BRIEF.md` here says how to test it;
`SHORTLIST.md` lists the families scouted. Verdict: **neither free kit beats our code-built look, so ours stays**.
The full RabiMaster9 pack ($2.99) is not worth buying on this evidence. The line needs the user's word (see the end).

## What was tried

| Kit | Asset | What came in |
|---|---|---|
| RabiMaster9 "Medieval Fantasy 16 Free" (first pick) | 103418393425079 | 189 MeshParts, no scripts, no textures (`Color` tints them). Four pieces fit our kinds: Castle Keep, Thatched Cottage, Barracks, Spiked Roller. The rest are units, creatures and carts. |
| Flojuhu "Plaza Kit Free Sample" (runner-up) | 70725527478070 | 11 MeshParts, no scripts, every one coloured by one palette texture. Floor, wall, door wall, corner pillar, bench, lamp post, crate, tree. No roof. |

The four RabiMaster9 pieces were cleaned the brief's way: every part anchored, no collision, query or touch, massless,
shadows only above 4 studs³, and regrouped into Main / Frame / Trim / Fixed so our palette can paint them.
`StructureKits.Report()` listed all four with textured 0 and to-clean 0. The Flojuhu room was put together from its
8 parts (four floors, seven walls with the door in front, four pillars, the lamp and a crate), judged in its own
colours as the brief says.

## Round 1: the raw pieces beside ours (Grasslands, player height)

- `round1-desktop-row.jpg`, `round1-desktop-shack-vs-cottage.jpg`, `round1-desktop-stonekeep-vs-barracks.jpg`,
  `round1-desktop-citadel-vs-castlekeep.jpg`; phone: `round1-phone-row.jpg`, `round1-phone-shack-vs-cottage.jpg`.
- **Thatched Cottage vs Timber Shack:** a cute round cob hut with a yellow thatch cap. It has more charm than our
  plank box, but it reads as a villager's home, not something you defend, and its cone of thatch leaves no roof for
  the roof turret slot (rooms carry turrets, D4) or for stacking (D9). Fitted to the shack's 12-stud footprint it
  comes out shorter and smaller on screen.
- **Barracks vs Stone Keep:** a long hall with a grey gable roof, white walls and dark timbers. Well made, but it is a
  house. Our keep's crenellations and gem read as "fort" from across the plaza; the hall reads as a farm building.
- **Castle Keep vs Eternity Citadel's keep:** the best piece in the pack: a square tower with corner turrets, cone
  roofs, battlements, arrow slits and steps. Beside our citadel it looks finer, but it has none of the tier read
  (gold parapets, rainbow banners, flags) that makes an Infinite look Infinite.
- **Spiked Roller vs Crate Stack:** a towed siege cart; at the crate's size it is 2.7 × 1.5 × 3 studs and unreadable.
  Not a barricade.

## Round 2: wired in with our palette (`IM.Build` with the data on)

The ItemModels hook from the brief was put into Studio for the test only (and taken out again; ItemModels in Studio
is back to the text in git, 74622 2727515367). Cottage on the Timber Shack, Barracks on the Stone Keep, and on
fortresses the Castle Keep on keeps and towers and the Barracks on plain rooms, painted with each item's own colours,
our Neon tier accents and banners kept.

- `round2-desktop-shack-stonekeep-dressed.jpg`, `round2-desktop-granitekeep-dressed.jpg`,
  `round2-desktop-citadel-moonstone-dressed.jpg`, `round2-desktop-citadel-dressed-close.jpg`,
  `round2-desktop-desert-row.jpg`; phone: `round2-phone-citadel-dressed-vs-ours.jpg`.
- **Granite Keep (Epic, 2 × 2 plain rooms):** four gable-roofed halls side by side: a row of cottages, not a
  fortress. Turret slots would sit on pitched roofs, and the deck other pieces stack on (D19) is gone.
- **Crystal Bastion (Legendary):** the gold paint lands on the roofs and frames, so it still reads gold, but as gold
  houses. Ours reads as a gold fort.
- **Moonstone Hall (Mythic) and Eternity Citadel (Infinite):** the worst. Our gold parapet ring (kept so the tier
  still reads) floats around the narrower kit towers, the kit's gold cone turrets poke out beside it, and gable-roofed
  halls sit between them. On a phone the dressed citadel is a jumble of gold frames and white roofs; ours reads at a
  glance as one rainbow fortress.
- **Watchtower Post (Rare platform):** nothing in the sampler fits a deck, so it stayed ours.
- **Desert:** the red-roofed hall and the thatch hut look like a European village dropped into the sand; our keep
  sits in it fine.

## Round 3: the fairest variant (Castle Keep on towers and keeps only)

- `round3-desktop-citadel-kit-towers-only.jpg`, `round3-desktop-kit-tower-close.jpg`.
- Kit towers with their own battlements (our parapet hidden), our plain rooms left alone, our banners kept.
- Still loses: the banner hangs in mid-air beside the narrower kit tower (it is placed on our room's side wall,
  which the kit hides); the kit's walls sit inside the cell, so gaps open where rooms meet; its fine stone bands and
  small battlements beside our chunky blocks read as two building styles, which breaks "one asset family per world".

## Flojuhu sample

- `flojuhu-desktop-sample-room.jpg`, `flojuhu-phone-sample-room.jpg`.
- In its own colours a room is a grey-white box with brown corner posts and no roof (the sample has none). It looks
  bare next to every one of ours, and because the colour is one palette texture, `Color` can't give it tier colours,
  styles or mutation tints without new textures. Its paid packs add walls, towers and roofs, but the tinting problem
  stays.

## Per kind

| Kind | Tiers | Kit or ours | Why |
|---|---|---|---|
| Room | Common–Rare | ours | Cottage and Barracks are houses with pitched roofs: no roof slot, no deck, wrong read |
| Fortress plain room | Epic+ | ours | gable halls in a grid read as a village; turrets would sit on pitched roofs |
| Fortress tower / keep | Legendary+ | ours | Castle Keep is the best piece, but it floats our banners, leaves gaps between rooms and mixes two styles; ours carries the tier read |
| Wall, barricade | all | ours | the sampler has no wall or barricade piece (the Spiked Roller is a cart) |
| Platform | all | ours | no deck piece |
| Spiked ring, bells, pads, traps, barracks | all | ours | not in either kit |
| Anything from Flojuhu | all | ours | palette texture: no tier colours or mutation tints; the sample is bare |

## Checks 1–9

Not run: they check a kit that is wired in, and none is. Check 1's `Report()` was run on the cleaned pieces (clean).

## Left in Studio

- `ServerStorage.KitImport` (the raw inserts) is deleted.
- The four cleaned RabiMaster9 pieces moved to `ServerStorage.StructureKitsTried` (out of ReplicatedStorage, so no
  client downloads them). They are free and only kept so a later try doesn't have to clean them again; delete them
  if you'd rather not keep them.
- `Data.StructureKits` and `Util.StructureKits` stay as they are (`Enabled` false, no hook in ItemModels), so nothing
  changes in game.

## For the user

Neither free kit makes our structures look better, and the reasons are about shape, not polish: the RTS pieces are
village buildings with pitched roofs, and our rooms need flat roofs for turrets and stacking and a clear tier look.
Options: keep ours (and cancel the line), or name a different kind of asset you'd like tried (for example a modular
castle wall and tower kit with flat roofs, ideally one whose parts take `Color`).
