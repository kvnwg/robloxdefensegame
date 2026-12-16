-- Dice: permanent, bought with Coins (D17). Equip the best one.
-- Id, Name, Order, Luck (multiplier), Price (Coins), Rebirths (rebirths needed before you can buy it: each
-- rebirth unlocks the next group, the ceiling that makes a rebirth necessary), Rarity (Rarities tier Id, for
-- color), Description. Prices and Rebirths come from the balance model (tools/balance/apply.py).
local Dice = {}

Dice.List = {
	{ Id = "Wooden", Name = "Wooden", Order = 1, Luck = 1, Price = 0, Rebirths = 0, Rarity = "Common", Description = "A plain starter die." },
	{ Id = "Stone", Name = "Stone", Order = 2, Luck = 2, Price = 100, Rebirths = 0, Rarity = "Common", Description = "Chipped from a riverbed boulder." },
	{ Id = "Iron", Name = "Iron", Order = 3, Luck = 5, Price = 250, Rebirths = 0, Rarity = "Common", Description = "Heavy and reliable." },
	{ Id = "Gold", Name = "Gold", Order = 4, Luck = 12, Price = 56000, Rebirths = 0, Rarity = "Uncommon", Description = "Shiny and a little lucky." },
	{ Id = "Emerald", Name = "Emerald", Order = 5, Luck = 30, Price = 97000, Rebirths = 0, Rarity = "Uncommon", Description = "Green fortune." },
	{ Id = "Sapphire", Name = "Sapphire", Order = 6, Luck = 75, Price = 170000, Rebirths = 0, Rarity = "Uncommon", Description = "Cool blue odds." },
	{ Id = "Ruby", Name = "Ruby", Order = 7, Luck = 200, Price = 300000, Rebirths = 0, Rarity = "Rare", Description = "Burns hot with luck." },
	{ Id = "Amethyst", Name = "Amethyst", Order = 8, Luck = 500, Price = 1800000, Rebirths = 1, Rarity = "Rare", Description = "Purple and promising." },
	{ Id = "Obsidian", Name = "Obsidian", Order = 9, Luck = 1500, Price = 3500000, Rebirths = 1, Rarity = "Rare", Description = "Volcanic glass die." },
	{ Id = "Crystal", Name = "Crystal", Order = 10, Luck = 5000, Price = 7200000, Rebirths = 1, Rarity = "Rare", Description = "Refracts chance itself." },
	{ Id = "Platinum", Name = "Platinum", Order = 11, Luck = 20000, Price = 16000000, Rebirths = 1, Rarity = "Epic", Description = "Rare metal, rarer rolls." },
	{ Id = "Diamond", Name = "Diamond", Order = 12, Luck = 100000, Price = 200000000, Rebirths = 2, Rarity = "Epic", Description = "Unbreakable luck." },
	{ Id = "Starsteel", Name = "Starsteel", Order = 13, Luck = 500000, Price = 520000000, Rebirths = 2, Rarity = "Epic", Description = "Forged from fallen stars." },
	{ Id = "Moonstone", Name = "Moonstone", Order = 14, Luck = 3000000, Price = 1500000000, Rebirths = 2, Rarity = "Legendary", Description = "Glows under any sky." },
	{ Id = "Sunfire", Name = "Sunfire", Order = 15, Luck = 20000000, Price = 4800000000, Rebirths = 2, Rarity = "Legendary", Description = "A captured ember of the sun." },
	{ Id = "Aurora", Name = "Aurora", Order = 16, Luck = 150000000, Price = 1100000000, Rebirths = 3, Rarity = "Legendary", Description = "Ribbons of light tumble inside." },
	{ Id = "Eclipse", Name = "Eclipse", Order = 17, Luck = 1200000000, Price = 3700000000, Rebirths = 3, Rarity = "Mythic", Description = "Day and night in one cube." },
	{ Id = "Nebula", Name = "Nebula", Order = 18, Luck = 10000000000, Price = 13000000000, Rebirths = 3, Rarity = "Mythic", Description = "A cloud of cosmic dust." },
	{ Id = "Quasar", Name = "Quasar", Order = 19, Luck = 100000000000, Price = 53000000000, Rebirths = 3, Rarity = "Mythic", Description = "Blazing core of distant power." },
	{ Id = "Pulsar", Name = "Pulsar", Order = 20, Luck = 1500000000000, Price = 310000000000, Rebirths = 4, Rarity = "Divine", Description = "Spins faster than thought." },
	{ Id = "Singularity", Name = "Singularity", Order = 21, Luck = 25000000000000, Price = 1700000000000, Rebirths = 4, Rarity = "Divine", Description = "Collapses odds into a point." },
	{ Id = "Chrono", Name = "Chrono", Order = 22, Luck = 500000000000000, Price = 10000000000000, Rebirths = 4, Rarity = "Celestial", Description = "Rolls before you throw it." },
	{ Id = "Astral", Name = "Astral", Order = 23, Luck = 1e+16, Price = 60000000000000, Rebirths = 4, Rarity = "Celestial", Description = "Carved from the astral plane." },
	{ Id = "Omniverse", Name = "Omniverse", Order = 24, Luck = 1e+17, Price = 90000000000000, Rebirths = 5, Rarity = "Cosmic", Description = "Every universe lands at once." },
	{ Id = "Infinity", Name = "Infinity", Order = 25, Luck = 1e+18, Price = 140000000000000, Rebirths = 5, Rarity = "Infinite", Description = "The die that cannot lose." },
}

Dice.ById = {}
for _, d in ipairs(Dice.List) do Dice.ById[d.Id] = d end

return Dice
