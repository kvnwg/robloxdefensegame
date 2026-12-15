-- RebirthStats: Rebirth Points and the stats they buy (Reference pass).
-- Each rebirth grants PointsPerRebirth points. Points buy levels in the stats below.
-- Points and stat levels are kept through rebirths. RebirthStatsReset refunds every spent point
-- (costs ResetCost Coins; 0 = free).
-- Effect of a stat = PerLevel * level. Kind "Percent" = +X% (multiplier 1 + PerLevel * level),
-- Kind "Flat" = +N.
-- Solo only (personal boost, D5): Luck, Damage, CoreHealth, MutationLuck, StartingCoins, Cash.
-- Ids are save keys: "Cash" is shown as Coins and "StartingCoins" as Wave Bonus since D17.
-- Where each applies: Luck -> LuckService:GetLuck, Cash (Coins) -> LuckService:CoinMultiplier,
-- Damage -> TurretService (turret shots), CoreHealth (player max health; id kept for saves) -> CombatService (solo),
-- MutationLuck -> RollService (mutation chance multiplier), StartingCoins (Wave Bonus) -> LuckService:WaveBonusMult.
local function C(r, g, b) return Color3.fromRGB(r, g, b) end

local RebirthStats = {}

RebirthStats.PointsPerRebirth = 1
RebirthStats.ResetCost = 0 -- Coins; 0 = free

-- Cost in points of level `nextLevel` = BaseCost + CostStep * (nextLevel - 1).
RebirthStats.List = {
	{ Id = "Luck", Name = "Luck", Kind = "Percent", PerLevel = 0.10, MaxLevel = 25, BaseCost = 1, CostStep = 0,
		Icon = "Luck", Colors = { C(70, 190, 80), C(30, 110, 45) },
		Description = "+10% Luck per level (solo)" },
	{ Id = "Cash", Name = "Coins", Kind = "Percent", PerLevel = 0.15, MaxLevel = 25, BaseCost = 1, CostStep = 0,
		Icon = "Coin", Colors = { C(214, 168, 40), C(130, 96, 20) },
		Description = "+15% Coins earned per level (solo)" },
	{ Id = "Damage", Name = "Damage", Kind = "Percent", PerLevel = 0.10, MaxLevel = 25, BaseCost = 1, CostStep = 0,
		Icon = "Damage", Colors = { C(214, 70, 64), C(120, 30, 34) },
		Description = "+10% turret damage per level (solo)" },
	{ Id = "CoreHealth", Name = "Health", Kind = "Percent", PerLevel = 0.10, MaxLevel = 20, BaseCost = 1, CostStep = 0,
		Icon = "Heart", Colors = { C(222, 92, 150), C(130, 40, 86) },
		Description = "+10% max health per level (solo)" },
	{ Id = "MutationLuck", Name = "Mutation Luck", Kind = "Percent", PerLevel = 0.10, MaxLevel = 20, BaseCost = 1, CostStep = 0,
		Icon = "Mutation", Colors = { C(150, 84, 230), C(80, 36, 140) },
		Description = "+10% mutation chance per level (solo)" },
	{ Id = "StartingCoins", Name = "Wave Bonus", Kind = "Percent", PerLevel = 0.10, MaxLevel = 20, BaseCost = 1, CostStep = 0,
		Icon = "Coin", Colors = { C(40, 186, 176), C(18, 100, 104) },
		Description = "+10% Coins for every wave you clear per level (solo)" },
}

RebirthStats.ById = {}
for i, s in ipairs(RebirthStats.List) do
	s.Order = i
	RebirthStats.ById[s.Id] = s
end

function RebirthStats.CostFor(id, nextLevel)
	local s = RebirthStats.ById[id]
	if not s then return math.huge end
	return s.BaseCost + s.CostStep * (nextLevel - 1)
end

-- Raw effect for a level (0.3 = +30% for Percent stats, 300 = +300 for Flat).
function RebirthStats.Effect(id, level)
	local s = RebirthStats.ById[id]
	return s and s.PerLevel * (level or 0) or 0
end

-- "+30%" / "+300"
function RebirthStats.EffectText(id, level)
	local s = RebirthStats.ById[id]
	if not s then return "" end
	local v = RebirthStats.Effect(id, level)
	if s.Kind == "Percent" then
		return ("+%d%%"):format(math.floor(v * 100 + 0.5))
	end
	return ("+%d"):format(math.floor(v + 0.5))
end

-- UI tuning (RebirthPanel / RebirthStatsPanel)
RebirthStats.UI = {
	-- UI theme pass (Data.UI.Theme): charcoal window, red header (PanelKit.header), near-black boxes
	HeaderColor = Color3.fromHex("E4344A"),
	HeaderTextColor = Color3.fromHex("FFFFFF"),
	PanelColor = Color3.fromHex("2B2B30"),
	BoxColor = Color3.fromHex("1C1C21"),
	BoxStroke = Color3.fromHex("0E0E11"),
	Green = Color3.fromHex("3FD154"),
	GreenDark = Color3.fromHex("16712A"),
	Disabled = Color3.fromHex("5C5C68"),
	Yellow = Color3.fromHex("FFC21A"),
	BadgeRed = Color3.fromHex("EE3A3F"),
	SuccessSeconds = 3,                  -- "Rebirth successful!" line
	ConfirmSeconds = 3,                  -- tap-twice confirm window
	TickSeconds = 0.9,                   -- multiplier tick-up after a rebirth
	Particles = 26,                      -- celebration confetti count
	FlashSeconds = 0.5,
	RowPopScale = 1.06,
}

return RebirthStats
