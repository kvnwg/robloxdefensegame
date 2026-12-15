# Item pool back above 150, lantern families (2026-12-15)

The traps left the pool at 144 (81 turrets + 63 structures). Seven new structures bring it to **151** (81 + 70). They
go where the pool was thin:

| Item | Kind | Tier | Why |
|---|---|---|---|
| Bogfire Lantern | Lantern | Legendary, Swamp only | the Swamp lost its third exclusive with its mine |
| Aurora Deck | Platform | Mythic | no platform between Epic and Celestial |
| Sunfall Beacon | Lantern | Divine | no lantern above Legendary |
| Prismatic Rampart | Wall | Celestial | top tiers had few structures |
| Nova Lantern | Lantern | Cosmic | top lantern for the Haunted Forest's darkness |
| Nebula Dais | Platform | Cosmic | top-tier platform |
| Paradox Barrier | Barricade | Infinite | only two Infinite structures before |

Health follows the same curve as their neighbours (`base × Chance^0.45`). The walls and the barricade regenerate 2%
a second, like the other top-tier walls.

## What changed after looking at them

1. **Before** (`01`):
   - Three new lanterns each threw a 60-stud, brightness-2 light, which flooded daylight grass yellow-green.
   - Every lantern except the mushroom one was the same thin garden post, including the existing Lighthouse
     Beacon, Obelisk Lantern and Stone Lantern Shrine. A Divine lantern looked like a Common one.
   - The Infinite barricade was a plain white block.
2. **Lights:** the lamp light is now a soft pool: `LightRadius × 0.22`, 14–28 studs, brightness 1.3
   (`GameConfig.Lantern` LightRangeFrac / LightMin / LightMax / LightBrightness). The real radius is the build
   ring, so gameplay is unchanged.
3. **Lantern families**, picked by name in `ItemModels` (`lanternFamily`, `LANTERN.*`):
   - **Post:** Lantern Post, Spirit Lantern (unchanged).
   - **Mushroom:** Glowshroom Lantern (unchanged).
   - **Shrine:** Stone Lantern Shrine. A stone garden lantern with a firebox and turned-up roof corners.
   - **Jar:** Bogfire Lantern. A crooked wooden post with moss and a hanging jar of fireflies.
   - **Obelisk:** Beacon Lantern, Obelisk Lantern, Sunfall Beacon. A stepped marble spire with a fire bowl;
     Divine+ adds amber sun rays.
   - **Star:** Everlight Lantern, Nova Lantern. A crystal pillar with a spiky star in a cage.
   - **Lighthouse:** Lighthouse Beacon. A striped tower with a gallery, glass lamp room and red cap.
4. **Round 1** (`02`), the problems:
   - The obelisk crowns were a bright wire box around a ball. They became a fire bowl with the orb resting in it.
   - The Bogfire jar glowed white. It now uses the item's lime.
   - The Nova star washed out. It is less lightened now.
   - The sun orb blew out to white, because bright Neon renders white. Its flame is amber now.
5. **Paradox Barrier:** deep violet, so its crystals and the rainbow Infinite tier effects stand out.

## Final

- `03`: all eleven lanterns in a row. Each family has its own silhouette.
- `04`: the new wall, barricade and decks next to their tier neighbours (Aegis Wall, Pulsar Barricade, Halo Deck).
- `05` / `06`: placed in a run, by day (no flood) and at night (soft pools, readable shapes).

Not captured: a phone view of these props. They are world models seen through the same camera as the other
structures, and their tags declutter (see `../request-check/`).
