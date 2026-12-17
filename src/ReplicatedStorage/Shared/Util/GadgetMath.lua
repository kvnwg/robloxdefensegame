-- GadgetMath: the numbers of war bells and launch pads (Data.Gadgets), filled into each item by ItemCatalog.
--   Apply(item, rarity): Footprint (by tier), Stats.Health / Regen (HealthK x Chance^0.45; data may set its own),
--     Shelter / Snap false, RoleLabel ("War Bell" / "Launch Pad": the name of its kind on cards and tags), and per kind:
--     Bell: Stats.LureRadius, item.Bell = { Every, Lure, Stop }.
--     LaunchPad: Stats.Damage (the landing hit on a thrown monster: DpsFrac x the DPS a turret of the same Chance fires
--       with, role x1; ItemStats adds the mutation and trait), item.WalkOver (monsters walk over it: PlacementService
--       doesn't count it as a blocker), item.Pad = { Range, MaxRise, Gravity, Fling } (no Batch or Recharge since
--       2026-12-17: a pad throws every monster on it, every time).
local Data = script.Parent.Parent:WaitForChild("Data")
local Gadgets = require(Data:WaitForChild("Gadgets"))
local TurretRoles = require(Data:WaitForChild("TurretRoles"))

local GadgetMath = {}

-- 3 significant figures (whole numbers below 1000), as ItemCatalog rounds turret damage
local function sig3(x)
	if x < 1000 then return math.max(1, math.floor(x + 0.5)) end
	local e = 10 ^ (math.floor(math.log10(x)) - 2)
	return math.floor(x / e + 0.5) * e
end
GadgetMath.Sig3 = sig3

local function row(t, o)
	return t[math.clamp(o, 1, #t)]
end
GadgetMath.Row = row

-- the DPS a turret of this Chance fires with (role x1, with the global buff), as ItemCatalog applySpikes
function GadgetMath.TurretDps(chance: number, rarityId: string): number
	local B = TurretRoles.Balance
	return B.BaseDps * chance ^ B.Exponent * ((B.TierDpsMult or {})[rarityId] or 1) * (B.FireRateMult or 1) * (B.DamageMult or 1)
end

function GadgetMath.Apply(item, rarity)
	local G = Gadgets[item.Kind]
	if not G then return end
	local o = rarity.Order or 1
	local w, h = row(G.Width, o), row(G.Height, o)
	item.Footprint = item.Footprint or Vector3.new(w, h, w)
	item.Shelter, item.Snap = false, false
	item.Stats = item.Stats or {}
	local st = item.Stats
	st.Health = st.Health or sig3(G.HealthK * item.Chance ^ 0.45)
	if st.Regen == nil then
		local f = row(G.RegenFrac, o)
		st.Regen = f > 0 and sig3(st.Health * f) or 0
	end
	st.AttractRadius = 0
	item.RoleLabel = item.RoleLabel or (item.Kind == "Bell" and "War Bell" or "Launch Pad") -- (the kind's name in the UI)
	if item.Kind == "Bell" then
		st.LureRadius = row(G.Radius, o)
		item.Bell = { Every = row(G.Every, o), Lure = row(G.Lure, o), Stop = row(G.Stop, o) }
	elseif item.Kind == "LaunchPad" then
		st.Damage = sig3(GadgetMath.TurretDps(item.Chance, rarity.Id) * G.DpsFrac)
		item.WalkOver = true
		item.Pad = {
			Range = row(G.Range, o), MaxRise = row(G.MaxRise, o), Gravity = row(G.Gravity, o),
			Fling = row(G.Fling, o),
		}
	end
end

return GadgetMath
