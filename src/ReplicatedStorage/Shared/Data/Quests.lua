-- Quests: daily quests and lifetime achievements (Luxury pass 5). Progress is tracked on the server
-- (ProgressService, fed by Services.Stats events from the game services); rewards are claimed in the
-- QUESTS panel via Remotes.ProgressRequest("ClaimQuest", slot) / ("ClaimAchievement", id).
--
-- Daily quest stats (counted from the day's events):
--   Kills (your turrets), BossKills, Rolls (every roll), RollTier (item rolls of MinTier or rarer,
--   Rarities Order), Wave (highest wave reached today, a max), TurretsPlaced, StructuresPlaced
--   (picked-up items placed again don't count), Coins (Coins earned).
-- Achievement stats (lifetime): Kills, BossKills, Rolls, RarestTier (best Rarities Order rolled),
--   HighestWave, WorldsCleared, Rebirths, IndexPercent (items in the Index / all items, 0-100),
--   BestStreak (daily login), TurretsPlaced, Coins.
-- Reward kinds: Coins { Amount }, TraitRerolls { Amount }, Potion { PotionId, Amount }.
-- Coin rewards are scaled by CoinWorldScale^(highest unlocked world - 1), like the daily rewards.
local Quests = {}

Quests.DailyCount = 3           -- quests offered per UTC day
Quests.CoinWorldScale = 2.5

-- Pool for the daily quests. Weight = how often it is picked. Desc may use {n} for the goal.
Quests.Daily = {
	{ Id = "Kill150",    Stat = "Kills", Goal = 150, Weight = 3, Desc = "Defeat {n} enemies", Reward = { { Kind = "Coins", Amount = 600 } } },
	{ Id = "Kill500",    Stat = "Kills", Goal = 500, Weight = 2, Desc = "Defeat {n} enemies", Reward = { { Kind = "Coins", Amount = 1400 }, { Kind = "TraitRerolls", Amount = 1 } } },
	{ Id = "Boss2",      Stat = "BossKills", Goal = 2, Weight = 2, Desc = "Defeat {n} bosses", Reward = { { Kind = "Coins", Amount = 1200 } } },
	{ Id = "Roll40",     Stat = "Rolls", Goal = 40, Weight = 3, Desc = "Roll {n} times", Reward = { { Kind = "Coins", Amount = 500 } } },
	{ Id = "Roll150",    Stat = "Rolls", Goal = 150, Weight = 2, Desc = "Roll {n} times", Reward = { { Kind = "Coins", Amount = 1200 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 1 } } },
	{ Id = "RollRare",   Stat = "RollTier", MinTier = 3, Goal = 3, Weight = 2, Desc = "Roll {n} Rare or rarer items", Reward = { { Kind = "Coins", Amount = 800 } } },
	{ Id = "RollEpic",   Stat = "RollTier", MinTier = 4, Goal = 1, Weight = 2, Desc = "Roll an Epic or rarer item", Reward = { { Kind = "Coins", Amount = 1000 }, { Kind = "TraitRerolls", Amount = 1 } } },
	{ Id = "Wave15",     Stat = "Wave", Goal = 15, Weight = 3, Desc = "Reach wave {n}", Reward = { { Kind = "Coins", Amount = 700 } } },
	{ Id = "Wave30",     Stat = "Wave", Goal = 30, Weight = 2, Desc = "Reach wave {n}", Reward = { { Kind = "Coins", Amount = 1600 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 1 } } },
	{ Id = "Turrets5",   Stat = "TurretsPlaced", Goal = 5, Weight = 3, Desc = "Place {n} turrets", Reward = { { Kind = "Coins", Amount = 600 } } },
	{ Id = "Builds10",   Stat = "StructuresPlaced", Goal = 10, Weight = 2, Desc = "Place {n} structures", Reward = { { Kind = "Coins", Amount = 700 } } },
	{ Id = "Coins5K",    Stat = "Coins", Goal = 5000, Weight = 3, Desc = "Earn {n} Coins", Reward = { { Kind = "Coins", Amount = 600 } } },
	{ Id = "Coins50K",   Stat = "Coins", Goal = 50000, Weight = 1, Desc = "Earn {n} Coins", Reward = { { Kind = "Coins", Amount = 1800 }, { Kind = "TraitRerolls", Amount = 2 } } },
}

-- Lifetime achievements. Title / skin unlocks are listed in Data.Titles / Data.RollSkins
-- (Unlock = { Achievement = "<Id>" }). Badge = a key of Data.Badges.
Quests.Achievements = {
	{ Id = "Kills100",    Name = "First Blood",      Stat = "Kills", Goal = 100, Badge = "FirstBlood", Reward = { { Kind = "Coins", Amount = 600 } } },
	{ Id = "Kills1K",     Name = "Monster Hunter",   Stat = "Kills", Goal = 1000, Reward = { { Kind = "Coins", Amount = 3000 } } },
	{ Id = "Kills10K",    Name = "Slayer",           Stat = "Kills", Goal = 10000, Badge = "Slayer", Reward = { { Kind = "Coins", Amount = 16000 }, { Kind = "TraitRerolls", Amount = 5 } } },
	{ Id = "Kills100K",   Name = "Legend of the Field", Stat = "Kills", Goal = 100000, Reward = { { Kind = "Coins", Amount = 100000 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 5 } } },
	{ Id = "Boss10",      Name = "Boss Breaker",     Stat = "BossKills", Goal = 10, Reward = { { Kind = "Coins", Amount = 4000 } } },
	{ Id = "Boss100",     Name = "Bane of Bosses",   Stat = "BossKills", Goal = 100, Reward = { { Kind = "Coins", Amount = 30000 }, { Kind = "TraitRerolls", Amount = 5 } } },
	{ Id = "Rolls100",    Name = "Dice Curious",     Stat = "Rolls", Goal = 100, Reward = { { Kind = "Coins", Amount = 600 } } },
	{ Id = "Rolls1K",     Name = "High Roller",      Stat = "Rolls", Goal = 1000, Badge = "Roller", Reward = { { Kind = "Coins", Amount = 5000 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 1 } } },
	{ Id = "Rolls10K",    Name = "Roll Addict",      Stat = "Rolls", Goal = 10000, Reward = { { Kind = "Coins", Amount = 40000 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 3 } } },
	{ Id = "TierRare",    Name = "Rare Find",        Stat = "RarestTier", Goal = 3, Reward = { { Kind = "Coins", Amount = 400 } } },
	{ Id = "TierEpic",    Name = "Epic Pull",        Stat = "RarestTier", Goal = 4, Badge = "EpicPull", Reward = { { Kind = "Coins", Amount = 2000 } } },
	{ Id = "TierLegend",  Name = "Legendary Pull",   Stat = "RarestTier", Goal = 5, Reward = { { Kind = "Coins", Amount = 8000 }, { Kind = "TraitRerolls", Amount = 3 } } },
	{ Id = "TierMythic",  Name = "Mythic Pull",      Stat = "RarestTier", Goal = 6, Badge = "MythicPull", Reward = { { Kind = "Coins", Amount = 30000 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 3 } } },
	{ Id = "TierDivine",  Name = "Divine Pull",      Stat = "RarestTier", Goal = 7, Reward = { { Kind = "Coins", Amount = 120000 } } },
	{ Id = "TierCosmic",  Name = "Cosmic Pull",      Stat = "RarestTier", Goal = 9, Badge = "CosmicPull", Reward = { { Kind = "Coins", Amount = 1000000 } } },
	{ Id = "Wave25",      Name = "Holding the Line", Stat = "HighestWave", Goal = 25, Reward = { { Kind = "Coins", Amount = 1600 } } },
	{ Id = "Wave50",      Name = "Survivor",         Stat = "HighestWave", Goal = 50, Badge = "Survivor", Reward = { { Kind = "Coins", Amount = 6000 }, { Kind = "TraitRerolls", Amount = 2 } } },
	{ Id = "Clear1",      Name = "World Breaker",    Stat = "WorldsCleared", Goal = 1, Badge = "FirstClear", Reward = { { Kind = "Coins", Amount = 10000 } } },
	{ Id = "Clear4",      Name = "Halfway There",    Stat = "WorldsCleared", Goal = 4, Reward = { { Kind = "Coins", Amount = 200000 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 3 } } },
	{ Id = "Clear8",      Name = "Realm Conqueror",  Stat = "WorldsCleared", Goal = 8, Badge = "AllClear", Reward = { { Kind = "Coins", Amount = 4000000 }, { Kind = "TraitRerolls", Amount = 20 } } },
	{ Id = "Rebirth1",    Name = "Reborn",           Stat = "Rebirths", Goal = 1, Badge = "Reborn", Reward = { { Kind = "TraitRerolls", Amount = 10 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 3 } } },
	{ Id = "Rebirth5",    Name = "Eternal",          Stat = "Rebirths", Goal = 5, Reward = { { Kind = "TraitRerolls", Amount = 25 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 10 } } },
	{ Id = "Index25",     Name = "Collector",        Stat = "IndexPercent", Goal = 25, Reward = { { Kind = "Coins", Amount = 4000 } } },
	{ Id = "Index50",     Name = "Curator",          Stat = "IndexPercent", Goal = 50, Badge = "Collector", Reward = { { Kind = "Coins", Amount = 40000 }, { Kind = "TraitRerolls", Amount = 5 } } },
	{ Id = "Index100",    Name = "Archivist",        Stat = "IndexPercent", Goal = 100, Reward = { { Kind = "Coins", Amount = 2000000 } } },
	{ Id = "Streak7",     Name = "Loyal Defender",   Stat = "BestStreak", Goal = 7, Badge = "Loyal", Reward = { { Kind = "TraitRerolls", Amount = 3 } } },
	{ Id = "Streak30",    Name = "Devoted",          Stat = "BestStreak", Goal = 30, Reward = { { Kind = "TraitRerolls", Amount = 10 }, { Kind = "Potion", PotionId = "Luck2x", Amount = 5 } } },
	{ Id = "Turrets100",  Name = "Engineer",         Stat = "TurretsPlaced", Goal = 100, Reward = { { Kind = "Coins", Amount = 5000 } } },
	{ Id = "Coins1M",     Name = "Coin Hoarder",     Stat = "Coins", Goal = 1000000, Reward = { { Kind = "Coins", Amount = 10000 } } },
}

Quests.DailyById, Quests.AchievementById = {}, {}
for _, q in ipairs(Quests.Daily) do Quests.DailyById[q.Id] = q end
for _, a in ipairs(Quests.Achievements) do Quests.AchievementById[a.Id] = a end

-- Text for a daily quest.
function Quests.DescOf(q)
	local n = q.Goal
	local s = n >= 1000 and (n % 1000 == 0 and (n // 1000) .. "K" or tostring(n)) or tostring(n)
	return (string.gsub(q.Desc or q.Id, "{n}", s))
end

return Quests
