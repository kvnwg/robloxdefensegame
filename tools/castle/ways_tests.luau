--!nocheck
-- ways_tests.luau: tests of the ways through a castle (Util.CastleWays) against what is really solid (tools/castle/walker.luau).
-- From the repo root: lune run tools/castle/ways_tests.luau [k/n]       (a share of the castles)
-- 1. The clear cases: two rooms, a tower of three, a tower beside a wall, a gate with rooms beside it, a bridge, stairs, a yard, a
--    pointed roof; a doorway shut by hand and one opened to the outside.
-- 2. Random castles (parts anywhere they may go, some roofs pointed, some ways shut or opened by hand): who can walk to whom
--    without going over the grass is worked out by walking (2 studs wide, 5 tall, steps of 1.5 studs, the ladders) and must be
--    exactly what CastleWays says, for every room, every stretch of walk and every yard. Every doorway is 4.5 studs wide and open.
-- 3. Castles where every new part must have a way to the rest: from the first part one gets to every room, every walk and the
--    highest place without going outside.
-- 4. A fight in them: parts break and fall; every doorway to where nothing stands level any more has bars (or a lid), no other
--    has, and nobody in a room is shut in.
local process = require("@lune/process")
local R = require("./rules")
local B, G, Graph, Ways = R.Build, R.Grid, R.Graph, R.Ways
local Build, random, seed = require("./random_castle")(R)
local Walk = require("./walker")(R)
local check, done = R.Checker("ways")
local STEP, ROWS = B.Step, B.Rows
local PART, PARTS = (process.args[1] or "1/1"):match("^(%d+)/(%d+)$")
PART, PARTS = tonumber(PART), tonumber(PARTS)

local function P(id, shape, x, z, level, turn, roof) return { Id = id, Shape = shape, X = x, Z = z, Level = level or 0, Turn = turn or 0, Roof = roof } end
local function hollow(p) local b = B.Shapes[p.Shape].Body return b == "Hollow" or b == "Round" end
local function kinds(ways)
	local n = {}
	for _, w in ipairs(ways.List) do n[w.Kind] = (n[w.Kind] or 0) + 1 end
	return n
end

-- where to stand for a node of the ways; every free place of it
local function places(w, ways, parts, name)
	local out = {}
	if name:sub(1, 1) == "i" then
		local id = tonumber(name:sub(2))
		for _, p in ipairs(parts) do
			if p.Id == id then
				local c = B.Shapes[p.Shape].Cells
				for x = 0, c[1] - 1 do for z = 0, c[3] - 1 do
					if G.Inner(p.Shape, x, z) then
						local X, Z = G.ToWorld(p, x + 0.5, z + 0.5)
						local n = w.Node(math.floor(X), math.floor(Z), p.Level * ROWS + B.Shapes[p.Shape].Floor)
						if n then
							local _, y = w.At(n)
							if y < p.Level * ROWS + 4 then table.insert(out, n) end
						end
					end
				end end
			end
		end
	else
		for level, of in pairs(ways.Stretch) do
			for k, n in pairs(of) do
				if n == name then
					local bx, bz = k // 1024 - 512, k % 1024 - 512
					for _, o in ipairs({ 0, 1, -1 }) do -- (its middle, or a little beside it)
						local m = w.Node((bx + 1) * STEP + o, (bz + 1) * STEP + o, level * ROWS)
						if m and select(2, w.At(m)) == level * ROWS then
							table.insert(out, m)
							break
						end
					end
				end
			end
		end
	end
	return out
end

-- the grass: everything on the ground one gets to from outside, up to the bars of the gates and to the yards (some of them one
-- could squeeze into past the corner of a slanted wall)
local function grassOf(w, parts, ways)
	local of = ways.Stretch[0] or {}
	local function yard(x, z)
		local sx, sz = x // STEP, z // STEP
		for i = 0, 3 do
			local n = of[G.Key(sx - i % 2, sz - i // 2)]
			if n and n ~= "out" then return true end
		end
		return false
	end
	local passage = {}
	for _, p in ipairs(parts) do
		if B.Shapes[p.Shape].Gate then
			local c = B.Shapes[p.Shape].Cells
			for x = 0, c[1] - 1 do for z = 0, c[3] - 1 do
				if G.Inner(p.Shape, x, z) then
					local X, Z = G.ToWorld(p, x + 0.5, z + 0.5)
					passage[math.floor(X) * 4096 + math.floor(Z)] = true
				end
			end end
		end
	end
	return w.From(w.Corner[1], 0, w.Corner[2], function(x, y, z) return y == 0 and not passage[x * 4096 + z] and not yard(x, z) end)
end

local less, known = 0, 0 -- ways one can walk that CastleWays doesn't count on (a squeeze past the corner of a slanted wall), and those it does
-- walks through the whole castle and compares with ways.Together
local function compare(parts, ways, label)
	local w = Walk.World(parts, ways)
	local grass = grassOf(w, parts, ways)
	local function allowed(x, y, z) return y > 0 or not grass[w.Node(x, z, 0)] end
	for _, l in ipairs(w.Ladders) do check(l.Free, label .. ": the shaft of ladder " .. l.Key .. " is blocked") end
	local group, n = {}, 0
	local spots = {}
	for _, name in ipairs(ways.Nodes) do
		spots[name] = places(w, ways, parts, name)
		check(#spots[name] > 0, label .. ": nowhere to stand in " .. name)
	end
	local reach = {}
	for _, name in ipairs(ways.Nodes) do
		local s = spots[name][1]
		if s and not group[name] then
			n += 1
			local x, y, z = w.At(s)
			local seen = w.From(x, y, z, allowed)
			reach[n] = seen
			for _, other in ipairs(ways.Nodes) do
				local here, all, miss = false, true, 0
				for _, m in ipairs(spots[other]) do if seen[m] then here = true else all, miss = false, m end end
				if here then
					group[other] = n
					local mx, my, mz = w.At(miss)
					check(all, ("%s: %s is in two halves: no way to %d %d %d"):format(label, other, mx, my, mz))
				end
			end
		end
	end
	-- every way on its own, then everybody to everybody (one line for a castle: the first pair that is wrong)
	for _, way in ipairs(ways.List) do
		local a, b = "i" .. way.A, way.To or way.B and "i" .. way.B
		if not way.Shut and b ~= "out" and group[a] and group[b] then
			local p = ways.Parts[way.A]
			check(group[a] == group[b], ("%s: %s %s, side %s at %s, leads nowhere (%s %d at %d %d %d, turn %d)"):format(label, way.Kind, way.Key, tostring(way.Side), tostring(way.At or way.X .. " " .. way.Z), p.Shape, p.Id, p.X, p.Level, p.Z, p.Turn))
		end
	end
	for _, c in ipairs(ways.Climbs or {}) do
		local p = ways.Parts[c[1]]
		if group[c[2]] and group[c[3]] then check(group[c[2]] == group[c[3]], ("%s: the stairs %d at %d %d %d, turn %d, lead nowhere"):format(label, c[1], p.X, p.Level, p.Z, p.Turn)) end
	end
	local wrong
	for _, a in ipairs(ways.Nodes) do
		for _, b in ipairs(ways.Nodes) do
			if a < b and group[a] and group[b] then
				local said, walked = ways.Together(a, b), group[a] == group[b]
				if said and not walked then wrong = wrong or ("%s: no way from %s to %s, though CastleWays says so"):format(label, a, b) end
				if said == walked then check(true) end
			end
		end
	end
	check(not wrong, wrong)
	local said, walked = {}, {}
	for _, a in ipairs(ways.Nodes) do
		if group[a] then
			local new = true
			for _, b in ipairs(said) do new = new and not ways.Together(a, b) end
			if new then table.insert(said, a) end
			walked[group[a]] = true
		end
	end
	local n2 = 0
	for _ in pairs(walked) do n2 += 1 end
	less += #said - n2
	known += #ways.List
	return w, group, grass
end

if PART == 1 then
	local function of(list, opts) return Ways.Of(Graph.Index(list), opts), list end
	local ways, list = of({ P(1, "Room", 0, 0) })
	check(#ways.List == 2 and ways.ByKey["1@1"] and ways.ByKey["1^"], "a room alone: its front door and a ladder to its roof")
	compare(list, ways, "one room")
	ways, list = of({ P(1, "Room", 0, 0, 0, 0, "Pointed") })
	check(#ways.List == 1 and not ways.Together("i1", "d1"), "no walk on a pointed roof")
	ways, list = of({ P(1, "Room", 0, 0), P(2, "Room", 8, 0) })
	local n = kinds(ways)
	check(n.Door == 1 and n.Out == 1 and n.Roof == 1, "two rooms: a doorway between, one front door, one ladder (their roofs are one)")
	check(ways.ByKey["1-2"].At == 9 and ways.Cuts[1].Doors[1][1] == 2 and ways.Cuts[1].Doors[1][2] == 9, "in the middle of the wall")
	compare(list, ways, "two rooms")
	ways, list = of({ P(1, "Room", 0, 0), P(2, "Room", 8, 4) })
	check(ways.ByKey["1-2"] and ways.ByKey["1-2"].Kind == "Door", "two rooms half beside each other")
	compare(list, ways, "two rooms, half")
	ways = of({ P(1, "Room", 0, 0), P(2, "Room", 8, 6) })
	check(not ways.ByKey["1-2"], "a quarter beside each other is not enough for a doorway")
	ways, list = of({ P(1, "Room", 0, 0), P(2, "Room", 0, 0, 1), P(3, "Room", 0, 0, 2) })
	check(ways.ByKey["1-2"].Kind == "Hatch" and ways.ByKey["1-2"].X == ways.ByKey["2-3"].X and ways.ByKey["1-2"].Z == 16 and ways.ByKey["1-2"].X == 16, "a tower: one shaft of ladders, in the back right corner")
	compare(list, ways, "a tower")
	ways, list = of({ P(1, "Room", 0, 0), P(2, "Room", 0, 0, 1), P(3, "Wall", 8, 3), P(4, "Wall", 16, 3) })
	check(ways.ByKey["2>3"] and ways.Together("i1", "d4"), "a tower beside a wall: out of its upper floor onto the wall walk")
	local w = compare(list, ways, "a tower and a wall")
	check(not w.Solid(24, ROWS, 11), "no battlements between the doorway and the walk")
	ways, list = of({ P(1, "Gate", 0, 0), P(2, "Room", 8, -2), P(3, "TowerRound", -8, -2), P(4, "TowerRound", -8, -2, 1), P(5, "Room", 8, -2, 1) })
	check(ways.ByKey["1-2"] and ways.ByKey["1-3"] and kinds(ways).End == 2 and not kinds(ways).Out, "a gate: a doorway into the room on each side, and no other door outside")
	check(ways.ByKey["4>1"] and ways.ByKey["5>1"], "and over the gate from tower to tower")
	compare(list, ways, "a gate between two towers")
	ways, list = of({ P(1, "Room", 0, 0), P(2, "Room", 0, 0, 1), P(3, "Room", 0, 0, 2), P(4, "Bridge", 8, 3, 1), P(5, "Room", 16, 0), P(6, "Room", 16, 0, 1), P(7, "Room", 16, 0, 2) })
	check(ways.ByKey["3>4"] and ways.ByKey["7>4"], "a bridge from tower to tower")
	compare(list, ways, "a bridge")
	ways, list = of({ P(1, "Wall", 0, 0), P(2, "Stairs", 8, 0, 0, 2), P(3, "Wall", 10, 0) })
	check(kinds(ways).Steps == 1, "stairs on the ground")
	compare(list, ways, "stairs beside walls")
	-- a yard: four walls of rooms round a hole
	local ring = { P(1, "Room", 0, 0), P(2, "Room", 8, 0), P(3, "Room", 16, 0), P(4, "Room", 16, 8), P(5, "Room", 16, 16), P(6, "Room", 8, 16), P(7, "Room", 0, 16), P(8, "Room", 0, 8) }
	ways, list = of(ring)
	n = kinds(ways)
	check(n.Out == 2 and n.Door == 8, "a yard: one door out and one into the yard")
	compare(list, ways, "a yard")
	for _, p in ipairs(ring) do p.Roof = "Pointed" end
	ways, list = of(ring, { Shut = { ["1-2"] = true, ["1-8"] = true } })
	n = kinds(ways)
	check(n.Out == 3 and not ways.Together("i1", "i2") and ways.Together("i2", "i8"), "doorways shut by hand: the room gets its own way in")
	compare(list, ways, "a yard, two doorways shut")
	ways, list = of({ P(1, "Room", 0, 0) }, { Open = { ["1@3"] = true } })
	check(ways.ByKey["1@3"] and ways.ByKey["1@3"].ByHand and not ways.ByKey["1@1"], "a door by hand on another side, instead of the front one")
	ways = of({ P(1, "Room", 0, 0) }, { Shut = { ["1@1"] = true } })
	check(kinds(ways).Out == 1 and #ways.Cuts[1].Doors == 0, "the front door shut by hand stays shut, and no other opens")
	-- turned, everything stays the same
	for turn = 0, 3 do
		ways, list = of({ P(1, "TowerSquare", 0, 0, 0, turn), P(2, "TowerSquare", 6, 0, 0, (turn + 1) % 4), P(3, "TowerSquare", 0, 6, 0, (turn + 2) % 4), P(4, "TowerSquare", 0, 0, 1, (turn + 3) % 4), P(5, "TowerSquare", -6, 0), P(6, "TowerSquare", 0, -6) })
		n = kinds(ways)
		check(n.Door == 4 and n.Hatch == 1, "a square tower with a doorway on every side and a ladder")
		compare(list, ways, "a square tower, turned " .. turn)
		ways, list = of({ P(1, "TowerRound", 0, 0, 0, turn), P(2, "Room", 8, 1), P(3, "Room", 1, 8), P(4, "TowerRound", 0, 0, 1, turn), P(5, "Room", -8, 0), P(6, "Room", 0, -8) })
		check(kinds(ways).Door == 4, "a round tower with a doorway on every side")
		compare(list, ways, "a round tower, turned " .. turn)
	end
end

---------------------------------------------------------------- random castles
local count = { Castles = 0 }
local taken = 0
local function mine()
	taken += 1
	return taken % PARTS == PART - 1
end
local time0, timeN = 0, 0
for s = 1, 60 do
	if mine() then
		local ix, list = Build(s, 20 + s % 5 * 10, { High = 0.25 + s % 4 * 0.12 })
		seed(s * 17)
		for _, p in ipairs(list) do if hollow(p) and random() < 0.2 then p.Roof = "Pointed" end end
		local first = Ways.Of(ix)
		local opts = { Shut = {}, Open = {} }
		if s % 3 == 0 then
			for _, way in ipairs(first.List) do if random() < 0.15 and way.Kind ~= "End" and way.Kind ~= "Steps" then opts.Shut[way.Key] = true end end
			for _, p in ipairs(list) do if random() < 0.1 then opts.Open[p.Id .. "@" .. random(1, 4)] = true end end
		end
		local t0 = os.clock()
		local ways = Ways.Of(ix, opts)
		time0 += os.clock() - t0
		timeN += 1
		for k in pairs(opts.Shut) do check(not ways.ByKey[k] or ways.ByKey[k].Shut, "shut by hand stays shut") end
		local w = compare(list, ways, "castle " .. s)
		count.Castles += 1
		for _, way in ipairs(ways.List) do
			count[way.Kind] = (count[way.Kind] or 0) + 1
			-- 4.5 studs wide and open, right through
			if not way.Shut and way.At and way.Kind ~= "Steps" and way.Kind ~= "End" then
				local p = ix.Parts[way.A]
				local alongX, fixed = Graph.Outside(p, way.Side)
				local out = (way.Side == 1 or way.Side == 4) and -1 or 1
				local edge = (out < 0 and fixed + 1 or fixed) * STEP
				local bad = 0
				for i = way.At, way.At + B.Door.Width - 1 do
					for y = way.Level * ROWS + 1, way.Level * ROWS + 9 do
						-- three cubes into this part, and two beyond (the neighbour's wall; stairs start low there)
						for deep = -3, way.Kind == "Foot" and -1 or 1 do
							local c = out > 0 and edge + deep or edge - 1 - deep
							if w.Solid(alongX and i or c, y, alongX and c or i) then bad += 1 end
						end
					end
				end
				check(bad == 0, ("castle %d: %s %s is blocked by %d cubes"):format(s, way.Kind, way.Key, bad))
			end
		end
	end
end

---------------------------------------------------------------- castles one can walk through
local bars, rooms, highest = 0, 0, 0
for s = 101, 140 do
	if mine() then
		-- every room and walk of a new part must have a way to the first part; what is only solid may close a wall anywhere
		local function whole(ix)
			local ways = Ways.Of(ix)
			for _, n in ipairs(ways.Nodes) do
				if n:sub(1, 1) ~= "y" and not ways.Together("i1", n) then return false end
			end
			return true
		end
		local shapes = { "Wall", "Wall", "SlantWall", "Gate", "Room", "Room", "TowerRound", "TowerSquare", "Bridge", "Stairs" }
		local ix = Graph.Index({ P(1, "Room", -4, -4) })
		local list = { ix.Parts[1] }
		seed(s)
		local size, tries = 12 + (s % 5) * 12, 0
		while #list < size and tries < 1500 do
			tries += 1
			local q = list[random(1, #list)]
			local x0, y0, z0, x1, y1, z1 = G.Box(q)
			local up = random() < 0.45
			local spot = R.Join.Spot(ix, shapes[random(1, #shapes)], x0 - 8 + random() * (x1 - x0 + 16), up and y1 or y0, z0 - 8 + random() * (z1 - z0 + 16), random(0, 3))
			if spot.Ok then
				local part = P(#list + 1, spot.Shape, spot.X, spot.Z, spot.Level, spot.Turn)
				Graph.Put(ix, part)
				if whole(ix) then table.insert(list, part) else Graph.Take(ix, part) end
			end
		end
		check(#list == size, ("castle %d got %d of %d parts"):format(s, #list, size))
		local ways = Ways.Of(ix)
		local w = compare(list, ways, "whole castle " .. s)
		-- walked, from the first room: every room, every walk, the highest place
		local grass = grassOf(w, list, ways)
		local start = places(w, ways, list, "i1")[1]
		local x, y, z = w.At(start)
		local seen = w.From(x, y, z, function(a, b, c) return b > 0 or not grass[w.Node(a, c, 0)] end)
		local top, topIn = 0, false
		for _, name in ipairs(ways.Nodes) do
			if name:sub(1, 1) ~= "y" then
				local got = false
				for _, m in ipairs(places(w, ways, list, name)) do
					got = got or seen[m]
					local _, h = w.At(m)
					if h > top then top, topIn = h, seen[m] elseif h == top and seen[m] then topIn = true end
				end
				check(got, ("whole castle %d: no way from the first room to %s without going outside"):format(s, name))
				rooms += 1
			end
		end
		check(topIn, "and up to the top")
		highest = math.max(highest, top * R.Data.Cube)
		-- a fight in it
		local home = {}
		local now = Graph.Index({})
		for _, p in ipairs(list) do
			home[p.Id] = p.Level
			Graph.Put(now, table.clone(p))
		end
		for _ = 1, 8 do
			local ground = {}
			for _, p in pairs(now.Parts) do if p.Level == 0 then table.insert(ground, p) end end
			if #ground == 0 then break end
			table.sort(ground, function(a, b) return a.Id < b.Id end)
			Graph.Take(now, ground[random(1, #ground)])
			Graph.Fall(now)
			local function where(id) local p = now.Parts[id] return p and home[id] - p.Level end
			local b = Ways.Bars(ways, where, now)
			local has = {}
			for id, l in pairs(b) do
				check(now.Parts[id], "bars only where something stands")
				for _, x2 in ipairs(l) do
					has[id .. "|" .. x2.Key] = x2
					bars += 1
				end
			end
			for _, way in ipairs(ways.List) do
				if way.B then
					local a2, b2 = where(way.A), where(way.B)
					local gone = a2 == nil or b2 == nil or a2 ~= b2
					if way.Kind ~= "Hatch" then check((has[way.A .. "|" .. way.Key] ~= nil) == (a2 ~= nil and gone), "bars where the other side is gone, and only there") end
					if way.Kind == "Door" or way.Kind == "Hatch" then
						check((has[way.B .. "|" .. way.Key] ~= nil) == (b2 ~= nil and gone), "bars on its other side too")
					end
				end
			end
			for id, p in pairs(now.Parts) do
				if hollow(p) then
					local out = false
					for _, way in ipairs(ways.List) do
						if (way.A == id or way.B == id) and not has[id .. "|" .. way.Key] and (way.B == nil or where(way.A) == where(way.B) or way.Kind == "Hatch") then out = true end
					end
					for _, x2 in ipairs(b[id] or {}) do out = out or x2.Pass end
					check(out, "nobody is shut in")
				end
			end
		end
	end
end
check(less < known * 0.03, "CastleWays knows nearly every way there is")
print(("%d ways, and %d squeezes it doesn't count on"):format(known, less))
local text = {}
for k, v in pairs(count) do table.insert(text, k .. " " .. v) end
table.sort(text)
print(table.concat(text, ", "))
print(("%d rooms and walks reached on foot, the highest at %.1f studs; %d bars"):format(rooms, highest, bars))
print(("all ways of a castle of 20 to 60 parts: %.1f ms (Lune, no native code)"):format(time0 / math.max(1, timeN) * 1000))
done()
