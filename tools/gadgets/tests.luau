--!nocheck
-- tests.luau: unit tests for the war bells and launch pads, outside Studio. Run from the repo root:
--   lune run tools/gadgets/tests.luau
-- They load the real code (whole modules, or functions cut out of the services by their text: if a cut fails, the code
-- moved and the test needs its markers updated):
--   A. target ranking (EnemyService findTarget + scan, PlacementService and Barracks providers, Lure, Fling: the
--      real code, cut out of the files): touching structure > soldier > bell > decoy > player
--   B. launch plans (Util.LaunchPadMath.Plan with the controller's own padSpec): lands on the roof, with numbers
--   C. the flight (the controller's own stepFlight with a fake physics loop): ends on the spot, lets go when knocked off
--   D. fling landings (LaunchPadMath.FlingLanding): never in a solid, through a wall, off the map or up a cliff
--   E. the server handlers (StructureEffectService Bell / LaunchPad / Remotes.LaunchPad) with fake services
local L = require("./loader")
local roblox, luau, fs = L.roblox, L.luau, L.fs
local V3, CF = roblox.Vector3.new, roblox.CFrame.new
local requireInst, shared = L.requireInst, L.shared

local pass, fail = 0, 0
local function check(name, cond, detail)
	if cond then
		pass += 1
	else
		fail += 1
		print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or ""))
	end
end
local function cut(src, from, to)
	local a = string.find(src, from, 1, true)
	assert(a, "no " .. from)
	local b = string.find(src, to, a + #from, true)
	assert(b, "no " .. to)
	return string.sub(src, a, b - 1)
end
local function loadWith(src, env, debugName)
	return luau.load(src, { debugName = debugName, environment = setmetatable(env, { __index = _G }) })()
end

local Gadgets = requireInst(shared.Data.Gadgets)
-- The launch pads left the game on 2026-12-31 (user request), but their code stays until the castle rework decides on
-- it. These five stand in for them, so that code is still checked. They go in before ItemCatalog reads the list.
for _, p in ipairs({ { "SpringBoard", 7.5, "Wood" }, { "CoilPad", 1400, "Metal" }, { "GalePad", 650000, "Sky" },
	{ "EruptionPad", 4.5e7, "Magma" }, { "CometPad", 4e14, "Crystal" } }) do
	table.insert(Gadgets.Items, { Id = p[1], Name = p[1], Category = "Structure", Chance = p[2], Description = "",
		Color = roblox.Color3.fromRGB(214, 160, 92), Kind = "LaunchPad", Style = p[3] })
end
local ItemCatalog = requireInst(shared.Util.ItemCatalog)
local GameConfig = requireInst(shared.Data.GameConfig)
local LPM = requireInst(shared.Util.LaunchPadMath)
local PAD, BELL = Gadgets.LaunchPad, Gadgets.Bell
local pads, bells = {}, {}
for _, it in ipairs(ItemCatalog.All) do
	if it.Kind == "LaunchPad" then table.insert(pads, it) elseif it.Kind == "Bell" then table.insert(bells, it) end
end
table.sort(pads, function(a, b) return a.Chance < b.Chance end)
table.sort(bells, function(a, b) return a.Chance < b.Chance end)

---------------------------------------------------------------- A. target ranking
-- The real code, cut out of the files: EnemyService findTarget and its target scan, PlacementService's structure
-- provider (with the bell as a lure) and its solids, BarracksService's soldier provider; CombatService is a fake that
-- finds a player when state.PlayerNear is set. Providers in the game's order: soldiers (AddTargetProviderFirst),
-- structures, players.
print("== A. target ranking")
local enemySrc = fs.readFile("src/ServerScriptService/Services/EnemyService.lua")
local placeSrc = fs.readFile("src/ServerScriptService/Services/PlacementService.lua")
local barracksSrc = fs.readFile("src/ServerScriptService/Services/BarracksService.lua")
local BarracksData = requireInst(shared.Data.Barracks)
local function loadArgs(src, env, debugName, ...)
	return luau.load(src, { debugName = debugName, environment = setmetatable(env, { __index = _G }) })(...)
end

local T = 100
local env = { os = { clock = function() return T end }, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, typeof = typeof }
local placed = {}
local placementProvider, solidP = loadArgs("local placed, nearestCell, GameConfig, PlacementService, shielded = ...\n"
	.. cut(placeSrc, "-- Flat distance from a point to the object's footprint rectangle", "function PlacementService:Init()")
	.. "\nreturn provider, solidProvider", env, "PlacementService provider", placed, function() return nil end, GameConfig, {},
	-- shielded (PlacementService, since 2026-12-17): a turret inside a standing spiked ring isn't a target
	function(obj) local r = obj.InRing; return r ~= nil and not r.Dead and placed[r.Id] == r end)
check("A solids provider uses the structure provider", solidP.TP == placementProvider)

local live = {}
local fakeES = { Solids = function() return solidP.Solids() end, GetEnemies = function() return live end }
local squads = {}
local soldierProvider = loadArgs("local aliveCount, squads, F, EnemyService, BarracksService = ...\n"
	.. cut(barracksSrc, "local function flat(v: Vector3)", "local function serverNow()")
	.. cut(barracksSrc, "local function enemyAlive(st)", "-- soldiers a squad keeps")
	.. cut(barracksSrc, "-- Is the monster touching a placed thing?", "------------------------------------------------------------------ the soldiers' side")
	.. "\nreturn provider", env, "Barracks provider", 1, squads, BarracksData.Fight, fakeES, {})

local playerRoot = { Name = "player" }
local combat = { -- CombatService's provider (fake): a player in reach when PlayerNear is set
	Find = function(state) return state.PlayerNear and playerRoot or nil end,
	Alive = function(_, state) return state.PlayerNear == true end,
}
local providers = { soldierProvider, placementProvider, combat }
local scan = loadArgs("local providers, solidProvider = ...\n"
	.. cut(enemySrc, "local function findTarget(state)", "-- Footprints monsters can't enter")
	.. "\nlocal function scan(s, now)\n"
	.. cut(enemySrc, "-- structures in the way (or attracting) and players in reach get attacked", "-- leave the gate route once a player is close")
	.. "\nend\nend\nreturn scan", env, "EnemyService scan", providers, solidP)

local function thing(name, x, z, sx, sz, extra)
	local o = { Item = { Name = name }, Kind = "Wall", Blocker = true, Model = { Parent = true }, Name = name,
		CFrame = CF(x, 3, z), Size = V3(sx, 6, sz) }
	for k, v in pairs(extra or {}) do o[k] = v end
	return o
end
local bell = thing("bell", 20, 0, 8, 8, { Kind = "Bell" }) -- 16 studs from the monster
local wall = thing("wall it touches", 3.5, 0, 2, 8) -- its edge 2.5 studs from the monster's middle (radius 2 + 0.75)
local decoy = thing("decoy", -20, 0, 2, 8, { Attract = 30 }) -- 19 studs away, pulls from 30
local soldier = { Name = "soldier", Pos = V3(0, 0, 6), Radius = 1, State = "Fight", Engaged = {}, Dead = false }
local squad = { ZoneR = 10, Rally = V3(0, 0, 10), Soldiers = { soldier } }

local n = 0
local function monster(opts)
	n += 1
	local s = { Model = "m" .. n, Radius = 2, Ground = V3(0, 0, 0), Data = {}, NextScan = 0 }
	for k, v in pairs(opts or {}) do s[k] = v end
	live[s.Model] = s
	return s
end
local function setup(list, withSoldier)
	table.clear(placed)
	for i, o in ipairs(list) do placed[i] = o end
	table.clear(squads)
	if withSoldier then squads[1] = squad end
	soldier.Engaged = {}
	T += 1 -- (past the solids' 0.2 s cache)
end
local function lured(s, untilT) s.LureObj, s.LureUntil = bell, untilT or (T + 5) return s end
local function name(t) return t and t.Name or "nothing" end

local cases = {
	-- { name, things placed, soldier?, monster options, lured?, want }
	{ "lured, nothing else -> the bell", { bell }, false, nil, true, bell },
	{ "lured, a player in reach -> the bell", { bell }, false, { PlayerNear = true }, true, bell },
	{ "lured, a decoy pulls it -> the bell (the latest call)", { bell, decoy }, false, nil, true, bell },
	{ "lured, touching a wall -> the wall", { bell, wall }, false, nil, true, wall },
	{ "lured, a soldier next to it -> the soldier", { bell }, true, nil, true, soldier },
	{ "lured, a soldier and touching a wall -> the wall", { bell, wall }, true, nil, true, wall },
	{ "lured, soldier + player + decoy -> the soldier", { bell, decoy }, true, { PlayerNear = true }, true, soldier },
	{ "not lured, a player in reach -> the player", { bell }, false, { PlayerNear = true }, false, playerRoot },
	{ "not lured, a decoy -> the decoy", { bell, decoy }, false, { PlayerNear = true }, false, decoy },
	{ "not lured, nothing -> nothing", { bell }, false, nil, false, nil },
	{ "lured ghost (Phase) -> not the bell", { bell }, false, { Data = { Abilities = { "Phase" } } }, true, nil },
	{ "lured flyer -> structures skipped", { bell }, false, { Data = { Flying = true }, PlayerNear = true }, true, playerRoot },
}
for _, c in ipairs(cases) do
	setup(c[2], c[3])
	local s = monster(c[4])
	if c[5] then lured(s) end
	scan(s, T)
	check("A " .. c[1], s.Target == c[6], name(s.Target))
end

do -- already busy when the bell rings (EnemyService:Lure sets NextScan = 0)
	setup({ bell }, false)
	local s = monster({ PlayerNear = true })
	scan(s, T)
	check("A on a player, then the bell rings -> turns on the bell", s.Target == playerRoot)
	lured(s)
	s.NextScan = 0
	scan(s, T)
	check("A ... -> the bell", s.Target == bell and s.TP == placementProvider, name(s.Target))

	setup({ bell }, true)
	local s2 = monster()
	scan(s2, T)
	lured(s2)
	s2.NextScan = 0
	scan(s2, T)
	check("A fighting a soldier, then the bell rings -> keeps the soldier", s2.Target == soldier, name(s2.Target))

	-- pushed against a room on its way (pushOut: held 0.5 s, touching it) -> hits the room, not the bell
	local room = thing("room it is pushed against", 4, 0, 4, 8, { Kind = "Room" }) -- edge 2 studs away: touching
	setup({ bell, room }, false)
	local s3 = lured(monster())
	s3.Target, s3.TP, s3.BlockedUntil = room, placementProvider, T + 0.5
	scan(s3, T)
	check("A held against a room -> keeps the room", s3.Target == room, name(s3.Target))

	-- a wall on the way: hits it, then back to the bell when it falls
	setup({ bell, wall }, false)
	local s4 = lured(monster())
	scan(s4, T)
	check("A wall on the way -> the wall", s4.Target == wall)
	placed[2], wall.Dead = nil, true -- (PlacementService:Remove takes it off the list, then marks it Dead)
	scan(s4, T + 0.3)
	check("A wall falls -> back to the bell", s4.Target == bell, name(s4.Target))
	wall.Dead = nil
end

do -- the lure runs out, or the bell falls
	setup({ bell }, false)
	local s = lured(monster({ PlayerNear = true }), T + 3)
	scan(s, T)
	check("A lured (player in reach) -> the bell", s.Target == bell)
	T += 3
	scan(s, T)
	check("A expired, bell far -> lets go, the player", s.Target == playerRoot and s.LureObj == nil, name(s.Target))

	setup({ bell }, false)
	local s2 = lured(monster(), T + 3)
	scan(s2, T)
	T += 3
	scan(s2, T)
	check("A expired, bell far, nobody near -> nothing", s2.Target == nil and s2.LureObj == nil, name(s2.Target))

	setup({ bell }, false)
	local s3 = lured(monster({ Ground = V3(13, 0, 0) }), T + 3) -- 3 studs from the bell: in reach (2 + 1.5), not touching
	scan(s3, T)
	check("A lured, in reach -> the bell", s3.Target == bell)
	T += 3
	scan(s3, T)
	check("A expired, bell in reach -> keeps hitting it", s3.Target == bell and s3.LureObj == nil, name(s3.Target))
	s3.PlayerNear = true
	scan(s3, T + 0.3)
	check("A ... a player comes -> the player (the bell isn't in its way)", s3.Target == playerRoot, name(s3.Target))

	setup({ bell }, false)
	local s4 = lured(monster({ Ground = V3(14, 0, 0) })) -- touching the bell
	scan(s4, T)
	T += 6
	s4.PlayerNear = true
	scan(s4, T)
	check("A expired, touching the bell -> keeps hitting it", s4.Target == bell, name(s4.Target))

	setup({ bell }, false)
	local s5 = lured(monster({ PlayerNear = true }))
	scan(s5, T)
	placed[1], bell.Dead = nil, true
	scan(s5, T + 0.3)
	check("A bell destroyed -> lets go, the player", s5.Target == playerRoot and s5.LureObj == nil, name(s5.Target))
	bell.Dead = nil
end

do -- EnemyService:Lure / :Fling
	local tp = placementProvider
	T = 100
	local liveL = {}
	-- (Lure's stop and Fling pay from the monsters' grit since 2026-12-31: the real Grit block comes along)
	local envL = { EnemyService = {}, enemies = liveL, targetable = {}, heldCount = 0, count = 100, waveNow = 1, Vector3 = roblox.Vector3,
		os = { clock = function() return T end }, workspace = { GetServerTimeNow = function() return T end },
		Grit = requireInst(shared.Util.Grit), LaunchPadMath = LPM, TurretActRules = requireInst(shared.Data.TurretActRules),
		flat = function(v) return V3(v.X, 0, v.Z) end }
	local src = cut(enemySrc, "local function gritOf(", "-- Things enemies attack (structures from PlacementService") .. "\nsolidProvider = ...\n"
		.. cut(enemySrc, "function EnemyService:Lure(", "-- Launch pads (StructureEffectService") ..
		cut(enemySrc, "function EnemyService:Fling(", "-- Who the enemies hunt") .. "\nreturn EnemyService, function(v) solidProvider = v end"
	local ES, setSP = luau.load(src, { debugName = "EnemyService gadgets", environment = setmetatable(envL, { __index = _G }) })({ TP = tp })
	local function live(st) -- a living monster; its model only takes attributes
		st.Model = { SetAttribute = function() end }
		liveL[st.Model] = st
		return st
	end
	local s = live({ Data = {}, Ground = V3(0, 0, 0) })
	local flyer = live({ Data = { Flying = true }, Ground = V3(0, 0, 0) })
	check("A Lure flyer refused", ES:Lure(flyer, bell, 105) == false)
	check("A Lure unknown monster refused", ES:Lure({ Model = "gone", Data = {} }, bell, 105) == false)
	check("A Lure ok", ES:Lure(s, bell, 105, 0.5, 2.5) == true and s.LureObj == bell and s.LureUntil == 105 and s.NextScan == 0)
	check("A Lure stop holds it", s.HoldUntil == 100.5, s.HoldUntil)
	T = 101
	ES:Lure(s, bell, 106, 0.5, 2.5)
	check("A Lure stop immune for 2.5 s after", s.HoldUntil == 100.5, s.HoldUntil)
	T = 103.1
	ES:Lure(s, bell, 108, 0.5, 2.5)
	check("A Lure stop again after the immunity", math.abs(s.HoldUntil - 103.6) < 1e-9, s.HoldUntil)
	setSP(nil)
	check("A Lure without structures refused", ES:Lure(s, bell, 110) == false)
	setSP({ TP = tp })
	-- two bells: a monster answering one only follows another's call if that one is nearer
	local far = thing("far bell", -40, 0, 8, 8, { Kind = "Bell" }) -- 36 studs away (the bell is 16)
	local m = live({ Data = {}, Ground = V3(0, 0, 0) })
	T = 300
	ES:Lure(m, bell, T + 5)
	check("A two bells: the far one's call is ignored", ES:Lure(m, far, T + 5) == false and m.LureObj == bell)
	check("A two bells: the near one calls again (extends)", ES:Lure(m, bell, T + 6) == true and m.LureUntil == T + 6)
	m.LureObj, m.LureUntil = far, T + 5
	check("A two bells: the near one takes it from the far one", ES:Lure(m, bell, T + 5) == true and m.LureObj == bell)
	T += 6 -- the lure ran out
	check("A two bells: after the lure, the far one may call", ES:Lure(m, far, T + 5) == true and m.LureObj == far)
	m.LureObj, m.LureUntil, bell.Dead = bell, T + 5, true
	check("A two bells: the bell fell, the far one may call", ES:Lure(m, far, T + 5) == true and m.LureObj == far)
	bell.Dead = nil
	T = 200
	local s2 = live({ Data = {}, Ground = V3(5, 1, 5) })
	check("A Fling ok", ES:Fling(s2, V3(5, 1, 30), 8, 0.6, 0.35) == true)
	check("A Fling sets the arc", s2.Knock and s2.Knock.Arc == 8 and s2.Knock.From == V3(5, 1, 5) and s2.Knock.To == V3(5, 1, 30))
	check("A Fling holds it until it lands + stun", math.abs(s2.HoldUntil - 200.95) < 1e-9, s2.HoldUntil)
	check("A Fling refused while in the air", ES:Fling(s2, V3(0, 0, 0), 8, 0.6) == false)
end

---------------------------------------------------------------- B. launch plans
print("== B. launch plans")
local ctrlSrc = fs.readFile("src/StarterPlayer/StarterPlayerScripts/Controllers/LaunchPadController.lua")
local padSpec = loadWith(cut(ctrlSrc, "local function padSpec(", "local function addTop(") .. "\nreturn padSpec",
	{ PAD = PAD, CFrame = roblox.CFrame }, "padSpec")

local BODY, DROP = V3(1.8, 4, 1.8), 0.2
-- world: boxes { Min, Max } (rooms, walls) and the ground at y = 0
local function overlaps(c, half, b)
	return c.X + half.X > b.Min.X and c.X - half.X < b.Max.X and c.Y + half.Y > b.Min.Y and c.Y - half.Y < b.Max.Y
		and c.Z + half.Z > b.Min.Z and c.Z - half.Z < b.Max.Z
end
local function makeBlocked(boxes)
	return function(a, b)
		local d = b - a
		local n = math.max(1, math.ceil(d.Magnitude / 0.2))
		for k = 1, n do
			local c = a + d * (k / n) - V3(0, DROP, 0)
			if c.Y - BODY.Y / 2 < 0 then return true end -- into the ground
			for _, box in ipairs(boxes) do
				if overlaps(c, BODY / 2, box) then return true end
			end
		end
		return false
	end
end
local function room(cx, cz, w, h)
	return { Min = V3(cx - w / 2, 0, cz - w / 2), Max = V3(cx + w / 2, h, cz + w / 2) }
end
local function surfaceOf(b)
	local c = (b.Min + b.Max) / 2
	return { CF = CF(c.X, b.Max.Y, c.Z), HX = (b.Max.X - b.Min.X) / 2, HZ = (b.Max.Z - b.Min.Z) / 2, Box = b }
end
local function flatGround() return 0 end

local function planFor(item, boxes, extra)
	local size = item.Footprint
	local hbCF = CF(0, size.Y / 2, 0) -- pad on the ground at the origin, arrows to -Z
	local spec = padSpec(item, hbCF, size)
	local surfaces = {}
	for _, b in ipairs(boxes) do if b.Roof ~= false then table.insert(surfaces, surfaceOf(b)) end end
	local env = { Start = spec.CF.Position + V3(0, PAD.RootHeight, 0), RootHeight = PAD.RootHeight, Blocked = makeBlocked(boxes),
		Ground = flatGround }
	for k, v in pairs(extra or {}) do env[k] = v end
	return LPM.Plan(spec, surfaces, env), spec
end

print(("%-12s %-9s %6s %6s %6s %7s %6s %6s %8s"):format("pad", "tier", "range", "dist", "rise", "speed", "time", "apex", "miss"))
for _, item in ipairs(pads) do
	local P = item.Pad
	-- a room 12 wide and 9 tall, 0.6 of the range ahead
	local d = math.floor(P.Range * 0.6)
	local r = room(0, -d, 12, 9)
	local arc, spec = planFor(item, { r })
	check("B " .. item.Id .. " lands on the roof", arc and arc.Kind == "Roof", arc and arc.Kind)
	if arc then
		local P1 = V3(0, 9 + PAD.RootHeight, -d)
		check("B " .. item.Id .. " aims at the roof's centre", (arc.P1 - P1).Magnitude < 1e-3, arc.P1)
		-- free flight from V0 under the pad's gravity (fine Euler steps) ends on the spot
		local p, v, t, dt = arc.P0, arc.V0, 0, 1 / 2000
		local apex = p.Y
		while t + dt <= arc.T do
			v = v - V3(0, arc.G * dt, 0)
			p = p + v * dt
			t += dt
			apex = math.max(apex, p.Y)
		end
		local rem = arc.T - t
		v = v - V3(0, arc.G * rem, 0)
		p = p + v * rem
		local miss = (p - P1).Magnitude
		check("B " .. item.Id .. " free flight lands within 0.1 stud", miss < 0.1, miss)
		check("B " .. item.Id .. " closed form At(T) = P1", (LPM.At(arc, arc.T) - P1).Magnitude < 1e-3) -- (Vector3 is 32-bit)
		check("B " .. item.Id .. " path clear of the room", not makeBlocked({ r })(arc.P0, arc.P0) and not LPM.ArcBlocked(arc, 200, makeBlocked({ r })))
		print(("%-12s %-9s %6d %6d %6.1f %7.1f %6.2f %6.1f %8.4f"):format(item.Id, item.Rarity, P.Range, d, 9 - spec.CF.Y,
			arc.V0.Magnitude, arc.T, arc.Top - spec.CF.Y, miss))
	end
end

do -- the rules, on the Common and the Divine pad
	for _, item in ipairs({ pads[1], pads[#pads] }) do
		local P = item.Pad
		local id = item.Id
		local a = planFor(item, { room(0, 25, 12, 9) }) -- behind the pad
		check("B " .. id .. " roof behind -> ground ahead", a and a.Kind == "Ground" and a.P1.Z < 0, a and a.Kind)
		if a then
			local gd = math.abs(a.P1.Z)
			check("B " .. id .. " ground landing at GroundFrac x Range", math.abs(gd - P.Range * PAD.GroundFrac) < 1e-3, gd)
		end
		a = planFor(item, { room(math.tan(math.rad(PAD.ConeDeg + 8)) * 25, -25, 8, 9) })
		check("B " .. id .. " roof outside the cone -> ground", a and a.Kind == "Ground")
		a = planFor(item, { room(math.tan(math.rad(PAD.ConeDeg - 8)) * 25, -25, 8, 9) })
		check("B " .. id .. " roof inside the cone -> roof", a and a.Kind == "Roof")
		a = planFor(item, { room(0, -(P.Range + 3), 8, 9) })
		check("B " .. id .. " roof past the range -> ground", a and a.Kind == "Ground")
		a = planFor(item, { room(0, -20, 12, P.MaxRise + item.Footprint.Y + 2) })
		check("B " .. id .. " roof too high -> not that roof", not (a and a.Kind == "Roof"))
		local near, far = room(0, -18, 10, 9), room(0, -32, 10, 12)
		a = planFor(item, { far, near })
		check("B " .. id .. " two roofs -> the nearer", a and a.Kind == "Roof" and math.abs(a.P1.Z + 18) < 1e-6, a and a.P1)
		-- a tall wall in the way: the arc goes higher, or it takes another way
		local target = room(0, -30, 10, 9)
		local wallBox = { Min = V3(-8, 0, -17), Max = V3(8, 24, -16), Roof = false }
		local plain = planFor(item, { target })
		a = planFor(item, { target, wallBox })
		check("B " .. id .. " wall in the way -> still the roof", a and a.Kind == "Roof", a and a.Kind)
		if a and plain then
			check("B " .. id .. " wall in the way -> a higher arc", a.Top > plain.Top + 1, ("%.1f vs %.1f"):format(a.Top, plain.Top))
			check("B " .. id .. " wall in the way -> arc clears it", not LPM.ArcBlocked(a, 400, makeBlocked({ target, wallBox })))
		end
		-- a wall too tall to get over: no roof, and the ground way is blocked too -> ground shorter or nothing
		local huge = { Min = V3(-30, 0, -12), Max = V3(30, 120, -11), Roof = false }
		a = planFor(item, { target, huge })
		check("B " .. id .. " unclimbable wall -> never through it", a == nil or not LPM.ArcBlocked(a, 400, makeBlocked({ target, huge })))
		-- the roof's centre is taken (a turret): a quarter spot
		a = planFor(item, { room(0, -26, 14, 9) }, { SpotOk = function(p) return math.abs(p.X) > 0.5 or math.abs(p.Z + 26) > 0.5 end })
		check("B " .. id .. " centre taken -> another spot on that roof", a and a.Kind == "Roof" and (math.abs(a.P1.X) > 1 or math.abs(a.P1.Z + 26) > 1)
			and math.abs(a.P1.X) <= 7 - PAD.EdgeMargin + 1e-6 and math.abs(a.P1.Z + 26) <= 7 - PAD.EdgeMargin + 1e-6, a and a.P1)
		-- no open ground at the full distance: shorter
		a = planFor(item, {}, { Ground = function(x, z) if math.abs(z) > P.Range * PAD.GroundFrac * 0.9 then return nil end return 0 end })
		check("B " .. id .. " no ground at full distance -> shorter", a and a.Kind == "Ground" and math.abs(a.P1.Z) < P.Range * PAD.GroundFrac * 0.9)
		a = planFor(item, {}, { Ground = function() return nil end })
		check("B " .. id .. " nowhere -> nil", a == nil)
		-- a crowded base: 12 roofs in the cone, every way onto them blocked -> at most MaxTargets roofs tried
		local roofs, calls = {}, 0
		for k = 1, 12 do table.insert(roofs, room((k % 3 - 1) * 4, -(8 + k * 2.2), 5, 9)) end
		local blockedAll = function() calls += 1 return true end
		a = planFor(item, roofs, { Blocked = blockedAll, Ground = function() return nil end })
		local spec = padSpec(item, CF(0, item.Footprint.Y / 2, 0), item.Footprint)
		check("B " .. id .. " crowded base -> at most MaxTargets roofs tried", a == nil and spec.MaxTargets == PAD.MaxTargets
			and calls == PAD.MaxTargets * PAD.Lift.Tries, calls)
	end
end

---------------------------------------------------------------- C. the flight
print("== C. the flight")
do
	local fenv = { LaunchPadMath = LPM, PAD = PAD, V3 = V3, math = math,
		AudioController = { Play = function() end }, Haptic = { Play = function() end }, CameraShake = { Shake = function() end },
		os = { clock = function() return 0 end } }
	local stepFlight, setFlight, getFlight = loadWith("local flight, readyAt = nil, 0\n" .. cut(ctrlSrc, "local function endFlight(", "local function launch(")
		.. "\nreturn stepFlight, function(f) flight = f end, function() return flight end", fenv, "stepFlight")
	local function fly(arc, dts, knock)
		local hrp = { Parent = true, Anchored = false, Position = arc.P0, AssemblyLinearVelocity = V3(0, 0, 0) }
		local lv = { VectorVelocity = arc.V0, Destroy = function(self) self.Gone = true end }
		setFlight({ Arc = arc, T = 0, Lv = lv, Att = { Destroy = function() end }, Hrp = hrp, Hum = { Health = 100 } })
		local frames, maxErr = 0, 0
		while getFlight() and frames < 2000 do
			frames += 1
			local dt = dts[(frames - 1) % #dts + 1]
			stepFlight(dt)
			if not getFlight() then break end
			local v = lv.VectorVelocity
			if knock and frames >= knock.At and frames < knock.At + knock.Frames then v = V3(0, 0, 0) end
			hrp.Position = hrp.Position + v * math.max(dt, 1 / 240)
			local t = math.min(getFlight().T, arc.T)
			maxErr = math.max(maxErr, (LPM.At(arc, t) - hrp.Position).Magnitude)
		end
		return hrp, lv, frames, maxErr
	end
	for _, item in ipairs(pads) do
		local arc = planFor(item, { room(0, -math.floor(item.Pad.Range * 0.6), 12, 9) })
		for _, dts in ipairs({ { 1 / 60 }, { 1 / 240 }, { 1 / 30, 1 / 90, 1 / 45, 1 / 144 } }) do
			local hrp, lv, frames, maxErr = fly(arc, dts)
			local miss = (hrp.Position - arc.P1).Magnitude
			check(("C %s dt %.4f lands on the spot"):format(item.Id, dts[1]), miss < 1e-3 and lv.Gone, miss)
			check(("C %s dt %.4f follows the arc"):format(item.Id, dts[1]), maxErr < 1e-3, maxErr)
			check(("C %s dt %.4f set down gently"):format(item.Id, dts[1]), hrp.AssemblyLinearVelocity == V3(0, -4, 0))
		end
		-- knocked: held still for 30 frames (blocked by something) -> lets go once it is OffPlan off the arc
		local hrp, lv, frames = fly(arc, { 1 / 60 }, { At = 10, Frames = 30 })
		check("C " .. item.Id .. " held up -> lets go, no landing", lv.Gone and hrp.AssemblyLinearVelocity ~= V3(0, -4, 0) and frames < 60, frames)
	end
	-- the speed cap: never pushes harder than the arc speed x1.25 + 10
	local arc = planFor(pads[#pads], { room(0, -40, 12, 9) })
	local hrp = { Parent = true, Anchored = false, Position = arc.P0 + V3(0, -5, 0), AssemblyLinearVelocity = V3(0, 0, 0) }
	local lv = { VectorVelocity = arc.V0, Destroy = function() end }
	setFlight({ Arc = arc, T = 0.2, Lv = lv, Att = { Destroy = function() end }, Hrp = hrp, Hum = { Health = 100 } })
	hrp.Position = LPM.At(arc, 0.2) - V3(0, 6, 0) -- 6 studs under the arc (OffPlan is 7)
	stepFlight(1 / 60)
	local cap = LPM.VelocityAt(arc, 0.2 + 1 / 60).Magnitude * 1.25 + 10
	check("C catch-up speed capped", lv.VectorVelocity.Magnitude <= cap * 1.0001, ("%.0f <= %.0f"):format(lv.VectorVelocity.Magnitude, cap))
end

---------------------------------------------------------------- D. fling landings
print("== D. fling landings")
do
	math.randomseed(20261216)
	local rng = {
		NextNumber = function(_, a, b) a, b = a or 0, b or 1 return a + (b - a) * math.random() end,
		NextInteger = function(_, a, b) return math.random(a, b) end,
	}
	local trials, landed, refused, bad = 3000, 0, 0, 0
	local worstClimb, longest = 0, 0
	-- does a monster's disc (radius r) at (x, z) overlap solid b? (the true shape: closer than r to the box)
	local function inBox(b, x, z, r)
		if b.Round then return (V3(x - b.X, 0, z - b.Z)).Magnitude < b.Reach + r end
		local lp = b.CF:PointToObjectSpace(V3(x, b.CF.Y, z))
		local dx, dz = math.max(math.abs(lp.X) - b.HX, 0), math.max(math.abs(lp.Z) - b.HZ, 0)
		return dx * dx + dz * dz < r * r
	end
	-- PathInSolid against brute force: the stretch it gives is where InSolid says the path is inside
	local mism = 0
	for _ = 1, 4000 do
		local x, z = rng:NextNumber(-20, 20), rng:NextNumber(-20, 20)
		local round = rng:NextNumber() < 0.25
		local hx, hz = rng:NextNumber(0.3, 8), rng:NextNumber(0.3, 8)
		local b = { CF = CF(x, 0, z) * roblox.CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), X = x, Z = z, HX = hx, HZ = round and hx or hz,
			Reach = round and hx or math.sqrt(hx * hx + hz * hz), Round = round }
		local x0, z0, x1, z1 = rng:NextNumber(-30, 30), rng:NextNumber(-30, 30), rng:NextNumber(-30, 30), rng:NextNumber(-30, 30)
		local r = rng:NextNumber(0.5, 3)
		local k0, k1 = LPM.PathInSolid(b, x0, z0, x1, z1, r)
		for i = 0, 200 do
			local k = i / 200
			local inside = LPM.InSolid(b, x0 + (x1 - x0) * k, z0 + (z1 - z0) * k, r)
			local said = k0 ~= nil and k >= k0 - 1e-6 and k <= k1 + 1e-6
			local edge = k0 ~= nil and (math.abs(k - k0) < 0.006 or math.abs(k - k1) < 0.006)
			if inside ~= said and not edge then mism += 1 end
		end
	end
	check("D PathInSolid matches InSolid along 4000 random paths", mism == 0, mism)
	for i = 1, trials do
		-- a hilly patch of ground, some rooms / walls / rings (turned), a monster on a pad
		local hills = {}
		for _ = 1, 4 do table.insert(hills, { X = rng:NextNumber(-80, 80), Z = rng:NextNumber(-80, 80), H = rng:NextNumber(-10, 25), R = rng:NextNumber(10, 40) }) end
		local function groundY(x, z)
			if x * x + z * z > 470 * 470 then return nil end -- off the map edge: no ground there
			local y = 0
			for _, h in ipairs(hills) do
				local d = math.sqrt((x - h.X) ^ 2 + (z - h.Z) ^ 2)
				if d < h.R then y += h.H * (1 - d / h.R) end
			end
			return y
		end
		local solids = {}
		for _ = 1, rng:NextInteger(2, 16) do
			local x, z = rng:NextNumber(-60, 60), rng:NextNumber(-60, 60)
			local round = rng:NextNumber() < 0.2
			local hx, hz = rng:NextNumber(0.5, 12), rng:NextNumber(0.5, 12)
			local cf = CF(x, groundY(x, z) or 0, z) * roblox.CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
			table.insert(solids, { CF = cf, X = x, Z = z, HX = round and hx or hx, HZ = round and hx or hz,
				Reach = round and hx or math.sqrt(hx * hx + hz * hz), Round = round, Top = cf.Y + rng:NextNumber(1, 30) })
		end
		local fromXZ = i % 50 == 0 and V3(rng:NextNumber(400, 460), 0, 0) or V3(rng:NextNumber(-50, 50), 0, rng:NextNumber(-50, 50))
		local from = V3(fromXZ.X, groundY(fromXZ.X, fromXZ.Z) or 0, fromXZ.Z)
		local a = rng:NextNumber(0, 2 * math.pi)
		local dir = V3(math.cos(a), 0, math.sin(a))
		local item = pads[rng:NextInteger(1, #pads)]
		local r = rng:NextNumber(1, 4)
		local o = { MinDist = PAD.MinFling, Radius = r, MaxRadius = PAD.FlingMaxRadius, MaxClimb = PAD.FlingMaxClimb, Solids = solids,
			GroundY = groundY, ArcFrac = PAD.FlingArc.Frac, ArcMin = PAD.FlingArc.Min, ArcMax = PAD.FlingArc.Max }
		local to, d, arcH = LPM.FlingLanding(from, dir, item.Pad.Fling, o)
		if not to then
			refused += 1
		else
			landed += 1
			local why = nil
			if to.X * to.X + to.Z * to.Z > PAD.FlingMaxRadius ^ 2 then why = "off the map" end
			local gy = groundY(to.X, to.Z)
			if not gy or math.abs(gy - to.Y) > 1e-2 then why = "not on the ground" end
			if math.abs(to.Y - from.Y) > PAD.FlingMaxClimb then why = "up a cliff" end
			for _, b in ipairs(solids) do
				if inBox(b, to.X, to.Z, r) then why = "inside a solid" end
			end
			-- the body clears every solid it passes over, checked every 0.25 studs
			local n = math.ceil(d / 0.25)
			for k = 1, n - 1 do
				local f = k / n
				local px, pz = from.X + (to.X - from.X) * f, from.Z + (to.Z - from.Z) * f
				local y = LPM.FlingHeight(from, to, arcH, f)
				for _, b in ipairs(solids) do
					if inBox(b, px, pz, r) and y < b.Top then why = ("through a solid at %.2f of the way"):format(f) end
				end
			end
			if why then
				bad += 1
				if bad <= 5 then print("  bad landing:", why, from, to, d) end
			end
			worstClimb = math.max(worstClimb, math.abs(to.Y - from.Y))
			longest = math.max(longest, d)
		end
	end
	check("D no unsafe landing in " .. trials .. " throws", bad == 0, bad)
	print(("  %d landed, %d refused (no safe spot: the monster stays), worst climb %.1f, longest %.1f"):format(landed, refused, worstClimb, longest))
	-- a thin wall right behind the pad: never thrown through it
	local wallSolid = { CF = CF(0, 0, 8), X = 0, Z = 8, HX = 10, HZ = 0.5, Reach = math.sqrt(100.25), Top = 12 }
	local to = LPM.FlingLanding(V3(0, 0, 0), V3(0, 0, 1), 30, { MinDist = 6, Radius = 1, MaxRadius = 460, MaxClimb = 12,
		Solids = { wallSolid }, GroundY = function() return 0 end, ArcFrac = 0.45, ArcMin = 4, ArcMax = 18 })
	local through = to and to.Z > 8 and to.X > -11 and to.X < 11
	check("D thin wall behind -> not thrown through it", not through, to)
	-- boxed in on every side, with no room inside for a throw of MinDist: stays (nil)
	local box = {}
	for _, s in ipairs({ { 0, 5, 6, 1 }, { 0, -5, 6, 1 }, { 5, 0, 1, 6 }, { -5, 0, 1, 6 } }) do
		table.insert(box, { CF = CF(s[1], 0, s[2]), X = s[1], Z = s[2], HX = s[3], HZ = s[4], Reach = math.sqrt(s[3] ^ 2 + s[4] ^ 2), Top = 40 })
	end
	to = LPM.FlingLanding(V3(0, 0, 0), V3(0, 0, 1), 30, { MinDist = 6, Radius = 1, MaxRadius = 460, MaxClimb = 12, Solids = box,
		GroundY = function() return 0 end, ArcFrac = 0.45, ArcMin = 4, ArcMax = 18 })
	check("D boxed in -> not thrown", to == nil, to)
end

---------------------------------------------------------------- E. the server handlers
print("== E. server handlers")
do
	local T = 1000
	local enemies = {}
	local log = { Lure = {}, Fling = {}, Damage = {}, Delays = {}, Prints = {} }
	local solids = {}
	local FakeEnemy = {
		GetEnemies = function() return enemies end,
		Lure = function(_, s, obj, untilT, stop, immune)
			if s.Data.Flying then return false end
			table.insert(log.Lure, { S = s, Until = untilT, Stop = stop, Immune = immune })
			return true
		end,
		Fling = function(_, s, to, arc, dur, stun)
			if s.Knock then return false end
			s.Knock = { To = to, Arc = arc, Dur = dur }
			table.insert(log.Fling, { S = s, To = to, Arc = arc, Dur = dur, Stun = stun })
			return true
		end,
		Solids = function() return solids end,
		GroundY = function() return 0 end,
		Damage = function(_, s, amount, source)
			table.insert(log.Damage, { S = s, Amount = amount, Source = source })
			s.Health -= amount
			if s.Health <= 0 then enemies[s.Model] = nil return true end
			return false
		end,
	}
	local placedById, onAdded = {}, nil
	local FakePlacement = {
		OnAdded = function(_, f) onAdded = f end,
		OnRemoved = function() end,
		Get = function(_, id) return placedById[id] end,
	}
	local remoteHandler
	local remotesFolder = { FindFirstChild = function() return nil end }
	local fakeRS = { WaitForChild = function(self, name)
		if name == "Shared" then return shared end
		if name == "Remotes" then return remotesFolder end
	end }
	local fakeGame = { GetService = function(_, name)
		if name == "ReplicatedStorage" then return fakeRS end
		if name == "RunService" then return { IsStudio = function() return true end } end
	end }
	local serviceScript = { Parent = { EnemyService = "ES", PlacementService = "PS" } }
	local env = {
		game = fakeGame, script = serviceScript, workspace = {},
		require = function(x)
			if x == "ES" then return FakeEnemy end
			if x == "PS" then return FakePlacement end
			return requireInst(x)
		end,
		Instance = { new = function(class)
			assert(class == "RemoteEvent")
			return { OnServerEvent = { Connect = function(_, f) remoteHandler = f end } }
		end },
		task = {
			spawn = function() end,
			delay = function(t, f) table.insert(log.Delays, { At = T + t, F = f }) end,
			wait = function() end,
		},
		print = function(s) table.insert(log.Prints, s) end,
		os = { clock = function() return T end },
		Vector3 = roblox.Vector3, CFrame = roblox.CFrame, typeof = typeof, warn = print, math = math, table = table, string = string,
	}
	local SES = loadWith(fs.readFile("src/ServerScriptService/Services/StructureEffectService.lua"), env, "StructureEffectService")
	SES:Init()
	check("E remote made", remoteHandler ~= nil)
	local H = SES.Handlers

	local function model()
		return { Parent = true, Attr = {}, SetAttribute = function(self, k, v) self.Attr[k] = v end }
	end
	local owner = { Name = "Tester", UserId = 77 }
	local function place(item, pos)
		local obj = { Id = item.Id .. "#" .. tostring(math.random(1, 1e9)), Item = item, Kind = item.Kind, Category = "Structure", Owner = owner,
			CFrame = CF(pos.X, item.Footprint.Y / 2, pos.Z), Size = item.Footprint, Stats = item.Stats, Model = model() }
		placedById[obj.Id] = obj
		onAdded(obj)
		return obj
	end
	local nextId = 0
	local function addMonster(x, z, opts)
		nextId += 1
		local s = { Model = "mon" .. nextId, Ground = V3(x, 0, z), Radius = 2, Height = 2.5, Health = 1e12,
			Data = { Flying = opts and opts.Flying, IsBoss = opts and opts.Boss, Abilities = opts and opts.Phase and { "Phase" } or nil },
			Points = { V3(x, 0, z - 300) }, Facing = V3(0, 0, 1) }
		enemies[s.Model] = s
		return s
	end

	-- the bell: Mythic (stops monsters) with a mixed crowd
	local thunder
	for _, b in ipairs(bells) do if b.Id == "ThunderclapBell" then thunder = b end end
	local bellObj = place(thunder, V3(0, 0, 0))
	local R = thunder.Stats.LureRadius
	for k = 1, 10 do addMonster(R * 0.5 * math.cos(k), R * 0.5 * math.sin(k)) end
	local boss = addMonster(R * 0.3, 0, { Boss = true })
	addMonster(0, R * 0.4, { Flying = true })
	addMonster(-R * 0.4, 0, { Phase = true })
	addMonster(R + 10, 0) -- out of reach
	H.Bell.Run(bellObj, T, enemies, 0.25)
	check("E bell lures 10 + the boss", #log.Lure == 11, #log.Lure)
	local bossLure, stops = nil, 0
	for _, l in ipairs(log.Lure) do
		if l.S == boss then bossLure = l end
		if l.Stop and l.Stop > 0 then stops += 1 end
	end
	check("E bell: boss lured for BossLure of the time, never stopped", bossLure and math.abs((bossLure.Until - T) - thunder.Bell.Lure * BELL.BossLure) < 1e-9
		and bossLure.Stop == 0)
	check("E bell: Mythic stops the others", stops == 10 and thunder.Bell.Stop > 0, stops)
	check("E bell: clients told R11", string.match(bellObj.Model.Attr.StructureFx or "", ";R11$") ~= nil, bellObj.Model.Attr.StructureFx)
	table.clear(log.Lure)
	T += 0.25
	H.Bell.Run(bellObj, T, enemies, 0.25)
	check("E bell: no ring before Every", #log.Lure == 0)
	T += thunder.Bell.Every
	H.Bell.Run(bellObj, T, enemies, 0.25)
	check("E bell: rings again after Every", #log.Lure == 11, #log.Lure)
	-- a crowd bigger than MaxLured
	table.clear(enemies)
	table.clear(log.Lure)
	for k = 1, 220 do addMonster((k % 15) * 2 - 15, math.floor(k / 15) * 2 - 15) end
	T += thunder.Bell.Every
	H.Bell.Run(bellObj, T, enemies, 0.25)
	check("E bell: at most MaxLured a ring", #log.Lure == BELL.MaxLured, #log.Lure)
	-- quiet when nothing is near; once its ring is due it rings the moment one comes
	table.clear(enemies)
	table.clear(log.Lure)
	T += thunder.Bell.Every + 0.25
	H.Bell.Run(bellObj, T, enemies, 0.25)
	addMonster(5, 5)
	T += 0.25
	H.Bell.Run(bellObj, T, enemies, 0.25)
	check("E bell: rings as soon as one comes", #log.Lure == 1)
	T += BELL.LogSeconds + thunder.Bell.Every
	H.Bell.Run(bellObj, T, enemies, 0.25)
	local found = false
	for _, p in ipairs(log.Prints) do if string.find(p, "Thunderclap Bell", 1, true) and string.find(p, "lured", 1, true) then found = true print("  log: " .. p) end end
	check("E bell: Studio log line", found)

	-- the pad: the Common one, 8 monsters on it + a boss + a flyer. Since 2026-12-17 ("anyone who steps on it getse
	-- launched, no cool down") a pad throws every ground monster on it at once and never recharges; only a monster that
	-- just landed waits FlingImmune (until then: Batch monsters at a time, then Recharge seconds).
	table.clear(enemies)
	local spring = pads[1]
	check("E pad: no Batch or Recharge in the item any more", spring.Pad.Batch == nil and spring.Pad.Recharge == nil)
	local padObj = place(spring, V3(100, 0, 0))
	local onPad = {}
	for k = 1, 8 do table.insert(onPad, addMonster(100 + (k % 3) - 1, (k % 4) - 1.5)) end
	local pBoss = addMonster(100, 0.5, { Boss = true })
	local pFly = addMonster(100.5, 0, { Flying = true })
	addMonster(100, 30) -- off the pad
	table.clear(log.Fling)
	H.LaunchPad.Run(padObj, T, enemies, 0.25)
	local thrown = #log.Fling
	check("E pad: throws every ground monster on it at once", thrown == #onPad, thrown)
	local okKinds = true
	for _, f in ipairs(log.Fling) do
		if f.S == pBoss or f.S == pFly then okKinds = false end
		if f.To.Z >= f.S.Ground.Z then okKinds = false end -- back towards the rift (-Z here)
	end
	check("E pad: never bosses or flyers, always back towards the rift", okKinds)
	check("E pad: clients told M" .. thrown, string.match(padObj.Model.Attr.StructureFx or "", ";M" .. thrown .. "$") ~= nil, padObj.Model.Attr.StructureFx)
	-- landing damage after the flight
	local nd = #log.Damage
	local delays = log.Delays
	check("E pad: one landing per throw", #delays == thrown, #delays)
	-- one of them dies in the air (killed by a turret): no landing damage for it
	enemies[log.Fling[1].S.Model] = nil
	local longest = 0
	for _, f in ipairs(log.Fling) do longest = math.max(longest, f.Dur or 0) end
	for _, d in ipairs(delays) do d.F() end
	table.clear(delays)
	local hits = #log.Damage - nd
	check("E pad: landing damage for the ones still alive", hits == thrown - 1, hits)
	local last = log.Damage[#log.Damage]
	check("E pad: the hit is Stats.Damage for the owner, kind LaunchPad", last and last.Amount == spring.Stats.Damage and last.Source.Player == owner
		and last.Source.Kind == "LaunchPad" and last.Source.Obj == padObj)
	-- no recharge: a monster that steps on now is thrown at once; the ones that just landed (back on the pad here)
	-- wait FlingImmune
	table.clear(log.Fling)
	for _, m in ipairs(onPad) do m.Knock = nil end -- landed
	local fresh = addMonster(100, -0.5)
	T += 0.25
	H.LaunchPad.Run(padObj, T, enemies, 0.25)
	check("E pad: no recharge, a new one is thrown at once", #log.Fling == 1 and log.Fling[1].S == fresh, #log.Fling)
	for _, d in ipairs(log.Delays) do d.F() end
	table.clear(log.Delays)
	-- once FlingImmune is over, the ones that landed are thrown again (every one still on the pad)
	table.clear(log.Fling)
	fresh.Knock = nil
	T += longest + (PAD.FlingImmune or 1) + 0.5
	H.LaunchPad.Run(padObj, T, enemies, 0.25)
	check("E pad: thrown again once FlingImmune is over", #log.Fling == thrown, #log.Fling)
	for _, d in ipairs(log.Delays) do d.F() end
	table.clear(log.Delays)
	-- a kill by landing counts
	table.clear(enemies)
	local weak = addMonster(100, 0)
	weak.Health = 1
	T += 2
	H.LaunchPad.Run(padObj, T, enemies, 0.25)
	for _, d in ipairs(log.Delays) do d.F() end
	table.clear(log.Delays)
	check("E pad: landing kill counted on the pad", padObj.Kills == 1 and padObj.Model.Attr.Kills == 1, padObj.Kills)
	T += PAD.LogSeconds + 1
	table.clear(enemies)
	addMonster(500, 500)
	H.LaunchPad.Run(padObj, T, enemies, 0.25)
	found = false
	for _, p in ipairs(log.Prints) do if string.find(p, spring.Name, 1, true) and string.find(p, "threw", 1, true) then found = true print("  log: " .. p) end end
	check("E pad: Studio log line", found)

	-- players: the remote
	local hrpPos = V3(100, 3, 0)
	local plr = { Name = "Flyer", UserId = 4242, Character = { FindFirstChild = function(_, n) return n == "HumanoidRootPart" and { Position = hrpPos } or nil end } }
	local before = padObj.Model.Attr.StructureFx
	T += 5
	remoteHandler(plr, padObj.Id, "Roof", 30, 9)
	check("E remote: launch shown to the others as P<UserId>", string.match(padObj.Model.Attr.StructureFx or "", ";P4242$") ~= nil, padObj.Model.Attr.StructureFx)
	before = padObj.Model.Attr.StructureFx
	T += 0.1
	remoteHandler(plr, padObj.Id, "Roof", 30, 9)
	check("E remote: faster than the cooldown -> ignored", padObj.Model.Attr.StructureFx == before)
	T += 2
	remoteHandler(plr, 12345, "Roof", 30, 9)
	check("E remote: a non-string id -> ignored", padObj.Model.Attr.StructureFx == before)
	remoteHandler(plr, "nope", "Roof", 30, 9)
	check("E remote: an unknown pad -> ignored", padObj.Model.Attr.StructureFx == before)
	hrpPos = V3(100, 3, 60)
	remoteHandler(plr, padObj.Id, "Roof", 30, 9)
	check("E remote: far from the pad -> ignored", padObj.Model.Attr.StructureFx == before)
	remoteHandler(plr, bellObj.Id, "Roof", 30, 9)
	check("E remote: not a pad -> ignored", bellObj.Model.Attr.StructureFx == nil or not string.find(bellObj.Model.Attr.StructureFx, "P4242", 1, true))
	found = false
	for _, p in ipairs(log.Prints) do if string.find(p, "threw Flyer onto a roof", 1, true) then found = true print("  log: " .. p) end end
	check("E remote: Studio log line", found)
end

print(("%d passed, %d failed"):format(pass, fail))
if fail > 0 then error("tests failed") end
