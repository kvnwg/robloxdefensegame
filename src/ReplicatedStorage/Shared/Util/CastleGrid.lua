-- CastleGrid: the lattice a castle is built on, and what each shape is made of (the shapes: Data.CastleParts.Build; the plan:
-- docs/design-review/castle/BUILD.md part F). Plain numbers only, no Instances: the server, the build preview and the tests in
-- tools/castle use the same maths.
--
-- A part is { Id, Shape, X, Z, Level, Turn }: X, Z = the corner of its box with the smallest X and Z, in steps of 3 cubes
-- (2.25 studs) from the map centre, as it lies in the world; Level = its storey (0 = on the ground, 12 studs each); Turn =
-- quarter turns (as CFrame.Angles(0, Turn * 90 degrees, 0)). Sides: 1 = front (-Z), 2 = right (+X), 3 = back (+Z), 4 = left (-X).
-- "Cells" are cubes (0.75 studs), "steps" are 3 of them. A shape's own space: x, z from the corner of its box, before turning.
--
--   Shape(id) -> its record in the data, or nil          Size(shape, turn) -> W, D in steps, turned
--   Mask(shape, turn) -> { { x, z }, ... }, set           the steps of its box it takes up (Key(x, z) in the set)
--   TopMask(shape, turn) -> list, set                     those one can walk on when nothing stands there
--   Corners(shape, turn) -> list                          those of its box that only a corner of it reaches into (slanted wall)
--   Face(shape, turn, side) -> { [i] = true }             the steps along that side (from the small end) that lie flush in it
--   Centre(part) -> x, y, z, yaw                          studs from the map centre, radians
--   Box(part) -> x0, y0, z0, x1, y1, z1                   studs
--   WorldSide(side, turn), LocalSide(side, turn)          a side of the shape <-> the side of the world it looks to
--   ToWorld(part, x, z) -> X, Z   ToLocal(part, X, Z)     cells of the shape <-> cells of the world (points, not cubes)
--   DoorRange(part, side) -> a, b                         the cells along a side of the world a doorway may take, or nil
--   Outer(shape, cx, cz), Inner(shape, cx, cz)            is this cube column (0-based) inside its walls / in its room?
--   Solids(shape, cuts) -> { box }                        what is solid, in cubes in the shape's own space:
--       box = { x0, y0, z0, x1, y1, z1, Yaw = radians about its middle?, Ramp = true (up towards +z)?, Rail = true? }
--       cuts = { Doors = { { Side, From } }, Up = { { x, z } }, Down = { { x, z } }, Rails = { [side] = { { a, b } } },
--                Covered = { [Key(step x, step z)] = true }, Free = { { x0, z0, x1, z1 } } (no battlements there),
--                Pointed = true (a roof instead of a walk) }, all of it in the shape's own space, cells
local Data = require(script.Parent.Parent:WaitForChild("Data"):WaitForChild("CastleParts"))

local CastleGrid = {}

local B = Data.Build
local STEP, ROWS = B.Step, B.Rows
local CUBE = Data.Cube
local HALF_TURN = math.pi / 2

CastleGrid.StepStuds = STEP * CUBE
CastleGrid.LevelStuds = ROWS * CUBE

local function key(x, z)
	return (x + 512) * 1024 + z + 512
end
CastleGrid.Key = key

function CastleGrid.Shape(id)
	return type(id) == "string" and B.Shapes[id] or nil
end

function CastleGrid.Size(shape, turn)
	local c = B.Shapes[shape].Cells
	local w, d = c[1] / STEP, c[3] / STEP
	if turn % 2 == 1 then return d, w end
	return w, d
end

function CastleGrid.WorldSide(side, turn)
	return (side - 1 - turn) % 4 + 1
end

function CastleGrid.LocalSide(side, turn)
	return (side - 1 + turn) % 4 + 1
end

-- a point of a box w x d (its own space) once it is turned; and back
local function turned(x, z, w, d, turn)
	if turn == 0 then return x, z end
	if turn == 1 then return z, w - x end
	if turn == 2 then return w - x, d - z end
	return d - z, x
end
local function unturned(x, z, w, d, turn)
	if turn == 0 then return x, z end
	if turn == 1 then return w - z, x end
	if turn == 2 then return w - x, d - z end
	return z, d - x
end

function CastleGrid.ToWorld(part, x, z)
	local c = B.Shapes[part.Shape].Cells
	local a, b = turned(x, z, c[1], c[3], part.Turn)
	return part.X * STEP + a, part.Z * STEP + b
end

function CastleGrid.DoorRange(part, side)
	local S = B.Shapes[part.Shape]
	local own = CastleGrid.LocalSide(side, part.Turn)
	local r = S.Doors and S.Doors[own]
	if not r then return nil end
	local w, d = S.Cells[1], S.Cells[3]
	local function point(a)
		local x, z = a, a
		if own == 1 then z = 0 elseif own == 3 then z = d elseif own == 2 then x = w else x = 0 end
		local wx, wz = CastleGrid.ToWorld(part, x, z)
		return (side == 1 or side == 3) and wx or wz
	end
	local a, b = point(r[1]), point(r[2])
	return math.min(a, b), math.max(a, b)
end

function CastleGrid.ToLocal(part, x, z)
	local c = B.Shapes[part.Shape].Cells
	return unturned(x - part.X * STEP, z - part.Z * STEP, c[1], c[3], part.Turn)
end

function CastleGrid.Centre(part)
	local w, d = CastleGrid.Size(part.Shape, part.Turn)
	return (part.X + w / 2) * STEP * CUBE, (part.Level + 0.5) * ROWS * CUBE, (part.Z + d / 2) * STEP * CUBE, part.Turn * HALF_TURN
end

function CastleGrid.Box(part)
	local w, d = CastleGrid.Size(part.Shape, part.Turn)
	local s, h = STEP * CUBE, ROWS * CUBE
	return part.X * s, part.Level * h, part.Z * s, (part.X + w) * s, (part.Level + 1) * h, (part.Z + d) * s
end

---------------------------------------------------------------- WHAT A SHAPE FILLS

-- how far a round tower reaches from its middle along X at cube row cz (0-based), or -1
local function reach(S, cz)
	local r = cz >= 0 and S.Rows3[math.floor(cz / 3) + 1]
	return r or -1
end

local function outer(S, cx, cz)
	local w, d = S.Cells[1], S.Cells[3]
	if cx < 0 or cz < 0 or cx >= w or cz >= d then return false end
	if S.Body == "Round" then
		return math.abs(cx + 0.5 - w / 2) < reach(S, cz)
	elseif S.Body == "Slant" then
		return cz - cx >= S.Band[1] and cz - cx < S.Band[2]
	end
	return true
end

local function inner(S, cx, cz)
	local I = S.Inside
	if I then return cx >= I[1] and cz >= I[2] and cx < I[3] and cz < I[4] end
	if S.Body ~= "Round" then return false end
	local t = S.Thick
	return outer(S, cx - t, cz - t) and outer(S, cx + t, cz - t) and outer(S, cx - t, cz + t) and outer(S, cx + t, cz + t)
end

function CastleGrid.Outer(shape, cx, cz) return outer(B.Shapes[shape], cx, cz) end
function CastleGrid.Inner(shape, cx, cz) return inner(B.Shapes[shape], cx, cz) end

-- steps { { x, z } } of the shape's own space -> the list and the set for each turn
local function perTurn(S, steps)
	local w, d = S.Cells[1] / STEP, S.Cells[3] / STEP
	local out = {}
	for turn = 0, 3 do
		local list, set = {}, {}
		for _, p in ipairs(steps) do
			local x, z = turned(p[1] + 0.5, p[2] + 0.5, w, d, turn)
			x, z = math.floor(x), math.floor(z)
			table.insert(list, { x, z })
			set[key(x, z)] = true
		end
		out[turn] = { list, set }
	end
	return out
end

local masks, tops, faces, corners = {}, {}, {}, {}
for id, S in pairs(B.Shapes) do
	local w, d = S.Cells[1] / STEP, S.Cells[3] / STEP
	local fills, walks, cut = {}, {}, {}
	for x = 0, w - 1 do
		for z = 0, d - 1 do
			local mid = outer(S, x * STEP + 1, z * STEP + 1) -- (its middle cube)
			-- a round tower takes up its whole box: nothing is squeezed in at its corners
			if mid or S.Body == "Round" then table.insert(fills, { x, z }) end
			if not mid and S.Body == "Slant" and (outer(S, x * STEP + 2, z * STEP) or outer(S, x * STEP, z * STEP + 2)) then table.insert(cut, { x, z }) end
			if (S.Top and mid) or (S.Body == "Stairs" and z * STEP >= S.Run) then table.insert(walks, { x, z }) end
		end
	end
	masks[id], tops[id], corners[id] = perTurn(S, fills), perTurn(S, walks), perTurn(S, cut)
	-- the steps of each side whose cubes all lie in the side itself
	local own = {}
	for side = 1, 4 do
		local along = (side == 1 or side == 3) and S.Cells[1] or S.Cells[3]
		own[side] = {}
		for i = 0, along / STEP - 1 do
			local all = true
			for c = i * STEP, i * STEP + STEP - 1 do
				local x = side == 2 and S.Cells[1] - 1 or side == 4 and 0 or c
				local z = side == 1 and 0 or side == 3 and S.Cells[3] - 1 or c
				all = all and outer(S, x, z)
			end
			own[side][i] = all or nil
		end
	end
	faces[id] = {}
	for turn = 0, 3 do
		faces[id][turn] = {}
		for side = 1, 4 do
			local world, along = CastleGrid.WorldSide(side, turn), (side == 1 or side == 3) and w or d
			local set = {}
			for i in pairs(own[side]) do
				-- where that step lies along the side of the world
				local x = side == 2 and w or side == 4 and 0 or i + 0.5
				local z = side == 1 and 0 or side == 3 and d or i + 0.5
				local tx, tz = turned(x, z, w, d, turn)
				set[math.floor((world == 1 or world == 3) and tx or tz)] = true
			end
			faces[id][turn][world] = set
			assert(along > 0)
		end
	end
end

function CastleGrid.Mask(shape, turn) local m = masks[shape][turn] return m[1], m[2] end
function CastleGrid.TopMask(shape, turn) local m = tops[shape][turn] return m[1], m[2] end
function CastleGrid.Corners(shape, turn) return corners[shape][turn][1] end
function CastleGrid.Face(shape, turn, side) return faces[shape][turn][side] end

---------------------------------------------------------------- WHAT IS SOLID

-- the cube columns inside(x, z) says yes to, as few boxes from row y0 to y1
local function columns(out, w, d, y0, y1, inside, rail)
	if y1 <= y0 then return end
	local open = {} -- [x0 * 64 + x1] = the box that grows along z
	for z = 0, d do
		local now = {}
		if z < d then
			local x = 0
			while x < w do
				if inside(x, z) then
					local x1 = x + 1
					while x1 < w and inside(x1, z) do x1 += 1 end
					local k = x * 64 + x1
					local b = open[k]
					if b then
						b[6] = z + 1
					else
						b = { x, y0, z, x1, y1, z + 1, Rail = rail }
						table.insert(out, b)
					end
					now[k] = b
					x = x1
				else
					x += 1
				end
			end
		end
		open = now
	end
end

local function inAny(list, x, z, size)
	if list then
		for _, h in ipairs(list) do
			if x >= h[1] and x < h[1] + size and z >= h[2] and z < h[2] + size then return true end
		end
	end
	return false
end

-- is the cube column (x, z) in a doorway of the walls? depth: how thick the walls are there doesn't matter, it goes through
local function doorAt(S, doors, x, z)
	local w, d = S.Cells[1], S.Cells[3]
	for _, dr in ipairs(doors) do
		local side, a = dr[1], dr[2]
		local along = (side == 1 or side == 3) and x or z
		if along >= a and along < a + B.Door.Width then
			if (side == 1 and z < d / 2) or (side == 3 and z >= d / 2) or (side == 4 and x < w / 2) or (side == 2 and x >= w / 2) then return true end
		end
	end
	return false
end

-- the battlements: the outermost cubes of the walk, but not under a part (covered) nor where a way goes on (cuts.Rails)
local function rails(out, S, cuts)
	local w, d, t = S.Cells[1], S.Cells[3], B.Rail.Thick
	local covered, open, free = cuts.Covered, cuts.Rails, cuts.Free
	local function gone(x, z) -- (a point in cells)
		if covered and covered[key(math.floor(x / STEP), math.floor(z / STEP))] then return true end
		for _, f in ipairs(free or {}) do
			if x > f[1] and z > f[2] and x < f[3] and z < f[4] then return true end
		end
		return false
	end
	local y0, y1 = ROWS, ROWS + B.Rail.High
	if S.Body == "Slant" then
		-- two straight ones along the slant, in pieces as long as a step
		for _, edge in ipairs({ S.Band[1], S.Band[2] }) do
			local inwards = edge == S.Band[1] and 1 or -1
			local line = edge + inwards * t * 0.7071 -- (z - x along its middle)
			local lo, hi = math.max(0, -line), math.min(w, d - line) -- (along X, inside its box)
			local n = math.floor((hi - lo) / STEP + 0.5)
			local long = (hi - lo) / n
			for i = 0, n - 1 do
				local mx = lo + (i + 0.5) * long
				local mz = mx + line
				local stands = true
				for _, o in ipairs({ -long / 2, 0, long / 2 }) do
					for _, n in ipairs({ -t * 0.7071, 0, t * 0.7071 }) do
						if gone(math.clamp(mx + o - n / 2, 0.1, w - 0.1), math.clamp(mz + o + n / 2, 0.1, d - 0.1)) then stands = false end
					end
				end
				if stands then
					local len = long * 1.4142
					table.insert(out, { mx - t / 2, y0, mz - len / 2, mx + t / 2, y1, mz + len / 2, Yaw = math.pi / 4, Rail = true })
				end
			end
		end
	end
	local walk = S.Body == "Stairs" and function(x, z) return x >= 0 and x < w and z >= S.Run and z < d end
		or function(x, z) return outer(S, x, z) end
	columns(out, w, d, y0, y1, function(x, z)
		if not walk(x, z) then return false end
		if gone(x + 0.5, z + 0.5) then return false end
		-- which edges is it on?
		local sides = {}
		if S.Body == "Slant" then -- (only the ends)
			if x < t then sides[4] = true elseif z >= d - t then sides[3] = true else return false end
		else
			for k = 1, t do
				if not walk(x, z - k) then sides[1] = true end
				if not walk(x + k, z) then sides[2] = true end
				if not walk(x, z + k) then sides[3] = true end
				if not walk(x - k, z) then sides[4] = true end
			end
			if S.Body == "Stairs" then sides[1] = nil end -- (the steps come up there)
		end
		local any = false
		for side in pairs(sides) do
			local along = (side == 1 or side == 3) and x or z
			for _, o in ipairs(open and open[side] or {}) do
				if along >= o[1] and along < o[2] then return false end -- (a corner cube goes with either of its sides)
			end
			any = true
		end
		return any
	end, true)
end

function CastleGrid.Solids(shape, cuts)
	local S = B.Shapes[shape]
	cuts = cuts or {}
	local w, d = S.Cells[1], S.Cells[3]
	local out = {}
	if S.Body == "Solid" then
		table.insert(out, { 0, 0, 0, w, ROWS, d })
	elseif S.Body == "Slant" then
		-- one straight box along the middle of the band, as long as its corners stay in, and the two ends as wide as a wall
		local lo, hi = S.Band[1], S.Band[2]
		local mid, half = (lo + hi) / 2, (hi - lo) / 4
		local x0, x1 = half, w - mid - half
		local r, len = half * 1.4142, (x1 - x0) * 1.4142
		local mx = (x0 + x1) / 2
		local mz = mx + mid
		table.insert(out, { mx - r, 0, mz - len / 2, mx + r, ROWS, mz + len / 2, Yaw = math.pi / 4 })
		table.insert(out, { 0, 0, 0, STEP, ROWS, B.Unit })
		table.insert(out, { 0, 0, B.Unit, STEP - 1, ROWS, hi })
		table.insert(out, { STEP, 0, 1, STEP + 1, ROWS, B.Unit })
		table.insert(out, { w - B.Unit, 0, d - STEP, w, ROWS, d })
		table.insert(out, { w - hi, 0, d - STEP + 1, w - B.Unit, ROWS, d })
		table.insert(out, { w - B.Unit, 0, d - STEP - 1, w - 1, ROWS, d - STEP })
	elseif S.Body == "Arch" then
		table.insert(out, { 0, S.Deck, 0, w, ROWS, d })
	elseif S.Body == "Stairs" then
		table.insert(out, { 0, 0, S.Run, w, ROWS, d })
		table.insert(out, { 0, 0, 0, w, ROWS, S.Run, Ramp = true })
	else
		local doors = cuts.Doors or {}
		local function wall(x, z) return outer(S, x, z) and not inner(S, x, z) end
		if S.Floor > 0 then
			columns(out, w, d, 0, S.Floor, function(x, z) return outer(S, x, z) and not inAny(cuts.Down, x, z, B.Hatch) end)
		end
		local lintel = math.min(B.Door.Top, S.Ceiling)
		columns(out, w, d, S.Floor, S.Ceiling, function(x, z) return wall(x, z) and not doorAt(S, doors, x, z) end)
		columns(out, w, d, lintel, S.Ceiling, function(x, z) return wall(x, z) and doorAt(S, doors, x, z) end)
		columns(out, w, d, S.Ceiling, ROWS, function(x, z) return outer(S, x, z) and not inAny(cuts.Up, x, z, B.Hatch) end)
	end
	if cuts.Pointed then
		for i = 0, math.floor(math.min(w, d) / 2 / STEP) - 1 do -- (a stepped pyramid instead of the walk)
			columns(out, w - i * STEP, d - i * STEP, ROWS + i * STEP, ROWS + (i + 1) * STEP, function(x, z)
				return x >= i * STEP and z >= i * STEP and outer(S, x, z)
			end)
		end
	elseif S.Top or S.Body == "Stairs" then
		rails(out, S, cuts)
	end
	return out
end

return CastleGrid
