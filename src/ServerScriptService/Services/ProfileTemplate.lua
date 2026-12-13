-- ProfileTemplate: the default permanent save for a new player.
-- Missing keys are filled in on load, so new fields can be added here safely.
-- Use string keys only (DataStores store JSON).

return {
	SchemaVersion = 1,

	-- Currencies and permanent progression
	Cash = 0,
	TotalCashEarned = 0,
	OwnedDice = { Wooden = true },
	EquippedDie = "Wooden",
	Upgrades = { Luck = 0, Money = 0, RollSpeed = 0, Storage = 0, StartingCoins = 0 },
	Rebirths = 0,
	RebirthReady = false, -- set by clearing the last world; used up by a rebirth
	HighestUnlockedWorld = 1,
	HighestClearedWorld = 0,

	-- Item Index: Id -> times rolled
	Index = { Items = {}, Mutations = {}, Traits = {}, ClaimedRewards = {} },

	-- Consumables and boosts
	TraitRerolls = 0,
	Potions = { Luck2x = 0 },
	Boosts = {},          -- BoostId -> seconds remaining
	AutoRollSeconds = 0,  -- purchased Auto Roll time (used at the next run start)
	Revives = 0,          -- purchased Core revives (one used per run)
	OwnedPasses = {},     -- game pass key -> true (Data.Monetization)
	LuckySpin = { LastSpinAt = 0 },

	-- Solo checkpoints: world number as string -> saved run state
	Checkpoints = {},

	Settings = { SkipRevealBelow = 0, MusicVolume = 0.5, SfxVolume = 0.7 },

	Stats = { TotalRolls = 0, RunsPlayed = 0, HighestWave = 0, Kills = 0, PlaytimeSeconds = 0, FirstJoin = 0,
		RarestPullN = 0, RarestPullId = "" }, -- rarest item ever rolled (its "1 in N"); lobby leaderboard

	-- Receipt ids already granted (for ProcessReceipt), newest last, capped
	ProcessedReceipts = {},
}
