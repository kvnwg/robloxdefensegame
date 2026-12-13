-- Worlds: 8 worlds in unlock order. All 8 are fully detailed; worlds 2-8 stay Enabled = false until their phase is finished.
-- Common: Id, Name, Order, Enabled, Palette { Ground, Path, Accent, Sky }, Mechanic/Mechanics.
-- Waves: BaseEnemyCount + CountPerWave*(wave-1), capped at MaxEnemyCount; enemy Health =
--   Enemies.Health * HealthGrowthPerWave^(wave-1); bosses also x BossHealthMult. SpawnInterval/BreakSeconds in seconds.
-- Roster: { EnemyId, FirstWave, Weight }. Bosses: { EnemyId, Waves = {...} }.
-- CoopPreset: fixed start for co-op (Luck multiplier, DieId, UpgradeLevels).
-- Cash payout per GameConfig: 10 * waves * 3^(world-1) * CashMultiplier.
local Worlds = {}

Worlds.List = {
	{
		Id = "Grasslands", Name = "Grasslands", Order = 1, Enabled = true,
		Difficulty = "Easy",
		Palette = {
			Ground = Color3.fromRGB(106, 190, 80),
			Path   = Color3.fromRGB(196, 160, 110),
			Accent = Color3.fromRGB(255, 214, 90),
			Sky    = Color3.fromRGB(135, 206, 250),
		},
		Mechanics = {
			DayNight = { CycleSeconds = 240, NightFraction = 0.4, NightEnemyHealthMult = 1.25, NightEnemySpeedMult = 1.1 },
		},
		Waves = {
			BaseEnemyCount = 5, CountPerWave = 0.9, MaxEnemyCount = 90,
			HealthGrowthPerWave = 1.108, -- 1.108^99 ~ 2.5e4 -> wave-100 regular enemies ~1e6 HP
			SpawnInterval = 1.2, BreakSeconds = 20,
			EnemySpeedMult = 1.6,       -- all enemy speeds x this (big map pacing)
			BossEvery = 10, BossHealthMult = 10,
			DamageGrowthPerWave = 1.025, -- enemy damage to Core/structures x1.025 per wave (~11x by wave 100)
			MaxWaveSeconds = 150,        -- next wave starts anyway after this long
		},
		Roster = {
			{ EnemyId = "ThistleWalker", FirstWave = 1,  Weight = 10 },
			{ EnemyId = "DashHare",      FirstWave = 5,  Weight = 6 },
			{ EnemyId = "GnatSwarm",     FirstWave = 8,  Weight = 5 },
			{ EnemyId = "SpitterToad",   FirstWave = 12, Weight = 4 },
			{ EnemyId = "ShieldBeetle",  FirstWave = 18, Weight = 3 },
			{ EnemyId = "BoulderBrute",  FirstWave = 25, Weight = 3 },
		},
		Bosses = {
			{ EnemyId = "HollowStump",     Waves = { 10, 20, 30, 40, 50 } },
			{ EnemyId = "ThornbackTitan",  Waves = { 60, 70, 80, 90 } },
			{ EnemyId = "VerdantColossus", Waves = { 100 } },
		},
		CoreHealth = 1000,
		-- Map: built by ServerStorage.MapTools.TerrainGenerator (see "Map rules" in CLAUDE.md)
		Map = {
			Width = 1200, Length = 1200,           -- studs (3x the Phase 2 400 x 400)
			Seed = 7,
			CoreFlatRadius = 110,                  -- perfectly flat buildable area (terrain top at Y = 0)
			CoreBlendRadius = 190,                 -- hills fade in between flat radius and this
			SpawnDistance = 480,                   -- spawn gates this far from the Core
			SpawnAngles = { 3, 92, 182, 266 },     -- degrees, 0 = north (-Z)
			SpawnPadRadius = 30,                   -- flat pad around each gate
			Hills = { { Wavelength = 260, Amplitude = 22 }, { Wavelength = 110, Amplitude = 9 }, { Wavelength = 45, Amplitude = 2.5 } },
			Valleys = { Wavelength = 180, Threshold = -0.15, Depth = 60 },
			Peaks = { Wavelength = 150, Threshold = 0.25, Height = 260 },
			EdgeMountains = { Start = 520, Full = 590, Height = 90, Variation = 40 },
			Materials = { Main = "Grass", Alt = "LeafyGrass", Steep = "Rock", High = "Slate", Low = "Mud", Path = "Ground" },
			CoopShopStyle = "Grasslands",          -- ServerStorage.CoopShops.<style>
		},
		CashMultiplier = 1,
		CoopPreset = { Luck = 3, DieId = "Stone", UpgradeLevels = { Luck = 2, Money = 2, RollSpeed = 1, Storage = 2, StartingCoins = 2 } },
	},
	{
		Id = "Desert", Name = "Desert", Order = 2, Enabled = true, ClockTime = 13,
		Difficulty = "Medium",
		Palette = {
			Ground = Color3.fromRGB(235, 200, 120),
			Path   = Color3.fromRGB(164, 140, 84),
			Accent = Color3.fromRGB(243, 222, 174),
			Sky    = Color3.fromRGB(247, 233, 201),
		},
		Mechanic = "Sandstorms cut turret range; heat drains player health in direct sun unless in shade or a room.",
		Mechanics = {
			Sandstorm = { MinGap = 70, MaxGap = 130, Duration = 25, TurretRangeMult = 0.6, FogEnd = 120 },
			Heat = { DamagePerSecond = 0.015 },
		},
		Waves = {
			BaseEnemyCount = 6, CountPerWave = 1, MaxEnemyCount = 95,
			HealthGrowthPerWave = 1.112,
			SpawnInterval = 1.15, BreakSeconds = 20,
			EnemySpeedMult = 1.62,
			BossEvery = 10, BossHealthMult = 10,
			DamageGrowthPerWave = 1.026,
			MaxWaveSeconds = 150,
		},
		Roster = {
			{ EnemyId = "DuneScuttler", FirstWave = 1, Weight = 10 },
			{ EnemyId = "SandJackal", FirstWave = 5, Weight = 6 },
			{ EnemyId = "ScarabCloud", FirstWave = 8, Weight = 5 },
			{ EnemyId = "CactusSpitter", FirstWave = 12, Weight = 4 },
			{ EnemyId = "SandstoneGuard", FirstWave = 18, Weight = 3 },
			{ EnemyId = "TombBehemoth", FirstWave = 25, Weight = 3 },
		},
		Bosses = {
			{ EnemyId = "BurrowingWyrm", Waves = { 10, 20, 30, 40, 50 } },
			{ EnemyId = "PharaohSentinel", Waves = { 60, 70, 80, 90 } },
			{ EnemyId = "SunscorchedSphinx", Waves = { 100 } },
		},
		CoreHealth = 1500,
		Map = {
			Width = 1200, Length = 1200,
			Seed = 11,
			CoreFlatRadius = 110,
			CoreBlendRadius = 190,
			SpawnDistance = 480,
			SpawnAngles = { 45, 135, 225, 315 },
			SpawnPadRadius = 30,
			Hills = { { Wavelength = 400, Amplitude = 24 }, { Wavelength = 160, Amplitude = 8 }, { Wavelength = 70, Amplitude = 1.5 } },
			Valleys = { Wavelength = 300, Threshold = -0.3, Depth = 25 },
			Peaks = { Wavelength = 260, Threshold = 0.45, Height = 110 },
			EdgeMountains = { Start = 520, Full = 590, Height = 80, Variation = 30 },
			Materials = { Main = "Sand", Alt = "Sandstone", Steep = "Rock", High = "Limestone", Low = "Salt", Path = "Ground" },
			CoopShopStyle = "Desert",
		},
		CashMultiplier = 1.2,
		CoopPreset = { Luck = 8, DieId = "Iron", UpgradeLevels = { Luck = 4, Money = 4, RollSpeed = 2, Storage = 3, StartingCoins = 4 } },
	},
	{
		Id = "Snow", Name = "Snow", Order = 3, Enabled = false,
		Difficulty = "Medium",
		Palette = {
			Ground = Color3.fromRGB(235, 245, 255),
			Path   = Color3.fromRGB(164, 171, 178),
			Accent = Color3.fromRGB(243, 249, 255),
			Sky    = Color3.fromRGB(247, 251, 255),
		},
		Mechanic = "Blizzards build Frost on players outside: slows, then damages; fortress rooms thaw.",
		Mechanics = {
			Blizzard = { MinGap = 80, MaxGap = 140, Duration = 30, FogEnd = 100 },
			Frost = { BuildPerSecond = 0.08, BuildPerSecondCalm = 0.015, ThawPerSecond = 0.3, SlowAt = 0.4, SlowMult = 0.6, DamageAt = 0.8, DamagePerSecond = 0.03 },
		},
		Waves = {
			BaseEnemyCount = 7, CountPerWave = 1.05, MaxEnemyCount = 100,
			HealthGrowthPerWave = 1.116,
			SpawnInterval = 1.1, BreakSeconds = 20,
			EnemySpeedMult = 1.64,
			BossEvery = 10, BossHealthMult = 10,
			DamageGrowthPerWave = 1.026,
			MaxWaveSeconds = 150,
		},
		Roster = {
			{ EnemyId = "FrostCrawler", FirstWave = 1, Weight = 10 },
			{ EnemyId = "IcicleDasher", FirstWave = 5, Weight = 6 },
			{ EnemyId = "FlurrySprites", FirstWave = 8, Weight = 5 },
			{ EnemyId = "SleetSlinger", FirstWave = 12, Weight = 4 },
			{ EnemyId = "GlacierShell", FirstWave = 18, Weight = 3 },
			{ EnemyId = "RimeOgre", FirstWave = 25, Weight = 3 },
		},
		Bosses = {
			{ EnemyId = "FrostmawAlpha", Waves = { 10, 20, 30, 40, 50 } },
			{ EnemyId = "BlizzardWarden", Waves = { 60, 70, 80, 90 } },
			{ EnemyId = "GlacialLeviathan", Waves = { 100 } },
		},
		CoreHealth = 2200,
		Map = {
			Width = 1200, Length = 1200,
			Seed = 23,
			CoreFlatRadius = 110,
			CoreBlendRadius = 190,
			SpawnDistance = 480,
			SpawnAngles = { 20, 110, 200, 290 },
			SpawnPadRadius = 30,
			Hills = { { Wavelength = 240, Amplitude = 26 }, { Wavelength = 100, Amplitude = 12 }, { Wavelength = 40, Amplitude = 3 } },
			Valleys = { Wavelength = 200, Threshold = -0.2, Depth = 50 },
			Peaks = { Wavelength = 130, Threshold = 0.15, Height = 340 },
			EdgeMountains = { Start = 520, Full = 590, Height = 130, Variation = 60 },
			Materials = { Main = "Snow", Alt = "Glacier", Steep = "Rock", High = "Ice", Low = "Glacier", Path = "Slate" },
			CoopShopStyle = "Snow",
		},
		CashMultiplier = 1.4,
		CoopPreset = { Luck = 15, DieId = "Gold", UpgradeLevels = { Luck = 6, Money = 6, RollSpeed = 3, Storage = 4, StartingCoins = 6 } },
	},
	{
		Id = "Swamp", Name = "Swamp", Order = 4, Enabled = false,
		Difficulty = "Hard",
		Palette = {
			Ground = Color3.fromRGB(90, 120, 70),
			Path   = Color3.fromRGB(63, 84, 49),
			Accent = Color3.fromRGB(156, 174, 144),
			Sky    = Color3.fromRGB(189, 201, 181),
		},
		Mechanic = "Poison fog; structures slowly sink and lose health unless on raised platforms.",
		Mechanics = {
			PoisonFog = { MinGap = 60, MaxGap = 110, Duration = 30, DamagePerSecond = 0.02, FogEnd = 90 },
			Sinking = { HealthLossPerSecond = 0.004, SinkPerSecond = 0.02, MaxSink = 2.5 },
		},
		Waves = {
			BaseEnemyCount = 8, CountPerWave = 1.1, MaxEnemyCount = 105,
			HealthGrowthPerWave = 1.12,
			SpawnInterval = 1.05, BreakSeconds = 20,
			EnemySpeedMult = 1.66,
			BossEvery = 10, BossHealthMult = 10,
			DamageGrowthPerWave = 1.027,
			MaxWaveSeconds = 150,
		},
		Roster = {
			{ EnemyId = "BogLurker", FirstWave = 1, Weight = 10 },
			{ EnemyId = "MireLeech", FirstWave = 5, Weight = 6 },
			{ EnemyId = "MarshMidges", FirstWave = 8, Weight = 5 },
			{ EnemyId = "SporeSprayer", FirstWave = 12, Weight = 4 },
			{ EnemyId = "PeatTurtle", FirstWave = 18, Weight = 3 },
			{ EnemyId = "MudHulk", FirstWave = 25, Weight = 3 },
		},
		Bosses = {
			{ EnemyId = "RottingWillow", Waves = { 10, 20, 30, 40, 50 } },
			{ EnemyId = "FenHydra", Waves = { 60, 70, 80, 90 } },
			{ EnemyId = "HeartOfTheBog", Waves = { 100 } },
		},
		CoreHealth = 3200,
		Map = {
			Width = 1200, Length = 1200,
			Seed = 37,
			CoreFlatRadius = 110,
			CoreBlendRadius = 190,
			SpawnDistance = 480,
			SpawnAngles = { 30, 120, 210, 300 },
			SpawnPadRadius = 30,
			Hills = { { Wavelength = 300, Amplitude = 6 }, { Wavelength = 120, Amplitude = 3 }, { Wavelength = 40, Amplitude = 1 } },
			Valleys = { Wavelength = 110, Threshold = 0, Depth = 12 },
			Peaks = { Wavelength = 200, Threshold = 0.6, Height = 60 },
			EdgeMountains = { Start = 520, Full = 590, Height = 60, Variation = 20 },
			Materials = { Main = "Mud", Alt = "LeafyGrass", Steep = "Rock", High = "Ground", Low = "Mud", Path = "Ground" },
			CoopShopStyle = "Swamp",
		},
		CashMultiplier = 1.6,
		CoopPreset = { Luck = 40, DieId = "Emerald", UpgradeLevels = { Luck = 8, Money = 8, RollSpeed = 3, Storage = 6, StartingCoins = 8 } },
	},
	{
		Id = "Volcano", Name = "Volcano", Order = 5, Enabled = false,
		Difficulty = "Hard",
		Palette = {
			Ground = Color3.fromRGB(80, 40, 35),
			Path   = Color3.fromRGB(56, 28, 25),
			Accent = Color3.fromRGB(150, 126, 123),
			Sky    = Color3.fromRGB(185, 169, 167),
		},
		Mechanic = "Eruptions launch lava rocks that damage structures; lava rivers shift between waves.",
		Mechanics = {
			Eruption = { MinGap = 35, MaxGap = 70, Rocks = 6, Radius = 10, StructureDamage = 0.25, PlayerDamage = 0.3 },
			LavaRivers = { Count = 3, Width = 14, PlayerDamagePerSecond = 0.15, StructureDamagePerSecond = 0.05 },
		},
		Waves = {
			BaseEnemyCount = 9, CountPerWave = 1.15, MaxEnemyCount = 110,
			HealthGrowthPerWave = 1.124,
			SpawnInterval = 1, BreakSeconds = 20,
			EnemySpeedMult = 1.68,
			BossEvery = 10, BossHealthMult = 10,
			DamageGrowthPerWave = 1.027,
			MaxWaveSeconds = 150,
		},
		Roster = {
			{ EnemyId = "CinderImp", FirstWave = 1, Weight = 10 },
			{ EnemyId = "MagmaHound", FirstWave = 5, Weight = 6 },
			{ EnemyId = "AshWisps", FirstWave = 8, Weight = 5 },
			{ EnemyId = "EmberHurler", FirstWave = 12, Weight = 4 },
			{ EnemyId = "ObsidianPlate", FirstWave = 18, Weight = 3 },
			{ EnemyId = "BasaltJuggernaut", FirstWave = 25, Weight = 3 },
		},
		Bosses = {
			{ EnemyId = "MagmaSerpent", Waves = { 10, 20, 30, 40, 50 } },
			{ EnemyId = "CalderaTyrant", Waves = { 60, 70, 80, 90 } },
			{ EnemyId = "InfernoTitan", Waves = { 100 } },
		},
		CoreHealth = 4500,
		Map = {
			Width = 1200, Length = 1200,
			Seed = 41,
			CoreFlatRadius = 110,
			CoreBlendRadius = 190,
			SpawnDistance = 480,
			SpawnAngles = { 60, 150, 240, 330 },
			SpawnPadRadius = 30,
			Hills = { { Wavelength = 200, Amplitude = 30 }, { Wavelength = 85, Amplitude = 14 }, { Wavelength = 35, Amplitude = 4 } },
			Valleys = { Wavelength = 150, Threshold = -0.1, Depth = 70 },
			Peaks = { Wavelength = 120, Threshold = 0.1, Height = 400 },
			EdgeMountains = { Start = 520, Full = 590, Height = 140, Variation = 70 },
			Materials = { Main = "Basalt", Alt = "Slate", Steep = "Rock", High = "Basalt", Low = "CrackedLava", Path = "Asphalt" },
			CoopShopStyle = "Volcano",
		},
		CashMultiplier = 1.8,
		CoopPreset = { Luck = 100, DieId = "Sapphire", UpgradeLevels = { Luck = 10, Money = 10, RollSpeed = 4, Storage = 8, StartingCoins = 10 } },
	},
	{
		Id = "OceanIslands", Name = "Ocean Islands", Order = 6, Enabled = false,
		Difficulty = "Very Hard",
		Palette = {
			Ground = Color3.fromRGB(60, 160, 200),
			Path   = Color3.fromRGB(42, 112, 140),
			Accent = Color3.fromRGB(138, 198, 222),
			Sky    = Color3.fromRGB(177, 217, 233),
		},
		Mechanic = "Tides rise and flood low ground, destroying low structures.",
		Mechanics = {
			Tides = { LowY = -12, HighY = -1, RiseEveryWaves = 5, HighSeconds = 40, WarnSeconds = 10 },
		},
		Waves = {
			BaseEnemyCount = 10, CountPerWave = 1.2, MaxEnemyCount = 115,
			HealthGrowthPerWave = 1.128,
			SpawnInterval = 0.95, BreakSeconds = 20,
			EnemySpeedMult = 1.7,
			BossEvery = 10, BossHealthMult = 10,
			DamageGrowthPerWave = 1.028,
			MaxWaveSeconds = 150,
		},
		Roster = {
			{ EnemyId = "TideCrab", FirstWave = 1, Weight = 10 },
			{ EnemyId = "ReefDarter", FirstWave = 5, Weight = 6 },
			{ EnemyId = "StormPetrels", FirstWave = 8, Weight = 5 },
			{ EnemyId = "InkSpitter", FirstWave = 12, Weight = 4 },
			{ EnemyId = "BarnacleBulwark", FirstWave = 18, Weight = 3 },
			{ EnemyId = "SeaBrute", FirstWave = 25, Weight = 3 },
		},
		Bosses = {
			{ EnemyId = "DeepwaterMaw", Waves = { 10, 20, 30, 40, 50 } },
			{ EnemyId = "CoralColossus", Waves = { 60, 70, 80, 90 } },
			{ EnemyId = "TideLeviathan", Waves = { 100 } },
		},
		CoreHealth = 6500,
		Map = {
			Width = 1200, Length = 1200,
			Seed = 53,
			CoreFlatRadius = 110,
			CoreBlendRadius = 190,
			SpawnDistance = 480,
			SpawnAngles = { 15, 105, 195, 285 },
			SpawnPadRadius = 30,
			Hills = { { Wavelength = 320, Amplitude = 10 }, { Wavelength = 120, Amplitude = 4 }, { Wavelength = 50, Amplitude = 1.2 } },
			Valleys = { Wavelength = 160, Threshold = -0.1, Depth = 22 },
			Peaks = { Wavelength = 220, Threshold = 0.5, Height = 70 },
			EdgeMountains = { Start = 520, Full = 590, Height = 50, Variation = 20 },
			Materials = { Main = "Sand", Alt = "Grass", Steep = "Rock", High = "Limestone", Low = "Sand", Path = "Ground" },
			CoopShopStyle = "OceanIslands",
		},
		CashMultiplier = 2,
		CoopPreset = { Luck = 300, DieId = "Ruby", UpgradeLevels = { Luck = 12, Money = 12, RollSpeed = 4, Storage = 10, StartingCoins = 12 } },
	},
	{
		Id = "HauntedForest", Name = "Haunted Forest", Order = 7, Enabled = false,
		Difficulty = "Very Hard",
		Palette = {
			Ground = Color3.fromRGB(60, 50, 90),
			Path   = Color3.fromRGB(42, 35, 63),
			Accent = Color3.fromRGB(138, 132, 156),
			Sky    = Color3.fromRGB(177, 173, 189),
		},
		Mechanic = "Darkness limits turret vision unless lanterns are nearby; ghosts pass through walls.",
		Mechanics = {
			Darkness = { TurretRangeMult = 0.5, LanternRadius = 35 },
			ClockTime = 0,
		},
		Waves = {
			BaseEnemyCount = 11, CountPerWave = 1.25, MaxEnemyCount = 120,
			HealthGrowthPerWave = 1.132,
			SpawnInterval = 0.9, BreakSeconds = 20,
			EnemySpeedMult = 1.72,
			BossEvery = 10, BossHealthMult = 10,
			DamageGrowthPerWave = 1.028,
			MaxWaveSeconds = 150,
		},
		Roster = {
			{ EnemyId = "WispWanderer", FirstWave = 1, Weight = 10 },
			{ EnemyId = "HollowHound", FirstWave = 5, Weight = 6 },
			{ EnemyId = "GloomBats", FirstWave = 8, Weight = 5 },
			{ EnemyId = "BansheeCaller", FirstWave = 12, Weight = 4 },
			{ EnemyId = "CursedArmor", FirstWave = 18, Weight = 3 },
			{ EnemyId = "GraveHulk", FirstWave = 25, Weight = 3 },
		},
		Bosses = {
			{ EnemyId = "HollowHorseman", Waves = { 10, 20, 30, 40, 50 } },
			{ EnemyId = "BlackwoodWitch", Waves = { 60, 70, 80, 90 } },
			{ EnemyId = "CryptSovereign", Waves = { 100 } },
		},
		CoreHealth = 9000,
		Map = {
			Width = 1200, Length = 1200,
			Seed = 67,
			CoreFlatRadius = 110,
			CoreBlendRadius = 190,
			SpawnDistance = 480,
			SpawnAngles = { 40, 130, 220, 310 },
			SpawnPadRadius = 30,
			Hills = { { Wavelength = 220, Amplitude = 24 }, { Wavelength = 90, Amplitude = 10 }, { Wavelength = 38, Amplitude = 3 } },
			Valleys = { Wavelength = 170, Threshold = -0.2, Depth = 45 },
			Peaks = { Wavelength = 140, Threshold = 0.3, Height = 220 },
			EdgeMountains = { Start = 520, Full = 590, Height = 100, Variation = 45 },
			Materials = { Main = "Ground", Alt = "Slate", Steep = "Rock", High = "Basalt", Low = "Mud", Path = "Mud" },
			CoopShopStyle = "HauntedForest",
		},
		CashMultiplier = 2.3,
		CoopPreset = { Luck = 800, DieId = "Amethyst", UpgradeLevels = { Luck = 15, Money = 15, RollSpeed = 5, Storage = 12, StartingCoins = 15 } },
	},
	{
		Id = "SkyRealm", Name = "Sky Realm", Order = 8, Enabled = false,
		Difficulty = "Extreme",
		Palette = {
			Ground = Color3.fromRGB(150, 190, 255),
			Path   = Color3.fromRGB(105, 133, 178),
			Accent = Color3.fromRGB(192, 216, 255),
			Sky    = Color3.fromRGB(213, 229, 255),
		},
		Mechanic = "Low gravity, wind gusts push players, meteors strike random spots.",
		Mechanics = {
			LowGravity = { Gravity = 80 },
			WindGusts = { MinGap = 40, MaxGap = 80, Force = 60, Duration = 3 },
			Meteors = { MinGap = 25, MaxGap = 55, Radius = 12, StructureDamage = 0.3, PlayerDamage = 0.35 },
		},
		Waves = {
			BaseEnemyCount = 12, CountPerWave = 1.3, MaxEnemyCount = 125,
			HealthGrowthPerWave = 1.136,
			SpawnInterval = 0.85, BreakSeconds = 20,
			EnemySpeedMult = 1.75,
			BossEvery = 10, BossHealthMult = 10,
			DamageGrowthPerWave = 1.029,
			MaxWaveSeconds = 150,
		},
		Roster = {
			{ EnemyId = "CloudstepRunner", FirstWave = 1, Weight = 10 },
			{ EnemyId = "GaleHawk", FirstWave = 5, Weight = 6 },
			{ EnemyId = "WispSwarm", FirstWave = 8, Weight = 5 },
			{ EnemyId = "LightningCaster", FirstWave = 12, Weight = 4 },
			{ EnemyId = "AegisDrone", FirstWave = 18, Weight = 3 },
			{ EnemyId = "StoneGargoyle", FirstWave = 25, Weight = 3 },
		},
		Bosses = {
			{ EnemyId = "StormcallerRoc", Waves = { 10, 20, 30, 40, 50 } },
			{ EnemyId = "ThunderTitan", Waves = { 60, 70, 80, 90 } },
			{ EnemyId = "CelestialWarden", Waves = { 100 } },
		},
		CoreHealth = 12500,
		Map = {
			Width = 1200, Length = 1200,
			Seed = 79,
			CoreFlatRadius = 110,
			CoreBlendRadius = 190,
			SpawnDistance = 480,
			SpawnAngles = { 25, 115, 205, 295 },
			SpawnPadRadius = 30,
			Hills = { { Wavelength = 350, Amplitude = 14 }, { Wavelength = 140, Amplitude = 6 }, { Wavelength = 60, Amplitude = 1.5 } },
			Valleys = { Wavelength = 260, Threshold = -0.25, Depth = 35 },
			Peaks = { Wavelength = 220, Threshold = 0.4, Height = 150 },
			EdgeMountains = { Start = 520, Full = 590, Height = 70, Variation = 30 },
			Materials = { Main = "Limestone", Alt = "Salt", Steep = "Slate", High = "Salt", Low = "Limestone", Path = "Pavement" },
			CoopShopStyle = "SkyRealm",
		},
		CashMultiplier = 2.6,
		CoopPreset = { Luck = 2500, DieId = "Obsidian", UpgradeLevels = { Luck = 20, Money = 20, RollSpeed = 6, Storage = 15, StartingCoins = 20 } },
	},
}

-- Map rules for every world (see CLAUDE.md "Map rules"): 3x the Phase 2 map in width and length.
Worlds.MapRules = { BaseWidth = 400, BaseLength = 400, SizeScale = 3, Width = 1200, Length = 1200 }
for _, w in ipairs(Worlds.List) do
	w.Map = w.Map or {}
	w.Map.Width = w.Map.Width or Worlds.MapRules.Width
	w.Map.Length = w.Map.Length or Worlds.MapRules.Length
end

Worlds.ById = {}
for _, w in ipairs(Worlds.List) do Worlds.ById[w.Id] = w end

return Worlds
