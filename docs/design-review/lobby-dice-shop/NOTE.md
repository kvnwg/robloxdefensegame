# Lobby: Dice Shop facade (2026-12-14)

User request: "fix the dice shop wall". The lobby-luxury review had already flagged the Dice Shop as bright and busy in the foreground.

## Before (`before_front.jpg`, `before_arrival.jpg`)
- The arch was a ring of 16 tumbled giant dice, white and red, each covered in black pips. They were the brightest thing in the lobby under bloom.
- Behind the dice was a purple sunburst made of differently shaded lining slabs.
- The front posts were salmon-brown, and the interior walls were washed-out lavender.
- The meadow terrain (surface at 62.9) ran through the shop floor (top at 61), so grass grew over the floor and the pedestal bases. The Item Index had the same problem.

Everything competed at the same volume, and the sign was the quietest thing on the facade.

## What makes the reference's attractions read as premium
- One calm, dark mass per attraction.
- Light comes from inside and is concentrated at the entrance.
- One strong sign.
- A few small, saturated accents near the door.
- No high-contrast repeating pattern on the facade.

## What changed (`MapTools.LobbyCaves`, theme `Dice`)
- **Marquee arch:**
  - Uniform deep-plum velvet voussoirs with gold piping along the inner and outer edge of the band, and one ring of 35 warm amber bulbs on the band face.
  - This replaces the dice ring, the sunburst and the gold bulbs that used to hang inside the arch.
- **Hero dice only:**
  - One pair of big rounded dice crowns the keystone (ivory 6 + red 1, a lucky seven).
  - A small cluster sits at one foot (ivory + red) and a single die at the other. They are sized to stand clear of the meadow grass.
  - The dice are rounded toy dice (`bigDie`: core slabs, edge cylinders, corner balls), with pips on the faces you can see.
- **Velvet vault:** a near-uniform dark plum lining, so there are no stripes. The inside glow is softer (`GlowScale` 0.6).
- **Interior:** walls, wainscot, posts, ceiling, floor and steps take the plum palette (`Interior` colours, old colour kept in `CaveOrigColor`; `Restore()` puts them back). The red mat stays.
- **Floors:** `carveFloor` cuts the meadow terrain out of the Dice Shop and Item Index floors (Floor + Step footprint).
  - Smooth terrain draws its surface about 2 studs above the filled voxel height, so the fill stops 2.5 under the floor part.
  - The surface now ends at 59.5 under floors at 61, and it ramps up to the meadow at each mouth.
- `LobbyPremium.Smooth.Apply()` was re-run after the rebuild, so the cave rock stays smooth-shaded.

## Rounds
- **r1** (`r1_front.jpg`): the marquee reads well. But the foot dice (3.4–3.6 studs) were swallowed by the grass, and the red one read as a red smear. They went to 4.4–7 studs and were raised slightly.
- **Final:**
  - `final_front.jpg`: crest, clean marquee, glowing displays inside, and readable foot dice.
  - `final_arrival.jpg`: from the spawn the Dice Shop is a calm purple marquee, as polished as the Item Index opposite it.
  - `final_phone_front.jpg`: the phone view (iPhone 17 Pro).
- No errors in the Output.

## Also fixed (user report): the toy train was under the ground
`train_fixed.jpg` and `train_fixed_eye_level.jpg`: the Grasslands train loop was built for the old part floor, 2.4 studs under the meadow. `LobbyPortalScapes` now lifts it onto the terrain surface and paints a gravel (Salt) track bed under it, so the grass doesn't grow through the rails.

## Still open
- The "BETTER DICE = MORE LUCK!" banner inside is purple text on a purple wall (low contrast).
