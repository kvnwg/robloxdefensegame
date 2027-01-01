--!nocheck
-- Tests of castle step 1, part 8, in the (fake) world: the real EnemyService, PlacementService, CastleService and CombatService's
-- reach with Services.CastleHunt. Monsters walk round, break gates and walls, go in, hit players and fly over.
-- Run from the repo root: lune run tools/castle/hunt_tests.luau
local W = require("./hunt_world")
local R = require("./rules")
local Build = require("./random_castle")(R)
local check, done = R.Checker("hunt")
local V3, CF = W.roblox.Vector3.new, W.roblox.CFrame.new
local ES, CH, CS, PS, State = W.ES, W.CH, W.CS, W.PS, W.State
local TP = PS.TestProvider

check(W.OffHunt, "with the switch off it does nothing")
W.fakes.LuckService.WavesCleared = function() return 60 end -- (42 parts)
local player = W.Player(1, 3, 3, 5)
local root = player.Character.Root
local function stand(x, y, z) root.CFrame = CF(x, y, z) end

local function fight(on)
	State:SetAttribute("State", on and "Wave" or "Intermission")
	State:SetAttribute("WaveLive", on)
	W.flush()
end
local function clear()
	for _, s in pairs(ES:AllEnemies()) do ES:Despawn(s) end
	PS:ClearAll()
	W.flush()
	fight(false)
	player.Character.Humanoid.Hits = 0
end
local function castle(list)
	clear()
	local ids = {}
	for _, p in ipairs(list) do
		local ok, why, id = CS:Build(player, { Shape = p[1], X = p[2], Z = p[3], Turn = p[4] or 0, Level = p[5] or 0 })
		check(ok, ("%s at %d, %d: %s"):format(p[1], p[2], p[3], tostring(why)))
		if p.Name then ids[p.Name] = id end
	end
	W.flush()
	fight(true)
	return ids
end
local RING = {
	{ "Gate", -4, -13, 0, Name = "Gate" }, { "Wall", -12, -12 }, { "Wall", 4, -12 },
	{ "Wall", -14, -12, 1, Name = "Left" }, { "Wall", -14, -4, 1 }, { "Wall", -14, 4, 1 },
	{ "Wall", 12, -12, 1 }, { "Wall", 12, -4, 1, Name = "Right" }, { "Wall", 12, 4, 1 },
	{ "Wall", -12, 10 }, { "Wall", -4, 10, 0, Name = "Back" }, { "Wall", 4, 10 },
}
local function hurtParts()
	local st, out, n = CS:State(), {}, 0
	for id in pairs(st.Plan.Parts) do
		if not st.Now.Parts[id] or st.Health[id] < R.State.Max(st, id) then out[id] = true n += 1 end
	end
	return out, n
end
local function round(n, m)
	local list = {}
	for i = 1, n do
		local a = i * 2 * math.pi / n + 0.2
		list[i] = W.Spawn(math.cos(a) * 118, math.sin(a) * 118, m)
	end
	return list
end
-- no monster on foot stands in a wall
local worst = 0
local function inside()
	for _, s in pairs(ES:AllEnemies()) do
		if not s.Data.Flying and not s.Phase then
			for _, b in ipairs(PS.TestSolids.Solids()) do
				if b.Castle and not b.Obj.Dead then
					local d = s.Radius - TP.Distance(b.Obj, s.Ground)
					if d > worst then worst = d end
				end
			end
		end
	end
end

---------------------------------------------------------------- to the gate, through it, at the player
do
	local ids = castle(RING)
	stand(3, 3, 5)
	local list = round(12, { Hit = 1 })
	W.Run(24, function(t) if math.floor(t * 30) % 10 == 0 then inside() end end)
	local parts, n = hurtParts()
	check(n == 1 and parts[ids.Gate], "only the gate is hit: " .. n)
	local st = CS:State()
	check(st.Now.Parts[ids.Gate], "it still stands")
	check(player.Character.Humanoid.Hits == 0, "nobody hits the player behind it")
	local maps, fields = CH:Stats().Maps, CH:Stats().Fields
	W.Run(4)
	for _, s in ipairs(list) do s.StructureDamage = 8 end
	check(CH:Stats().Maps == maps and CH:Stats().Fields == fields, "nothing is worked out again while nothing changes")
	local t = W.Run(200, function() return not st.Now.Parts[ids.Gate] end)
	check(t, "the gate falls")
	t = W.Run(12, function() return player.Character.Humanoid.Hits > 0 end)
	check(t, "in through the gate to the player")
	W.Run(6, function(k) if math.floor(k * 30) % 10 == 0 then inside() end end)
	parts, n = hurtParts()
	check(n == 1, "the walls are as they were: " .. n)
	local near = 0
	for _, s in ipairs(list) do if (s.Ground - V3(3, 0, 5)).Magnitude < 14 then near += 1 end end
	check(near == 12, "all of them are in: " .. near)
	-- the player gets up onto a wall: those in the yard go for that wall
	stand(0, 15, 24)
	W.Run(4)
	parts, n = hurtParts()
	check(n == 2 and parts[ids.Back], "at the wall the player is on: " .. n)
	-- and out over it: nobody breaks anything any more, they come round
	stand(0, 3, 60)
	for _, s in ipairs(list) do s.StructureDamage = 1 end
	player.Character.Humanoid.Hits = 0
	-- (those at work stay on that wall until it is gone; where they happen to stand decides if that takes 19 or 22 seconds)
	t = W.Run(40, function() return player.Character.Humanoid.Hits > 0 end)
	parts, n = hurtParts()
	check(n == 2, "nothing else is broken: " .. n)
	check(t, "they come out to the player")
end

---------------------------------------------------------------- a player outside: round the castle; one near a wall is not in reach
do
	castle(RING)
	stand(0, 3, 40)
	round(10)
	check(W.Run(25, function() return player.Character.Humanoid.Hits > 0 end), "to the player outside")
	W.Run(5, function(t) if math.floor(t * 30) % 10 == 0 then inside() end end)
	local _, n = hurtParts()
	check(n == 0, "nothing is hit: " .. n)
	clear()
	castle(RING)
	stand(0, 3, 30) -- right behind the back wall, a monster in the yard on the other side (it was thrown there)
	local s = W.Spawn(0, 18)
	W.Run(2)
	check(not (s.Target and s.TP ~= TP), "not at the player through the wall")
	-- it is shut in: it breaks out
	W.Run(6)
	_, n = hurtParts()
	check(n == 1, "it breaks out: " .. n)
end

---------------------------------------------------------------- no gate: a wall on their side; the weakest one near by
do
	local list = { { "Wall", -4, -12, 0, Name = "Front" } }
	for i = 2, #RING do table.insert(list, RING[i]) end
	local ids = castle(list)
	stand(3, 3, 5)
	W.Spawn(-105, 3)
	W.Run(14)
	local parts, n = hurtParts()
	check(n == 1, "one wall: " .. n)
	local st = CS:State()
	for id in pairs(parts) do check(st.Plan.Parts[id].X == -14, "on the side it comes from") end
	-- a bell in the yard doesn't make it run its head against the wall
	local s = select(2, next(ES:AllEnemies()))
	local bell = { CFrame = CF(-20, 3, 0), Size = V3(3, 6, 3), Item = {}, Blocker = true }
	ES:Lure(s, bell, W.time + 5)
	W.Run(2)
	check(s.Target and s.Target.Castle, "a bell behind the wall")
	ids = ids
end

---------------------------------------------------------------- a turret on the ground plugs a hole
do
	local list = {}
	for i, p in ipairs(RING) do if i ~= 1 then table.insert(list, p) end end
	castle(list) -- (where the gate would be there is nothing)
	stand(3, 3, 5)
	W.Spawn(4, -108)
	check(W.Run(20, function() return player.Character.Humanoid.Hits > 0 end), "in through the hole")
	local _, n = hurtParts()
	check(n == 0, "nothing is hit")
end

---------------------------------------------------------------- flyers: over the walls, onto the roofs, through a roof
do
	local ids = castle({ { "Room", -4, -4, 0, Name = "Hall" }, { "Room", -4, -4, 0, 1, Name = "Up" }, { "Room", -4, -4, 0, 2, Name = "Top" }, { "Wall", 4, -4 } })
	stand(0, 39, 0) -- on the roof, 36 studs up
	local s = W.Spawn(0, 105, { Flying = true, Speed = 20 })
	local g = W.Spawn(20, 105)
	check(W.Run(15, function() return player.Character.Humanoid.Hits > 0 end), "a flyer reaches the roof")
	W.Run(6)
	check(math.abs((s.Over or 0) - 36) < 0.1 and s.Position.Y > 36, "up there: " .. tostring(s.Over))
	local parts, n = hurtParts()
	check(n == 1 and parts[ids.Hall], "those on foot are at the part under them")
	check(g.Target and g.Target.Castle == ids.Hall, "the hall")
	-- under a roof one is safe until it is gone
	stand(0, 15, 0)
	ES:Despawn(g)
	W.Run(1)
	local hits = player.Character.Humanoid.Hits
	W.Run(8)
	check(player.Character.Humanoid.Hits == hits, "safe under the roof")
	parts = hurtParts()
	check(parts[ids.Top] and not parts[ids.Up], "the roof is hit")
	local st = CS:State()
	check(W.Run(400, function() return not st.Now.Parts[ids.Up] end), "one storey after the other")
	stand(0, 15, 0)
	check(W.Run(10, function() return player.Character.Humanoid.Hits > hits end), "then the player")
	-- away from the castle it comes down again
	stand(0, 3, 80)
	W.Run(8)
	check((s.Over or 0) == 0, "down again")
	-- a ghost walks through
	clear()
	castle(RING)
	stand(3, 3, 5)
	W.Spawn(0, 105, { Abilities = { "Phase" } })
	check(W.Run(15, function() return player.Character.Humanoid.Hits > 0 end), "a ghost comes through the wall")
	_, n = hurtParts()
	check(n == 0, "and breaks nothing")
end

---------------------------------------------------------------- generated castles, monsters of every size: each of them gets to work
local idle, atWork, total, jams = 0, 0, 0, CH:Stats().Jams or 0
for s = 1, 14 do
	clear()
	local _, parts = Build(s + 300, 26 + s, { High = 0.2 })
	for _, p in ipairs(parts) do CS:Build(player, { Shape = p.Shape, X = p.X, Z = p.Z, Turn = p.Turn, Level = p.Level }) end
	W.flush()
	fight(true)
	local st = CS:State()
	local ids = {}
	for id in pairs(st.Plan.Parts) do table.insert(ids, id) end
	table.sort(ids)
	local at = st.Plan.Parts[ids[s * 7 % #ids + 1]]
	local x, y, z = R.Grid.Centre(at)
	if s % 3 == 0 then stand(x * 0.4 + 14, 3, z * 0.4 - 30) else stand(x, y + 9, z) end
	local list = round(8, { Hit = 0.01 })
	for _, e in ipairs(round(3, { Hit = 0.01, Size = 2.4, IsBoss = true, Speed = 10 })) do table.insert(list, e) end
	W.Run(32)
	local from = {}
	for _, e in ipairs(list) do from[e] = e.Ground end
	W.Run(4, function(t) if math.floor(t * 30) % 15 == 0 then inside() end end)
	for _, e in ipairs(list) do
		total += 1
		local reach = e.Target and e.TP.Distance(e.Target, e.Ground) <= e.Radius + 1.6
		if reach then atWork += 1 elseif (e.Ground - from[e]).Magnitude < 3 and (e.Ground - V3(root.Position.X, 0, root.Position.Z)).Magnitude > 8 then
			local crowd = false -- (behind others that are at work)
			for _, o in ipairs(list) do
				if o ~= e and o.Target and (o.Ground - e.Ground).Magnitude < (o.Radius + e.Radius) * 2 + 4 then crowd = true end
			end
			if not crowd then idle += 1 end
		end
	end
end
print(("%d monsters round 14 generated castles: %d at work after 36 s, %d stand about; %d had to be told to hit what they stood at")
	:format(total, atWork, idle, (CH:Stats().Jams or 0) - jams))
check(idle == 0 and atWork > total * 0.75, "every monster gets to work")
print(("the deepest anybody was in a wall: %.2f studs"):format(worst))
check(worst < 0.6, "held by the walls: " .. worst)
clear()
W.Run(4)
check(CH:World() == nil, "no castle, no ways")
done()
