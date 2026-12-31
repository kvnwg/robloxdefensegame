-- ItemStat: the one number of an item that goes on its cards (Data.UI.Bag.Stat), its mutation and trait counted.
--   Of(item, mutation, trait) -> "1.2K", "DPS" (or TURRETS FED, HEALTH, SPIKE DPS, SQUAD DPS, PER CHOP ...; nil: it has none)
-- (Moved out of InventoryController 2026-12-31: the castle's build screen shows the same number.)
local Util = script.Parent
local BarracksMath = require(Util:WaitForChild("BarracksMath"))
local CastleTough = require(Util:WaitForChild("CastleTough"))
local ItemStats = require(Util:WaitForChild("ItemStats"))
local RoomRules = require(Util:WaitForChild("RoomRules"))
local NumberFormat = require(Util:WaitForChild("NumberFormat"))

local ItemStat = {}

function ItemStat.Of(it, mutation: string?, trait: string?)
	local many, what = RoomRules.Stat(it)
	if many then return tostring(many), what end -- (a special room of the castle)
	local st = ItemStats.Compute(it, mutation, trait)
	local n, unit
	if CastleTough.Replaced(it) then -- what it makes the castle take, not placed itself
		n, unit = CastleTough.Of(it, mutation, trait), "TOUGHNESS"
	elseif it.Category == "Turret" then
		n, unit = (st.Damage or 0) * (st.FireRate or 0), "DPS"
	elseif it.Kind == "Spikes" and st.Damage then
		n, unit = st.Damage, "SPIKE DPS"
	elseif it.Kind == "LaunchPad" and st.Damage then -- (Data.Gadgets: the hit a thrown monster takes on landing)
		n, unit = st.Damage, "LANDING HIT"
	elseif it.Kind == "Barracks" and it.Barracks then
		n, unit = BarracksMath.Squad(it, mutation, trait).SquadDps, "SQUAD DPS"
	elseif it.TrapUnit and st.Damage then -- axe arches, lightning fences, braziers: one hit (Util.TrapRules)
		n, unit = st.Damage, "PER " .. it.TrapUnit
	elseif st.Health then
		n, unit = st.Health, "HEALTH"
	else
		return nil
	end
	n = n >= 10 and math.floor(n + 0.5) or math.floor(n * 10 + 0.5) / 10
	return NumberFormat.Short(n), unit
end

return ItemStat
