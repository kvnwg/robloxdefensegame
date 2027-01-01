-- CastleNumbers: what is different in the game with castles (GameConfig.Castle.On). Data.Worlds and Data.Dice put these over
-- their own numbers while the switch is on; with it off nobody reads this. The monsters are fitted to somebody who builds a
-- castle, which holds a wave off until its clock runs out. What a wall takes is GameConfig.Castle.Tough.
-- Written by the balance model (python3 tools/balance/apply.py castle): don't change a number here, change a target
-- (tools/balance/targets.json, Castle) and fit again. Waves: as in Data.Worlds. CoopLuck: CoopPreset.Luck, where it is another.
-- Prices: the dice that cost something else.
return {
	Worlds = {
		Grasslands = { Waves = { HealthMult = 1.08, HealthGrowthPerWave = 1.1645, LateGrowthFrom = 25, LateGrowthPerWave = 1.0825, BossHealthMult = 1.47, FinalBossMult = 1.97 } },
		Desert = { Waves = { HealthMult = 870, HealthGrowthPerWave = 1.0500, BossHealthMult = 0.502, FinalBossMult = 5.84 } },
		Snow = { Waves = { HealthMult = 18200, HealthGrowthPerWave = 1.0500, BossHealthMult = 0.55, FinalBossMult = 6.71 } },
		Swamp = { Waves = { HealthMult = 40400, HealthGrowthPerWave = 1.0500, BossHealthMult = 0.16, FinalBossMult = 23.3 } },
		Volcano = { Waves = { HealthMult = 133000, HealthGrowthPerWave = 1.0500, BossHealthMult = 0.414, FinalBossMult = 8.81 } },
		OceanIslands = { Waves = { HealthMult = 371000, HealthGrowthPerWave = 1.0500, BossHealthMult = 0.512, FinalBossMult = 5.81 } },
		HauntedForest = { Waves = { HealthMult = 2.56e+06, HealthGrowthPerWave = 1.0500, BossHealthMult = 0.248, FinalBossMult = 12.5 } },
		SkyRealm = { Waves = { HealthMult = 1.96e+07, HealthGrowthPerWave = 1.0500, BossHealthMult = 0.449, FinalBossMult = 5.37 } },
	},
	Prices = {
		Amethyst = 1200000,
		Obsidian = 2300000,
		Crystal = 4800000,
		Platinum = 11000000,
	},
}
