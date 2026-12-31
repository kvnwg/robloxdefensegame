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

function CastleSeams.Drawn(ix, ways, id, bars, now, more)
	local shown, lids = {}, {}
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
		Seams = CastleSeams.Text(CastleSeams.Of(ix, ways, id, bars)), Lids = table.concat(lids, ";"), Bars = table.concat(shown, ";"),
		Carry = now.Parts[id] and CastleSeams.Carry(now, id, more) or nil,
	}
end

function CastleSeams.Common(Ways)
	local castles, out = {}, {}
	for _, shape in ipairs(B.Order) do
		for _, roof in ipairs(B.Roofs) do table.insert(castles, { { shape, 0, 0, 0, 0, nil, roof } }) end
	end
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
		for i, p in ipairs(parts) do table.insert(out, { Shape = p.Shape, Seed = i, Looks = CastleSeams.Of(ix, ways, i) }) end
	end
	return out
end

---------------------------------------------------------------- as a text
-- "D1.5,2.7;U14.14.3;N0.0;J1.9.15;R2.0.6;F0.0.6.6;C0.0,1.0;E1.0.24;W2.7;P": a letter, then its numbers
local ORDER = { { "D", "Doors" }, { "W", "Walled" }, { "U", "Up" }, { "N", "Down" }, { "F", "Free" }, { "L", "Legs" }, { "K", "Posts" }, { "J", "Joins" }, { "R", "Rails" }, { "E", "Eaves" } }
local SIDED = { Joins = true, Rails = true, Eaves = true }
local function num(v: number): string
	return ("%g"):format(floor(v * 10 + 0.5) / 10):gsub("%.", "'") -- (a half cube: 7'5)
end

function CastleSeams.Text(looks): string
	local out = {}
	for _, o in ipairs(ORDER) do
		local value, list = looks[o[2]], {}
		if value then
			if SIDED[o[2]] then
				for s = 1, 4 do for _, r in ipairs(value[s] or {}) do table.insert(list, s .. "." .. num(r[1]) .. "." .. num(r[2])) end end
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
					table.insert(to[v[1]], { v[2] or 0, v[3] or 0 })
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
