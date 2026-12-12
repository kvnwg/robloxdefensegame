-- UpgradeTree: permanent upgrades bought with Cash.
-- Id, Name, Description, PerLevel (effect per level, see Kind), MaxLevel, BaseCost, CostGrowth.
-- Kind: "LuckPct" (+PerLevel Luck, additive), "CashPct", "RollSpeed" (animation duration
-- multiplier drops by PerLevel each level, never below MinMultiplier),
-- "Slots" (+PerLevel inventory slots), "Coins" (+PerLevel starting Coins).
local UpgradeTree = {}

UpgradeTree.List = {
	{ Id = "Luck",          Name = "Lucky Charm",    Description = "+20% Luck per level",           Kind = "LuckPct",   PerLevel = 0.20, MaxLevel = 50, BaseCost = 100, CostGrowth = 1.6 },
	{ Id = "Money",         Name = "Deep Pockets",   Description = "+25% Cash earned per level",    Kind = "CashPct",   PerLevel = 0.25, MaxLevel = 40, BaseCost = 150, CostGrowth = 1.6 },
	{ Id = "RollSpeed",     Name = "Quick Hands",    Description = "Roll animation 8% faster per level", Kind = "RollSpeed", PerLevel = 0.08, MaxLevel = 8, BaseCost = 200, CostGrowth = 1.9, MinMultiplier = 0.3 },
	{ Id = "Storage",       Name = "Bigger Backpack",Description = "+5 inventory slots per level",  Kind = "Slots",     PerLevel = 5,    MaxLevel = 20, BaseCost = 120, CostGrowth = 1.5 },
	{ Id = "StartingCoins", Name = "Seed Money",     Description = "+100 starting Coins per run per level", Kind = "Coins", PerLevel = 100, MaxLevel = 30, BaseCost = 100, CostGrowth = 1.5 },
}

UpgradeTree.ById = {}
for _, n in ipairs(UpgradeTree.List) do UpgradeTree.ById[n.Id] = n end

-- Cost (Cash) to buy `level` of a node (level 1 = first purchase).
function UpgradeTree.CostFor(nodeId, level)
	local n = UpgradeTree.ById[nodeId]
	if not n then return math.huge end
	return math.floor(n.BaseCost * n.CostGrowth ^ (level - 1))
end

return UpgradeTree
