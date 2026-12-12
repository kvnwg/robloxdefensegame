-- Mutations: rolled separately from items; multiply the item's stats.
-- Id, Name, Multiplier (stat multiplier), Chance (the N in "1 in N"), Color, Effect (VFX key).
-- Ordered rarest first (roll order).
local Mutations = {}

Mutations.List = {
	{ Id = "Void",    Name = "Void",    Multiplier = 10, Chance = 100000, Color = Color3.fromRGB(120, 30, 200),  Effect = "VoidRift" },
	{ Id = "Shadow",  Name = "Shadow",  Multiplier = 5,  Chance = 1000,   Color = Color3.fromRGB(50, 45, 70),    Effect = "ShadowSmoke" },
	{ Id = "Rainbow", Name = "Rainbow", Multiplier = 3,  Chance = 100,    Color = Color3.fromRGB(255, 120, 200), Effect = "RainbowShift" },
	{ Id = "Golden",  Name = "Golden",  Multiplier = 2,  Chance = 20,     Color = Color3.fromRGB(255, 205, 40),  Effect = "GoldSparkle" },
}

Mutations.ById = {}
for _, m in ipairs(Mutations.List) do Mutations.ById[m.Id] = m end

return Mutations
