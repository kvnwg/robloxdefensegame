-- UpgradeTree: the permanent hex upgrade tree bought with Coins (Reference pass; Coins since D17).
-- The tree grows from a central "Start" hex. Each branch is one stat; each hex is one tier
-- ("Luck I", "Luck II", ...) and adds its Value to the branch total.
-- Profile: data.Upgrades[branchId] = number of hexes owned in that branch (hexes are bought in order).
--
-- Branch fields:
--   Id, Name (hex label prefix), Icon (Data.Icons key) or Emoji, Kind (how Value is shown and used),
--   Stat (short word for the tooltip), From = { Branch, Index } (the hex it grows out of; nil = Start),
--   Legacy = { PerLevel, Cap } (old 50-level tree: used once to convert old saves and to read
--   Worlds.<w>.CoopPreset.UpgradeLevels, which are still written in old levels),
--   Hexes = { { Q, R, Value, Cost } ... } in buy order. Q, R = axial coordinates (flat-top hexes,
--   Start = 0, 0; neighbours differ by (1,0) (1,-1) (0,-1) (-1,0) (-1,1) (0,1)).
-- Kinds: "Pct" (+Value*100 %), "Slots", "Coins", "Studs", "Faster" (roll time -Value*100 %).
-- Effects (solo only; co-op uses the world's CoopPreset, D5):
--   Luck x(1+total), Money ("Coins"): Coins earned x(1+total), RollSpeed: reveal time x max(MinMultiplier, 1-total),
--   Storage: +slots, StartingCoins ("Wave Bonus", D17): wave clear Coins x(1+total), TurretDamage: turret damage x(1+total),
--   CoreHealth: player max health x(1+total) (id kept for saves), SellValue: bag sell Coins x(1+total),
--   WalkSpeed: +studs/s walk and sprint, Fortune: mutation chance x(1+total).
local UpgradeTree = {}

UpgradeTree.Version = 2 -- profile data.UpgradeTreeVersion after the one-time conversion of old levels

UpgradeTree.List = {
	{ Id = "Luck", Name = "Luck", Icon = "Luck", Kind = "Pct", Stat = "Luck",
		Description = "More Luck on every roll",
		Legacy = { PerLevel = 0.20 },
		Hexes = {
			{ Q = 1, R = -1,  Value = 0.20, Cost = 150 },
			{ Q = 1, R = -2,  Value = 0.20, Cost = 800 },
			{ Q = 2, R = -3,  Value = 0.30, Cost = 4000 },
			{ Q = 2, R = -4,  Value = 0.30, Cost = 20000 },
			{ Q = 2, R = -5,  Value = 0.40, Cost = 100000 },
			{ Q = 3, R = -6,  Value = 0.50, Cost = 600000 },
			{ Q = 3, R = -7,  Value = 0.60, Cost = 4e6 },
			{ Q = 3, R = -8,  Value = 0.80, Cost = 30e6 },
			{ Q = 4, R = -9,  Value = 1.00, Cost = 250e6 },
			{ Q = 4, R = -10, Value = 1.20, Cost = 2.5e9 },
		} },
	{ Id = "RollSpeed", Name = "Roll Speed", Icon = "Auto", Kind = "Faster", Stat = "roll time",
		Description = "Faster rolls", MinMultiplier = 0.3,
		Legacy = { PerLevel = 0.08, Cap = 0.7 },
		Hexes = {
			{ Q = 1, R = 0,  Value = 0.08, Cost = 80 },
			{ Q = 2, R = -1, Value = 0.08, Cost = 600 },
			{ Q = 3, R = -1, Value = 0.10, Cost = 3000 },
			{ Q = 4, R = -2, Value = 0.10, Cost = 20000 },
			{ Q = 5, R = -2, Value = 0.12, Cost = 120000 },
			{ Q = 6, R = -3, Value = 0.12, Cost = 800000 },
		} },
	{ Id = "Fortune", Name = "Fortune", Icon = "Mutation", Kind = "Pct", Stat = "mutation chance",
		Description = "Mutations show up more often", From = { Branch = "Luck", Index = 10 },
		Hexes = {
			{ Q = 5, R = -11, Value = 0.15, Cost = 5e9 },
			{ Q = 6, R = -11, Value = 0.15, Cost = 50e9 },
			{ Q = 7, R = -12, Value = 0.20, Cost = 500e9 },
		} },
	{ Id = "Money", Name = "Coins", Icon = "Coin", Kind = "Pct", Stat = "Coins earned",
		Description = "More Coins from everything you defeat and clear",
		Legacy = { PerLevel = 0.25 },
		Hexes = {
			{ Q = 0,  R = -1, Value = 0.25, Cost = 200 },
			{ Q = 0,  R = -2, Value = 0.25, Cost = 1200 },
			{ Q = -1, R = -2, Value = 0.25, Cost = 6000 },
			{ Q = -1, R = -3, Value = 0.50, Cost = 35000 },
			{ Q = -2, R = -3, Value = 0.50, Cost = 200000 },
			{ Q = -2, R = -4, Value = 0.75, Cost = 1.5e6 },
			{ Q = -3, R = -4, Value = 1.00, Cost = 12e6 },
			{ Q = -3, R = -5, Value = 1.50, Cost = 120e6 },
		} },
	-- id kept for saves: this was "Start Coins" until Coins became permanent (D17)
	{ Id = "StartingCoins", Name = "Wave Bonus", Icon = "Coin", Kind = "Pct", Stat = "wave clear Coins",
		Description = "More Coins for every wave you clear", From = { Branch = "Money", Index = 2 },
		Hexes = {
			{ Q = 1, R = -3,  Value = 0.20, Cost = 100 },
			{ Q = 1, R = -4,  Value = 0.20, Cost = 600 },
			{ Q = 1, R = -5,  Value = 0.30, Cost = 3000 },
			{ Q = 1, R = -6,  Value = 0.30, Cost = 18000 },
			{ Q = 1, R = -7,  Value = 0.40, Cost = 110000 },
			{ Q = 1, R = -8,  Value = 0.50, Cost = 700000 },
			{ Q = 1, R = -9,  Value = 0.60, Cost = 5e6 },
			{ Q = 1, R = -10, Value = 0.80, Cost = 40e6 },
		} },
	{ Id = "SellValue", Name = "Sell", Icon = "Sell", Kind = "Pct", Stat = "sell Coins",
		Description = "More Coins when you sell items", From = { Branch = "Money", Index = 1 },
		Hexes = {
			{ Q = -1, R = -1, Value = 0.10, Cost = 150 },
			{ Q = -2, R = 0,  Value = 0.10, Cost = 900 },
			{ Q = -3, R = 0,  Value = 0.15, Cost = 6000 },
			{ Q = -4, R = 1,  Value = 0.15, Cost = 40000 },
			{ Q = -5, R = 1,  Value = 0.20, Cost = 300000 },
			{ Q = -6, R = 2,  Value = 0.30, Cost = 2.5e6 },
		} },
	{ Id = "Storage", Name = "Storage", Icon = "Bag", Kind = "Slots", Stat = "bag slots",
		Description = "More bag slots",
		Legacy = { PerLevel = 5 },
		Hexes = {
			{ Q = -1, R = 0, Value = 5,  Cost = 150 },
			{ Q = -2, R = 1, Value = 5,  Cost = 900 },
			{ Q = -2, R = 2, Value = 5,  Cost = 5000 },
			{ Q = -3, R = 3, Value = 10, Cost = 30000 },
			{ Q = -3, R = 4, Value = 10, Cost = 200000 },
			{ Q = -4, R = 5, Value = 10, Cost = 1.5e6 },
			{ Q = -4, R = 6, Value = 15, Cost = 12e6 },
			{ Q = -5, R = 7, Value = 20, Cost = 100e6 },
		} },
	{ Id = "WalkSpeed", Name = "Walkspeed", Emoji = "👟", Kind = "Studs", Stat = "walk speed",
		Description = "Walk and sprint faster",
		Hexes = {
			{ Q = -1, R = 1, Value = 1, Cost = 300 },
			{ Q = -1, R = 2, Value = 1, Cost = 2500 },
			{ Q = -2, R = 3, Value = 1, Cost = 20000 },
			{ Q = -2, R = 4, Value = 1, Cost = 180000 },
			{ Q = -3, R = 5, Value = 2, Cost = 1.6e6 },
		} },
	{ Id = "TurretDamage", Name = "Damage", Icon = "Damage", Kind = "Pct", Stat = "turret damage",
		Description = "Your turrets hit harder",
		Hexes = {
			{ Q = 0, R = 1, Value = 0.10, Cost = 250 },
			{ Q = 0, R = 2, Value = 0.10, Cost = 1500 },
			{ Q = 0, R = 3, Value = 0.15, Cost = 8000 },
			{ Q = 1, R = 3, Value = 0.15, Cost = 45000 },
			{ Q = 1, R = 4, Value = 0.20, Cost = 250000 },
			{ Q = 1, R = 5, Value = 0.20, Cost = 1.5e6 },
			{ Q = 2, R = 5, Value = 0.25, Cost = 10e6 },
			{ Q = 2, R = 6, Value = 0.30, Cost = 75e6 },
			{ Q = 2, R = 7, Value = 0.40, Cost = 600e6 },
			{ Q = 3, R = 7, Value = 0.50, Cost = 5e9 },
		} },
	{ Id = "CoreHealth", Name = "Health", Icon = "Heart", Kind = "Pct", Stat = "max health",
		Description = "You have more max health", From = { Branch = "TurretDamage", Index = 1 },
		Hexes = {
			{ Q = 1, R = 1, Value = 0.10, Cost = 200 },
			{ Q = 2, R = 1, Value = 0.10, Cost = 1200 },
			{ Q = 2, R = 2, Value = 0.15, Cost = 7000 },
			{ Q = 3, R = 2, Value = 0.15, Cost = 40000 },
			{ Q = 4, R = 2, Value = 0.20, Cost = 250000 },
			{ Q = 4, R = 3, Value = 0.25, Cost = 1.8e6 },
			{ Q = 5, R = 3, Value = 0.30, Cost = 15e6 },
			{ Q = 6, R = 3, Value = 0.40, Cost = 120e6 },
		} },
}

-- Panel look and controls (UpgradesPanel).
UpgradeTree.UI = {
	HexSize = 64,          -- circumradius in px at zoom 1
	HexGap = 3,            -- px between neighbouring hexes
	ZoomMin = 0.45, ZoomMax = 1.6, ZoomStart = 0.85, WheelStep = 0.12,
	Inertia = 0.9,         -- velocity kept per 1/60 s after a drag
	PanMargin = 140,       -- px the map may be dragged past its edge
	LockedPreview = 2,     -- "?" hexes shown past the next buyable hex of each branch
	BlurSize = 14, DimTransparency = 0.45,
	PulseSeconds = 1.1,    -- affordable price pulse
	Colors = {
		Outline = Color3.fromRGB(8, 12, 28),
		BoughtRim = { Color3.fromRGB(240, 253, 255), Color3.fromRGB(120, 222, 255) },
		BoughtFill = { Color3.fromRGB(70, 196, 255), Color3.fromRGB(12, 118, 236) },
		BoughtInner = { Color3.fromRGB(120, 218, 255), Color3.fromRGB(36, 152, 246) },
		NextRim = Color3.fromRGB(112, 116, 128),
		NextFill = { Color3.fromRGB(72, 76, 86), Color3.fromRGB(40, 43, 50) },
		LockedRim = Color3.fromRGB(70, 72, 82),
		LockedFill = { Color3.fromRGB(46, 48, 56), Color3.fromRGB(26, 27, 32) },
		StartRim = { Color3.fromRGB(255, 236, 170), Color3.fromHex("FFC53D") },
		StartFill = { Color3.fromHex("FFC53D"), Color3.fromHex("B9780F") },
		PriceOk = Color3.fromRGB(110, 240, 120),
		PriceNo = Color3.fromRGB(255, 92, 92),
		Close = Color3.fromHex("E3242B"),
	},
}

UpgradeTree.ById = {}
for _, b in ipairs(UpgradeTree.List) do
	UpgradeTree.ById[b.Id] = b
	b.MaxLevel = #b.Hexes -- kept for older callers
	local sum, totals = 0, { [0] = 0 }
	for i, h in ipairs(b.Hexes) do
		sum += h.Value
		totals[i] = sum
	end
	b.Totals = totals
end

-- Branch total after owning `count` hexes.
function UpgradeTree.Total(branchId, count)
	local b = UpgradeTree.ById[branchId]
	if not b then return 0 end
	count = math.clamp(math.floor(tonumber(count) or 0), 0, #b.Hexes)
	return b.Totals[count]
end

-- Coin cost of hex number `level` of a branch (level 1 = first hex).
function UpgradeTree.CostFor(branchId, level)
	local b = UpgradeTree.ById[branchId]
	local h = b and b.Hexes[level]
	return h and h.Cost or math.huge
end

local ROMAN = { { 10, "X" }, { 9, "IX" }, { 5, "V" }, { 4, "IV" }, { 1, "I" } }
function UpgradeTree.Roman(n)
	n = math.floor(tonumber(n) or 0)
	local s = ""
	for _, p in ipairs(ROMAN) do
		while n >= p[1] do s ..= p[2]; n -= p[1] end
	end
	return s
end

function UpgradeTree.HexName(branchId, level)
	local b = UpgradeTree.ById[branchId]
	return (b and b.Name or "?") .. " " .. UpgradeTree.Roman(level)
end

-- Can hex number owned+1 of this branch be bought with these upgrades? Returns ok, reason.
function UpgradeTree.CanBuy(upgrades, branchId)
	local b = UpgradeTree.ById[branchId]
	if not b then return false, "Unknown upgrade" end
	upgrades = upgrades or {}
	local owned = upgrades[branchId] or 0
	if owned >= #b.Hexes then return false, "Max level" end
	if owned == 0 and b.From and (upgrades[b.From.Branch] or 0) < b.From.Index then
		return false, "Unlock " .. UpgradeTree.HexName(b.From.Branch, b.From.Index) .. " first"
	end
	return true
end

-- Old 50-level tree -> hex count with the same or a smaller total (rounding down).
function UpgradeTree.HexesFromLegacy(branchId, oldLevel)
	local b = UpgradeTree.ById[branchId]
	if not b or not b.Legacy then return 0 end
	local value = b.Legacy.PerLevel * math.max(0, tonumber(oldLevel) or 0)
	if b.Legacy.Cap then value = math.min(value, b.Legacy.Cap) end
	local n = 0
	for i = 1, #b.Hexes do
		if b.Totals[i] <= value + 1e-9 then n = i else break end
	end
	return n
end

-- "+20%", "+5", "-8%" ... for a Value (or total) of a branch.
function UpgradeTree.FormatValue(branchId, v)
	local b = UpgradeTree.ById[branchId]
	local kind = b and b.Kind
	if kind == "Pct" then return ("+%d%%"):format(math.floor(v * 100 + 0.5)) end
	if kind == "Faster" then return ("-%d%%"):format(math.floor(v * 100 + 0.5)) end
	return ("+%d"):format(math.floor(v + 0.5))
end

-- Axial (flat-top) -> pixel offset for circumradius `size`.
function UpgradeTree.ToPixel(q, r, size)
	return size * 1.5 * q, size * math.sqrt(3) * (r + q / 2)
end

local DIRS = { { 1, 0 }, { 1, -1 }, { 0, -1 }, { -1, 0 }, { -1, 1 }, { 0, 1 } }
local function adjacent(a, b)
	for _, d in ipairs(DIRS) do
		if a.Q + d[1] == b.Q and a.R + d[2] == b.R then return true end
	end
	return false
end

-- Layout check: unique coordinates, Start free, each hex touches the one before it, prices rise.
-- Returns a list of problems (empty = fine). Runs once on require.
function UpgradeTree.Validate()
	local problems, used = {}, { ["0,0"] = "Start" }
	for _, b in ipairs(UpgradeTree.List) do
		local prev = { Q = 0, R = 0 }
		if b.From then
			local p = UpgradeTree.ById[b.From.Branch]
			prev = p and p.Hexes[b.From.Index]
			if not prev then
				table.insert(problems, b.Id .. ": bad From")
				prev = { Q = 0, R = 0 }
			end
		end
		for i, h in ipairs(b.Hexes) do
			local key = h.Q .. "," .. h.R
			if used[key] then table.insert(problems, ("%s %d shares %s with %s"):format(b.Id, i, key, used[key])) end
			used[key] = b.Id .. " " .. i
			if not adjacent(prev, h) then table.insert(problems, ("%s %d is not next to the hex before it"):format(b.Id, i)) end
			if i > 1 and h.Cost <= b.Hexes[i - 1].Cost then table.insert(problems, ("%s %d costs less than the hex before it"):format(b.Id, i)) end
			prev = h
		end
	end
	return problems
end

do
	local problems = UpgradeTree.Validate()
	if #problems > 0 then warn("[UpgradeTree] layout problems:\n" .. table.concat(problems, "\n")) end
end

return UpgradeTree
