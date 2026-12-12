-- RollMultipliers: roll outcomes that multiply the NEXT roll's Luck; they chain.
-- Id, Multiplier, Chance (the N in "1 in N"), Color. Ordered rarest first (roll order).
-- MaxChainMultiplier caps the combined chained multiplier.
local RollMultipliers = {}

RollMultipliers.MaxChainMultiplier = 1e6

RollMultipliers.List = {
	{ Id = "x1000", Multiplier = 1000, Chance = 250000, Color = Color3.fromRGB(255, 255, 255) },
	{ Id = "x100",  Multiplier = 100,  Chance = 12000,  Color = Color3.fromRGB(255, 60, 90) },
	{ Id = "x25",   Multiplier = 25,   Chance = 1500,   Color = Color3.fromRGB(255, 170, 30) },
	{ Id = "x10",   Multiplier = 10,   Chance = 250,    Color = Color3.fromRGB(170, 70, 255) },
	{ Id = "x5",    Multiplier = 5,    Chance = 60,     Color = Color3.fromRGB(60, 140, 255) },
	{ Id = "x3",    Multiplier = 3,    Chance = 20,     Color = Color3.fromRGB(85, 220, 95) },
	{ Id = "x2",    Multiplier = 2,    Chance = 8,      Color = Color3.fromRGB(200, 200, 200) },
}

RollMultipliers.ById = {}
for _, m in ipairs(RollMultipliers.List) do RollMultipliers.ById[m.Id] = m end

return RollMultipliers
