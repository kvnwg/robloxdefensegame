-- GameConfig: global tuning numbers. Balancing goes here, never in game logic.

return {
	-- Difficulty: multiplier = 1 + PerExtraPlayer * (players - 1). Enemy health only.
	Difficulty = {
		PerExtraPlayer = 0.75,
	},

	-- Roll cost in Coins = floor(Base * Growth ^ (wave - 1)).
	RollCost = {
		Base = 25,
		Growth = 1.04,
	},

	-- Coins earned when selling an item = floor(SellBase * Chance ^ SellExponent).
	Selling = {
		SellBase = 5,
		SellExponent = 0.35,
	},

	Run = {
		StartingCoins = 100,
		WavesPerBoss = 10,
		WavesToClear = 100,
		CheckpointEvery = 25, -- solo only
		BaseInventorySlots = 30,
		FirstWaveDelay = 10,          -- seconds before wave 1
		AutoStartOutsideStudio = true, -- until the lobby exists (Phase 8), live servers start a run on first join
	},

	-- Cash payout = floor(PerWave * waves * WorldMultiplier ^ (world - 1)), for waves since the last payout.
	Cash = {
		PerWave = 10,
		WorldMultiplier = 3,
	},

	AutoRoll = {
		PityWindowSeconds = 15 * 60, -- guaranteed once per window
		DurationSeconds = 60,
	},

	-- Reveal size by effective odds (N / Luck).
	Reveal = {
		GlowAt = 1e3,
		CutsceneAt = 1e6,     -- plus server announcement
		GlobalAnnounceAt = 1e9, -- MessagingService
	},

	Rebirth = {
		RequiredWorldCleared = 8,
		LuckPerRebirth = 0.5,
		CashPerRebirth = 0.5,
	},

	LuckySpin = {
		CooldownSeconds = 24 * 60 * 60,
	},
}
