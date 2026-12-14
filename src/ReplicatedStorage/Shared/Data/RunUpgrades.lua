-- RunUpgrades: per-run upgrades bought with Coins (co-op: from the shared pile). Reset each run.
-- Id, Name, Description, PerLevel, MaxLevel, BaseCost, CostGrowth.
-- (RollDiscount was removed when rolls became free, 2026-12-13.)
local RunUpgrades = {}

RunUpgrades.List = {
	{ Id = "RunLuck",        Name = "Fortune Boost",   Description = "+10% Luck per level",            PerLevel = 0.10, MaxLevel = 20, BaseCost = 500,  CostGrowth = 1.9 },
	{ Id = "CoreHealth",     Name = "Vitality",        Description = "+20% max health per level (everyone)", PerLevel = 0.20, MaxLevel = 15, BaseCost = 400,  CostGrowth = 1.8 },
	{ Id = "TurretDamage",   Name = "Hot Ammo",        Description = "+10% turret damage per level",   PerLevel = 0.10, MaxLevel = 25, BaseCost = 600,  CostGrowth = 1.8 },
	{ Id = "CoinGain",       Name = "Coin Magnet",     Description = "+10% Coins earned per level",    PerLevel = 0.10, MaxLevel = 20, BaseCost = 450,  CostGrowth = 1.85 },
}

RunUpgrades.ById = {}
for _, u in ipairs(RunUpgrades.List) do RunUpgrades.ById[u.Id] = u end

-- Coin cost to buy `level` of an upgrade (level 1 = first purchase).
function RunUpgrades.CostFor(id, level)
	local u = RunUpgrades.ById[id]
	if not u then return math.huge end
	return math.floor(u.BaseCost * u.CostGrowth ^ (level - 1))
end

return RunUpgrades
