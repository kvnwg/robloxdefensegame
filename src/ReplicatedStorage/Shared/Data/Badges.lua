-- Badges: Roblox badges awarded by ProgressService with BadgeService:AwardBadge.
-- Id = 0 is a placeholder: the badge is skipped (and awarded later, once a real id is filled in,
-- the next time the player joins). Create each badge on the Creator Dashboard and paste its id.
-- Keys are referenced by Data.Quests achievements (Badge = "<key>") and by ProgressService ("Welcome").
return {
	Welcome      = { Id = 0, Name = "Welcome, Defender", Desc = "Join Roll a Defense for the first time." },
	FirstBlood   = { Id = 0, Name = "First Blood", Desc = "Defeat 100 enemies." },
	Slayer       = { Id = 0, Name = "Slayer", Desc = "Defeat 10,000 enemies." },
	Roller       = { Id = 0, Name = "High Roller", Desc = "Roll 1,000 times." },
	EpicPull     = { Id = 0, Name = "Epic Pull", Desc = "Roll an Epic item." },
	MythicPull   = { Id = 0, Name = "Mythic Pull", Desc = "Roll a Mythic item." },
	CosmicPull   = { Id = 0, Name = "Cosmic Pull", Desc = "Roll a Cosmic item." },
	Survivor     = { Id = 0, Name = "Survivor", Desc = "Reach wave 50." },
	FirstClear   = { Id = 0, Name = "World Breaker", Desc = "Clear world 1." },
	AllClear     = { Id = 0, Name = "Realm Conqueror", Desc = "Clear all 8 worlds." },
	Reborn       = { Id = 0, Name = "Reborn", Desc = "Rebirth for the first time." },
	Collector    = { Id = 0, Name = "Collector", Desc = "Complete 50% of the Item Index." },
	Loyal        = { Id = 0, Name = "Loyal Defender", Desc = "Reach a 7-day login streak." },
}
