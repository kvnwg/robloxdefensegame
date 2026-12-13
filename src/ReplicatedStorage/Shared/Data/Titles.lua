-- Titles: shown over the player's head under their name (server BillboardGui "TitleTag", seen by everyone
-- within Tag.MaxDistance studs) and picked in the QUESTS panel > Titles tab
-- (Remotes.ProgressRequest("EquipTitle", id); "" = no title).
-- Unlock (checked by ProgressService):  { Achievement = "<Data.Quests achievement Id>" }
--   | { IndexPercent = n } (Item Index completion)  | { Streak = days } (best daily login streak)
-- Style: "Plain" (Color), "Glow" (Color + bright outline), "Gradient" (Colors, static),
--   "Shimmer" (Colors, a moving gradient, animated on clients), "Rainbow" (cycling hues).
-- Tier: a Data.Rarities Id, only used for sorting and the panel's frame color.
local C = Color3.fromRGB
local Titles = {}

Titles.Tag = {
	MaxDistance = 70,          -- studs
	Size = Vector2.new(220, 56),
	StudsOffset = Vector3.new(0, 2.4, 0),
	NameColor = C(255, 255, 255),
	HideDefaultName = true,    -- hide Roblox's own name tag (the TitleTag shows the name)
	ShimmerSpeed = 90,         -- degrees per second (Shimmer / Rainbow titles)
}

Titles.List = {
	{ Id = "Rookie",      Text = "Rookie",            Style = "Plain",    Tier = "Common",    Color = C(200, 200, 200), Unlock = { Achievement = "Kills100" } },
	{ Id = "Hunter",      Text = "Monster Hunter",    Style = "Plain",    Tier = "Uncommon",  Color = C(85, 220, 95),   Unlock = { Achievement = "Kills1K" } },
	{ Id = "Slayer",      Text = "Slayer",            Style = "Glow",     Tier = "Epic",      Color = C(255, 90, 90),   Unlock = { Achievement = "Kills10K" } },
	{ Id = "Legend",      Text = "Legend of the Field", Style = "Shimmer", Tier = "Mythic",   Colors = { C(255, 170, 30), C(255, 60, 90) }, Unlock = { Achievement = "Kills100K" } },
	{ Id = "BossBreaker", Text = "Boss Breaker",      Style = "Glow",     Tier = "Rare",      Color = C(255, 140, 60),  Unlock = { Achievement = "Boss10" } },
	{ Id = "HighRoller",  Text = "High Roller",       Style = "Gradient", Tier = "Rare",      Colors = { C(60, 140, 255), C(170, 70, 255) }, Unlock = { Achievement = "Rolls1K" } },
	{ Id = "RollAddict",  Text = "Roll Addict",       Style = "Shimmer",  Tier = "Legendary", Colors = { C(255, 220, 80), C(255, 120, 40) }, Unlock = { Achievement = "Rolls10K" } },
	{ Id = "Lucky",       Text = "Lucky",             Style = "Glow",     Tier = "Epic",      Color = C(170, 70, 255),  Unlock = { Achievement = "TierEpic" } },
	{ Id = "Mythbound",   Text = "Mythbound",         Style = "Shimmer",  Tier = "Mythic",    Colors = { C(255, 60, 90), C(255, 170, 200) }, Unlock = { Achievement = "TierMythic" } },
	{ Id = "Starborn",    Text = "Starborn",          Style = "Rainbow",  Tier = "Cosmic",    Unlock = { Achievement = "TierCosmic" } },
	{ Id = "Survivor",    Text = "Survivor",          Style = "Plain",    Tier = "Rare",      Color = C(60, 140, 255),  Unlock = { Achievement = "Wave50" } },
	{ Id = "WorldBreaker",Text = "World Breaker",     Style = "Gradient", Tier = "Legendary", Colors = { C(255, 210, 60), C(255, 150, 30) }, Unlock = { Achievement = "Clear1" } },
	{ Id = "Conqueror",   Text = "Realm Conqueror",   Style = "Rainbow",  Tier = "Infinite",  Unlock = { Achievement = "Clear8" } },
	{ Id = "Reborn",      Text = "Reborn",            Style = "Shimmer",  Tier = "Divine",    Colors = { C(255, 245, 140), C(200, 140, 255) }, Unlock = { Achievement = "Rebirth1" } },
	{ Id = "Collector",   Text = "Collector",         Style = "Plain",    Tier = "Uncommon",  Color = C(110, 200, 255), Unlock = { IndexPercent = 25 } },
	{ Id = "Curator",     Text = "Curator",           Style = "Gradient", Tier = "Epic",      Colors = { C(110, 200, 255), C(120, 235, 255) }, Unlock = { IndexPercent = 50 } },
	{ Id = "Archivist",   Text = "Archivist",         Style = "Shimmer",  Tier = "Celestial", Colors = { C(120, 235, 255), C(255, 255, 255) }, Unlock = { IndexPercent = 100 } },
	{ Id = "Loyal",       Text = "Loyal Defender",    Style = "Glow",     Tier = "Rare",      Color = C(255, 204, 64),  Unlock = { Streak = 7 } },
	{ Id = "Devoted",     Text = "Devoted",           Style = "Shimmer",  Tier = "Legendary", Colors = { C(255, 204, 64), C(255, 255, 255) }, Unlock = { Streak = 30 } },
}

Titles.ById = {}
for i, t in ipairs(Titles.List) do
	t.Order = i
	Titles.ById[t.Id] = t
end

-- Text for an unlock spec (panel hint).
function Titles.UnlockText(u, achievementName)
	if not u then return "" end
	if u.Achievement then return "Achievement: " .. tostring(achievementName or u.Achievement) end
	if u.IndexPercent then return ("Complete %d%% of the Item Index"):format(u.IndexPercent) end
	if u.Streak then return ("Reach a %d-day login streak"):format(u.Streak) end
	if u.Default then return "Unlocked" end
	return ""
end

return Titles
