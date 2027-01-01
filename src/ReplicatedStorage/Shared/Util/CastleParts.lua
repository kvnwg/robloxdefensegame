-- CastleParts: the maths of castle parts made of cubes (no Instances; numbers and tuning in Data.CastleParts, what the cubes
-- are laid as in Util.CastleMasonry, which looks make a part in Util.CastleShapes). Which cubes a part has, the sections and stones
-- that draw it, in which order it crumbles, how it builds itself back up. The same shape, style, seed and ways give the same part
-- on every machine. Tests: tools/castle/cube_tests.luau.
--
--   CastleParts.Plan(shape, style, seed, roof, pause?, ways?) -> plan   what a part is put together from, without its single cubes:
--     enough to draw it whole. (Worked out once and shared while anybody has it: don't change it; pause() is called now and
--     then while it works, so a caller can spread it over frames)
--     roof = "Battlements" | "Pointed" | "Flat" (nothing on top) or nil (what ways says)
--     ways = how one gets in and out of it and what is beside it: see Util.CastleShapes. CastleParts.Ways(open, hatch, below)
--       makes one for a room of its own ("1,3" = the sides with a doorway in the middle; a ladder up; a hole in the floor)
--     plan.N = how many cubes, plan.Cells = its box
--     plan.Looks = { { Name, Sections = { k }, N = its cubes, Turn, X, Z, Top, Lift } }: what it is put together from, each with
--       meshes of its own. LookAt(plan, l) -> x, y, z in studs, quarter turns: where that mesh goes
--     plan.Sections[k] = { Look, Local, N, Visible, From, To }: what is drawn as one piece (whole stones only): cubes From to To,
--       N of them; Visible = how many of its stones show while the part is whole
--   CastleParts.Cubes(the same) -> cubes   the plan and all of its cubes, for a part that breaks (big: let it go when it is whole)
--     cubes.X, .Y, .Z[i] = cube i's cell (0 = the part's left, bottom, front; an eave goes past it), in the grid of its stone's
--       frame (stone.F, nil = the part's own: see Util.CastleLay); cubes.PX, .PZ[i] = the same cell of the part's own grid
--     cubes.Of[i] = its stone; cubes.At(x, y, z, f?) -> i
--     cubes.Stones[s] = { Role, Shade, Tint, F, X0 .. Z1 = its cells, Hidden = nothing of it shows while the part is whole, Low =
--       a flat stone }: a stone is one box with one colour, so it looks the same as one box, as single cubes and in a mesh. Its
--       cubes are First[s] to First[s + 1] - 1, its section is SectionOf[s]. (Shared by all parts that have it: don't change it)
--     cubes.Sections[k].Stones = { s }
--     cubes.Covers[i] = the hidden stones that show once cube i is gone, or false
--   CastleParts.CubeFrame(cubes, i) -> x, y, z, sx, sy, sz, yaw? in studs in the part's space (middle of its box, front = -Z; yaw =
--     turned by CFrame.Angles(0, yaw, 0) about its own middle, nil = not)
--   CastleParts.StoneFrame(cubes, s, box?) -> the same for a stone, or for a box { x0, y0, z0, x1, y1, z1 } of its cells
--   CastleParts.StoneBoxes(cubes, s, standing) -> boxes of cells that cover what stands of the stone ({} = nothing)
--   CastleParts.Core(cubes, k, standing?) -> { { x, y, z, sx, sy, sz, [9] = yaw } }: section k's dark mortar behind the joints
--   CastleParts.Mesh(plan, look, section?) -> solid, glow: the boxes { x, y, z, sx, sy, sz, Color3, [9] = yaw } a mesh of that look
--     (or only of its section of that number) is merged from, in studs from the look's own corner
--     CastleParts.Print(plan, look, pause?) -> a number that changes when they change
--     CastleParts.Remains(cubes, sections, standing, shown, only?, pause?) -> the same of what is left of a broken look
--   CastleParts.Plain(cubes, k, standing?, shown?, only?) -> the same as few boxes as possible, one per role: when nothing can be
--     merged (only = just the hidden stones in shown, that a break beside them laid open)
--     CastleParts.Rough(plan, look) -> the same for a whole look, in studs from the look's own corner
--   CastleParts.Order(cubes, hits, carried, standing?, pause?) -> order: the order the standing cubes go in, first to go first,
--     so that nothing ever floats (see Supports). order.Last = how many of the last ones stay until 0 health
--     hits = { Vector3 } and carried = { { Min, Max } } (the boxes of what stands on it or hangs on its sides), in studs
--   CastleParts.Standing(order, healthFrac) -> how many cubes stand (0 only at 0 health)
--   CastleParts.Stay(cubes, carried) -> order.Last without working out an order
--   CastleParts.Count(n, last, healthFrac) -> the same from the numbers alone (all cubes, those that stay to the end)
--   CastleParts.Rise(cubes, standing, pause?) -> the cubes that are missing, in the order they fly back in: from the ground
--     up. (Worked out once per part; then cubes.Stay = how many stay until 0 health when nothing stands on it)
--   CastleParts.Supports(cubes, i, standing) -> what cube i may rest on (for tests; the rule is written there)
--   CastleParts.Within(cubes, cf, size, list) -> list with the cubes in that box added (what furniture against a round wall hangs on)
--   CastleParts.Color(style, role, shade, tint) -> Color3
--   CastleParts.Inside(shape, style?, seed?, ways?) -> what a part is like inside, in studs, nil for one that has no inside:
--     { Shape, Size, Wall, WallZ, Floor, Ground, Window, Beams, HatchAt, Round, Ends, Keep, Hooks } and with its ways { Openings, Flat,
--     Hatches, Cross }: Util.CastleFurniture says what each is
local Data = require(script.Parent.Parent:WaitForChild("Data"):WaitForChild("CastleParts"))
local Lay = require(script.Parent:WaitForChild("CastleLay"))
local Shapes = require(script.Parent:WaitForChild("CastleShapes"))
local Masonry = require(script.Parent:WaitForChild("CastleMasonry"))

local CastleParts = {}

local floor, min, max, abs, sqrt = math.floor, math.min, math.max, math.abs, math.sqrt
local CUBE, ROWS = Data.Cube, Data.Build.Rows
local keyOf, PER = Lay.Key, Lay.PerFrame
local KX, KY, KZ = 1, 64, 64 * 64 -- one cell on, up, back in a key
local STEP = { -KX, KX, -KY, KY, -KZ, KZ } -- the six ways, in the order of CastleLay.Ways' bits
local WAY = { 1, 2, 4, 8, 16, 32 }
local MOST = 8192 -- cubes a part may have (a round tower with a roof: about 5,000)
local AWAY = Lay.Away

local function has(set: number, way: number): boolean
	return set // way % 2 == 1
end

---------------------------------------------------------------- one look: its stones, how far each lies back, its sections
local ANY = {} -- what stands for a stone of another look
local function finish(lay, name: string, pause)
	local at, stones, plan, top, frames = lay.At, lay.Stones, lay.Plan, lay.Top == true, lay.Frames
	local groups, list = {}, {}
	local joint = Data.Groove / 2
	local Hung = Data.Hung
	local cubes = 0

	for id, st in ipairs(stones) do
		if pause and id % 60 == 0 then pause() end
		local x0, y0, z0, x1, y1, z1, f = st.X0, st.Y0, st.Z0, st.X1, st.Y1, st.Z1, st.F or 0
		local off, open = table.create(6, 0), table.create(6, false)
		local covered = true
		local hung = Hung[st.Role]
		local first = keyOf(x0, y0, z0) + f * PER
		local w, h, d = x1 - x0, y1 - y0, z1 - z0
		cubes += (w + 1) * (h + 1) * (d + 1)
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
			local any, every, holds, seam = false, true, false, true
			for p = 0, a do
				for q = 0, b do
					local n = at[base + p * sa + q * sb]
					n = n == AWAY and ANY or n and n > 0 and stones[n] or nil
					-- (a wall looks the same with and without a beam or a ladder on it: they are put up, see Data.Hung)
					if n and (hung or not Hung[n.Role]) then
						any = true
						if n.Low or (n == ANY and f > 0) then every = false end -- (what is beside a turned grid leaves gaps)
						if not Hung[n.Role] then holds = true end
						if n ~= ANY then seam = false end
					else
						every = false
					end
				end
			end
			local ground = way == 3 and y0 == 0
			if not every and not ground then covered = false end
			local back
			if ground then
				back = 0
			elseif hung and holds then
				back = -Data.HungLap
			elseif any and seam and st.Lap and way == 6 then
				back = -st.Lap
			elseif st.Lap then
				open[way] = not any
				back = not any and has(st.Out, WAY[way]) and st.Inset or Data.LapJoint
			elseif any then
				back = hung and Data.LapIn or (seam or Data.NoJoint[st.Role]) and 0 or joint -- (no joint all the way up where two looks meet)
			else
				open[way] = true
				back = has(st.Out, WAY[way]) and st.Inset or hung and Data.LapIn or Data.NoJoint[st.Role] and 0 or Data.Edge
			end
			if way == 3 and top then -- down into what it stands on; a roof's steps only meet at their edges
				if y0 > ROWS then
					-- (also in another colour: "Roof~Red"; not onto a tile right under it: two shades in one plane)
					if not every and (st.Role:match("^Roof") or st.Role:match("^Edge")) then back = -Data.RoofLap end
				elseif x0 >= 0 and z0 >= 0 then -- (an eave hangs in the air)
					back = -Data.TopLap
				end
			end
			off[way] = back
		end
		if top and off[3] < 0 then
			for _, way in ipairs({ 1, 2, 5, 6 }) do if off[way] > 0 or open[way] then off[way] += Data.LapIn end end
		end
		if f > 0 then
			local edge = frames[f].Edge
			if edge then -- where two facets of a round tower meet: cut to fit, and never two tops in one plane
				local a, b, cut = edge(z0)
				cut = cut * CUBE + (top and off[3] < 0 and Data.LapIn or 0)
				if x0 == a then off[1] = cut end
				if x1 == b then off[2] = cut end
				if f % 2 == 0 then for _, way in ipairs({ 3, 4 }) do if open[way] then off[way] += Data.FacetIn end end end
			end
		end
		st.Off, st.Hidden = off, covered and not st.Low and not st.Show
		-- its section
		local gx, gz = 0, 0
		for _, cut in ipairs(plan.X) do if x0 >= cut then gx += 1 end end
		for _, cut in ipairs(plan.Z) do if z0 >= cut then gz += 1 end end
		local gy = max(0, y0 - (top and ROWS or 0)) // plan.Rows
		local key = gx + 8 * (gz + 8 * (gy + 16 * f))
		local g = groups[key]
		if not g then
			g = { Key = key, Stones = {}, N = 0, Visible = 0 }
			groups[key] = g
			table.insert(list, g)
		end
		g.N += (w + 1) * (h + 1) * (d + 1)
		if not st.Hidden then g.Visible += 1 end
		table.insert(g.Stones, id)
	end
	table.sort(list, function(a, b) return a.Key < b.Key end)
	return { Name = name, Lay = lay, Sections = list, Top = top, N = cubes, Placed = setmetatable({}, { __mode = "v" }) }
end

local pieces = {} -- [name] = a finished look
local function piece(name: string, lay, pause)
	local p = pieces[name]
	if not p then
		if pause then pause() end
		local laid = lay(pause)
		if pause then pause() end
		p = finish(laid, name, pause)
		pieces[name] = pieces[name] or p -- (another caller may have been faster while this one paused)
		p = pieces[name]
	end
	return p
end

-- A quarter turn takes the front to the right side, and the ways like this
local TURN = { 5, 6, 3, 4, 2, 1 }
local function turnedWays(st, turn: number)
	local off, out = st.Off, st.Out
	for _ = 1, turn do
		local o, set = table.create(6, 0), 0
		for way = 1, 6 do
			o[TURN[way]] = off[way]
			if has(out, WAY[way]) then set += WAY[TURN[way]] end
		end
		off, out = o, set
	end
	return off, out
end

-- The stones of a look in their place in a part; shared by all the parts that have it there: don't change them
local function placed(p, look)
	local name = look.Turn .. "," .. look.X .. "," .. look.Z
	local list = p.Placed[name]
	if not list then
		list = {}
		for id, st in ipairs(p.Lay.Stones) do
			local new = {
				Role = st.Role, Shade = st.Shade, Tint = st.Tint, Inset = st.Inset, Low = st.Low, Hidden = st.Hidden,
				Hang = st.Hang, Lap = st.Lap, Y0 = st.Y0, Y1 = st.Y1, Top = p.Top, Hung = Data.Hung[st.Role],
			}
			if st.F then -- (a turned grid keeps its cells: it is another one)
				new.F, new.Off, new.Out = Shapes.TurnedFrame(st.F, look.Turn), st.Off, st.Out
				new.X0, new.Z0, new.X1, new.Z1 = st.X0, st.Z0, st.X1, st.Z1
			else
				new.Off, new.Out = turnedWays(st, look.Turn)
				local ax, az = Shapes.Place(look, st.X0, st.Z0)
				local bx, bz = Shapes.Place(look, st.X1 + 1, st.Z1 + 1)
				new.X0, new.X1, new.Z0, new.Z1 = min(ax, bx), max(ax, bx) - 1, min(az, bz), max(az, bz) - 1
			end
			list[id] = new
		end
		p.Placed[name] = list
	end
	return list
end

---------------------------------------------------------------- a whole part
local function planOf(shape: string, styleName: string, variant: number, entries, pause)
	local plan = {
		Shape = shape, Style = styleName, Variant = variant, Cells = Data.Build.Shapes[shape].Cells, Frames = Shapes.Frames(shape),
		Looks = {}, Sections = {}, N = 0,
	}
	for l, e in ipairs(entries) do
		local p = piece(e.Name, e.Lay, pause)
		local look = { Name = p.Name, Sections = {}, N = p.N, Turn = e.Turn, X = e.X, Z = e.Z, Top = p.Top, Lift = e.Lift, Piece = p }
		plan.Looks[l] = look
		for localIndex, g in ipairs(p.Sections) do
			table.insert(plan.Sections, { Look = l, Local = localIndex, N = g.N, Visible = g.Visible, From = plan.N + 1, To = plan.N + g.N })
			table.insert(look.Sections, #plan.Sections)
			plan.N += g.N
		end
	end
	assert(plan.N < MOST, "too many cubes in a part")
	return plan
end

-- the plan and its cubes. away = also the cells where other looks are (Index: AWAY)
local function assemble(plan, away: boolean, pause)
	local cubes = table.clone(plan)
	cubes.Full, cubes.Tallest = true, 0
	cubes.X, cubes.Y, cubes.Z, cubes.Of, cubes.Index = {}, {}, {}, {}, {}
	cubes.Stones, cubes.First, cubes.SectionOf, cubes.Sections = {}, { 1 }, {}, {}
	local X, Y, Z, Of, Index, Stones, First = cubes.X, cubes.Y, cubes.Z, cubes.Of, cubes.Index, cubes.Stones, cubes.First
	local n, s = 0, 0
	for _, look in ipairs(plan.Looks) do
		local p = look.Piece
		local stones = placed(p, look)
		for q, k in ipairs(look.Sections) do
			local section = table.clone(plan.Sections[k])
			section.Stones = {}
			cubes.Sections[k] = section
			for _, id in ipairs(p.Sections[q].Stones) do
				local st = stones[id]
				local base = (st.F or 0) * PER
				s += 1
				Stones[s], cubes.SectionOf[s] = st, k
				table.insert(section.Stones, s)
				for y = st.Y0, st.Y1 do
					for z = st.Z0, st.Z1 do
						for x = st.X0, st.X1 do
							n += 1
							X[n], Y[n], Z[n], Of[n] = x, y, z, s
							Index[keyOf(x, y, z) + base] = n
						end
					end
				end
				First[s + 1] = n + 1
				if st.Y1 > cubes.Tallest then cubes.Tallest = st.Y1 end
			end
			if pause then pause() end
		end
		if away then for key, what in pairs(p.Lay.At) do if what == AWAY then Index[key] = AWAY end end end
	end
	cubes.Over = table.create(n, 0)
	for i = 1, n do
		local j = Index[keyOf(X[i], Y[i], Z[i]) + (Stones[Of[i]].F or 0) * PER + KY] or 0
		cubes.Over[i] = j > 0 and Stones[Of[j]].Hang and 0 or j -- (cloth stands on nothing)
	end
	if pause then pause() end
	return cubes
end

-- which cubes stay until 0 health: a line along the ground as wide as the part, that nobody gets past
local function lastOf(cubes, i: number): boolean
	local S = Data.Build.Shapes[cubes.Shape]
	local st, y = cubes.Stones[cubes.Of[i]], cubes.Y[i]
	local x, z, w, d = cubes.PX[i], cubes.PZ[i], cubes.Cells[1], cubes.Cells[3]
	if S.Body == "Arch" then -- a strip along the middle of the deck (or along the side it hangs from), and the legs it stands on with what is over them
		if y > S.Deck then return false end
		local under = y == S.Deck and cubes.Index[keyOf(cubes.X[i], y - 1, cubes.Z[i])] or i
		if cubes.Looks[cubes.Sections[cubes.SectionOf[cubes.Of[under]]].Look].Name:sub(1, 4) == "Leg_" then return true end
		local row = cubes.Along or d // 2 - 1
		return y == S.Deck and (z == row or z == row + 1)
	end
	if y > 1 then return false end
	if S.Body == "Solid" then return z == d // 2 or z == d // 2 - 1 end
	if S.Body == "Stairs" then return x == w // 2 or x == w // 2 - 1 end
	if S.Body == "Slant" then
		local mid = (S.Band[1] + S.Band[2]) / 2
		return abs(z - x - mid) <= (st.F and 0.9 or 1.1)
	end
	if S.Body == "Round" and st.F then return cubes.Z[i] == 0 end
	local e = S.Body == "Round" and 1 or 0 -- (its flat stretches stand out from the facets: their ends too)
	return x <= e or z <= e or x >= w - 1 - e or z >= d - 1 - e or st.Role == "Grate" or st.Role == "GratePoint"
end

local function build(plan, pause)
	local cubes: any = assemble(plan, false, pause)
	local n, X, Y, Z, Of, Index, Stones = cubes.N, cubes.X, cubes.Y, cubes.Z, cubes.Of, cubes.Index, cubes.Stones
	local frames, S = cubes.Frames, Data.Build.Shapes[cubes.Shape]
	-- where each lies in the part's own grid; those of different grids that are near each other are found by where they lie
	local PX, PZ, near = X, Z, nil :: any
	if frames then
		PX, PZ, near = table.create(n, 0), table.create(n, 0), {}
		local cos, sin = {}, {}
		for f, info in pairs(frames) do cos[f], sin[f] = math.cos(info.Yaw), math.sin(info.Yaw) end
		for i = 1, n do
			if pause and i % 500 == 0 then pause() end
			local x, z, f = X[i], Z[i], Stones[Of[i]].F
			if f then
				local info, a, b = frames[f], x + 0.5, z + 0.5
				x, z = info.X + a * cos[f] + b * sin[f] - 0.5, info.Z - a * sin[f] + b * cos[f] - 0.5
			end
			PX[i], PZ[i] = x, z
			local key = keyOf(floor(x + 0.5), Y[i], floor(z + 0.5))
			local list = near[key]
			if list then list[#list + 1] = i else near[key] = { i } end
		end
	end
	cubes.PX, cubes.PZ = PX, PZ
	local function beside(i: number, y: number, reach: number, list) -- cubes of other grids in row y, not farther than that
		local f = Stones[Of[i]].F
		local x, z = floor(PX[i] + 0.5), floor(PZ[i] + 0.5)
		for a = x - 1, x + 1 do
			for b = z - 1, z + 1 do
				for _, j in ipairs(near[keyOf(a, y, b)] or {}) do
					local dx, dz = PX[j] - PX[i], PZ[j] - PZ[i]
					if Stones[Of[j]].F ~= f and dx * dx + dz * dz <= reach * reach then list[#list + 1] = j end
				end
			end
		end
		return list
	end

	-- links the crumbling needs: what is under and over a cube; what a cube with nothing under it hangs from; a roof's steps
	local Under, Beside, Steps = table.create(n, 0), table.create(n, false), table.create(n, false)
	local Last, Noise, Root = table.create(n, false), table.create(n, 0), table.create(n, false)
	local stoneNoise = {}
	local seed = 17
	for i = 1, #cubes.Shape + #cubes.Style do seed = (seed * 31 + string.byte(cubes.Shape .. cubes.Style, i)) % 1000003 end
	local function noiseAt(a: number, b: number, c: number): number -- 0 to 1, the same everywhere
		local h = (seed + a * 7919 + b * 104729 + c * 15485863) % 2147483647
		h = (h * 16807) % 2147483647
		h = (h * 16807) % 2147483647
		return h / 2147483647
	end
	-- a bridge hangs from the parts beside it (cubes.Holds), or stands on legs
	local holds = cubes.Holds
	local function held(x: number, z: number): boolean
		for _, h in ipairs(holds) do if x >= h[1] and z >= h[2] and x < h[3] and z < h[4] then return true end end
		return false
	end
	for i = 1, n do
		if pause and i % 100 == 0 then pause() end
		local x, y, z, s = X[i], Y[i], Z[i], Of[i]
		local k = keyOf(x, y, z) + (Stones[s].F or 0) * PER
		local hang = Stones[s].Hang
		local u = not hang and Index[k - KY] or 0
		Root[i] = y == 0 or holds ~= nil and held(x, z)
		if u == 0 and y == 1 and Stones[s].Role == "Ladder" then Root[i] = true end -- (over a hatch: it goes on from the one below)
		Under[i] = u
		if u == 0 and not Root[i] then
			local list = {}
			for _, d in ipairs({ KX, -KX, KZ, -KZ }) do
				local j = Index[k + d]
				if j then list[#list + 1] = j end
				if y > ROWS and not hang then -- (the eaves lie on the wall or hang beside those that do)
					local below = Index[k + d - KY]
					if below then
						Steps[i] = Steps[i] or {}
						table.insert(Steps[i] :: any, below)
					end
				end
			end
			if hang then -- (cloth: also from the cloth over and under it)
				for _, d in ipairs({ KY, -KY }) do
					local j = Index[k + d]
					if j then list[#list + 1] = j end
				end
			end
			if near then
				local below = beside(i, y - 1, 1.1, Steps[i] or {})
				if #below > 0 then Steps[i] = below end
				beside(i, y, 1.3, list)
			end
			Beside[i] = list
		end
		-- a stone goes as one, and clumps of stones go together: the edge of a hole looks like broken masonry
		stoneNoise[s] = stoneNoise[s] or noiseAt(s, cubes.Variant, 1)
		Noise[i] = 0.5 * noiseAt(floor(PX[i] / 3), floor(PZ[i] / 3), 7 + y // 3) + 0.42 * stoneNoise[s] + 0.08 * noiseAt(x, y, z + 99)
		Last[i] = lastOf(cubes, i)
	end
	-- the hidden stones a cube covers: they have to be drawn once it is gone
	local Covers = table.create(n, false)
	for s, st in ipairs(Stones) do
		if pause and s % 100 == 0 then pause() end
		if st.Hidden then
			for i = cubes.First[s], cubes.First[s + 1] - 1 do
				local k = keyOf(X[i], Y[i], Z[i]) + (st.F or 0) * PER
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
	cubes.Under, cubes.Beside, cubes.Steps, cubes.Last, cubes.Noise, cubes.Root = Under, Beside, Steps, Last, Noise, Root
	cubes.Reach = S.Reach or Data.Crumble.Reach
	cubes.At = function(x, y, z, f) return Index[keyOf(x, y, z) + (f or 0) * PER] end
	return cubes
end

-- the ways of a room by itself: open = the sides with a doorway in the middle, as a text ("1,3"; "" = none; nil = the front) or as
-- a set; a hatch up and one down in its back right corner, the ladder on the back wall. shape = another one with four sides
function CastleParts.Ways(open: any, hatch: boolean?, below: boolean?, shape: string?)
	local n = Data.Build.Shapes[shape or "Room"].Cells[1]
	local ways = { Doors = {}, Up = {}, Down = {} }
	for side = 1, 4 do
		local on = side == 1
		if type(open) == "table" then on = open[side] == true elseif type(open) == "string" then on = open:find(tostring(side), 1, true) ~= nil end
		if on then table.insert(ways.Doors, { side, (n - Data.Build.Door.Width) // 2 }) end
	end
	local at = n - 2 - Data.Build.Hatch
	if hatch then ways.Up[1] = { at, at, Lean = 3 } end
	if below then ways.Down[1] = { at, at, Lean = 3 } end
	return ways
end

local plans = setmetatable({}, { __mode = "v" }) -- (what no part on this machine has any more may go)
local full = setmetatable({}, { __mode = "v" })
local FRONT, NONE = CastleParts.Ways(nil), {}
local function named(shape: string, style: string?, seed: number?, roof: string?, ways: any)
	local shapeName = Data.Build.Shapes[shape] and shape or "Wall"
	local styleName = style and Data.Styles[style] and style or "Stone"
	local variant = Shapes.Variant(shapeName, seed)
	ways = table.clone(ways or (shapeName == "Room" and FRONT or NONE))
	if roof then
		local body = Data.Build.Shapes[shapeName].Body
		ways.Pointed = roof == "Pointed" and (body == "Hollow" or body == "Round") or nil
		ways.Bare = roof == "Flat" or nil
	end
	local entries = Shapes.Of(shapeName, styleName, variant, ways)
	local names = { shapeName .. variant }
	for n, e in ipairs(entries) do names[n + 1] = e.Name .. "@" .. e.Turn .. "." .. e.X .. "." .. e.Z end
	local holds, along
	if Data.Build.Shapes[shapeName].Body == "Arch" then -- where the parts beside it hold it: cells x0, z0, x1, z1
		local n = Data.Build.Shapes[shapeName].Cells
		local w, d, legs = n[1], n[3], ways.Legs and #ways.Legs > 0
		holds = {}
		for s, list in pairs(ways.Joins or { [2] = { { 0, d } }, [4] = { { 0, d } } }) do
			for _, j in ipairs(list) do
				table.insert(holds, s == 1 and { j[1], 0, j[2], 1 } or s == 3 and { j[1], d - 1, j[2], d } or s == 4 and { 0, j[1], 1, j[2] } or { w - 1, j[1], w, j[2] })
			end
		end
		table.sort(holds, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
		if ways.Joins and not legs and not Shapes.Joined(ways, 4) and not Shapes.Joined(ways, 2) then along = Shapes.Joined(ways, 1) and 0 or d - 2 end
		for _, h in ipairs(holds) do table.insert(names, table.concat(h, ".")) end
	end
	return table.concat(names, "|"), shapeName, styleName, variant, entries, holds, along
end

function CastleParts.Plan(shape: string, style: string?, seed: number?, roof: string?, pause: (() -> ())?, ways: any)
	local name, shapeName, styleName, variant, entries, holds, along = named(shape, style, seed, roof, ways)
	local plan = plans[name]
	if not plan then
		plan = planOf(shapeName, styleName, variant, entries, pause)
		plan.Key = name
		if holds then plan.Holds, plan.Along = holds, along end
		plans[name] = plans[name] or plan -- (another caller may have been faster while this one paused)
		plan = plans[name]
	end
	return plan
end

function CastleParts.Cubes(shape: string, style: string?, seed: number?, roof: string?, pause: (() -> ())?, ways: any)
	return CastleParts.Fill(CastleParts.Plan(shape, style, seed, roof, pause, ways), pause)
end
-- a plan's cubes
function CastleParts.Fill(plan, pause: (() -> ())?)
	if plan.Full then return plan end
	local cubes = full[plan.Key]
	if not cubes then
		cubes = build(plan, pause)
		cubes.Plan = plan
		full[plan.Key] = full[plan.Key] or cubes
		cubes = full[plan.Key]
	end
	return cubes
end

-- where a look's meshes go: studs from the middle of the part's box, and quarter turns
function CastleParts.LookAt(plan, l: number): (number, number, number, number)
	local look, n = plan.Looks[l], plan.Cells
	return (look.X - n[1] / 2) * CUBE, -n[2] / 2 * CUBE, (look.Z - n[3] / 2) * CUBE, look.Turn
end

-- What Util.CastleFurniture asks for: the inside of a part in studs, from the middle of its box; nil: it has none. Without ways:
-- the plain room, its window, and the hatch in the back right corner (HatchAt). With them (as CastleShapes.Of takes them) also
-- Openings, Flat, Hatches, Cross as they really are
function CastleParts.Inside(shape: string, style: string?, seed: number?, ways: any)
	local S = Data.Build.Shapes[shape]
	if not S or S.Body ~= "Hollow" and S.Body ~= "Round" then return nil end
	local n, round = S.Cells, S.Body == "Round"
	local I = S.Inside or { S.Thick, S.Thick, n[1] - S.Thick, n[3] - S.Thick }
	local function at(cell, axis) return (cell - n[axis] / 2) * CUBE end
	local beams = nil
	if not S.Gate then
		beams = { Down = CUBE }
		for k, z in ipairs(Masonry.Beams[n[3]] or {}) do beams[k] = { at(z, 3), at(z + 1, 3) } end
	end
	local O = round and Masonry.Openings.Slim or Masonry.Openings.Window
	local size = Vector3.new(n[1], n[2], n[3]) * CUBE
	local out = {
		Shape = shape, Size = size, Wall = I[1] * CUBE, WallZ = I[2] * CUBE, Floor = (n[2] - S.Ceiling) * CUBE, Ground = S.Floor * CUBE,
		Window = { Width = O.Width * CUBE, From = (O.From - S.Floor) * CUBE, To = (O.To + 1 - S.Floor) * CUBE }, Beams = beams, Round = round or nil,
	}
	local H = Data.Build.Hatch
	local function hatch(x, z) return { at(x + H / 2, 1), at(z + H / 2, 3), H * CUBE, H * CUBE } end
	if S.Gate then
		-- open at both ends: nothing under the grate (it comes down in the third row of cubes) nor in the arch behind. What hangs
		-- from the ceiling hangs from one of its heavy beams
		out.Ends = { [1] = true, [3] = true }
		out.Keep = { { at(I[1], 1), -size.Y / 2, at(0, 3), at(I[3], 1), size.Y / 2, at(3.3, 3) }, { at(I[1], 1), -size.Y / 2, at(n[3] - 1.2, 3), at(I[3], 1), size.Y / 2, at(n[3], 3) } }
		out.Hooks = {}
		for z = 4, n[3] - 4, 3 do table.insert(out.Hooks, at(z + 0.5, 3)) end
	else
		out.HatchAt = not round and hatch(I[3] - H, I[4] - H) or nil
	end
	if ways then
		local openings, flat = Shapes.Openings(shape, style or "Stone", Shapes.Variant(shape, seed), ways)
		out.Openings, out.Flat, out.Hatches, out.Cross = {}, flat, {}, {}
		for s, o in ipairs(openings) do
			local side = { Doors = {}, Windows = {} }
			for k, e in ipairs(o.Doors) do side.Doors[k] = { e[1] * CUBE, e[2] * CUBE, Walled = e.Walled } end
			for k, e in ipairs(o.Windows) do side.Windows[k] = { e[1] * CUBE, e[2] * CUBE, (e[3] - S.Floor) * CUBE, (e[4] + 1 - S.Floor) * CUBE } end
			out.Openings[s] = side
		end
		local seen = {}
		for _, list in ipairs({ ways.Up or {}, ways.Down or {} }) do
			for _, h in ipairs(list) do
				if not seen[h[1] * 64 + h[2]] then
					seen[h[1] * 64 + h[2]] = true
					table.insert(out.Hatches, hatch(h[1], h[2]))
				end
			end
		end
		for _, c in ipairs(beams and Masonry.CrossBeams(n[1], n[3], ways.Up or {}, round) or {}) do
			table.insert(out.Cross, { at(c[1], 1), at(c[2], 3), at(c[1] + 1, 1), at(c[3] + 1, 3) })
		end
	end
	return out
end

---------------------------------------------------------------- sizes in studs
-- The box of cells x0..x1, y0..y1, z0..z1 of stone st: a side that is the stone's own side lies back as the stone does, the
-- cubes inside a stone touch. So the pieces of a stone always fill exactly its own box. (Along the grid of the stone's frame)
local function frame(cubes, st, x0, y0, z0, x1, y1, z1)
	local n, off = cubes.Cells, st.Off
	local mx, mz = n[1] / 2, n[3] / 2
	if st.F then mx, mz = 0, 0 end -- (from that grid's own corner)
	local ax = (x0 - mx) * CUBE + (x0 == st.X0 and off[1] or 0)
	local bx = (x1 + 1 - mx) * CUBE - (x1 == st.X1 and off[2] or 0)
	local ay = (y0 - n[2] / 2) * CUBE + (y0 == st.Y0 and off[3] or 0)
	local by = (y1 + 1 - n[2] / 2) * CUBE - (y1 == st.Y1 and off[4] or 0)
	local az = (z0 - mz) * CUBE + (z0 == st.Z0 and off[5] or 0)
	local bz = (z1 + 1 - mz) * CUBE - (z1 == st.Z1 and off[6] or 0)
	if st.Low then by = (y0 - n[2] / 2) * CUBE + Data.Low end
	return ax, ay, az, bx, by, bz
end
-- -> its middle and size in the part's space, and how it is turned. f = the frame it was measured in
local function middle(cubes, f: number?, ax, ay, az, bx, by, bz)
	local x, z = (ax + bx) / 2, (az + bz) / 2
	local info = f and cubes.Frames[f]
	if info then
		local c, s, n = math.cos(info.Yaw), math.sin(info.Yaw), cubes.Cells
		x, z = (info.X - n[1] / 2) * CUBE + x * c + z * s, (info.Z - n[3] / 2) * CUBE - x * s + z * c
	end
	return x, (ay + by) / 2, z, bx - ax, by - ay, bz - az, info and info.Yaw or nil
end

function CastleParts.CubeFrame(cubes, i: number)
	local x, y, z, st = cubes.X[i], cubes.Y[i], cubes.Z[i], cubes.Stones[cubes.Of[i]]
	return middle(cubes, st.F, frame(cubes, st, x, y, z, x, y, z))
end

function CastleParts.StoneFrame(cubes, s: number, box)
	local st = cubes.Stones[s]
	if box then return middle(cubes, st.F, frame(cubes, st, box[1], box[2], box[3], box[4], box[5], box[6])) end
	return middle(cubes, st.F, frame(cubes, st, st.X0, st.Y0, st.Z0, st.X1, st.Y1, st.Z1))
end

-- The cubes whose middles lie in a turned box (cf, size in the part's space), into list. For a whole part: hundreds of stones, few
-- of them near
function CastleParts.Within(cubes, cf: CFrame, size: Vector3, list: { number }): { number }
	local at, half = cf.Position, size / 2
	local right, back = cf.RightVector, -cf.LookVector
	local reach = sqrt(half.X * half.X + half.Z * half.Z)
	for s = 1, #cubes.Stones do
		local x, y, z, w, h, d = CastleParts.StoneFrame(cubes, s)
		local dx, dz = x - at.X, z - at.Z
		if abs(y - at.Y) < half.Y + h / 2 and sqrt(dx * dx + dz * dz) < reach + sqrt(w * w + d * d) / 2 then
			for i = cubes.First[s], cubes.First[s + 1] - 1 do
				local cx, cy, cz = CastleParts.CubeFrame(cubes, i)
				dx, dz = cx - at.X, cz - at.Z
				if abs(cy - at.Y) <= half.Y and abs(dx * right.X + dz * right.Z) <= half.X and abs(dx * back.X + dz * back.Z) <= half.Z then table.insert(list, i) end
			end
		end
	end
	return list
end

function CastleParts.StoneBoxes(cubes, s: number, standing: { [number]: boolean })
	local st = cubes.Stones[s]
	local here, first, last = 0, cubes.First[s], cubes.First[s + 1] - 1
	for i = first, last do if standing[i] then here += 1 end end
	if here == 0 then return {} end
	if here == last + 1 - first then return { { st.X0, st.Y0, st.Z0, st.X1, st.Y1, st.Z1 } } end
	local index, used, boxes, base = cubes.Index, {}, {}, (st.F or 0) * PER
	local function open(x, y, z)
		local i = index[keyOf(x, y, z) + base]
		return standing[i] and not used[i]
	end
	for i = first, last do -- (rows from below, then along Z, then X: the first free cube is a box's first corner)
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
			for yy = y, y1 do for zz = z, z1 do for xx = x, x1 do used[index[keyOf(xx, yy, zz) + base]] = true end end end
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
	if st.Out == 0 or st.Top or st.Hung or st.Low or (Data.NoJoint[st.Role] and st.Role ~= "Window") then return 0 end
	if st.Out == WAY[4] and st.Y0 == 0 then return WAY[4] end -- the floor, under the walls too
	local k = keyOf(cubes.X[i], cubes.Y[i], cubes.Z[i]) + (st.F or 0) * PER
	local index, stones, Of = cubes.Index, cubes.Stones, cubes.Of
	local set, count = 0, 0
	for way = 1, 6 do
		if has(st.Out, WAY[way]) then
			local j = index[k + STEP[way]]
			if not j or (j > 0 and (stones[Of[j]].Top or stones[Of[j]].Hung)) then
				set += WAY[way]
				count += 1
			end
		end
	end
	if count == 0 or count > 2 then return 0 end
	if st.Role == "Window" then return 64 + set end
	if set == 3 or set == 12 or set == 48 then return 0 end -- (one cube thick and seen from both sides: a grate's bars)
	if st.Inset > Data.Core.Front - 0.05 or st.Lap then return 0 end -- (brackets: one looks at them from all sides)
	if not has(set, WAY[4]) then -- the walk's rim: its top shows, no mortar
		local up = cubes.Over[i]
		if up == 0 or (up > 0 and stones[Of[up]].Top) then return 0 end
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
	local index, X, Y, Z, Of, Stones = cubes.Index, cubes.X, cubes.Y, cubes.Z, cubes.Of, cubes.Stones
	local used, boxes = {}, {}
	local base = 0
	local function open(x, y, z, g)
		local i = index[keyOf(x, y, z) + base]
		return i ~= nil and not used[i] and group[i] == g
	end
	for _, i in ipairs(list) do
		local g = group[i]
		local f = Stones[Of[i]].F
		base = (f or 0) * PER
		if index[keyOf(X[i], Y[i], Z[i]) + base] ~= i then g = nil end -- (two cubes in one cell: a mistake in a look, never a loop without end)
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
			for yy = y, y1 do for zz = z, z1 do for xx = x, x1 do used[index[keyOf(xx, yy, zz) + base]] = true end end end
			boxes[#boxes + 1] = { x, y, z, x1, y1, z1, Group = g, F = f }
		end
	end
	return boxes
end

local function lookOf(cubes, i: number): number
	return cubes.Sections[cubes.SectionOf[cubes.Of[i]]].Look
end

local NOWHERE = { 0, ROWS, 0 } -- (a turned grid is measured from its own corner)
local function coreOf(cubes, sections: { number }, standing: { [number]: boolean }?)
	local plates, index = platesOf(cubes), cubes.Index
	local own = cubes.Sections[sections[1]].Look -- (all of them are of one look)
	local group, list = {}, {}
	for _, k in ipairs(sections) do
		for i = cubes.Sections[k].From, cubes.Sections[k].To do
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
		local g, f = box.Group, box.F
		local base, m = (f or 0) * PER, f and NOWHERE or n
		local pane = g >= 64
		if pane then g -= 64 end
		local front, back = pane and P.Front or C.Front, pane and P.Back or C.Back
		local lo, hi = {}, {}
		for axis = 1, 3 do
			local a, z = box[axis], box[axis + 3]
			local w0, w1 = axis * 2 - 1, axis * 2
			local function side(way) -- how far in from the cells' edge
				if has(g, WAY[way]) then return way == 4 and C.Top or front end
				if has(g, WAY[way % 2 == 1 and way + 1 or way - 1]) then return (way == 3 and a == 0) and C.Seam or back end
				local seam = false
				-- along the face: on into the next cells where all of that side is built on
				for p = box[1], box[4] do
					for q = box[2], box[5] do
						for r = box[3], box[6] do
							local v = axis == 1 and p or axis == 2 and q or r
							if v == (way == w0 and a or z) then
								local j = index[keyOf(p, q, r) + base + STEP[way]]
								-- (in another look there is always something behind it; beside a turned grid there are gaps)
								if j and (j == AWAY or lookOf(cubes, j) ~= own) then seam = true end
								if not j or (f and j == AWAY) or (j > 0 and ((standing and not standing[j]) or (plates[j] == 0 and lookOf(cubes, j) == own))) then
									return (way == 3 and a == 0) and C.Seam or C.Edge
								end
							end
						end
					end
				end
				return seam and C.Seam or 0
			end
			local from = (axis == 2 and n or m)[axis] / 2
			lo[axis] = (a - from) * CUBE + side(w0)
			hi[axis] = (z + 1 - from) * CUBE - side(w1)
		end
		local x, y, z, sx, sy, sz, yaw = middle(cubes, f, lo[1], lo[2], lo[3], hi[1], hi[2], hi[3])
		result[b] = { x, y, z, sx, sy, sz, [9] = yaw }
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
	local list = Lay.ColorsOf(style, role)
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
-- standing = its cubes that stand, when some of the part are gone: what one looks into there shows all of its depth too.
local function meshFrame(cubes, s: number, standing: { [number]: boolean }?)
	local st = cubes.Stones[s]
	local ax, ay, az, bx, by, bz = frame(cubes, st, st.X0, st.Y0, st.Z0, st.X1, st.Y1, st.Z1)
	local front, gap, n, base = Data.Core.Front, 0.01, st.F and NOWHERE or cubes.Cells, (st.F or 0) * PER
	local plates, index = platesOf(cubes), cubes.Index
	local g = plates[cubes.First[s]]
	local out = table.find(WAY, g)
	if not out then g = 0 end
	local cut = (out == 4 and Data.Core.Top or front) - gap
	for i = cubes.First[s], cubes.First[s + 1] - 1 do
		if g ~= 0 and plates[i] ~= g then g = 0 end
		local key = g ~= 0 and keyOf(cubes.X[i], cubes.Y[i], cubes.Z[i]) + base
		for way = 1, 6 do
			if g ~= 0 and way ~= out and not (way == 3 and st.Y0 == 0) then
				local j = index[key + STEP[way]]
				if not j or j > 0 and (standing and not standing[j] or (way + 1) // 2 ~= (out + 1) // 2 and cubes.Stones[cubes.Of[j]].Off[out] > cut) then g = 0 end
			end
		end
		if g == 0 then break end
	end
	if g == WAY[1] then bx = (st.X0 - n[1] / 2) * CUBE + front - gap
	elseif g == WAY[2] then ax = (st.X1 + 1 - n[1] / 2) * CUBE - front + gap
	elseif g == WAY[4] then ay = (st.Y1 + 1 - cubes.Cells[2] / 2) * CUBE - Data.Core.Top + gap
	elseif g == WAY[5] then bz = (st.Z0 - n[3] / 2) * CUBE + front - gap
	elseif g == WAY[6] then az = (st.Z1 + 1 - n[3] / 2) * CUBE - front + gap end
	return middle(cubes, st.F, ax, ay, az, bx, by, bz)
end

-- the cubes of one look alone, as it was laid: what its meshes are made from
local alone = setmetatable({}, { __mode = "v" })
local lastAlone -- (asked for section by section: the last one is kept)
local function aloneOf(plan, l: number, pause)
	local own = plan.Looks[l]
	local a = alone[own.Name]
	if not a then
		local only = {
			Shape = plan.Shape, Style = plan.Style, Variant = plan.Variant, Cells = { 0, 0, 0 }, Frames = own.Piece.Lay.Frames,
			Looks = { { Name = own.Name, Sections = {}, N = own.N, Turn = 0, X = 0, Z = 0, Top = own.Top, Piece = own.Piece } }, Sections = {}, N = own.N,
		}
		local n = 0
		for k, g in ipairs(own.Piece.Sections) do
			only.Sections[k] = { Look = 1, Local = k, N = g.N, Visible = g.Visible, From = n + 1, To = n + g.N }
			only.Looks[1].Sections[k] = k
			n += g.N
		end
		a = assemble(only, true, pause)
		alone[own.Name] = a
	end
	lastAlone = a
	return a
end

function CastleParts.Mesh(plan, look: number, section: number?, pause: (() -> ())?)
	local a = aloneOf(plan, look, pause)
	local solid, glow = {}, {}
	local sections = section and { section } or a.Looks[1].Sections
	if pause then pause() end
	for _, k in ipairs(sections) do
		for _, s in ipairs(a.Sections[k].Stones) do
			local st = a.Stones[s]
			if not st.Hidden then
				local x, y, z, sx, sy, sz, yaw = meshFrame(a, s)
				table.insert(st.Role == "Window" and glow or solid, { x, y, z, sx, sy, sz, CastleParts.StoneColor(a, s), [9] = yaw })
			end
		end
		if pause then pause() end
	end
	local dark = CastleParts.Color(a.Style, "Core", 1)
	for _, b in ipairs(coreOf(a, sections)) do -- (over the whole look: a joint's mortar runs on through the sections)
		b[7] = dark
		table.insert(solid, b)
	end
	if pause then pause() end
	return solid, glow
end

-- the same for what is left of a look that is broken, or of some of its sections (all of one look), in studs from the middle of the
-- part: every stone as it is drawn by itself. only = just the hidden stones that a break beside them laid open
function CastleParts.Remains(cubes, sections: { number }, standing: { [number]: boolean }, shown: { [number]: boolean }, only: boolean?, pause: (() -> ())?)
	local solid, glow = {}, {}
	for _, k in ipairs(sections) do
		for _, s in ipairs(cubes.Sections[k].Stones) do
			local st = cubes.Stones[s]
			if st.Hidden and shown[s] or not st.Hidden and not only then
				local whole = not st.Hidden
				for i = cubes.First[s], cubes.First[s + 1] - 1 do
					if not standing[i] then whole = false break end
				end
				local list, color = st.Role == "Window" and glow or solid, CastleParts.StoneColor(cubes, s)
				for _, box in ipairs(whole and { false } or CastleParts.StoneBoxes(cubes, s, standing)) do
					local x, y, z, sx, sy, sz, yaw
					if box then
						x, y, z, sx, sy, sz, yaw = CastleParts.StoneFrame(cubes, s, box)
					else
						x, y, z, sx, sy, sz, yaw = meshFrame(cubes, s, standing)
					end
					list[#list + 1] = { x, y, z, sx, sy, sz, color, [9] = yaw }
				end
			end
		end
		if pause then pause() end
	end
	if not only then
		local dark = CastleParts.Color(cubes.Style, "Core", 1)
		for _, b in ipairs(coreOf(cubes, sections, standing)) do
			b[7] = dark
			solid[#solid + 1] = b
		end
		if pause then pause() end
	end
	return solid, glow
end

function CastleParts.Print(plan, look: number, pause: (() -> ())?): number
	local h = 17
	-- (0.371: no number that belongs in here lies right between two steps, so every machine rounds it the same way)
	local function add(v: number) h = (h * 31 + floor(v * 1000 + 0.371)) % 2147483647 end
	local solid, glow = CastleParts.Mesh(plan, look, nil, pause)
	for _, list in ipairs({ solid, glow }) do
		for n, b in ipairs(list) do
			if pause and n % 100 == 1 then pause() end
			for v = 1, 6 do add(b[v]) end
			add(b[9] or 0)
			add(b[7].R) add(b[7].G) add(b[7].B)
		end
	end
	for _, g in ipairs(plan.Looks[look].Piece.Sections) do add(#g.Stones) end
	return h
end

-- One box per role as far as it reaches, in the role's first colour: the last way out, when nothing can be merged, or for a
-- broken section when there is no room for all its stones (then `standing` = its cubes, `shown` = hidden stones that show).
-- k = a section, or a list of them (what they share is one box then)
function CastleParts.Plain(cubes, k: any, standing: { [number]: boolean }?, shown: { [number]: boolean }?, only: boolean?)
	local group, list, sample = {}, {}, {}
	for _, section in ipairs(type(k) == "table" and k or { k }) do
		for _, s in ipairs(cubes.Sections[section].Stones) do
			local st = cubes.Stones[s]
			if not st.Hidden and not only or (st.Hidden and shown and shown[s]) then
				local role = Data.PlainAs[st.Role] or st.Role
				local g = st.Low and role .. "|low" or role
				sample[g] = sample[g] or { st, role }
				for i = cubes.First[s], cubes.First[s + 1] - 1 do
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
		local st, role, f = sample[box.Group][1], sample[box.Group][2], box.F
		local base, m = (f or 0) * PER, f and NOWHERE or n
		local lo, hi = { box[1], box[2], box[3] }, { box[4], box[5], box[6] }
		local function free(way: number): boolean -- it faces that way, and nothing is built on beside any of it
			local axis, faces = (way + 1) // 2, false
			local at = way % 2 == 1 and lo[axis] or hi[axis]
			for x = lo[1], hi[1] do
				for y = lo[2], hi[2] do
					for z = lo[3], hi[3] do
						if (axis == 1 and x or axis == 2 and y or z) == at then
							local key = keyOf(x, y, z) + base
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
			local half = (axis == 2 and n or m)[axis] / 2
			from[axis] = (lo[axis] - half) * CUBE + (axis ~= 2 and inset > 0 and free(axis * 2 - 1) and inset or 0)
			to[axis] = (hi[axis] + 1 - half) * CUBE - (axis ~= 2 and inset > 0 and free(axis * 2) and inset or 0)
		end
		if st.Low then to[2] = from[2] + Data.Low end
		if f and cubes.Frames[f].Edge then -- (cut to the facet)
			local a, z, cut = cubes.Frames[f].Edge(lo[3])
			if lo[1] == a then from[1] = a * CUBE + cut * CUBE end
			if hi[1] == z then to[1] = (z + 1 - cut) * CUBE end
		end
		local x, y, z, sx, sy, sz, yaw = middle(cubes, f, from[1], from[2], from[3], to[1], to[2], to[3])
		result[b] = { x, y, z, sx, sy, sz, CastleParts.Color(cubes.Style, role, 1), role == "Window", yaw }
	end
	return result
end

-- a whole look the same way, from the look's own corner like its meshes (the same list every time: don't change it)
function CastleParts.Rough(plan, l: number)
	local a = aloneOf(plan, l)
	a.Rough = a.Rough or CastleParts.Plain(a, a.Looks[1].Sections)
	return a.Rough
end

---------------------------------------------------------------- crumbling
-- What a cube may rest on, in this order:
--   1. the ground (the bottom row; a bridge: the parts at its ends),
--   2. a standing cube right under it,
--   3. only for cubes with nothing under them in the whole part (ceilings, beams, arches, roofs): a roof's step also rests
--      on the one below it (the cube one down and one across), and all of them on a standing neighbour in their own row, at
--      most Reach cubes from one that rests on 1, 2 or a step (cubes of another grid count when they lie as near).
-- A cube that rests on nothing doesn't stand.
function CastleParts.Supports(cubes, i: number, standing: { [number]: boolean }?)
	local list = {}
	local function add(j, sideways)
		if j ~= 0 and (not standing or standing[j]) then table.insert(list, { j, sideways }) end
	end
	add(cubes.Under[i], false)
	for _, j in ipairs(cubes.Steps[i] or {}) do add(j, false) end
	for _, j in ipairs(cubes.Beside[i] or {}) do add(j, true) end
	return cubes.Root[i], list
end

local C = Data.Crumble

-- the cubes that carry something: deck = the ones it touches, posts = the columns under the ends of the deck
local function carriers(cubes, carried, present)
	local n, index, stones, Of = cubes.Cells, cubes.Index, cubes.Stones, cubes.Of
	local X, Y, Z, PX, PZ = cubes.X, cubes.Y, cubes.Z, cubes.PX, cubes.PZ
	local deck, posts = {}, {}
	local tall, columns = {}, {} -- [key of its lowest cell] = how many rows of it stand from the ground up, without a gap
	for i = 1, cubes.N do
		if Y[i] == 0 and (not present or present[i]) then
			local key, y = keyOf(X[i], 0, Z[i]) + (stones[Of[i]].F or 0) * PER, 0
			while true do
				local j = index[key + y * KY]
				if not j or stones[Of[j]].Low or (present and not present[j]) then break end
				y += 1
			end
			tall[key] = y
			table.insert(columns, { key, PX[i], PZ[i] })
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
			for i = 1, cubes.N do
				if Y[i] == y and (not present or present[i]) then
					local x, z = PX[i], PZ[i]
					if x > x0 - 0.6 and x < x1 + 0.6 and z > z0 - 0.6 and z < z1 + 0.6 then deck[i] = true end
				end
			end
			-- a post under each of its four corners: the standing column nearest to it, and those beside it, PostWidth thick
			for _, p in ipairs({ { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } }) do
				local found, best = nil, nil
				for _, c in ipairs(columns) do
					local d = abs(c[2] - p[1]) + abs(c[3] - p[2])
					if (not best or d < best) and tall[c[1]] > y then found, best = c, d end
				end
				if found then
					local ix, iz = found[2] < n[1] / 2 and 1 or -1, found[3] < n[3] / 2 and 1 or -1
					if found[1] >= PER then iz = 1 end -- (a turned grid goes on inwards)
					for a = 0, C.PostWidth - 1 do
						for b = 0, C.PostWidth - 1 do
							local key = found[1] + a * ix * KX + b * iz * KZ
							if (tall[key] or 0) > y then
								for yy = 0, y do posts[index[key + yy * KY]] = true end
							end
						end
					end
				end
			end
		end
	end
	return deck, posts
end

-- how many cubes stay until 0 health: the last rows, and the posts under what stands on it
function CastleParts.Stay(cubes, carried): number
	local posts, n = nil, 0
	if carried and #carried > 0 then _, posts = carriers(cubes, carried) elseif cubes.Stay then return cubes.Stay end
	for i = 1, cubes.N do if cubes.Last[i] or posts and posts[i] then n += 1 end end
	return n
end

function CastleParts.Order(cubes, hits, carried, standing: { [number]: boolean }?, pause: (() -> ())?)
	local n = cubes.N
	local X, Y, Z = cubes.X, cubes.Y, cubes.Z
	local under, over, beside, steps = cubes.Under, cubes.Over, cubes.Beside, cubes.Steps
	local cells, root = cubes.Cells, cubes.Root
	local PX, PZ = cubes.PX, cubes.PZ
	local most = cubes.Reach
	local deck, posts
	if carried and #carried > 0 then deck, posts = carriers(cubes, carried, standing) end

	-- how far each cube is from the nearest hit, in cubes; height counts less
	local far = table.create(n, 0)
	local vertical = C.HitHeight * C.HitHeight
	for k, h in ipairs(hits or {}) do
		local hx, hy, hz = h.X / CUBE + cells[1] / 2 - 0.5, h.Y / CUBE + cells[2] / 2 - 0.5, h.Z / CUBE + cells[3] / 2 - 0.5
		for i = 1, n do
			local dx, dy, dz = PX[i] - hx, Y[i] - hy, PZ[i] - hz
			local d = dx * dx + dz * dz + dy * dy * vertical
			if k == 1 or d < far[i] then far[i] = d end
		end
	end
	if hits and #hits > 0 then for i = 1, n do far[i] = sqrt(far[i]) end end

	if pause then pause() end
	-- what each cube rests on: a tree with its roots on the ground. A hanging cube rests on the neighbour farthest from
	-- the hits, so a ceiling stays with the walls that still stand
	local rests, reach, seq = table.create(n, 0), table.create(n, -1), table.create(n, 0)
	local count = 0
	local known = not deck and not standing and cubes.Known -- the whole part: who can rest on whom was worked out the first time
	if known then
		seq, count = known.Seq, n
		local out = known.Reach
		for k = 1, n do
			local i = seq[k]
			local best = under[i]
			if best == 0 and not root[i] then
				for _, j in ipairs(steps[i] or {}) do
					if reach[j] >= 0 and (best == 0 or far[j] > far[best]) then best = j end
				end
				if best == 0 then
					local r = out[i]
					for _, j in ipairs(beside[i]) do
						if reach[j] >= 0 and reach[j] < r and (best == 0 or far[j] > far[best]) then best = j end
					end
				end
			end
			rests[i], reach[i] = best, out[i]
		end
	end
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
				local key = keyOf(X[j], Y[j], Z[j]) + (cubes.Stones[cubes.Of[j]].F or 0) * PER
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
	if pause then pause() end
	local waiting = {}
	for i = 1, known and 0 or n do
		if not standing or standing[i] then
			if root[i] then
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
	for i = 1, known and 0 or n do
		if reach[i] < 0 and (not standing or standing[i]) then waiting[#waiting + 1] = Y[i] * MOST + i end
	end
	if pause then pause() end
	table.sort(waiting) -- from the bottom up
	for k, v in ipairs(waiting) do waiting[k] = v % MOST end
	for r = 0, most do
		if pause and r % 2 == 1 then pause() end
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
	if count == n and not deck and not standing and not known then cubes.Known = { Seq = seq, Reach = reach } end

	if pause then pause() end
	-- when each goes: nearest to the hits first, higher first; the floor late, what carries later, the last rows last
	local key = table.create(n, 0)
	local noise, last, tallest, NY = cubes.Noise, cubes.Last, cubes.Tallest, cells[2]
	local lastCount = 0
	for k = 1, count do
		local i = seq[k]
		local y = Y[i]
		local v = far[i] * C.Spread + (tallest - y) * C.RowStep + noise[i] * C.Ragged
		if y >= NY then v -= C.TopEarly end
		if root[i] then v += C.BaseLate end
		if deck and deck[i] then v += C.CarryLate end
		if last[i] or (posts and posts[i]) then
			v += C.LastLate
			lastCount += 1
		end
		key[i] = v
	end
	if pause then pause() end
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
	if pause then pause() end
	table.sort(order)
	for k = 1, count do order[k] = order[k] % MOST end
	-- a cube with nothing to rest on any more (it shouldn't happen) goes first
	for _, i in ipairs(waiting) do table.insert(order, 1, i) end
	order.Last, order.Rests, order.Reach = lastCount, rests, reach
	return order
end

-- The order a part's cubes are laid in: row by row from the ground, each after what it rests on, sweeping along the row.
local function riseOrder(cubes, pause)
	local whole = CastleParts.Order(cubes, nil, nil, nil, pause)
	cubes.Stay = whole.Last
	if pause then pause() end
	local rests, n = whole.Rests, cubes.N
	local X, Y, Z, cells, noise = cubes.PX, cubes.Y, cubes.PZ, cubes.Cells, cubes.Noise
	local list = table.create(n, 0)
	local R = Data.Rebuild
	local key = table.create(n, 0)
	for k = n, 1, -1 do -- (what a cube rests on goes after it, so from the last to the first)
		local i = whole[k]
		local t = Y[i] * R.RowStep + (abs(X[i] - cells[1] / 2 + 0.5) + abs(Z[i] - cells[3] / 2 + 0.5)) * R.Sweep + noise[i] * R.Ragged
		local j = rests[i]
		if j ~= 0 and t < key[j] + 0.02 then t = key[j] + 0.02 end
		key[i] = t
		if pause and k % 1000 == 0 then pause() end
	end
	for i = 1, n do list[i] = floor(key[i] * 100 + 0.5) * MOST + i end
	if pause then pause() end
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
