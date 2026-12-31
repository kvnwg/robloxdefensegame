--!nocheck
-- Tests of castle step 2, what the build screen shows before something is built: Util.CastlePreview (rows, a part moved with all it
-- holds, the ways that will open and why there is none, marks for turrets). Run from the repo root:
-- lune run tools/castle/preview_tests.luau
local R = require("./rules")
local Build, random = require("./random_castle")(R)
local check, done = R.Checker("preview")
local G, Graph, Join, State, Ways, Body, B, P, MM = R.Grid, R.Graph, R.Join, R.State, R.Ways, R.Body, R.Build, R.Preview, R.MountMath
local LOOK, STEP = R.Screen.Preview, R.Grid.StepStuds

local rng = 77
local function random(a, b)
	rng = (rng * 1103515245 + 12345) % 2147483648
	return a + math.floor(rng / 2147483648 * (b - a + 1))
end
local function mirror(list, more)
	local ix = Graph.Index({})
	local top = 0
	for _, p in ipairs(list) do Graph.Put(ix, p) top = math.max(top, p.Id) end
	local st = { Plan = ix, Now = ix, Next = top + 1, Size = 60, Fight = false, Shut = {}, Open = {} }
	for k, v in pairs(more or {}) do st[k] = v end
	return st
end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end

---------------------------------------------------------------- rows in all eight directions
do
	local seen = {}
	for deg = 0, 345, 15 do
		for _, start in ipairs({ { "Wall", 0 }, { "Wall", 1 }, { "SlantWall", 0 }, { "SlantWall", 3 } }) do
			local st = mirror({})
			local a = math.rad(deg)
			local far = 78
			local row, turn = P.Line(st, start[1], { 0, 0, 0 }, { math.cos(a) * far, 0, math.sin(a) * far }, start[2], { Cache = {} })
			check(#row >= 4 and #row <= 5, deg .. " degrees: " .. #row .. " parts")
			-- it goes where one pulls (at most 22.5 degrees off)
			local x0, _, z0 = G.Centre(row[1])
			local x1, _, z1 = G.Centre(row[#row])
			local dx, dz = x1 - x0, z1 - z0
			local off = math.deg(math.acos(math.clamp((dx * math.cos(a) + dz * math.sin(a)) / math.sqrt(dx * dx + dz * dz), -1, 1)))
			check(off <= 23.5, ("%d degrees: %.1f off"):format(deg, off))
			seen[row[2].Shape] = true
			local list = {}
			for i, p in ipairs(row) do list[i] = { To = p } end
			local look = P.Try(st, list, {})
			check(look.Ok and look.Used == #row, "the whole row stands: " .. tostring(look.Why))
			for i = 2, #row do
				local ix = Graph.Index({ [1] = setmetatable({ Id = 1 }, { __index = row[i - 1] }) })
				local t = Graph.Touching(ix, row[i])
				check(#t == 1 and t[1].Count >= 2, "each is flush with the last")
			end
			-- one can walk along it
			local ways = Ways.Of(look.Plan)
			check(ways.Together("d1", "d" .. #row), "one walk")
			check(turn == row[1].Turn, "the turn it has")
		end
	end
	check(seen.Wall and seen.SlantWall, "straight and slanted ones")
	-- a short pull stays one part, and so does a room
	local st = mirror({})
	check(#P.Line(st, "Wall", { 0, 0, 0 }, { 6, 0, 0 }, 0, { Cache = {} }) == 1, "a short pull")
	check(#P.Line(st, "Room", { 0, 0, 0 }, { 60, 0, 0 }, 0, { Cache = {} }) == 1, "rooms come one by one")
	-- it doesn't flip to and fro at the border of two directions
	local cache = {}
	local last, flips = nil, 0
	for i = 0, 40 do
		local a = math.rad(22.5 + math.sin(i) * 1.5)
		local row = P.Line(st, "Wall", { 0, 0, 0 }, { math.cos(a) * 70, 0, math.sin(a) * 70 }, 0, { Cache = cache })
		if last and last ~= row[1].Shape then flips += 1 end
		last = row[1].Shape
	end
	check(flips <= 1, "no flipping: " .. flips)
	-- bridges between two towers, 54 studs apart
	local two = mirror({ { Id = 1, Shape = "Room", X = -20, Z = -4, Level = 0, Turn = 0 }, { Id = 2, Shape = "Room", X = 12, Z = -4, Level = 0, Turn = 0 } })
	local row = P.Line(two, "Bridge", { -26 + 0.5, 12, 0 }, { 26, 12, 0 }, 0, { Cache = {}, Level = 0 })
	local list = {}
	for i, p in ipairs(row) do list[i] = { To = p } end
	local look = P.Try(two, list, { Some = true })
	check(look.Ok and count(look.Parts) == 3, "three bridges from one to the other: " .. count(look.Parts) .. " " .. tostring(look.Why))
end

---------------------------------------------------------------- a row where something is in the way, or the size runs out
do
	local st = mirror({ { Id = 5, Shape = "Room", X = 16, Z = -4, Level = 0, Turn = 0 } }, { Size = 5 })
	local list = {}
	for i = 0, 6 do list[i + 1] = { To = { Shape = "Wall", X = i * 8, Z = 0, Level = 0, Turn = 0 } } end
	local look = P.Try(st, list, { Some = true })
	check(look.Ok and count(look.Parts) == 4 and #look.Left == 3 and look.Used == 5 and look.Why ~= nil, "four of them fit")
	check(count(st.Plan.Parts) == 1, "nothing was built by looking")
	look = P.Try(st, { list[3] }, {})
	check(not look.Ok and look.Why == Join.Why.Overlap and look.Used == 1, "in the way")
end

---------------------------------------------------------------- random castles: what is told is what comes
do
	local reasons, frames, pegs, opened, moved, carried = {}, 0, 0, 0, 0, 0
	for s = 1, 30 do
		local ix, list = Build(3000 + s, 34, { High = 0.5 })
		local st = mirror(list)
		local before = Ways.Of(ix)
		for _ = 1, 8 do
			local shapes = B.Order
			local q = list[random(1, #list)]
			local x0, y0, z0, x1, y1, z1 = G.Box(q)
			local up = random(1, 2) == 1
			local spot = Join.Spot(ix, shapes[random(1, #shapes)], random(0, 100) / 100 * (x1 - x0) + x0, up and y1 or y0 + 3, random(1, 2) == 1 and z0 or z1, random(0, 3), {})
			if spot.Ok then
				local look = P.Try(st, { { To = spot } }, {})
				check(look.Ok, "what Spot shows green can be built")
				local id = next(look.Parts)
				local n = 0
				local info = P.Ways(st, look, before, function() n += 1 end)
				check(n > 3, "it stops for breath")
				local after = {}
				for _, w in ipairs(info.Ways.List) do after[w.Key] = w end
				for _, w in ipairs(info.New) do
					opened += 1
					check(after[w.Key] == w and not w.Shut, "a way that opens is there")
					local f = P.Frame(info.Ways, w)
					frames += 1
					if f.Kind == "Door" then
						-- it lies in the wall of A (and of B), and leads out at its front
						local a = look.Plan.Parts[w.A]
						local ax0, ay0, az0, ax1, ay1, az1 = G.Box(a)
						local c = f.CFrame.Position
						check(c.X >= ax0 - 0.01 and c.X <= ax1 + 0.01 and c.Z >= az0 - 0.01 and c.Z <= az1 + 0.01 and c.Y > ay0 and c.Y < ay1, "a door is at its room")
						local out = f.CFrame * R.V3(0, 0, -f.Size.Z / 2 - 0.5)
						local inn = f.CFrame * R.V3(0, 0, f.Size.Z / 2 + 0.5)
						check(out.X < ax0 or out.X > ax1 or out.Z < az0 or out.Z > az1, "its front is outside")
						check(inn.X > ax0 and inn.X < ax1 and inn.Z > az0 and inn.Z < az1, "its back is inside")
						-- the wall is open there: no solid of the part in the middle of it
						for _, t in ipairs(Body.Things(a.Shape, info.Ways.Cuts[a.Id])) do
							local l = (Body.Cells(a) * t.CFrame):PointToObjectSpace(c)
							check(t.Kind ~= "Solid" or math.abs(l.X) > t.Size.X / 2 - 0.01 or math.abs(l.Y) > t.Size.Y / 2 - 0.01 or math.abs(l.Z) > t.Size.Z / 2 - 0.01, "the doorway is free")
						end
					else
						-- the ladder is in it
						local a = look.Plan.Parts[w.A]
						local found = false
						for _, t in ipairs(Body.Things(a.Shape, info.Ways.Cuts[a.Id])) do
							if t.Kind == "Ladder" then
								local l = f.CFrame:PointToObjectSpace((Body.Cells(a) * t.CFrame).Position)
								found = found or math.abs(l.X) <= f.Size.X / 2 and math.abs(l.Z) <= f.Size.Z / 2 and math.abs(l.Y) < 1
							end
						end
						check(found, "the ladder stands in its frame")
					end
				end
				for _, w in ipairs(info.Gone) do check(not after[w.Key] or after[w.Key].Shut or after[w.Key].At ~= w.At or after[w.Key].Side ~= w.Side or after[w.Key].X ~= w.X or after[w.Key].Z ~= w.Z, "a way that closes is gone") end
				for _, o in ipairs(info.None) do
					reasons[o.Why] = (reasons[o.Why] or 0) + 1
					check(look.Plan.Parts[o.Id] and (o.With == nil or look.Plan.Parts[o.With]), "it says between which two")
					if o.With then
						for _, w in ipairs(info.Ways.List) do
							check(not (w.Kind == "Door" and (w.A == o.Id and w.B == o.With or w.B == o.Id and w.A == o.With)), "and there is none")
						end
					else
						check(not info.Ways.Reached("i" .. o.Id), "nobody gets in there")
					end
				end
				-- the marks for turrets: MountMath lets one hang there, and nothing stands there
				local part = look.Parts[id]
				local host = Body.HostOf(part.Shape, part.Style, Body.Sides(info.Ways.Cuts[id].Doors), Body.Rects(info.Ways.Cuts[id].Free))
				for _, g in ipairs(P.Pegs(look.Plan, part, info.Ways.Cuts[id])) do
					pegs += 1
					local m = MM.Fit(host, LOOK.PegFoot, g)
					check(m and MM.Same(m, g) and not MM.OverDoor(host, m, LOOK.PegFoot), "a turret can hang there")
					local l = Body.Hitbox(part):PointToObjectSpace(g.CFrame.Position)
					check(math.abs(math.abs(g.Face == "Top" and l.Y or string.sub(g.Face, 2) == "X" and l.X or l.Z) - (g.Face == "Top" and host.Y or string.sub(g.Face, 2) == "X" and host.X or host.Z) / 2) < 0.02, "it is on the face")
					local out = g.Face == "Top" and g.CFrame.Position + R.V3(0, 1, 0) or g.CFrame * R.V3(0, 0, -1)
					local lv = math.floor(out.Y / 12)
					local on = look.Plan.At[lv] and look.Plan.At[lv][G.Key(math.floor(out.X / STEP), math.floor(out.Z / STEP))]
					check(on == nil or on == part.Id, "nothing stands before it")
				end
			end
		end
		-- moved with all it holds, in quarters: it stands there as it stood here
		for _ = 1, 6 do
			local p = list[random(1, #list)]
			local to = { Shape = p.Shape, X = p.X + random(-6, 6), Z = p.Z + random(-6, 6), Level = p.Level, Turn = (p.Turn + random(0, 3)) % 4 }
			local l = P.Carry(st, p.Id, to)
			check(#l == 1 + #Graph.With(ix, p.Id) and l[1].Id == p.Id, "it and all it holds")
			-- what they had below each other they have still
			local a, b = Graph.Index({}), Graph.Index({})
			for _, c in ipairs(l) do
				Graph.Put(a, ix.Parts[c.Id])
				local n = table.clone(c.To)
				n.Id = c.Id
				Graph.Put(b, n)
			end
			local same = true
			for _, c in ipairs(l) do
				local _, na = Graph.Below(a, a.Parts[c.Id])
				local _, nb = Graph.Below(b, b.Parts[c.Id])
				if na ~= nb or #Graph.Touching(a, a.Parts[c.Id]) ~= #Graph.Touching(b, b.Parts[c.Id]) then same = false end
			end
			check(same, "they lie to each other as before")
			carried += #l
			local look = P.Try(st, l, {})
			if look.Ok then moved += 1 end
		end
	end
	local text = {}
	for why, n in pairs(reasons) do table.insert(text, n .. "x " .. why) end
	table.sort(text)
	print(("%d ways drawn, %d marks for turrets, %d parts carried, %d places taken; no way because: %s"):format(frames, pegs, carried, moved, table.concat(text, ", ")))
	check(opened > 100 and pegs > 300 and moved > 20, "enough of everything")
	check(reasons[P.Why.Corner] and reasons[P.Why.Shaft], "it says why there is none")
end

---------------------------------------------------------------- the two open points of step 1 are told
do
	local st = mirror({ { Id = 1, Shape = "Room", X = 0, Z = 0, Level = 0, Turn = 0 }, { Id = 2, Shape = "Room", X = 0, Z = 0, Level = 1, Turn = 0 } })
	local function told(part, why)
		local look = P.Try(st, { { To = part } }, {})
		if not look.Ok then return false, look.Why end
		local info = P.Ways(st, look, Ways.Of(st.Plan))
		for _, o in ipairs(info.None) do if o.Why == why then return true, look, info end end
		return false, look, info
	end
	check(told({ Shape = "Bridge", X = 8, Z = 0, Level = 0, Turn = 0 }, P.Why.Walk), "a bridge at the very corner: no door")
	check(not told({ Shape = "Bridge", X = 8, Z = 1, Level = 0, Turn = 0 }, P.Why.Walk), "one step in: a door")
	local spot = R.Join.Spot(st.Plan, "Bridge", 27, 0, 2.25, 0, {}) -- (pointed at that very corner)
	local bad, look = told({ Shape = "Bridge", X = spot.X, Z = spot.Z, Level = spot.Level, Turn = spot.Turn }, P.Why.Walk)
	check(spot.X == 8 and spot.Z == 1 and not bad and look.Ok, "pointed at the corner it clicks on a step in, and nothing is said")
	st = mirror({ { Id = 1, Shape = "Room", X = 0, Z = 0, Level = 0, Turn = 0 }, { Id = 2, Shape = "Wall", X = 8, Z = 0, Level = 0, Turn = 0 } })
	check(told({ Shape = "Room", X = 0, Z = 0, Level = 1, Turn = 0 }, P.Why.Onto), "a storey put on a tower with a wall flush at its corner: no door onto that wall")
	st = mirror({ { Id = 1, Shape = "Room", X = 0, Z = 0, Level = 0, Turn = 0 }, { Id = 2, Shape = "Wall", X = 8, Z = 3, Level = 0, Turn = 0 } })
	check(not told({ Shape = "Room", X = 0, Z = 0, Level = 1, Turn = 0 }, P.Why.Onto), "at the middle of its side: a door, nothing to say")
	st = mirror({ { Id = 1, Shape = "TowerSquare", X = 0, Z = 0, Level = 0, Turn = 0 }, { Id = 2, Shape = "TowerSquare", X = 6, Z = 0, Level = 0, Turn = 0 },
		{ Id = 3, Shape = "TowerSquare", X = 0, Z = 6, Level = 0, Turn = 0 }, { Id = 4, Shape = "TowerSquare", X = 6, Z = 6, Level = 0, Turn = 0 } })
	check(told({ Shape = "TowerRound", X = 2, Z = 2, Level = 1, Turn = 0 }, P.Why.Shaft), "a round tower on four square ones: no ladder")
end

---------------------------------------------------------------- turned where it stands, with all it holds
do
	local turned, refused = 0, 0
	for seed = 1, 40 do
		local _, list = Build(seed * 97, 24, { High = 0.45 })
		local st = mirror(list)
		for _, p in ipairs(list) do
			local by = random(1, B.Shapes[p.Shape].Slant and 7 or 3)
			local moves, look = P.Turn(st, p.Id, by, {})
			check(#moves == 1 + #Graph.With(st.Plan, p.Id), "all it holds comes along")
			check(st.Plan.Parts[p.Id] == p, "nothing is changed by asking")
			if look.Ok then
				turned += 1
				local shape, turn = Join.Turned(p.Shape, p.Turn, by)
				local first
				for _, m in ipairs(moves) do if m.Id == p.Id then first = m.To end end
				check(first.Shape == shape and first.Turn == turn and first.Level == p.Level, "turned, on its storey")
				local x, _, z = G.Centre(p)
				local x2, _, z2 = G.Centre(first)
				check(math.abs(x - x2) <= (LOOK.TurnReach + 1) * STEP and math.abs(z - z2) <= (LOOK.TurnReach + 1) * STEP, "about where it was")
				check(count(look.Plan.Parts) == #list and #Graph.Fall(look.Plan) == 0, "nothing is lost, nothing hangs in the air")
			else
				refused += 1
				check(type(look.Why) == "string", "or why not")
			end
		end
	end
	check(turned > 300 and refused > 20, "enough of both: " .. turned .. " / " .. refused)
	-- where a door in a side would be: on that side, in its middle
	for turn = 0, 3 do
		for side = 1, 4 do
			local part = { Id = 1, Shape = "Room", X = 0, Z = 0, Level = 1, Turn = turn }
			local f = P.Side(part, side)
			local x, _, z = G.Centre(part)
			local d = f.CFrame.Position - R.V3(x, f.CFrame.Position.Y, z)
			local lx, lz = 0, 0
			for i = 1, 4 do if G.LocalSide(i, turn) == side then lx, lz = ({ 0, 1, 0, -1 })[i], ({ -1, 0, 1, 0 })[i] end end
			check(d.X * lx + d.Z * lz > 6 and math.abs(d.X * lz) + math.abs(d.Z * lx) < 0.01, "side " .. side .. " turned " .. turn)
		end
	end
	-- may a way be changed?
	local st = mirror({ { Id = 1, Shape = "Room", X = 0, Z = 0, Level = 0, Turn = 0, Owner = 1 }, { Id = 2, Shape = "Room", X = 8, Z = 0, Level = 0, Turn = 0, Owner = 2 } })
	local ways = Ways.Of(st.Plan, st.Shut, st.Open)
	local key
	for k, w in pairs(ways.ByKey) do if w.Kind == "Door" and w.B then key = k end end
	local function mine(who) return function(id) return st.Plan.Parts[id].Owner == who end end
	check(key and State.CanWay(st, ways, key, true, mine(1)) and State.CanWay(st, ways, key, true, mine(2)), "either side may wall it up")
	check(not State.CanWay(st, ways, key, true, mine(3)), "nobody else")
	check(next(st.Shut) == nil, "asking changes nothing")
	check(State.CanWay(st, ways, "1@3", false, mine(1)) and not State.CanWay(st, ways, "1@3", false, mine(2)), "a door to the outside: only one's own part")
	check(not State.CanWay(st, ways, "9@3", false) and not State.CanWay(st, ways, "x", false) and not State.CanWay(st, ways, nil, false), "nothing there")
end

---------------------------------------------------------------- cost
do
	local ix, list = Build(4242, 60, { High = 0.5 })
	local st = mirror(list)
	local before = Ways.Of(ix)
	local q = list[30]
	local x, y, z = G.Centre(q)
	local spot = Join.Spot(ix, "Wall", x + 12, y, z, 0, {})
	local t = os.clock()
	for _ = 1, 20 do P.Try(st, { { To = { Shape = "Wall", X = 30, Z = 30, Level = 0, Turn = 0 } } }, {}) end
	local a = (os.clock() - t) / 20
	local look = P.Try(st, { { To = { Shape = "Wall", X = 30, Z = 30, Level = 0, Turn = 0 } } }, {})
	local most, last = 0, os.clock()
	t = os.clock()
	last = t
	P.Ways(st, look, before, function() local now = os.clock() most = math.max(most, now - last) last = now end)
	print(("%d parts (Lune, no native code): would it fit %.1f ms; its ways %.1f ms, at most %.1f ms in one piece"):format(#list, a * 1000, (os.clock() - t) * 1000, most * 1000))
end
done()
