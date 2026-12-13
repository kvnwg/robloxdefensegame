-- DailyRewards: the daily login streak (Luxury pass 5). Claimed from the calendar panel (DailyPanel)
-- via Remotes.ProgressRequest("ClaimDaily"); ProgressService checks the UTC day on the server.
--   * one claim per UTC day (os.time() // 86400)
--   * missing more than GraceDays days resets the streak to day 1
--   * the 7 days repeat; every finished week adds WeekBonus to the Cash rewards (up to MaxWeekBonus)
--   * Cash rewards also scale with the player's highest unlocked world: x CashWorldScale^(world - 1)
-- Reward kinds: Cash { Amount }, TraitRerolls { Amount }, Potion { PotionId, Amount } (GameConfig.Potions).
local DailyRewards = {}

DailyRewards.GraceDays = 0          -- 0 = must claim every day; 1 = one missed day is forgiven
DailyRewards.WeekBonus = 0.25       -- +25% Cash per finished 7-day cycle
DailyRewards.MaxWeekBonus = 2       -- at most +200%
DailyRewards.CashWorldScale = 2.5   -- Cash x2.5 per world unlocked beyond the first
DailyRewards.AutoPopup = true       -- open the calendar on join (lobby only) when a reward is waiting
DailyRewards.AutoPopupDelay = 4     -- seconds after joining

DailyRewards.Days = {
	{ Day = 1, Rewards = { { Kind = "Cash", Amount = 150 } } },
	{ Day = 2, Rewards = { { Kind = "Cash", Amount = 250 }, { Kind = "TraitRerolls", Amount = 1 } } },
	{ Day = 3, Rewards = { { Kind = "Cash", Amount = 400 } } },
	{ Day = 4, Rewards = { { Kind = "Cash", Amount = 500 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 1 } } },
	{ Day = 5, Rewards = { { Kind = "Cash", Amount = 700 }, { Kind = "TraitRerolls", Amount = 2 } } },
	{ Day = 6, Rewards = { { Kind = "Cash", Amount = 900 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 1 } } },
	{ Day = 7, Big = true, Rewards = {
		{ Kind = "Cash", Amount = 2500 }, { Kind = "TraitRerolls", Amount = 5 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 3 },
	} },
}

return DailyRewards
