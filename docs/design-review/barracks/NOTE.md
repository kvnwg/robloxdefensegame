# Barracks: design review (2026-12-16)

The ask: "Add the Barracks" (docs/FIXES.md). The barracks building, its soldiers and their poses were reviewed in
three rounds each. There was no Studio on the machine that built them, so every picture here is an **offline render**:
`tools/barracks/harness.luau` builds the real models from `src/` with Lune (the same code Studio runs) and
`tools/barracks/render.py` draws them. The renderer gets shapes, sizes, colours and part counts right, but not Roblox's
lighting, materials or Neon bloom. **Final sign-off needs Studio screenshots** (desktop and phone): see BRIEF.md, Test.

How to read the sheets: every model on one sheet is drawn at the same scale, so sizes compare. "parts" is the real
part count of the model.

## The building

### Round 1 (`round1-buildings.jpg`)
A gabled hall per tier, 13 to 28 studs wide, 99 to 139 parts.

Critique:
- It read as a **generic cottage**: a house with a door, not a place soldiers come from.
- The open door leaves stuck out of the front like flaps and looked broken.
- Common to Epic differed only by colour and size.
- The crossed swords on the gable were thin lines; from the game camera they vanished.
- The crystals on the roof of the rarer tiers looked like candles, and the sparkles around the Cosmic and Infinite
  ones read as confetti.
- A dark step in front of the plinth looked like a hole.
- Common was brown walls under a brown roof: no contrast.

### Round 2 (`round2-buildings.jpg`, `round2-buildings-close.jpg`)
Fixes: a gateway with pillars and a lintel and a portcullis hanging in it (no door leaves); round shields along the
side walls; a thatched roof for Common; a big emblem disc with chunky crossed swords on the gable; pennants from Epic,
a bell tower from Legendary, a glowing crystal spire from Divine, a crown of crystals from Cosmic (no more confetti).
The weapon rack and the training dummy on the porch stayed from round 1.

Critique:
- Much more of a barracks: the gate, the shields and the dummy say "soldiers live here".
- **The rack and the dummy stood in front of the banners**, so spears crossed the banner emblems: cluttered.
- The Legendary roof turned **brown** in shade (the roof is a darker shade of the tier colour, and darkened orange is
  brown).
- Every tier is the same gabled-hall silhouette; rarity shows in colour, size and what grows on the roof.

### Round 3 (`round3-buildings.jpg`, `round3-buildings-close.jpg`): current
Fixes: the rack and the dummy moved to the front edge of the porch (a small training yard), clear of the banners;
orange and yellow roofs keep their brightness. The sheet now shows all 14, the world exclusives included.

Critique (honest, what is still weak):
- Banners, emblem and gate now read cleanly; the roofs read as their tier colour.
- **The silhouette is still one gabled hall for every tier.** Size, the bell tower, the spire and the crown carry the
  rarity. I kept it: a barracks is a building the player recognises at a glance, and the rarer ones are clearly bigger
  and taller (the Infinite citadel is 28 x 21 studs, more than twice the Common camp).
- **The world exclusives differ from their tier siblings mostly in wall colour and material** (Sandguard: sandstone,
  Bogwarden: dark swamp wood, Frostwatch: pale ice, Emberguard: basalt). They follow each world's structure look, so
  they match the other structures of that world, but they have no world motif of their own (no domes, icicles or lava
  cracks).
- Legendary (orange-gold roof) and Divine (bright gold metal roof) are close in colour; the Divine spire tells them
  apart.
- The weapon rack is small: from far away it reads as a little fence.

## The soldiers

### Round 1 (`round1-soldiers.png`)
Five looks in the voxel monsters' proportions (big head, short body, stubby legs), dressed by tier: Militia (Common,
Uncommon), Footman (Rare, Epic), Knight (Legendary, Mythic), Paladin (Divine, Celestial), Champion (Cosmic, Infinite).

Critique:
- Weapons stuck straight out in front and were hairline thin: spears and swords disappeared at game distance.
- The Footman's and Knight's shields covered the whole front, so each read as a coloured box with a head.
- The Militia's iron hat read as a **fedora**.
- The Paladin had almost no tier colour (white and gold only).
- The Champion's greatsword was too thin to feel "great".

### Round 2 (`round2-soldiers.png`)
Fixes: weapons held upright at the side, thicker, with bigger spear heads and wider blades; shields moved to the side
on the left arm, so the tabard in the tier colour shows on the chest; a smaller Militia hat; a tabard and cape in the
tier colour on the Paladin; a wide greatsword with a glowing edge for the Champion.

Critique:
- Tier colours read on every look; the five families are easy to tell apart.
- The Militia hat **still read as a hat**, not a helmet.
- The **Infinite Champion's glows were mixed rainbow colours** on different parts (yellow and cyan shoulders, red edge):
  random rather than deliberate.

### Round 3 (`round3-soldiers.png`): current
Fixes: the Militia wears a round steel kettle helm (a dome on a wide brim) seated on the top of the head; the Infinite
Champion glows in one mirrored palette (cyan edge and chest gem, violet shoulder crystals, a gold belt).

Critique:
- The Militia now reads as a soldier at a glance.
- The Champions are dark (dark crystal plate). On grass they read well thanks to the glow; **in a crowd of dark monsters
  they may read less well**. Their health bar (blue) and glowing edges help. Check in Studio.
- 16 parts (Militia) to 20 parts (all others): within the 20-part budget.

## Poses (`round1-poses.jpg`, `round2-poses.png`, `round3-poses.jpg`)
Each look in its key poses from `Util.SoldierPoses`: rest, walk, guard, wind-up, blow, hit taken. Posed the way
Roblox does it (Motor6D `Transform`), so this is exactly what SoldierController writes. A wrist joint turns the weapon
in the fist, so the blade angle is part of every swing.

Round 1 critique:
- Footman and Knight **wind-up hid the blade behind the head**: no readable "raise".
- Their chop blow was **too flat**: it looked like a poke, not a chop.
- The Paladin's wind-up **hid the hammer behind his back**.

Round 2 fixes: the sword is raised and tipped back over the shoulder in the wind-up and comes down about 25 degrees
below level in the blow; the hammer goes high over the shoulder and slams down in front.

Round 3 (`round3-poses.jpg`, current code with the round-3 helm and colours): every swing reads as wind-up then blow.
Still weak: the **hit-taken flinch is small** (a short recoil; on screen it lasts 0.24 s), and the Champion's sweep is
foreshortened from this camera angle.

## Squads at their barracks (`squads.jpg`)
Five barracks with their full squads at the rally line, 6 studs in front, as BarracksService lines them up (guard pose).

Critique:
- The squad clearly belongs to its barracks: same tier colours.
- **Soldiers are small next to the building** (about 4 to 5 studs tall, like the regular monsters; the halls are 11 to
  19 studs tall). That fits "little soldiers", but it means they need their tier colours, the health bar and the hit
  sparks to read in a horde. Check this on a phone in Studio.
