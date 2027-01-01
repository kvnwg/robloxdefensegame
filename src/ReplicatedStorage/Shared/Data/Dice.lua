-- Dice: permanent, bought with Coins (D17). Equip the best one.
-- Id, Name, Order, Luck (multiplier), Price (Coins), Rebirths (rebirths needed before you can buy it: each
-- rebirth unlocks the next group, the ceiling that makes a rebirth necessary), Rarity (Rarities tier Id, for
-- color), Description. Prices and Rebirths come from the balance model (tools/balance/apply.py).
local Dice = {}

Dice.List = {
	{ Id = "Wooden", Name = "Wooden", Order = 1, Luck = 1, Price = 0, Rebirths = 0, Rarity = "Common", Description = "The first die ever carved." },
	{ Id = "Stone", Name = "Stone", Order = 2, Luck = 2, Price = 500, Rebirths = 0, Rarity = "Common", Description = "Chipped from a riverbed boulder." },
	{ Id = "Iron", Name = "Iron", Order = 3, Luck = 5, Price = 1500, Rebirths = 0, Rarity = "Common", Description = "Heavy and reliable." },
	{ Id = "Gold", Name = "Gold", Order = 4, Luck = 12, Price = 5300, Rebirths = 0, Rarity = "Uncommon", Description = "Shiny and a little lucky." },
	{ Id = "Emerald", Name = "Emerald", Order = 5, Luck = 30, Price = 20000, Rebirths = 0, Rarity = "Uncommon", Description = "Green fortune." },
	{ Id = "Sapphire", Name = "Sapphire", Order = 6, Luck = 75, Price = 74000, Rebirths = 0, Rarity = "Uncommon", Description = "Cool blue odds." },
	{ Id = "Ruby", Name = "Ruby", Order = 7, Luck = 200, Price = 300000, Rebirths = 0, Rarity = "Rare", Description = "Burns hot with luck." },
	{ Id = "Amethyst", Name = "Amethyst", Order = 8, Luck = 500, Price = 1800000, Rebirths = 1, Rarity = "Rare", Description = "Purple and promising." },
	{ Id = "Obsidian", Name = "Obsidian", Order = 9, Luck = 1500, Price = 3500000, Rebirths = 1, Rarity = "Rare", Description = "Volcanic glass die." },
	{ Id = "Crystal", Name = "Crystal", Order = 10, Luck = 5000, Price = 7200000, Rebirths = 1, Rarity = "Rare", Description = "Refracts chance itself." },
	{ Id = "Platinum", Name = "Platinum", Order = 11, Luck = 20000, Price = 16000000, Rebirths = 1, Rarity = "Epic", Description = "Rare metal, rarer rolls." },
	{ Id = "Diamond", Name = "Diamond", Order = 12, Luck = 100000, Price = 24000000, Rebirths = 2, Rarity = "Epic", Description = "Unbreakable luck." },
	{ Id = "Starsteel", Name = "Starsteel", Order = 13, Luck = 500000, Price = 50000000, Rebirths = 2, Rarity = "Epic", Description = "Forged from fallen stars." },
	{ Id = "Moonstone", Name = "Moonstone", Order = 14, Luck = 3000000, Price = 150000000, Rebirths = 2, Rarity = "Legendary", Description = "Glows under any sky." },
	{ Id = "Sunfire", Name = "Sunfire", Order = 15, Luck = 20000000, Price = 460000000, Rebirths = 2, Rarity = "Legendary", Description = "A captured ember of the sun." },
	{ Id = "Aurora", Name = "Aurora", Order = 16, Luck = 150000000, Price = 690000000, Rebirths = 3, Rarity = "Legendary", Description = "Ribbons of light tumble inside." },
	{ Id = "Eclipse", Name = "Eclipse", Order = 17, Luck = 1200000000, Price = 1800000000, Rebirths = 3, Rarity = "Mythic", Description = "Day and night in one cube." },
	{ Id = "Nebula", Name = "Nebula", Order = 18, Luck = 10000000000, Price = 6500000000, Rebirths = 3, Rarity = "Mythic", Description = "A cloud of cosmic dust." },
	{ Id = "Quasar", Name = "Quasar", Order = 19, Luck = 100000000000, Price = 26000000000, Rebirths = 3, Rarity = "Mythic", Description = "Blazing core of distant power." },
	{ Id = "Pulsar", Name = "Pulsar", Order = 20, Luck = 1500000000000, Price = 180000000000, Rebirths = 4, Rarity = "Divine", Description = "Spins faster than thought." },
	{ Id = "Singularity", Name = "Singularity", Order = 21, Luck = 25000000000000, Price = 960000000000, Rebirths = 4, Rarity = "Divine", Description = "Collapses odds into a point." },
	{ Id = "Chrono", Name = "Chrono", Order = 22, Luck = 500000000000000, Price = 5800000000000, Rebirths = 4, Rarity = "Celestial", Description = "Rolls before you throw it." },
	{ Id = "Astral", Name = "Astral", Order = 23, Luck = 1e+16, Price = 35000000000000, Rebirths = 4, Rarity = "Celestial", Description = "Carved from the astral plane." },
	{ Id = "Omniverse", Name = "Omniverse", Order = 24, Luck = 1e+17, Price = 53000000000000, Rebirths = 5, Rarity = "Cosmic", Description = "Every universe lands at once." },
	{ Id = "Infinity", Name = "Infinity", Order = 25, Luck = 1e+18, Price = 80000000000000, Rebirths = 5, Rarity = "Infinite", Description = "The die that cannot lose." },
}

Dice.ById = {}
for _, d in ipairs(Dice.List) do Dice.ById[d.Id] = d end

-- The game with castles: some dice cost something else there (Data.CastleNumbers; balance model)
if require(script.Parent:WaitForChild("GameConfig")).Castle.On then
	for id, price in pairs(require(script.Parent:WaitForChild("CastleNumbers")).Prices) do Dice.ById[id].Price = price end
end

-- The die a new profile has equipped, and the one a rebirth puts you back to. User decision 2027-01-01 ("i thinik u
-- just gotta decrease their starting luck buddy"): Wooden, x1 Luck, because D1 skips what your Luck has passed, so on
-- the Iron die (x5, the start from 2026-12-18 until then) three of the five Common turrets never came. Stone and Iron
-- are the first two things worth saving for: their prices are set by hand (a new player's first run pays about 500
-- Coins by wave 4 and 2,500 by wave 10), not by the balance model, which reads all of this. So is Luck I's (400, more
-- than the 300 Coins a new player has: Data.UpgradeTree). Older saves keep the dice they have
-- (ProgressionService:EnsureStartDice).
Dice.Start = "Wooden"

-- The dice a new profile owns and a rebirth leaves you: the start die and every die below it by Order, so the shop
-- never offers a die weaker than yours (with Wooden: only Wooden). A new table each call: profiles never share one.
function Dice.StartOwned()
	local start = Dice.ById[Dice.Start]
	local top = start and start.Order or 1
	local owned = {}
	for _, d in ipairs(Dice.List) do
		if d.Order <= top then owned[d.Id] = true end
	end
	return owned
end

return Dice
