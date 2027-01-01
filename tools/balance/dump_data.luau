--!nocheck
-- dump_data.luau: loads the game's real data modules (src/ReplicatedStorage/Shared) outside Studio with Lune and
-- writes them as JSON for the balance simulator. Run from the repo root:
--   lune run tools/balance/dump_data.luau [old|new] [castle|nocastle] [combos|nocombos] > tools/balance/out/data.json
-- old / new: with the old or the new turrets, whatever GameConfig.NewTurrets says (model.py reads another file with the
-- environment variable BALANCE_DATA). castle, combos: the same for GameConfig.Castle.On and GameConfig.Combos. With the new ones, a turret that is in the list of TURRET-BUILD.md but has no module yet
-- is made up from its line there (odds, DPS by the game's formula, the reach of its tier's others) and marked Planned.
-- The module loader (Roblox stubs, the instance tree over src/) is in loader.luau.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local L = require("./loader")
local shared, requireInst = L.shared, L.require
-- Dump ------------------------------------------------------------------------------------------------------------
local Data, Util = shared.Data, shared.Util
local function req(x) return requireInst(x) end

local function clean(v, depth)
	depth = depth or 0
	if depth > 12 then return nil end
	local t = type(v)
	if t == "number" then
		if v ~= v then return nil end
		if v == math.huge then return 1e308 end
		if v == -math.huge then return -1e308 end
		return v
	end
	if t == "string" or t == "boolean" then return v end
	if t == "table" then
		if v.__kind == "Vector3" then return { X = v.X, Y = v.Y, Z = v.Z } end
		if v.__kind or v.__enum then return nil end
		local out, n = {}, 0
		local isArray = #v > 0
		for k, x in pairs(v) do
			if type(k) == "string" or type(k) == "number" then
				local c = clean(x, depth + 1)
				if c ~= nil then
					if isArray and type(k) == "number" then out[k] = c else out[tostring(k)] = c end
					n += 1
				end
			end
		end
		return out
	end
	return nil
end

local GameConfig = req(Data.GameConfig)
for _, a in ipairs(process.args) do
	if a == "old" or a == "new" then GameConfig.NewTurrets = a == "new"
	elseif a == "castle" or a == "nocastle" then GameConfig.Castle.On = a == "castle"
	elseif a == "combos" or a == "nocombos" then GameConfig.Combos = a == "combos"
	else error("dump_data: what is " .. a .. "?") end
end
local ItemCatalog = req(Util.ItemCatalog)
local items, known, reach = {}, {}, {}
for _, it in ipairs(ItemCatalog.All) do
	table.insert(items, clean(it))
	known[it.Id] = true
	if it.Act then
		local r = reach[it.Rarity] or { N = 0, Sum = 0 }
		reach[it.Rarity] = r
		r.N += 1
		r.Sum += it.Act.Range
	end
end
if GameConfig.NewTurrets then
	local Rarities, TurretRules = req(Data.Rarities), req(Util.TurretRules)
	local SUFFIX = { K = 1e3, M = 1e6, B = 1e9, T = 1e12, Qa = 1e15, Qi = 1e18, Sx = 1e21, Sp = 1e24 }
	local range = 40 -- (a tier with none yet: the one below it)
	for line in fs.readFile("docs/design-review/castle/TURRET-BUILD.md"):gmatch("[^\n]+") do
		local id, w, n, suf, marks = line:match("^| ?%w* ?| (%u%w+)([^|]*) | ([%d%.]+)(%a*) |.*| ?([HMCGS ]-) ?|$")
		if id then
			local chance = tonumber(n) * (suf ~= "" and SUFFIX[suf] or 1)
			local rarity = Rarities.FromChance(chance)
			local r = reach[rarity.Id]
			range = r and r.Sum / r.N or range
			if not known[id] then
				local tags = {}
				if marks:find("H") then table.insert(tags, { Key = "Hold" }) end
				if marks:find("M") then table.insert(tags, { Key = "Move" }) end
				local it = { Id = id, Name = (id:gsub("(%l)(%u)", "%1 %2"):gsub("(%u)(%u%l)", "%1 %2")), Category = "Turret", Kind = "Turret", Chance = chance, Rarity = rarity.Id,
					World = tonumber(w:match("W(%d)")), Planned = true, Act = { Every = 1, Range = range, Tags = tags } }
				TurretRules.Apply(it, rarity)
				table.insert(items, clean(it))
			end
		end
	end
end
local out = {
	items = items,
	enemies = clean(req(Data.Enemies).List),
	worlds = clean(req(Data.Worlds).List),
	dice = clean(req(Data.Dice).List or req(Data.Dice)),
	diceStart = req(Data.Dice).Start, -- the die a new profile starts with (and a rebirth resets to)
	upgradeTree = clean(req(Data.UpgradeTree).List or req(Data.UpgradeTree)),
	rebirthStats = clean(req(Data.RebirthStats)),
	indexRewards = clean(req(Data.IndexRewards)),
	gameConfig = clean(GameConfig),
	mutations = clean(req(Data.Mutations).List),
	traits = clean(req(Data.Traits).List),
	rollMultipliers = clean(req(Data.RollMultipliers)),
	rarities = clean(req(Data.Rarities).List),
	turretRoles = clean(req(Data.TurretRoles)),
	turretActRules = clean(req(Data.TurretActRules)), -- the new turrets' DPS and purse
	augments = clean(req(Data.Augments)),
	monetization = clean(req(Data.Monetization)),
	potionDrops = clean(req(Data.PotionDrops)),
	-- monster variety (2026-12-18): powers, wave twists, elites
	monsterPowers = clean(req(Data.MonsterPowers)),
	waveTwists = clean(req(Data.WaveTwists)),
	elites = clean(req(Data.Elites)),
	-- what fits what (combos.py)
	combos = {
		Turrets = clean(req(Data.Combos).Turrets), Purse = clean(req(Data.Combos).Purse), Brings = clean(req(Data.Combos).Brings),
		Lightning = clean(req(Data.Combos).Lightning), Rooms = clean(req(Data.CastleRooms).Rooms), Items = clean(req(Data.CastleRooms).Items),
		Serves = clean(req(Data.CastleRooms).Serves),
	},
}
print(serde.encode("json", out, false))
