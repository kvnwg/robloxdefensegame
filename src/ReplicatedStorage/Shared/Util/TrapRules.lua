-- TrapRules: shapes, clocks and texts of the structures that hurt monsters by doing something you can see (user
-- request 2026-12-16, "i just need u to come up with more creative ideas thatn just blocks of buildings"): Pendulum
-- Axe Arches (Kind "AxeArch"), Lightning Fences ("ShockFence") and Flame Braziers ("Brazier"). Items: Data.Traps;
-- tuning: GameConfig.Traps; damage: StructureEffectService; look: Util.TrapModels; drawing: StructureFxController.
--   Apply(item, rarity)   ItemCatalog calls it for every structure. For these kinds it sets item.Footprint and the
--       shape by tier (item.Axe / item.Fence / item.Brazier), item.Solids (the parts monsters bump into and attack:
--       boxes { X, Z, W, D } in the footprint's frame, PlacementService), item.Round (a brazier's stand is a disc),
--       item.Stats.Damage (one hit, see GameConfig.Traps), item.RoleLabel / RoleBlurb (what the cards call it) and
--       item.TrapUnit (the word by the damage number: CHOP, ZAP, BURST).
--   Phase(placedId), AxeAngle(A, t, phase, blade), AxeSweep(A, t0, t1, phase, blade): an axe swings on a fixed clock
--       of server time (workspace:GetServerTimeNow()), the same on the server and on every client, so nothing is
--       sent while it swings. Each placed arch has its own phase, from its PlacedId. Blade 2 is a quarter swing behind.
--       AxePass counts the passes (one way across), AxeTimeTo says when the tip next passes a point.
--   RingRadius(B, a): how far a brazier's ring of fire has run at a (0..1 of its RingSeconds), server and clients.
--   Lines(item, stats) / Rows(item, stats): what the Index tooltip and the select card say about one.
-- Only numbers and Vector3.new here: the balance tools load this module outside Studio.

local Data = script.Parent.Parent:WaitForChild("Data")
local GameConfig = require(Data:WaitForChild("GameConfig"))
local TurretRoles = require(Data:WaitForChild("TurretRoles"))
local NumberFormat = require(script.Parent:WaitForChild("NumberFormat"))

local TrapRules = {}
local CFG = GameConfig.Traps or {}
local TAU = 2 * math.pi

-- Rounds big numbers to 3 significant figures (whole numbers below 1000), as ItemCatalog does.
local function sig3(x)
	if x < 1000 then return math.max(1, math.floor(x + 0.5)) end
	local e = 10 ^ (math.floor(math.log10(x)) - 2)
	return math.floor(x / e + 0.5) * e
end
local function r2(x) return math.floor(x * 100 + 0.5) / 100 end
local function pick(list, o, default)
	if type(list) ~= "table" then return default end
	return list[o] or list[#list] or default
end

-- the DPS a turret of the same Chance fires with (ItemCatalog's applyRole, role x1, global buffs in)
local function turretDps(item, rarity)
	local B = TurretRoles.Balance
	return B.BaseDps * item.Chance ^ B.Exponent * ((B.TierDpsMult or {})[rarity.Id] or 1) * (B.FireRateMult or 1) * (B.DamageMult or 1)
end

---------------------------------------------------------------- shapes by tier

-- Pendulum Axe Arch. The opening is as wide as the swing needs: the head's leading corner (the arm's tip plus half
-- the blade's width) stops EdgeMargin short of a leg at the end of a swing. Pivot = the pivot's height above the
-- ground; Blades = the blades' Z in the arch's frame (two from Mythic).
local function applyAxe(item, o, C, dps)
	local R = pick(C.Arm, o, 9)
	local th = math.rad(pick(C.Swing, o, 35))
	local chord = math.clamp(0.5 * R, 4, 9)    -- a big crescent: it has to read as a giant axe
	local headH = math.clamp(0.4 * R, 3.4, 7)
	local W = math.ceil((R * math.sin(th) + chord / 2 * math.cos(th) + (C.EdgeMargin or 0.35)) * 20) / 10
	local pivot = (C.BladeGap or 1.1) + R
	local clear = r2(pivot + 0.35)
	local Lw, D = pick(C.Leg, o, 2.4), pick(C.Depth, o, 4)
	local lintel = r2(1.6 + 0.12 * (o - 1))
	local crown = o >= 7 and 3.6 or (o >= 4 and 1.4 or 0.7) -- room over the lintel for its crest (and crystals)
	local swing = pick(C.SwingSeconds, o, 1)
	item.Footprint = Vector3.new(r2(W + 2 * Lw), r2(clear + lintel + crown), D)
	item.Axe = {
		Opening = W, Leg = Lw, Depth = D, Clear = clear, Lintel = lintel, Pivot = pivot, Arm = R,
		Chord = r2(chord), HeadH = r2(headH), Theta = th, Swing = swing,
		Blades = pick(C.Blades, o, 1) >= 2 and { -r2(D * 0.22), r2(D * 0.22) } or { 0 },
		Targets = (C.MaxTargets or 5) + (C.MaxTargetsPerTier or 0) * (o - 1),
	}
	local lx = r2((W + Lw) / 2)
	item.Solids = { { X = -lx, Z = 0, W = Lw, D = D }, { X = lx, Z = 0, W = Lw, D = D } }
	item.Stats.Damage = sig3(dps * (C.DpsFrac or 0.8) * swing)
	item.RoleLabel, item.TrapUnit = "Axe Arch", "CHOP"
	item.RoleBlurb = "An axe swings across its opening and chops the monsters walking under it"
end

-- Lightning Fence. Wires = the arcs' heights above the ground (WireLow up to TopGap under the pylon tops); Top = the
-- highest one; Span = the gap between the pylons.
local function applyFence(item, o, C, dps)
	local L, P, H = pick(C.Length, o, 18), pick(C.Pylon, o, 2.4), pick(C.Height, o, 12)
	local n = pick(C.Wires, o, 2)
	local low, top = C.WireLow or 1.6, H - (C.TopGap or 1.6)
	local wires = {}
	for i = 1, n do wires[i] = r2(low + (top - low) * (i - 1) / math.max(n - 1, 1)) end
	local crown = o >= 7 and 2.8 or 0.4
	local zap = pick(C.ZapSeconds, o, 1)
	item.Footprint = Vector3.new(L, r2(H + crown), P)
	item.Fence = {
		Length = L, Pylon = P, Height = H, Span = r2(L - 2 * P), Wires = wires, Top = wires[n],
		Zap = zap, Chains = pick(C.Chains, o, 0), ChainRange = C.ChainRange or 12, ChainFalloff = C.ChainFalloff or 0.7,
		Zaps = (C.MaxZaps or 4) + (C.MaxZapsPerTier or 0) * (o - 1),
	}
	local px = r2((L - P) / 2)
	item.Solids = { { X = -px, Z = 0, W = P, D = P }, { X = px, Z = 0, W = P, D = P } }
	item.Stats.Damage = sig3(dps * (C.DpsFrac or 0.6) * zap)
	item.RoleLabel, item.TrapUnit = "Lightning Fence", "ZAP"
	item.RoleBlurb = "Zaps the monsters crossing the line between its pylons, fliers too"
end

-- Flame Brazier. Start = where the ring of fire starts (just outside the stand); Travel = seconds to reach Radius.
local function applyBrazier(item, o, C, dps)
	local S, H, R = pick(C.Stand, o, 4), pick(C.Height, o, 5), pick(C.Radius, o, 12)
	local flame = r2(2.2 + 0.2 * (o - 1))
	local crown = o >= 7 and 2.6 or 0
	local every = pick(C.BurstSeconds, o, 4)
	item.Footprint = Vector3.new(S, r2(H + flame + crown), S)
	item.Round = true
	item.Brazier = {
		Stand = S, Height = H, Flame = flame, Radius = R, Every = every, Rings = pick(C.Rings, o, 1),
		Delay = C.SecondDelay or 0.35, SecondFrac = C.SecondFrac or 0.5, Travel = C.RingSeconds or 0.55,
		Start = r2(S / 2 + 0.6), Targets = (C.MaxTargets or 6) + (C.MaxTargetsPerTier or 0) * (o - 1),
	}
	item.Stats.Damage = sig3(dps * (C.DpsFrac or 0.3) * every)
	item.RoleLabel, item.TrapUnit = "Flame Brazier", "BURST"
	item.RoleBlurb = "Bursts in a ring of fire that burns each monster it reaches"
end

local APPLY = { AxeArch = applyAxe, ShockFence = applyFence, Brazier = applyBrazier }
TrapRules.Kinds = { AxeArch = true, ShockFence = true, Brazier = true }

function TrapRules.Apply(item, rarity)
	local apply, C = APPLY[item.Kind], CFG[item.Kind]
	if not apply or not C or item.Category ~= "Structure" then return end
	item.Stats = item.Stats or {}
	apply(item, rarity.Order or 1, C, turretDps(item, rarity))
end

---------------------------------------------------------------- clocks

-- 0..1 from a placed structure's PlacedId (a GUID string): where in its swing an arch starts
function TrapRules.Phase(id)
	local s, h = tostring(id or ""), 0
	for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 1000003 end
	return h / 1000003
end

-- where blade b is in its swing at server time t, in full swings (one swing = there and back = 2 x A.Swing)
local function swingAt(A, t, phase, blade)
	return t / (2 * A.Swing) + phase + (blade - 1) * 0.25
end

-- the blade's angle from straight down (radians; + swings the head to the arch's +X)
function TrapRules.AxeAngle(A, t, phase, blade)
	return A.Theta * math.sin(TAU * (swingAt(A, t, phase, blade) % 1))
end

-- how far the arm's tip ranges along the arch's X between t0 and t1 (lo, hi; the ends of the swing count when it
-- turns round in between)
function TrapRules.AxeSweep(A, t0, t1, phase, blade)
	local u0, u1 = swingAt(A, t0, phase, blade), swingAt(A, t1, phase, blade)
	local base = math.floor(u0)
	u0, u1 = u0 - base, u1 - base
	local s0, s1 = math.sin(TAU * u0), math.sin(TAU * u1)
	local lo, hi = math.min(s0, s1), math.max(s0, s1)
	if math.floor(u1 - 0.25) > math.floor(u0 - 0.25) then hi = 1 end -- the +X end (sin = 1 at a quarter swing)
	if math.floor(u1 - 0.75) > math.floor(u0 - 0.75) then lo = -1 end -- the -X end
	return A.Arm * math.sin(A.Theta * lo), A.Arm * math.sin(A.Theta * hi)
end

-- which pass blade b is on at t: one pass is one way across, the count goes up at each end of the swing
function TrapRules.AxePass(A, t, phase, blade)
	return math.floor((swingAt(A, t, phase, blade) + 0.25) * 2)
end

-- seconds from t until the arm's tip next passes x along the arch (clients time an axe's sparks with it)
function TrapRules.AxeTimeTo(A, t, phase, blade, x)
	local k = math.asin(math.clamp(x / A.Arm, -1, 1)) / A.Theta
	k = math.asin(math.clamp(k, -1, 1))
	local u0 = swingAt(A, t, phase, blade) % 1
	local best = 1
	for _, a in ipairs({ k, math.pi - k }) do
		local du = (a / TAU - u0) % 1
		if du < best then best = du end
	end
	return best * 2 * A.Swing
end

-- the height above the ground of the arm's tip when the tip is at x along the arch (the bottom of its arc)
function TrapRules.AxeEdgeAt(A, x)
	local tip = A.Arm * math.sin(A.Theta)
	x = math.clamp(x, -tip, tip)
	return A.Pivot - math.sqrt(math.max(A.Arm * A.Arm - x * x, 0))
end

-- how far a brazier's ring of fire has run, a = 0..1 of its Travel (fast at first, slowing as it spreads)
function TrapRules.RingRadius(B, a)
	a = math.clamp(a, 0, 1)
	return B.Start + (B.Radius - B.Start) * (1 - (1 - a) * (1 - a))
end

---------------------------------------------------------------- texts

local function secs(x) return (string.format("%.2f", x):gsub("0+$", ""):gsub("%.$", "")) .. "s" end

-- Index tooltip: short lines (the card is narrow), Health is added by the caller
function TrapRules.Lines(item, st)
	local d = NumberFormat.Short(math.floor((st.Damage or 0) + 0.5))
	if item.Axe then
		local A = item.Axe
		return { "Chops monsters walking under it:", d .. " a chop, a swing every " .. secs(A.Swing),
			(#A.Blades > 1 and "Two blades, up to " or "Up to ") .. A.Targets .. " monsters a swing" }
	elseif item.Fence then
		local F = item.Fence
		return { "Zaps monsters crossing it, fliers too:", d .. " a zap, again after " .. secs(F.Zap),
			F.Chains > 0 and ("Each zap jumps to " .. F.Chains .. " more") or ("Up to " .. F.Zaps .. " zaps at once") }
	elseif item.Brazier then
		local B = item.Brazier
		return { "Bursts in a ring of fire:", d .. " to each monster, every " .. secs(B.Every),
			"Reach " .. B.Radius .. (B.Rings > 1 and ", two rings" or "") .. ", up to " .. B.Targets }
	end
	return {}
end

-- select card rows: { stat key, text } (SelectController maps the keys to icons and tooltips)
function TrapRules.Rows(item, st)
	local d = NumberFormat.Short(math.floor((st.Damage or 0) + 0.5))
	if item.Axe then
		local A = item.Axe
		local rows = { { "TrapHit", d .. " a chop" }, { "TrapEvery", "swing " .. secs(A.Swing) }, { "TrapTargets", "up to " .. A.Targets } }
		if #A.Blades > 1 then table.insert(rows, { "TrapBlades", "2 blades" }) end
		return rows
	elseif item.Fence then
		local F = item.Fence
		local rows = { { "TrapHit", d .. " a zap" }, { "TrapEvery", "again " .. secs(F.Zap) } }
		if F.Chains > 0 then table.insert(rows, { "TrapChains", "jumps " .. F.Chains }) end
		table.insert(rows, { "TrapAir", "hits fliers" })
		return rows
	elseif item.Brazier then
		local B = item.Brazier
		local rows = { { "TrapHit", d .. " a burst" }, { "TrapEvery", "every " .. secs(B.Every) }, { "TrapReach", B.Radius .. " reach" } }
		if B.Rings > 1 then table.insert(rows, { "TrapRings", "2 rings" }) end
		return rows
	end
	return {}
end

return TrapRules
