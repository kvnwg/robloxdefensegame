-- ItemCatalog: one lookup over every item data module (Turrets, Structures, Weapons).
-- Adds each item's Rarity (from its Chance) and builds per-world roll pools.

local Data = script.Parent.Parent:WaitForChild("Data")
local Rarities = require(Data:WaitForChild("Rarities"))

local CATEGORY_MODULES = { "Turrets", "Structures", "Weapons" }

local ItemCatalog = {}
ItemCatalog.ById = {}
ItemCatalog.All = {}

for _, moduleName in ipairs(CATEGORY_MODULES) do
	for _, item in ipairs(require(Data:WaitForChild(moduleName))) do
		assert(not ItemCatalog.ById[item.Id], "Duplicate item Id: " .. tostring(item.Id))
		item.Rarity = Rarities.FromChance(item.Chance).Id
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

function ItemCatalog.Get(id: string)
	return ItemCatalog.ById[id]
end

return ItemCatalog
