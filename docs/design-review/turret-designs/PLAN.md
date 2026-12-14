# Turret designs by rarity: plan (user request 2026-12-14)

> "higher rarity turrets should be much bigger, and have very interesting designs. look at fantasy/scifi/steampunk,
> etc types of guns and weapons and model after those"

## What makes the references read as premium
I searched for stylized steampunk cannons, sci-fi railgun/plasma turrets and fantasy tower-defense towers (asset packs,
concept art, tower-defense kits). What the good ones share:

1. **One dominant silhouette per weapon**, readable from the gameplay camera 40–60 studs up:
   - long rails (sniper);
   - fat drum + barrel cluster (gatling);
   - squat flared bowl (mortar);
   - tall spire (tesla);
   - wide limbs (ballista);
   - floating rings (cosmic).
2. **Visible mechanism** that looks like it does something. In the good steampunk examples it is gears, pistons,
   boilers, pipes, gauges and smokestacks. In the sci-fi ones it is capacitor canisters, coils, vents and armour
   plates with panel lines. The fantasy ones use runes, a carved frame and a winch. A design that's too sleek with no
   mechanism reads as generic.
3. **Three material layers:**
   - a dark structural body (iron / gunmetal / basalt / dark wood);
   - a warm or bright accent metal (brass, copper, gold, white plate);
   - one emissive focal point (energy core, lens, crystal, furnace mouth).

   Glow is the highlight, never the surface (art direction).
4. **Chunky, exaggerated proportions:** oversized muzzles, thick rims, big bolts. Details are clustered in a few
   places, not sprinkled everywhere.
5. **Secondary motion sells "alive":**
   - spinning barrel clusters;
   - turning rings;
   - bobbing crystals;
   - a radar dish;
   - steam puffs.

## Size
`Data.TurretDesigns.Scale` by tier (hitbox and model). The base turret is 4 x 5 x 4 studs.

| Tier | Scale | Hitbox (W × H) |
|---|---|---|
| Common | 1.0 | 4 × 5 |
| Uncommon | 1.05 | |
| Rare | 1.15 | |
| Epic | 1.3 | |
| Legendary | 1.5 | |
| Mythic | 1.7 | |
| Divine | 1.9 | |
| Celestial | 2.1 | |
| Cosmic | 2.35 | |
| Infinite | 2.6 | 10.4 × 13 |

- The whole model is built at scale 1 and then `Model:ScaleTo`, so the aim pivots, muzzle and emitters scale with it.
- Turrets bigger than `WallMountMaxScale` (1.35) can't hang on room walls. `ItemCatalog` drops "Wall" from their
  Mounts, so the build pads and the server agree.
- Tier VFX rings and particles scale with the turret.

## Theme by tier band
- **Epic / Legendary — steampunk & craft:** brass, copper, rivets, boilers, gauges, smokestacks, gears.
- **Mythic / Divine — fantasy & arcane-tech:**
  - runes, floating crystals, beast heads, a clock tower;
  - haunted braziers, angel-wing lances;
  - tesla tech.
- **Celestial / Cosmic / Infinite — cosmic sci-fi:**
  - parts float free of the base;
  - rings orbit;
  - energy cores;
  - black holes;
  - impossible gyroscopes.

## Designs (`Util.TurretDesigns`, picked per item in `Data.TurretDesigns.ById`)

| Design | Genre | Silhouette | Items |
|---|---|---|---|
| SteamGatling | steampunk | spinning 6-barrel cluster, ammo drum, boiler + stack, gauge | NeedleStormNest, HornetSwarmHive (hive variant) |
| BoilerMortar | steampunk | squat flared mortar in a gear ring, boiler, pistons | QuicksandMortar, ToadstoolMortar, SeismicThumper, MortarMaw, MagmaMortar, CinderstormBattery |
| ClockworkCannon | steampunk | long brass cannon on two big cog wheels, flywheel | BogBlaster, GlacierCannon, MeteorHammer, KrakenCannon |
| TeslaTower | steampunk/sci | copper coil on ceramic insulators, torus crown, orb, capacitor jars | ArcReactorTower, ThunderTotem, StormSpire, MireEelCoil, TempestChoir, CyclonePiercer, WraithChimeTower, QuasarSpire |
| Railgun | sci-fi | armoured breech, twin rails with an energy strip, coil rings, fins | HawkEyeSniper, LongshotRailgun, DarkMatterDriver, TheLastShot |
| PrismEmitter | sci-fi/arcane | crystal held in a claw cradle with focusing rings | PlasmaPinwheel, PrismLancer, AuroraBeamTower, NebulaNeedler, LavaLance |
| MissileBattery | sci-fi | armoured launcher box with tube grid, radar dish | ClusterRocketRack, GravityWellLauncher, SolarFlareArray, ConstellationCannon, StarfallBattery |
| ArcaneBallista | fantasy | carved frame, gold recurve limbs with runes, winch, banner | HexboltArbalest, TidalHarpoon, GaleWardenBallista |
| CrystalSpire | fantasy | rune obelisk, floating crystal cluster, orbiting rune rings | AuroraIceSpire, FrozenOrbitRing |
| TimeClock | fantasy-clockwork | clock tower with a face, hands, pendulum, gears | FrozenTimeClock |
| BeastMaw | fantasy | open-jawed beast head with teeth, glowing eyes, fins | LeviathanMawTurret |
| SpiritBrazier | fantasy (haunted) | clawed brazier / ornate lantern with ghost flame, chains | SoulfireBrazier, PhantomLanternGun |
| AngelLance | fantasy (divine) | winged lance with a halo | DawnChoirLance |
| Singularity | cosmic | black core, accretion disk, lensing rings | EventHorizonEmitter, ZephyrHaloCannon, SingularityPrism, OmegaParadoxEngine |

Each design takes the item's colour as its accent, the tier trims (silver → gold) and a variant switch, so items that
share a design still differ.

## Motion
- Parts in Models with the attribute `Spin` (degrees/s) and optional `SpinAxis` turn around the Model's PrimaryPart.
- Models with `Bob` (studs) float up and down.
- The motion is animated by `TurretAimController` with the head/barrel they belong to (client only, within 200 studs).

## Review
- Gallery shots (every Epic+ design side by side and at gameplay distance), a phone view, ≥ 2 rounds.
- Notes in `NOTE.md` here.
