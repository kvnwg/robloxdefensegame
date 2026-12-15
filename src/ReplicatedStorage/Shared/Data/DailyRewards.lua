-- DailyRewards: the daily login streak (Luxury pass 5). Claimed from the calendar panel (DailyPanel)
-- via Remotes.ProgressRequest("ClaimDaily"); ProgressService checks the UTC day on the server.
--   * one claim per UTC day (os.time() // 86400)
--   * missing more than GraceDays days resets the streak to day 1
--   * the 7 days repeat; every finished week adds WeekBonus to the Coin rewards (up to MaxWeekBonus)
--   * Coin rewards also scale with the player's highest unlocked world: x CoinWorldScale^(world - 1)
-- Reward kinds: Potion { PotionId, Amount } (GameConfig.Potions: Luck, Super Luck, Coin, Speed, Mutation boosts),
-- TraitRerolls { Amount }, SpinTicket { Amount } (extra Lucky Spins), FreeRebirth { Amount } (+1 rebirth with all its
-- bonuses and a Rebirth Point, and nothing is reset), Coins { Amount } (only ever a side reward).
-- The first reward of a day is its headline: the big icon on its calendar tile (DailyPanel). Like the reference,
-- Days 1-6 give one reward each; Day 7 is a bundle.
-- User request 2026-12-14: a day never gives just money; boosts every day and a free rebirth at the end of the week.
local DailyRewards = {}

DailyRewards.GraceDays = 0          -- 0 = must claim every day; 1 = one missed day is forgiven
DailyRewards.WeekBonus = 0.25       -- +25% Coins (side rewards) per finished 7-day cycle
DailyRewards.MaxWeekBonus = 2       -- at most +200%
DailyRewards.CoinWorldScale = 2.5   -- Coins x2.5 per world unlocked beyond the first
DailyRewards.AutoPopup = true       -- open the calendar on join (lobby only) when a reward is waiting
DailyRewards.AutoPopupDelay = 1.5   -- seconds after the loading screen has gone

DailyRewards.Days = {
	{ Day = 1, Rewards = { { Kind = "Potion", PotionId = "Luck2x", Amount = 2 } } },
	{ Day = 2, Rewards = { { Kind = "TraitRerolls", Amount = 3 } } },
	{ Day = 3, Rewards = { { Kind = "Potion", PotionId = "Cash2x", Amount = 2 } } },
	{ Day = 4, Rewards = { { Kind = "Potion", PotionId = "Speed2x", Amount = 2 } } },
	{ Day = 5, Rewards = { { Kind = "SpinTicket", Amount = 2 } } },
	{ Day = 6, Rewards = { { Kind = "Potion", PotionId = "Mutation2x", Amount = 2 } } },
	{ Day = 7, Big = true, Rewards = {
		{ Kind = "FreeRebirth", Amount = 1 }, { Kind = "Potion", PotionId = "SuperLuck", Amount = 2 }, { Kind = "TraitRerolls", Amount = 5 },
	} },
}

return DailyRewards
