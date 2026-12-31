-- ItemCatalog: one lookup over every item data module (Turrets, Structures, Barracks, Gadgets, Traps).
-- Adds each item's Rarity (from its Chance), turret role stats (Data.TurretRoles), turret size and design
-- (Data.TurretDesigns: ModelScale, Design), fortress grids and spiked-ring stats (GameConfig.Placement.Fortress /
-- GameConfig.Spikes) and builds per-world roll pools.
-- New turrets (Shared.Turrets, one module each, with an Act instead of a Role): their numbers come from Util.TurretRules.
-- GameConfig.NewTurrets decides between the old turrets and the new ones. All (the pools, the Index, the museum, collection
-- counts) has only what is in the game now (InGame). ById / Get and Everything (admin) also know the new turrets before
-- the switch. After it the old ones are only in Old: everything treats their ids like any removed item (saves lose them,
-- ProgressionService:MigrateRemovedItems), and StandIn says what one standing in a checkpoint becomes.
-- Group: what the player sees the item as ("Turret" or "Structure"; the old mines were removed 2026-12-14, and
-- Data.Traps holds structures: axe arches, lightning fences, flame braziers).

local Data = script.Parent.Parent:WaitForChild("Data")
local Rarities = require(Data:WaitForChild("Rarities"))
local TurretRoles = require(Data:WaitForChild("TurretRoles"))
local TurretDesigns = require(Data:WaitForChild("TurretDesigns"))
local GameConfig = require(Data:WaitForChild("GameConfig"))

-- Barracks: Data.Barracks.Items (structures that train soldiers); Gadgets: Data.Gadgets.Items (war bells, launch pads);
-- Traps: Data.Traps.Items (axe arches, lightning fences, flame braziers)
local CATEGORY_MODULES = { "Turrets", "Structures", "Barracks", "Gadgets", "Traps" }

local ItemCatalog = {}

-- Rounds big numbers to 3 significant figures (whole numbers below 1000).
local function sig3(x)
	if x < 1000 then return math.max(1, math.floor(x + 0.5)) end
	local e = 10 ^ (math.floor(math.log10(x)) - 2)
	return math.floor(x / e + 0.5) * e
end

-- Turret role stats (Data.TurretRoles): range, fire rate and effects from the role, DPS from rarity.
local function applyRole(item, rarity)
	local roleId = item.Role or TurretRoles.Default[item.Projectile] or "Blaster"
	local r = TurretRoles.Roles[roleId]
	assert(r, "Unknown turret Role " .. tostring(roleId) .. " on " .. tostring(item.Id))
	local B = TurretRoles.Balance
	local tier = (rarity.Order or 1) - 1
	item.Role = roleId
	item.RoleLabel, item.RoleBlurb = r.Label, r.Blurb
	item.Stats = item.Stats or {}
	local baseRate = r.FireRate * (item.FireRateMult or 1)
	local dps = B.BaseDps * item.Chance ^ B.Exponent * r.DpsMult * ((B.TierDpsMult or {})[rarity.Id] or 1)
	-- global buff: FireRateMult more shots, each DamageMult stronger; nothing fires slower than MinFireRate
	-- (the DPS stays: a faster turret's shots are smaller)
	local rate = math.max(baseRate * (B.FireRateMult or 1), B.MinFireRate or 0, (B.TierMinFireRate or {})[rarity.Id] or 0)
	item.Stats.FireRate = rate
	item.Stats.Range = math.floor(r.Range * (1 + (r.RangePerTier or 0) * tier) * (item.RangeMult or 1) + 0.5)
	item.Stats.Damage = sig3(dps * (B.FireRateMult or 1) * (B.DamageMult or 1) / rate)
	item.Targeting = r.Targeting
	item.Lob = r.Lob == true or nil -- its shells arc over walls (D38: other turrets need a clear line)
	item.Splash = r.Splash and math.floor((r.Splash + (r.SplashPerTier or 0) * tier) * 10 + 0.5) / 10 or 0
	item.Chains = r.Chains and (r.Chains + math.floor(tier / (r.ChainEvery or math.huge))) or nil
	item.Slow = r.Slow
	-- how the shot spends its damage on a crowd (Data.TurretRoles header)
	item.Hit = r.Hit or "Single"
	item.PierceWidth = r.PierceWidth and math.floor((r.PierceWidth + (r.PierceWidthPerTier or 0) * tier) * 10 + 0.5) / 10 or nil
	-- overkill carries on to the next enemies (every role that doesn't already hit everything in its line or range)
	item.Spill = item.Hit == "Single" and math.floor(((B.Spill and B.Spill.PerTier) or 0) * tier) or 0
	-- the aimed-at enemy of an area role takes the full single-target hit
	local area = r.Splash or r.Chains or item.Hit ~= "Single"
	item.PrimaryMult = area and math.min(1 / r.DpsMult, B.PrimaryMax or 3) or 1
	-- size by rarity (Data.TurretDesigns): rarer turrets are bigger (every size can hang on a wall, Placement.Mounts)
	item.ModelScale = TurretDesigns.Scale[rarity.Id] or 1
	item.Design = TurretDesigns.ById[item.Id]
end
-- Fortresses (GameConfig.Placement.Fortress): rare walls, barricades and rooms are a grid of rooms. Sets item.Fortress
-- { Nx, Nz, Cell, Deck, Cells = { { X, Z, H, Tower, Keep, Weight, Face } } } (X/Z: local centre, Face: door yaw in
-- degrees) and the footprint that grid fills. Deck: the height of the plain rooms' roof, where other pieces stack
-- (Util.FortressDeck; the towers and the keep under a stacked piece are cut down to it).
local function applyFortress(item, rarity)
	local F = GameConfig.Placement and GameConfig.Placement.Fortress
	local order = rarity.Order or 1
	if not F or order < (F.FromTier or 99) or not (F.Kinds or {})[item.Kind] then return end
	local g = ((F.Grid or {})[item.Kind] or {})[order]
	if not g then return end
	local nx, nz, c = g[1], g[2], F.Cell[order] or 12
	local h = math.floor(c * (item.Kind == "Barricade" and (F.BarricadeHeight or 0.6) or (F.HeightFrac or 0.72)) + 0.5)
	local cells, hmax = {}, 0
	local big = nx >= 3 or nz >= 3
	for j = 1, nz do
		for i = 1, nx do
			local x, z = (i - (nx + 1) / 2) * c, (j - (nz + 1) / 2) * c
			local corner = (i == 1 or i == nx) and (j == 1 or j == nz)
			local inner = i > 1 and i < nx and j > 1 and j < nz
			local tower = big and corner and not inner
			local ch = math.floor(h * (inner and (F.KeepHeight or 1.6) or tower and (F.TowerHeight or 1.35) or 1) + 0.5)
			-- doors face out: front row -Z (0), back row +Z (180), else the nearer side; the keep faces the front
			local face = 0
			if inner then face = 0
			elseif j == 1 then face = 0
			elseif j == nz then face = 180
			elseif i == 1 then face = 90 -- (a quarter turn of +90 turns the -Z door to -X)
			else face = -90 end
			table.insert(cells, { X = x, Z = z, H = ch, Tower = tower, Keep = inner, Weight = inner and (F.InnerWeight or 2) or 1, Face = face })
			hmax = math.max(hmax, ch)
		end
	end
	-- lead rooms carry the banners and sparkles (the keep, else the towers, else the last room); one lights up
	local lit
	for _, k in ipairs(cells) do
		if k.Keep then k.Lead, k.Light, lit = true, true, true end
	end
	for _, k in ipairs(cells) do
		if k.Tower then
			k.Lead = true
			if not lit then k.Light, lit = true, true end
		end
	end
	if not lit then cells[#cells].Lead, cells[#cells].Light = true, true end
	item.Fortress = { Nx = nx, Nz = nz, Cell = c, Height = hmax, Deck = h, Cells = cells }
	item.Footprint = Vector3.new(nx * c, hmax, nz * c)
	item.TurretSlots = { Roof = #cells, Wall = 0 }
end

-- Spiked rings (Kind "Spikes", GameConfig.Spikes): round (item.Round: monsters and attackers treat the footprint as a
-- disc), sized by tier. Stats.Damage = damage per second to every monster touching it (DpsFrac x the DPS a turret of
-- the same Chance fires with, role x1), item.SpikeTargets = how many monsters it hurts at once.
-- a point on a curve of 11 values by a ring's odds: value k at tier k's commonest odds (MinChance), 11 at the top of
-- Infinite, log-linear in between (GameConfig.Spikes DiameterCurve / HeightCurve)
local function oddsCurve(curve, rarity, chance)
	local o = rarity.Order or 1
	local a, b = curve[o], curve[o + 1] or curve[o]
	if not a then return nil end
	local lo, hi = math.log10(rarity.MinChance or 2), math.log10(rarity.MaxChance or 10)
	local f = hi > lo and math.clamp((math.log10(math.max(chance, 1)) - lo) / (hi - lo), 0, 1) or 0
	return a + (b - a) * f
end

local function applySpikes(item, rarity)
	local S = GameConfig.Spikes
	if item.Kind ~= "Spikes" or not S then return end
	local order = rarity.Order or 1
	local B = TurretRoles.Balance
	-- the size follows the ring's own odds, so every rarer ring is bigger than the one before it (2026-12-17)
	local d = math.floor((oddsCurve(S.DiameterCurve or {}, rarity, item.Chance) or 12) * 10 + 0.5) / 10
	local h = math.floor((oddsCurve(S.HeightCurve or {}, rarity, item.Chance) or 5) * 10 + 0.5) / 10
	item.Round = true
	item.Footprint = item.Footprint or Vector3.new(d, h, d)
	item.Stats = item.Stats or {}
	item.Stats.AttractRadius = item.Stats.AttractRadius or (S.Attract or {})[order] or 0
	local dps = B.BaseDps * item.Chance ^ B.Exponent * ((B.TierDpsMult or {})[rarity.Id] or 1) * (B.FireRateMult or 1) * (B.DamageMult or 1)
	item.Stats.Damage = sig3(dps * (S.DpsFrac or 0.35))
	-- as many monsters at once per stud of rim as the old fixed sizes had: a bigger ring hurts more of them
	item.SpikeTargets = math.max(S.MinTargets or 6, math.floor(item.Footprint.X * (S.TargetsPerStud or 0.42) + 0.5))
end

ItemCatalog.ById = {}
ItemCatalog.All = {}
ItemCatalog.Everything = {}
ItemCatalog.Old = {} -- [id] = an old turret, once GameConfig.NewTurrets is on

-- Can this item be rolled and collected now? The old turrets or the new ones, never both.
function ItemCatalog.InGame(item): boolean
	return item.Category ~= "Turret" or (item.Act ~= nil) == (GameConfig.NewTurrets == true)
end

-- Axe arches, lightning fences and flame braziers (Data.Traps): their shapes and damage come from Util.TrapRules
local TrapRules = require(script.Parent:WaitForChild("TrapRules"))

local TurretRules = require(script.Parent:WaitForChild("TurretRules"))
local lists = {}
for _, moduleName in ipairs(CATEGORY_MODULES) do table.insert(lists, require(Data:WaitForChild(moduleName))) end
do -- the new turrets: every module in Shared.Turrets
	local folder, list = script.Parent.Parent:FindFirstChild("Turrets"), {}
	for _, m in ipairs(folder and folder:GetChildren() or {}) do table.insert(list, require(m)) end
	table.sort(list, function(a, b) return a.Chance < b.Chance end)
	table.insert(lists, list)
end

for _, list in ipairs(lists) do
	for _, item in ipairs(list.Items or list) do
		assert(not ItemCatalog.ById[item.Id], "Duplicate item Id: " .. tostring(item.Id))
		local rarity = Rarities.FromChance(item.Chance)
		item.Rarity = rarity.Id
		if item.Act then TurretRules.Apply(item, rarity) elseif item.Category == "Turret" then applyRole(item, rarity) end
		item.Group = item.Category
		if item.Category == "Turret" and not ItemCatalog.InGame(item) and not item.Act then
			ItemCatalog.Old[item.Id] = item
			continue
		end
		if item.Category == "Structure" then
			applyFortress(item, rarity)
			applySpikes(item, rarity)
			if item.Kind == "Bell" or item.Kind == "LaunchPad" then require(script.Parent:WaitForChild("GadgetMath")).Apply(item, rarity) end
			TrapRules.Apply(item, rarity)
		end
		-- Barracks: the building's size by tier, its own trait list and its squad's stats (Util.BarracksMath)
		if item.Kind == "Barracks" then require(script.Parent:WaitForChild("BarracksMath")).Apply(item, rarity) end
		ItemCatalog.ById[item.Id] = item
		table.insert(ItemCatalog.Everything, item)
		if ItemCatalog.InGame(item) then table.insert(ItemCatalog.All, item) end
	end
end

-- Rarest first: the order rolls are checked in.
table.sort(ItemCatalog.All, function(a, b) return a.Chance > b.Chance end)
table.sort(ItemCatalog.Everything, function(a, b) return a.Chance > b.Chance end)

-- Items rollable in a world: global items plus that world's exclusives. Rarest first.
local poolCache = {}
function ItemCatalog.PoolForWorld(world: number)
	if poolCache[world] then return poolCache[world] end
	local pool = {}
	for _, item in ipairs(ItemCatalog.All) do
		if item.World == nil or item.World == world then
			table.insert(pool, item)
		end
	end
	poolCache[world] = pool
	return pool
end

-- What an old turret that stands in a checkpoint becomes when its run goes on after the switch: the turret of that world
-- with the nearest odds (so about as strong). nil for any other id.
function ItemCatalog.StandIn(id: string, world: number?)
	local old = ItemCatalog.Old[id]
	if not old then return nil end
	local best, least
	for _, item in ipairs(ItemCatalog.PoolForWorld(world or 0)) do
		if item.Category == "Turret" then
			local off = math.abs(math.log(item.Chance / old.Chance))
			if not least or off < least then best, least = item, off end
		end
	end
	return best
end

-- Display name of an item's group (bag tabs, cards)
ItemCatalog.GroupLabels = { Turret = "Turret", Structure = "Structure" }

function ItemCatalog.Get(id: string)
	return ItemCatalog.ById[id]
end

return ItemCatalog
