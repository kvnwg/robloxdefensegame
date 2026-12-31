--!nocheck
-- join_tests.luau: tests of how castle parts go together (Util.CastleJoin). From the repo root:
--   lune run tools/castle/join_tests.luau
-- Every shape against every shape, every turn, every side, every place along it: where they touch there is no gap, cube by cube;
-- turning a wall by 45 degrees eight times gives it back and points where a CFrame would; the clear cases one by one (a wall in the
-- middle of a room's side, at its corner, on its roof half over the edge, a bridge out of a tower, a gate upstairs, too far out);
-- then 60 castles of up to 60 parts built by pointing at random: what Spot offers is legal, never overlaps, touches or stands on
-- something, is near the pointer, and a red answer has a reason; it turns a part by itself only where that lies clearly better; and
-- how long one look at the pointer takes in a whole castle.
local R = require("./rules")
local B, G, Graph, Join, C = R.Build, R.Grid, R.Graph, R.Join, R.Config
local Ways = R.Ways
local Build, random, seed = require("./random_castle")(R)
local check, done = R.Checker("join")
local STEP = B.Step

---------------------------------------------------------------- no gaps
do
	-- which cubes of a part's box are solid at the height of a doorway, without any ways cut out
	local solid = {}
	for _, id in ipairs(B.Order) do
		local S = B.Shapes[id]
		local boxes = G.Solids(id)
		solid[id] = {}
		for x = 0, S.Cells[1] - 1 do for z = 0, S.Cells[3] - 1 do
			local yes = false
			for _, y in ipairs({ 5.5, 15.5 }) do -- (a bridge and a gate are only there at the top)
				for _, b in ipairs(boxes) do yes = yes or R.InBox(b, x + 0.5, y, z + 0.5) end
			end
			solid[id][x * 64 + z] = yes
		end end
	end
	local pairsTried, touching = 0, 0
	for _, a in ipairs(B.Order) do
		for ta = 0, 3 do
			local pa = { Id = 1, Shape = a, X = 0, Z = 0, Level = 0, Turn = ta }
			local ix = Graph.Index({ pa })
			local aw, ad = G.Size(a, ta)
			for _, b in ipairs(B.Order) do
				for tb = 0, 3 do
					local bw, bd = G.Size(b, tb)
					for off = -bw + 1, aw - 1 do
						for _, zz in ipairs({ -bd, ad }) do
							local pb = { Id = 2, Shape = b, X = off, Z = zz, Level = 0, Turn = tb }
							pairsTried += 1
							for _, t in ipairs(Graph.Touching(ix, pb)) do
								touching += 1
								check(t.Side == (zz < 0 and 3 or 1) and t.Count >= 2, a .. "-" .. b .. ": side and length")
								local bad = 0
								for i = t.From * STEP, (t.From + t.Count) * STEP - 1 do
									-- the cube on each side of the seam
									local za, zb = zz < 0 and 0.5 or ad * STEP - 0.5, zz < 0 and -0.5 or ad * STEP + 0.5
									local lx, lz = G.ToLocal(pa, i + 0.5, za)
									local mx, mz = G.ToLocal(pb, i + 0.5, zb)
									if not solid[a][math.floor(lx) * 64 + math.floor(lz)] or not solid[b][math.floor(mx) * 64 + math.floor(mz)] then bad += 1 end
								end
								-- (a round tower is drawn rounder than its box; a gate's passage is open; stairs are low in front)
								check(bad == 0 or a == "Stairs" or b == "Stairs", ("%s turned %d beside %s turned %d: %d cubes of a gap"):format(a, ta, b, tb, bad))
							end
						end
					end
				end
			end
		end
	end
	check(touching > 4000, "enough of them touch: " .. touching .. " of " .. pairsTried)
end

---------------------------------------------------------------- turning by 45 degrees
do
	local shape, turn = "Wall", 0
	for i = 0, 7 do
		local want = i * math.pi / 4
		-- the direction the walk runs, turned like a CFrame: (1, 0) by the angle; a wall runs both ways
		local dx, dz = math.cos(want), -math.sin(want)
		local S = B.Shapes[shape]
		local lx, lz = S.Body == "Slant" and math.sqrt(0.5) or 1, S.Body == "Slant" and math.sqrt(0.5) or 0
		local a = turn * math.pi / 2
		local gx, gz = lx * math.cos(a) + lz * math.sin(a), -lx * math.sin(a) + lz * math.cos(a)
		check(math.abs(math.abs(gx * dx + gz * dz) - 1) < 1e-9, ("eighth %d is %s turned %d: points the wrong way"):format(i, shape, turn))
		local s2, t2 = Join.Turned(shape, turn, 1)
		local s3, t3 = Join.Turned(s2, t2, -1)
		check(s3 == shape and t3 == turn, "turned on and back")
		shape, turn = s2, t2
	end
	check(shape == "Wall" and turn == 0, "eight eighths give the wall back")
	local s, t = Join.Turned("Room", 3, 1)
	check(s == "Room" and t == 0, "a room turns by quarters")
end

---------------------------------------------------------------- the clear cases
local function one(shape, level) return { Id = 1, Shape = shape, X = -4, Z = -4, Level = level or 0, Turn = 0 } end
local S = G.StepStuds
do
	local ix = Graph.Index({ one("Room") }) -- its box is -9 .. 9 studs
	local a = Join.Spot(ix, "Wall", 18, 0, 0.6, 0, {})
	check(a.Ok and a.X == 4 and a.Z == -1 and a.Turn == 0, "a wall clicks onto the middle of a room's side")
	local b = Join.Spot(ix, "Wall", 18, 0, -7, 0, {})
	check(b.Ok and b.X == 4 and b.Z == -4, "or flush with its corner")
	local c = Join.Spot(ix, "Room", 17, 0, 1, 0, {})
	check(c.Ok and c.X == 4 and c.Z == -4 and c.Touches == 1, "a room beside a room")
	local d = Join.Spot(ix, "Room", 9, 12, 0, 0, {})
	check(d.Ok and d.Level == 1 and d.X == 0 and d.Z == -4, "a room on a room, half over the edge")
	local e = { Shape = "Room", X = 1, Z = -4, Level = 1, Turn = 0 }
	local ok, why = Join.Check(ix, e)
	check(not ok and why == Join.Why.Edge, "but not more than half")
	ok, why = Join.Check(ix, { Shape = "Room", X = 0, Z = 0, Level = 1, Turn = 0 })
	check(not ok and why == Join.Why.Edge, "half over two edges at once is only a quarter on it")
	ok, why = Join.Check(ix, { Shape = "Room", X = 30, Z = 0, Level = 1, Turn = 0 })
	check(not ok and why == Join.Why.Air, "nothing in the air")
	ok, why = Join.Check(ix, { Shape = "Gate", X = -4, Z = -4, Level = 1, Turn = 0 })
	check(not ok and why == Join.Why.Ground, "a gate stands on the ground")
	ok, why = Join.Check(ix, { Shape = "Wall", X = -4, Z = -4, Level = 0, Turn = 0 })
	check(not ok and why == Join.Why.Overlap, "nothing inside something else")
	ok, why = Join.Check(ix, { Shape = "Wall", X = 40, Z = 20, Level = 0, Turn = 0 })
	check(not ok and why == Join.Why.Radius, "not outside the flat ground")
	ok, why = Join.Check(ix, { Shape = "Wall", X = -4, Z = -4, Level = 8, Turn = 0 })
	check(not ok and why == Join.Why.Level, "eight storeys")
	ok, why = Join.Check(ix, { Shape = "Wall", X = -4, Z = 10, Level = 0, Turn = 0 }, { Blocked = function() return "Mine" end })
	check(not ok and why == "Mine", "what the map says goes")
	for _, bad in ipairs({ {}, { Shape = "Room" }, { Shape = "Wall", X = 0.5, Z = 0, Level = 0, Turn = 0 }, { Shape = "Wall", X = 0, Z = 0 / 0, Level = 0, Turn = 0 },
		{ Shape = "Wall", X = 0, Z = 0, Level = -1, Turn = 0 }, { Shape = "Wall", X = 0, Z = 0, Level = 0, Turn = 4 }, { Shape = "Wall", X = math.huge, Z = 0, Level = 0, Turn = 0 },
		{ Shape = 5, X = 0, Z = 0, Level = 0, Turn = 0 }, { Shape = "Wall", X = "0", Z = 0, Level = 0, Turn = 0 } }) do
		check(not Join.Valid(bad) and Join.Check(ix, bad) == false, "a broken request is no part")
	end
	-- a bridge out of a tower of two storeys, at the height of its first floor: it hangs on the ground floor's side
	Graph.Put(ix, { Id = 2, Shape = "Room", X = -4, Z = -4, Level = 1, Turn = 0 })
	local f = Join.Spot(ix, "Bridge", 18, 0, 0, 0, {})
	check(f.Ok and f.Level == 0 and f.X == 4 and f.Z == -1, "a bridge beside a tower")
	-- at the tower's corner no door fits: the bridge clicks on a step further in, by itself, on every side and from both corners
	local function door(p) -- is there a way from the upper room onto it?
		local with = Graph.Copy(ix)
		Graph.Put(with, { Id = 9, Shape = p.Shape, X = p.X, Z = p.Z, Level = p.Level, Turn = p.Turn })
		return Ways.Of(with).ByKey["2>9"] ~= nil
	end
	for _, c in ipairs({ { 18, -6.75, 0 }, { 18, 6.75, 0 }, { -18, -6.75, 0 }, { -18, 6.75, 0 }, { -6.75, 18, 1 }, { 6.75, 18, 1 }, { -6.75, -18, 1 }, { 6.75, -18, 1 },
		{ 18, -8, 2 }, { 20, 8.5, 0 }, { -8.8, 20, 3 } }) do
		local p = Join.Spot(ix, "Bridge", c[1], 0, c[2], c[3], {})
		check(p.Ok and p.Touches == 1 and door(p), ("a bridge at the tower's corner (%g, %g): has a door"):format(c[1], c[2]))
		local v = p.Turn % 2 == 0 and p.Z or p.X
		check(v == -3 or v == 1, "and lies just a step in")
	end
	local past = Join.Spot(ix, "Bridge", 18, 0, -9.5, 0, {})
	check(past.Ok and past.Z == -4 and not door(past), "who points past the corner gets it flush, without a door")
	-- the same before the upper room is there (people build upwards), at a square and at a round tower
	for _, shape in ipairs({ "Room", "TowerSquare", "TowerRound" }) do
		for _, c in ipairs({ -8, -6.75, -4, -2, 0, 2, 4, 6.75, 8 }) do
			local w = G.Size(shape, 0)
			if math.abs(c) <= w * S / 2 then
				local low = { Id = 1, Shape = shape, X = -4, Z = -w // 2, Level = 0, Turn = 0 }
				local p = Join.Spot(Graph.Index({ low }), "Bridge", (w - 4) * S + 9, 0, c, 0, {})
				local with = Graph.Index({ low, { Id = 2, Shape = shape, X = low.X, Z = low.Z, Level = 1, Turn = 0 }, { Id = 9, Shape = "Bridge", X = p.X, Z = p.Z, Level = p.Level, Turn = p.Turn } })
				check(p.Ok and p.Level == 0 and Ways.Of(with).ByKey["2>9"] ~= nil, ("%s, a bridge at %g, then a storey on it: a door"):format(shape, c))
			end
		end
	end
	local h = Join.Spot(ix, "Bridge", 18, 13, 0, 0, {})
	check(h.Ok and h.Level == 1 and h.Out == 1, "and one storey higher it hangs on it")
	Graph.Put(ix, { Id = 3, Shape = "Bridge", X = 4, Z = -1, Level = 1, Turn = 0 })
	Graph.Put(ix, { Id = 4, Shape = "Bridge", X = 12, Z = -1, Level = 1, Turn = 0 })
	ok, why = Join.Check(ix, { Shape = "Bridge", X = 20, Z = -1, Level = 1, Turn = 0 })
	check(not ok and why == Join.Why.Far, "a third bridge in a row is too far out")
	Graph.Put(ix, { Id = 5, Shape = "Room", X = 28, Z = -4, Level = 0, Turn = 0 })
	Graph.Put(ix, { Id = 6, Shape = "Room", X = 28, Z = -4, Level = 1, Turn = 0 })
	ok = Join.Check(ix, { Shape = "Bridge", X = 20, Z = -1, Level = 1, Turn = 0 })
	check(ok, "until there is a tower on the other side")
	-- a wall asked for the wrong way round turns to fit into a gap one unit wide
	local gap = Graph.Index({ one("Room"), { Id = 2, Shape = "Room", X = 6, Z = -4, Level = 0, Turn = 0 } })
	local g = Join.Spot(gap, "Wall", 11.2, 0, 0, 0, {})
	check(g.Ok and g.X == 4 and g.Turn % 2 == 1 and g.Touches == 2, "a wall turns by itself to fit a gap")
	local keep = Join.Spot(gap, "Wall", 11.2, 0, 0, 0, { KeepTurn = true })
	check(keep.Turn == 0, "or stays as it was turned")
	-- alone on the grass
	local free = Join.Spot(Graph.Index({}), "Room", 40.3, 0, -20.1, 2, {})
	check(free.Ok and free.Level == 0 and math.abs((free.X + 4) * S - 40.3) <= S / 2 + 1e-9 and free.Turn == 2, "alone it stands where you point")
	local red = Join.Spot(Graph.Index({}), "Room", 98, 0, 0, 0, {})
	check(not red.Ok and red.Why == Join.Why.Radius, "red says why")
end

---------------------------------------------------------------- castles built by pointing
local total, storeys = 0, 0
for s = 1, 60 do
	local ix, list = Build(s, 60, { High = 0.2 + (s % 5) * 0.12 })
	total += #list
	-- nothing overlaps, everything stands, everything is inside the radius
	local seen = {}
	for _, p in ipairs(list) do
		storeys = math.max(storeys, p.Level + 1)
		for _, c in ipairs((G.Mask(p.Shape, p.Turn))) do
			local x, z = p.X + c[1], p.Z + c[2]
			local k = p.Level * 2 ^ 21 + G.Key(x, z)
			check(not seen[k], "two parts in one place")
			seen[k] = true
			check(math.sqrt(math.max(x ^ 2, (x + 1) ^ 2) + math.max(z ^ 2, (z + 1) ^ 2)) * S <= C.BuildRadius + 1e-6, "outside the radius")
		end
	end
	local out = Graph.Stand(ix)
	for _, p in ipairs(list) do check(out[p.Id] ~= nil and out[p.Id] <= C.Stand.Reach, "everything stands") end
	-- pointing about in it
	seed(s)
	for _ = 1, 60 do
		local shape, turn = B.Order[random(1, #B.Order)], random(0, 3)
		local q = list[random(1, #list)]
		local x0, y0, z0, x1, y1, z1 = G.Box(q)
		local x, z, y = x0 - 20 + random() * (x1 - x0 + 40), z0 - 20 + random() * (z1 - z0 + 40), random() < 0.5 and y0 or y1
		local spot = Join.Spot(ix, shape, x, y, z, turn, { Out = out })
		local ok, why = Join.Check(ix, spot)
		check(ok == spot.Ok and (ok or (why == spot.Why and type(why) == "string")), "Spot and Check agree")
		if spot.Ok then
			local w, d = G.Size(shape, spot.Turn)
			local far = math.sqrt(((spot.X + w / 2) * S - x) ^ 2 + ((spot.Z + d / 2) * S - z) ^ 2)
			check(far <= C.Snap.Range + math.max(w, d) / 2 * S + 1e-6, ("it stays near the pointer (%.1f studs)"):format(far))
			local _, under = Graph.Below(ix, spot)
			if spot.Turn ~= turn then
				check(#Graph.Touching(ix, spot) > 0 or under > 0, "it only turns to fit something")
				local as = Join.Spot(ix, shape, x, y, z, turn, { Out = out, KeepTurn = true })
				local aw, ad = G.Size(shape, turn)
				local asked = math.sqrt(((as.X + aw / 2) * S - x) ^ 2 + ((as.Z + ad / 2) * S - z) ^ 2)
				local best = 3 * C.Snap.Touch + C.Snap.Line
				check(not as.Ok or as.Touches == 0 or far + C.Snap.Turned <= asked + best + 1e-6, "and only where that lies clearly better")
			end
		end
	end
end
check(total >= 60 * 45, "castles of a good size: " .. total)
check(storeys >= 5, "and tall ones: " .. storeys)

do
	local ix, list = Build(4, 60, { High = 0.3 })
	local out = Graph.Stand(ix)
	local t0, n = os.clock(), 400
	seed(9)
	for i = 1, n do
		local q = list[random(1, #list)]
		local x0, y0, z0, x1, _, z1 = G.Box(q)
		Join.Spot(ix, B.Order[i % #B.Order + 1], x0 + random() * (x1 - x0), y0, z0 + random() * (z1 - z0), i % 4, { Out = out })
	end
	print(("one look at the pointer in a castle of %d parts: %.2f ms (Lune, no native code)"):format(#list, (os.clock() - t0) / n * 1000))
	t0 = os.clock()
	for _ = 1, 50 do Graph.Stand(ix) end
	print(("what stands, all of it: %.2f ms"):format((os.clock() - t0) / 50 * 1000))
end
done()
