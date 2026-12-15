-- RunUpgrades: the RUN SHOP (D12, user request 2026-12-14; one currency since D17).
-- Everything here is bought with Coins and lasts for the current run only (kept in solo checkpoints, gone when the
-- run ends); the upgrade tree is the permanent counterpart. Prices grow with the world
-- (x GameConfig.Coins.WorldMultiplier^(world-1)), like Coin income.
-- Co-op: levels are shared by the whole run; whoever buys at the base shop pays from their own Coins.
--
-- Fields: Id (kept stable for checkpoints), Name, Group (RunUpgrades.Groups), Icon (Data.Icons key), Description,
-- Kind ("Pct" = +PerLevel x 100 %, "Count" = +PerLevel; Plural for counts above 1), PerLevel, MaxLevel, BaseCost, CostGrowth (per level).
-- Instant = true: a one-off action with no levels; its cost grows with the wave (BaseCost x CostGrowth^(wave-1)).
-- (RollDiscount was removed when rolls became free, 2026-12-13.)
local GameConfig = require(script.Parent.GameConfig)

local RunUpgrades = {}

RunUpgrades.Groups = {
	{ Id = "Turrets", Name = "Turrets", Color = Color3.fromRGB(255, 120, 60) },
	{ Id = "Defense", Name = "Defense", Color = Color3.fromRGB(236, 64, 80) },
	{ Id = "Build", Name = "Build", Color = Color3.fromRGB(60, 140, 235) },
	{ Id = "Fortune", Name = "Fortune", Color = Color3.fromRGB(70, 205, 90) },
}

RunUpgrades.List = {
	-- Turrets: more power from what you have placed
	{ Id = "TurretDamage",   Name = "Hot Ammo",      Group = "Turrets", Icon = "Damage",   Kind = "Pct",   Description = "turret damage",
		PerLevel = 0.10, MaxLevel = 25, BaseCost = 350,  CostGrowth = 1.75 },
	{ Id = "TurretFireRate", Name = "Rapid Fire",    Group = "Turrets", Icon = "FireRate", Kind = "Pct",   Description = "turret fire rate",
		PerLevel = 0.06, MaxLevel = 20, BaseCost = 450,  CostGrowth = 1.8 },
	{ Id = "TurretRange",    Name = "Long Barrels",  Group = "Turrets", Icon = "Range",    Kind = "Pct",   Description = "turret range",
		PerLevel = 0.05, MaxLevel = 10, BaseCost = 250,  CostGrowth = 1.9 },
	-- Defense: stay alive
	{ Id = "CoreHealth",     Name = "Vitality",      Group = "Defense", Icon = "Heart",    Kind = "Pct",   Description = "max health (everyone)",
		PerLevel = 0.20, MaxLevel = 15, BaseCost = 250,  CostGrowth = 1.8 },
	{ Id = "Repair",         Name = "Field Repair",  Group = "Defense", Icon = "Core",     Instant = true, Description = "Fix every placed turret and structure to full health",
		BaseCost = 150, CostGrowth = 1.045 },
	-- Build: more things on the field this run (on top of the rebirth caps)
	{ Id = "TurretSlot",     Name = "Extra Turret",  Group = "Build",   Icon = "Turret",   Kind = "Count", Description = "turret you can place", Plural = "turrets you can place",
		PerLevel = 1, MaxLevel = 2, BaseCost = 2000, CostGrowth = 4 },
	{ Id = "WallSlot",       Name = "Extra Wall",    Group = "Build",   Icon = "Build",    Kind = "Count", Description = "wall or room you can place", Plural = "walls or rooms you can place",
		PerLevel = 1, MaxLevel = 3, BaseCost = 1000, CostGrowth = 3 },
	-- Fortune: better rolls and more Coins
	{ Id = "RunLuck",        Name = "Fortune Boost", Group = "Fortune", Icon = "Luck",     Kind = "Pct",   Description = "Luck",
		PerLevel = 0.10, MaxLevel = 20, BaseCost = 300,  CostGrowth = 1.9 },
	{ Id = "CoinGain",       Name = "Coin Magnet",   Group = "Fortune", Icon = "Coin",     Kind = "Pct",   Description = "Coins earned",
		PerLevel = 0.10, MaxLevel = 20, BaseCost = 200,  CostGrowth = 1.85 },
}

RunUpgrades.ById = {}
for _, u in ipairs(RunUpgrades.List) do RunUpgrades.ById[u.Id] = u end

-- Coin cost to buy `level` of an upgrade (level 1 = first purchase) in world number `worldOrder`.
-- Instant upgrades cost more each wave.
function RunUpgrades.CostFor(id, level, wave, worldOrder)
	local u = RunUpgrades.ById[id]
	if not u then return math.huge end
	local worldScale = (GameConfig.Coins.WorldMultiplier or 1) ^ (math.max(1, tonumber(worldOrder) or 1) - 1)
	if u.Instant then
		return math.floor(u.BaseCost * u.CostGrowth ^ (math.max(1, tonumber(wave) or 1) - 1) * worldScale)
	end
	return math.floor(u.BaseCost * u.CostGrowth ^ (level - 1) * worldScale)
end

-- Effect text for a level: "+30% turret damage", "+2 turrets you can place".
function RunUpgrades.EffectText(id, level)
	local u = RunUpgrades.ById[id]
	if not u or u.Instant then return u and u.Description or "" end
	local v = (u.PerLevel or 0) * (level or 0)
	if u.Kind == "Count" then
		return ("+%d %s"):format(v, v == 1 and u.Description or (u.Plural or u.Description))
	end
	return ("+%d%% %s"):format(math.floor(v * 100 + 0.5), u.Description)
end

return RunUpgrades
