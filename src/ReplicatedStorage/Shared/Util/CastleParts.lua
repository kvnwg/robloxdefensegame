-- CastleParts: the maths of castle parts made of cubes (no Instances; numbers and tuning in Data.CastleParts, what the cubes
-- are laid as in Util.CastleMasonry). Which cubes a part has, the sections and stones that draw it, in which order it
-- crumbles, how it builds itself back up. The same shape, style, seed and roof give the same part on every machine.
-- Tests: tools/castle/cube_tests.luau.
--
--   CastleParts.Cubes(shape, style, seed, roof, pause?) -> cubes   (worked out once per look and kept: don't change it;
--     pause() is called now and then while it works, so a caller can spread it over frames)
--     cubes.N = how many; cubes.X, .Y, .Z[i] = cube i's cell (0 = the part's left, bottom, front; a roof's eave goes past it)
--     cubes.Of[i] = its stone; cubes.At(x, y, z) -> i
--     cubes.Stones[s] = { Role, Shade, Tint, X0 .. Z1 = its cells, Cubes = { i }, Section, Hidden = nothing of it shows while
--       the part is whole, Low = a flat stone }: a stone is one box with one colour, so it looks the same as one box, as single
--       cubes and in a mesh
--     cubes.Sections[k] = { Look, Local, Stones = { s }, Cubes = { i }, Visible }: what is drawn as one piece (whole stones
--       only; Visible = how many of them show while the part is whole)
--     cubes.Looks = { { Name, Sections = { k }, N = its cubes } }: the body and what is on top of it, each with meshes of its own
--   CastleParts.CubeFrame(cubes, i) -> x, y, z, sx, sy, sz in studs in the part's space (middle of its box, front = -Z)
--   CastleParts.StoneFrame(cubes, s, box?) -> the same for a stone, or for a box { x0, y0, z0, x1, y1, z1 } of its cells
--   CastleParts.StoneBoxes(cubes, s, standing) -> boxes of cells that cover what stands of the stone ({} = nothing)
--   CastleParts.Core(cubes, k, standing?) -> { { x, y, z, sx, sy, sz } }: section k's dark mortar behind the joints
--   CastleParts.Mesh(cubes, look, k?) -> solid, glow: the boxes { x, y, z, sx, sy, sz, Color3 } a mesh of that look (or only of
--     its section k) is merged from; CastleParts.Print(cubes, look, pause?) -> a number that changes when they change
--   CastleParts.Plain(cubes, k, standing?, shown?) -> the same as few boxes as possible, one per role: when nothing can be merged
--   cubes.Covers[i] = the hidden stones that show once cube i is gone, or false
--   CastleParts.Order(cubes, hits, carried, standing?) -> order: the order the standing cubes go in, first to go first,
--     so that nothing ever floats (see Supports). order.Last = how many of the last ones stay until 0 health
--     hits = { Vector3 } and carried = { { Min, Max } } (the boxes of what stands on it or hangs on its sides), in studs
--   CastleParts.Standing(order, healthFrac) -> how many cubes stand (0 only at 0 health)
--   CastleParts.Count(n, last, healthFrac) -> the same from the numbers alone (all cubes, those that stay to the end)
--   CastleParts.Rise(cubes, standing, pause?) -> the cubes that are missing, in the order they fly back in: from the ground
--     up. (Worked out once per look; then cubes.Stay = how many stay until 0 health when nothing stands on it)
--   CastleParts.Supports(cubes, i, standing) -> what cube i may rest on (for tests; the rule is written there)
--   CastleParts.Color(style, role, shade, tint) -> Color3
--   CastleParts.Inside(shape) -> { Size, Wall, Floor, Ground, Window, Beams } in studs, nil for a solid part: what a room's
--     inside is like. Window = { Width, From, To } (of the glass, above the floor), Beams = { Down, { from Z, to Z }, ... }
local Data = require(script.Parent.Parent:WaitForChild("Data"):WaitForChild("CastleParts"))
local Masonry = require(script.Parent:WaitForChild("CastleMasonry"))

local CastleParts = {}

local floor, min, max, abs, sqrt = math.floor, math.min, math.max, math.abs, math.sqrt
local CUBE = Data.Cube
local keyOf = Masonry.Key
local KX, KY, KZ = 1, 64, 64 * 64 -- one cell on, up, back in a key
local STEP = { -KX, KX, -KY, KY, -KZ, KZ } -- the six ways, in the order of Masonry.Ways' bits
local WAY = { 1, 2, 4, 8, 16, 32 }
local MOST = 4096 -- cubes a part may have

local function has(set: number, way: number): boolean
	return set // way % 2 == 1
end

---------------------------------------------------------------- a body or a top: stones, how far each lies back, sections
-- below = the lay it stands on (a top), nil for a body
local function finish(lay, name: string, shape: string, top: boolean, below, pause)
	local S = Data.Shapes[shape]
	local cells = S.Cells
	local at, stones = lay.At, lay.Stones
	local under = below and below.At
	local ends = not S.Hollow and not top -- a wall's ends are its full length: the next wall joins there
	local plan = Data.Sections[shape .. (top and "Top" or "")]
	local groups, list = {}, {}
	local joint = Data.Groove / 2

	local function stoneAt(k)
		local s = at[k]
		return s and s > 0 and stones[s] or nil
	end
	for id, st in ipairs(stones) do
		if pause and id % 60 == 0 then pause() end
		local x0, y0, z0, x1, y1, z1 = st.X0, st.Y0, st.Z0, st.X1, st.Y1, st.Z1
		local off = table.create(6, 0)
		local covered = true
		local first = keyOf(x0, y0, z0)
		local w, h, d = x1 - x0, y1 - y0, z1 - z0
		for way = 1, 6 do
			-- the cells beside that side of the stone
			local a, b, sa, sb, base = 0, 0, 0, 0, first + STEP[way]
			if way <= 2 then
				a, b, sa, sb = h, d, KY, KZ
				if way == 2 then base += w * KX end
			elseif way <= 4 then
				a, b, sa, sb = w, d, KX, KZ
				if way == 4 then base += h * KY end
			else
				a, b, sa, sb = w, h, KX, KY
				if way == 6 then base += d * KZ end
			end
			local any, every = false, true
			for p = 0, a do
				for q = 0, b do
					local n = stoneAt(base + p * sa + q * sb)
					if n then
						any = true
						if n.Low then every = false end
					else
						every = false
					end
				end
			end
			local ground = way == 3 and y0 == 0
			if not every and not ground then covered = false end
			local back
			if ground or (ends and ((way == 1 and x0 == 0) or (way == 2 and x1 == cells[1] - 1))) then
				back = 0
			elseif any then
				back = Data.NoJoint[st.Role] and 0 or joint
			elseif has(st.Out, WAY[way]) then
				back = st.Inset
			else
				back = Data.NoJoint[st.Role] and 0 or Data.Edge
			end
			if way == 3 and top then -- down into what it stands on; a roof's steps only meet at their edges
				if y0 > cells[2] then
					if st.Role == "Roof" or st.Role == "RoofEdge" then back = -Data.RoofLap end
				elseif under then
					for p = 0, a do
						for q = 0, b do
							local s = under[base + p * sa + q * sb]
							if s and s > 0 then back = -Data.TopLap end
						end
					end
				end
			end
			off[way] = back
		end
		if off[3] < 0 then
			for _, way in ipairs({ 1, 2, 5, 6 }) do if off[way] > 0 then off[way] += Data.LapIn end end
		end
		st.Off, st.Hidden = off, covered and not st.Low and not st.Show
		-- its section
		local gx, gz = 0, 0
		for _, cut in ipairs(plan.X) do if x0 >= cut then gx += 1 end end
		for _, cut in ipairs(plan.Z) do if z0 >= cut then gz += 1 end end
		local gy = max(0, y0 - (top and cells[2] or 0)) // plan.Rows
		local key = gx + 8 * (gz + 8 * gy)
		local g = groups[key]
		if not g then
			g = { Key = key, Stones = {} }
			groups[key] = g
			table.insert(list, g)
		end
		table.insert(g.Stones, id)
	end
	table.sort(list, function(a, b) return a.Key < b.Key end)
	return { Name = name, Lay = lay, Sections = list, Top = top }
end

local pieces = {} -- [name] = a finished body or top
local function piece(shape, styleName, variant, roof, pause)
	local name = roof and ("%s_%s_%s"):format(shape, styleName, roof) or ("%s_%s_%d"):format(shape, styleName, variant)
	local p = pieces[name]
	if not p then
		local below = roof and piece(shape, styleName, variant, nil, pause)
		if pause then pause() end
		local lay
		if roof then lay = Masonry.Top(shape, styleName, roof) else lay = Masonry.Body(shape, styleName, variant, pause) end
		if pause then pause() end
		p = finish(lay, name, shape, roof ~= nil, below and below.Lay, pause)
		pieces[name] = pieces[name] or p
		p = pieces[name]
	end
	return p
end

---------------------------------------------------------------- the cubes of a whole part
local function build(shape: string, styleName: string, variant: number, roof: string, pause)
	local S = Data.Shapes[shape]
	local cells = S.Cells
	local NX, NY, NZ = cells[1], cells[2], cells[3]
	local body = piece(shape, styleName, variant, nil, pause)
	local looks = { body }
	if roof ~= "Flat" then table.insert(looks, piece(shape, styleName, variant, roof, pause)) end

	local cubes = {
		Shape = shape, Style = styleName, Roof = roof, Hollow = S.Hollow == true, Cells = { NX, NY, NZ }, Tallest = 0,
		X = {}, Y = {}, Z = {}, Of = {}, Stones = {}, Sections = {}, Looks = {}, Index = {}, N = 0,
	}
	local X, Y, Z, Of, Index = cubes.X, cubes.Y, cubes.Z, cubes.Of, cubes.Index
	local n = 0
	for l, p in ipairs(looks) do
		local look = { Name = p.Name, Sections = {}, Top = p.Top, N = 0 }
		cubes.Looks[l] = look
		for localIndex, g in ipairs(p.Sections) do
			local section = { Look = l, Local = localIndex, Stones = {}, Cubes = {}, Visible = 0 }
			table.insert(cubes.Sections, section)
			local k = #cubes.Sections
			table.insert(look.Sections, k)
			for _, id in ipairs(g.Stones) do
				local st = p.Lay.Stones[id]
				local s = #cubes.Stones + 1
				local own = {
					Role = st.Role, Shade = st.Shade, Tint = st.Tint, Inset = st.Inset, Out = st.Out, Low = st.Low, Off = st.Off, Hidden = st.Hidden,
					X0 = st.X0, Y0 = st.Y0, Z0 = st.Z0, X1 = st.X1, Y1 = st.Y1, Z1 = st.Z1, Section = k, Top = p.Top, Cubes = {},
				}
				cubes.Stones[s] = own
				table.insert(section.Stones, s)
				if not own.Hidden then section.Visible += 1 end
				for y = st.Y0, st.Y1 do
					for z = st.Z0, st.Z1 do
						for x = st.X0, st.X1 do
							n += 1
							X[n], Y[n], Z[n], Of[n] = x, y, z, s
							Index[keyOf(x, y, z)] = n
							table.insert(own.Cubes, n)
							table.insert(section.Cubes, n)
							if y > cubes.Tallest then cubes.Tallest = y end
						end
					end
				end
			end
			look.N += #section.Cubes
		end
	end
	assert(n < MOST, "too many cubes in a part")
	cubes.N = n
	if pause then pause() end

	-- links the crumbling needs: what is under and over a cube; what a cube with nothing under it hangs from; a roof's steps
	local Under, Over, Beside, Steps = table.create(n, 0), table.create(n, 0), table.create(n, false), table.create(n, false)
	local Last, Noise = table.create(n, false), table.create(n, 0)
	local stoneNoise = {}
	local seed = 17
	for i = 1, #shape + #styleName do seed = (seed * 31 + string.byte(shape .. styleName, i)) % 1000003 end
	local function noiseAt(a: number, b: number, c: number): number -- 0 to 1, the same everywhere
		local h = (seed + a * 7919 + b * 104729 + c * 15485863) % 2147483647
		h = (h * 16807) % 2147483647
		h = (h * 16807) % 2147483647
		return h / 2147483647
	end
	for i = 1, n do
		if pause and i % 400 == 0 then pause() end
		local x, y, z = X[i], Y[i], Z[i]
		local k = keyOf(x, y, z)
		local u = Index[k - KY] or 0
		Under[i], Over[i] = u, Index[k + KY] or 0
		if u == 0 and y > 0 then
			local list = {}
			for _, d in ipairs({ KX, -KX, KZ, -KZ }) do
				local j = Index[k + d]
				if j then list[#list + 1] = j end
				if y > NY then -- (the eaves lie on the wall or hang beside those that do)
					local below = Index[k + d - KY]
					if below then
						Steps[i] = Steps[i] or {}
						table.insert(Steps[i] :: any, below)
					end
				end
			end
			Beside[i] = list
		end
		local s = Of[i]
		-- a stone goes as one, and clumps of stones go together: the edge of a hole looks like broken masonry
		stoneNoise[s] = stoneNoise[s] or noiseAt(s, variant, 1)
		Noise[i] = 0.5 * noiseAt(x // 3, z // 3, 7 + y // 3) + 0.42 * stoneNoise[s] + 0.08 * noiseAt(x, y, z + 99)
		if y <= 1 then
			if S.Last == "Ring" then
				Last[i] = x == 0 or z == 0 or x == NX - 1 or z == NZ - 1
			else
				Last[i] = z == NZ // 2 or z == NZ // 2 - 1
			end
		end
	end
	-- the hidden stones a cube covers: they have to be drawn once it is gone
	local Covers = table.create(n, false)
	for s, st in ipairs(cubes.Stones) do
		if st.Hidden then
			for _, i in ipairs(st.Cubes) do
				local k = keyOf(X[i], Y[i], Z[i])
				for _, d in ipairs(STEP) do
					local j = Index[k + d]
					if j and Of[j] ~= s then
						local list = Covers[j]
						if not list then Covers[j] = { s } elseif not table.find(list :: any, s) then table.insert(list :: any, s) end
					end
				end
			end
		end
	end
	cubes.Covers = Covers
	cubes.Under, cubes.Over, cubes.Beside, cubes.Steps, cubes.Last, cubes.Noise = Under, Over, Beside, Steps, Last, Noise
	cubes.At = function(x, y, z) return Index[keyOf(x, y, z)] end
	return cubes
end

local cache = {}
function CastleParts.Cubes(shape: string, style: string?, seed: number?, roof: string?, pause: (() -> ())?)
	local shapeName = Data.Shapes[shape] and shape or "Wall"
	local styleName = style and Data.Styles[style] and style or "Stone"
	local roofName = roof and table.find(Data.Roofs, roof) and roof or Data.Roofs[1]
	if roofName == "Pointed" and not Data.Shapes[shapeName].Hollow then roofName = Data.Roofs[1] end
	local variant = floor(abs(tonumber(seed) or 0)) % Data.Variants
	local key = shapeName .. "|" .. styleName .. "|" .. variant .. "|" .. roofName
	local cubes = cache[key]
	if not cubes then
		cubes = build(shapeName, styleName, variant, roofName, pause)
		cache[key] = cache[key] or cubes -- (another caller may have been faster while this one paused)
		cubes = cache[key]
	end
	return cubes
end

function CastleParts.Inside(shape: string)
	local S = Data.Shapes[shape]
	if not S or not S.Hollow then return nil end
	local window = S.Window and { Width = S.Window.Width * CUBE, From = (S.Window.From - 1) * CUBE, To = S.Window.To * CUBE }
	local beams = { Down = CUBE }
	for n, z in ipairs(S.Beams or {}) do beams[n] = { (z - S.Cells[3] / 2) * CUBE, (z + 1 - S.Cells[3] / 2) * CUBE } end
	return {
		Size = Vector3.new(S.Cells[1], S.Cells[2], S.Cells[3]) * CUBE,
		Wall = S.Thick * CUBE, Floor = CUBE, Ground = CUBE, Window = window, Beams = #beams > 0 and beams or nil,
	}
end

---------------------------------------------------------------- sizes in studs
-- The box of cells x0..x1, y0..y1, z0..z1 of stone st: a side that is the stone's own side lies back as the stone does, the
-- cubes inside a stone touch. So the pieces of a stone always fill exactly its own box.
local function frame(cubes, st, x0, y0, z0, x1, y1, z1)
	local n, off = cubes.Cells, st.Off
	local ax = (x0 - n[1] / 2) * CUBE + (x0 == st.X0 and off[1] or 0)
	local bx = (x1 + 1 - n[1] / 2) * CUBE - (x1 == st.X1 and off[2] or 0)
	local ay = (y0 - n[2] / 2) * CUBE + (y0 == st.Y0 and off[3] or 0)
	local by = (y1 + 1 - n[2] / 2) * CUBE - (y1 == st.Y1 and off[4] or 0)
	local az = (z0 - n[3] / 2) * CUBE + (z0 == st.Z0 and off[5] or 0)
	local bz = (z1 + 1 - n[3] / 2) * CUBE - (z1 == st.Z1 and off[6] or 0)
	if st.Low then by = (y0 - n[2] / 2) * CUBE + Data.Low end
	return ax, ay, az, bx, by, bz
end
local function middle(ax, ay, az, bx, by, bz)
	return (ax + bx) / 2, (ay + by) / 2, (az + bz) / 2, bx - ax, by - ay, bz - az
end

function CastleParts.CubeFrame(cubes, i: number)
	local x, y, z = cubes.X[i], cubes.Y[i], cubes.Z[i]
	return middle(frame(cubes, cubes.Stones[cubes.Of[i]], x, y, z, x, y, z))
end

function CastleParts.StoneFrame(cubes, s: number, box)
	local st = cubes.Stones[s]
	if box then return middle(frame(cubes, st, box[1], box[2], box[3], box[4], box[5], box[6])) end
	return middle(frame(cubes, st, st.X0, st.Y0, st.Z0, st.X1, st.Y1, st.Z1))
end

function CastleParts.StoneBoxes(cubes, s: number, standing: { [number]: boolean })
	local st = cubes.Stones[s]
	local here = 0
	for _, i in ipairs(st.Cubes) do if standing[i] then here += 1 end end
	if here == 0 then return {} end
	if here == #st.Cubes then return { { st.X0, st.Y0, st.Z0, st.X1, st.Y1, st.Z1 } } end
	local index, used, boxes = cubes.Index, {}, {}
	local function open(x, y, z)
		local i = index[keyOf(x, y, z)]
		return standing[i] and not used[i]
	end
	for _, i in ipairs(st.Cubes) do -- (rows from below, then along Z, then X: the first free cube is a box's first corner)
		if standing[i] and not used[i] then
			local x, y, z = cubes.X[i], cubes.Y[i], cubes.Z[i]
			local x1, y1, z1 = x, y, z
			while x1 < st.X1 and open(x1 + 1, y, z) do x1 += 1 end
			local function row(yy, zz)
				for xx = x, x1 do if not open(xx, yy, zz) then return false end end
				return true
			end
			while z1 < st.Z1 and row(y, z1 + 1) do z1 += 1 end
			while y1 < st.Y1 do
				local all = true
				for zz = z, z1 do if not row(y1 + 1, zz) then all = false break end end
				if not all then break end
				y1 += 1
			end
			for yy = y, y1 do for zz = z, z1 do for xx = x, x1 do used[index[keyOf(xx, yy, zz)]] = true end end end
			boxes[#boxes + 1] = { x, y, z, x1, y1, z1 }
		end
	end
	return boxes
end

---------------------------------------------------------------- the mortar behind the joints
-- What lies behind the joints in a cell: 0 nothing, 1..32 a plate behind the face that looks that way (two ways at a corner),
-- 64 the dark strips between a window's panes (+ the way they look)
local function plateOf(cubes, i: number): number
	local st = cubes.Stones[cubes.Of[i]]
	if st.Out == 0 or st.Top or st.Low or (Data.NoJoint[st.Role] and st.Role ~= "Window") then return 0 end
	if st.Out == WAY[4] and st.Y0 == 0 then return WAY[4] end -- the floor, under the walls too
	local k = keyOf(cubes.X[i], cubes.Y[i], cubes.Z[i])
	local index, stones, Of = cubes.Index, cubes.Stones, cubes.Of
	local set, count = 0, 0
	for way = 1, 6 do
		if has(st.Out, WAY[way]) then
			local j = index[k + STEP[way]]
			if not j or stones[Of[j]].Top then
				set += WAY[way]
				count += 1
			end
		end
	end
	if count == 0 or count > 2 then return 0 end
	if st.Role == "Window" then return 64 + set end
	if st.Inset > Data.Core.Front - 0.05 then return 0 end
	if not has(set, WAY[4]) then -- the walk's rim: its top shows, no mortar
		local up = cubes.Over[i]
		if up == 0 or stones[Of[up]].Top then return 0 end
	end
	return set
end

local function platesOf(cubes)
	if not cubes.Plates then
		local list = table.create(cubes.N, 0)
		for i = 1, cubes.N do list[i] = plateOf(cubes, i) end
		cubes.Plates = list
	end
	return cubes.Plates
end

-- Boxes of the cells in `list` (cube numbers) that belong together: as far as they reach along X, then Z, then up
local function merge(cubes, list, group)
	local index, X, Y, Z = cubes.Index, cubes.X, cubes.Y, cubes.Z
	local used, boxes = {}, {}
	local function open(x, y, z, g)
		local i = index[keyOf(x, y, z)]
		return i ~= nil and not used[i] and group[i] == g
	end
	for _, i in ipairs(list) do
		local g = group[i]
		while g and not used[i] do -- (the box found first may not reach cube i)
			local x, y, z = X[i], Y[i], Z[i]
			while open(x - 1, y, z, g) do x -= 1 end
			while open(x, y, z - 1, g) do z -= 1 end
			while open(x, y - 1, z, g) do y -= 1 end
			local x1, y1, z1 = x, y, z
			while open(x1 + 1, y, z, g) do x1 += 1 end
			local function row(yy, zz)
				for xx = x, x1 do if not open(xx, yy, zz, g) then return false end end
				return true
			end
			while row(y, z1 + 1) do z1 += 1 end
			local function slab(yy)
				for zz = z, z1 do if not row(yy, zz) then return false end end
				return true
			end
			while slab(y1 + 1) do y1 += 1 end
			for yy = y, y1 do for zz = z, z1 do for xx = x, x1 do used[index[keyOf(xx, yy, zz)]] = true end end end
			boxes[#boxes + 1] = { x, y, z, x1, y1, z1, Group = g }
		end
	end
	return boxes
end

local function coreOf(cubes, sections: { number }, standing: { [number]: boolean }?)
	local plates, index = platesOf(cubes), cubes.Index
	local group, list = {}, {}
	for _, k in ipairs(sections) do
		for _, i in ipairs(cubes.Sections[k].Cubes) do
			if plates[i] ~= 0 and (not standing or standing[i]) then
				group[i] = plates[i]
				list[#list + 1] = i
			end
		end
	end
	if #list == 0 then return {} end
	local n, C, P = cubes.Cells, Data.Core, Data.Pane
	local result = {}
	for b, box in ipairs(merge(cubes, list, group)) do
		local g = box.Group
		local pane = g >= 64
		if pane then g -= 64 end
		local front, back = pane and P.Front or C.Front, pane and P.Back or C.Back
		local lo, hi = {}, {}
		for axis = 1, 3 do
			local a, z = box[axis], box[axis + 3]
			local w0, w1 = axis * 2 - 1, axis * 2
			local function side(way) -- how far in from the cells' edge
				if has(g, WAY[way]) then return way == 4 and C.Top or front end
				if has(g, WAY[way % 2 == 1 and way + 1 or way - 1]) then return (way == 3 and a == 0) and 0 or back end
				-- along the face: on into the next cells where all of that side is built on
				for p = box[1], box[4] do
					for q = box[2], box[5] do
						for r = box[3], box[6] do
							local v = axis == 1 and p or axis == 2 and q or r
							if v == (way == w0 and a or z) then
								local j = index[keyOf(p, q, r) + STEP[way]]
								if not j or (standing and not standing[j]) or plates[j] == 0 then
									return (way == 3 and a == 0) and 0 or C.Edge
								end
							end
						end
					end
				end
				return 0
			end
			lo[axis] = (a - n[axis] / 2) * CUBE + side(w0)
			hi[axis] = (z + 1 - n[axis] / 2) * CUBE - side(w1)
		end
		result[b] = { middle(lo[1], lo[2], lo[3], hi[1], hi[2], hi[3]) }
	end
	return result
end

function CastleParts.Core(cubes, k: number, standing: { [number]: boolean }?)
	return coreOf(cubes, { k }, standing)
end

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
function CastleParts.Color(styleName: string, role: string, shade: number, tint: number?): Color3
	local style = Data.Styles[styleName] or Data.Styles.Stone
	if role == "Core" then return style.Wall[1]:Lerp(BLACK, 1 - Data.Core.Shade) end
	local list = Masonry.ColorsOf(style, role)
	local c = list[(shade - 1) % #list + 1]
	if tint and tint ~= 0 and role ~= "Window" then
		c = c:Lerp(tint > 0 and WHITE or BLACK, abs(tint) * Data.Tint)
	end
	return c
end

function CastleParts.StoneColor(cubes, s: number): Color3
	local st = cubes.Stones[s]
	return CastleParts.Color(cubes.Style, st.Role, st.Shade, st.Tint)
end

---------------------------------------------------------------- what the meshes are merged from
-- A stone with mortar behind it ends just before the mortar: you can't see that, and the two never cut into each other,
-- which would cost triangles. But a stone with a free side or back (beside a door, at the end of a wall, a window's screen) shows all of its depth.
local function meshFrame(cubes, s: number)
	local st = cubes.Stones[s]
	local ax, ay, az, bx, by, bz = frame(cubes, st, st.X0, st.Y0, st.Z0, st.X1, st.Y1, st.Z1)
	local front, gap, n = Data.Core.Front, 0.01, cubes.Cells
	local plates, index = platesOf(cubes), cubes.Index
	local g = plates[st.Cubes[1]]
	local out = table.find(WAY, g)
	if not out then g = 0 end
	local cut = (out == 4 and Data.Core.Top or front) - gap
	for _, i in ipairs(st.Cubes) do
		if g ~= 0 and plates[i] ~= g then g = 0 end
		local key = g ~= 0 and keyOf(cubes.X[i], cubes.Y[i], cubes.Z[i])
		for way = 1, 6 do
			if g ~= 0 and way ~= out and not (way == 3 and st.Y0 == 0) then
				local j = index[key + STEP[way]]
				if not j or (way + 1) // 2 ~= (out + 1) // 2 and cubes.Stones[cubes.Of[j]].Off[out] > cut then g = 0 end
			end
		end
		if g == 0 then break end
	end
	if g == WAY[1] then bx = (st.X0 - n[1] / 2) * CUBE + front - gap
	elseif g == WAY[2] then ax = (st.X1 + 1 - n[1] / 2) * CUBE - front + gap
	elseif g == WAY[4] then ay = (st.Y1 + 1 - n[2] / 2) * CUBE - Data.Core.Top + gap
	elseif g == WAY[5] then bz = (st.Z0 - n[3] / 2) * CUBE + front - gap
	elseif g == WAY[6] then az = (st.Z1 + 1 - n[3] / 2) * CUBE - front + gap end
	return middle(ax, ay, az, bx, by, bz)
end

function CastleParts.Mesh(cubes, look: number, k: number?, pause: (() -> ())?)
	local solid, glow = {}, {}
	local sections = k and { k } or cubes.Looks[look].Sections
	for _, section in ipairs(sections) do
		if pause then pause() end
		for _, s in ipairs(cubes.Sections[section].Stones) do
			local st = cubes.Stones[s]
			if not st.Hidden then
				local x, y, z, sx, sy, sz = meshFrame(cubes, s)
				table.insert(st.Role == "Window" and glow or solid, { x, y, z, sx, sy, sz, CastleParts.StoneColor(cubes, s) })
			end
		end
	end
	local dark = CastleParts.Color(cubes.Style, "Core", 1)
	if pause then pause() end
	for _, b in ipairs(coreOf(cubes, sections)) do -- (over the whole part: a joint's mortar runs on through the sections)
		b[7] = dark
		table.insert(solid, b)
	end
	return solid, glow
end

function CastleParts.Print(cubes, look: number, pause: (() -> ())?): number
	local h = 17
	-- (0.371: no number that belongs in here lies right between two steps, so every machine rounds it the same way)
	local function add(v: number) h = (h * 31 + floor(v * 1000 + 0.371)) % 2147483647 end
	local solid, glow = CastleParts.Mesh(cubes, look, nil, pause)
	for _, list in ipairs({ solid, glow }) do
		for n, b in ipairs(list) do
			if pause and n % 100 == 1 then pause() end
			for v = 1, 6 do add(b[v]) end
			add(b[7].R) add(b[7].G) add(b[7].B)
		end
	end
	for _, k in ipairs(cubes.Looks[look].Sections) do add(#cubes.Sections[k].Stones) end
	return h
end

-- One box per role as far as it reaches, in the role's first colour: the last way out, when nothing can be merged, or for a
-- broken section when there is no room for all its stones (then `standing` = its cubes, `shown` = hidden stones that show).
-- k = a section, or a list of them (what they share is one box then)
function CastleParts.Plain(cubes, k: any, standing: { [number]: boolean }?, shown: { [number]: boolean }?)
	local group, list, sample = {}, {}, {}
	for _, section in ipairs(type(k) == "table" and k or { k }) do
		for _, s in ipairs(cubes.Sections[section].Stones) do
			local st = cubes.Stones[s]
			if not st.Hidden or (shown and shown[s]) then
				local role = Data.PlainAs[st.Role] or st.Role
				local g = st.Low and role .. "|low" or role
				sample[g] = sample[g] or { st, role }
				for _, i in ipairs(st.Cubes) do
					if not standing or standing[i] then
						group[i] = g
						list[#list + 1] = i
					end
				end
			end
		end
	end
	local result = {}
	local n, index = cubes.Cells, cubes.Index
	for b, box in ipairs(merge(cubes, list, group)) do
		local st, role = sample[box.Group][1], sample[box.Group][2]
		local lo, hi = { box[1], box[2], box[3] }, { box[4], box[5], box[6] }
		local function free(way: number): boolean -- it faces that way, and nothing is built on beside any of it
			local axis, faces = (way + 1) // 2, false
			local at = way % 2 == 1 and lo[axis] or hi[axis]
			for x = lo[1], hi[1] do
				for y = lo[2], hi[2] do
					for z = lo[3], hi[3] do
						if (axis == 1 and x or axis == 2 and y or z) == at then
							local key = keyOf(x, y, z)
							if index[key + STEP[way]] then return false end
							faces = faces or has(cubes.Stones[cubes.Of[index[key]]].Out, WAY[way])
						end
					end
				end
			end
			return faces
		end
		local inset = min(st.Inset, 0.4)
		local from, to = {}, {}
		for axis = 1, 3 do
			from[axis] = (lo[axis] - n[axis] / 2) * CUBE + (axis ~= 2 and inset > 0 and free(axis * 2 - 1) and inset or 0)
			to[axis] = (hi[axis] + 1 - n[axis] / 2) * CUBE - (axis ~= 2 and inset > 0 and free(axis * 2) and inset or 0)
		end
		if st.Low then to[2] = from[2] + Data.Low end
		local x, y, z, sx, sy, sz = middle(from[1], from[2], from[3], to[1], to[2], to[3])
		result[b] = { x, y, z, sx, sy, sz, CastleParts.Color(cubes.Style, role, 1), role == "Window" }
	end
	return result
end

---------------------------------------------------------------- crumbling
-- What a cube may rest on, in this order:
--   1. the ground (the bottom row),
--   2. a standing cube right under it,
--   3. only for cubes with nothing under them in the whole part (ceilings, beams, arches, roofs): a roof's step also rests
--      on the one below it (the cube one down and one across), and all of them on a standing neighbour in their own row, at
--      most Reach cubes from one that rests on 1, 2 or a step.
-- A cube that rests on nothing doesn't stand.
function CastleParts.Supports(cubes, i: number, standing: { [number]: boolean }?)
	local list = {}
	local function add(j, sideways)
		if j ~= 0 and (not standing or standing[j]) then table.insert(list, { j, sideways }) end
	end
	add(cubes.Under[i], false)
	for _, j in ipairs(cubes.Steps[i] or {}) do add(j, false) end
	for _, j in ipairs(cubes.Beside[i] or {}) do add(j, true) end
	return cubes.Y[i] == 0, list
end

local C = Data.Crumble

-- the cubes that carry something: deck = the ones it touches, posts = the columns under the ends of the deck
local function carriers(cubes, carried, present)
	local n, index, stones, Of = cubes.Cells, cubes.Index, cubes.Stones, cubes.Of
	local deck, posts = {}, {}
	local tall = {} -- [column] = how many rows of it stand from the ground up, without a gap
	for x = 0, n[1] - 1 do
		for z = 0, n[3] - 1 do
			local y = 0
			while true do
				local j = index[keyOf(x, y, z)]
				if not j or stones[Of[j]].Low or (present and not present[j]) then break end
				y += 1
			end
			tall[x + z * 64] = y
		end
	end
	for _, box in ipairs(carried) do
		-- the cells its box covers (a cube counts when more than a third of a stud of it is covered)
		local lo, hi, slack = box.Min, box.Max, 0.35
		local x0, x1 = floor((lo.X + slack) / CUBE + n[1] / 2), math.ceil((hi.X - slack) / CUBE + n[1] / 2) - 1
		local z0, z1 = floor((lo.Z + slack) / CUBE + n[3] / 2), math.ceil((hi.Z - slack) / CUBE + n[3] / 2) - 1
		local y = floor((lo.Y + slack) / CUBE + n[2] / 2) -- the row its foot is in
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
					if j and (not present or present[j]) then deck[j] = true end
				end
			end
			-- a post under each of its four corners: the standing column nearest to it, and those beside it, PostWidth thick
			for _, p in ipairs({ { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } }) do
				local bx, bz, best
				for x = 0, n[1] - 1 do
					for z = 0, n[3] - 1 do
						local d = abs(x - p[1]) + abs(z - p[2])
						if (not best or d < best) and tall[x + z * 64] > y then bx, bz, best = x, z, d end
					end
				end
				if best then
					local ix, iz = bx < n[1] / 2 and 1 or -1, bz < n[3] / 2 and 1 or -1
					for a = 0, C.PostWidth - 1 do
						for b = 0, C.PostWidth - 1 do
							local x, z = bx + a * ix, bz + b * iz
							if (tall[x + z * 64] or 0) > y then
								for yy = 0, y do posts[index[keyOf(x, yy, z)]] = true end
							end
						end
					end
				end
			end
		end
	end
	return deck, posts
end

function CastleParts.Order(cubes, hits, carried, standing: { [number]: boolean }?)
	local n = cubes.N
	local X, Y, Z = cubes.X, cubes.Y, cubes.Z
	local under, over, beside, steps = cubes.Under, cubes.Over, cubes.Beside, cubes.Steps
	local cells = cubes.Cells
	local deck, posts
	if carried and #carried > 0 then deck, posts = carriers(cubes, carried, standing) end

	-- how far each cube is from the nearest hit, in cubes; height counts less
	local far = table.create(n, 0)
	local vertical = C.HitHeight * C.HitHeight
	for k, h in ipairs(hits or {}) do
		local hx, hy, hz = h.X / CUBE + cells[1] / 2 - 0.5, h.Y / CUBE + cells[2] / 2 - 0.5, h.Z / CUBE + cells[3] / 2 - 0.5
		for i = 1, n do
			local dx, dy, dz = X[i] - hx, Y[i] - hy, Z[i] - hz
			local d = dx * dx + dz * dz + dy * dy * vertical
			if k == 1 or d < far[i] then far[i] = d end
		end
	end
	if hits and #hits > 0 then for i = 1, n do far[i] = sqrt(far[i]) end end

	-- what each cube rests on: a tree with its roots on the ground. A hanging cube rests on the neighbour farthest from
	-- the hits, so a ceiling stays with the walls that still stand
	local rests, reach, seq = table.create(n, 0), table.create(n, -1), table.create(n, 0)
	local count = 0
	if deck then
		for i in pairs(posts) do
			if Y[i] == 0 then
				local j, below = i, 0
				while j ~= 0 and posts[j] do
					rests[j], reach[j] = below, 0
					count += 1
					seq[count] = j
					below, j = j, over[j]
				end
			end
		end
		-- the rest of what carries hangs between the posts, ring by ring
		local front = {}
		for i in pairs(posts) do if deck[i] then front[#front + 1] = i end end
		local index = cubes.Index
		local r = 1
		while #front > 0 do
			local found = {}
			for _, j in ipairs(front) do
				local key = keyOf(X[j], Y[j], Z[j])
				for _, d in ipairs({ KX, -KX, KZ, -KZ }) do
					local i = index[key + d]
					if i and deck[i] and reach[i] < 0 then
						local best = found[i]
						if not best or far[j] > far[best] or (far[j] == far[best] and j < best) then found[i] = j end
					end
				end
			end
			front = {}
			for i in pairs(found) do front[#front + 1] = i end
			table.sort(front)
			for _, i in ipairs(front) do
				rests[i], reach[i] = found[i], r
				count += 1
				seq[count] = i
			end
			r += 1
		end
	end
	local waiting = {}
	for i = 1, n do
		if not standing or standing[i] then
			if Y[i] == 0 then
				if reach[i] < 0 then
					rests[i], reach[i] = 0, 0
					count += 1
					seq[count] = i
				end
				local below, j = i, over[i]
				while j ~= 0 and reach[j] < 0 and (not standing or standing[j]) do
					rests[j], reach[j] = below, 0
					count += 1
					seq[count] = j
					below, j = j, over[j]
				end
			end
		end
	end
	for i = 1, n do
		if reach[i] < 0 and (not standing or standing[i]) then waiting[#waiting + 1] = Y[i] * MOST + i end
	end
	table.sort(waiting) -- from the bottom up
	for k, v in ipairs(waiting) do waiting[k] = v % MOST end
	for r = 0, C.Reach do
		local left = {}
		for _, i in ipairs(waiting) do
			local j = under[i]
			if j ~= 0 and reach[j] >= 0 then
				rests[i], reach[i] = j, deck and deck[j] and 0 or reach[j]
			else
				local best
				for _, k in ipairs(steps[i] or {}) do
					if reach[k] >= 0 and (not best or far[k] > far[best]) then best = k end
				end
				if best then
					rests[i], reach[i] = best, deck and deck[best] and 0 or reach[best]
				elseif r > 0 and beside[i] then
					for _, k in ipairs(beside[i]) do
						if reach[k] >= 0 and (reach[k] < r or (deck and deck[k])) and (not best or far[k] > far[best]) then best = k end
					end
					if best then rests[i], reach[i] = best, r end
				end
			end
			if reach[i] >= 0 then
				count += 1
				seq[count] = i
			else
				left[#left + 1] = i
			end
		end
		waiting = left
		if #waiting == 0 then break end
	end

	-- when each goes: nearest to the hits first, higher first; the floor late, what carries later, the last rows last
	local key = table.create(n, 0)
	local noise, last, tallest, NY = cubes.Noise, cubes.Last, cubes.Tallest, cells[2]
	local lastCount = 0
	for k = 1, count do
		local i = seq[k]
		local y = Y[i]
		local v = far[i] * C.Spread + (tallest - y) * C.RowStep + noise[i] * C.Ragged
		if y >= NY then v -= C.TopEarly end
		if y == 0 then v += C.BaseLate end
		if deck and deck[i] then v += C.CarryLate end
		if last[i] or (posts and posts[i]) then
			v += C.LastLate
			lastCount += 1
		end
		key[i] = v
	end
	for k = count, 1, -1 do -- nothing goes before what rests on it (whatever rests on a cube comes after it in seq)
		local i = seq[k]
		local j = rests[i]
		if j ~= 0 and key[j] < key[i] + 0.02 then key[j] = key[i] + 0.02 end
	end
	local order = table.create(count)
	for k = 1, count do
		local i = seq[k]
		order[k] = floor(key[i] * 100 + 0.5) * MOST + i
	end
	table.sort(order)
	for k = 1, count do order[k] = order[k] % MOST end
	-- a cube with nothing to rest on any more (it shouldn't happen) goes first
	for _, i in ipairs(waiting) do table.insert(order, 1, i) end
	order.Last, order.Rests, order.Reach = lastCount, rests, reach
	return order
end

-- The order a part's cubes are laid in: row by row from the ground, each after what it rests on, sweeping along the row.
local function riseOrder(cubes, pause)
	local whole = CastleParts.Order(cubes)
	cubes.Stay = whole.Last
	if pause then pause() end
	local rests, reach = whole.Rests, whole.Reach
	local n = cubes.N
	local X, Y, Z, cells, noise = cubes.X, cubes.Y, cubes.Z, cubes.Cells, cubes.Noise
	local list = table.create(n, 0)
	for i = 1, n do list[i] = (Y[i] * 64 + max(reach[i], 0)) * MOST + i end -- what a cube rests on is lower, or beside it and less far out
	table.sort(list)
	local R = Data.Rebuild
	local key = table.create(n, 0)
	for _, v in ipairs(list) do
		local i = v % MOST
		local t = Y[i] * R.RowStep + (abs(X[i] - cells[1] / 2 + 0.5) + abs(Z[i] - cells[3] / 2 + 0.5)) * R.Sweep + noise[i] * R.Ragged
		local j = rests[i]
		if j ~= 0 and t < key[j] + 0.02 then t = key[j] + 0.02 end
		key[i] = t
	end
	for i = 1, n do list[i] = floor(key[i] * 100 + 0.5) * MOST + i end
	table.sort(list)
	for i = 1, n do list[i] = list[i] % MOST end
	return list
end

function CastleParts.Rise(cubes, standing: { [number]: boolean }?, pause: (() -> ())?)
	if not cubes.RiseOrder then cubes.RiseOrder = riseOrder(cubes, pause) end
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
