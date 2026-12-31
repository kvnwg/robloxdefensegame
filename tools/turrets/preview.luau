--!nocheck
-- preview.luau: builds turrets with the game's own ItemModels.Build outside Studio and writes their parts to a JSON file,
-- which preview.js draws (preview_shot.js takes the pictures; how to run it is at the top of that file).
-- Run from the repo root:  lune run tools/turrets/preview.luau out.json [Id[:Mutation[:Rarity]] ...]    (no ids: every model)
--   RockGoat            as it is in the game
--   RockGoat:Golden     with a mutation
--   RockGoat::Mythic    dressed as another rarity (to compare the rarity signs)
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local L = require("../gadgets/loader")
local Stub = require("./stub")
local ItemModels = L.requireInst(L.shared.Util.ItemModels)
local ItemCatalog = L.requireInst(L.shared.Util.ItemCatalog)

local function groupOf(p, model)
	local names, at = {}, p.Parent
	while at and at ~= model do
		table.insert(names, 1, at.Name)
		at = at.Parent
	end
	return table.concat(names, "/")
end

-- (the loader's ScaleTo does nothing: the scale is applied here)
local function parts(model, scale)
	local out = {}
	local up = model.PrimaryPart and model.PrimaryPart.Size.Y / 2 or 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local c = { d.CFrame:GetComponents() }
			c[1], c[2], c[3] = c[1] * scale, (c[2] + up) * scale, c[3] * scale
			local shape = d.ClassName == "Part" and d.Shape.Name or d.ClassName
			table.insert(out, { n = d.Name, g = groupOf(d, model), k = shape, cf = c,
				s = { d.Size.X * scale, d.Size.Y * scale, d.Size.Z * scale },
				c = d.Color:ToHex(), m = d.Material.Name, t = d.Transparency, r = d.Reflectance })
		end
	end
	return out
end

local args = process.args
local out = args[1] or "turrets.json"
local ids = {}
for i = 2, #args do table.insert(ids, args[i]) end
if #ids == 0 then ids = Stub.Models() end

local wall = ItemCatalog.ById.StoneWall or ItemCatalog.All[1]
for _, it in ipairs(ItemCatalog.All) do
	if it.Kind == "Wall" and it.Rarity == "Uncommon" then wall = it break end
end

local list = {}
for _, spec in ipairs(ids) do
	local id, mutation, rarity = spec:match("^(%w+):?(%w*):?(%w*)$")
	local item = Stub.Item(id)
	if rarity ~= "" then
		item = table.clone(item)
		item.Rarity, item.ModelScale = rarity, Stub.Scale[rarity]
	end
	local model = ItemModels.Build(item, mutation ~= "" and mutation or nil)
	local bracket = ItemModels.Bracket(item, wall, "+Z", { Width = 16, Off = 0, Thick = 2 })
	local list1 = parts(model, item.ModelScale)
	table.insert(list, { id = id, rarity = item.Rarity, scale = item.ModelScale, parts = list1, bracket = parts(bracket, 1) })
	print(string.format("%-18s %-10s x%.2f  %d parts", id, item.Rarity, item.ModelScale, #list1))
end
fs.writeFile(out, serde.encode("json", { turrets = list }))
