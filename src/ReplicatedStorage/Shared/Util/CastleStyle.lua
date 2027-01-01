-- CastleStyle: the looks a castle part can wear. Four are everybody's (Data.CastleParts Build.Styles); every structure of
-- Data.CastleRooms Items is one more, for whoever has ever rolled it (its id is the look's id). A look nobody has drawn yet
-- (Data.CastleParts Styles doesn't have it) is shown as the one it is nearest to. Looks never change strength.
--   Drawn(style) -> the style to draw it in      Known(style) -> is there such a look?      Near(style) -> which of the four it is like
--   Free(style) -> is it everybody's?             Owned(found) -> { style }, the free ones first, then by rarity
--       (found = the player's Index: { [item id] = how many were rolled })
--   May(found, style) -> may that player wear it?
local Shared = script.Parent.Parent
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local Rooms = require(Shared.Data:WaitForChild("CastleRooms"))
local FREE = Data.Build.Styles

local CastleStyle = {}

function CastleStyle.Drawn(style: string?): string
	if style and Data.Styles[style] then return style end
	local near = style and Rooms.Items[style]
	return near and near[2] or FREE[1]
end

-- the material that one is nearest to: one of the four
function CastleStyle.Near(style: string?): string
	local drawn = CastleStyle.Drawn(style)
	return Data.Styles[drawn].Like or drawn
end

function CastleStyle.Free(style: any): boolean return table.find(FREE, style) ~= nil end

function CastleStyle.Known(style: any): boolean
	return type(style) == "string" and (CastleStyle.Free(style) or Rooms.Items[style] ~= nil)
end

local function rolled(found, id): boolean
	local n = type(found) == "table" and found[id]
	return n == true or type(n) == "number" and n > 0
end

function CastleStyle.May(found, style: any): boolean
	return CastleStyle.Free(style) or type(style) == "string" and Rooms.Items[style] ~= nil and rolled(found, style)
end

function CastleStyle.Owned(found): { string }
	local more = {}
	for id in pairs(Rooms.Items) do if rolled(found, id) then table.insert(more, id) end end
	local Catalog = #more > 1 and require(script.Parent:WaitForChild("ItemCatalog"))
	local function chance(id) local item = Catalog.Get(id) return item and item.Chance or 0 end
	table.sort(more, function(a, b)
		local x, y = chance(a), chance(b)
		if x ~= y then return x > y end
		return a < b
	end)
	local out = table.clone(FREE)
	for _, id in ipairs(more) do table.insert(out, id) end
	return out
end

return CastleStyle
