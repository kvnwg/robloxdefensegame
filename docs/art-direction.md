# Roll a Defense — Art Direction

One game, one look. Every arena, the lobby, every prop, turret, enemy and UI accent follows this guide.
References: `docs/reference/art-direction/` (asset consistency, layered lighting, mood) and the lobby reference video
(premium cove, themed portals, flagstone floor). We copy the *qualities*, never another game's buildings,
characters, names or art.

## 1. Asset style

**Chunky stylized low-poly.** Big readable silhouettes, few large shapes rather than many small ones, faceted
(flat-shaded) surfaces, soft rounded shapes only where the form is organic (canopies, bushes, snow, moss).

Rules for every asset:
- **No default Roblox look.** Never default grey (163,162,165) / white Plastic, never studs/inlets, never a lone
  untextured block. Use `SmoothPlastic` for painted/organic shapes and textured materials (Slate, Wood, WoodPlanks,
  Cobblestone, Sandstone, Basalt, Snow, Glacier, Marble, Sand, Mud) for built and natural surfaces.
- **Bevels.** Built blocks (flagstones, stones, planks, slabs, cliffs) get a lighter, inset cap on the top face
  (0.1–0.5 studs thick, inset ~10% of the smaller side, colour lerped 10–25% towards the light/ambient tint).
  This reads as a soft bevel and is the signature of the kit.
- **Shapes from the kit, not ad-hoc.** Pyramids from 4 corner wedges (rotated 180°, see `Kit.pyramid`), ellipsoids
  from a block + sphere SpecialMesh (`Kit.blob`), vertical cylinders (`Kit.cyl`). Organic clusters = 3–7 overlapping
  blobs of 2–4 related shades, lighter on top.
- **Jitter.** Nothing perfectly aligned: ±2–8° tilt, ±10–35° yaw, ±10–30% size on repeated props.
- **Scale** (character = 5 studs tall): fence 3.5, lantern post 11–13, door 8, small bush 2–4, round tree 12–20,
  pine 14–26, rock 2–10, cliff wall 40–180. Paths 10–16 wide, plaza stones 4–6.
- **Palette first, then material.** Each world has a palette (below). Props pick from it; never invent new hues.
  Rarity colours (Rarities data) are reserved for items, reveal FX and UI and stay readable on every world.
- **Glow is a highlight, not a surface.** `Neon` only for lamp glass, crystals, runes, portals, lava cracks,
  mushrooms, bulbs — small or thin parts. Bloom does the rest.

## 2. Lighting recipe (all worlds)

Layered lighting, always in this order:
1. **Mood ambient** — cool and dim for night worlds, warm and soft for day worlds. Set `Ambient`,
   `OutdoorAmbient`, `ColorShift_Top/Bottom`, `EnvironmentDiffuseScale` 0.3–0.55.
2. **Key light** — sun or moon from `ClockTime` / `GeographicLatitude`, soft shadows (`ShadowSoftness` 0.2–0.4).
3. **Practical lights** — the world's lanterns / fires / crystals / lava: warm or themed `PointLight`s
   (Range 14–26, Brightness 0.8–1.8) that make **pools of light on the ground**. Contrast with the ambient is the
   point (warm lantern vs blue night). **Shadows off** on practical lights except ≤ 4 hero lights per arena.
4. **Atmosphere** — `Atmosphere` Density 0.28–0.42 + Haze so the distance fades into the world's fog colour and
   the map edge disappears.
5. **Grade** — `ColorCorrection` (saturation, contrast, tint) to unify, `Bloom` (Threshold 1.3–2.1) for glows,
   light `SunRays` on day worlds only, `DepthOfField` far blur only (nothing within ~300 studs blurred).

All values live in `Worlds.<w>.Lighting` (and `Night` for cycle worlds) / `Lobby.Lighting`, applied by
`LightingService`. Lighting **Technology must be Future** (user setting) — the recipe is tuned for it.

## 3. Worlds: palette, materials, lighting

| World | Mood | Palette (hex) | Materials | Practical lights | Ambient / fog / grade |
|---|---|---|---|---|---|
| Lobby (cove) | Premium blue dusk, festive | night blue #1C2050, slate #6E6A96, moss #3A6C58, snow #E8ECFF, lantern #FFB05C, bulbs multi | Slate, SmoothPlastic, Snow, Glass | Lanterns (warm), fountain + crystals (cyan), string lights | Ambient #6E6C96, fog #6E78D2, sat +0.18, tint #F0EEFF |
| 1 Grasslands | Day: bright storybook meadow. Night: warm lanterns vs blue night | grass #4F9A5A/#6DB86A, path #B99A6E, wood #7A5236, stone #8C8AA0, roof #B5523B, flowers #FF9AC8/#FFE070 | Grass, Ground, WoodPlanks, Wood, Slate, Cobblestone | Lantern posts + windows (#FFB766), campfires | Day: warm sun, fog #CDE4FF, sat +0.25. Night: ambient #3C4A82, fog #34427A, lanterns carry the scene |
| 2 Desert | Bleached heat, long shadows, amber dusk on storms | sand #E7C58A, sandstone #D29A5C, clay #B5663B, cloth #C6453A/#2E8B8B, cactus #5E8F4E | Sand, Sandstone, Fabric, Wood | Braziers / torches (#FF9A3C), sun-baked | Ambient #A88A6A, fog #E8C89A (sandstorm denser), sat +0.12, warm tint |
| 3 Snow | Cold blue vs ember glow | snow #EEF3FF, ice #9FD6FF, rock #5E6684, pine #2E5A5C, wood #6B4A3A | Snow, Glacier, Ice, Slate, Wood | Campfires / braziers (#FF8A3C), ice crystals (#7FD0FF) | Ambient #6A78A8, fog #B8C8EE (blizzard denser/whiter), tint #E6F0FF |
| 4 Swamp | Toxic murk, green haze | mud #4A4232, water #2F5A48, moss #5C7A3A, wood #4E3B2C, toxic #9BFF4A | Mud, Grass, Wood, SmoothPlastic | Toxic mushrooms / lanterns (#A6FF5A), fireflies | Ambient #3E4A36, fog #4F6A42 dense, sat -0.05, green tint |
| 5 Volcano | Lava orange vs black rock | basalt #2C2628, ash #5A5052, lava #FF6A1E, ember #FFB04A, obsidian #1A1420 | Basalt, CrackedLava, Slate, Neon (cracks) | Lava pools / cracks (#FF6A1E), braziers | Ambient #4A2E2A, fog #5A2E22 + ember particles, contrast +0.18 |
| 6 Ocean Islands | Tropical sunset, turquoise water | sand #F0DCA8, water #2EC4D8, palm #3E9A5A, wood #9A6A42, coral #FF7A8C | Sand, Wood, SmoothPlastic, Glass (water) | Tiki torches (#FFA04A), lighthouse beam | Ambient #8A7AA0, fog #F4B48A→#9AC8E8 horizon, sat +0.22 |
| 7 Haunted Forest | Always night, violet dread | bark #2E2A36, moss #3A4A3E, stone #46425A, ghost #B48CFF, candle #FFC46A | Slate, Cobblestone, Wood, Neon (spirits) | Candles / lanterns (#FFC46A) as decor (turret range comes back near a room or fortress since D26; the Lantern items are gone), spirit flames (#B06EFF) | Ambient #2A2440, fog #2E2648 dense, sat -0.1, violet tint |
| 8 Sky Realm | Golden hour above the clouds | marble #F2F0FA, gold #FFCC50, cloud #FFFFFF, sky #8EC8FF, grass #7FC87A | Marble, SmoothPlastic, Metal (gold) | Gold braziers / crystals (#FFE6A0) | Ambient #B4AACC, fog #FFE6C8 → cloud sea, bloom stronger |

**Day and night.** Worlds with a day/night cycle (Grasslands; any world whose `DayClock` is set) must look good at
both ends: practical lights are always on but only *matter* at night (Brightness scaled by `LightingService` night
look if needed); day relies on the sun and sky. Check both with DEBUG > Toggle night.

**Gameplay colours.** Placed turrets/structures keep their rarity trims and tier VFX (readability wins), but their
base body uses the world-neutral kit materials so they sit in the scene. Enemies use each world's palette with a
lighter rim colour so they read against the ground. UI keeps the global theme; world accents (banners, weather
pills) use the world's practical-light colour.

## 4. Set dressing

- **Density:** no empty grass. Every 10×10-stud cell outside lanes and build space holds something — tufts,
  flowers, pebbles, a bush, a rock. Clusters of 3–7 props, not even spacing.
- **Along paths/lanes:** edge stones or fence runs on both sides, lantern posts every 30–45 studs (alternating
  sides), props (barrels, crates, signs, bushes) every 10–15 studs, but **lanes stay clear**: nothing collidable
  within the lane width + 4 studs.
- **Map centre (build space):** keep the buildable flat radius (`Map.CoreFlatRadius`) free of collidable props;
  dress its rim with low walls, planters, lanterns and a ring of lights so the base area is a lit "stage".
- **Edges / framing:** a continuous wall of tall trees, cliffs, mountains or structures (two layers: near 30–80
  studs tall, far 100–180) so the map edge and the void are never visible from any playable spot. Atmosphere
  fades the far layer.
- **Ground details:** paths are flagstones or packed dirt with stone borders, not flat parts; scatter pebbles,
  leaves, puddles, snow drifts, sand ripples per world.
- **Hero landmarks:** 2–4 per arena (windmill, ruin, lighthouse, crypt, shrine) to orient players.

## 5. Asset kits

Each world has a kit in `ServerStorage.ArtKit.<World>` (folder of Models, each with a PrimaryPart at the ground
centre, attribute `Kit = <World>`), built by `ServerStorage.MapTools.ArtKit.<World>` from the shared helpers
`ServerStorage.MapTools.LobbyPremium.Kit`. Minimum per kit: 3 trees, 2 bushes, 3 rocks, 1 cliff/edge piece, fence
+ post, lantern/practical light, 2 ground details (tufts, pebbles…), 2 set-dressing props (crate, barrel, sign,
cart…), 1 landmark. Arenas are dressed only by cloning kit models (plus terrain), so every prop matches.

## 6. Performance (mobile first)

- Reuse: clone kit models; no unique meshes per placement. Prefer few large parts over many small ones.
- Shadow-casting lights: **≤ 4 per arena** (`PointLight.Shadows = true`); all others false. Tiny parts
  (tufts, bulbs, flowers, glows) `CastShadow = false`, decorative parts `CanCollide = false`, `CanQuery = false`
  where possible.
- Particle emitters: low Rate (≤ 20), only on hero props; respect the `LowFx` setting on the client side.
- Group decor by region in Models (`Cell_x_z`) so `StreamingEnabled` can stream them; Atomic for kit models that
  must appear whole.
- Part budget per arena: decor ≤ ~12K parts. Lobby ≤ ~16K.
