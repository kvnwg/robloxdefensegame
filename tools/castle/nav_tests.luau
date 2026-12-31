--!nocheck
-- Tests of castle step 1, part 8: where monsters go (Util.CastleNav). Monsters are walked through castles of a known shape and
-- through generated ones, checked against a slow search on cubes. Run from the repo root: lune run tools/castle/nav_tests.luau
local R = require("./rules")
local Build, random = require("./random_castle")(R)
local check, done = R.Checker("nav")
local Nav, Graph, Grid, State, Body = R.Nav, R.Graph, R.Grid, R.State, R.Body
local N, CUBE, STEP = R.Config.Nav, R.Data.Cube, R.Grid.StepStuds
local V3 = require("@lune/roblox").Vector3.new

local function castle(list)
	local st = State.New(200)
	st.Size = 200
	local ids = {}
	for _, p in ipairs(list) do
		local id, why = State.Add(st, { Shape = p[1], X = p[2], Z = p[3], Turn = p[4] or 0, Level = p[5] or 0 }, {})
		check(id, ("%s at %d, %d: %s"):format(p[1], p[2], p[3], tostring(why)))
		if p.Name and id then ids[p.Name] = id end
	end
	st.Fight = true
	return st, ids
end
local function weak(st) return function(id) return st.Health[id] / st.Tough end end
local function mapOf(st, others)
	st.Now.Weak = weak(st)
	st.Now.Down = {}
	for id, p in pairs(st.Plan.Parts) do if p.Shape == "Gate" and not st.Now.Parts[id] then table.insert(st.Now.Down, p) end end
	return Nav.Map(st.Now, others)
end

-- the solid boxes monsters bump into (as PlacementService gives them to EnemyService)
local function solids(st, others)
	local out = {}
	for id, p in pairs(st.Now.Parts) do
		local S = Grid.Shape(p.Shape)
		if p.Level == 0 and S.Body ~= "Arch" then
			local cf, size = Body.Hitbox(p)
			local item = Body.Item(p.Shape)
			if item.Round then
				table.insert(out, { Id = id, CF = cf, Round = size.X / 2 })
			elseif item.Solids then
				table.insert(out, { Id = id, CF = cf, HX = item.Solids[1].W / 2, HZ = item.Solids[1].D / 2 })
			else
				table.insert(out, { Id = id, CF = cf, HX = size.X / 2, HZ = size.Z / 2 })
			end
		end
	end
	for i, o in ipairs(others or {}) do
		table.insert(out, { Id = -i, CF = require("@lune/roblox").CFrame.new(o.X, 6, o.Z) * require("@lune/roblox").CFrame.Angles(0, o.Yaw or 0, 0), HX = o.HX, HZ = o.HZ, Round = o.Round and o.HX or nil })
	end
	return out
end
local function gap(b, x, z) -- studs from a point to a solid, 0 inside it
	local l = b.CF:PointToObjectSpace(V3(x, b.CF.Y, z))
	if b.Round then return math.max(math.sqrt(l.X * l.X + l.Z * l.Z) - b.Round, 0) end
	local dx, dz = math.max(math.abs(l.X) - b.HX, 0), math.max(math.abs(l.Z) - b.HZ, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- walks a monster until it stands at the goal or has something to break. -> kind, x, z, studs walked, id
local bumped = {}
local least = math.huge -- studs a monster ever came to something it walks round
local function walk(field, list, x, z, radius)
	local len, stuck = 0, 0
	for _ = 1, 4000 do
		local ax, az, id = Nav.Steer(field, x, z)
		if not ax then return "lost", x, z, len end
		if id then return "break", x, z, len, id end
		local d = math.sqrt((ax - x) ^ 2 + (az - z) ^ 2)
		if d < 0.3 then return "there", x, z, len end
		local m = math.min(d, 0.75)
		x, z = x + (ax - x) / d * m, z + (az - z) / d * m
		len += m
		for _, b in ipairs(list) do
			local g = gap(b, x, z)
			least = math.min(least, g)
			if g < (b.Id > 0 and field.Map.Parts[b.Id].Shape == "SlantWall" and 0.45 or radius - 0.05) then
				if b.Id > 0 then local sh = field.Map.Parts[b.Id].Shape bumped[sh] = math.min(bumped[sh] or 9, g) end
				return "bump", x, z, len, b.Id
			end
		end
	end
	return "endless", x, z, len
end

local SEP = 8 -- (steps of a wall)
local function ring(half, gate, more)
	-- walls round a square of 2 x half walls a side; the gate in the middle of the front, one storey
	local list, n = {}, half * 2
	local e = half * SEP
	for i = 0, n - 1 do
		local x = -e + i * SEP
		if gate and i == half - 1 then
			table.insert(list, { "Gate", -4, -e - 3, 0, Name = "Gate" })
			table.insert(list, { "Wall", x - 4, -e - 2, 0 })
			table.insert(list, { "Wall", x + 12, -e - 2, 0 })
		elseif not gate or i < half - 1 and i > 0 or i > half and i < n - 1 or false then
			table.insert(list, { "Wall", x, -e - 2, 0, Name = i == half and "Front" or nil })
		end
		table.insert(list, { "Wall", x, e, 0, Name = i == half and "Back" or nil })
		table.insert(list, { "Wall", -e - 2, x, 1, Name = i == half and "Left" or nil })
		table.insert(list, { "Wall", e, x, 1, Name = i == half and "Right" or nil })
	end
	for _, m in ipairs(more or {}) do table.insert(list, m) end
	return list
end
local STARTS = {}
for i = 0, 11 do
	local a = i * math.pi / 6 + 0.1
	table.insert(STARTS, { math.cos(a) * 110, math.sin(a) * 110 })
end

---------------------------------------------------------------- a ring with a gate: always the gate, wherever the player is
do
	local st, ids = castle({
		{ "Gate", -4, -13, 0, Name = "Gate" }, { "Wall", -12, -12 }, { "Wall", 4, -12 },
		{ "Wall", -14, -12, 1, Name = "Left" }, { "Wall", -14, -4, 1 }, { "Wall", -14, 4, 1 },
		{ "Wall", 12, -12, 1 }, { "Wall", 12, -4, 1 }, { "Wall", 12, 4, 1 },
		{ "Wall", -12, 10 }, { "Wall", -4, 10, 0, Name = "Back" }, { "Wall", 4, 10 },
	})
	local map = mapOf(st)
	local list = solids(st)
	check(#map.Yards == 1 and #map.Gates == 1 and map.Gates[1].Id == ids.Gate, "one yard, one gate that leads in")
	for name, at in pairs({ yard = { 3, 3, 5 }, wall = { 0, 15, 24 }, gate = { 0, 15, -25 }, corner = { -29, 15, -20 } }) do
		local goal = Nav.Goal(map, at[1], at[2], at[3])
		for _, need in ipairs({ 1, 3 }) do
			local f = Nav.Field(map, goal, need)
			for _, s in ipairs(STARTS) do
				local kind, _, _, len, id = walk(f, list, s[1], s[2], need == 1 and 1 or 4)
				check(kind == "break" and id == ids.Gate, function() return ("%s, need %d from %.0f, %.0f: %s %s"):format(name, need, s[1], s[2], kind, tostring(id)) end)
				check(len < 330, function() return "a long walk to the gate: " .. len end)
			end
		end
	end
	-- a player outside: round the castle, nothing is broken
	local goal = Nav.Goal(map, 0, 3, 60)
	check(goal.Key:sub(1, 1) == "s", "a player on the grass")
	local f = Nav.Field(map, goal, 1)
	for _, s in ipairs(STARTS) do
		local kind, x, z = walk(f, list, s[1], s[2], 1)
		check(kind == "there" and math.abs(x) < 4 and math.abs(z - 60) < 4, function() return "to the player outside: " .. kind end)
	end
	check(Nav.Goal(map, 1, 3, 60).Key == goal.Key and Nav.Goal(map, 30, 3, 60).Key ~= goal.Key, "the same place, the same field")
	check(not Nav.Clear(map, 0, 0, 0, 60) and Nav.Clear(map, 0, 0, 5, 9) and Nav.Clear(map, 0, 40, 30, 60), "a player behind a wall isn't in reach")
	-- the gate has fallen: in through it, to the player in the yard; and to the wall one stands on, from either side
	State.Hit(st, ids.Gate, math.huge)
	map, list = mapOf(st), solids(st)
	check(#map.Yards == 0 and #map.Gates == 0, "nothing is closed any more")
	f = Nav.Field(map, Nav.Goal(map, 3, 3, 5), 1)
	for _, s in ipairs(STARTS) do check(walk(f, list, s[1], s[2], 1) == "there", "in through the open gate") end
	f = Nav.Field(map, Nav.Goal(map, 3, 3, 5), 3)
	for _, s in ipairs(STARTS) do check(walk(f, list, s[1], s[2], 5) == "there", "a boss too") end
	f = Nav.Field(map, Nav.Goal(map, 0, 15, 24), 1)
	for _, s in ipairs(STARTS) do
		local kind, _, _, _, id = walk(f, list, s[1], s[2], 1)
		check(kind == "break" and id == ids.Back, function() return "at the wall the player is on: " .. kind end)
	end
end

---------------------------------------------------------------- a ring without a gate: the weakest wall in the way
do
	local st, ids = castle(ring(2, false))
	local map = mapOf(st)
	local list = solids(st)
	check(#map.Yards == 1 and #map.Gates == 0, "a yard and no gate")
	local far = 0
	local f = Nav.Field(map, Nav.Goal(map, 0, 3, 0), 1)
	for _, s in ipairs(STARTS) do
		local kind, x, z, len, id = walk(f, list, s[1], s[2], 1)
		check(kind == "break" and st.Now.Parts[id].Shape == "Wall", "a wall")
		far = math.max(far, len)
		check(x * s[1] + z * s[2] > 0, "one on the side it comes from")
	end
	check(far < 100, "the nearest: " .. far)
	-- one of them is nearly down: those that pass near it go there
	State.Hit(st, ids.Right, State.Max(st, ids.Right) * 0.95)
	map = mapOf(st)
	f = Nav.Field(map, Nav.Goal(map, 0, 3, 0), 1)
	local n = 0
	for _, s in ipairs(STARTS) do
		local kind, _, _, _, id = walk(f, list, s[1], s[2], 1)
		check(kind == "break", "still a wall")
		if id == ids.Right then n += 1 end
	end
	check(n >= 3 and n < 12, "the weak one draws those near it: " .. n)
	-- on the wall: into the yard, through a wall on its side
	local goal = Nav.Goal(map, 0, 15, 38)
	check(goal.Key:sub(1, 1) == "y", "into the yard")
	-- a turret plugs a hole: no way in, and the turret is the weakest
	State.Hit(st, ids.Left, math.huge)
	local others = { { X = -39, Z = 4.5 * 2, Yaw = 0.3, HX = 9, HZ = 9 } }
	map = mapOf(st, others)
	check(#map.Yards == 1, "a big turret in the gap closes it")
	f = Nav.Field(map, Nav.Goal(map, 0, 3, 0), 1)
	local kind, _, _, _, id = walk(f, solids(st, others), -110, 5, 1)
	check(kind == "break" and id == -1, function() return "the turret in the gap: " .. kind .. " " .. tostring(id) end)
	others[1].HX, others[1].HZ = 2, 2
	map = mapOf(st, others)
	check(#map.Yards == 0, "a small one doesn't")
	f = Nav.Field(map, Nav.Goal(map, 0, 3, 0), 1)
	check(walk(f, solids(st, others), -110, 5, 1) == "there", "past it")
end

---------------------------------------------------------------- a keep with a gate as its front door; an inner and an outer ring
do
	local st, ids = castle({
		{ "Room", -4, -4, 0, Name = "Hall" }, { "Room", -12, -4, 0, Name = "West" }, { "Room", 4, -4, 0 }, { "Room", -4, 4, 0 },
		{ "Gate", -4, -8, 0, Name = "Gate" }, { "Room", -4, -4, 0, 1, Name = "Up" },
	})
	local map = mapOf(st)
	check(#map.Yards == 0 and #map.Gates == 1, "a gate that leads into a room")
	for _, at in ipairs({ { 0, 3, 0 }, { -20, 3, 0 }, { 0, 15, 0 }, { 0, 27, 2 } }) do
		local f = Nav.Field(map, Nav.Goal(map, at[1], at[2], at[3]), 1)
		for _, s in ipairs(STARTS) do
			local kind, _, _, _, id = walk(f, solids(st), s[1], s[2], 1)
			check(kind == "break" and id == ids.Gate, "the front door")
		end
	end
	State.Hit(st, ids.Gate, math.huge)
	map = mapOf(st)
	local f = Nav.Field(map, Nav.Goal(map, 0, 27, 2), 1)
	for _, s in ipairs(STARTS) do
		local kind, _, _, _, id = walk(f, solids(st), s[1], s[2], 1)
		check(kind == "break" and id == ids.Hall, "then the room the player is over")
	end
end

do -- a gate that stands in the open leads nowhere
	local st = castle({ { "Gate", -4, 0, 0 }, { "Wall", -12, 1 }, { "Wall", 4, 1 } })
	local map = mapOf(st)
	check(#map.Gates == 0 and #map.Yards == 0, "no closed walls")
	local goal = Nav.Goal(map, -20, 15, 4)
	check(goal.Key:sub(1, 1) == "p", "the wall the player is on")
	local f = Nav.Field(map, Nav.Goal(map, 0, 3, 30), 1)
	check(walk(f, solids(st), 0, -110, 1) == "there", "round it")
end

do -- a maze: a spiral corridor far longer than Wall studs is broken through
	local list = {}
	local function wall(x, z, turn) table.insert(list, { "Wall", x, z, turn or 0 }) end
	-- eleven rows across a closed box, each open at the other end than the one before: over 1,000 studs to its last lane
	for row = 0, 10 do
		for i = 0, 6 do
			if row == 10 or i ~= (row % 2 == 0 and 0 or 6) then wall(-28 + i * 8, -30 + row * 6) end
		end
	end
	for z = -32, 24, 8 do wall(-30, z, 1) wall(28, z, 1) end
	local st = castle({})
	local n = 0
	for _, p in ipairs(list) do if State.Add(st, { Shape = p[1], X = p[2], Z = p[3], Turn = p[4], Level = 0 }, {}) then n += 1 end end
	local map = mapOf(st)
	local f = Nav.Field(map, Nav.Goal(map, 0, 3, 27 * STEP), 1)
	local kind, _, _, len = walk(f, solids(st), 0, -108, 1)
	check(#map.Yards == 0, "it isn't closed")
	check(kind == "break", function() return ("a maze of %d walls: %s after %.0f"):format(n, kind, len) end)
	print(("the closest anybody came: %.2f studs"):format(least))
print(("maze of %d walls: %s after %.0f studs"):format(n, kind, len))
end

---------------------------------------------------------------- generated castles against a slow search
-- the slow search: a body of that radius on a lattice of cubes, from the rim; true where it gets to
local LIM = 146 -- cubes from the middle
local function slow(list, radius)
	local wide = LIM * 2 + 1
	local free = table.create(wide * wide, true)
	for _, b in ipairs(list) do
		local r = (b.Round or math.sqrt(b.HX ^ 2 + b.HZ ^ 2)) + radius + 1
		for x = math.max(math.floor((b.CF.X - r) / CUBE), -LIM), math.min(math.ceil((b.CF.X + r) / CUBE), LIM) do
			for z = math.max(math.floor((b.CF.Z - r) / CUBE), -LIM), math.min(math.ceil((b.CF.Z + r) / CUBE), LIM) do
				if gap(b, x * CUBE, z * CUBE) < radius then free[(x + LIM) * wide + z + LIM + 1] = false end
			end
		end
	end
	return free, wide
end
local function reach(free, wide, x, z) -- studs from (x, z) to every free spot (steps along the axes and across)
	local far = {}
	local list = { math.floor(x / CUBE + 0.5) + LIM, math.floor(z / CUBE + 0.5) + LIM }
	local start = list[1] * wide + list[2] + 1
	if not free[start] then return nil end
	far[start] = 0
	local buckets, c, top = { [0] = { start } }, 0, 0
	while c <= top do
		for _, n in ipairs(buckets[c] or {}) do
			if far[n] == c then
				local a, b = (n - 1) // wide, (n - 1) % wide
				for dx = -1, 1 do
					for dz = -1, 1 do
						local x1, z1 = a + dx, b + dz
						if (dx ~= 0 or dz ~= 0) and x1 >= 0 and z1 >= 0 and x1 < wide and z1 < wide then
							local to = x1 * wide + z1 + 1
							local t = c + ((dx ~= 0 and dz ~= 0) and 7 or 5)
							if free[to] and (not far[to] or t < far[to]) then
								far[to] = t
								buckets[t] = buckets[t] or {}
								table.insert(buckets[t], to)
								top = math.max(top, t)
							end
						end
					end
				end
			end
		end
		buckets[c] = nil
		c += 1
	end
	return far
end

local walks, breaks, throughs, bumps, gates = 0, 0, 0, 0, 0
local args = require("@lune/process").args
local first, step = 1, 1
if args[1] then first, step = tonumber(args[1]:match("^(%d+)/")), tonumber(args[1]:match("/(%d+)$")) end
for s = first, 60, step do
	local _, parts = Build(s, 24 + s % 37, { High = 0.25, Shapes = { "Wall", "Wall", "Wall", "Wall", "SlantWall", "Gate", "Room", "TowerRound", "TowerSquare", "Bridge", "Stairs" } })
	local st = State.New(200)
	for _, p in ipairs(parts) do check(State.Add(st, p, {}), "built") end
	st.Fight = true
	for _ = 1, s % 5 do -- some parts are down
		local p = parts[random(1, #parts)]
		if st.Now.Parts[p.Id] then State.Hit(st, p.Id, math.huge) end
	end
	local map, list = mapOf(st), solids(st)
	-- the map says what stands
	local wrong = 0
	for x = -48, 48 do
		for z = -48, 48 do
			if x * x + z * z < 45 * 45 then
				local n = Nav.Node(x, z)
				local touched = false
				for a = -1, 0 do for b = -1, 0 do touched = touched or map.Step[Nav.Node(x + a, z + b)] ~= 0 end end
				if touched ~= (map.Clear[n] == 0) then wrong += 1 end
				if map.Clear[n] > 0 and map.Clear[n] < 9 then
					local least = 9
					for a = -9, 8 do for b = -9, 8 do
						if math.abs(x + a) < 50 and math.abs(z + b) < 50 and map.Step[Nav.Node(x + a, z + b)] ~= 0 then
							least = math.min(least, math.max(a >= 0 and a or -a - 1, b >= 0 and b or -b - 1))
						end
					end end
					if least ~= map.Clear[n] then wrong += 1 end
				end
			end
		end
	end
	check(wrong == 0, ("castle %d: %d spots with the wrong room"):format(s, wrong))
	local wide2 = { slow(list, 2.3) }
	local thin = { slow(list, 0.4) }
	for g = 1, 4 do
		local gx, gy, gz = (random() - 0.5) * 150, 3, (random() - 0.5) * 150
		if g >= 3 then -- on the castle
			local p = parts[random(1, #parts)]
			local q = st.Now.Parts[p.Id]
			if q then
				local x, y, z = Grid.Centre(q)
				gx, gy, gz = x, y + 9, z
			end
		end
		local goal = Nav.Goal(map, gx, gy, gz)
		local field = Nav.Field(map, goal, 1)
		local farWide = goal.X and gy < 6 and reach(wide2[1], wide2[2], gx, gz)
		local farThin = goal.X and gy < 6 and reach(thin[1], thin[2], gx, gz)
		for k = 1, 6 do
			local at = STARTS[random(1, #STARTS)]
			local x, z = at[1] * 0.98, at[2] * 0.98
			local kind, ex, ez, len, id = walk(field, list, x, z, 1)
			walks += 1
			check(kind ~= "lost" and kind ~= "endless", function() return ("castle %d goal %d: %s"):format(s, g, kind) end)
			if kind == "bump" then bumps += 1 end
			if kind == "break" then
				breaks += 1
				check(id > 0 and st.Now.Parts[id] and st.Now.Parts[id].Level == 0, "something that stands on the ground")
				local near = 1e9
				for _, b in ipairs(list) do if b.Id == id then near = gap(b, ex, ez) end end
				check(near < N.Start + 6, function() return ("castle %d: %.1f studs from what it breaks"):format(s, near) end)
				if goal.Wanted and goal.Key:sub(1, 1) == "g" and goal.Wanted[id] then gates += 1 end
			end
			if goal.X and gy < 6 then
				local n = (math.floor(x / CUBE + 0.5) + LIM) * wide2[2] + math.floor(z / CUBE + 0.5) + LIM + 1
				local a = farWide and farWide[n]
				local b = farThin and farThin[n]
				if a and a / 5 * CUBE < math.sqrt((gx - x) ^ 2 + (gz - z) ^ 2) + N.Gate * 0.8 then
					-- there is a way with room, and it isn't too long: nothing is broken
					check(kind == "there" or kind == "bump", function() return ("castle %d goal %d from %.0f, %.0f: %s %s though there is a way of %.0f"):format(s, g, x, z, kind, tostring(id), a / 5 * CUBE) end)
					if kind == "there" then
						throughs += 1
						check(len < a / 5 * CUBE * 1.15 + 12, function() return ("castle %d: %.0f studs where %.0f would do"):format(s, len, a / 5 * CUBE) end)
						check(math.sqrt((ex - gx) ^ 2 + (ez - gz) ^ 2) < 5, "at the player")
					end
				elseif farThin and not b then
					check(kind == "break", function() return ("castle %d goal %d: %s though nothing leads there"):format(s, g, kind) end)
				end
			end
		end
		-- worked off in pieces it is the same field
		if g == 1 and s % 6 == 0 then
			local pieces, f2 = 0, nil
			local co = coroutine.create(function()
				local budget = 700
				local function pause(n) budget -= n if budget <= 0 then budget = 700 coroutine.yield() end end
				local m2 = Nav.Map(st.Now, {}, pause)
				f2 = Nav.Field(m2, Nav.Goal(m2, gx, gy, gz), 1, pause)
			end)
			while coroutine.status(co) ~= "dead" do assert(coroutine.resume(co)) pieces += 1 end
			local same = true
			for n, c in ipairs(field.Cost) do if f2.Cost[n] ~= c then same = false end end
			check(same and pieces > 20, "in pieces")
		end
	end
end
print(("%d walks through generated castles: %d reach a player by an open way, %d stop to break something (%d of them a gate), %d brush a wall"):format(walks, throughs, breaks, gates, bumps))
for k, v in pairs(bumped) do print("  " .. k, v) end
check(bumps <= walks * 0.02, "hardly any brushes a wall: " .. bumps)

---------------------------------------------------------------- a whole siege: from the rim to the player, one thing after the other
local total = 0
for s = first, 30, step do
	local _, parts = Build(s + 100, 40, { High = 0.2 })
	local st = State.New(200)
	for _, p in ipairs(parts) do State.Add(st, p, {}) end
	st.Fight = true
	local p = st.Now.Parts[parts[random(1, #parts)].Id]
	local px, py, pz = Grid.Centre(p)
	local x, z = STARTS[s % 12 + 1][1], STARTS[s % 12 + 1][2]
	local n, over = 0, false
	for _ = 1, 45 do
		if not st.Now.Parts[p.Id] or st.Now.Parts[p.Id].Landed then over = true break end
		local map = mapOf(st)
		local goal = Nav.Goal(map, px, py + 9, pz)
		if Nav.Inside(map, goal, x, z) then goal = goal.Then end
		local kind, ex, ez, _, id = walk(Nav.Field(map, goal, 1), {}, x, z, 0)
		if not check(kind == "break", function() return "siege " .. s .. ": " .. kind end) then break end
		State.Hit(st, id, math.huge)
		x, z = ex, ez
		n += 1
	end
	total += n
	check(over and n <= 25, function() return ("siege %d: %d parts broken on the way to the player"):format(s, n) end)
end
print(("%d parts broken in 30 sieges until the player's own part is down"):format(total))
done()
