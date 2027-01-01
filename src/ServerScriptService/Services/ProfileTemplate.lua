-- ProfileTemplate: the default permanent save for a new player.
-- Missing keys are filled in on load, so new fields can be added here safely.
-- Use string keys only (DataStores store JSON).
-- DataService deep-copies this table for every new profile and every missing key, so no profile shares a table of it.

local RS = game:GetService("ReplicatedStorage")
local Dice = require(RS:WaitForChild("Shared"):WaitForChild("Data"):WaitForChild("Dice"))

return {
	SchemaVersion = 1,

	-- Currencies and permanent progression
	Coins = 300,          -- the one currency (D17), kept between runs; a new player starts with this many: less than the first thing
	                      -- that gives Luck costs (Luck I 400, Stone 500), so the first rolls are made at x1
	TotalCoinsEarned = 0,
	OwnedDice = Dice.StartOwned(), -- the start dice: only Wooden (Data.Dice.Start, user decision 2027-01-01)
	EquippedDie = Dice.Start,      -- x1 Luck, so the Common turrets come up (Iron from 2026-12-18 until then)
	Upgrades = { Luck = 0, Money = 0, RollSpeed = 0, Storage = 0, StartingCoins = 0, -- hexes owned per branch (Data.UpgradeTree)
		TurretDamage = 0, CoreHealth = 0, SellValue = 0, WalkSpeed = 0, Fortune = 0 },
	UpgradeTreeVersion = 0, -- set to UpgradeTree.Version once old levels are converted to hexes (ProgressionService)
	Rebirths = 0,
	RebirthReady = false, -- set by clearing the last world; used up by a rebirth
	RebirthPoints = 0,    -- unspent Rebirth Points (Data.RebirthStats); kept through rebirths
	RebirthStats = { Luck = 0, Cash = 0, Damage = 0, CoreHealth = 0, MutationLuck = 0, StartingCoins = 0 }, -- levels
	HighestUnlockedWorld = 1,
	HighestClearedWorld = 0,     -- any run, co-op too (unlocks the next world)
	HighestSoloClearedWorld = 0, -- solo runs only: the rebirth steps read this (user decision 2026-12-16, RebirthRules)
	SoloRecordsVersion = 0,      -- 1 once an older save's records were copied into the solo ones (ProgressionService)
	RemovedItemsVersion = 0,     -- the last removal cleared from the save: 1 lanterns, 2 props, braziers and pads, 3 the old turrets (ProgressionService)

	-- Item Index: Id -> times rolled
	Index = { Items = {}, Mutations = {}, Traits = {}, ClaimedRewards = {}, ItemMutations = {} }, -- ItemMutations[mutId][itemId] = count

	-- Consumables and boosts
	TraitRerolls = 0,
	Potions = { Luck2x = 0, SuperLuck = 0, Cash2x = 0, Speed2x = 0, Mutation2x = 0 }, -- GameConfig.Potions ids
	SpinTickets = 0,      -- extra Lucky Spins (daily rewards)
	FreeRebirths = 0,     -- free rebirths received (daily rewards), for stats
	Boosts = {},          -- BoostId -> seconds remaining
	Revives = 0,          -- purchased revives (one used per run, when the whole team is down)
	OwnedPasses = {},     -- game pass key -> true (Data.Monetization)
	LuckySpin = { LastSpinAt = 0 },
	GambleReadyAt = 0,    -- os.time() the wave gamble is ready again (Services.WaveGamble; 5 min after a jump)

	CastleDesigns = {},   -- "1" to "3" -> a saved castle (Util.CastlePlan); only filled while GameConfig.Castle.On

	-- Solo checkpoints: world number as string -> saved run state
	Checkpoints = {},

	Settings = { SkipRevealBelow = 0, MusicVolume = 0.5, SfxVolume = 0.7 },

	Stats = { TotalRolls = 0, RunsPlayed = 0, HighestWave = 0, Kills = 0, PlaytimeSeconds = 0, FirstJoin = 0,
		RarestPullN = 0, RarestPullId = "", -- rarest item ever rolled (its "1 in N"); lobby leaderboard
		LastBoss = "",                      -- the boss that fell last (EnemyId; Services.BossPets)
		HighestSoloWave = 0 }, -- HighestWave counts co-op runs too; the rebirth steps read this solo one

	-- Luxury pass 5 (ProgressService): login streak, daily quests, achievements, titles, roll skins, badges
	Progress = {
		Version = 0, -- 0 = not initialised yet (old profiles get their stats carried over once)
		Daily = { Streak = 0, BestStreak = 0, LastClaimDay = -1, Claims = 0 }, -- LastClaimDay = UTC day number
		Quests = { Day = -1, List = {} },  -- List = { { Id, Progress, Claimed } }
		Achievements = {},                 -- Id -> "Done" | "Claimed"
		Lifetime = { Kills = 0, BossKills = 0, Rolls = 0, RarestTier = 0, TurretsPlaced = 0, StructuresPlaced = 0, Coins = 0 },
		Titles = {}, Title = "",          -- owned title ids -> true, equipped id ("" = none)
		Skins = { Default = true }, Skin = "Default",
		Badges = {},                       -- Data.Badges key -> true once awarded
		SeenUnlockedWorld = 1,             -- lobby portal unlock animation played up to this world
	},

	-- Receipt ids already granted (for ProcessReceipt), newest last, capped
	ProcessedReceipts = {},
}
