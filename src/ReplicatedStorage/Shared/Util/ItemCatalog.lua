-- ItemCatalog: one lookup over every item data module (Turrets, Structures).
-- Adds each item's Rarity (from its Chance), turret role stats (Data.TurretRoles), turret size and design
-- (Data.TurretDesigns: ModelScale, Design) and builds per-world roll pools.
-- Group: what the player sees the item as: "Turret", "Structure" or "Trap" (user request 2026-12-14: traps are their own
-- category and don't count toward the structure cap). Traps keep Category "Structure" for the structure systems
-- (health, models, Index sections); Trap = true marks them. Kinds that are traps: GameConfig.Placement.TrapKinds.

local Data = script.Parent.Parent:WaitForChild("Data")
local Rarities = require(Data:WaitForChild("Rarities"))
local TurretRoles = require(Data:WaitForChild("TurretRoles"))
local TurretDesigns = require(Data:WaitForChild("TurretDesigns"))
local GameConfig = require(Data:WaitForChild("GameConfig"))
local TRAP_KINDS = (GameConfig.Placement and GameConfig.Placement.TrapKinds) or { "Mine" }

local CATEGORY_MODULES = { "Turrets", "Structures" }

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
	local dps = B.BaseDps * item.Chance ^ B.Exponent * r.DpsMult
	-- global buff: FireRateMult more shots, each DamageMult stronger
	item.Stats.FireRate = baseRate * (B.FireRateMult or 1)
	item.Stats.Range = math.floor(r.Range * (item.RangeMult or 1) + 0.5)
	item.Stats.Damage = sig3(dps / baseRate * (B.DamageMult or 1))
	item.Targeting = r.Targeting
	item.Splash = r.Splash and math.floor((r.Splash + (r.SplashPerTier or 0) * tier) * 10 + 0.5) / 10 or 0
	item.Chains = r.Chains and (r.Chains + math.floor(tier / (r.ChainEvery or math.huge))) or nil
	item.Slow = r.Slow
	-- size by rarity (Data.TurretDesigns): rarer turrets are bigger; big ones can't hang on walls
	item.ModelScale = TurretDesigns.Scale[rarity.Id] or 1
	item.Design = TurretDesigns.ById[item.Id]
	if item.ModelScale > TurretDesigns.WallMountMaxScale and item.Mounts then
		local m = {}
		for _, k in ipairs(item.Mounts) do
			if k ~= "Wall" then table.insert(m, k) end
		end
		item.Mounts = m
	end
end
ItemCatalog.ById = {}
ItemCatalog.All = {}

for _, moduleName in ipairs(CATEGORY_MODULES) do
	for _, item in ipairs(require(Data:WaitForChild(moduleName))) do
		assert(not ItemCatalog.ById[item.Id], "Duplicate item Id: " .. tostring(item.Id))
		local rarity = Rarities.FromChance(item.Chance)
		item.Rarity = rarity.Id
		if item.Category == "Turret" then applyRole(item, rarity) end
		item.Trap = item.Category == "Structure" and table.find(TRAP_KINDS, item.Kind) ~= nil or nil
		item.Group = item.Trap and "Trap" or item.Category
		if item.Kind == "Lantern" then
			-- turrets in its light get +LanternBoost range and fire rate (GameConfig.Lantern)
			item.LanternBoost = (GameConfig.Lantern and GameConfig.Lantern.Boost[rarity.Id]) or 0.1
		end
		ItemCatalog.ById[item.Id] = item
		table.insert(ItemCatalog.All, item)
	end
end

-- Rarest first: the order rolls are checked in.
table.sort(ItemCatalog.All, function(a, b) return a.Chance > b.Chance end)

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

-- Display name of an item's group (bag tabs, cards): "Turret", "Structure", "Trap"
ItemCatalog.GroupLabels = { Turret = "Turret", Structure = "Structure", Trap = "Trap" }

function ItemCatalog.Get(id: string)
	return ItemCatalog.ById[id]
end

return ItemCatalog
