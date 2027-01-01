--!nocheck
-- inside_tests.luau: what stands in rooms, towers and gates, against the stones that are really there (Util.CastleFurniture with
-- Util.CastleParts.Inside; the pieces themselves and plain rooms: furniture_tests.luau). From the repo root:
--   lune run tools/castle/inside_tests.luau [k/n] [castles] [lines]      only the k-th of n shares; how many random castles (12); faults shown of a kind (4)
-- The parts: every different inside of the sample castles and of random ones, and every theme a shape can have, in all styles. For each:
--   no box of a piece in a stone, a beam, a ladder or the grate, none in another piece, all of it inside
--   what hangs has a wall right behind it, what is under the ceiling hangs from something, what stands stands on the floor
--   nothing hangs before a window; doorways, hatches and what is under the grate are free
--   a block of 4 x 4 x 7.5 studs can be pushed from every doorway and ladder to every other
--   every piece knows some cubes that hold it (when those are gone it falls)
-- The checks are written apart from the module: they look at the boxes that will be drawn and at the stones.
local process = require("@lune/process")
local V3 = require("@lune/roblox").Vector3.new
local R = require("./rules")
local CF, FData, Data, _, CP = require("./load_furniture").load()
local Planned, Random = require("./planned")(R), require("./random_castle")(R)
local PART, PARTS = (process.args[1] or "1/1"):match("^(%d+)/(%d+)$")
PART, PARTS = tonumber(PART), tonumber(PARTS)
local CASTLES = tonumber(process.args[2]) or 12
local STYLES = { "Timber", "Stone", "Sandstone", "Marble" }
local CUBE, WAY, HIGH = Data.Cube, 4, 7.5
local abs, min, max, floor = math.abs, math.min, math.max, math.floor
local began = os.clock()
local checks, bad, shown = 0, 0, {}
local function check(ok, kind, text)
	checks += 1
	if ok then return end
	bad += 1
	shown[kind] = (shown[kind] or 0) + 1
	if shown[kind] <= (tonumber(process.args[3]) or 4) then print("  FAIL " .. kind .. ": " .. text) end
end

-- a box = { x, y, z, half w, half h, half d, cos, sin } (turned about its upright axis); y0, y1 in between
local function boxOf(x, y, z, w, h, d, c, s) return { x, y, z, w / 2, h / 2, d / 2, c or 1, s or 0 } end
local function meets(a, b, eps)
	if abs(a[2] - b[2]) >= a[5] + b[5] - eps then return false end
	local dx, dz = b[1] - a[1], b[3] - a[3]
	local ra, rb = a[4] + a[6], b[4] + b[6]
	if abs(dx) >= ra + rb or abs(dz) >= ra + rb then return false end
	for k = 1, 4 do
		local r = k <= 2 and a or b
		local x, z = r[7], r[8]
		if k % 2 == 0 then x, z = -z, x end
		local pa = a[4] * abs(a[7] * x + a[8] * z) + a[6] * abs(a[7] * z - a[8] * x)
		local pb = b[4] * abs(b[7] * x + b[8] * z) + b[6] * abs(b[7] * z - b[8] * x)
		if abs(dx * x + dz * z) >= pa + pb - eps then return false end
	end
	return true
end
local function has(b, x, y, z)
	local dx, dz = x - b[1], z - b[3]
	return abs(y - b[2]) <= b[5] + 0.06 and abs(dx * b[7] + dz * b[8]) <= b[4] + 0.06 and abs(dz * b[7] - dx * b[8]) <= b[6] + 0.06 -- (over the joints)
end

local stones, order = {}, {} -- [plan key] = the stones of a part, the latest ones
local function stonesOf(shape, style, seed, ways)
	local cubes = CP.Cubes(shape, style, seed, "Flat", nil, ways)
	local key = cubes.Plan.Key
	if not stones[key] then
		local list = {}
		for s, st in ipairs(cubes.Stones) do
			if not st.Top then
				local x, y, z, w, h, d, yaw = CP.StoneFrame(cubes, s)
				local b = boxOf(x, y, z, w, h, d, math.cos(yaw or 0), -math.sin(yaw or 0))
				b.Role = st.Role
				table.insert(list, b)
			end
		end
		stones[key] = { list, cubes }
		table.insert(order, key)
		if #order > 40 then stones[table.remove(order, 1)] = nil end
	end
	return stones[key][1], stones[key][2]
end

local stats = { Rooms = 0, Pieces = 0, Most = 0, Boxes = 0, Least = {}, Ways = 0, By = {} }
local function look(shape, style, tier, seed, theme, ways, name)
	local room = CP.Inside(shape, style, seed, ways)
	room.Style, room.Tier = style, tier
	local long, since = 0, 0 -- the longest it works without a place to wait (Pause)
	room.Pause = function()
		local now = os.clock()
		long, since = max(long, now - since), now
	end
	local t0 = os.clock()
	since = t0
	local ok, items = pcall(CF.Room, room, theme, seed)
	room.Pause()
	local took = since - t0
	checks += 1
	if not ok then check(false, "error", name .. ": " .. tostring(items)) return end
	local walls, cubes = stonesOf(shape, style, seed, ways)
	local hx, hz = room.Size.X / 2 - room.Wall, room.Size.Z / 2 - room.WallZ
	local bottom, top = -room.Size.Y / 2 + room.Ground, room.Size.Y / 2 - room.Floor
	stats.Rooms += 1
	stats.Pieces += #items
	local by = stats.By[shape] or { Rooms = 0, Pieces = 0, Least = 99, Hero = 0, Themes = {}, Boxes = 0, Took = 0, Long = 0 }
	stats.By[shape] = by
	by.Rooms, by.Pieces, by.Least = by.Rooms + 1, by.Pieces + #items, min(by.Least, #items)
	by.Took, by.Long = by.Took + took, max(by.Long, long)
	local kind = CF.ThemeFor(shape, theme, seed)
	by.Themes[kind] = (by.Themes[kind] or 0) + 1
	local T = FData.Themes[kind]
	local things, boxes = {}, 0
	for _, it in ipairs(items) do
		local p, def = CF.Piece(it.Id, it.Style, it.Tier), CF.Def(it.Id)
		local r = it.CF.RightVector
		local t = { Id = it.Id, Item = it, Piece = p, Def = def, Boxes = {} }
		for _, b in ipairs(p.Boxes) do
			local at = it.CF * V3(b[1], b[2], b[3])
			table.insert(t.Boxes, boxOf(at.X, at.Y, at.Z, b[4], b[5], b[6], r.X, r.Z))
		end
		local mid = it.CF * (p.Mount == "Floor" and V3(0, p.Size.Y / 2, 0) or p.Mount == "Wall" and V3(0, 0, -p.Size.Z / 2) or V3(0, -p.Size.Y / 2, 0))
		t.All = boxOf(mid.X, mid.Y, mid.Z, p.Size.X, p.Size.Y, p.Size.Z, r.X, r.Z)
		boxes += #p.Boxes
		table.insert(things, t)
		for _, e in ipairs(T.Hero) do if (type(e) == "table" and e[1] or e) == it.Id then by.Hero += 1 end end
		if T.Spiral and table.find(T.Spiral.Pieces, it.Id) then t.Spiral = true end
	end
	for _, t in ipairs(things) do if t.Spiral then by.Spiral = (by.Spiral or 0) + 1 break end end
	stats.Boxes, by.Boxes = max(stats.Boxes, boxes), max(by.Boxes, boxes)
	local E = 0.03
	for n, t in ipairs(things) do
		local a = t.All
		-- in the stones
		local near = {}
		for _, w in ipairs(walls) do if meets(a, w, E) then table.insert(near, w) end end
		local hit
		for _, w in ipairs(near) do
			for _, b in ipairs(t.Boxes) do
				if meets(b, w, E) then
					hit = w.Role
					local deep = E
					while deep < 1 and meets(b, w, deep) do deep += 0.02 end
					hit = ("%s %.2f deep, at u %.2f of side %s (%s), %.2f wide, %.2f deep, turned %.0f, the stone %.0f"):format(w.Role, deep, t.Item.U or 0, tostring(t.Item.Side), style, t.Piece.Size.X,
						t.Piece.Size.Z, math.deg(math.atan2(a[8], a[7])), math.deg(math.atan2(w[8], w[7])))
					break
				end
			end
			if hit then break end
		end
		check(not hit, "in a stone", name .. ": " .. t.Id .. " in " .. tostring(hit))
		check(a[2] - a[5] > bottom - E and a[2] + a[5] < top + E, "above or below", name .. ": " .. t.Id)
		-- in another piece
		for m = n + 1, #things do
			local o = things[m]
			if not t.Piece.Flat and not o.Piece.Flat and meets(a, o.All, E) then
				local both, e = false, t.Spiral and o.Spiral and 0.16 or E -- (the shelves of a spiral meet in their front corners)
				for _, b in ipairs(t.Boxes) do
					if meets(b, o.All, e) then for _, c in ipairs(o.Boxes) do if meets(b, c, e) then both = true break end end end
					if both then break end
				end
				check(not both, "in each other", name .. ": " .. t.Id .. " and " .. o.Id)
			end
		end
		-- what holds it
		local s = t.Item.CF
		if t.Piece.Mount == "Wall" then
			local n2, all = 0, 0
			for i = -1, 1 do
				for k = -1, 1 do
					local at = s * V3(i * t.Piece.Size.X * 0.4, k * t.Piece.Size.Y * 0.4, shape == "Gate" and 0.45 or 0.3) -- (a gate's stones lie further back)
					all += 1
					for _, w in ipairs(walls) do if has(w, at.X, at.Y, at.Z) then n2 += 1 break end end
				end
			end
			check(n2 >= all - 1 or t.Def.Window or t.Def.Over and n2 >= 4, "hangs in the air", name .. ": " .. t.Id .. " " .. n2 .. " of " .. all)
			if not t.Def.Window then
				for _, w in ipairs(walls) do
					local r, thin = s.RightVector, w[4] < w[6] and { -w[8], w[7] } or { w[7], w[8] } -- (in the same wall)
					if w.Role == "Window" and abs(r.X * thin[1] + r.Z * thin[2]) > 0.95 then
						local before = { w[1], w[2], w[3], w[4], w[5], w[6], w[7], w[8] }
						before[6] += 3
						check(not meets(a, before, E), "before a window", name .. ": " .. t.Id)
					end
				end
			end
		elseif t.Piece.Mount == "Ceiling" then
			local held = false
			for i = -1, 1 do -- (the middle can be where two stones meet)
				local at = s * V3(i * 0.2, 0.4, 0)
				for _, w in ipairs(walls) do held = held or has(w, at.X, at.Y, at.Z) end
			end
			check(held, "not on the ceiling", name .. ": " .. t.Id)
		elseif not t.Item.On then
			check(abs(a[2] - a[5] - bottom) < 1e-3, "not on the floor", name .. ": " .. t.Id)
		end
		-- the cubes it falls with
		local found = {}
		for _, c in ipairs(t.Item.Cells) do local i = cubes.At(c[1], c[2], c[3]) if i then table.insert(found, i) end end
		if t.Item.Back then CP.Within(cubes, t.Item.Back[1], t.Item.Back[2], found) end
		check(#found > 0 or shape == "Gate" and t.Piece.Mount == "Floor", "nothing holds it", name .. ": " .. t.Id)
		check((t.Item.Soft == true) == (shape == "Gate"), "soft", name .. ": " .. t.Id)
	end
	-- free: doorways, hatches, under the grate
	local solid = {}
	for _, t in ipairs(things) do if not t.Piece.Flat then table.insert(solid, t) end end
	local function free(zone, what, flat)
		for _, t in ipairs(flat and things or solid) do
			if meets(t.All, zone, E) then
				local hit = false
				for _, b in ipairs(t.Boxes) do hit = hit or meets(b, zone, E) end
				check(not hit, what .. " blocked", name .. ": " .. t.Id)
			end
		end
	end
	local n = { room.Size.X / CUBE, 0, room.Size.Z / CUBE }
	local starts = {}
	local doors = {} -- { side, its middle in cells }: two that overlap are one wide opening
	for s = 1, 4 do
		local at = {}
		for _, d in ipairs(ways.Doors) do if d[1] == s then table.insert(at, d[2]) end end
		table.sort(at)
		local from, to
		for _, u in ipairs(at) do
			if to and u <= to then doors[#doors] = { s, (from + u + 6) / 2 } else from = u table.insert(doors, { s, u + 3 }) end
			to = u + 6
		end
	end
	for _, d in ipairs(doors) do
		local s, m = d[1], d[2] * CUBE - ((d[1] == 1 or d[1] == 3) and room.Size.X or room.Size.Z) / 2 -- its middle, along x or z
		local wall = (s == 1 or s == 3) and hz or hx
		local sign = (s == 2 or s == 3) and 1 or -1
		local x, z = (s == 1 or s == 3) and m or sign * (wall - 1.25), (s == 1 or s == 3) and sign * (wall - 1.25) or m
		free((s == 1 or s == 3) and boxOf(x, bottom + HIGH / 2, z, 4.5, HIGH, 2.5) or boxOf(x, bottom + HIGH / 2, z, 2.5, HIGH, 4.5), "doorway")
		table.insert(starts, { (s == 1 or s == 3) and m or sign * (wall - WAY / 2), (s == 1 or s == 3) and sign * (wall - WAY / 2) or m })
	end
	for _, list in ipairs({ ways.Up or {}, ways.Down or {} }) do
		for _, h in ipairs(list) do
			local x, z = (h[1] + 3) * CUBE - room.Size.X / 2, (h[2] + 3) * CUBE - room.Size.Z / 2
			free(boxOf(x, (bottom + top) / 2, z, 4.5, top - bottom, 4.5), "hatch", true)
			table.insert(starts, { x, z })
		end
	end
	if shape == "Gate" then
		free(boxOf(0, 0, -hz + 1.2, 9, 99, 2.4), "grate", true)
		table.insert(starts, { 0, -hz })
		table.insert(starts, { 0, hz })
	else
		table.insert(starts, { starts[1] and starts[1][1] or 0, starts[1] and starts[1][2] or 0 })
	end
	-- pushing a block about
	local G = 0.25
	local radius, tan = hx, math.tan(math.pi / 16)
	local function inside(x, z) -- a corner of it
		if shape ~= "TowerRound" then return abs(x) <= hx + 0.01 and (abs(z) <= hz + 0.01 or shape == "Gate") end
		for s = 1, 4 do
			if room.Flat[s] then
				local u, deep = (s == 1 or s == 3) and x or z, s == 1 and -z or s == 2 and x or s == 3 and z or -x
				if abs(u) <= 4.5 and deep <= radius + 0.01 and deep > radius - 2.6 then return true end
			end
		end
		for j = 0, 15 do
			if math.sin(j * math.pi / 8) * x - math.cos(j * math.pi / 8) * z > radius + 0.12 then return false end
		end
		return true
	end
	local low = {}
	for _, t in ipairs(solid) do if t.All[2] - t.All[5] < bottom + HIGH - E then table.insert(low, t) end end
	local seen = {}
	local function open(i, k)
		local key = i * 1000 + k
		if seen[key] == nil then
			local x, z = i * G, k * G
			local r = WAY / 2
			local yes = inside(x - r, z - r) and inside(x + r, z - r) and inside(x - r, z + r) and inside(x + r, z + r)
			if yes then
				local block = boxOf(x, bottom + HIGH / 2, z, WAY, HIGH - 0.02, WAY)
				for _, t in ipairs(low) do if meets(block, t.All, E) then yes = false break end end
			end
			seen[key] = yes
		end
		return seen[key]
	end
	if #starts > 1 then
		local function cell(p) -- the place on the grid next to it that is free
			local bi, bk = floor(p[1] / G + 0.5), floor(p[2] / G + 0.5)
			for ring = 0, 1 do for i = -ring, ring do for k = -ring, ring do if open(bi + i, bk + k) then return bi + i, bk + k end end end end
			return nil
		end
		local i0, k0 = cell(starts[1])
		check(i0 ~= nil, "way blocked", name .. ": at the first doorway")
		if i0 then
			local reached, queue = { [i0 * 1000 + k0] = true }, { { i0, k0 } }
			local at = 1
			while at <= #queue do
				local q = queue[at]
				at += 1
				for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
					local i, k = q[1] + d[1], q[2] + d[2]
					if not reached[i * 1000 + k] and abs(i * G) < 12 and abs(k * G) < (shape == "Gate" and hz + 0.1 or 12) and open(i, k) then
						reached[i * 1000 + k] = true
						queue[#queue + 1] = { i, k }
					end
				end
			end
			for n2 = 2, #starts do
				local i, k = cell(starts[n2])
				stats.Ways += 1
				check(i and reached[i * 1000 + k], "way blocked", ("%s: from %.1f, %.1f to %.1f, %.1f (%s, %s, seed %d)"):format(name, starts[1][1], starts[1][2], starts[n2][1], starts[n2][2],
					R.Seams.Text({ Doors = ways.Doors, Walled = ways.Walled, Up = ways.Up, Down = ways.Down }), kind, seed))
			end
		end
	end
	return items
end

local turn = 0
local function mine() turn += 1 return turn % PARTS == PART - 1 end

---------------------------------------------------------------- the insides of castles
local done = {}
local function castle(name, ix, parts, opts)
	local ways = R.Ways.Of(ix, opts or {})
	for i, p in ipairs(parts) do
		if p.Shape == "Room" or p.Shape:match("^Tower") or p.Shape == "Gate" then
			local looks = R.Seams.Read(R.Seams.Text(R.Seams.Of(ix, ways, p.Id)))
			local key = p.Shape .. R.Seams.Text({ Doors = looks.Doors, Walled = looks.Walled, Up = looks.Up, Down = looks.Down, Joins = looks.Joins })
			if not done[key] then
				done[key] = true
				if mine() then look(p.Shape, STYLES[#key * 7 % 4 + 1], (i * 3) % 10 + 1, i * 13 + #key, nil, looks, ("%s part %d (%s)"):format(name, i, p.Shape)) end
			end
		end
	end
end
for _, name in ipairs({ "Ring", "Star", "Summit" }) do castle(name, Planned[name]()) end
for seed = 1, CASTLES do castle("castle " .. seed, Random(seed * 3 + 1, 30, { High = 0.35, Shapes = { "Wall", "Gate", "Gate", "Room", "Room", "TowerRound", "TowerRound", "TowerRound", "TowerSquare", "TowerSquare", "TowerSquare", "Bridge" } })) end

---------------------------------------------------------------- every theme
local W = { -- some ways of each shape: doors, up, down
	TowerRound = { { { { 1, 9 } } }, { { { 1, 9 }, { 3, 9 } }, { { 13, 13 } } }, { { { 1, 7 }, { 2, 11 } }, { { 5, 5 } }, { { 5, 5 } } }, { { { 1, 9 }, { 2, 9 }, { 3, 9 }, { 4, 9 } } }, { { { 4, 10 } }, {}, { { 13, 6 } } } },
	TowerSquare = { { { { 1, 6 } } }, { { { 1, 6 }, { 3, 6 } }, { { 10, 10 } } }, { { { 1, 2 }, { 2, 10 } }, { { 2, 10 } } }, { { { 2, 3 }, { 4, 9 } } }, { { { 1, 6 }, { 2, 6 }, { 3, 6 }, { 4, 6 } } } },
	Gate = { { {} }, { { { 2, 3 } } }, { { { 2, 1 }, { 4, 5 } } }, { {}, { { 12, 4 } } }, { { { 4, 3 } }, { { 12, 2 } } } },
	Room = { { { { 1, 9 }, { 2, 3 } } }, { { { 1, 4 }, { 3, 15 } }, { { 2, 16 } } }, { { { 2, 9 } }, { { 9, 9 } } } },
}
for _, shape in ipairs({ "TowerRound", "TowerSquare", "Gate", "Room" }) do
	local themes = table.clone(FData.ThemesOf[shape] or CF.Themes())
	for _, theme in ipairs(FData.AlsoOf[shape] or {}) do table.insert(themes, theme) end
	for _, room in pairs(R.RoomData.Rooms) do if room.Shape == shape and not table.find(themes, room.Theme) then table.insert(themes, room.Theme) end end
	for t, theme in ipairs(themes) do
		for k, w in ipairs(W[shape]) do
			for seed = 1, 4 do
				if mine() then
					local ways = { Doors = w[1], Up = w[2] or {}, Down = w[3] or {}, Walled = k == 1 and shape ~= "TowerRound" and shape ~= "Gate" and { { 3, 6 } } or {}, Joins = {} }
					look(shape, STYLES[(seed + k) % 4 + 1], (seed * 3 + k) % 10 + 1, seed * 17 + t, theme, ways, ("%s %s, ways %d, seed %d"):format(theme, shape, k, seed))
				end
			end
		end
	end
end

for shape, b in pairs(stats.By) do
	local names = {}
	for id, n in pairs(b.Themes) do table.insert(names, id .. " " .. n) end
	table.sort(names)
	print(("  %-11s %3d insides, %.1f pieces on average, at least %d, at most %d boxes, the big piece in %d, a spiral in %d; %.1f ms on average, %.1f ms without a pause: %s"):format(shape, b.Rooms, b.Pieces / b.Rooms, b.Least, b.Boxes,
		b.Hero, b.Spiral or 0, b.Took / b.Rooms * 1000, b.Long * 1000, table.concat(names, ", ")))
end
print(("part %d of %d: %d insides, %d pieces, %d ways, %d checks, %.0f s"):format(PART, PARTS, stats.Rooms, stats.Pieces, stats.Ways, checks, os.clock() - began))
print(bad == 0 and "ALL PASSED" or bad .. " FAILED")
if bad > 0 then process.exit(1) end
