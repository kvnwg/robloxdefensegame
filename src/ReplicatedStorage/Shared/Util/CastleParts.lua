-- CastleParts: the maths of castle parts made of cubes (no Instances; numbers and tuning in Data.CastleParts). What a
-- part's cubes are, which few blocks draw it whole, in which order it crumbles, how it builds itself back up.
-- The same shape, style, seed and roof give the same part on every machine. Tests: tools/castle/cube_tests.luau.
--
--   CastleParts.Cubes(shape, style, seed, roof) -> cubes   (worked out once per look and kept: don't change it)
--     cubes[i] = { X, Y, Z = its cell (0 = the part's left, bottom, front; a roof's eave goes past it), Role = "Wall" |
--     "Trim" | "Floor" | "Roof" | "Window" | "Merlon", Shade = which of the role's colours, Tint = -1..1, Stone = the
--     block it is drawn in while the part is whole, Hang = it may hang from its neighbours (floors, roofs, lintels),
--     Low = a doorstep: a flat stone, Data.StepHeight high }
--     cubes.Cells = { x, y, z } of the solid box, cubes.At(x, y, z) -> i, cubes.Stones[s] = { Role, Shade, Inset }
--   CastleParts.Boxes(cubes, standing?) -> { { X, Y, Z, W, H, D, Stone, Cubes = { i, ... } } }: the blocks that draw the
--     cubes (all, or those with standing[i]): each cube in exactly one
--   CastleParts.Core(cubes, standing?) -> { { x, y, z, sx, sy, sz } }: the dark filling behind the joints
--   CastleParts.Order(cubes, hits, carried, standing?) -> order: the order the standing cubes go in, first to go first,
--     so that nothing ever floats (see Supports). order.Last = how many of the last ones stay until 0 health
--     hits = { Vector3 } and carried = { { Min, Max } } (the boxes of what stands on it or hangs on its sides), both in
--     studs in the part's space: the middle of its solid box, front = -Z
--   CastleParts.Standing(order, healthFrac) -> how many cubes stand (0 only at 0 health)
--   CastleParts.Count(n, last, healthFrac) -> the same from the numbers alone (all cubes, those that stay to the end)
--   CastleParts.Rise(cubes, standing) -> the cubes that are missing, in the order they fly back in: from the ground up
--   CastleParts.Supports(cubes, i, standing) -> what cube i may rest on (for tests; the rule is written there)
--   CastleParts.BoxFrame(cubes, box) and CubeFrame(cubes, i) -> x, y, z, sx, sy, sz in studs in the part's space
--   CastleParts.Color(style, role, shade, tint) -> Color3
local Data = require(script.Parent.Parent:WaitForChild("Data"):WaitForChild("CastleParts"))

local CastleParts = {}

local floor, min, max, abs, sqrt = math.floor, math.min, math.max, math.abs, math.sqrt
local KEY = 64 -- cells per axis a key can hold

---------------------------------------------------------------- random numbers that are the same everywhere
local function newRng(seed: number)
	local s = (floor(seed) * 7919 + 104729) % 2147483646 + 1
	local function nextUnit(): number
		s = (s * 16807) % 2147483647
		return (s - 1) / 2147483646
	end
	for _ = 1, 3 do nextUnit() end
	return nextUnit
end

local function hashText(text: string): number
	local h = 17
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 1000003
	end
	return h
end

---------------------------------------------------------------- the cubes
local function keyOf(x: number, y: number, z: number): number
	return (x + 2) + (y + 1) * KEY + (z + 2) * KEY * KEY
end

-- a run of n cubes cut into blocks 2 to `most` long (one alone only when n is 1)
local function cutRun(rand, n: number, most: number): { number }
	local list = {}
	while n > 0 do
		local k = min(n, 2 + floor(rand() * (most - 1)))
		if n - k == 1 then k = k > 2 and k - 1 or k + 1 end
		k = min(k, n)
		table.insert(list, k)
		n -= k
	end
	return list
end

local function build(shape: string, styleName: string, variant: number, roof: string)
	local S = Data.Shapes[shape]
	local style = Data.Styles[styleName]
	local rand = newRng(variant * 1009 + hashText(shape .. styleName .. roof))
	local NX, NY, NZ = S.Cells[1], S.Cells[2], S.Cells[3]
	local top = NY - 1 -- the row you walk on
	local index, cubes, stones = {}, {}, {}

	local insets = Data.Relief
	local function cubeInset(role) -- how far back a cube's faces lie
		return (Data.RoleInset[role] or 0) + insets[1 + floor(rand() * #insets)]
	end
	local function put(x, y, z, role, stone, hang, low)
		local k = keyOf(x, y, z)
		if index[k] then return end
		local i = #cubes + 1
		index[k] = i
		cubes[i] = { X = x, Y = y, Z = z, Role = role, Stone = stone, Shade = stones[stone].Shade,
			Tint = rand() * 2 - 1, Inset = cubeInset(role), Hang = hang or nil, Low = low or nil,
			Core = role ~= "Roof" and role ~= "Merlon" and not low }
	end
	local lastShade = {}
	local function newStone(role, shade)
		local n = #(style[(Data.RoleOf or {})[role] or role] or {})
		if not shade then
			shade = 1 + floor(rand() * n)
			if n > 1 and shade == lastShade[role] then shade = shade % n + 1 end
		end
		lastShade[role] = shade
		table.insert(stones, { Role = role, Shade = shade, Inset = cubeInset(role) })
		return #stones
	end

	-- a straight run of blocks from (x, y, z) along dx, dz
	local function run(role, x, y, z, dx, dz, n, most, hang)
		for _, k in ipairs(cutRun(rand, n, most)) do
			local s = newStone(role)
			for _ = 1, k do
				put(x, y, z, role, s, hang)
				x, z = x + dx, z + dz
			end
		end
	end

	-- a face of wall blocks: u along (ux, uz) from (x, z), rows y0..y1, every block `deep` cubes deep along (dx, dz)
	local blocks = Data.Blocks[style.Blocks]
	local total = 0
	for _, b in ipairs(blocks) do total += b[3] end
	local function face(x, z, ux, uz, n, y0, y1, deep, dx, dz)
		local shadeAt = {}
		local function free(u, y)
			return u >= 0 and u < n and y >= y0 and y <= y1 and not index[keyOf(x + ux * u, y, z + uz * u)]
		end
		for y = y0, y1 do
			for u = 0, n - 1 do
				if free(u, y) then
					local w, h = 1, 1
					for _ = 1, 4 do -- a few tries for a block that fits here, else a single cube
						local r, b = rand() * total, nil
						for _, e in ipairs(blocks) do
							r -= e[3]
							b = e
							if r <= 0 then break end
						end
						local fits = true
						for a = 0, b[1] - 1 do
							for c = 0, b[2] - 1 do
								if not free(u + a, y + c) then fits = false end
							end
						end
						if fits then w, h = b[1], b[2] break end
					end
					local shades = #style.Wall
					local shade = 1 + floor(rand() * shades)
					for _ = 1, shades do -- never the shade of the block beside it or under it
						if shade ~= shadeAt[(u - 1) + y * KEY] and shade ~= shadeAt[u + (y - 1) * KEY]
							and shade ~= shadeAt[(u + w - 1) + (y - 1) * KEY] then break end
						shade = shade % shades + 1
					end
					local s = newStone("Wall", shade)
					for a = 0, w - 1 do
						for c = 0, h - 1 do
							shadeAt[(u + a) + (y + c) * KEY] = shade
							for d = 0, deep - 1 do
								put(x + ux * (u + a) + dx * d, y + c, z + uz * (u + a) + dz * d, "Wall", s)
							end
						end
					end
				end
			end
		end
	end

	if not S.Hollow then
		-- a wall: a base course, blocks right through it, a cornice on both faces and a walk between them
		local x0 = 0
		for _, k in ipairs(cutRun(rand, NX, 4)) do
			local s = newStone("Trim")
			for a = 0, k - 1 do
				for z = 0, NZ - 1 do put(x0 + a, 0, z, "Trim", s) end
			end
			x0 += k
		end
		face(0, 0, 1, 0, NX, 1, top - 1, NZ, 0, 1)
		run("Trim", 0, top, 0, 1, 0, NX, 4, true)
		run("Trim", 0, top, NZ - 1, 1, 0, NX, 4, true)
		for z = 1, NZ - 2 do run("Floor", 0, top, z, 1, 0, NX, 4, true) end
		if roof == "Battlements" then
			for x = 0, NX - 1, 2 do
				for _, z in ipairs({ 0, NZ - 1 }) do
					put(x, NY, z, "Merlon", newStone("Merlon"))
				end
			end
		end
	else
		-- a room: base, corners, door frame, windows, blocks between them, a floor on top with a cornice round it
		local x1, z1 = NX - 1, NZ - 1
		local door, win = S.Door, S.Window
		local dx0 = (NX - door.Width) // 2
		local dx1 = dx0 + door.Width - 1
		run("Trim", 0, 0, 0, 1, 0, dx0, 4)
		run("Trim", dx1 + 1, 0, 0, 1, 0, NX - 1 - dx1, 4)
		do -- the doorstep: flat, part of the ring that stands to the end
			local s = newStone("Trim")
			for x = dx0, dx1 do put(x, 0, 0, "Trim", s, false, true) end
		end
		run("Trim", 0, 0, z1, 1, 0, NX, 4)
		run("Trim", 0, 0, 1, 0, 1, NZ - 2, 4)
		run("Trim", x1, 0, 1, 0, 1, NZ - 2, 4)
		-- the cornice and the floor (they hang from their neighbours once what is under them has gone)
		run("Trim", 0, top, 0, 1, 0, NX, 4, true)
		run("Trim", 0, top, z1, 1, 0, NX, 4, true)
		run("Trim", 0, top, 1, 0, 1, NZ - 2, 4, true)
		run("Trim", x1, top, 1, 0, 1, NZ - 2, 4, true)
		local z = 1
		while z <= z1 - 1 do -- boards two cubes wide, the length of the room
			local s = newStone("Floor")
			for b = 0, min(1, z1 - 1 - z) do
				for x = 1, x1 - 1 do put(x, top, z + b, "Floor", s, true) end
			end
			z += 2
		end
		-- corner posts
		for _, c in ipairs({ { 0, 0 }, { x1, 0 }, { 0, z1 }, { x1, z1 } }) do
			local y = 1
			for _, k in ipairs(cutRun(rand, top - 1, 4)) do
				local s = newStone("Trim")
				for _ = 1, k do
					put(c[1], y, c[2], "Trim", s)
					y += 1
				end
			end
		end
		-- the lintel over the door
		run("Trim", dx0 - 1, door.Height, 0, 1, 0, door.Width + 2, 4, true)
		-- windows in the other three walls, with a sill
		local function window(x, z, ux, uz)
			local s = newStone("Window")
			for a = 0, win.Width - 1 do
				for y = win.Row, win.Row + win.Height - 1 do put(x + ux * a, y, z + uz * a, "Window", s) end
			end
		end
		local wx, wz = (NX - win.Width) // 2, (NZ - win.Width) // 2
		window(wx, z1, 1, 0)
		window(0, wz, 0, 1)
		window(x1, wz, 0, 1)
		-- what is left is wall; the doorway stays open: hold its cells while the front is filled
		for x = dx0, dx1 do
			for y = 1, door.Height - 1 do index[keyOf(x, y, 0)] = -1 end
		end
		face(1, 0, 1, 0, NX - 2, 1, top - 1, 1, 0, 1)
		face(1, z1, 1, 0, NX - 2, 1, top - 1, 1, 0, 1)
		face(0, 1, 0, 1, NZ - 2, 1, top - 1, 1, 1, 0)
		face(x1, 1, 0, 1, NZ - 2, 1, top - 1, 1, 1, 0)
		for x = dx0, dx1 do
			for y = 1, door.Height - 1 do index[keyOf(x, y, 0)] = nil end
		end
		if roof == "Battlements" then
			local function merlon(x, z)
				put(x, NY, z, "Merlon", newStone("Merlon"))
			end
			local spots = { 0, 2, NX - 3, NX - 1 }
			for _, a in ipairs(spots) do merlon(a, 0) merlon(a, z1) end
			for _, b in ipairs({ 2, NZ - 3 }) do merlon(0, b) merlon(x1, b) end
		elseif roof == "Pointed" then
			-- rings, each a cube further in and a cube higher, like a stair. The lowest is deeper: it lies on the wall and
			-- sticks out Eave cubes past it
			local e = Data.Eave
			local i = 0
			while true do
				local a0, a1, b0, b1, y = i - e, NX - 1 + e - i, i - e, NZ - 1 + e - i, NY + i
				if a0 > a1 or b0 > b1 then break end
				if a1 - a0 <= 1 or b1 - b0 <= 1 then -- the tip
					local s = newStone("Roof")
					for x = a0, a1 do for zz = b0, b1 do put(x, y, zz, "Roof", s, true) end end
					break
				end
				local deep = i == 0 and e + 1 or 1
				local function eaves(x, zz, dx, dz, n, ix, iz) -- a run of blocks, `deep` cubes deep inwards (ix, iz)
					for _, k in ipairs(cutRun(rand, n, 4)) do
						local s = newStone("Roof")
						for _ = 1, k do
							for d = 0, deep - 1 do put(x + ix * d, y, zz + iz * d, "Roof", s, true) end
							x, zz = x + dx, zz + dz
						end
					end
				end
				eaves(a0, b0, 1, 0, a1 - a0 + 1, 0, 1)
				eaves(a0, b1, 1, 0, a1 - a0 + 1, 0, -1)
				eaves(a0, b0 + deep, 0, 1, b1 - b0 + 1 - 2 * deep, 1, 0)
				eaves(a1, b0 + deep, 0, 1, b1 - b0 + 1 - 2 * deep, -1, 0)
				i += 1
			end
		end
	end

	-- links the crumbling needs, once per look: what is under and over a cube, its neighbours, a roof's steps
	local n = #cubes
	local under, over = table.create(n, 0), table.create(n, 0)
	local beside, steps, last, noise = table.create(n, false), table.create(n, false), table.create(n, false), table.create(n, 0)
	local tallest = 0
	local colNoise = {}
	for i, c in ipairs(cubes) do
		local x, y, z = c.X, c.Y, c.Z
		tallest = max(tallest, y)
		under[i] = index[keyOf(x, y - 1, z)] or 0
		over[i] = index[keyOf(x, y + 1, z)] or 0
		if c.Hang then
			beside[i] = {}
			for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
				local j = index[keyOf(x + d[1], y, z + d[2])]
				if j then table.insert(beside[i], j) end
				if c.Role == "Roof" and y > NY then -- (the eaves lie on the wall or hang beside those that do)
					local k = index[keyOf(x + d[1], y - 1, z + d[2])]
					if k then
						steps[i] = steps[i] or {}
						table.insert(steps[i], k)
					end
				end
			end
		end
		local ck = keyOf(x, 0, z)
		colNoise[ck] = colNoise[ck] or rand()
		noise[i] = colNoise[ck] * 0.6 + rand() * 0.4
		if y == 0 then
			last[i] = S.Last == "Ring" or z == NZ // 2
		end
	end
	-- the blocks and which block each cube is in
	cubes.Shape, cubes.Style, cubes.Roof, cubes.Hollow = shape, styleName, roof, S.Hollow == true
	cubes.Cells, cubes.Stones, cubes.Tallest = { NX, NY, NZ }, stones, tallest
	cubes.Index, cubes.Under, cubes.Over, cubes.Beside, cubes.Steps = index, under, over, beside, steps
	cubes.Last, cubes.Noise, cubes.Frames = last, noise, {}
	cubes.At = function(x, y, z) return index[keyOf(x, y, z)] end
	return cubes
end

local cache = {}
function CastleParts.Cubes(shape: string, style: string?, seed: number?, roof: string?)
	local shapeName = Data.Shapes[shape] and shape or "Wall"
	local styleName = style and Data.Styles[style] and style or "Stone"
	local roofName = roof and table.find(Data.Roofs, roof) and roof or Data.Roofs[1]
	if roofName == "Pointed" and not Data.Shapes[shapeName].Hollow then roofName = Data.Roofs[1] end
	local variant = floor(abs(tonumber(seed) or 0)) % Data.Variants
	local key = shapeName .. "|" .. styleName .. "|" .. variant .. "|" .. roofName
	local cubes = cache[key]
	if not cubes then
		cubes = build(shapeName, styleName, variant, roofName)
		cache[key] = cubes
	end
	return cubes
end

---------------------------------------------------------------- blocks
-- Greedy merge of the standing cubes: from each cube not yet in a block, as far as its group reaches along X, then Z,
-- then up. group(i) = the block cube i belongs to (false = leave it out).
local function merge(cubes, standing, group)
	local index = cubes.Index
	local used, boxes = {}, {}
	local function open(x, y, z, g)
		local i = index[keyOf(x, y, z)]
		return i ~= nil and not used[i] and (not standing or standing[i]) and group(i) == g
	end
	for i, c in ipairs(cubes) do
		local g = group(i)
		while g and not used[i] and (not standing or standing[i]) do -- (the block found first may not reach cube i)
			local x, y, z = c.X, c.Y, c.Z
			local w, h, d = 1, 1, 1
			-- a cube is the first of its block only if nothing of the block is before it: walk back first
			while open(x - 1, y, z, g) do x -= 1 end
			while open(x, y, z - 1, g) do z -= 1 end
			while open(x, y - 1, z, g) do y -= 1 end
			while open(x + w, y, z, g) do w += 1 end
			local function slab(y0, z0)
				for a = 0, w - 1 do
					if not open(x + a, y0, z0, g) then return false end
				end
				return true
			end
			while slab(y, z + d) do d += 1 end
			local grow = true
			while grow do
				for b = 0, d - 1 do
					if not slab(y + h, z + b) then grow = false break end
				end
				if grow then h += 1 end
			end
			local list = {}
			for yy = y, y + h - 1 do
				for zz = z, z + d - 1 do
					for xx = x, x + w - 1 do
						local j = index[keyOf(xx, yy, zz)]
						used[j] = true
						list[#list + 1] = j
					end
				end
			end
			boxes[#boxes + 1] = { X = x, Y = y, Z = z, W = w, H = h, D = d, Stone = g, Cubes = list }
		end
	end
	return boxes
end

function CastleParts.Boxes(cubes, standing: { [number]: boolean }?)
	return merge(cubes, standing, function(i) return cubes[i].Stone end)
end

-- does any cell of the block of cells have a cube (any = true), or every one of them (any = false)? only = cubes that count
local function filled(index, standing, only, any, x0, y0, z0, x1, y1, z1)
	for x = x0, x1 do
		for y = y0, y1 do
			for z = z0, z1 do
				local i = index[keyOf(x, y, z)]
				local here = i ~= nil and (not standing or standing[i] == true) and (not only or only[i].Core)
				if here == any then return any end
			end
		end
	end
	return not any
end

-- The dark filling behind the joints of the standing cubes: { x, y, z, sx, sy, sz } in studs. It lies CoreInset inside
-- every face that shows, so only the joints show it, and it keeps daylight from shining through them. Not in roofs.
function CastleParts.Core(cubes, standing: { [number]: boolean }?)
	local c, n, index, inset = Data.Cube, cubes.Cells, cubes.Index, Data.CoreInset
	local list = {}
	for k, b in ipairs(merge(cubes, standing, function(i) return cubes[i].Core and 1 or false end)) do
		local x0, y0, z0, x1, y1, z1 = b.X, b.Y, b.Z, b.X + b.W - 1, b.Y + b.H - 1, b.Z + b.D - 1
		-- into the next cubes where all of that side is built on, else back from the face
		local function side(...)
			return filled(index, standing, cubes, false, ...) and -inset or inset
		end
		local ends = not cubes.Hollow
		local ax = (x0 - n[1] / 2) * c + (ends and x0 == 0 and 0.05 or side(x0 - 1, y0, z0, x0 - 1, y1, z1))
		local bx = (x1 + 1 - n[1] / 2) * c - (ends and x1 == n[1] - 1 and 0.05 or side(x1 + 1, y0, z0, x1 + 1, y1, z1))
		local ay = (y0 - n[2] / 2) * c + (y0 == 0 and 0.05 or side(x0, y0 - 1, z0, x1, y0 - 1, z1))
		local by = (y1 + 1 - n[2] / 2) * c - side(x0, y1 + 1, z0, x1, y1 + 1, z1)
		local az = (z0 - n[3] / 2) * c + side(x0, y0, z0 - 1, x1, y1, z0 - 1)
		local bz = (z1 + 1 - n[3] / 2) * c - side(x0, y0, z1 + 1, x1, y1, z1 + 1)
		list[k] = { (ax + bx) / 2, (ay + by) / 2, (az + bz) / 2, bx - ax, by - ay, bz - az }
	end
	return list
end

-- A block's or a cube's place and size: its cells, less Groove on every side (the joints between cubes), and set back by
-- `inset` where it shows on a whole part, so neighbours catch the light along their edges. The ends of a wall are its full
-- length: the next wall joins there.
local function frame(cubes, x, y, z, w, h, d, role, inset, low)
	local c, n, index, groove = Data.Cube, cubes.Cells, cubes.Index, Data.RoleGroove[role] or Data.Groove
	local x2, y2, z2 = x + w - 1, y + h - 1, z + d - 1
	local function side(...)
		return filled(index, nil, nil, true, ...) and groove or groove + inset
	end
	local ends = not cubes.Hollow
	local x0 = (x - n[1] / 2) * c + (ends and x == 0 and 0 or side(x - 1, y, z, x - 1, y2, z2))
	local x1 = (x + w - n[1] / 2) * c - (ends and x + w == n[1] and 0 or side(x + w, y, z, x + w, y2, z2))
	local y0 = (y - n[2] / 2) * c + (y == 0 and 0 or side(x, y - 1, z, x2, y - 1, z2))
	local y1 = (y + h - n[2] / 2) * c - side(x, y + h, z, x2, y + h, z2)
	local z0 = (z - n[3] / 2) * c + side(x, y, z - 1, x2, y2, z - 1)
	local z1 = (z + d - n[3] / 2) * c - side(x, y, z + d, x2, y2, z + d)
	if low then y1 = y0 + Data.StepHeight end
	if y > n[2] then y0 -= Data.RoofLap end -- the roof's steps only meet at their edges: down behind the one below
	return (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0
end

function CastleParts.BoxFrame(cubes, box)
	return frame(cubes, box.X, box.Y, box.Z, box.W, box.H, box.D, cubes.Stones[box.Stone].Role,
		cubes.Stones[box.Stone].Inset, cubes[box.Cubes[1]].Low)
end

function CastleParts.CubeFrame(cubes, i: number)
	local f = cubes.Frames[i]
	if not f then
		local c = cubes[i]
		f = table.pack(frame(cubes, c.X, c.Y, c.Z, 1, 1, 1, c.Role, c.Inset, c.Low))
		cubes.Frames[i] = f
	end
	return f[1], f[2], f[3], f[4], f[5], f[6]
end

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
function CastleParts.Color(styleName: string, role: string, shade: number, tint: number?): Color3
	local style = Data.Styles[styleName] or Data.Styles.Stone
	if role == "Core" then return style.Wall[1]:Lerp(BLACK, 1 - Data.Core) end
	local list = style[role] or style[(Data.RoleOf or {})[role] or "Wall"]
	local c = list[(shade - 1) % #list + 1]
	if tint and tint ~= 0 and role ~= "Window" then
		c = c:Lerp(tint > 0 and WHITE or BLACK, abs(tint) * Data.Tint)
	end
	return c
end

---------------------------------------------------------------- crumbling
-- What a cube may rest on, in this order:
--   1. the ground (the bottom row),
--   2. a standing cube right under it,
--   3. only for floors, cornices, lintels and roofs (Hang): a roof's step also rests on the one below it (the cube one
--      down and one across), and all of them on a standing neighbour in their own row, at most Reach cubes from one that
--      rests on 1, 2 or a step.
-- A cube that rests on nothing doesn't stand.
function CastleParts.Supports(cubes, i: number, standing: { [number]: boolean }?)
	local list = {}
	local function add(j, sideways)
		if j ~= 0 and (not standing or standing[j]) then table.insert(list, { j, sideways }) end
	end
	add(cubes.Under[i], false)
	for _, j in ipairs(cubes.Steps[i] or {}) do add(j, false) end
	for _, j in ipairs(cubes.Beside[i] or {}) do add(j, true) end
	return cubes[i].Y == 0, list
end

local C = Data.Crumble

-- the cubes that carry something: deck = the ones it touches, posts = the columns under the ends of the deck
local function carriers(cubes, carried, present)
	local c, n = Data.Cube, cubes.Cells
	local index = cubes.Index
	local deck, posts = {}, {}
	local function column(x, y, z) -- a whole column from the ground up to row y
		for yy = 0, y do
			local j = index[keyOf(x, yy, z)]
			if not j or cubes[j].Low or (present and not present[j]) then return false end
		end
		return true
	end
	for _, box in ipairs(carried) do
		-- the cells its box covers (a cube counts when more than a third of a stud of it is covered)
		local lo, hi, slack = box.Min, box.Max, 0.35
		local x0, x1 = floor((lo.X + slack) / c + n[1] / 2), math.ceil((hi.X - slack) / c + n[1] / 2) - 1
		local z0, z1 = floor((lo.Z + slack) / c + n[3] / 2), math.ceil((hi.Z - slack) / c + n[3] / 2) - 1
		local y = floor((lo.Y + slack) / c + n[2] / 2) -- the row its foot is in
		local cells = {}
		x0, x1, z0, z1 = max(x0, -1), min(x1, n[1]), max(z0, -1), min(z1, n[3])
		local onTop = y >= n[2]
		if onTop then y = n[2] - 1 end
		-- on top: every cell under it. On a side: the cells of the face right behind its foot
		if not onTop then
			if z1 < 0 then z0, z1 = 0, 0 elseif z0 > n[3] - 1 then z0, z1 = n[3] - 1, n[3] - 1
			elseif x1 < 0 then x0, x1 = 0, 0 elseif x0 > n[1] - 1 then x0, x1 = n[1] - 1, n[1] - 1 end
		end
		x0, x1, z0, z1 = max(x0, 0), min(x1, n[1] - 1), max(z0, 0), min(z1, n[3] - 1)
		if y >= 0 and x0 <= x1 and z0 <= z1 then
			for x = x0, x1 do
				for z = z0, z1 do
					local j = index[keyOf(x, y, z)]
					if j and (not present or present[j]) then
						deck[j] = true
						table.insert(cells, { x, z })
					end
				end
			end
			-- the standing columns nearest to its four corners
			for _, p in ipairs({ { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } }) do
				local best, bestD
				for x = 0, n[1] - 1 do
					for z = 0, n[3] - 1 do
						local d = abs(x - p[1]) + abs(z - p[2])
						if (not best or d < bestD) and column(x, y, z) then best, bestD = { x, z }, d end
					end
				end
				if best then
					for yy = 0, y do posts[index[keyOf(best[1], yy, best[2])]] = true end
				end
			end
		end
	end
	return deck, posts
end

function CastleParts.Order(cubes, hits, carried, standing: { [number]: boolean }?)
	local n = #cubes
	local under, over, beside, steps = cubes.Under, cubes.Over, cubes.Beside, cubes.Steps
	local size, cells = Data.Cube, cubes.Cells
	local deck, posts
	if carried and #carried > 0 then deck, posts = carriers(cubes, carried, standing) end

	-- how far each cube is from the nearest hit, in cubes; height counts less
	local hx, hy, hz = {}, {}, {}
	for k, h in ipairs(hits or {}) do
		hx[k], hy[k], hz[k] = h.X / size + cells[1] / 2 - 0.5, h.Y / size + cells[2] / 2 - 0.5, h.Z / size + cells[3] / 2 - 0.5
	end
	local far = table.create(n, 0)
	local vertical = C.HitHeight * C.HitHeight
	if #hx > 0 then
		for i = 1, n do
			local c = cubes[i]
			local best = math.huge
			for k = 1, #hx do
				local dx, dy, dz = c.X - hx[k], c.Y - hy[k], c.Z - hz[k]
				local d = dx * dx + dz * dz + dy * dy * vertical
				if d < best then best = d end
			end
			far[i] = sqrt(best)
		end
	end

	-- what each cube rests on: a tree with its roots on the ground. A hanging cube rests on the neighbour farthest from
	-- the hits, so a floor stays with the walls that still stand
	local rests, reach, seq = table.create(n, 0), table.create(n, -1), table.create(n)
	local count = 0
	local function set(i, j, r)
		rests[i], reach[i] = j, r
		count += 1
		seq[count] = i
	end
	if deck then
		for i = 1, n do -- (cubes are not in row order: climb from the bottom row)
			if posts[i] and cubes[i].Y == 0 then
				local j, below = i, 0
				while j ~= 0 and posts[j] do
					set(j, below, 0)
					below = j
					j = over[j]
				end
			end
		end
		local again = true
		local r = 1
		while again do -- the rest of what carries hangs between the posts
			again = false
			for i in pairs(deck) do
				if reach[i] < 0 then
					local best
					local c = cubes[i]
					for _, d in ipairs({ 1, -1 }) do
						for _, j in ipairs({ cubes.At(c.X + d, c.Y, c.Z) or 0, cubes.At(c.X, c.Y, c.Z + d) or 0 }) do
							if j ~= 0 and reach[j] == r - 1 and (deck[j] or posts[j])
								and (not best or far[j] > far[best] or (far[j] == far[best] and j < best)) then best = j end
						end
					end
					if best then
						set(i, best, r)
						again = true
					end
				end
			end
			r += 1
		end
	end
	local waiting = {}
	for i = 1, n do
		if reach[i] < 0 and (not standing or standing[i]) then
			if cubes[i].Y == 0 then
				set(i, 0, 0)
				local below, j = i, over[i]
				while j ~= 0 and reach[j] < 0 and (not standing or standing[j]) do
					set(j, below, 0)
					below, j = j, over[j]
				end
			else
				waiting[#waiting + 1] = i
			end
		end
	end
	table.sort(waiting, function(a, b) -- from the bottom up
		local ya, yb = cubes[a].Y, cubes[b].Y
		if ya ~= yb then return ya < yb end
		return a < b
	end)
	for r = 0, C.Reach do
		local left = {}
		for _, i in ipairs(waiting) do
			if reach[i] < 0 then
				local j = under[i]
				if j ~= 0 and reach[j] >= 0 then
					set(i, j, deck and deck[j] and 0 or reach[j])
				else
					local best
					for _, k in ipairs(steps[i] or {}) do
						if reach[k] >= 0 and (not best or far[k] > far[best]) then best = k end
					end
					if best then
						set(i, best, deck and deck[best] and 0 or reach[best])
					elseif r > 0 and beside[i] then
						for _, k in ipairs(beside[i]) do
							if reach[k] >= 0 and (reach[k] < r or (deck and deck[k])) and (not best or far[k] > far[best]) then best = k end
						end
						if best then
							set(i, best, r)
						else
							left[#left + 1] = i
						end
					else
						left[#left + 1] = i
					end
				end
			end
		end
		waiting = left
		if #waiting == 0 then break end
	end

	-- when each goes: nearest to the hits first, higher first; the bottom row late, what carries later, the last row last
	local key = table.create(n, 0)
	local noise, last, tallest = cubes.Noise, cubes.Last, cubes.Tallest
	for k = 1, count do
		local i = seq[k]
		local y = cubes[i].Y
		local v = far[i] * C.Spread + (tallest - y) * C.RowStep + noise[i] * C.Ragged
		if cubes[i].Role == "Roof" then v -= C.RoofEarly end
		if y == 0 then v += C.BaseLate end
		if deck and deck[i] then v += C.CarryLate end
		if last[i] or (posts and posts[i]) then v += C.LastLate end
		key[i] = v
	end
	for k = count, 1, -1 do -- nothing goes before what rests on it (whatever rests on a cube comes after it in seq)
		local i = seq[k]
		local j = rests[i]
		if j ~= 0 and key[j] < key[i] + 0.02 then key[j] = key[i] + 0.02 end
	end
	local sorted = table.create(count)
	local lastCount = 0
	for k = 1, count do
		local i = seq[k]
		sorted[k] = floor(key[i] * 100 + 0.5) * 4096 + i
		if last[i] or (posts and posts[i]) then lastCount += 1 end
	end
	table.sort(sorted)
	local order = table.create(count)
	for k = 1, count do order[k] = sorted[k] % 4096 end
	-- a cube with nothing to rest on any more (it shouldn't happen) goes first
	for _, i in ipairs(waiting) do table.insert(order, 1, i) end
	order.Last, order.Rests, order.Reach = lastCount, rests, reach
	return order
end

-- The order a part's cubes are laid in: row by row from the ground, each after what it rests on, sweeping along the row.
local function riseOrder(cubes)
	local whole = CastleParts.Order(cubes)
	local rests, reach = whole.Rests, whole.Reach
	local n = #cubes
	local list = table.create(n)
	for i = 1, n do list[i] = i end
	table.sort(list, function(a, b) -- what a cube rests on is lower, or beside it and less far out
		local ya, yb = cubes[a].Y, cubes[b].Y
		if ya ~= yb then return ya < yb end
		if reach[a] ~= reach[b] then return reach[a] < reach[b] end
		return a < b
	end)
	local R = Data.Rebuild
	local key = table.create(n, 0)
	for _, i in ipairs(list) do
		local c = cubes[i]
		local v = c.Y * R.RowStep + (abs(c.X - cubes.Cells[1] / 2 + 0.5) + abs(c.Z - cubes.Cells[3] / 2 + 0.5)) * R.Sweep
			+ cubes.Noise[i] * R.Ragged
		local j = rests[i]
		if j ~= 0 and v < key[j] + 0.02 then v = key[j] + 0.02 end
		key[i] = v
	end
	table.sort(list, function(a, b)
		if key[a] ~= key[b] then return key[a] < key[b] end
		return a < b
	end)
	return list
end

function CastleParts.Rise(cubes, standing: { [number]: boolean }?)
	if not cubes.RiseOrder then cubes.RiseOrder = riseOrder(cubes) end
	local list = {}
	for _, i in ipairs(cubes.RiseOrder) do
		if not (standing and standing[i]) then list[#list + 1] = i end
	end
	return list
end

-- of n cubes, `last` of which stay until 0 health, how many stand
function CastleParts.Count(n: number, last: number, healthFrac: number): number
	if not (healthFrac > 0) then return 0 end
	if healthFrac >= 1 then return n end
	local f = Data.LastFrac
	if healthFrac <= f or n <= last then return min(n, last) end
	return last + floor((n - last) * (healthFrac - f) / (1 - f) + 1e-6)
end

function CastleParts.Standing(order, healthFrac: number): number
	return CastleParts.Count(#order, order.Last, healthFrac)
end

return CastleParts
