-- DiceLooks: how each die of Data.Dice is painted, for things on the client that draw a player's own die (the Dice Thrower's
-- giant one). The same colours as the dice in the lobby (ServerStorage.MapTools.LobbyBuilder DIE_LOOKS: change both).
-- Skin = the die, Pip = its dots, Glow = the dots shine, Mat = what it is made of (nil: smooth plastic).
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local METAL = Enum.Material.Metal

local Looks = {
	Wooden = { Skin = rgb(176, 122, 70), Pip = rgb(60, 36, 20), Mat = Enum.Material.Wood },
	Stone = { Skin = rgb(150, 150, 156), Pip = rgb(40, 40, 46), Mat = Enum.Material.Slate },
	Iron = { Skin = rgb(170, 176, 188), Pip = rgb(40, 44, 54), Mat = METAL },
	Gold = { Skin = rgb(255, 200, 60), Pip = rgb(110, 70, 10), Mat = METAL },
	Emerald = { Skin = rgb(50, 200, 110), Pip = rgb(235, 255, 240) },
	Sapphire = { Skin = rgb(60, 110, 240), Pip = rgb(235, 240, 255) },
	Ruby = { Skin = rgb(220, 40, 64), Pip = rgb(255, 235, 235) },
	Amethyst = { Skin = rgb(160, 90, 230), Pip = rgb(250, 235, 255) },
	Obsidian = { Skin = rgb(36, 28, 52), Pip = rgb(190, 120, 255), Glow = true },
	Crystal = { Skin = rgb(190, 240, 255), Pip = rgb(40, 120, 200) },
	Platinum = { Skin = rgb(226, 230, 238), Pip = rgb(60, 70, 90), Mat = METAL },
	Diamond = { Skin = rgb(200, 246, 255), Pip = rgb(30, 110, 200) },
	Starsteel = { Skin = rgb(80, 92, 140), Pip = rgb(150, 220, 255), Glow = true, Mat = METAL },
	Moonstone = { Skin = rgb(212, 222, 255), Pip = rgb(90, 110, 200) },
	Sunfire = { Skin = rgb(255, 140, 40), Pip = rgb(255, 245, 180), Glow = true },
	Aurora = { Skin = rgb(110, 240, 200), Pip = rgb(240, 120, 255), Glow = true },
	Eclipse = { Skin = rgb(22, 20, 28), Pip = rgb(255, 200, 80), Glow = true },
	Nebula = { Skin = rgb(120, 60, 200), Pip = rgb(255, 160, 240), Glow = true },
	Quasar = { Skin = rgb(50, 190, 255), Pip = rgb(255, 255, 255), Glow = true },
	Pulsar = { Skin = rgb(255, 90, 200), Pip = rgb(255, 255, 255), Glow = true },
	Singularity = { Skin = rgb(10, 10, 16), Pip = rgb(170, 90, 255), Glow = true },
	Chrono = { Skin = rgb(255, 222, 120), Pip = rgb(90, 50, 10), Mat = METAL },
	Astral = { Skin = rgb(150, 180, 255), Pip = rgb(255, 255, 255), Glow = true },
	Omniverse = { Skin = rgb(64, 36, 150), Pip = rgb(120, 255, 255), Glow = true },
	Infinity = { Skin = rgb(250, 250, 255), Pip = rgb(255, 120, 220), Glow = true },
}

return Looks
