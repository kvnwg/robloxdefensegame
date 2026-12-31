--!nocheck
-- turret_power_check.luau: prints every turret's DPS, crowd factor and power (Shared.Util.TurretPower, the number the
-- turret hotbar, EQUIP BEST and SELL UNUSED rank by), per tier, so a ranking can be checked outside Studio.
-- Run from the repo root:  lune run tools/balance/turret_power_check.luau
local L = require("./loader")
local shared, req = L.shared, L.require
local ItemCatalog = req(shared.Util.ItemCatalog)
local TurretPower = req(shared.Util.TurretPower)
local NumberFormat = req(shared.Util.NumberFormat)

local rows = {}
for _, it in pairs(ItemCatalog.ById or ItemCatalog.Items or {}) do
	if type(it) == "table" and it.Category == "Turret" then
		local power, dps = TurretPower.Power(it)
		local tag = TurretPower.Tag(it)
		table.insert(rows, { it = it, power = power, dps = dps, tag = tag, crowd = power / math.max(dps, 1e-9) })
	end
end
table.sort(rows, function(a, b) return a.it.Chance < b.it.Chance end)
print(("%-28s %-10s %-9s %9s %7s %9s  %s"):format("Turret", "Tier", "Role", "DPS", "Crowd", "Power", "Tag"))
for _, r in ipairs(rows) do
	print(("%-28s %-10s %-9s %9s %7.2f %9s  %s"):format(r.it.Name:sub(1, 28), r.it.Rarity, r.it.Role or "(new)", NumberFormat.Short(r.dps),
		r.crowd, NumberFormat.Short(r.power), r.tag))
end
