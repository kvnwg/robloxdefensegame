-- TurretPower: how strong a turret really is against a crowd of monsters, and what it does beyond its DPS number
-- (user request 2026-12-19: "turrets should say their quriks, like splash damage, vs electric, stuff like that so
-- they know why a lower dps turret is placed above a higher one"). Every place that ranks turrets uses it, so they
-- agree: the turret hotbar and its EQUIP BEST (TurretHotbarController), SELL UNUSED (InventoryController) and the
-- server's EquipBest (PlacementService). Until then they ranked by DPS x (1 + 0.15 x splash): only a blast counted,
-- by a guess, and chains, pierce lines and auras counted for nothing.
--   Dps(item, mutation, trait)    the number on the cards: damage per shot x shots a second, mutation and trait on
--   Crowd(item, stats?)           monsters' worth of damage one shot does in a crowd (1 for a turret that hits one):
--                                 the monster an area turret aims at takes PrimaryMult x the hit (D8), and a blast, a
--                                 pierce line or an aura hits as many more as the balance model measured in Studio
--                                 (Data.TurretRoles.Balance.Crowd); lightning adds ChainFalloff^k of the hit for its
--                                 k-th jump (GameConfig.Placement, as TurretService deals it)
--   Power(item, mutation, trait)  Dps x Crowd (and the Dps): what the rankings sort by
--   Placed(item, model)           Power of one that stands: a new turret that has grown (model attribute DpsFactor) counts
--                                 with what it has grown to, one that hasn't yet as its card says (so the bar never
--                                 offers to swap a young one back out)
--   Quirks(item, stats?)          the turret's tags for the cards, the main one first:
--                                 { Key, Label, Detail, Color (a UIKit colour name), Counted (the ranking counts it) }
--   Tag(item, stats?)             the main tag's text with its crowd factor: "SPLASH x4.6", "CHAIN x3.2", "SINGLE"
-- The new turrets (item.Act, Util.TurretRules): their DPS already is all the damage they do in a crowd, so Crowd is 1, the
-- ranking is the DPS and their tags (Act.Tags) carry no factor.
-- Overkill ricochets (Spill) are not counted: they only help while a shot kills its monster outright, which depends on
-- how tough the monsters are (the balance model counts them per wave, with the monsters' health).
local Data = script.Parent.Parent:WaitForChild("Data")
local TurretRoles = require(Data:WaitForChild("TurretRoles"))
local GameConfig = require(Data:WaitForChild("GameConfig"))
local ItemStats = require(script.Parent:WaitForChild("ItemStats"))

local TurretPower = {}

local function crowdData()
	return (TurretRoles.Balance and TurretRoles.Balance.Crowd) or {}
end

local function falloff()
	return (GameConfig.Placement and GameConfig.Placement.ChainFalloff) or 0.7
end

local function statsOf(item, st)
	return st or ItemStats.Compute(item)
end

function TurretPower.Dps(item, mutation, trait)
	local st = ItemStats.Compute(item, mutation, trait)
	return (st.Damage or 0) * (st.FireRate or 0), st
end

-- monsters a blast of `splash` studs hits, the aimed one included
local function blastCount(splash)
	local C = crowdData()
	return math.min(C.Cap or 25, 1 + (C.BlastDensity or 0) * splash * splash)
end

function TurretPower.Crowd(item, st)
	if type(item) ~= "table" or item.Category ~= "Turret" or item.Act then return 1 end
	st = statsOf(item, st)
	local C = crowdData()
	local cap = C.Cap or 25
	local range = st.Range or (item.Stats and item.Stats.Range) or 0
	local splash = st.Splash or item.Splash or 0
	local primary = item.PrimaryMult or 1
	if item.Hit == "Aura" then
		return math.max(1, math.min(cap, (C.AuraDensity or 0) * range * range))
	end
	if item.Hit == "Pierce" then
		local line = math.min(cap, 1 + (C.LineDensity or 0) * range)
		local total = (line - 1) + primary
		if splash > 0 then total += blastCount(splash) - 1 end -- the blast where it lands (its centre is on the line)
		return total
	end
	if splash > 0 then
		return (blastCount(splash) - 1) + primary
	end
	if (item.Chains or 0) > 0 then
		local total, f = primary, falloff()
		for k = 1, item.Chains do total += f ^ k end
		return total
	end
	return 1
end

function TurretPower.Power(item, mutation, trait)
	local dps, st = TurretPower.Dps(item, mutation, trait)
	return dps * TurretPower.Crowd(item, st), dps
end

function TurretPower.Placed(item, model)
	local power = TurretPower.Power(item, model:GetAttribute("Mutation"), model:GetAttribute("Trait"))
	return power * math.max(1, item.Act and tonumber(model:GetAttribute("DpsFactor")) or 1)
end

-- the tags (main one first). Colours are UIKit colour names, so this module stays shared.
function TurretPower.Quirks(item, st)
	local list = {}
	if type(item) ~= "table" or item.Category ~= "Turret" then return list end
	if item.Act then
		for _, tag in ipairs(item.Act.Tags or {}) do
			table.insert(list, { Key = tag.Key, Label = tag.Label, Detail = tag.Detail, Color = tag.Color or "Grey", Counted = false })
		end
		if item.Lob and #list > 0 and not item.Act.NoLobTag then -- D38
			table.insert(list, { Key = "Lob", Label = "OVER WALLS", Detail = "Walls in the way don't stop it", Color = "Green", Counted = false })
		end
		return list
	end
	st = statsOf(item, st)
	local splash = st.Splash or item.Splash or 0
	local function add(key, label, detail, color, counted)
		table.insert(list, { Key = key, Label = label, Detail = detail, Color = color, Counted = counted })
	end
	local function studs(n)
		n = math.floor(n * 10 + 0.5) / 10
		return (n == math.floor(n) and tostring(math.floor(n)) or tostring(n)) .. " studs"
	end
	if item.Hit == "Aura" then
		add("Aura", "AURA", "Hits every monster in its range with every shot", "Pink", true)
	elseif item.Hit == "Pierce" then
		add("Pierce", "PIERCE", "Each shot goes through every monster in its line", "Yellow", true)
		if splash > 0 then
			add("Splash", "SPLASH", "Blasts where the shot lands (" .. studs(splash) .. " wide)", "Orange", true)
		end
	elseif splash > 0 and item.Slow then
		local pct = math.floor((1 - (item.Slow.Factor or 1)) * 100 + 0.5)
		add("Frost", "FROST", ("Icy blast (%s wide) that slows every monster in it by %d%%"):format(studs(splash), pct), "Cyan", true)
	elseif splash > 0 then
		add("Splash", "SPLASH", "Blast damage to every monster near its target (" .. studs(splash) .. " wide)", "Orange", true)
	elseif (item.Chains or 0) > 0 then
		add("Chain", "CHAIN", ("Lightning jumps from its target to %d more monster%s"):format(item.Chains,
			item.Chains == 1 and "" or "s"), "Purple", true)
	else
		local detail = "Hits one monster a shot"
		if (item.Spill or 0) > 0 then
			detail ..= (", and a kill's leftover damage ricochets on to up to %d more"):format(item.Spill)
		end
		add("Single", "SINGLE", detail, "Grey", false)
	end
	if item.Lob then -- D38: every other turret needs a clear line
		add("Lob", "LOBS", "Fires over walls: its shells arc over anything in the way", "Green", false)
	end
	if item.Targeting == "Pack" then
		add("Pack", "CROWD AIM", "Aims at the biggest crowd of monsters", "Blue", false)
	end
	return list
end

-- "x4.6" (one decimal under 10), nil when it hits about one monster
function TurretPower.FactorText(crowd)
	if not crowd or crowd < 1.05 then return nil end
	if crowd >= 9.95 then return "x" .. tostring(math.floor(crowd + 0.5)) end
	return "x" .. string.format("%.1f", crowd)
end

-- the main tag's text: "SPLASH x4.6", or just its label for a turret that hits one monster
function TurretPower.Tag(item, st)
	local q = TurretPower.Quirks(item, st)[1]
	if not q then return "", nil end
	local f = q.Counted and TurretPower.FactorText(TurretPower.Crowd(item, st)) or nil
	return f and (q.Label .. " " .. f) or q.Label, q
end

return TurretPower
