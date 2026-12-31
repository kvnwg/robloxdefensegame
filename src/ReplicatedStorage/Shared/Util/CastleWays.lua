-- CastleWays: the ways through a castle (user, 2026-12-31: "if i go inside, is there a way to walk through from one part to
-- another"; castle step 1, docs/design-review/castle/BUILD.md part F). Worked out anew from the parts whenever the castle is
-- changed (never in a fight); plain maths, the same on the server, in the build preview and in the tests.
--
--   Of(ix, { Shut = { [Key] = true }?, Open = { [Key] = true }?, Pause = function()? }) -> ways       ix = CastleGraph.Index of the
--       parts at home; a part may have Roof = "Pointed" (no walk on it while nothing stands on it). Pause is called every little
--       while (about 0.5 ms of work): the build screen spreads the work over frames with it
--     ways.List = { way }, ways.ByKey[Key] = way
--       way = { Key, Kind, A, B, Level, Side, At, Shut }      Side = the side of the world of A it goes through, At = the first of
--             its 6 cells along that side (cubes from the map centre); a hatch has X, Z instead (its first cells) and Lean
--       Kind: Door   two rooms side by side (Key "3-7")            Walk   a room onto a wall walk, roof or bridge ("3>5")
--             Foot   a room to the bottom of stairs ("3-9")        Hatch  a ladder from room A up into room B ("3-8")
--             Roof   a ladder from room A onto its own roof ("3^") Out    a door to the outside or into a yard ("3@2": side 2 of
--             the shape). A gate's passage and stairs on the ground are ways out too: End ("3@1"), Steps ("9@1"); never shut.
--       Shut ways are listed, but not open. Out doors are only there where a room has no other way in, or by hand (Open)
--     ways.Cuts[Id]     what CastleGrid.Solids takes for that part: doorways, hatches, gaps in the battlements; each says of
--                       which way it is (Key), and a hatch in the ceiling which of the part's own sides its ladder leans on (Lean)
--     ways.Together(a, b) -> can one walk from node a to node b without going outside? Nodes: "i3" = in part 3, "d3" = on top
--       of it (its largest walkable stretch), or any of ways.Nodes ("i3", "w2:1" a stretch of walk of storey 2, "y1" a yard)
--     ways.Reached(a) -> does one get to node a from outside at all?
--     ways.Nodes = { name }      every room, every stretch of walk, every yard
--   Bars(ways, where, now) -> { [Id] = { bar } }     in a fight: where(id) = nil when that part is broken, else how many storeys
--       it fell; now = CastleGraph.Index of what stands. bar = { Key, Side, From, Pass, Cut? } or { Key, Down = true }: a doorway
--       whose other side is gone (or no longer level with it) is shut with bars; Side and From in the shape's own space, as in
--       Cuts.Doors; Down = a lid on the hatch in the floor. Pass: a player gets through (on the ground, or when nothing else is
--       left); monsters never do. Cut: there is no doorway there yet: the room lost its only way out, and one breaks open
local Shared = script.Parent.Parent
local B = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts")).Build
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local Graph = require(script.Parent:WaitForChild("CastleGraph"))
local key, STEP = Grid.Key, B.Step
local WIDE, HATCH = B.Door.Width, B.Hatch

local CastleWays = {}

local function hollow(S) return S.Body == "Hollow" or S.Body == "Round" end
local function blocks(S) return S.Body ~= "Arch" end -- (a bridge is open underneath: one walks through below it)

---------------------------------------------------------------- PLACES A HATCH FITS

-- the squares of HATCH cells that lie inside a round room, once; inside the others it is a rectangle
local roundFits = {}
for id, S in pairs(B.Shapes) do
	if S.Body == "Round" then
		local set = {}
		for x = 0, S.Cells[1] - HATCH do
			for z = 0, S.Cells[3] - HATCH do
				local all = true
				for i = 0, HATCH - 1 do
					for j = 0, HATCH - 1 do all = all and Grid.Inner(id, x + i, z + j) end
				end
				set[x * 64 + z] = all or nil
			end
		end
		roundFits[id] = set
	end
end

-- the inside of a hollow part in the world (shaft: as far as a ladder may go up in it): x0, z0, x1, z1 (cells)
local function room(part, shaft)
	local S = B.Shapes[part.Shape]
	local I = shaft and S.Shaft or S.Inside or { S.Thick, S.Thick, S.Cells[1] - S.Thick, S.Cells[3] - S.Thick }
	local ax, az = Grid.ToWorld(part, I[1], I[2])
	local bx, bz = Grid.ToWorld(part, I[3], I[4])
	return math.min(ax, bx), math.min(az, bz), math.max(ax, bx), math.max(az, bz)
end

local function fits(part, x, z)
	local set = roundFits[part.Shape]
	if set then return set[(x - part.X * STEP) * 64 + z - part.Z * STEP] == true end
	local x0, z0, x1, z1 = room(part, true)
	return x >= x0 and z >= z0 and x + HATCH <= x1 and z + HATCH <= z1
end

local function overlap(a0, a1, b0, b1) return math.max(0, math.min(a1, b1) - math.max(a0, b0)) end

---------------------------------------------------------------- SIDES

-- the cells along a world side of the part that a doorway may take, or nil
local function doorRange(part, side)
	local S = B.Shapes[part.Shape]
	local own = Grid.LocalSide(side, part.Turn)
	local r = S.Doors and S.Doors[own]
	if not r then return nil end
	local w, d = S.Cells[1], S.Cells[3]
	local function point(a)
		local x, z = a, a
		if own == 1 then z = 0 elseif own == 3 then z = d elseif own == 2 then x = w else x = 0 end
		local wx, wz = Grid.ToWorld(part, x, z)
		return (side == 1 or side == 3) and wx or wz
	end
	local a, b = point(r[1]), point(r[2])
	return math.min(a, b), math.max(a, b)
end

local function isEnd(part, side)
	local S = B.Shapes[part.Shape]
	return S.Ends ~= nil and table.find(S.Ends, Grid.LocalSide(side, part.Turn)) ~= nil
end

-- cells [a, b) along a world side -> the shape's own side and cells
local function toOwn(part, side, a, b)
	local w, d = Grid.Size(part.Shape, part.Turn)
	local x0, z0 = part.X * STEP, part.Z * STEP
	local function own(v)
		local x, z = v, v
		if side == 1 then z = z0 elseif side == 3 then z = z0 + d * STEP elseif side == 2 then x = x0 + w * STEP else x = x0 end
		return Grid.ToLocal(part, x, z)
	end
	local ls = Grid.LocalSide(side, part.Turn)
	local ax, az = own(a)
	local bx, bz = own(b)
	if ls == 1 or ls == 3 then return ls, math.min(ax, bx), math.max(ax, bx) end
	return ls, math.min(az, bz), math.max(az, bz)
end

-- the floor in front of a doorway in the world, inside the part: x0, z0, x1, z1 (cells)
local function landing(part, side, at)
	local x0, z0, x1, z1 = room(part)
	local n = B.Landing
	if side == 1 then return at, z0, at + WIDE, z0 + n end
	if side == 3 then return at, z1 - n, at + WIDE, z1 end
	if side == 4 then return x0, at, x0 + n, at + WIDE end
	return x1 - n, at, x1, at + WIDE
end

-- the first steps of the 2 x 2 block just outside a side, i = its first step along it
local function blockOutside(part, side, i)
	local w, d = Grid.Size(part.Shape, part.Turn)
	if side == 1 then return i, part.Z - 2 end
	if side == 3 then return i, part.Z + d end
	if side == 2 then return part.X + w, i end
	return part.X - 2, i
end

local OPPOSITE = { 3, 4, 1, 2 }

---------------------------------------------------------------- EVERYTHING

function CastleWays.Of(ix, opts)
	opts = opts or {}
	local shut, byHand = opts.Shut or {}, opts.Open or {}
	local pause = opts.Pause or function() end
	local ways = { List = {}, ByKey = {}, Cuts = {}, Nodes = {}, Parts = {} }
	local parts = {}
	for _, p in pairs(ix.Parts) do table.insert(parts, p) end
	table.sort(parts, function(a, b)
		if a.Level ~= b.Level then return a.Level < b.Level end
		return a.Id < b.Id
	end)
	local top = 0
	for _, p in ipairs(parts) do
		top = math.max(top, p.Level + 1)
		ways.Parts[p.Id] = p
		ways.Cuts[p.Id] = { Doors = {}, Up = {}, Down = {}, Rails = {}, Covered = {}, Free = {} }
	end

	-- who can walk where: nodes that are joined have the same root. root counts ways over the grass too, inside doesn't
	local root, inside = {}, {}
	local function find(n, of)
		of = of or root
		while of[n] ~= n do
			of[n] = of[of[n]]
			n = of[n]
		end
		return n
	end
	local function node(n)
		if not root[n] then
			root[n], inside[n] = n, n
			if n ~= "out" then table.insert(ways.Nodes, n) end
		end
		return n
	end
	local function join(a, b, isShut)
		root[find(a)] = find(b)
		if a ~= "out" and b ~= "out" and not isShut then inside[find(a, inside)] = find(b, inside) end
	end
	node("out")

	------------------------------------------------------------ the walks
	-- walk[level][step] = the part one stands on there; stretch[level][block] = the node of that stretch. A block is 2 x 2
	-- steps (4.5 studs square), named by its first step; a stretch is all the blocks one can go through without a door.
	local walk, stretch = {}, {}
	local covered = {} -- [Id] = is anything standing on it?
	local cut = {} -- [level][step]: a slanted wall (or its battlements) cuts off a corner of that step
	for _, p in ipairs(parts) do
		for _, c in ipairs(Grid.Corners(p.Shape, p.Turn)) do
			for level = p.Level, p.Level + 1 do
				cut[level] = cut[level] or {}
				cut[level][key(p.X + c[1], p.Z + c[2])] = true
			end
		end
	end
	for _, p in ipairs(parts) do
		local S = B.Shapes[p.Shape]
		local at = ix.At[p.Level + 1]
		if at then
			for _, c in ipairs((Grid.Mask(p.Shape, p.Turn))) do
				local id = at[key(p.X + c[1], p.Z + c[2])]
				if id then
					covered[p.Id] = true
					if blocks(B.Shapes[ix.Parts[id].Shape]) then
						local lx, lz = Grid.ToLocal(p, (p.X + c[1] + 0.5) * STEP, (p.Z + c[2] + 0.5) * STEP)
						ways.Cuts[p.Id].Covered[key(math.floor(lx / STEP), math.floor(lz / STEP))] = true
					end
				end
			end
		end
		if p.Roof == "Pointed" and hollow(S) and not covered[p.Id] then
			ways.Cuts[p.Id].Pointed = true
		else
			local level = p.Level + 1
			walk[level] = walk[level] or {}
			for _, c in ipairs((Grid.TopMask(p.Shape, p.Turn))) do
				local k = key(p.X + c[1], p.Z + c[2])
				local id = at and at[k]
				if (not id or not blocks(B.Shapes[ix.Parts[id].Shape])) and not (cut[level] and cut[level][k]) then walk[level][k] = p.Id end
			end
		end
	end
	local function flood(free, name, slant, grass)
		-- free(x, z): is this step free? slant(x, z): is it on a slanted wall? -> { [block] = node }
		local of, n = {}, 0
		local function fill(x, z, label)
			local list = { { x, z } }
			of[key(x, z)] = label
			while #list > 0 do
				local b = table.remove(list)
				for dx = -1, 1 do
					for dz = -1, 1 do
						local bx, bz = b[1] + dx, b[2] + dz
						local k = key(bx, bz)
						-- (over a corner only along a slanted wall: anywhere else the battlements stand in the way there)
						if not of[k] and (dx == 0 or dz == 0 or slant(math.max(b[1], bx), math.max(b[2], bz)))
							and free(bx, bz) and free(bx + 1, bz) and free(bx, bz + 1) and free(bx + 1, bz + 1) then
							of[k] = label
							table.insert(list, { bx, bz })
						end
					end
				end
			end
		end
		if grass then fill(grass[1], grass[2], "out") end
		return of, function(x, z)
			if of[key(x, z)] == nil and free(x, z) and free(x + 1, z) and free(x, z + 1) and free(x + 1, z + 1) then
				n += 1
				fill(x, z, node(name .. n))
			end
		end
	end
	for level = 1, top do
		local set = walk[level]
		pause()
		if set then
			local of, start = flood(function(x, z) return set[key(x, z)] ~= nil end, "w" .. level .. ":", function(x, z)
				local id = set[key(x, z)]
				return id ~= nil and B.Shapes[ix.Parts[id].Shape].Body == "Slant"
			end)
			for _, p in ipairs(parts) do
				if p.Level == level - 1 then
					for _, c in ipairs((Grid.TopMask(p.Shape, p.Turn))) do start(p.X + c[1], p.Z + c[2]) end
				end
			end
			stretch[level] = of
		end
	end
	pause()
	-- the ground: the grass around, and the yards that are walled in
	local ground = ix.At[0] or {}
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	for _, p in ipairs(parts) do
		if p.Level == 0 then
			local w, d = Grid.Size(p.Shape, p.Turn)
			x0, z0, x1, z1 = math.min(x0, p.X), math.min(z0, p.Z), math.max(x1, p.X + w), math.max(z1, p.Z + d)
		end
	end
	if x0 < x1 then
		x0, z0, x1, z1 = x0 - 3, z0 - 3, x1 + 3, z1 + 3
		local of, start = flood(function(x, z)
			if x < x0 or z < z0 or x >= x1 or z >= z1 then return false end
			local id = ground[key(x, z)]
			if cut[0] and cut[0][key(x, z)] then return false end
			return id == nil or not blocks(B.Shapes[ix.Parts[id].Shape])
		end, "y", function() return true end, { x0, z0 })
		for x = x0, x1 - 1 do
			for z = z0, z1 - 1 do start(x, z) end
		end
		stretch[0] = of
	end
	pause()
	for _, p in ipairs(parts) do
		if hollow(B.Shapes[p.Shape]) then node("i" .. p.Id) end
	end

	------------------------------------------------------------ doorways
	local doors, hatches = {}, {} -- [Id] = { { side, at } }, { { x, z, up } }: what is in each room, to keep them apart
	for _, p in ipairs(parts) do doors[p.Id], hatches[p.Id] = {}, {} end
	-- the best place for a doorway in side of part a (and in the other side of b, if that is a room) within cells [lo, hi)
	local function doorway(a, side, b, lo, hi)
		local a0, a1 = doorRange(a, side)
		if not a0 then return nil end
		local mids = { (a0 + a1) / 2 }
		lo, hi = math.max(lo, a0), math.min(hi, a1)
		if b then
			local b0, b1 = doorRange(b, OPPOSITE[side])
			if not b0 then return nil end
			lo, hi = math.max(lo, b0), math.min(hi, b1)
			table.insert(mids, (b0 + b1) / 2)
		end
		if hi - lo < WIDE then return nil end
		local best, bestScore
		for at = lo, hi - WIDE do
			local score = 0
			for _, m in ipairs(mids) do score += math.abs(at + WIDE / 2 - m) end
			for i, p in ipairs({ a, b }) do
				local lx0, lz0, lx1, lz1 = landing(p, i == 1 and side or OPPOSITE[side], at)
				for _, h in ipairs(hatches[p.Id]) do
					-- nobody steps through a door into a hole: where a ladder comes up there is no doorway
					if not h[3] and overlap(lx0, lx1, h[1], h[1] + HATCH) * overlap(lz0, lz1, h[2], h[2] + HATCH) > 0 then score = nil break end
				end
				if not score then break end
			end
			if score and (not bestScore or score < bestScore) then best, bestScore = at, score end
		end
		return best
	end
	local function add(way)
		way.Shut = shut[way.Key] == true or nil
		local n = 2
		local base = way.Key
		while ways.ByKey[way.Key] do -- (two doors of one tower onto the two halves of a wall it stands on)
			way.Key = base .. "/" .. n
			way.Shut = shut[way.Key] == true or nil
			n += 1
		end
		ways.ByKey[way.Key] = way
		table.insert(ways.List, way)
		return way
	end

	-- where they will be, as wishes first (nothing is cut yet): { A, B, Side, lo, hi, Kind, Node }
	local wishes = {}
	for _, p in ipairs(parts) do
		local S = B.Shapes[p.Shape]
		if hollow(S) then
			-- rooms beside it, and stairs that start at its side
			for _, t in ipairs(Graph.Touching(ix, p)) do
				local q = ix.Parts[t.Id]
				local Q = B.Shapes[q.Shape]
				local lo, hi = t.From * STEP, (t.From + t.Count) * STEP
				if hollow(Q) and q.Id > p.Id then
					table.insert(wishes, { Kind = "Door", A = p, B = q, Side = t.Side, Lo = lo, Hi = hi, To = "i" .. q.Id, Key = p.Id .. "-" .. q.Id })
				elseif Q.Body == "Stairs" and Grid.LocalSide(OPPOSITE[t.Side], q.Turn) == 1 then
					local a, b = math.min(p.Id, q.Id), math.max(p.Id, q.Id)
					table.insert(wishes, { Kind = "Foot", A = p, B = nil, Stairs = q, Side = t.Side, Lo = lo, Hi = hi, Key = a .. "-" .. b })
				end
			end
			-- walks level with its floor: one doorway for each part whose top one steps out onto (two, if its walk is in two pieces)
			local set, of = walk[p.Level], stretch[p.Level]
			if p.Level > 0 and set and of then
				local had = {}
				for _, side in ipairs({ 1, 3, 2, 4 }) do
					side = Grid.WorldSide(side, p.Turn)
					local alongX, fixed, first, n = Graph.Outside(p, side)
					local face = Grid.Face(p.Shape, p.Turn, side)
					local runNode, runPart, from
					for i = 0, n - 1 do
						local on, by
						if i < n - 1 and face[i] and face[i + 1] then
							local bx, bz = blockOutside(p, side, first + i)
							on = of[key(bx, bz)]
							by = on and set[alongX and key(first + i, fixed) or key(fixed, first + i)]
						end
						if on ~= runNode or by ~= runPart then
							if runNode and not had[runNode .. "|" .. runPart] then
								local w = { Kind = "Walk", A = p, B = nil, On = runPart, Side = side, Lo = from * STEP, Hi = (first + i + 1) * STEP, To = runNode, Key = p.Id .. ">" .. runPart }
								if doorway(p, side, nil, w.Lo, w.Hi) then
									had[runNode .. "|" .. runPart] = true
									table.insert(wishes, w)
								end
							end
							runNode, runPart, from = on, by, first + i
						end
					end
				end
			end
		end
	end
	pause()
	for i, w in ipairs(wishes) do
		if i % 8 == 0 then pause() end
		w.At = doorway(w.A, w.Side, w.B, w.Lo, w.Hi)
		if w.At then
			table.insert(doors[w.A.Id], { w.Side, w.At })
			if w.B then table.insert(doors[w.B.Id], { OPPOSITE[w.Side], w.At }) end
		end
	end

	------------------------------------------------------------ ladders
	-- the best square for a hatch in part p (and in q above it): out of the way of the doorways, against the walls, right
	-- over the ladder from below. ok(x, z) = one more condition
	local function hatch(p, q, ok)
		local ax0, az0, ax1, az1 = room(p)
		if q then
			local bx0, bz0, bx1, bz1 = room(q)
			ax0, az0, ax1, az1 = math.max(ax0, bx0), math.max(az0, bz0), math.min(ax1, bx1), math.min(az1, bz1)
		end
		local best, bestScore
		local px0, pz0, px1, pz1 = room(p)
		local round = B.Shapes[p.Shape].Body == "Round"
		local w, d = Grid.Size(p.Shape, p.Turn)
		local cx, cz = (p.X + w / 2) * STEP, (p.Z + d / 2) * STEP
		for x = ax0, ax1 - HATCH do
			for z = az0, az1 - HATCH do
				if fits(p, x, z) and (not q or fits(q, x, z)) then
					local score = 0
					if round then
						score += math.abs(x + HATCH / 2 - cx) + math.abs(z + HATCH / 2 - cz)
					else
						score += math.min(x - px0, px1 - x - HATCH) + math.min(z - pz0, pz1 - z - HATCH)
						-- the back right corner, where the ladder of a room is drawn, if nothing speaks against it
						local lx, lz = Grid.ToLocal(p, x + HATCH / 2, z + HATCH / 2)
						if lx > B.Shapes[p.Shape].Cells[1] / 2 then score -= 0.5 end
						if lz > B.Shapes[p.Shape].Cells[3] / 2 then score -= 0.6 end
					end
					for i, r in ipairs({ p, q }) do
						for _, o in ipairs(doors[r.Id]) do
							local lx0, lz0, lx1, lz1 = landing(r, o[1], o[2])
							score += 10 * overlap(lx0, lx1, x, x + HATCH) * overlap(lz0, lz1, z, z + HATCH)
						end
						for _, h in ipairs(hatches[r.Id]) do
							if overlap(h[1], h[1] + HATCH, x, x + HATCH) * overlap(h[2], h[2] + HATCH, z, z + HATCH) > 0 then
								-- right over the ladder from below it is one shaft; anything else would cut into it
								if i == 1 and not h[3] and h[1] == x and h[2] == z then score -= 30 else score += 1e4 end
							end
						end
					end
					if score < 5e3 and (not bestScore or score < bestScore) and (not ok or ok(x, z)) then best, bestScore = { x, z }, score end
				end
			end
		end
		return best
	end
	local function lean(p, h)
		-- the wall the ladder stands against: the first side where the room ends right behind it (else a post of its own)
		for _, s in ipairs({ 3, 2, 4, 1 }) do
			local side = Grid.WorldSide(s, p.Turn)
			local x = side == 2 and h[1] + HATCH or side == 4 and h[1] - 1 or h[1] + HATCH / 2
			local z = side == 1 and h[2] - 1 or side == 3 and h[2] + HATCH or h[2] + HATCH / 2
			local lx, lz = Grid.ToLocal(p, x + 0.5, z + 0.5)
			if not Grid.Inner(p.Shape, math.floor(lx), math.floor(lz)) then return side end
		end
		return nil
	end
	local function ownSquare(p, h, way)
		local ax, az = Grid.ToLocal(p, h[1], h[2])
		local bx, bz = Grid.ToLocal(p, h[1] + HATCH, h[2] + HATCH)
		return { math.min(ax, bx), math.min(az, bz), Key = way.Key, Lean = way.Lean and Grid.LocalSide(way.Lean, p.Turn) or nil }
	end
	for _, q in ipairs(parts) do
		if q.Level > 0 and hollow(B.Shapes[q.Shape]) then
			pause()
			local under = {}
			for id, steps in pairs((Graph.Below(ix, q))) do
				local p = ix.Parts[id]
				if hollow(B.Shapes[p.Shape]) then table.insert(under, { p, steps }) end
			end
			table.sort(under, function(a, b)
				if a[2] ~= b[2] then return a[2] > b[2] end
				return a[1].Id < b[1].Id
			end)
			for _, u in ipairs(under) do
				local p = u[1]
				local h = hatch(p, q)
				if h then
					local way = add({ Key = math.min(p.Id, q.Id) .. "-" .. math.max(p.Id, q.Id), Kind = "Hatch", A = p.Id, B = q.Id, Level = p.Level, X = h[1], Z = h[2], Lean = lean(p, h) })
					-- (a shut one keeps its place, so that nothing else moves when it is opened again)
					table.insert(hatches[p.Id], { h[1], h[2], true })
					table.insert(hatches[q.Id], { h[1], h[2], false })
					if not way.Shut then
						table.insert(ways.Cuts[p.Id].Up, ownSquare(p, h, way))
						table.insert(ways.Cuts[q.Id].Down, ownSquare(q, h, way))
						join("i" .. p.Id, "i" .. q.Id)
					end
					break
				end
			end
		end
	end

	------------------------------------------------------------ now the doorways are cut
	local function open(part, side, at, way)
		local own, from = toOwn(part, side, at, at + WIDE)
		if not isEnd(part, side) then table.insert(ways.Cuts[part.Id].Doors, { own, from, Key = way.Key }) end
	end
	for _, p in ipairs(parts) do doors[p.Id] = {} end
	for _, w in ipairs(wishes) do
		local at = w.At and doorway(w.A, w.Side, w.B, w.Lo, w.Hi) -- (once more: the hatches have their places now)
		if at then
			local far = w.B or w.Stairs
			local way = add({ Key = w.Key, Kind = w.Kind, A = w.A.Id, B = far and far.Id or w.On, Level = w.A.Level, Side = w.Side, At = at, To = w.To })
			table.insert(doors[w.A.Id], { w.Side, at })
			if w.B then table.insert(doors[w.B.Id], { OPPOSITE[w.Side], at }) end
			if not way.Shut then
				open(w.A, w.Side, at, way)
				if w.B then open(w.B, OPPOSITE[w.Side], at, way) end
				if w.To then
					join("i" .. w.A.Id, w.To)
				else
					way.Foot = true
				end
			end
		end
	end

	------------------------------------------------------------ stairs, the ends of gates
	local stairs = {} -- [Id] = the node of its landing
	for _, p in ipairs(parts) do
		local S = B.Shapes[p.Shape]
		if S.Body == "Stairs" then
			local c = (Grid.TopMask(p.Shape, p.Turn))
			local lx, lz = math.huge, math.huge
			for _, s in ipairs(c) do lx, lz = math.min(lx, s[1]), math.min(lz, s[2]) end
			local up = stretch[p.Level + 1] and stretch[p.Level + 1][key(p.X + lx, p.Z + lz)]
			local side = Grid.WorldSide(1, p.Turn)
			local bx, bz = blockOutside(p, side, (side == 1 or side == 3) and p.X or p.Z)
			local foot = stretch[p.Level] and stretch[p.Level][key(bx, bz)]
			-- (something built over the steps: no room for a head)
			local at, low = ix.At[p.Level + 1], false
			for _, c in ipairs((Grid.Mask(p.Shape, p.Turn))) do
				local id = at and at[key(p.X + c[1], p.Z + c[2])]
				if id and blocks(B.Shapes[ix.Parts[id].Shape]) then low = true end
			end
			stairs[p.Id] = not low and up or nil
			if up and foot and not low then
				join(up, foot)
				ways.Climbs = ways.Climbs or {}
				table.insert(ways.Climbs, { p.Id, foot, up })
				if p.Level == 0 then
					add({ Key = p.Id .. "@1", Kind = "Steps", A = p.Id, Level = 0, Side = side, At = ((side == 1 or side == 3) and p.X or p.Z) * STEP, To = foot })
				end
			end
		elseif S.Ends then
			for _, own in ipairs(S.Ends) do
				local side = Grid.WorldSide(own, p.Turn)
				local lo, hi = doorRange(p, side)
				for i = math.ceil(lo / STEP), math.floor(hi / STEP) - 2 do
					local bx, bz = blockOutside(p, side, i)
					local to = stretch[0] and stretch[0][key(bx, bz)]
					if to then
						join("i" .. p.Id, to)
						add({ Key = p.Id .. "@" .. own, Kind = "End", A = p.Id, Level = 0, Side = side, At = lo, Wide = hi - lo, To = to })
						break
					end
				end
			end
		end
	end
	for _, way in ipairs(ways.List) do
		if way.Foot and stairs[way.B] then join("i" .. way.A, stairs[way.B]) end
	end

	-- the walk just outside a doorway: x0, z0, x1, z1 (cells of the world; from the wall itself on)
	local function doorstep(way)
		local alongX, fixed = Graph.Outside(ix.Parts[way.A], way.Side)
		local out = way.Side == 1 or way.Side == 4
		local lo, hi = out and fixed * STEP + STEP - B.Unit or fixed * STEP, out and fixed * STEP + STEP or fixed * STEP + B.Unit
		if alongX then return way.At, lo, way.At + WIDE, hi end
		return lo, way.At, hi, way.At + WIDE
	end
	local steps = {} -- [level] = { those }: no ladder comes up there
	for _, way in ipairs(ways.List) do
		if way.Kind == "Walk" then
			steps[way.Level] = steps[way.Level] or {}
			table.insert(steps[way.Level], { doorstep(way) })
		end
	end
	for _, p in ipairs(parts) do
		if B.Shapes[p.Shape].Body == "Stairs" then
			local bx, bz = blockOutside(p, Grid.WorldSide(1, p.Turn), p.Turn % 2 == 0 and p.X or p.Z)
			steps[p.Level] = steps[p.Level] or {}
			table.insert(steps[p.Level], { bx * STEP, bz * STEP, bx * STEP + B.Unit, bz * STEP + B.Unit })
		end
	end

	------------------------------------------------------------ up onto the roof, where nothing else leads there
	for _, p in ipairs(parts) do
		local level = p.Level + 1
		local set, of = walk[level], stretch[level]
		if hollow(B.Shapes[p.Shape]) and set and of then
			pause()
			-- the stretches of its own roof
			local seen = {}
			for _, c in ipairs((Grid.TopMask(p.Shape, p.Turn))) do
				local bx, bz = p.X + c[1], p.Z + c[2]
				local n = of[key(bx, bz)]
				if n and not seen[n] then
					seen[n] = true
					if find(n) ~= find("i" .. p.Id) then
						-- the hatch must leave a way past it: every other block of that stretch still hangs together
						local all = {}
						for k, m in pairs(of) do if m == n then table.insert(all, k) end end
						local h = hatch(p, nil, function(x, z)
							for _, s in ipairs(steps[level] or {}) do
								if overlap(s[1], s[3], x, x + HATCH) * overlap(s[2], s[4], z, z + HATCH) > 0 then return false end
							end
							local sx0, sz0 = math.floor(x / STEP), math.floor(z / STEP)
							local sx1, sz1 = math.floor((x + HATCH - 1) / STEP), math.floor((z + HATCH - 1) / STEP)
							for sx = sx0, sx1 do
								for sz = sz0, sz1 do
									if set[key(sx, sz)] ~= p.Id then return false end
									for back = 0, 3 do -- (nor may it take the floor of another stretch)
										local o = of[key(sx - back % 2, sz - math.floor(back / 2))]
										if o and o ~= n then return false end
									end
								end
							end
							local function free(bx2, bz2)
								local k = key(bx2, bz2)
								return of[k] == n and not (bx2 <= sx1 and bx2 + 1 >= sx0 and bz2 <= sz1 and bz2 + 1 >= sz0)
							end
							local beside, left, some = false, 0, nil
							for _, k in ipairs(all) do
								local kx, kz = math.floor(k / 1024) - 512, k % 1024 - 512
								if free(kx, kz) then
									left += 1
									if kx <= sx1 + 1 and kx + 2 >= sx0 and kz <= sz1 + 1 and kz + 2 >= sz0 and set[k] == p.Id then
										beside, some = true, { kx, kz }
									end
								end
							end
							if not beside or left < 3 then return false end -- (a ledge that small isn't worth a ladder)
							local got, list = { [key(some[1], some[2])] = true }, { some }
							local count = 0
							while #list > 0 do
								local b = table.remove(list)
								count += 1
								for dx = -1, 1 do
									for dz = -1, 1 do
										local k = key(b[1] + dx, b[2] + dz)
										if not got[k] and free(b[1] + dx, b[2] + dz) then
											got[k] = true
											table.insert(list, { b[1] + dx, b[2] + dz })
										end
									end
								end
							end
							return count == left
						end)
						if h then
							local way = add({ Key = p.Id .. "^", Kind = "Roof", A = p.Id, Level = p.Level, X = h[1], Z = h[2], Lean = lean(p, h), To = n })
							table.insert(hatches[p.Id], { h[1], h[2], true })
							if not way.Shut then
								table.insert(ways.Cuts[p.Id].Up, ownSquare(p, h, way))
								join("i" .. p.Id, n)
							end
						end
					end
				end
			end
		end
	end

	------------------------------------------------------------ ways in
	-- side (of the world) of a room on the ground -> the yard or the grass there, and the best place for a door
	local function outside(p, side)
		local _, _, first, n = Graph.Outside(p, side)
		local face = Grid.Face(p.Shape, p.Turn, side)
		local bestAt, bestTo, bestOff
		local lo, hi = doorRange(p, side)
		if not lo or isEnd(p, side) or not stretch[0] then return nil end
		local from, to
		for i = 0, n - 1 do
			local on
			if i < n - 1 and face[i] and face[i + 1] then
				local bx, bz = blockOutside(p, side, first + i)
				on = stretch[0][key(bx, bz)]
			end
			if on ~= to then
				if to then
					local at = doorway(p, side, nil, from * STEP, (first + i + 1) * STEP)
					local off = at and math.abs(at + WIDE / 2 - (lo + hi) / 2)
					if at and (not bestOff or off < bestOff) then bestAt, bestTo, bestOff = at, to, off end
				end
				to, from = on, first + i
			end
		end
		return bestAt, bestTo
	end
	local function doorOut(p, own, side, at, to, asked)
		local way = add({ Key = p.Id .. "@" .. own, Kind = "Out", A = p.Id, Level = 0, Side = side, At = at, To = to, ByHand = asked })
		table.insert(doors[p.Id], { side, at })
		if not way.Shut then open(p, side, at, way) end
		join("i" .. p.Id, to, way.Shut) -- (also when it is shut: no other door is made in its place)
		return way
	end
	local rooms = {}
	for _, p in ipairs(parts) do
		if p.Level == 0 and hollow(B.Shapes[p.Shape]) then table.insert(rooms, p) end
	end
	for _, p in ipairs(rooms) do
		for own = 1, 4 do
			if byHand[p.Id .. "@" .. own] then
				local side = Grid.WorldSide(own, p.Turn)
				local at, to = outside(p, side)
				if at then doorOut(p, own, side, at, to, true) end
			end
		end
	end
	-- whatever has no way out yet gets one: into a yard that has a way out, else to the grass, else into another yard; then
	-- every yard nothing leads into gets a door too. The front of the oldest room first
	while true do
		pause()
		local best, bestScore
		for i, p in ipairs(rooms) do
			local me, out = find("i" .. p.Id), find("out")
			if not B.Shapes[p.Shape].Gate then
				for own = 1, 4 do
					local side = Grid.WorldSide(own, p.Turn)
					if not ways.ByKey[p.Id .. "@" .. own] then
						local at, to = outside(p, side)
						if at and find(to) ~= me then
							local score = (me == out and 3e6 or to == "out" and 1e6 or find(to) == out and 0 or 2e6) + i * 10 + own
							if not bestScore or score < bestScore then best, bestScore = { p, own, side, at, to }, score end
						end
					end
				end
			end
		end
		if not best then break end
		doorOut(best[1], best[2], best[3], best[4], best[5], false)
	end

	------------------------------------------------------------ gaps in the battlements
	-- none stand between two walks one can cross between, nor against the wall of a part that stands beside the walk
	for i, p in ipairs(parts) do
		if i % 4 == 0 then pause() end
		local level = p.Level + 1
		local set, of = walk[level], stretch[level]
		if set and of then
			local at = ix.At[level]
			local w, d = Grid.Size(p.Shape, p.Turn)
			local mine = select(2, Grid.TopMask(p.Shape, p.Turn))
			for side = 1, 4 do
				local alongX = side == 1 or side == 3
				local n, deep = alongX and w or d, alongX and d or w
				local from
				for i = 0, n do
					local gap = false
					if i < n then
						-- the outermost step of this row or column (round and slanted walks don't reach the box everywhere)
						for k = 0, deep - 1 do
							local mx = alongX and i or side == 2 and w - 1 - k or k
							local mz = not alongX and i or side == 3 and d - 1 - k or k
							if mine[key(mx, mz)] then
								local x, z = p.X + mx, p.Z + mz
								local ox = x + (side == 2 and 1 or side == 4 and -1 or 0)
								local oz = z + (side == 3 and 1 or side == 1 and -1 or 0)
								local id = at and at[key(ox, oz)]
								if k == 0 and id and id ~= p.Id and blocks(B.Shapes[ix.Parts[id].Shape]) then
									gap = true
								elseif k == 0 and set[key(ox, oz)] and set[key(ox, oz)] ~= p.Id then
									-- the two blocks that lie across the seam here
									local ax, az = math.min(x, ox), math.min(z, oz)
									for back = -1, 0 do
										local bx, bz = alongX and ax + back or ax, alongX and az or az + back
										if of[key(bx, bz)] then gap = true end
									end
								end
								break
							end
						end
					end
					if gap and not from then
						from = i
					elseif not gap and from then
						local base = (alongX and p.X or p.Z) * STEP
						local own, a, b = toOwn(p, side, base + from * STEP, base + i * STEP)
						local list = ways.Cuts[p.Id].Rails
						list[own] = list[own] or {}
						table.insert(list[own], { a, b })
						from = nil
					end
				end
			end
		end
	end

	pause()
	-- nor in front of a doorway, or where a ladder comes up
	for _, way in ipairs(ways.List) do
		if not way.Shut and (way.Kind == "Walk" or way.Kind == "Roof") then
			local a, b, c, d
			local level = way.Level
			if way.Kind == "Roof" then
				a, b, c, d, level = way.X, way.Z, way.X + HATCH, way.Z + HATCH, level + 1
			else
				a, b, c, d = doorstep(way)
				-- (from the inner face of the wall on: battlements of what the room itself stands on)
				if way.Side == 1 then d += STEP elseif way.Side == 3 then b -= STEP elseif way.Side == 2 then a -= STEP else c += STEP end
			end
			for _, p in ipairs(parts) do
				if p.Level == level - 1 then
					local ax, az = Grid.ToLocal(p, a, b)
					local bx, bz = Grid.ToLocal(p, c, d)
					ax, bx, az, bz = math.min(ax, bx), math.max(ax, bx), math.min(az, bz), math.max(az, bz)
					local size = B.Shapes[p.Shape].Cells
					if bx > 0 and bz > 0 and ax < size[1] and az < size[3] then table.insert(ways.Cuts[p.Id].Free, { ax, az, bx, bz, Key = way.Key }) end
				end
			end
		end
	end

	------------------------------------------------------------ the names of the walks
	local size = {}
	for level, of in pairs(stretch) do
		if level > 0 then
			for k, n in pairs(of) do
				local id = walk[level][k]
				size[id] = size[id] or {}
				size[id][n] = (size[id][n] or 0) + 1
			end
		end
	end
	local topOf = {}
	for id, by in pairs(size) do
		local best
		for n, c in pairs(by) do
			if not best or c > by[best] or (c == by[best] and n < best) then best = n end
		end
		topOf["d" .. id] = best
	end
	ways.Top = topOf
	ways.Stretch, ways.Walk = stretch, walk
	function ways.Reached(a)
		a = topOf[a] or a
		return root[a] ~= nil and find(a) == find("out")
	end
	function ways.Together(a, b)
		a, b = topOf[a] or a, topOf[b] or b
		return root[a] ~= nil and root[b] ~= nil and find(a, inside) == find(b, inside)
	end
	return ways
end

---------------------------------------------------------------- IN A FIGHT

function CastleWays.Bars(ways, where, now)
	local out, open, passes = {}, {}, {}
	local function level(id) return ways.Parts[id].Level - (where(id) or 0) end
	local function bar(id, way, side, at)
		local own, from = toOwn(ways.Parts[id], side, at, at + WIDE)
		out[id] = out[id] or {}
		-- on the ground they let a player through, as a gate does
		local b = { Key = way.Key, Side = own, From = from, Pass = level(id) == 0 }
		passes[id] = passes[id] or b.Pass
		table.insert(out[id], b)
	end
	for _, way in ipairs(ways.List) do
		if not way.Shut then
			local a, b = where(way.A), way.B and where(way.B)
			if way.B == nil or (a ~= nil and a == b) then
				if a then open[way.A] = true end
				if b then open[way.B] = true end
			elseif way.Kind == "Door" then
				if a then bar(way.A, way, way.Side, way.At) end
				if b then bar(way.B, way, OPPOSITE[way.Side], way.At) end
			elseif way.Kind == "Walk" or way.Kind == "Foot" then
				if a then bar(way.A, way, way.Side, way.At) end
			elseif way.Kind == "Hatch" then
				if a then open[way.A] = true end -- (a hole in a ceiling with nothing over it stays open)
				if b then
					out[way.B] = out[way.B] or {}
					table.insert(out[way.B], { Key = way.Key, Down = true })
				end
			end
		end
	end
	-- nobody gets shut in: with no way left the bars let players through upstairs too, and where there are none a side opens
	for id, list in pairs(out) do
		if not open[id] and not passes[id] then
			local some = false
			for _, b in ipairs(list) do
				if not b.Down then b.Pass, some = true, true end
			end
			local p = ways.Parts[id]
			local S = B.Shapes[p.Shape]
			if not some and S.Doors then
				local here = table.clone(p)
				here.Level = level(id)
				local pick
				for own = 1, 4 do
					local side = Grid.WorldSide(own, p.Turn)
					local alongX, fixed, first, n = Graph.Outside(here, side)
					local free = true
					for i = n / 2 - 1, n / 2 do
						local at = now and now.At[here.Level]
						if at and at[alongX and key(first + i, fixed) or key(fixed, first + i)] then free = false end
					end
					if free then pick = own break end
				end
				pick = pick or 1
				local r = S.Doors[pick]
				table.insert(list, { Key = id .. "!" .. pick, Side = pick, From = math.floor((r[1] + r[2] - WIDE) / 2), Pass = true, Cut = true })
			end
		end
	end
	return out
end

return CastleWays
