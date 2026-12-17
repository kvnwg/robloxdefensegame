--!nocheck
-- ring_clear.luau: the open middle of every spiked ring (ItemModels.SpikeClear, 2026-12-17 "i should be able to place
-- turrets withjin spike rings") and which turret tiers fit in it. Run from the repo root:
--   lune run tools/balance/ring_clear.luau
local L = require("./loader")
local ItemCatalog = L.require(L.shared.Util.ItemCatalog)
local ItemModels = L.require(L.shared.Util.ItemModels)
local GameConfig = L.require(L.shared.Data.GameConfig)
local TurretDesigns = L.require(L.shared.Data.TurretDesigns)

local tiers = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Celestial", "Cosmic", "Infinite" }
local base = GameConfig.Placement.TurretSize
local rings = {}
for _, item in ipairs(ItemCatalog.All) do
	if item.Kind == "Spikes" then table.insert(rings, item) end
end
table.sort(rings, function(a, b) return a.Chance < b.Chance end)
print(("%-20s %-10s %6s %6s  %s"):format("ring", "tier", "across", "clear", "turrets that fit at the centre (side: how many fit side by side across)"))
for _, r in ipairs(rings) do
	local clear = ItemModels.SpikeClear(r)
	local fits = {}
	for _, t in ipairs(tiers) do
		local side = base.X * (TurretDesigns.Scale[t] or 1)
		local half = side * math.sqrt(2) / 2
		if half <= clear then
			table.insert(fits, ("%s %d"):format(t, math.floor(2 * clear / side / 1.0)))
		end
	end
	print(("%-20s %-10s %6.1f %6.1f  %s"):format(r.Id, r.Rarity, r.Footprint.X, clear, #fits > 0 and table.concat(fits, ", ") or "none"))
end
