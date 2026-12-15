# Desert arena: review note (World 2)

Plan: `PLAN.md`. Before: `r0-old-aerial.jpg`, `r0-old-lane.jpg`.

## What was built
- **Kit** (`ServerStorage.ArtKit.Desert`, built by `MapTools.ArtKit.Desert`; kit shots `kit-r1…r3-*.jpg`):
  - **Plants:** saguaros, barrel cactus, prickly pear, palms, dead tree, agave, dry tufts.
  - **Rocks:** banded sandstone rocks, hoodoos, mesas, three cliff shapes for the edge (stepped wall, low shelf, twin spires) and far buttes.
  - **Built:** low walls, planters, gate pillars with braziers, torch posts.
  - **Cloth:** tents, stalls, shade pavilions and an oasis pergola in one red / cream / teal weave.
  - **Props:** pots, crates, barrels, rugs, carts, signposts, a well, banners, bones.
  - **Landmarks:** rock arch, temple, obelisks, broken columns, giant stone feet, windcatcher, fossil ribcage.
- **Map** (`MapTools.DesertDecor`, stored with `WorldMapCapture.Capture("Desert")`, about 11.1K parts):
  - **Base rim:** four shade pavilions (red and teal, with braziers), low walls, planters, and gate pillars at each road mouth.
  - **Roads:** torch posts every 45 studs on alternating sides, with rocks, tufts and pebbles along the edges. Each road has its own roadside: canyon road NE, palm road SE, pilgrim road SW, bone road NW.
  - **Scenes:**
    - East: an oasis in a dug basin with water, 12 palms, reeds, a pergola, a well and tents.
    - South: a caravan camp with tents round a fire, market stalls, a windcatcher tower and a corral.
    - West: temple ruins on the ridge, with an obelisk avenue, braziers and the stone feet.
    - North: a mesa canyon with the rock arch, mesas, hoodoos, the ribcage and dead trees.
  - **Clusters and edges:** natural clusters fill the sectors between the scenes. The edge is varied banded cliffs (three shapes, scales 1.25–2.3, spires in front). A ring of far buttes (streaming Persistent) stands outside it.
- **Look:** `Worlds.Desert.Lighting`, a late-afternoon sun at clock 16.4 with long shadows, plus:
  - warm haze;
  - a warm grade;
  - `TerrainColors` (sand, sandstone, clay rock, roads in packed earth).
- **Sandstorm** (`WeatherController`):
  - a dust Atmosphere;
  - a sandy cloud deck;
  - under the deck, the cartoon skybox swapped on the client for a one-texture dusty sky (free Creator Store "Sandstorm Skybox", model 3427391600, texture 2938205444).
- **Hazard pill** ("Scorching sun!", "Sandstorm"): now sits in the HUD's top-left stack under START WAVE. It used to sit over the roll slot's item name.

## Critique rounds
- **r1** (`r1-aerial`, `r1-plaza-east`, `r1-south`). Problems found:
  - Blotchy orange sandstone patches looked like camouflage, and the roads were dark smears.
  - The edge was one cliff model repeated, so it read as an endless plywood wall.
  - The camp read small from the base.

  Fixes: closer Sandstone/Ground terrain colours, two more cliff shapes with varied scale and depth plus spires, and the camp scaled up (tents ×1.3, stalls ×1.15).
- **r2** (`r2-south-rim`, `r2-northeast`, `play-spawn`, `oasis`, `caravan-camp`, `lane-northwest-horde`). The ground is warm and even, the rim varies, and the scenes read from the plaza. Enemies walk the roads cleanly. The edge was cut to 3.3K parts (talus pieces removed) to keep the map near 11K parts.
- **Storm r1** (`storm-r1-olive`): the dust turned olive and teal. Atmosphere haze takes its colour from the skybox, and the cartoon sky is blue.
- **Storm r2** (`storm-r2-no-sky`, `storm-r2-blue-band`): hiding the sky plus a sandy cloud deck fixed the colour. But distant ground faded into the bare default sky, which left a light-blue band on the horizon.
  - Ruled out: water (only the oasis has any), LOD, a ground underlay and a horizon wall.
  - Also tried: a warm colour-correction tint over the cartoon sky, which made it olive again.
- **Storm final** (`final-storm`): a uniform dusty skybox under the cloud deck. The haze and the horizon are one even amber with no band.
- **Phone** (`phone-r1-pill-centre`, then `final-phone-heat-pill`, iPhone 750 × 381): the hazard pill used to cover the roll slot's item name. Now it sits under START WAVE.
- **Final views:** `final-aerial`, `final-temple-road`, `final-canyon-road`, `final-storm`, `final-phone-heat-pill`.

## Why
- **SmoothPlastic, not Roblox's Sandstone material,** on the kit stone: the material reads as a realistic texture next to our flat stylized props (`kit-r2-rocks-sandstone-texture.jpg`).
- **Why the sky is swapped in storms:** see Storm r1 and r2 above. The swap happens on the client only, while the cloud deck already covers most of the sky.

## Known issues
- **The first storm of a session** shows a pale blue haze on the far rim for about 4 s (`storm-first-of-session.jpg`). This is while Roblox relights the scene from the new sky. Later storms are clean.
  - Drawing the sky once behind the loading screen didn't help, because the loading screen can be gone after about 0.1 s.
- **`ServerStorage.DesertDecorBackup`** holds the old Desert decor. It can be deleted once this review is accepted.
