--!nocheck
-- dump_data.luau: loads the game's real data modules (src/ReplicatedStorage/Shared) outside Studio with Lune and
-- writes them as JSON for the balance simulator. Run from the repo root:
--   lune run tools/balance/dump_data.luau > tools/balance/out/data.json
-- The module loader (Roblox stubs, the instance tree over src/) is in loader.luau.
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

local ItemCatalog = req(Util.ItemCatalog)
local items = {}
for _, it in ipairs(ItemCatalog.All) do
	table.insert(items, clean(it))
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
	gameConfig = clean(req(Data.GameConfig)),
	mutations = clean(req(Data.Mutations).List),
	traits = clean(req(Data.Traits).List),
	rollMultipliers = clean(req(Data.RollMultipliers)),
	rarities = clean(req(Data.Rarities).List),
	turretRoles = clean(req(Data.TurretRoles)),
	augments = clean(req(Data.Augments)),
	monetization = clean(req(Data.Monetization)),
	potionDrops = clean(req(Data.PotionDrops)),
	-- monster variety (2026-12-18): powers, wave twists, elites
	monsterPowers = clean(req(Data.MonsterPowers)),
	waveTwists = clean(req(Data.WaveTwists)),
	elites = clean(req(Data.Elites)),
}
print(serde.encode("json", out, false))
