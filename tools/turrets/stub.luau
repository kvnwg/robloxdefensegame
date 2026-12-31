--!nocheck
-- stub.luau: the new turrets as items, for the tools here, also before their data modules exist: name, odds, rarity and size
-- from the list in docs/design-review/castle/TURRET-BUILD.md; when ItemCatalog has the turret, the game's own item is used.
-- Stub.Item("RockGoat") -> item; Stub.Models() -> ids of every module in Shared.TurretModels; Stub.All() -> the list's ids
local fs = require("@lune/fs")
local L = require("../gadgets/loader")
local Rarities = L.requireInst(L.shared.Data.Rarities)
local Designs = L.requireInst(L.shared.Data.TurretDesigns)
local ItemCatalog = L.requireInst(L.shared.Util.ItemCatalog)

local DOC = "docs/design-review/castle/TURRET-BUILD.md"
local SUFFIX = { [""] = 1, K = 1e3, M = 1e6, B = 1e9, T = 1e12, Qa = 1e15, Qi = 1e18, Sx = 1e21, Sp = 1e24 }

local Stub = {}
local list, order = {}, {}
Stub.Scale = table.clone(Designs.Scale) -- (the new turrets' sizes: the table under "Rarity")
for line in fs.readFile(DOC):gmatch("[^\n]+") do
	local tier, scale = line:match("^| (%u%w+) | ([%d%.]+) |")
	if tier and Stub.Scale[tier] then Stub.Scale[tier] = tonumber(scale) end
	local cell, id, n, suffix = line:match("^| ?%w* ?| ((%u%w+)[^|]*) | ([%d%.]+)(%a*) |")
	if id and SUFFIX[suffix] then
		list[id] = tonumber(n) * SUFFIX[suffix]
		table.insert(order, id)
	end
end

-- the first three turrets' own numbers, until Shared.Turrets has them
local ACT = {
	RockGoat = { Every = 1.6, Windup = 0.35, FlySpeed = 55, FlyMin = 0.35, Radius = 1.4, Blast = 3.5, Roll = 14, RollHigh = 14, RollSpeed = 26 },
	SnowballRoller = { Every = 1.8, Balls = 2, Speed = 24, Length = 44, Radius = 1.4, RadiusMax = 4, Wider = 0.35, Burst = 6, BurstGrow = 0.5 },
	DiscoBall = { Every = 0.5, Light = 20, Hang = 16, Fly = 9, Beams = 4, Spin = 100, DropEvery = 8, DropWarn = 1, Dance = 1.4 },
}

function Stub.Item(id: string)
	local item = ItemCatalog.ById and ItemCatalog.ById[id]
	if item and item.Act then return item end
	local chance = list[id] or error("no turret " .. id .. " in " .. DOC)
	local r = Rarities.FromChance(chance)
	return { Id = id, Name = id, Category = "Turret", Group = "Turret", Chance = chance, Rarity = r.Id, Act = ACT[id] or {},
		ModelScale = Stub.Scale[r.Id] or 1, Mounts = { "Ground", "Wall", "Roof" } }
end

function Stub.Models()
	local out = {}
	for _, f in ipairs(fs.readDir("src/ReplicatedStorage/Shared/TurretModels")) do
		local id = f:match("^(%w+)%.lua$")
		if id then table.insert(out, id) end
	end
	table.sort(out, function(a, b) return (list[a] or 0) < (list[b] or 0) end)
	return out
end

function Stub.All() return order end

return Stub
