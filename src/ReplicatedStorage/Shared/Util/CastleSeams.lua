-- CastleSeams: what lies round a castle part, for its looks: the ways through it and its battlements as the rules have them
-- (Util.CastleWays), where another part touches it (no window there, a flat end, the arch of a bridge), where a roof has room for
-- its eaves, and doorways walled up by hand. Plain maths, no Instances. The server writes it on the part's model as one short text
-- (attribute "Seams", Services.CastleService), so every client draws the same castle without working it out again.
--
--   Of(ix, ways, id, bars) -> looks  bars = the part's CastleWays.Bars in a fight (a side that is broken open there is a doorway too),
--       ix = CastleGraph.Index of the castle at home, ways = CastleWays.Of(ix, ...). In the shape's own
--       space (cells), for Util.CastleParts: Doors, Up, Down, Rails, Covered, Free, Pointed as in CastleWays' Cuts, and
--         Joins = { [side] = { { a, b } } }     where a part of the same storey touches it
--         Eaves = { [side] = { { a, b } } }     where a pointed roof can reach out over that side (of a round tower: [1] = the
--                                               facets that can, as 0 = the middle of the front .. 15, each { j, j + 1 })
--         Walled = { { side, first cell } }     ways that were shut by hand
--         Legs = { { x, 0 or 1 } }              a bridge that stands on something: a pair of legs from x on (0) or up to x (1)
--         Posts = { { x, z } }                  the legs of a bridge over it, each from that cell on: no battlements there
--         Juts = { [side] = { { a, b, out } } } where the part over it sticks out over that side with nothing under it, `out` cubes
--                                               far: brackets hold it. A round one: also { .., u, d } = its middle, u cells along the
--                                               side and d in from it
--         Guns = { [side] = { { a, b, top } } } where a turret hangs on a side that brackets hold something over, and the row its top
--                                               reaches (only Drawn knows): the brackets keep clear of it
--         Rises = { [side] = { { a, b } } }     where something of a part of the storey below rises before that side: its pointed
--                                               roof, or the two ends of its battlements (no banner hangs there)
--         High = true                           it doesn't stand on the ground
--   Carry(now, id, more) -> text     what stands on it right now (now = CastleGraph's index of what stands): the boxes over it, in studs
--       from the middle of its box, "x0,y0,z0,x1,y1,z1;..", for Util.CastleParts.Order; more = further boxes { x0 .. z1 } (its turrets)
--   Drawn(ix, ways, id, bars, now, more) -> { Seams, Carry, Lids, Bars }     all that is drawn of it goes by, as the attributes of
--       its model: Bars = "side:first cell:1 = a player gets through;..", Lids = "x,z;.." (hatches whose ladder is down)
--   Common(Ways) -> { { Shape, Seed, Looks } }     parts worth merging their meshes beforehand (tools/castle/bake_looks.luau): every
--       shape on its own, and all parts of Data.CastleParts.Samples; Ways = Util.CastleWays
--   Text(looks) -> text, Read(text) -> looks or nil     the same, short
local Shared = script.Parent.Parent
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local Graph = require(script.Parent:WaitForChild("CastleGraph"))

local CastleSeams = {}

local B = Data.Build
local STEP = B.Step
local floor, min, max = math.floor, math.min, math.max
local OPPOSITE = { 3, 4, 1, 2 }

-- cells a to b along a side of the world -> the shape's own side, and the cells along that
local function toOwn(part, side: number, a: number, b: number): (number, number, number)
	local w, d = Grid.Size(part.Shape, part.Turn)
	local x0, z0 = part.X * STEP, part.Z * STEP
	local function own(v)
		local x, z = v, v
		if side == 1 then z = z0 elseif side == 3 then z = z0 + d * STEP elseif side == 2 then x = x0 + w * STEP else x = x0 end
		return Grid.ToLocal(part, x, z)
	end
	local s = Grid.LocalSide(side, part.Turn)
	local ax, az = own(a)
	local bx, bz = own(b)
	if s == 1 or s == 3 then return s, min(ax, bx), max(ax, bx) end
	return s, min(az, bz), max(az, bz)
end

local function stretches(n: number, has) -- { { a, b } }: has(i) for i from 0 to n - 1, in steps
	local list, from = {}, nil
	for i = 0, n do
		local on = i < n and has(i)
		if on and not from then from = i end
		if from and not on then
			table.insert(list, { from * STEP, i * STEP })
			from = nil
		end
	end
	return list
end

local LEG = 2 -- cubes a bridge's leg is thick
local function joined(ix, part, side: number): boolean? -- does a part of its storey touch that side of it?
	for _, t in ipairs(Graph.Touching(ix, part)) do
		if Grid.LocalSide(t.Side, part.Turn) == side then return true end
	end
	return nil
end
-- the legs of a bridge: under the first and the last of its steps that something lies under; an end that joins a part has an arch
-- there instead (ARCH cubes long: no leg within it either)
local ARCH = 7
local function legsOf(ix, part, joins)
	local S, below, first, last = B.Shapes[part.Shape], ix.At[part.Level - 1], nil, nil
	for i = 0, S.Cells[1] / STEP - 1 do
		for k = 0, S.Cells[3] / STEP - 1 do
			local wx, wz = Grid.ToWorld(part, (i + 0.5) * STEP, (k + 0.5) * STEP)
			if below and below[Grid.Key(floor(wx / STEP), floor(wz / STEP))] then first, last = first or i, i end
		end
	end
	local legs, n = {}, S.Cells[1]
	local function leg(x, side) -- a pair of legs from x on (side 0) or up to x (1)
		local from = x - side * LEG
		local arched = joins[4] and from < ARCH or joins[2] and from + LEG > n - ARCH
		if not arched and not (legs[1] and from < legs[1][1] + LEG) then table.insert(legs, { x, side }) end
	end
	if first then
		leg(first * STEP, 0)
		leg((last + 1) * STEP, 1)
	end
	return legs
end

---------------------------------------------------------------- what sticks out
-- Which part holds up what is over an empty step: the nearest one straight along a side, and only one of two that are as near.
-- Where none is (at a corner) the nearest one a corner of which points there. FAR = as many steps as anything sticks out
local FAR = 4
local LINES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local function holderOf(ix, level, x, z) -- -> the part's id, the steps to it, and is it at a corner?
	local here, over = ix.At[level], ix.At[level + 1]
	local id = over[Grid.Key(x, z)]
	local function look(dx, dz)
		local key = Grid.Key(x + dx, z + dz)
		local below = here[key]
		if below == nil then return nil end
		local body = B.Shapes[ix.Parts[below].Shape].Body
		return (body == "Solid" or body == "Hollow") and over[key] == id and below or false
	end
	local best, far
	for _, d in ipairs(LINES) do
		for k = 1, far and far - 1 or FAR do
			if over[Grid.Key(x + d[1] * k, z + d[2] * k)] ~= id then break end
			local found = look(d[1] * k, d[2] * k)
			if found ~= nil then
				if found then best, far = found, k end
				break
			end
		end
	end
	if best then return best, far, false end
	for sum = 2, FAR do
		for k = 1, sum - 1 do
			for _, sx in ipairs({ 1, -1 }) do
				for _, sz in ipairs({ 1, -1 }) do
					local found = look(sx * k, sz * (sum - k))
					if found then return found, sum, true end
				end
			end
		end
	end
	return nil
end

-- What sticks out over the sides of a straight part, as far as this one holds it up. A stretch goes on round the corner after it
-- (sides 1 and 2: the far one, 3 and 4: the near one) when that sticks out too
local function jutsOf(ix, part)
	local S, here, over = B.Shapes[part.Shape], ix.At[part.Level], ix.At[part.Level + 1]
	if not over or S.Body ~= "Solid" and S.Body ~= "Hollow" then return nil end
	local w, d = S.Cells[1] / STEP, S.Cells[3] / STEP
	local function world(s, i, k) -- step i along side s, k steps out from it (0 = the first inside)
		local x, z = -k, i
		if s == 1 then x, z = i, -k elseif s == 2 then x, z = w - 1 + k, i elseif s == 3 then x, z = i, d - 1 + k end
		local wx, wz = Grid.ToWorld(part, (x + 0.5) * STEP, (z + 0.5) * STEP)
		return floor(wx / STEP), floor(wz / STEP)
	end
	local function mine(id, s, i, k, corner) -- is that step under part `id`, and does this one hold it up?
		local x, z = world(s, i, k)
		local key = Grid.Key(x, z)
		if over[key] ~= id then return false, false end -- (.., and does it end here because nothing is over it?)
		if here[key] then return false, true end
		local by, _, at = holderOf(ix, part.Level, x, z)
		return by == part.Id and at == corner, true
	end
	local out, any = {}, false
	for s = 1, 4 do
		local n, last = (s == 1 or s == 3) and w or d, nil
		out[s] = {}
		for i = 0, n - 1 do
			local id = over[Grid.Key(world(s, i, 0))]
			local p = id and ix.Parts[id]
			local reach, whole = 0, false -- (whole = it sticks out no farther than that)
			if p and not B.Shapes[p.Shape].Hangs and B.Shapes[p.Shape].Body ~= "Slant" then
				while reach < FAR do
					local yes, more = mine(id, s, i, reach + 1, false)
					whole = not more
					if not yes then break end
					reach += 1
				end
			end
			if last and last.Id == id and last.Reach == reach and last.Whole == whole then last.To = i + 1 else
				last = { Id = id, Reach = reach, From = i, To = i + 1, Whole = whole }
				table.insert(out[s], last)
			end
		end
	end
	local list = {}
	for s = 1, 4 do
		list[s] = {}
		local n, after, before = (s == 1 or s == 3) and w or d, out[s % 4 + 1], nil
		for _, r in ipairs(out[s]) do
			if r.Reach == 0 then
				before = nil
				continue
			end
			any = true
			local p = ix.Parts[r.Id]
			if B.Shapes[p.Shape].Body == "Round" then
				if before and before.Id == r.Id and before.Whole and r.Whole then -- (how far it sticks out follows from its middle)
					before[2], before[3] = r.To * STEP, max(before[3], r.Reach * STEP)
					continue
				end
				local pw, pd = Grid.Size(p.Shape, p.Turn)
				local x, z = Grid.ToLocal(part, (p.X + pw / 2) * STEP, (p.Z + pd / 2) * STEP)
				local along, deep = x, z
				if s == 2 then along, deep = z, w * STEP - x elseif s == 3 then deep = d * STEP - z elseif s == 4 then along, deep = z, x end
				before = { r.From * STEP, r.To * STEP, r.Reach * STEP, along, deep, Id = r.Id, Whole = r.Whole }
				table.insert(list[s], before)
				continue
			end
			local e = { r.From * STEP, r.To * STEP, r.Reach * STEP }
			if s <= 2 and r.To == n or s > 2 and r.From == 0 then
				local next = (s == 1 or s == 4) and after[1] or after[#after] -- (the stretch of the next side at that corner)
				if next.Id == r.Id and next.Reach > 0 and next.Reach + r.Reach <= FAR then -- (farther it would hang too far from the wall)
					local free = true
					for i = 1, next.Reach do
						for k = 1, r.Reach do free = free and mine(r.Id, s, s <= 2 and n - 1 + i or -i, k, true) end
					end
					if free then
						if s <= 2 then e[2] += next.Reach * STEP else e[1] -= next.Reach * STEP end
					end
				end
			end
			table.insert(list[s], e)
		end
	end
	return any and list or nil
end

local RIM = B.Rail.Thick + 1
local function risesOf(ix, ways, part)
	local here, under = ix.At[part.Level], ix.At[part.Level - 1]
	if not under then return nil end
	local w, d = Grid.Size(part.Shape, part.Turn)
	local out = nil
	for side = 1, 4 do
		local along = side == 1 or side == 3
		local n, from, last = along and w or d, 0, nil
		for i = 0, n do
			local x, z = part.X + i, part.Z + i
			if side == 1 then z = part.Z - 1 elseif side == 3 then z = part.Z + d elseif side == 2 then x = part.X + w else x = part.X - 1 end
			local key = Grid.Key(x, z)
			local id = i < n and not here[key] and under[key] or nil
			if id ~= last then
				local p = last and ix.Parts[last]
				if p and (ways.Cuts[last].Pointed or B.Shapes[p.Shape].Top) then
					out = out or {}
					local base = (along and part.X or part.Z) * STEP
					local a, b = base + from * STEP, base + i * STEP
					for _, r in ipairs(ways.Cuts[last].Pointed and { { a, b } } or { { a, a + RIM }, { b - RIM, b } }) do
						local s, u, v = toOwn(part, side, r[1], r[2])
						out[s] = out[s] or {}
						table.insert(out[s], { u, v })
					end
				end
				from, last = i, id
			end
		end
	end
	for _, list in pairs(out or {}) do table.sort(list, function(p, q) return p[1] < q[1] end) end
	return out
end

function CastleSeams.Of(ix, ways, id, bars)
	local part, cuts = ix.Parts[id], ways.Cuts[id]
	local S = B.Shapes[part.Shape]
	local looks = { Doors = cuts.Doors, Up = cuts.Up, Down = cuts.Down, Rails = cuts.Rails, Covered = cuts.Covered, Free = cuts.Free, Pointed = cuts.Pointed, Joins = {}, Walled = {} }
	for _, b in ipairs(bars or {}) do
		if b.Cut then
			looks.Doors = table.clone(looks.Doors)
			table.insert(looks.Doors, { b.Side, b.From })
		end
	end
	for _, t in ipairs(Graph.Touching(ix, part)) do
		local s, a, b = toOwn(part, t.Side, t.From * STEP, (t.From + t.Count) * STEP)
		looks.Joins[s] = looks.Joins[s] or {}
		table.insert(looks.Joins[s], { a, b })
	end
	for _, list in pairs(looks.Joins) do table.sort(list, function(p, q) return p[1] < q[1] end) end
	for _, way in ipairs(ways.List) do
		if way.Shut and way.Side and way.At and (way.A == id or way.B == id) and (way.Kind == "Door" or way.Kind == "Walk" and way.A == id or way.Kind == "Foot" and way.A == id) then
			local s, a = toOwn(part, way.A == id and way.Side or OPPOSITE[way.Side], way.At, way.At + B.Door.Width)
			if S.Doors and S.Doors[s] then table.insert(looks.Walled, { s, a }) end
		end
	end
	looks.High = part.Level > 0 or nil
	looks.Juts = jutsOf(ix, part)
	looks.Rises = risesOf(ix, ways, part)
	if S.Hangs and part.Level > 0 then looks.Legs = legsOf(ix, part, looks.Joins) end
	-- the legs of a bridge over it stand on its walk: no battlements there
	local over = ix.At[part.Level + 1]
	if over and S.Top then
		local w, d = Grid.Size(part.Shape, part.Turn)
		local seen = {}
		for x = part.X, part.X + w - 1 do
			for z = part.Z, part.Z + d - 1 do
				local other = over[Grid.Key(x, z)]
				local p = other and not seen[other] and ix.Parts[other]
				if p and B.Shapes[p.Shape].Hangs then
					seen[other] = true
					local n = B.Shapes[p.Shape].Cells
					for _, leg in ipairs(legsOf(ix, p, { [2] = joined(ix, p, 2), [4] = joined(ix, p, 4) })) do
						for _, z0 in ipairs({ 0, n[3] - LEG }) do
							local lx = leg[1] - leg[2] * LEG
							local ax, az = Grid.ToLocal(part, Grid.ToWorld(p, lx, z0))
							local bx, bz = Grid.ToLocal(part, Grid.ToWorld(p, lx + LEG, z0 + LEG))
							local px, pz = min(ax, bx), min(az, bz)
							if px > -LEG and pz > -LEG and px < S.Cells[1] and pz < S.Cells[3] then
								looks.Posts = looks.Posts or {}
								table.insert(looks.Posts, { px, pz })
							end
						end
					end
				end
			end
		end
	end
	if cuts.Pointed then
		-- is there nothing at the part's storey, nor at the one above it, over the point (cells of the shape)?
		local function free(x, z): boolean
			local wx, wz = Grid.ToWorld(part, x, z)
			local k = Grid.Key(floor(wx / STEP), floor(wz / STEP))
			for level = part.Level, part.Level + 1 do
				local at = ix.At[level]
				if at and at[k] and at[k] ~= id then return false end
			end
			return true
		end
		local w, d, out = S.Cells[1], S.Cells[3], STEP / 2
		looks.Eaves = {}
		if S.Body == "Round" then
			local list = {}
			for j = 0, 15 do
				local open = true
				for _, turn in ipairs({ -0.35, 0, 0.35 }) do
					local a = (j + turn) * math.pi / 8
					open = open and free(w / 2 + math.sin(a) * (w / 2 + 1), d / 2 - math.cos(a) * (d / 2 + 1))
				end
				if open then table.insert(list, { j, j + 1 }) end
			end
			looks.Eaves[1] = list
		else
			for s = 1, 4 do
				local n = ((s == 1 or s == 3) and w or d) / STEP
				looks.Eaves[s] = stretches(n, function(i)
					local at = (i + 0.5) * STEP
					if s == 1 then return free(at, -out) elseif s == 3 then return free(at, d + out) elseif s == 2 then return free(w + out, at) end
					return free(-out, at)
				end)
			end
		end
	end
	return looks
end

function CastleSeams.Carry(now, id, more): string
	local part, out = now.Parts[id], {}
	local S = B.Shapes[part.Shape]
	local half, top = { S.Cells[1] / 2, S.Cells[3] / 2 }, S.Cells[2] / 2 * Data.Cube
	local over, own, own2 = {}, Grid.Size(part.Shape, part.Turn)
	for x = part.X, part.X + own - 1 do
		for z = part.Z, part.Z + own2 - 1 do
			local other = now.At[part.Level + 1] and now.At[part.Level + 1][Grid.Key(x, z)]
			if other and over[other] == nil then over[other] = Graph.Below(now, now.Parts[other])[id] ~= nil end
		end
	end
	for other, on in pairs(over) do
		if not on then continue end
		local p = now.Parts[other]
		local w, d = Grid.Size(p.Shape, p.Turn)
		local ax, az = Grid.ToLocal(part, p.X * STEP, p.Z * STEP)
		local bx, bz = Grid.ToLocal(part, (p.X + w) * STEP, (p.Z + d) * STEP)
		-- (as far as it lies over this one)
		local x0, x1 = max(min(ax, bx) - half[1], -half[1]) * Data.Cube, min(max(ax, bx) - half[1], half[1]) * Data.Cube
		local z0, z1 = max(min(az, bz) - half[2], -half[2]) * Data.Cube, min(max(az, bz) - half[2], half[2]) * Data.Cube
		table.insert(out, ("%g,%g,%g,%g,%g,%g"):format(x0, top, z0, x1, top + B.Rows * Data.Cube, z1))
	end
	for _, b in ipairs(more or {}) do table.insert(out, ("%.1f,%.1f,%.1f,%.1f,%.1f,%.1f"):format(table.unpack(b))) end
	table.sort(out)
	return table.concat(out, ";")
end

-- the turrets (boxes as in Carry) that hang on a side with something over it
local function gunsOf(part, juts, boxes)
	local cells, out, any = B.Shapes[part.Shape].Cells, {}, false
	for _, b in ipairs(boxes) do
		local x, z = (b[1] + b[4]) / 2, (b[3] + b[6]) / 2
		local w, d = cells[1] * Data.Cube / 2, cells[3] * Data.Cube / 2
		local s = z < -d and 1 or x > w and 2 or z > d and 3 or x < -w and 4 or nil
		if s and #juts[s] > 0 then
			local across = s == 1 or s == 3
			local from, to, half = across and b[1] or b[3], across and b[4] or b[6], across and w or d
			out[s] = out[s] or {}
			table.insert(out[s], { floor((from + half) / Data.Cube), math.ceil((to + half) / Data.Cube), math.ceil(b[5] / Data.Cube + cells[2] / 2) })
			any = true
		end
	end
	for _, list in pairs(out) do table.sort(list, function(p, q) return p[1] < q[1] end) end
	return any and out or nil
end

function CastleSeams.Drawn(ix, ways, id, bars, now, more)
	local shown, lids = {}, {}
	local looks = CastleSeams.Of(ix, ways, id, bars)
	if looks.Juts and more then looks.Guns = gunsOf(ix.Parts[id], looks.Juts, more) end
	for _, b in ipairs(bars or {}) do
		if b.Down then
			for _, h in ipairs(ways.Cuts[id].Down) do
				if h.Key == b.Key then table.insert(lids, ("%g,%g"):format(h[1], h[2])) end
			end
		elseif not b.Cut then
			table.insert(shown, ("%d:%g:%d"):format(b.Side, b.From, b.Pass and 1 or 0))
		end
	end
	return {
		Seams = CastleSeams.Text(looks), Lids = table.concat(lids, ";"), Bars = table.concat(shown, ";"),
		Carry = now.Parts[id] and CastleSeams.Carry(now, id, more) or nil,
	}
end

function CastleSeams.Common(Ways)
	local castles, out = {}, {}
	for _, shape in ipairs(B.Order) do
		for _, roof in ipairs(B.Roofs) do table.insert(castles, { { shape, 0, 0, 0, 0, nil, roof } }) end
	end
	-- a wall has more looks than the samples show: each on its own and in a row
	for seed = 2, Data.Faces do table.insert(castles, { Seed = seed, { "Wall", 0, 0 } }) end
	local row = {}
	for i = 1, Data.Faces + 2 do row[i] = { "Wall", (i - 1) * B.Shapes.Wall.Cells[1] / STEP, 0 } end
	table.insert(castles, row)
	local names = {}
	for name in pairs(Data.Samples) do table.insert(names, name) end
	table.sort(names)
	for _, name in ipairs(names) do table.insert(castles, Data.Samples[name]) end
	for _, rows in ipairs(castles) do
		local parts, open = {}, {}
		for i, r in ipairs(rows) do parts[i] = { Id = i, Shape = r[1], X = r[2], Z = r[3], Level = r[4] or 0, Turn = r[5] or 0, Roof = r[7] or B.Roofs[1] } end
		for _, way in ipairs(rows.Open or {}) do open[way] = true end
		local ix = Graph.Index(parts)
		local ways = Ways.Of(ix, { Open = open })
		for i, p in ipairs(parts) do table.insert(out, { Shape = p.Shape, Seed = rows.Seed or i, Looks = CastleSeams.Of(ix, ways, i) }) end
	end
	return out
end

---------------------------------------------------------------- as a text
-- "D1.5,2.7;U14.14.3;N0.0;J1.9.15;R2.0.6;F0.0.6.6;C0.0,1.0;E1.0.24;W2.7;T1.0.24.6;P;H": a letter, then its numbers
local ORDER = { { "D", "Doors" }, { "W", "Walled" }, { "U", "Up" }, { "N", "Down" }, { "F", "Free" }, { "L", "Legs" }, { "K", "Posts" }, { "J", "Joins" }, { "R", "Rails" }, { "E", "Eaves" }, { "T", "Juts" }, { "G", "Guns" }, { "S", "Rises" } }
local SIDED = { Joins = true, Rails = true, Eaves = true, Juts = true, Guns = true, Rises = true }
local function num(v: number): string
	return ("%g"):format(floor(v * 10 + 0.5) / 10):gsub("%.", "'") -- (a half cube: 7'5)
end

function CastleSeams.Text(looks): string
	local out = {}
	for _, o in ipairs(ORDER) do
		local value, list = looks[o[2]], {}
		if value then
			if SIDED[o[2]] then
				for s = 1, 4 do
					for _, r in ipairs(value[s] or {}) do
						local t = { tostring(s) }
						for n, x in ipairs(r) do t[n + 1] = num(x) end
						table.insert(list, table.concat(t, "."))
					end
				end
			else
				for _, v in ipairs(value) do
					local t = {}
					for n, x in ipairs(v) do t[n] = num(x) end
					if v.Lean then table.insert(t, tostring(v.Lean)) end
					table.insert(list, table.concat(t, "."))
				end
				table.sort(list)
			end
			-- (joins and eaves say something when there are none, too)
			if #list > 0 or o[2] == "Joins" or o[2] == "Eaves" then table.insert(out, o[1] .. table.concat(list, ",")) end
		end
	end
	local covered = {}
	for k in pairs(looks.Covered or {}) do table.insert(covered, ("%d.%d"):format(k // 1024 - 512, k % 1024 - 512)) end
	if #covered > 0 then
		table.sort(covered)
		table.insert(out, "C" .. table.concat(covered, ","))
	end
	if looks.Pointed then table.insert(out, "P") end
	if looks.High then table.insert(out, "H") end
	return table.concat(out, ";")
end

function CastleSeams.Read(text: string?)
	if type(text) ~= "string" then return nil end
	local looks = { Doors = {}, Up = {}, Down = {}, Rails = {}, Covered = {}, Free = {}, Walled = {} }
	local names = { C = "Covered" }
	for _, o in ipairs(ORDER) do names[o[1]] = o[2] end
	for _, piece in ipairs(string.split(text, ";")) do
		local name = names[piece:sub(1, 1)]
		if piece == "P" then
			looks.Pointed = true
		elseif piece == "H" then
			looks.High = true
		elseif name then
			looks[name] = looks[name] or {}
			local to = looks[name]
			for item in piece:sub(2):gmatch("[^,]+") do
				local v = {}
				for n in item:gmatch("[^%.]+") do table.insert(v, tonumber((n:gsub("'", "."))) or 0) end
				if name == "Covered" then
					to[Grid.Key(v[1], v[2] or 0)] = true
				elseif SIDED[name] then
					to[v[1]] = to[v[1]] or {}
					table.insert(to[v[1]], { v[2] or 0, v[3] or 0, table.unpack(v, 4) })
				else
					if (name == "Up" or name == "Down") and v[3] then v = { v[1], v[2], Lean = v[3] } end
					table.insert(to, v)
				end
			end
		end
	end
	return looks
end

return CastleSeams
