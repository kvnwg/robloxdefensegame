--!nocheck
-- graph_tests.luau: tests of what holds a castle up and what comes down (Util.CastleGraph). From the repo root:
--   lune run tools/castle/graph_tests.luau
-- The clear cases (a floor on a floor, half over the edge, hanging on a neighbour, a bridge between two towers with one of them
-- gone), then 80 random castles: Stand is the same as a second, slower way of working it out; With names exactly the parts
-- that lose their hold; and 25 breaks in a row, as in a fight: after each one everything left stands, nothing overlaps, nothing
-- moved sideways or up, what falls falls onto something (or the ground), nothing falls that was still held, and what stood on it
-- comes down with it, the lowest first.
local R = require("./rules")
local B, G, Graph, C = R.Build, R.Grid, R.Graph, R.Config
local Build, random, seed = require("./random_castle")(R)
local check, done = R.Checker("graph")
local ST = C.Stand

local function P(id, shape, x, z, level, turn) return { Id = id, Shape = shape, X = x, Z = z, Level = level or 0, Turn = turn or 0 } end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end

do -- a tower of three rooms: the ground floor goes, and the two above come down one storey
	local a, b, c = P(1, "Room", 0, 0), P(2, "Room", 0, 0, 1), P(3, "Room", 0, 0, 2)
	local ix = Graph.Index({ a, b, c })
	check(table.concat(Graph.With(ix, 1), " ") == "2 3", "what stands on it goes with it")
	check(#Graph.With(ix, 3) == 0, "the top holds nothing")
	Graph.Take(ix, a)
	local f = Graph.Fall(ix)
	check(#f == 2 and f[1].Id == 2 and f[1].To == 0 and f[2].To == 1 and f[2].From == 2, "both come down one storey, the lower one first")
	check(b.Landed and c.Landed, "and lie as they fell")
end
do -- half over the edge: it holds; its base gone it falls beside what is left
	local ix = Graph.Index({ P(1, "Room", 0, 0), P(2, "Room", 4, 0, 1), P(3, "Wall", 8, 0) })
	check(Graph.Stand(ix)[2] == 0, "half of it is enough")
	Graph.Take(ix, ix.Parts[1])
	local f = Graph.Fall(ix)
	check(#f == 0 and ix.Parts[2].Level == 1 and ix.Parts[2].Landed, "a wall still under a corner of it catches it")
	Graph.Take(ix, ix.Parts[3])
	f = Graph.Fall(ix)
	check(#f == 1 and ix.Parts[2].Level == 0, "until that goes too")
end
do -- a bridge between two towers holds as long as one of them stands; two bridges hold with one tower, a third does not
	local list = { P(1, "Room", 0, 0), P(2, "Room", 0, 0, 1), P(3, "Bridge", 8, 3, 1), P(4, "Bridge", 16, 3, 1), P(5, "Bridge", 24, 3, 1), P(6, "Room", 32, 0), P(7, "Room", 32, 0, 1) }
	local ix = Graph.Index(list)
	local out = Graph.Stand(ix)
	check(out[3] == 1 and out[4] == 2 and out[5] == 1, "each hangs on the nearer tower")
	check(table.concat(Graph.With(ix, 7), " ") == "5", "one tower less: the bridge farthest from the other one goes")
	-- bridges alone don't hold each other
	Graph.Take(ix, list[2])
	Graph.Take(ix, list[7])
	local f = Graph.Fall(ix)
	check(#f == 3 and list[3].Level == 0 and list[4].Level == 0 and list[5].Level == 0, "no tower: they fall")
end
do -- hanging counts on upwards: out over the edge once is far enough for everything on top of it
	local ix = Graph.Index({ P(1, "Room", 0, 0), P(2, "Room", 0, 0, 1), P(3, "Room", 8, 0, 1), P(4, "Room", 8, 0, 2), P(5, "Room", 16, 0, 2) })
	local out = Graph.Stand(ix)
	check(out[3] == 1 and out[4] == 1 and out[5] == 2, "out over the edge adds up through the storeys")
	check(Graph.Holds(ix, out, P(9, "Room", 24, 0, 2)) == nil, "and stops")
end
do -- nothing stands on stairs, but something can lie on them
	local ix = Graph.Index({ P(1, "Stairs", 0, 0) })
	local ok, why = Graph.Holds(ix, Graph.Stand(ix), P(2, "Wall", 0, 0, 1, 1))
	check(not ok and why == "Edge", "stairs hold nothing up")
end

-- a bridge has no legs: on the ground it needs a neighbour, and so does what stands on it
do
	local list = { P(1, "Bridge", 0, 0), P(2, "Room", 8, 0), P(3, "Wall", 0, 0, 1) }
	local ix = Graph.Index({ list[1] })
	local ok, why = Graph.Holds(Graph.Index({}), {}, list[1])
	check(not ok and why == "Air", "a bridge alone on the ground")
	check(next(Graph.Stand(ix)) == nil, "a bridge alone doesn't stand")
	ix = Graph.Index(list)
	local out = Graph.Stand(ix)
	check(out[1] == 1 and out[2] == 0 and out[3] == 1, "a bridge at a room, a wall on the bridge")
	check(#Graph.With(ix, 2) == 2, "both go with the room")
	Graph.Take(ix, list[2])
	local fell = Graph.Fall(ix)
	check(#fell == 0 and list[1].Landed and list[1].Level == 0 and list[3].Level == 1, "it lies on the ground, the wall on it")
end

-- standing, worked out again from the picture: a part stands when it can be reached from the ground, one step at a time
local function slow(ix)
	local out = {}
	for id, p in pairs(ix.Parts) do if p.Level == 0 and (p.Landed or p.Shape ~= "Bridge") then out[id] = 0 end end
	for reach = 0, ST.Reach do
		local again = true
		while again do
			again = false
			for id, p in pairs(ix.Parts) do
				if not out[id] then
					local on, all = 0, 0
					for _, c in ipairs((G.Mask(p.Shape, p.Turn))) do
						all += 1
						local u = ix.At[p.Level - 1] and ix.At[p.Level - 1][G.Key(p.X + c[1], p.Z + c[2])]
						if u and out[u] and out[u] <= reach and (p.Landed or B.Shapes[ix.Parts[u].Shape].Top) then on += 1 end
					end
					if on > 0 and (p.Landed or on * 2 >= all) then out[id] = reach again = true end
				end
			end
		end
		-- one part farther out, sideways
		local next = {}
		for id, p in pairs(ix.Parts) do
			if not out[id] and not p.Landed then
				for _, t in ipairs(Graph.Touching(ix, p)) do
					if out[t.Id] == reach and not ix.Parts[t.Id].Landed then next[id] = reach + 1 end
				end
			end
		end
		if reach < ST.Reach then for id, v in pairs(next) do out[id] = v end end
	end
	return out
end

local function same(a, b)
	for k, v in pairs(a) do if b[k] ~= v then return false end end
	return count(a) == count(b)
end

local falls, breaks, deepest = 0, 0, 0
for s = 1, 80 do
	local ix, list = Build(s, 45, { High = 0.45 })
	check(same(Graph.Stand(ix), slow(ix)), "standing, worked out two ways")
	for _ = 1, 6 do
		local id = list[random(1, #list)].Id
		local lost = Graph.With(ix, id)
		local c = Graph.Copy(ix)
		Graph.Take(c, c.Parts[id])
		local out = slow(c)
		local n = 0
		for other in pairs(c.Parts) do if not out[other] then n += 1 check(table.find(lost, other), "With misses one") end end
		check(n == #lost, "With names too many")
	end
	-- a fight: parts break, the lowest ones mostly
	local left = {}
	for _, p in ipairs(list) do table.insert(left, p) end
	seed(s * 31)
	for _ = 1, 25 do
		if #left == 0 then break end
		local ground = {}
		for i, p in ipairs(left) do if p.Level == 0 then table.insert(ground, i) end end
		local i = random() < 0.8 and ground[random(1, #ground)] or random(1, #left)
		local gone = table.remove(left, i)
		breaks += 1
		local before, held = {}, {}
		for _, p in ipairs(left) do before[p.Id] = { p.X, p.Z, p.Level } end
		Graph.Take(ix, gone)
		local out0 = slow(ix)
		for id in pairs(out0) do held[id] = true end
		local list2 = Graph.Fall(ix)
		falls += #list2
		local last = -1
		for _, f in ipairs(list2) do
			local p = ix.Parts[f.Id]
			check(f.To < f.From and p.Level == f.To and f.From == before[f.Id][3], "a fall goes down, from where it was")
			check(f.To >= last, "the lowest first")
			last = f.To
			deepest = math.max(deepest, f.From - f.To)
			local _, under = Graph.Below(ix, p)
			check(p.Level == 0 or under > 0, "it lands on something")
			check(not held[f.Id], "nothing falls that was held")
		end
		local out = Graph.Stand(ix)
		check(same(out, slow(ix)), "standing after a fall, worked out two ways")
		local seen, n = {}, 0
		for _, p in ipairs(left) do
			n += 1
			check(out[p.Id] ~= nil, "everything left stands")
			check(p.X == before[p.Id][1] and p.Z == before[p.Id][2] and p.Level <= before[p.Id][3], "it only goes straight down")
			for _, c in ipairs((G.Mask(p.Shape, p.Turn))) do
				local k = p.Level * 2 ^ 21 + G.Key(p.X + c[1], p.Z + c[2])
				check(not seen[k], "two parts in one place after a fall")
				seen[k] = true
				check(ix.At[p.Level][G.Key(p.X + c[1], p.Z + c[2])] == p.Id, "the index keeps up")
			end
		end
		check(count(ix.Parts) == n, "none got lost")
	end
end
print(("%d breaks, %d parts fell, the deepest %d storeys"):format(breaks, falls, deepest))
check(falls > 300, "enough falls")
do
	local ix, list = Build(4, 60, { High = 0.3 })
	local n, times = 0, 0
	for _, p in ipairs(list) do
		if p.Level == 0 then
			local c = Graph.Index({})
			for _, q in ipairs(list) do Graph.Put(c, table.clone(q)) end
			local t1 = os.clock()
			Graph.Take(c, c.Parts[p.Id])
			Graph.Fall(c)
			n += os.clock() - t1
			times += 1
		end
	end
	print(("a part of 60 breaks: %.2f ms on average for what falls (Lune, no native code)"):format(n / times * 1000))
end
done()
