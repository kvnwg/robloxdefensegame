-- Worlds: 8 worlds in unlock order. All 8 are fully detailed; worlds 2-8 stay Enabled = false until their phase is finished.
-- Common: Id, Name, Order, Enabled, Palette { Ground, Path, Accent, Sky }, Mechanic/Mechanics.
-- Waves: BaseEnemyCount + CountPerWave*(wave-1), capped at MaxEnemyCount; enemy Health =
--   Enemies.Health * HealthMult * HealthGrowthPerWave^(wave-1); bosses also x BossHealthMult, the last boss
--   (wave WavesToClear) x FinalBossMult too (WaveMath.Health; numbers from tools/balance/apply.py). Optional
--   LateGrowthFrom/LateGrowthPerWave: after wave LateGrowthFrom the growth a wave is LateGrowthPerWave instead.
--   SpawnInterval/BreakSeconds in seconds. MixFrom (optional): from the wave after it, regular monsters' health is
--   x WaveMath.MixScale, so a wave brings the health of wave MixFrom's cast whatever monsters make it up (acts
--   joining and leaving, Swarm packs, splitters and elites don't make difficulty jump; the world's curve does it).
-- Roster: { EnemyId, FirstWave, LastWave (optional), Weight }: a monster comes from FirstWave to LastWave.
-- Bosses: { EnemyId, Waves = {...} }, or a pair on one wave: { EnemyIds = { a, b }, Waves = {...}, HealthMult }.
-- Twists (optional): the order of wave twists (Data.WaveTwists; default WaveTwists.Order).
-- CoopPreset: fixed start for co-op (Luck multiplier, DieId, UpgradeLevels).
-- Coins grow with the world by GameConfig.Coins.WorldMultiplier^(world-1) (kills, wave clears).
-- Lighting (optional): look applied by Services.LightingService at run start (and the lobby uses Grasslands).
--   Lighting props + Atmosphere/Sky/Bloom/ColorCorrection/SunRays/DepthOfField tables (property = value).
--   Night = overrides that DayNightService tweens to at night (same shape). DayClock = ClockTime range of the day.
--   Lighting = nil -> MapService falls back to ServerStorage.WorldMaps.<Id>.Lighting and resets the post effects.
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
			HealthGrowthPerWave = 1.1311,
			HealthMult = 0.584, FinalBossMult = 0.679, -- monster strength (balance model, tools/balance)
			LateGrowthFrom = 25, LateGrowthPerWave = 1.1024, -- from wave 26 monsters grow this much a wave instead (balance model)
			SpawnInterval = 1.2, BreakSeconds = 5,
			MixFrom = 25, -- monster variety: casts change after this wave, health doesn't (WaveMath.MixScale)
			EnemySpeedMult = 1.6,       -- all enemy speeds x this (big map pacing)
			BossEvery = 10, BossHealthMult = 1.4,
			DamageGrowthPerWave = 1.025, -- enemy damage to Core/structures x1.025 per wave (~11x by wave 100)
			MaxWaveSeconds = 60,        -- spawning stops after this long (the wave still ends only when every enemy is dead) (was 90; shorter downtime, user request 2026-12-14)
		},
		Roster = { -- monster variety acts: each monster comes from FirstWave to LastWave (PLAN.md)
			{ EnemyId = "ThistleWalker", FirstWave = 1,  LastWave = 55,  Weight = 10 },
			{ EnemyId = "DashHare",      FirstWave = 5,  LastWave = 60,  Weight = 6 },
			{ EnemyId = "GnatSwarm",     FirstWave = 8,  LastWave = 50,  Weight = 5 },
			{ EnemyId = "SpitterToad",   FirstWave = 12, LastWave = 50,  Weight = 4 },
			{ EnemyId = "ShieldBeetle",  FirstWave = 18, LastWave = 75,  Weight = 3 },
			{ EnemyId = "BoulderBrute",  FirstWave = 25, LastWave = 80,  Weight = 3 },
			{ EnemyId = "GoblinShaman",  FirstWave = 26, LastWave = 70,  Weight = 2 },
			{ EnemyId = "GoblinSapper",  FirstWave = 30, LastWave = 75,  Weight = 3 },
			{ EnemyId = "GiantRat",      FirstWave = 34, LastWave = 80,  Weight = 6 },
			{ EnemyId = "TimberWolf",    FirstWave = 51, LastWave = 100, Weight = 6 },
			{ EnemyId = "HornetSwarm",   FirstWave = 51, LastWave = 100, Weight = 5 },
			{ EnemyId = "Puffcap",       FirstWave = 56, LastWave = 100, Weight = 5 },
			{ EnemyId = "RustedKnight",  FirstWave = 76, LastWave = 100, Weight = 3 },
			{ EnemyId = "BarrowArcher",  FirstWave = 76, LastWave = 100, Weight = 4 },
			{ EnemyId = "RuinGargoyle",  FirstWave = 81, LastWave = 100, Weight = 3 },
		},
		Bosses = { -- a boss each boss wave; a pair shares a wave at HealthMult each
			{ EnemyId = "TuskMatriarch", Waves = { 10 } },
			{ EnemyId = "HollowStump", Waves = { 20 } },
			{ EnemyId = "GoblinChief", Waves = { 30 } },
			{ EnemyId = "BroodMother", Waves = { 40 } },
			{ EnemyId = "GrizzlyAlpha", Waves = { 50 } },
			{ EnemyId = "ThornbackTitan", Waves = { 60 } },
			{ EnemyId = "SlimeMonarch", Waves = { 70 } },
			{ EnemyId = "ScarecrowKing", Waves = { 80 } },
			{ EnemyIds = { "ThornbackTitan", "GoblinChief" }, Waves = { 90 }, HealthMult = 0.6 },
			{ EnemyId = "VerdantColossus", Waves = { 100 } },
		},
		PlayerHealthMult = 1, -- player max health x this in this world (D7)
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
		CoopPreset = { Luck = 250000, DieId = "Stone", UpgradeLevels = { Luck = 2, Money = 2, RollSpeed = 1, Storage = 2, StartingCoins = 2 } },
		-- Art direction: Grasslands (docs/art-direction.md). Day: bright storybook meadow, warm sun, soft blue haze.
		-- Night: blue moonlight, warm lantern pools carry the scene. Needs Lighting.Technology = Future (set by hand).
		Lighting = {
			ClockTime = 14.5,                     -- used when the day/night cycle isn't running (lobby, Edit)
			DayClock = { 7.2, 17.4 },             -- ClockTime from morning to dusk during the run's day
			GeographicLatitude = 32,
			Brightness = 2.3,
			ExposureCompensation = -0.05,
			Ambient = Color3.fromRGB(104, 100, 116),
			OutdoorAmbient = Color3.fromRGB(132, 126, 120),
			ColorShift_Top = Color3.fromRGB(255, 230, 186),   -- warm golden sunlight
			ColorShift_Bottom = Color3.fromRGB(40, 48, 70),
			EnvironmentDiffuseScale = 0.45,
			EnvironmentSpecularScale = 0.3,
			GlobalShadows = true,
			ShadowSoftness = 0.25,
			FogEnd = 100000,
			FogColor = Color3.fromRGB(205, 228, 255),
			Atmosphere = {
				Density = 0.32, Offset = 0.1, Haze = 0.9, Glare = 0.15,
				Color = Color3.fromRGB(205, 228, 255), Decay = Color3.fromRGB(150, 186, 230),
			},
			Sky = {
				-- "Cartoon Skybox" by Ribbedshark, Creator Store model 9352074733 (puffy cartoon clouds)
				SkyboxBk = "rbxassetid://5333954202", SkyboxFt = "rbxassetid://5333954202",
				SkyboxLf = "rbxassetid://5333954202", SkyboxRt = "rbxassetid://5333954202",
				SkyboxUp = "rbxassetid://5333943668", SkyboxDn = "rbxassetid://5333944933",
				SunTextureId = "rbxassetid://6196665106", MoonTextureId = "rbxassetid://6444320592",
				SunAngularSize = 16, MoonAngularSize = 14, StarCount = 3000, CelestialBodiesShown = true,
			},
			Bloom = { Enabled = true, Intensity = 0.45, Size = 24, Threshold = 1.9 },
			ColorCorrection = { Enabled = true, Saturation = 0.22, Contrast = 0.14, Brightness = 0, TintColor = Color3.fromRGB(255, 248, 236) },
			SunRays = { Enabled = true, Intensity = 0.04, Spread = 0.5 },
			-- far blur only: everything closer than FocusDistance + InFocusRadius (600 studs) stays sharp
			DepthOfField = { Enabled = true, FarIntensity = 0.15, NearIntensity = 0, FocusDistance = 200, InFocusRadius = 400 },
			-- terrain colours in the Grasslands palette (LightingService resets them for other worlds)
			TerrainColors = {
				Grass = Color3.fromRGB(96, 164, 84), LeafyGrass = Color3.fromRGB(80, 148, 82),
				Ground = Color3.fromRGB(178, 146, 104), Mud = Color3.fromRGB(122, 98, 76),
				Rock = Color3.fromRGB(128, 124, 136), Slate = Color3.fromRGB(116, 112, 124),
			},
			Night = {
				ClockTime = 0,                    -- used when the cycle isn't running
				Brightness = 1.2,
				ExposureCompensation = 0.25,
				Ambient = Color3.fromRGB(60, 74, 130),          -- #3C4A82
				OutdoorAmbient = Color3.fromRGB(86, 102, 164),
				ColorShift_Top = Color3.fromRGB(140, 160, 230),
				ColorShift_Bottom = Color3.fromRGB(20, 24, 50),
				EnvironmentDiffuseScale = 0.3,
				Atmosphere = { Density = 0.36, Haze = 1, Glare = 0, Color = Color3.fromRGB(52, 66, 122), Decay = Color3.fromRGB(30, 36, 76) },
				Bloom = { Intensity = 0.9, Threshold = 1.4, Size = 28 },
				ColorCorrection = { Saturation = 0.1, Contrast = 0.16, Brightness = 0, TintColor = Color3.fromRGB(206, 216, 255) },
				SunRays = { Intensity = 0 },
			},
		},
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
			HealthGrowthPerWave = 1.0500,
			HealthMult = 971, FinalBossMult = 1.19, -- monster strength (balance model, tools/balance)
			SpawnInterval = 1.15, BreakSeconds = 5,
			MixFrom = 25, -- monster variety: casts change after this wave, health doesn't (WaveMath.MixScale)
			EnemySpeedMult = 1.62,
			BossEvery = 10, BossHealthMult = 0.892,
			DamageGrowthPerWave = 1.026,
			MaxWaveSeconds = 60,
		},
		Roster = { -- monster variety acts: each monster comes from FirstWave to LastWave (PLAN.md)
			{ EnemyId = "DuneScuttler",   FirstWave = 1,  LastWave = 55,  Weight = 10 },
			{ EnemyId = "SandJackal",     FirstWave = 5,  LastWave = 60,  Weight = 6 },
			{ EnemyId = "ScarabCloud",    FirstWave = 8,  LastWave = 60,  Weight = 5 },
			{ EnemyId = "CactusSpitter",  FirstWave = 12, LastWave = 80,  Weight = 4 },
			{ EnemyId = "SandstoneGuard", FirstWave = 18, LastWave = 75,  Weight = 3 },
			{ EnemyId = "TombBehemoth",   FirstWave = 25, LastWave = 100, Weight = 3 },
			{ EnemyId = "SandWyrm",       FirstWave = 26, LastWave = 90,  Weight = 4 },
			{ EnemyId = "SunPriest",      FirstWave = 31, LastWave = 85,  Weight = 2 },
			{ EnemyId = "BoneJackal",     FirstWave = 46, LastWave = 100, Weight = 5 },
			{ EnemyId = "TombMimic",      FirstWave = 51, LastWave = 100, Weight = 4 },
			{ EnemyId = "DustDevil",      FirstWave = 56, LastWave = 100, Weight = 1 },
			{ EnemyId = "QuicksandSlime", FirstWave = 71, LastWave = 100, Weight = 4 },
			{ EnemyId = "JackalSentinel", FirstWave = 76, LastWave = 100, Weight = 3 },
		},
		Bosses = { -- a boss each boss wave; a pair shares a wave at HealthMult each
			{ EnemyId = "BurrowingWyrm", Waves = { 10 } },
			{ EnemyId = "GreatMimic", Waves = { 20 } },
			{ EnemyId = "TombKing", Waves = { 30 } },
			{ EnemyId = "SunDjinn", Waves = { 40 } },
			{ EnemyId = "GreatSandWyrm", Waves = { 50 } },
			{ EnemyId = "PharaohSentinel", Waves = { 60 } },
			{ EnemyId = "PharaohLich", Waves = { 70 } },
			{ EnemyIds = { "BurrowingWyrm", "TombKing" }, Waves = { 80 }, HealthMult = 0.6 },
			{ EnemyId = "MummyLord", Waves = { 90 } },
			{ EnemyId = "SunscorchedSphinx", Waves = { 100 } },
		},
		PlayerHealthMult = 1.7, -- player max health x this in this world (D7)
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
		CoopPreset = { Luck = 6e+08, DieId = "Iron", UpgradeLevels = { Luck = 4, Money = 4, RollSpeed = 2, Storage = 3, StartingCoins = 4 } },
		-- Art direction: Desert (docs/art-direction.md, docs/design-review/desert-arena/). Bleached heat and long
		-- late-afternoon shadows; warm sand haze turns the distance gold; sandstorms go amber (WeatherController).
		-- No day/night cycle here, so ClockTime is fixed. Needs Lighting.Technology = Future (set by hand).
		Lighting = {
			ClockTime = 16.4,
			GeographicLatitude = 24,
			Brightness = 2.7,
			ExposureCompensation = -0.12,
			Ambient = Color3.fromRGB(168, 138, 106),          -- #A88A6A
			OutdoorAmbient = Color3.fromRGB(176, 146, 118),
			ColorShift_Top = Color3.fromRGB(255, 210, 152),   -- low golden sun
			ColorShift_Bottom = Color3.fromRGB(96, 70, 52),
			EnvironmentDiffuseScale = 0.4,
			EnvironmentSpecularScale = 0.25,
			GlobalShadows = true,
			ShadowSoftness = 0.18,
			FogEnd = 100000,
			FogColor = Color3.fromRGB(232, 200, 154),
			Atmosphere = {
				Density = 0.34, Offset = 0.12, Haze = 1.7, Glare = 0.35,
				Color = Color3.fromRGB(232, 200, 154), Decay = Color3.fromRGB(214, 156, 104),   -- #E8C89A
			},
			Sky = {
				-- same "Cartoon Skybox" family as the Grasslands (Creator Store model 9352074733), tinted by the haze
				SkyboxBk = "rbxassetid://5333954202", SkyboxFt = "rbxassetid://5333954202",
				SkyboxLf = "rbxassetid://5333954202", SkyboxRt = "rbxassetid://5333954202",
				SkyboxUp = "rbxassetid://5333943668", SkyboxDn = "rbxassetid://5333944933",
				SunTextureId = "rbxassetid://6196665106", MoonTextureId = "rbxassetid://6444320592",
				SunAngularSize = 20, MoonAngularSize = 14, StarCount = 3000, CelestialBodiesShown = true,
			},
			Bloom = { Enabled = true, Intensity = 0.4, Size = 24, Threshold = 1.9 },
			ColorCorrection = { Enabled = true, Saturation = 0.12, Contrast = 0.13, Brightness = 0.01, TintColor = Color3.fromRGB(255, 240, 220) },
			SunRays = { Enabled = true, Intensity = 0.06, Spread = 0.6 },
			DepthOfField = { Enabled = true, FarIntensity = 0.15, NearIntensity = 0, FocusDistance = 200, InFocusRadius = 400 },
			-- terrain in the Desert palette: warm sand, banded sandstone, clay-red rock, no white tops
			TerrainColors = {
				Sand = Color3.fromRGB(230, 194, 136), Sandstone = Color3.fromRGB(220, 176, 120),
				Rock = Color3.fromRGB(178, 110, 72), Limestone = Color3.fromRGB(214, 160, 108),
				Salt = Color3.fromRGB(236, 214, 172), Ground = Color3.fromRGB(206, 160, 108),
				Mud = Color3.fromRGB(150, 108, 74), Slate = Color3.fromRGB(150, 96, 66),
				Grass = Color3.fromRGB(196, 170, 104),
			},
		},
	},
	{
		Id = "Snow", Name = "Snow", Order = 3, Enabled = true,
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
			HealthGrowthPerWave = 1.0500,
			HealthMult = 20600, FinalBossMult = 2.4, -- monster strength (balance model, tools/balance)
			SpawnInterval = 1.1, BreakSeconds = 5,
			MixFrom = 25, -- monster variety: casts change after this wave, health doesn't (WaveMath.MixScale)
			EnemySpeedMult = 1.64,
			BossEvery = 10, BossHealthMult = 0.542,
			DamageGrowthPerWave = 1.026,
			MaxWaveSeconds = 60,
		},
		Roster = { -- monster variety acts: each monster comes from FirstWave to LastWave (PLAN.md)
			{ EnemyId = "FrostCrawler",  FirstWave = 1,  LastWave = 55,  Weight = 10 },
			{ EnemyId = "IcicleDasher",  FirstWave = 5,  LastWave = 60,  Weight = 6 },
			{ EnemyId = "FlurrySprites", FirstWave = 8,  LastWave = 75,  Weight = 5 },
			{ EnemyId = "SleetSlinger",  FirstWave = 12, LastWave = 60,  Weight = 4 },
			{ EnemyId = "GlacierShell",  FirstWave = 18, LastWave = 70,  Weight = 3 },
			{ EnemyId = "RimeOgre",      FirstWave = 25, LastWave = 85,  Weight = 3 },
			{ EnemyId = "IceSlime",      FirstWave = 26, LastWave = 80,  Weight = 5 },
			{ EnemyId = "SnowYeti",      FirstWave = 31, LastWave = 90,  Weight = 3 },
			{ EnemyId = "FrostImp",      FirstWave = 41, LastWave = 95,  Weight = 3 },
			{ EnemyId = "RimeWraith",    FirstWave = 51, LastWave = 100, Weight = 1 },
			{ EnemyId = "FrostEye",      FirstWave = 56, LastWave = 100, Weight = 3 },
			{ EnemyId = "FrozenDraugr",  FirstWave = 71, LastWave = 100, Weight = 3 },
			{ EnemyId = "SnowSpirit",    FirstWave = 76, LastWave = 100, Weight = 2 },
		},
		Bosses = { -- a boss each boss wave; a pair shares a wave at HealthMult each
			{ EnemyId = "FrostmawAlpha", Waves = { 10 } },
			{ EnemyId = "YetiKing", Waves = { 20 } },
			{ EnemyId = "IceSlimeKing", Waves = { 30 } },
			{ EnemyId = "FrostWyrm", Waves = { 40 } },
			{ EnemyId = "DraugrLord", Waves = { 50 } },
			{ EnemyId = "BlizzardWarden", Waves = { 60 } },
			{ EnemyId = "FrostWatcher", Waves = { 70 } },
			{ EnemyIds = { "FrostmawAlpha", "YetiKing" }, Waves = { 80 }, HealthMult = 0.6 },
			{ EnemyId = "RimeWarlord", Waves = { 90 } },
			{ EnemyId = "GlacialLeviathan", Waves = { 100 } },
		},
		PlayerHealthMult = 2.8, -- player max health x this in this world (D7)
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
		CoopPreset = { Luck = 1e+12, DieId = "Gold", UpgradeLevels = { Luck = 6, Money = 6, RollSpeed = 3, Storage = 4, StartingCoins = 6 } },
		-- Art direction: Snow (docs/art-direction.md, docs/design-review/snow-arena/). Cold blue vs ember glow: a
		-- low warm winter sun over blue shadows, a pale blue haze, warm braziers, lanterns and cabin windows.
		-- No day/night cycle here, so ClockTime is fixed. Needs Lighting.Technology = Future (set by hand).
		Lighting = {
			ClockTime = 15.9,
			GeographicLatitude = 48,
			Brightness = 2.2,
			ExposureCompensation = -0.35,                     -- snow is near white: keep its shading readable
			Ambient = Color3.fromRGB(116, 132, 158),          -- #6A78A8 family, turned toward cyan: no lavender snow
			OutdoorAmbient = Color3.fromRGB(126, 146, 170),
			ColorShift_Top = Color3.fromRGB(255, 238, 220),   -- warm low sun, kept light so lit snow stays white
			ColorShift_Bottom = Color3.fromRGB(88, 100, 136),
			EnvironmentDiffuseScale = 0.45,
			EnvironmentSpecularScale = 0.3,
			GlobalShadows = true,
			ShadowSoftness = 0.2,
			FogEnd = 100000,
			FogColor = Color3.fromRGB(184, 200, 238),
			Atmosphere = {
				Density = 0.33, Offset = 0.1, Haze = 1.6, Glare = 0.3,
				Color = Color3.fromRGB(196, 212, 244), Decay = Color3.fromRGB(150, 170, 224),   -- #B8C8EE family
			},
			Sky = {
				-- same "Cartoon Skybox" family as the Grasslands (Creator Store model 9352074733)
				SkyboxBk = "rbxassetid://5333954202", SkyboxFt = "rbxassetid://5333954202",
				SkyboxLf = "rbxassetid://5333954202", SkyboxRt = "rbxassetid://5333954202",
				SkyboxUp = "rbxassetid://5333943668", SkyboxDn = "rbxassetid://5333944933",
				SunTextureId = "rbxassetid://6196665106", MoonTextureId = "rbxassetid://6444320592",
				SunAngularSize = 18, MoonAngularSize = 14, StarCount = 3000, CelestialBodiesShown = true,
			},
			Bloom = { Enabled = true, Intensity = 0.35, Size = 24, Threshold = 2.2 },   -- lights bloom, the snow doesn't
			ColorCorrection = { Enabled = true, Saturation = 0, Contrast = 0.12, Brightness = 0, TintColor = Color3.fromRGB(236, 242, 255) },
			SunRays = { Enabled = true, Intensity = 0.05, Spread = 0.5 },
			DepthOfField = { Enabled = true, FarIntensity = 0.15, NearIntensity = 0, FocusDistance = 200, InFocusRadius = 400 },
			-- terrain in the Snow palette: blue-white snow, pale cyan ice, blue slate rock, trampled-snow roads
			TerrainColors = {
				Snow = Color3.fromRGB(236, 242, 255), Glacier = Color3.fromRGB(178, 214, 244), Ice = Color3.fromRGB(162, 212, 250),
				Rock = Color3.fromRGB(98, 104, 126), Slate = Color3.fromRGB(176, 186, 210), Salt = Color3.fromRGB(232, 238, 252),
				Ground = Color3.fromRGB(150, 156, 176), Mud = Color3.fromRGB(112, 110, 124),
			},
		},
	},
	{
		Id = "Swamp", Name = "Swamp", Order = 4, Enabled = true,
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
			HealthGrowthPerWave = 1.0500,
			HealthMult = 45300, FinalBossMult = 4.37, -- monster strength (balance model, tools/balance)
			SpawnInterval = 1.05, BreakSeconds = 5,
			MixFrom = 25, -- monster variety: casts change after this wave, health doesn't (WaveMath.MixScale)
			EnemySpeedMult = 1.66,
			BossEvery = 10, BossHealthMult = 0.3,
			DamageGrowthPerWave = 1.027,
			MaxWaveSeconds = 60,
		},
		Roster = { -- monster variety acts: each monster comes from FirstWave to LastWave (PLAN.md)
			{ EnemyId = "BogLurker",    FirstWave = 1,  LastWave = 55,  Weight = 10 },
			{ EnemyId = "MireLeech",    FirstWave = 5,  LastWave = 70,  Weight = 5 },
			{ EnemyId = "MarshMidges",  FirstWave = 8,  LastWave = 75,  Weight = 5 },
			{ EnemyId = "SporeSprayer", FirstWave = 12, LastWave = 60,  Weight = 4 },
			{ EnemyId = "PeatTurtle",   FirstWave = 18, LastWave = 75,  Weight = 3 },
			{ EnemyId = "MudHulk",      FirstWave = 25, LastWave = 95,  Weight = 3 },
			{ EnemyId = "BogRat",       FirstWave = 26, LastWave = 80,  Weight = 6 },
			{ EnemyId = "Bloater",      FirstWave = 31, LastWave = 100, Weight = 3 },
			{ EnemyId = "BogHag",       FirstWave = 36, LastWave = 90,  Weight = 2 },
			{ EnemyId = "FenSpider",    FirstWave = 51, LastWave = 100, Weight = 6 },
			{ EnemyId = "MarshWraith",  FirstWave = 56, LastWave = 100, Weight = 1 },
			{ EnemyId = "ToxicSlime",   FirstWave = 61, LastWave = 100, Weight = 4 },
			{ EnemyId = "MudCrab",      FirstWave = 76, LastWave = 100, Weight = 3 },
			{ EnemyId = "BogFishman",   FirstWave = 76, LastWave = 100, Weight = 4 },
		},
		Bosses = { -- a boss each boss wave; a pair shares a wave at HealthMult each
			{ EnemyId = "RottingWillow", Waves = { 10 } },
			{ EnemyId = "BloatLord", Waves = { 20 } },
			{ EnemyId = "FenQueen", Waves = { 30 } },
			{ EnemyId = "LeechKing", Waves = { 40 } },
			{ EnemyId = "SwampLich", Waves = { 50 } },
			{ EnemyId = "FenHydra", Waves = { 60 } },
			{ EnemyId = "ZombieBrute", Waves = { 70 } },
			{ EnemyIds = { "RottingWillow", "FenHydra" }, Waves = { 80 }, HealthMult = 0.6 },
			{ EnemyId = "RatKing", Waves = { 90 } },
			{ EnemyId = "HeartOfTheBog", Waves = { 100 } },
		},
		PlayerHealthMult = 3.8, -- player max health x this in this world (D7)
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
		CoopPreset = { Luck = 1.5e+13, DieId = "Emerald", UpgradeLevels = { Luck = 8, Money = 8, RollSpeed = 3, Storage = 6, StartingCoins = 8 } },
		-- Art direction: Swamp (docs/art-direction.md, docs/design-review/swamp-arena/). Toxic murk, green haze: a low
		-- warm sun breaking through a green haze over dark mud and murky teal water; lime glows (mushrooms, lanterns,
		-- runes) and amber windows are the light pools. No day/night cycle here, so ClockTime is fixed.
		Lighting = {
			ClockTime = 16.2,
			GeographicLatitude = 30,
			Brightness = 2,
			ExposureCompensation = -0.05,
			Ambient = Color3.fromRGB(70, 80, 60),
			OutdoorAmbient = Color3.fromRGB(122, 134, 100),   -- lifted, so shade under the trees stays readable
			ColorShift_Top = Color3.fromRGB(255, 222, 168),   -- warm low sun
			ColorShift_Bottom = Color3.fromRGB(58, 82, 54),
			EnvironmentDiffuseScale = 0.4,
			EnvironmentSpecularScale = 0.25,
			GlobalShadows = true,
			ShadowSoftness = 0.25,
			FogEnd = 100000,
			FogColor = Color3.fromRGB(120, 128, 92),
			-- olive haze: a green band on the horizon, a warm glow toward the sun; the scenes stay readable
			Atmosphere = {
				Density = 0.38, Offset = 0.12, Haze = 2.1, Glare = 0.7,
				Color = Color3.fromRGB(170, 168, 120), Decay = Color3.fromRGB(112, 110, 76),
			},
			Sky = {
				-- same "Cartoon Skybox" family as the Grasslands (Creator Store model 9352074733)
				SkyboxBk = "rbxassetid://5333954202", SkyboxFt = "rbxassetid://5333954202",
				SkyboxLf = "rbxassetid://5333954202", SkyboxRt = "rbxassetid://5333954202",
				SkyboxUp = "rbxassetid://5333943668", SkyboxDn = "rbxassetid://5333944933",
				SunTextureId = "rbxassetid://6196665106", MoonTextureId = "rbxassetid://6444320592",
				SunAngularSize = 16, MoonAngularSize = 14, StarCount = 3000, CelestialBodiesShown = true,
			},
			Bloom = { Enabled = true, Intensity = 0.55, Size = 26, Threshold = 1.6 },   -- the lime glows bloom
			ColorCorrection = { Enabled = true, Saturation = 0.08, Contrast = 0.1, Brightness = -0.02, TintColor = Color3.fromRGB(250, 248, 236) },
			SunRays = { Enabled = true, Intensity = 0.06, Spread = 0.6 },
			DepthOfField = { Enabled = true, FarIntensity = 0.18, NearIntensity = 0, FocusDistance = 180, InFocusRadius = 380 },
			-- terrain in the Swamp palette: wet peat mud, deep moss, olive sedge (Grass, with blades), firmer mud
			-- tracks, green-grey rock
			TerrainColors = {
				Mud = Color3.fromRGB(98, 86, 62), LeafyGrass = Color3.fromRGB(92, 122, 58), Grass = Color3.fromRGB(126, 128, 64),
				Ground = Color3.fromRGB(110, 98, 72), Rock = Color3.fromRGB(84, 92, 76), Slate = Color3.fromRGB(80, 88, 72),
			},
			-- murky teal water, barely see-through, nearly still
			Water = {
				WaterColor = Color3.fromRGB(47, 90, 72), WaterTransparency = 0.12, WaterWaveSize = 0.05, WaterWaveSpeed = 5, WaterReflectance = 0.6,
			},
		},
	},
	{
		Id = "Volcano", Name = "Volcano", Order = 5, Enabled = true,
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
			LavaRivers = {
				Count = 3, Width = 14, PlayerDamagePerSecond = 0.15, StructureDamagePerSecond = 0.05,
				MinR = 180, MaxR = 380, MinLen = 90, MaxLen = 200, MaxRise = 16, -- MaxRise: lava doesn't run over hills
				-- the map's scenes (forge and lava lake, springs, temple, graveyard): { degrees, distance, radius }
				Avoid = { { 18, 290, 112 }, { 105, 288, 92 }, { 195, 300, 90 }, { 285, 292, 88 } },
			},
		},
		Waves = {
			BaseEnemyCount = 9, CountPerWave = 1.15, MaxEnemyCount = 110,
			HealthGrowthPerWave = 1.0500,
			HealthMult = 147000, FinalBossMult = 2.27, -- monster strength (balance model, tools/balance)
			SpawnInterval = 1, BreakSeconds = 5,
			MixFrom = 25, -- monster variety: casts change after this wave, health doesn't (WaveMath.MixScale)
			EnemySpeedMult = 1.68,
			BossEvery = 10, BossHealthMult = 0.612,
			DamageGrowthPerWave = 1.027,
			MaxWaveSeconds = 60,
		},
		Roster = { -- monster variety acts: each monster comes from FirstWave to LastWave (PLAN.md)
			{ EnemyId = "CinderImp",        FirstWave = 1,  LastWave = 55,  Weight = 10 },
			{ EnemyId = "MagmaHound",       FirstWave = 5,  LastWave = 60,  Weight = 6 },
			{ EnemyId = "AshWisps",         FirstWave = 8,  LastWave = 70,  Weight = 5 },
			{ EnemyId = "EmberHurler",      FirstWave = 12, LastWave = 65,  Weight = 4 },
			{ EnemyId = "ObsidianPlate",    FirstWave = 18, LastWave = 90,  Weight = 3 },
			{ EnemyId = "BasaltJuggernaut", FirstWave = 25, LastWave = 100, Weight = 3 },
			{ EnemyId = "LavaWyrm",         FirstWave = 26, LastWave = 90,  Weight = 4 },
			{ EnemyId = "AshAcolyte",       FirstWave = 31, LastWave = 85,  Weight = 2 },
			{ EnemyId = "CinderBomb",       FirstWave = 36, LastWave = 100, Weight = 3 },
			{ EnemyId = "EmberJelly",       FirstWave = 51, LastWave = 100, Weight = 1 },
			{ EnemyId = "ObsidianGargoyle", FirstWave = 56, LastWave = 100, Weight = 5 },
			{ EnemyId = "AshCloud",         FirstWave = 66, LastWave = 100, Weight = 3 },
			{ EnemyId = "HellfireKnight",   FirstWave = 76, LastWave = 100, Weight = 3 },
		},
		Bosses = { -- a boss each boss wave; a pair shares a wave at HealthMult each
			{ EnemyId = "MagmaSerpent", Waves = { 10 } },
			{ EnemyId = "GreatLavaWyrm", Waves = { 20 } },
			{ EnemyId = "ImpKing", Waves = { 30 } },
			{ EnemyId = "HellhoundAlpha", Waves = { 40 } },
			{ EnemyId = "MagmaCrab", Waves = { 50 } },
			{ EnemyId = "CalderaTyrant", Waves = { 60 } },
			{ EnemyId = "AshMinotaur", Waves = { 70 } },
			{ EnemyIds = { "MagmaSerpent", "HellhoundAlpha" }, Waves = { 80 }, HealthMult = 0.6 },
			{ EnemyId = "FireAntQueen", Waves = { 90 } },
			{ EnemyId = "InfernoTitan", Waves = { 100 } },
		},
		PlayerHealthMult = 4.2, -- player max health x this in this world (D7)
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
		-- dusk under a smoky orange sky: dark violet-grey basalt, cool shadows, lava and fire as the hot accents
		Lighting = {
			ClockTime = 15.2,
			GeographicLatitude = 24,
			Brightness = 2.2,
			ExposureCompensation = 0,
			Ambient = Color3.fromRGB(84, 70, 96),            -- cool violet fill, so shadows don't go orange too
			OutdoorAmbient = Color3.fromRGB(112, 96, 124),
			ColorShift_Top = Color3.fromRGB(255, 214, 178),
			ColorShift_Bottom = Color3.fromRGB(70, 46, 60),
			EnvironmentDiffuseScale = 0.08,                  -- the orange sky would tint every surface
			EnvironmentSpecularScale = 0.2,
			GlobalShadows = true,
			ShadowSoftness = 0.2,
			FogEnd = 100000,
			FogColor = Color3.fromRGB(96, 62, 50),
			Atmosphere = {
				Density = 0.3, Offset = 0.06, Haze = 1.2, Glare = 0.25,
				Color = Color3.fromRGB(210, 116, 88), Decay = Color3.fromRGB(62, 44, 62),
			},
			Sky = {
				-- free Creator Store "Sunset Skybox Orange Yellow Clouds" (model 84076764828389): smoky orange cloud cover
				SkyboxBk = "rbxassetid://541743453", SkyboxFt = "rbxassetid://541743446",
				SkyboxLf = "rbxassetid://541743436", SkyboxRt = "rbxassetid://541743435",
				SkyboxUp = "rbxassetid://541743441", SkyboxDn = "rbxassetid://541743443",
				SunTextureId = "rbxassetid://6196665106", MoonTextureId = "rbxassetid://6444320592",
				SunAngularSize = 14, MoonAngularSize = 11, StarCount = 3000, CelestialBodiesShown = true,
			},
			Bloom = { Enabled = true, Intensity = 0.7, Size = 28, Threshold = 1.4 },
			ColorCorrection = { Enabled = true, Saturation = 0.06, Contrast = 0.2, Brightness = 0, TintColor = Color3.fromRGB(246, 244, 255) },
			SunRays = { Enabled = true, Intensity = 0.08, Spread = 0.5 },
			DepthOfField = { Enabled = false, FarIntensity = 0.1, NearIntensity = 0, FocusDistance = 200, InFocusRadius = 450 },
			-- basalt, ash flats, rust and cooled lava in near-blacks; pale sinter and sulphur only round the springs
			TerrainColors = {
				Basalt = Color3.fromRGB(58, 50, 54), Rock = Color3.fromRGB(72, 62, 64), Slate = Color3.fromRGB(92, 82, 82),
				Ground = Color3.fromRGB(74, 66, 68), Asphalt = Color3.fromRGB(70, 60, 60), CrackedLava = Color3.fromRGB(70, 44, 40),
				Mud = Color3.fromRGB(84, 58, 52), Limestone = Color3.fromRGB(190, 170, 146), Sandstone = Color3.fromRGB(186, 150, 66),
			},
			-- turquoise acid springs
			Water = {
				WaterColor = Color3.fromRGB(48, 196, 184), WaterTransparency = 0.35, WaterWaveSize = 0.08, WaterWaveSpeed = 6, WaterReflectance = 0.5,
			},
		},
		CoopPreset = { Luck = 4e+14, DieId = "Sapphire", UpgradeLevels = { Luck = 10, Money = 10, RollSpeed = 4, Storage = 8, StartingCoins = 10 } },
	},
	{
		Id = "OceanIslands", Name = "Ocean Islands", Order = 6, Enabled = true,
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
			HealthGrowthPerWave = 1.0500,
			HealthMult = 401000, FinalBossMult = 2.02, -- monster strength (balance model, tools/balance)
			SpawnInterval = 0.95, BreakSeconds = 5,
			EnemySpeedMult = 1.7,
			BossEvery = 10, BossHealthMult = 0.564,
			DamageGrowthPerWave = 1.028,
			MaxWaveSeconds = 60,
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
		PlayerHealthMult = 4.8, -- player max health x this in this world (D7)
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
		CoopPreset = { Luck = 6e+15, DieId = "Ruby", UpgradeLevels = { Luck = 12, Money = 12, RollSpeed = 4, Storage = 10, StartingCoins = 12 } },
	},
	{
		Id = "HauntedForest", Name = "Haunted Forest", Order = 7, Enabled = true,
		Difficulty = "Very Hard",
		Palette = {
			Ground = Color3.fromRGB(60, 50, 90),
			Path   = Color3.fromRGB(42, 35, 63),
			Accent = Color3.fromRGB(138, 132, 156),
			Sky    = Color3.fromRGB(177, 173, 189),
		},
		Mechanic = "Darkness cuts turret range unless a room or fortress stands nearby; ghosts pass through walls.",
		Mechanics = {
			Darkness = { TurretRangeMult = 0.5, LightRadius = 35 }, -- full range within LightRadius of a room or fortress (lanterns removed 2026-12-16)
			ClockTime = 0,
		},
		Waves = {
			BaseEnemyCount = 11, CountPerWave = 1.25, MaxEnemyCount = 120,
			HealthGrowthPerWave = 1.0500,
			HealthMult = 2.72e+06, FinalBossMult = 2.25, -- monster strength (balance model, tools/balance)
			SpawnInterval = 0.9, BreakSeconds = 5,
			EnemySpeedMult = 1.72,
			BossEvery = 10, BossHealthMult = 0.54,
			DamageGrowthPerWave = 1.028,
			MaxWaveSeconds = 60,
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
		PlayerHealthMult = 6, -- player max health x this in this world (D7)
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
		CoopPreset = { Luck = 3e+18, DieId = "Amethyst", UpgradeLevels = { Luck = 15, Money = 15, RollSpeed = 5, Storage = 12, StartingCoins = 15 } },
	},
	{
		Id = "SkyRealm", Name = "Sky Realm", Order = 8, Enabled = true,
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
			HealthGrowthPerWave = 1.0500,
			HealthMult = 2.04e+07, FinalBossMult = 1.61, -- monster strength (balance model, tools/balance)
			SpawnInterval = 0.85, BreakSeconds = 5,
			EnemySpeedMult = 1.75,
			BossEvery = 10, BossHealthMult = 0.593,
			DamageGrowthPerWave = 1.029,
			MaxWaveSeconds = 60,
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
		PlayerHealthMult = 8, -- player max health x this in this world (D7)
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
		CoopPreset = { Luck = 7.5e+19, DieId = "Obsidian", UpgradeLevels = { Luck = 20, Money = 20, RollSpeed = 6, Storage = 15, StartingCoins = 20 } },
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

-- The game with castles has monsters of its own (Data.CastleNumbers; balance model)
if require(script.Parent:WaitForChild("GameConfig")).Castle.On then
	for id, n in pairs(require(script.Parent:WaitForChild("CastleNumbers")).Worlds) do
		local w = Worlds.ById[id]
		for key, value in pairs(n.Waves) do w.Waves[key] = value end
		w.CoopPreset.Luck = n.CoopLuck or w.CoopPreset.Luck
	end
end

return Worlds
