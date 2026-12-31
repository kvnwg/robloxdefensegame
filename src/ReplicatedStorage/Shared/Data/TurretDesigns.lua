--[[
TurretDesigns: how big each turret is and which signature design an Epic+ turret is built with
(user request 2026-12-14: "higher rarity turrets should be much bigger, and have very interesting designs.
look at fantasy/scifi/steampunk, etc types of guns and weapons and model after those").
Plan and review: docs/design-review/turret-designs/.

Scale: model and hitbox size per rarity tier (1 = the 4 x 5 x 4 stud base turret). The model is built at scale 1
and scaled with Model:ScaleTo, so aim pivots, the muzzle and particles grow with it.
(Every size can hang on a wall since 2026-12-31: free mounts, GameConfig.Placement.Mounts, with a bracket that grows
with the turret. Until then WallMountMaxScale 1.35 kept Legendary and bigger ones off them.)
ById: Design = a builder in Util.TurretDesigns, Variant = that builder's variant switch (optional).
Turrets not listed here use the standard archetype for their Projectile (ItemModels).
]]

return {
	Scale = {
		Common = 1, Uncommon = 1.05, Rare = 1.15, Epic = 1.3, Legendary = 1.5,
		Mythic = 1.7, Divine = 1.9, Celestial = 2.1, Cosmic = 2.35, Infinite = 2.6,
	},

	ById = {
		-- Epic: steampunk & craft
		NeedleStormNest = { Design = "SteamGatling" },
		HornetSwarmHive = { Design = "SteamGatling", Variant = "Hive" },
		QuicksandMortar = { Design = "BoilerMortar", Variant = "Sand" },
		ToadstoolMortar = { Design = "BoilerMortar", Variant = "Mushroom" },
		SeismicThumper = { Design = "BoilerMortar", Variant = "Thumper" },
		BogBlaster = { Design = "ClockworkCannon", Variant = "Bog" },
		GlacierCannon = { Design = "ClockworkCannon", Variant = "Glacier" },
		ArcReactorTower = { Design = "TeslaTower" },
		HawkEyeSniper = { Design = "Railgun", Variant = "Scope" },
		LongshotRailgun = { Design = "Railgun", Variant = "Long" },
		PlasmaPinwheel = { Design = "PrismEmitter", Variant = "Pinwheel" },

		-- Legendary
		MortarMaw = { Design = "BoilerMortar", Variant = "Maw" },
		MagmaMortar = { Design = "BoilerMortar", Variant = "Magma" },
		MeteorHammer = { Design = "ClockworkCannon", Variant = "Meteor" },
		ThunderTotem = { Design = "TeslaTower", Variant = "Totem" },
		ClusterRocketRack = { Design = "MissileBattery", Variant = "Cluster" },
		HexboltArbalest = { Design = "ArcaneBallista", Variant = "Hex" },
		PrismLancer = { Design = "PrismEmitter", Variant = "Lance" },
		AuroraBeamTower = { Design = "PrismEmitter", Variant = "Aurora" },
		LavaLance = { Design = "PrismEmitter", Variant = "Lava" },
		AuroraIceSpire = { Design = "CrystalSpire", Variant = "Aurora" },

		-- Mythic: fantasy & arcane tech
		CinderstormBattery = { Design = "BoilerMortar", Variant = "Battery" },
		KrakenCannon = { Design = "ClockworkCannon", Variant = "Kraken" },
		StormSpire = { Design = "TeslaTower", Variant = "Spire" },
		MireEelCoil = { Design = "TeslaTower", Variant = "Eel" },
		GravityWellLauncher = { Design = "MissileBattery", Variant = "Gravity" },
		TidalHarpoon = { Design = "ArcaneBallista", Variant = "Harpoon" },
		NebulaNeedler = { Design = "PrismEmitter", Variant = "Needles" },
		FrozenOrbitRing = { Design = "CrystalSpire", Variant = "Orbit" },
		FrozenTimeClock = { Design = "TimeClock" },

		-- Divine
		TempestChoir = { Design = "TeslaTower", Variant = "Choir" },
		SolarFlareArray = { Design = "MissileBattery", Variant = "Solar" },
		DawnChoirLance = { Design = "AngelLance" },
		LeviathanMawTurret = { Design = "BeastMaw" },
		SoulfireBrazier = { Design = "SpiritBrazier", Variant = "Brazier" },
		PhantomLanternGun = { Design = "SpiritBrazier", Variant = "Brazier" }, -- the Phantom Brazier Gun (no lanterns since 2026-12-16)

		-- Celestial / Cosmic / Infinite: cosmic sci-fi
		CyclonePiercer = { Design = "TeslaTower", Variant = "Cyclone" },
		WraithChimeTower = { Design = "TeslaTower", Variant = "Chime" },
		ConstellationCannon = { Design = "MissileBattery", Variant = "Constellation" },
		StarfallBattery = { Design = "MissileBattery", Variant = "Starfall" },
		GaleWardenBallista = { Design = "ArcaneBallista", Variant = "Gale" },
		QuasarSpire = { Design = "TeslaTower", Variant = "Quasar" },
		DarkMatterDriver = { Design = "Railgun", Variant = "DarkMatter" },
		EventHorizonEmitter = { Design = "Singularity", Variant = "Horizon" },
		ZephyrHaloCannon = { Design = "Singularity", Variant = "Zephyr" },
		SingularityPrism = { Design = "Singularity", Variant = "Prism" },
		OmegaParadoxEngine = { Design = "Singularity", Variant = "Paradox" },
		TheLastShot = { Design = "Railgun", Variant = "LastShot" },
		-- Expansion 4 (balance model, 2026-12-16): each needs its own variant built in Util.TurretDesigns and
		-- reviewed (docs/design-review/balance/BRIEF.md); until then the builder draws the design's base look.
		ThunderforgeRailgun = { Design = "Railgun", Variant = "Thunder" },
		StarbinderArbalest = { Design = "ArcaneBallista", Variant = "Star" },
		SeraphfallMortar = { Design = "BoilerMortar", Variant = "Seraph" },
		CometTailPrism = { Design = "PrismEmitter", Variant = "Comet" },
		AuroraHaloLance = { Design = "AngelLance", Variant = "Halo" },
		SupernovaHowitzer = { Design = "ClockworkCannon", Variant = "Nova" },
		StarstormCoil = { Design = "TeslaTower", Variant = "Starstorm" },
	},
}
