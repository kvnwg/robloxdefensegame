-- Rarities: the 10 tiers. MaxChance is the largest N ("1 in N") for the tier.
-- An item with Chance N belongs to the first tier whose MaxChance >= N.
-- Order = 1 is the most common.

local Rarities = {}

Rarities.List = {
	{ Id = "Common",    Order = 1,  MinChance = 2,    MaxChance = 10,   Color = Color3.fromRGB(200, 200, 200), Glow = false },
	{ Id = "Uncommon",  Order = 2,  MinChance = 10,   MaxChance = 1e2,  Color = Color3.fromRGB(85, 220, 95),   Glow = false },
	{ Id = "Rare",      Order = 3,  MinChance = 1e2,  MaxChance = 1e4,  Color = Color3.fromRGB(60, 140, 255),  Glow = false },
	{ Id = "Epic",      Order = 4,  MinChance = 1e4,  MaxChance = 1e6,  Color = Color3.fromRGB(170, 70, 255),  Glow = true },
	{ Id = "Legendary", Order = 5,  MinChance = 1e6,  MaxChance = 1e9,  Color = Color3.fromRGB(255, 170, 30),  Glow = true },
	{ Id = "Mythic",    Order = 6,  MinChance = 1e9,  MaxChance = 1e12, Color = Color3.fromRGB(255, 60, 90),   Glow = true },
	{ Id = "Divine",    Order = 7,  MinChance = 1e12, MaxChance = 1e15, Color = Color3.fromRGB(255, 245, 140), Glow = true },
	{ Id = "Celestial", Order = 8,  MinChance = 1e15, MaxChance = 1e18, Color = Color3.fromRGB(120, 235, 255), Glow = true },
	{ Id = "Cosmic",    Order = 9,  MinChance = 1e18, MaxChance = 1e21, Color = Color3.fromRGB(70, 40, 160),   Glow = true },
	{ Id = "Infinite",  Order = 10, MinChance = 1e21, MaxChance = 1e24, Color = Color3.fromRGB(255, 255, 255), Glow = true, Rainbow = true },
}

Rarities.ById = {}
for _, r in ipairs(Rarities.List) do
	Rarities.ById[r.Id] = r
end

-- Returns the tier for a "1 in N" chance.
function Rarities.FromChance(n: number)
	for _, r in ipairs(Rarities.List) do
		if n <= r.MaxChance then
			return r
		end
	end
	return Rarities.List[#Rarities.List]
end

return Rarities
