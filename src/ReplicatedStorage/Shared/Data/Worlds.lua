-- Worlds: 8 worlds in unlock order. Only Grasslands is fully detailed; the rest are stubs (Enabled = false).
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
	{ Id = "Desert", Name = "Desert", Order = 2, Enabled = false, Palette = { Ground = Color3.fromRGB(235, 200, 120), Path = Color3.fromRGB(164, 140, 84), Accent = Color3.fromRGB(243, 222, 174), Sky = Color3.fromRGB(247, 233, 201) }, Mechanic = "Sandstorms cut turret range; heat drains player health in direct sun unless in shade or a room." },
	{ Id = "Snow", Name = "Snow", Order = 3, Enabled = false, Palette = { Ground = Color3.fromRGB(235, 245, 255), Path = Color3.fromRGB(164, 171, 178), Accent = Color3.fromRGB(243, 249, 255), Sky = Color3.fromRGB(247, 251, 255) }, Mechanic = "Blizzards build Frost on players outside: slows, then damages; fortress rooms thaw." },
	{ Id = "Swamp", Name = "Swamp", Order = 4, Enabled = false, Palette = { Ground = Color3.fromRGB(90, 120, 70), Path = Color3.fromRGB(63, 84, 49), Accent = Color3.fromRGB(156, 174, 144), Sky = Color3.fromRGB(189, 201, 181) }, Mechanic = "Poison fog; structures slowly sink and lose health unless on raised platforms." },
	{ Id = "Volcano", Name = "Volcano", Order = 5, Enabled = false, Palette = { Ground = Color3.fromRGB(80, 40, 35), Path = Color3.fromRGB(56, 28, 25), Accent = Color3.fromRGB(150, 126, 123), Sky = Color3.fromRGB(185, 169, 167) }, Mechanic = "Eruptions launch lava rocks that damage structures; lava rivers shift between waves." },
	{ Id = "OceanIslands", Name = "Ocean Islands", Order = 6, Enabled = false, Palette = { Ground = Color3.fromRGB(60, 160, 200), Path = Color3.fromRGB(42, 112, 140), Accent = Color3.fromRGB(138, 198, 222), Sky = Color3.fromRGB(177, 217, 233) }, Mechanic = "Tides rise and flood low ground, destroying low structures." },
	{ Id = "HauntedForest", Name = "Haunted Forest", Order = 7, Enabled = false, Palette = { Ground = Color3.fromRGB(60, 50, 90), Path = Color3.fromRGB(42, 35, 63), Accent = Color3.fromRGB(138, 132, 156), Sky = Color3.fromRGB(177, 173, 189) }, Mechanic = "Darkness limits turret vision unless lanterns are nearby; ghosts pass through walls." },
	{ Id = "SkyRealm", Name = "Sky Realm", Order = 8, Enabled = false, Palette = { Ground = Color3.fromRGB(150, 190, 255), Path = Color3.fromRGB(105, 133, 178), Accent = Color3.fromRGB(192, 216, 255), Sky = Color3.fromRGB(213, 229, 255) }, Mechanic = "Low gravity, wind gusts push players, meteors strike random spots." },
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
