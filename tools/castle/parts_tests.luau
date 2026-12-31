--!nocheck
-- parts_tests.luau: tests of the shapes of a castle (Data.CastleParts.Build, Util.CastleGrid). From the repo root:
--   lune run tools/castle/parts_tests.luau
-- Every shape: its sizes lie on the lattice, what is solid lies inside its box (and its battlements just above it), is not
-- doubled, leaves the room free and shuts it in; a doorway anywhere it may be is open at its whole width and height and nowhere
-- else; a hatch is open; turning a part four times gives it back and turns masks, sides and points alike; two parts side by side
-- share a face without a gap; the walk on top is wide enough for a player; the numbers (cost, health) are there. With the
-- switch off nothing else reads any of it.
local fs = require("@lune/fs")
local R = require("./rules")
local Data, B, G = R.Data, R.Build, R.Grid
local check, done = R.Checker("parts")
local STEP, ROWS, U = B.Step, B.Rows, B.Unit

check(R.Config.On == false, "the switch is off in the repo")
check(U * Data.Cube == 4.5 and U % STEP == 0 and B.Door.Width == U, "a unit is a doorway is a wall's thickness")
check(R.Config.BuildRadius < 110, "castles stay on the flat ground")
for id in pairs(B.Shapes) do check(table.find(B.Order, id), id .. " is in the build bar") end
check(#B.Order == 8, "eight shapes")
-- the drawn ones are as big as the built ones
for _, id in ipairs({ "Wall", "Room" }) do
	for i = 1, 3 do check(Data.Shapes[id].Cells[i] == B.Shapes[id].Cells[i], id .. ": drawn and built sizes agree") end
end
check(Data.Shapes.Room.Door.Width == B.Door.Width and Data.Shapes.Room.Door.To + 1 == B.Door.Top, "drawn and built doorways agree")
check(Data.Shapes.Room.Hatch.X[2] - Data.Shapes.Room.Hatch.X[1] + 1 == B.Hatch, "drawn and built hatches agree")

-- the solid cubes of a shape as a grid: solid[y][z][x]
local function raster(id, cuts, y0, y1)
	local S = B.Shapes[id]
	local boxes = G.Solids(id, cuts)
	local grid = {}
	for y = y0 or 0, y1 or (ROWS + B.Rail.High - 1) do
		grid[y] = {}
		for z = 0, S.Cells[3] - 1 do
			local row = {}
			for x = 0, S.Cells[1] - 1 do
				local n = 0
				for _, b in ipairs(boxes) do if R.InBox(b, x + 0.5, y + 0.5, z + 0.5) then n += 1 end end
				row[x] = n
			end
			grid[y][z] = row
		end
	end
	return grid, boxes
end

for _, id in ipairs(B.Order) do
	local S = B.Shapes[id]
	local w, h, d = S.Cells[1], S.Cells[2], S.Cells[3]
	check(w % STEP == 0 and d % STEP == 0 and h == ROWS, id .. ": on the lattice")
	check(type(S.Name) == "string" and S.Cost >= 1 and S.Health > 0 and S.Health <= 2, id .. ": name, cost and health")
	-- solids
	local grid, boxes = raster(id)
	check(#boxes <= 50, ("%s: %d boxes are too many"):format(id, #boxes))
	local over = 0
	for _, b in ipairs(boxes) do
		local slack = b.Yaw and 3 or 0
		check(b[1] < b[4] and b[2] < b[5] and b[3] < b[6], id .. ": no empty box")
		if not b.Yaw then check(b[1] >= -slack and b[3] >= -slack and b[4] <= w + slack and b[6] <= d + slack, id .. ": inside its box") end
		check(b[2] >= 0 and b[5] <= (b.Rail and ROWS + B.Rail.High or ROWS) and (not b.Rail or b[2] == ROWS), id .. ": inside its storey")
	end
	local hollow = S.Body == "Hollow" or S.Body == "Round"
	for y = 0, ROWS + B.Rail.High - 1 do
		for z = 0, d - 1 do
			for x = 0, w - 1 do
				local n = grid[y][z][x]
				if n > 1 and S.Body ~= "Slant" then over += 1 end
				if y < ROWS and hollow then
					local inside, body = G.Inner(id, x, z), G.Outer(id, x, z)
					local want = body and (not inside or y < S.Floor or y >= S.Ceiling)
					if (n > 0) ~= want then check(false, ("%s: cube %d %d %d solid %s, wanted %s"):format(id, x, y, z, tostring(n > 0), tostring(want))) end
				end
			end
		end
	end
	check(over == 0, id .. ": no two boxes in one place")
	-- the walk on top: from the battlements in, what is free is at least 3 studs wide (4 cubes) everywhere it leads
	if S.Top or S.Body == "Stairs" then
		local free = 0
		for z = 0, d - 1 do for x = 0, w - 1 do
			if grid[ROWS][z][x] == 0 and grid[ROWS - 1][z][x] > 0 then free += 1 end
		end end
		check(free * Data.Cube ^ 2 >= (S.Body == "Stairs" and 9 or 40), ("%s: %.0f square studs to walk on"):format(id, free * Data.Cube ^ 2))
	end
	-- doorways: everywhere they may be
	for side, range in ipairs(S.Doors or {}) do
		check(range[2] - range[1] >= B.Door.Width, id .. ": room for a doorway in side " .. side)
		local ends = S.Ends and table.find(S.Ends, side)
		for from = range[1], range[2] - B.Door.Width do
			local g = raster(id, { Doors = { { side, from } } }, 0, ROWS - 1)
			local bad = 0
			for y = 0, ROWS - 1 do
				for z = 0, d - 1 do
					for x = 0, w - 1 do
						local along, deep = (side == 1 or side == 3) and x or z, side == 1 and z or side == 3 and d - 1 - z or side == 4 and x or w - 1 - x
						local now, was = g[y][z][x] > 0, grid[y][z][x] > 0
						local inWay = along >= from and along < from + B.Door.Width and y >= S.Floor and y < math.min(B.Door.Top, S.Ceiling)
							and deep < (side % 2 == 1 and d or w) / 2
						if inWay and now then bad += 1 end
						if not inWay and now ~= was then bad += 1 end
					end
				end
			end
			check(bad == 0, ("%s: doorway at %d in side %d: %d cubes wrong"):format(id, from, side, bad))
		end
		-- (a gate's passage is open at its ends: the bars there are the server's, and only for monsters)
		check(not ends or S.Gate, id .. ": only a gate has open ends")
	end
	-- a hatch, in the middle of the room
	if hollow then
		local mx, mz = w / 2 - 3, d / 2 - 3
		local g = raster(id, { Up = { { mx, mz } }, Down = S.Floor > 0 and { { mx, mz } } or nil })
		local bad = 0
		for y = 0, ROWS - 1 do for z = mz, mz + 5 do for x = mx, mx + 5 do
			if g[y][z][x] > 0 then bad += 1 end
		end end end
		check(bad == 0 and g[ROWS - 1][mz - 1][mx] > 0 and g[ROWS - 1][mz][mx + 6] > 0, id .. ": a hatch is open, and only it")
	end
	-- battlements: open where a way goes on, gone under a part
	if S.Top then
		for side = 1, 4 do
			local face = G.Face(id, 0, side)
			local open = {}
			for i in pairs(face) do table.insert(open, { i * STEP, i * STEP + STEP }) end
			if #open > 0 then
				local g = raster(id, { Rails = { [side] = open } }, ROWS, ROWS)
				local bad = 0
				for i in pairs(face) do
					for c = i * STEP, i * STEP + STEP - 1 do
						local x = side == 2 and w - 1 or side == 4 and 0 or c
						local z = side == 1 and 0 or side == 3 and d - 1 or c
						if g[ROWS][z][x] > 0 and S.Body ~= "Slant" then bad += 1 end
					end
				end
				check(bad == 0, ("%s: battlements stay in an open side %d (%d)"):format(id, side, bad))
			end
		end
		local covered = {}
		for _, p in ipairs((G.Mask(id, 0))) do covered[G.Key(p[1], p[2])] = true end
		local n = 0
		for _, b in ipairs(G.Solids(id, { Covered = covered })) do if b.Rail then n += 1 end end
		check(n == 0, id .. ": no battlements under a part that covers all of it")
	end
	-- turning
	for turn = 0, 3 do
		local W, D = G.Size(id, turn)
		local list, set = G.Mask(id, turn)
		check(#list == #(G.Mask(id, 0)), id .. ": turning keeps its size")
		for _, p in ipairs(list) do check(p[1] >= 0 and p[2] >= 0 and p[1] < W and p[2] < D, id .. ": the mask lies in the turned box") end
		local part = { Shape = id, X = 5, Z = -7, Level = 2, Turn = turn }
		local cx, cy, cz, yaw = G.Centre(part)
		local x0, y0, z0, x1, y1, z1 = G.Box(part)
		check(math.abs(cx - (x0 + x1) / 2) < 1e-9 and math.abs(cz - (z0 + z1) / 2) < 1e-9 and cy == (y0 + y1) / 2, id .. ": centre and box agree")
		for x = 0, w, STEP do for z = 0, d, STEP do
			local X, Z = G.ToWorld(part, x, z)
			local bx, bz = G.ToLocal(part, X, Z)
			check(bx == x and bz == z, id .. ": there and back")
			-- the same as Roblox's CFrame.Angles(0, yaw, 0) about the centre
			local lx, lz = (x - w / 2) * Data.Cube, (z - d / 2) * Data.Cube
			local rx, rz = cx + lx * math.cos(yaw) + lz * math.sin(yaw), cz - lx * math.sin(yaw) + lz * math.cos(yaw)
			check(math.abs(rx - X * Data.Cube) < 1e-6 and math.abs(rz - Z * Data.Cube) < 1e-6, id .. ": turned like a CFrame")
		end end
		-- a step of the mask is a step of the shape
		for _, p in ipairs(list) do
			local lx, lz = G.ToLocal(part, (part.X + p[1] + 0.5) * STEP, (part.Z + p[2] + 0.5) * STEP)
			check(S.Body == "Round" or G.Outer(id, math.floor(lx), math.floor(lz)), id .. ": the mask turns with the shape")
		end
		for side = 1, 4 do
			check(G.LocalSide(G.WorldSide(side, turn), turn) == side, id .. ": sides there and back")
			local n = 0
			for i in pairs(G.Face(id, turn, G.WorldSide(side, turn))) do n += 1 end
			local m = 0
			for i in pairs(G.Face(id, 0, side)) do m += 1 end
			check(n == m, id .. ": a side keeps its flush steps when it turns")
			for i in pairs(G.Face(id, turn, side)) do
				local px, pz = side == 2 and W - 1 or side == 4 and 0 or i, side == 1 and 0 or side == 3 and D - 1 or i
				check(set[G.Key(px, pz)], id .. ": what is flush is filled")
			end
		end
	end
	-- every shape touches a wall's end or a room's side over at least a unit somewhere
	local most = 0
	for side = 1, 4 do
		local n = 0
		for _ in pairs(G.Face(id, 0, side)) do n += 1 end
		most = math.max(most, n)
	end
	check(most * STEP >= U, id .. ": somewhere to join it")
end

-- the slanted wall takes over where a straight one ends: same width, no gap, at both ends
do
	local a, b = G.Face("SlantWall", 0, 4), G.Face("SlantWall", 0, 3)
	check(a[0] and a[1] and not a[2], "slanted wall: its left end is a wall wide")
	check(b[6] and b[7] and not b[5], "slanted wall: its back end is a wall wide")
end

-- nothing in the running game reads the build data or the switch yet but the castle's own modules
local function scan(path)
	for _, f in ipairs(fs.readDir(path)) do
		local sub = path .. "/" .. f
		if fs.isDir(sub) then scan(sub) elseif f:match("%.lua$") and not f:match("^Castle") then
			local src = fs.readFile(sub)
			for line in src:gmatch("[^\n]+") do
				if line:find("GameConfig.Castle", 1, true) and not line:match("^%s*%-%-") then
					check(line:find("Castle.On", 1, true) ~= nil, sub .. " reads the castle's numbers without asking the switch: " .. line)
				end
			end
		end
	end
end
scan("src")
done()
