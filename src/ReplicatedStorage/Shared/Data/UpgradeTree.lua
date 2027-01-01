-- UpgradeTree: the permanent hex upgrade tree bought with Coins (Reference pass; Coins since D17).
-- The tree grows from a central "Start" hex. Each branch is one stat; each hex is one tier
-- ("Luck I", "Luck II", ...) and adds its Value to the branch total.
-- Profile: data.Upgrades[branchId] = number of hexes owned in that branch (hexes are bought in order).
--
-- Branch fields:
--   Id, Name (shown on the hex; the card adds the tier: "Luck III"), Icon (Data.Icons key), Kind (how Value is shown and used),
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
--   WalkSpeed: +studs/s walk and sprint, Fortune: mutation chance x(1+total),
--   Magnet: +studs to the radius that picks up your gold on the ground (Data.CoinDrops.PickupRadius + total; D21).
local UpgradeTree = {}

UpgradeTree.Version = 2 -- profile data.UpgradeTreeVersion after the one-time conversion of old levels

UpgradeTree.List = {
	-- 3x stronger since 2026-12-17 (user: "luck upgrades should be 3x stronger"): +60% ... +360% a hex, x17.5 Luck with all
	-- ten (was +20% ... +120%, x6.5). Legacy.PerLevel tripled with them, so old saves still convert to the same hexes.
	-- The balance model reads these values (tools/balance, D20): re-run it after a change here.
	-- Luck I costs more than the 300 Coins a new player has (150 until 2027-01-01), so the First Round Buff is rolled at
	-- x1 Luck, where the Common turrets come up (Data.Dice.Start).
	{ Id = "Luck", Name = "Luck", Icon = "Luck", Kind = "Pct", Stat = "Luck",
		Description = "More Luck on every roll",
		Legacy = { PerLevel = 0.60 },
		Hexes = {
			{ Q = 1, R = -1,  Value = 0.60, Cost = 400 },
			{ Q = 1, R = -2,  Value = 0.60, Cost = 800 },
			{ Q = 2, R = -3,  Value = 0.90, Cost = 4000 },
			{ Q = 2, R = -4,  Value = 0.90, Cost = 20000 },
			{ Q = 2, R = -5,  Value = 1.20, Cost = 100000 },
			{ Q = 3, R = -6,  Value = 1.50, Cost = 600000 },
			{ Q = 3, R = -7,  Value = 1.80, Cost = 4e6 },
			{ Q = 3, R = -8,  Value = 2.40, Cost = 30e6 },
			{ Q = 4, R = -9,  Value = 3.00, Cost = 250e6 },
			{ Q = 4, R = -10, Value = 3.60, Cost = 2.5e9 },
		} },
	{ Id = "RollSpeed", Name = "Roll Speed", Icon = "Auto", Kind = "Faster", Stat = "roll time",
		Description = "Faster rolls", MinMultiplier = 0.3,
		Legacy = { PerLevel = 0.08, Cap = 0.7 },
		Hexes = {
			{ Q = 1, R = 0,  Value = 0.08, Cost = 80 },
			{ Q = 2, R = -1, Value = 0.08, Cost = 300 },
			{ Q = 3, R = -1, Value = 0.10, Cost = 2000 },
			{ Q = 4, R = -2, Value = 0.10, Cost = 12000 },
			{ Q = 5, R = -2, Value = 0.12, Cost = 80000 },
			{ Q = 6, R = -3, Value = 0.12, Cost = 600000 },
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
	-- Magnet (user 2026-12-16: "add upgrade for magnet - which is the pick up area for coins"): each hex widens the
	-- radius that picks up your gold (CoinDropService). From 9 studs to 18, 27, 36, 48, 60 and 72 (user 2026-12-17,
	-- "magnet upgrades should be 3 x stronger": each hex adds 3x what it did, was 12, 15, 18, 22, 26, 30). Solo only (D5).
	{ Id = "Magnet", Name = "Magnet", Icon = "Magnet", Kind = "Studs", Stat = "studs pickup range",
		Description = "Pick up gold from farther away", From = { Branch = "SellValue", Index = 1 },
		Hexes = {
			{ Q = -2, R = -1, Value = 9, Cost = 150 },
			{ Q = -3, R = -1, Value = 9, Cost = 1000 },
			{ Q = -4, R = -1, Value = 9, Cost = 7000 },
			{ Q = -5, R = -1, Value = 12, Cost = 45000 },
			{ Q = -6, R = -1, Value = 12, Cost = 300000 },
			{ Q = -7, R = -1, Value = 12, Cost = 2e6 },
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
	-- Walkspeed: studs/s added to walking and sprinting (MovementService, SprintController). +3, +3, +3, +3, +6: +18 in
	-- all (user 2026-12-17, "magnet upgrades should be 3 x stronger, same with speed upgrades"; was +1, +1, +1, +1, +2).
	{ Id = "WalkSpeed", Name = "Walkspeed", Icon = "Speed", Kind = "Studs", Stat = "walk speed",
		Description = "Walk and sprint faster",
		Hexes = {
			{ Q = -1, R = 1, Value = 3, Cost = 300 },
			{ Q = -1, R = 2, Value = 3, Cost = 2500 },
			{ Q = -2, R = 3, Value = 3, Cost = 20000 },
			{ Q = -2, R = 4, Value = 3, Cost = 180000 },
			{ Q = -3, R = 5, Value = 6, Cost = 1.6e6 },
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

-- Panel look and controls (UpgradesPanel). Sizes are px at zoom 1 (the tree) or at HUD scale 1 (bar, card, CLOSE).
UpgradeTree.UI = {
	HexSize = 64,          -- circumradius in px at zoom 1
	HexGap = 3,            -- px between neighbouring hexes
	ZoomMin = 0.45, ZoomMax = 1.6, WheelStep = 0.12,
	-- the view on opening: the tree is fitted into the free area (between the Coins bar and CLOSE, Margin px in from
	-- every side) and centred. Zoom stays within Min..Max (TouchMin on phones and tablets) so hex text stays readable;
	-- when the whole tree doesn't fit, the hexes you can buy next are centred instead (drag to see the rest).
	Fit = { Min = 0.8, TouchMin = 0.85, Max = 1.15, Margin = 16 },
	-- a dark band behind the Coins bar and the hint, fading out Fade px (HUD scale) below the hint: a hex dragged up
	-- passes under it instead of printing its name through the hint (review 2026-12-17). Transparency at the top, at
	-- the hint's bottom edge (Edge), and 1 at the end of the fade.
	TopScrim = { Top = 0.2, Edge = 0.3, Fade = 36 },
	-- the same band under CLOSE, so the tree's bottom hexes pass under it too (Bottom = at the screen's bottom edge,
	-- Edge = at CLOSE's top)
	BottomScrim = { Bottom = 0.2, Edge = 0.3, Fade = 36 },
	-- dragging (user 2026-12-16: "i should be able to drag the upgrade screen to move it"): a press that moves less
	-- than TapSlop px is a tap. A fling glides on (Inertia = speed kept per 1/60 s, at most GlideMax px/s, stops under
	-- GlideStop px/s). The tree can't be dragged more than PanSlack px past the free area's edges.
	TapSlop = { Mouse = 6, Touch = 12 },
	Inertia = 0.92, GlideMax = 2600, GlideStop = 12,
	PanSlack = 80,
	StickSpeed = 900,      -- gamepad sticks pan this many px a second at full tilt
	TriggerZoom = 1.4,     -- gamepad triggers zoom this much a second
	PanEase = 14,          -- how fast the tree slides when it makes room for the card (higher = faster)
	RoomDelay = 0.4,       -- s after a tap before the tree slides out from under the card (never mid double click)
	-- buying: one request at a time, BuyGap s apart (the server takes one shop request per 0.2 s); a "Slow down"
	-- answer is tried again up to BuyRetries times. A tap on a hex shows it; a tap on the shown hex buys it.
	BuyGap = 0.25, BuyRetries = 3,
	LockedPreview = 2,     -- "?" hexes shown past the next buyable hex of each branch
	BlurSize = 14, DimTransparency = 0.45,
	PulseSeconds = 1.1,    -- affordable price pulse
	-- hex face (px from the hex centre at zoom 1): icon, branch name, and a bottom line (price on the next hex, the
	-- hex's value on bought ones). Every name has the same text size: the biggest from NameMax down to NameMin at
	-- which the longest name fits NameWidth.
	Face = {
		IconY = -19, IconSize = 30,
		NameY = 7, NameWidth = 92, NameMax = 15, NameMin = 10,
		BottomY = 25, BottomSize = 14, CoinSize = 15,
		StartIconY = -10, StartIconSize = 36, StartNameY = 20, StartNameSize = 15,
		QuestionSize = 30,
		HoverScale = 1.05,
	},
	-- top bar (Coins and the hint), CLOSE, and the card of the hex you tapped (docked bottom-left or bottom-right, on
	-- the side away from the hex). On touch the HUD scale never drops under TouchMinScale, so BUY and CLOSE stay 44 px.
	Bar = { Top = 10, ChipWidth = 200, ChipHeight = 42, HintGap = 6, HintHeight = 18, HintWidth = 560 },
	-- the Dice tab (user request 2026-12-17, "same with dice and upgrades"): the Upgrades | Dice tabs left of the Coins
	-- pill (each TabWidth px, TabGap px before the pill), and the Dice Shop's window in the free area, at most this size
	-- TabWidth 108 since Rebirth became the third tab (2026-12-18; 118 with two): 3 x 108 + 2 x 6 + TabGap + the
	-- Coins chip (200) = 550, inside the bar's HintWidth (560)
	DiceWindow = { TabWidth = 108, TabGap = 14, Width = 640, Height = 480 },
	CloseSize = { 176, 54 }, CloseBottom = 16,
	Card = { Width = 312, Pad = 14, IconSize = 56, ButtonHeight = 54, Margin = 16 },
	TouchMinScale = 0.82,
	Colors = {
		Outline = Color3.fromRGB(8, 12, 28),
		Selected = Color3.fromRGB(255, 205, 64), -- outline of the hex whose card is open
		BoughtRim = { Color3.fromRGB(240, 253, 255), Color3.fromRGB(120, 222, 255) },
		BoughtFill = { Color3.fromRGB(70, 196, 255), Color3.fromRGB(12, 118, 236) },
		BoughtInner = { Color3.fromRGB(120, 218, 255), Color3.fromRGB(36, 152, 246) },
		BoughtValue = Color3.fromRGB(226, 248, 255),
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
