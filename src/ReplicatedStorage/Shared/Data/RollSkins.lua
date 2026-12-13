-- RollSkins: cosmetic looks for the roll reveal (Luxury pass 5). The equipped skin is the player
-- attribute "RollSkin" (set by ProgressService; pick it in the QUESTS panel > Skins tab via
-- Remotes.ProgressRequest("EquipSkin", id)). RevealController.SkinOf() reads it: the build-up orb gets
-- an aura ring + orbiting motes in the skin colors and the burst adds the skin's particle style on top
-- of the tier particles. The tier colors on the banner and card never change.
-- Unlock: { Default = true } | { Achievement = "<Id>" } | { Streak = days } | { IndexPercent = n }
-- Particle: a RevealController particle style (Dots, Sparkles, Stars, Flames, Glitter, Snow, Comets,
--   CosmicDust, Glitch). Motes = orbiting dots around the build-up orb. Count = burst particles.
local C = Color3.fromRGB
local RollSkins = {}

RollSkins.List = {
	{ Id = "Default", Name = "Classic", Desc = "The standard reveal.", Unlock = { Default = true } },
	{ Id = "Ember", Name = "Ember", Desc = "Embers and flame sparks.", Colors = { C(255, 120, 40), C(255, 200, 70), C(255, 70, 40) },
		Particle = "Flames", Count = 10, Motes = 8, Unlock = { Achievement = "Kills1K" } },
	{ Id = "Frost", Name = "Frost", Desc = "Snowflakes and an icy aura.", Colors = { C(150, 220, 255), C(255, 255, 255), C(90, 170, 255) },
		Particle = "Snow", Count = 12, Motes = 8, Unlock = { Achievement = "Boss10" } },
	{ Id = "Neon", Name = "Neon", Desc = "Electric pink and cyan.", Colors = { C(255, 60, 200), C(60, 240, 255), C(180, 80, 255) },
		Particle = "Glitter", Count = 12, Motes = 10, Unlock = { Achievement = "Rolls1K" } },
	{ Id = "Gold", Name = "Gold", Desc = "Gilded sparkles for loyal defenders.", Colors = { C(255, 214, 90), C(255, 245, 190), C(220, 160, 40) },
		Particle = "Stars", Count = 10, Motes = 10, Unlock = { Streak = 7 } },
	{ Id = "Galaxy", Name = "Galaxy", Desc = "Cosmic dust and comets.", Colors = { C(120, 80, 255), C(255, 120, 230), C(90, 200, 255) },
		Particle = "CosmicDust", Count = 14, Motes = 12, Unlock = { Achievement = "TierMythic" } },
	{ Id = "Void", Name = "Void", Desc = "Glitching static from beyond.", Colors = { C(40, 20, 70), C(200, 60, 255), C(255, 255, 255) },
		Particle = "Glitch", Count = 10, Motes = 12, Unlock = { Achievement = "Clear8" } },
}

RollSkins.ById = {}
for i, s in ipairs(RollSkins.List) do
	s.Order = i
	RollSkins.ById[s.Id] = s
end

return RollSkins
