-- CastleShapes: which looks a castle part is put together from, and where each lies (the looks: Util.CastleMasonry; no
-- Instances). A look is a wall's side, a corner, a floor, a run of battlements ...: laid once, drawn with meshes of its own, used by
-- every part that has it. So a doorway anywhere, a hatch anywhere or a gap in the battlements costs a small look or none, not a new part.
--
--   CastleShapes.Of(shape, style, variant, ways) -> { { Name, Lay = function() -> what it is laid as, Turn, X, Z, Top?, Lift? } }
--     A look is turned round its cell corner 0, 0 by quarter turns (front to right side to back) and then moved by X, Z cells: Place
--     Top = it rises above the part. Lift = the rows it can slide up (a gate's grate)
--   CastleShapes.Place(entry, x, z) -> x, z          a point of the look (cells) -> of the part
--   CastleShapes.Frames(shape) -> { [f] = frame }    the turned grids of a part (Util.CastleLay), nil when it has none
--   ways = what Util.CastleWays works out for a part (Cuts), and what lies beside it (Util.CastleSeams), in the part's own space:
--     Doors = { { side, first cell } }, Up, Down = hatches { { x, z, Lean = } } (Lean: the side its ladder leans on, nil = it
--     stands free), Rails, Covered, Free = where there are no battlements, Pointed = a roof,
--     Joins = { [side] = { { a, b } } } = where a part of the same storey touches it (cells a to b - 1 along that side; nil = it
--       stands alone), Eaves = { [side] = true } (nil = on all sides), Bare = nothing on top at all
local Shared = script.Parent.Parent
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local Masonry = require(script.Parent:WaitForChild("CastleMasonry"))
local Lay = require(script.Parent:WaitForChild("CastleLay"))
local Grid = require(script.Parent:WaitForChild("CastleGrid"))

local CastleShapes = {}

local min, max, floor = math.min, math.max, math.floor
local B = Data.Build
local ROWS, DOOR, HATCH, FLAT = B.Rows, B.Door.Width, B.Hatch, B.FlatFace

---------------------------------------------------------------- places
local function place(turn: number, sx: number, sz: number, x: number, z: number)
	if turn == 1 then x, z = -z, x elseif turn == 2 then x, z = -x, -z elseif turn == 3 then x, z = z, -x end
	return x + sx, z + sz
end
function CastleShapes.Place(e, x: number, z: number)
	return place(e.Turn, e.X, e.Z, x, z)
end

-- where a look goes that lies on side s of a box w x d, u cells from that side's left end (as one looks at it from outside)
local function onSide(s: number, u: number, w: number, d: number)
	if s == 1 then return 0, u, 0 elseif s == 2 then return 1, w, u elseif s == 3 then return 2, w - u, d end
	return 3, 0, d - u
end
-- cells a to a + n - 1 along a side (counted along x or z) -> how far from its left end they begin
local function fromLeft(s: number, a: number, n: number, w: number, d: number): number
	if s <= 2 then return a end
	return (s == 3 and w or d) - a - n
end

---------------------------------------------------------------- several looks laid as one
local WAY, TURNED = { 1, 2, 4, 8, 16, 32 }, { 5, 6, 3, 4, 2, 1 }
local function turnedOut(out: number, turn: number): number
	for _ = 1, turn do
		local set = 0
		for way = 1, 6 do if out // WAY[way] % 2 == 1 then set += WAY[TURNED[way]] end end
		out = set
	end
	return out
end
-- parts = { { lay, turn, x, z } }; plan = where the sections of the whole begin
local function together(styleName: string, plan, parts)
	local L = Lay.New(styleName, "Together")
	L.Plan = plan
	local away = {}
	for _, p in ipairs(parts) do
		local one, turn, sx, sz = p[1], p[2] or 0, p[3] or 0, p[4] or 0
		local first = #L.Stones
		for id, st in ipairs(one.Stones) do
			local ax, az = place(turn, sx, sz, st.X0, st.Z0)
			local bx, bz = place(turn, sx, sz, st.X1 + 1, st.Z1 + 1)
			local new = table.clone(st)
			new.X0, new.X1, new.Z0, new.Z1 = min(ax, bx), max(ax, bx) - 1, min(az, bz), max(az, bz) - 1
			new.Out = turnedOut(st.Out, turn)
			L.Stones[first + id] = new
			for x = new.X0, new.X1 do for y = new.Y0, new.Y1 do for z = new.Z0, new.Z1 do L.At[Lay.Key(x, y, z)] = first + id end end end
		end
		for key, what in pairs(one.At) do
			if what < 0 then
				local x, y, z = key % 64 - 4, key // 64 % 64 - 4, key // 4096 - 4
				local ax, az = place(turn, sx, sz, x, z)
				local bx, bz = place(turn, sx, sz, x + 1, z + 1)
				away[Lay.Key(min(ax, bx), y, min(az, bz))] = what
			end
		end
	end
	for key, what in pairs(away) do if L.At[key] == nil then L.At[key] = what end end
	return L
end

---------------------------------------------------------------- the straight sides of rooms and towers
-- The bays of a side n cubes long, between its corners: { { kind, wide, u, left, right, ornament } }. doors = the first cells of its
-- doorways from the left; window = there may be one
local function baysOf(styleName: string, n: number, doors, window: boolean, variant: number)
	local list = {}
	local orn = variant
	local function plain(u, wide)
		while wide > 0 do
			local w = wide > 11 and wide // 2 or wide
			local o = nil
			if w >= 5 then
				orn += 1
				o = orn % 2 == 0 and "A" or "B"
			end
			table.insert(list, { "Plain", w, u, 0, 0, o })
			u += w
			wide -= w
		end
	end
	local function free(u, wide)
		local win = Masonry.WindowBay[styleName]
		if window and wide >= win then
			local left = (wide - win) // 2
			plain(u, left)
			table.insert(list, { "Window", win, u + left, 0, 0 })
			plain(u + left + win, wide - win - left)
		else
			plain(u, wide)
		end
	end
	local at, last = 2, n - 3
	for k, u in ipairs(doors) do
		local room = u - at -- between what was there and this doorway
		local left = min(2, room)
		free(at, room - left)
		local after = doors[k + 1] and doors[k + 1] - u - DOOR or last + 1 - u - DOOR
		local right = min(2, after)
		table.insert(list, { "Door", left + DOOR + right, u - left, left, right })
		at = u + DOOR + right
	end
	free(at, last + 1 - at)
	return list
end

local function side(add, styleName: string, n: number, s: number, doors, window: boolean, variant: number)
	local v = (s + variant) % Data.Variants
	-- the sides most castles are made of are one look each
	local name
	if #doors == 0 then name = window and "Window" or "Blank" elseif #doors == 1 and doors[1] % B.Step == 0 then name = "Door" .. doors[1] end
	local bays = baysOf(styleName, n, doors, window, v)
	if name then
		local turn, x, z = onSide(s, 0, n, n)
		add(("Side%d_%s_%s_%d"):format(n, styleName, name, v), function()
			local parts = { { Masonry.Corner(styleName) }, { Masonry.Crown(styleName, n) } }
			for _, b in ipairs(bays) do table.insert(parts, { Masonry.Bay(styleName, b[1], b[2], b[4], b[5], b[6]), 0, b[3] }) end
			return together(styleName, { X = n > 18 and { 7, 15 } or { 5, 12 }, Z = {}, Rows = 6 }, parts)
		end, turn, x, z)
		return
	end
	local function put(look, u, lay)
		local turn, x, z = onSide(s, u, n, n)
		add(look, lay, turn, x, z)
	end
	put("Corner_" .. styleName, 0, function() return Masonry.Corner(styleName) end)
	put(("Crown%d_%s"):format(n, styleName), 0, function() return Masonry.Crown(styleName, n) end)
	for _, b in ipairs(bays) do
		put(("Bay_%s_%s%d.%d.%d%s"):format(styleName, b[1], b[2], b[4], b[5], b[6] or ""), b[3], function()
			return Masonry.Bay(styleName, b[1], b[2], b[4], b[5], b[6])
		end)
	end
end

---------------------------------------------------------------- floors, ceilings, ladders
local function holesName(list): string
	local names = {}
	for n, h in ipairs(list) do names[n] = h[1] .. "." .. h[2] end
	table.sort(names)
	return table.concat(names, "+")
end
local function ladders(add, styleName: string, ways, from: number)
	for _, h in ipairs(ways.Up or {}) do
		local lean = h.Lean or 0
		local free = lean == 0
		local turn = ({ [0] = 0, 2, 3, 0, 1 })[lean]
		add(("Ladder%d_%s%s"):format(from, styleName, free and "_Free" or ""), function() return Masonry.Ladder(styleName, from, free) end,
			turn, h[1] + ((turn == 1 or turn == 2) and HATCH or 0), h[2] + ((turn == 2 or turn == 3) and HATCH or 0))
	end
end
local function decks(add, styleName: string, n: number, round: boolean, ways)
	local size = n .. (round and "R" or "")
	local up, down = ways.Up or {}, ways.Down or {}
	add(("Floor%s_%s%s"):format(size, styleName, #down > 0 and "_" .. holesName(down) or ""), function() return Masonry.Floor(styleName, n, n, down, round) end)
	add(("Ceiling%s_%s%s"):format(size, styleName, #up > 0 and "_" .. holesName(up) or ""), function() return Masonry.Ceiling(styleName, n, n, up, round) end)
end

---------------------------------------------------------------- what is on top
-- where the rule has battlements: straight cells { [z * 64 + x] = true } and, on a slanted wall, stretches of its two edges
local function railsOf(shape: string, ways)
	local cells, slanted = {}, { {}, {} }
	if ways.Bare then return cells, slanted end
	local S = B.Shapes[shape]
	for _, b in ipairs(Grid.Solids(shape, ways)) do
		if b.Rail and b.Yaw then
			local F, r = Masonry.SlantFrame, math.sqrt(0.5)
			local x, z = (b[1] + b[4]) / 2 - F.X, (b[3] + b[6]) / 2 - F.Z
			local mid, half = (x + z) * r, (b[6] - b[3]) / 2
			local edge = (z - x) * r > Masonry.SlantDeep / 2 and 2 or 1
			for u = max(0, floor(mid - half + 0.5)), min(Masonry.SlantLong, floor(mid + half + 0.5)) - 1 do slanted[edge][u] = true end
		elseif b.Rail then
			for x = b[1], b[4] - 1 do for z = b[3], b[6] - 1 do cells[z * 64 + x] = true end end
		end
	end
	return cells, slanted, S
end

local function rim(add, styleName: string, shape: string, ways)
	local cells, slanted, S = railsOf(shape, ways)
	if not S then return end
	local w, d = S.Cells[1], S.Cells[3]
	local function run(s, u, long)
		-- in lengths that begin where the pattern does, so that there are few looks
		while long > 0 do
			local phase = u % 6
			local n = phase > 0 and min(long, 6 - phase) or long >= 6 and long - long % 6 or long
			if phase == 3 and long % 6 == 0 then n = long end -- (between two corners)
			local turn, x, z = onSide(s, u, w, d)
			add(("Rim%d.%d_%s"):format(n, phase, styleName), function() return Masonry.Rim(styleName, n, phase) end, turn, x, z, true)
			u += n
			long -= n
		end
	end
	local function runs(has, n, fn) -- stretches of has(u), u from 0 to n - 1
		local from
		for u = 0, n do
			local on = u < n and has(u)
			if on and not from then from = u end
			if from and not on then
				fn(from, u - 1)
				from = nil
			end
		end
	end
	if S.Body == "Slant" then
		for edge = 1, 2 do
			runs(function(u) return slanted[edge][u] end, Masonry.SlantLong, function(a, b)
				if b - a >= 2 then
					add(("RimSlant%d_%d.%d_%s"):format(edge, a, b, styleName), function() return Masonry.RimSlant(styleName, edge == 2, a, b) end, 0, 0, 0, true)
				end
			end)
		end
	end
	local function at(s, u) -- the cell of side s, u from its left end, in the outermost row
		local turn, x, z = onSide(s, u, w, d)
		local px, pz = place(turn, x, z, 0.5, 0.5)
		return cells[floor(pz) * 64 + floor(px)] == true
	end
	local round = S.Body == "Round"
	local function length(s) return (s == 1 or s == 3) and w or d end
	-- who has the corner at the right end of side s: "Both" (a corner piece), or one of the two sides
	local function corner(s: number): string
		local n, after = length(s), s % 4 + 1
		if not at(s, n - 1) then return "None" end
		local both = true
		for k = 0, 2 do both = both and at(s, n - 1 - k) and at(after, k) end
		return both and "Both" or at(s, n - 2) and "This" or "Next"
	end
	for s = 1, 4 do
		local n = length(s)
		local first, last = 0, n - 1
		if not round then
			local left, right = corner((s + 2) % 4 + 1), corner(s)
			if left == "Both" then
				local turn, x, z = onSide(s, 0, w, d)
				add("RimCorner_" .. styleName, function() return Masonry.RimCorner(styleName) end, turn, x, z, true)
				first = 3
			elseif left == "This" then
				first = 1
			end
			if right == "Both" then last = n - 4 elseif right == "Next" then last = n - 2 end
		end
		if round then
			first, last = (n - FLAT) / 2, (n + FLAT) / 2 - 1 -- (only the flat stretch; the facets are below)
			if not ways.Flat[s] then last = first - 1 end
		end
		runs(function(u) return u >= first and u <= last and at(s, u) end, n, function(a, b)
			if S.Gate and (s == 1 or s == 3) and a <= 6 and b >= 17 then -- the gable over the arch
				run(s, a, 6 - a)
				local turn, x, z = onSide(s, 6, w, d)
				add("GateCrest_" .. styleName, function() return Masonry.GateCrest(styleName) end, turn, x, z, true)
				run(s, 18, b - 17)
			else
				run(s, a, b - a + 1)
			end
		end)
	end
	if round then
		local near = {}
		for key in pairs(cells) do near[key] = true end
		for j = 0, 15 do
			local a = j * math.pi / 8
			local x, z = w / 2 + math.sin(a) * (w / 2 - 0.5), d / 2 - math.cos(a) * (d / 2 - 0.5)
			local found = 0
			for dx = -1, 1 do for dz = -1, 1 do if near[floor(z + dz) * 64 + floor(x + dx)] then found += 1 end end end
			local s, k = j // 4 + 1, j % 4
			local flat = k == 0 and ways.Flat[s]
			if found > 0 and not flat then
				local turn, sx, sz = onSide(s, 0, w, d)
				add(("RimRound%d_%s"):format(k, styleName), function() return Masonry.RimRound(styleName, k) end, turn, sx, sz, true)
			end
		end
	end
end

local function pointed(add, styleName: string, shape: string, ways)
	local S = B.Shapes[shape]
	local w, d = S.Cells[1], S.Cells[3]
	local function eave(s) return ways.Eaves == nil or ways.Eaves[s] == true end
	if S.Body == "Round" then
		for s = 1, 4 do
			local turn, x, z = onSide(s, 0, w, d)
			add("Cone_" .. styleName, function() return Masonry.Cone(styleName) end, turn, x, z, true)
		end
		if eave(1) and eave(2) and eave(3) and eave(4) then
			for s = 1, 4 do
				local turn, x, z = onSide(s, 0, w, d)
				add("ConeEave_" .. styleName, function() return Masonry.ConeEave(styleName) end, turn, x, z, true)
			end
		end
		return
	end
	add(("Roof%dx%d_%s"):format(w, d, styleName), function() return Masonry.Roof(styleName, w, d) end, 0, 0, 0, true)
	for s = 1, 4 do
		if eave(s) then
			local n = (s == 1 or s == 3) and w or d
			local turn, x, z = onSide(s, 0, w, d)
			add(("Eave%d_%s"):format(n, styleName), function() return Masonry.Eave(styleName, n) end, turn, x, z, true)
			if eave((s + 2) % 4 + 1) then
				add("EaveCorner_" .. styleName, function() return Masonry.EaveCorner(styleName) end, turn, x, z, true)
			end
		end
	end
end

---------------------------------------------------------------- the shapes
local Shape = {}

local function doorsOn(ways, s: number, w: number, d: number)
	local list = {}
	for _, door in ipairs(ways.Doors or {}) do
		if door[1] == s then table.insert(list, fromLeft(s, door[2], DOOR, w, d)) end
	end
	table.sort(list)
	return list
end
-- does a part of the same storey touch side s?
local function joined(ways, s: number): boolean
	local list = ways.Joins and ways.Joins[s]
	return list ~= nil and #list > 0
end

CastleShapes.Joined = joined

local function square(add, styleName, variant, ways, S)
	local n = S.Cells[1]
	for s = 1, 4 do side(add, styleName, n, s, doorsOn(ways, s, n, n), not joined(ways, s), variant) end
	decks(add, styleName, n, false, ways)
	ladders(add, styleName, ways, 1)
end
Shape.Room, Shape.TowerSquare = square, square

function Shape.TowerRound(add, styleName, variant, ways, S)
	local n = S.Cells[1]
	ways.Flat = {}
	for s = 1, 4 do
		local door = doorsOn(ways, s, n, n)[1]
		ways.Flat[s] = door and door - (n - FLAT) / 2 or joined(ways, s) and -1 or nil
	end
	for s = 1, 4 do
		local flat = ways.Flat[s]
		local turn, x, z = onSide(s, 0, n, n)
		if flat then
			local t, fx, fz = onSide(s, (n - FLAT) / 2, n, n)
			local left = flat >= 0 and flat or nil
			add(("Flat%s_%s"):format(left or "", styleName), function() return Masonry.Flat(styleName, left) end, t, fx, fz)
		else
			add("FacetWindow_" .. styleName, function() return Masonry.Facet(styleName, "Window") end, turn, x, z)
		end
		local a, b = flat ~= nil, ways.Flat[s % 4 + 1] ~= nil
		local orn = (s + variant) % 2 == 0 and "A" or "B"
		add(("Arc%s%s%s_%s"):format(a and "F" or "O", b and "F" or "O", orn, styleName), function() return Masonry.Arc(styleName, a, b, orn) end, turn, x, z)
	end
	decks(add, styleName, n, true, ways)
	ladders(add, styleName, ways, 1)
end

function Shape.Wall(add, styleName, variant, ways)
	local a, b = not joined(ways, 4), not joined(ways, 2)
	add(("Wall%s%s_%s_%d"):format(a and "F" or "J", b and "F" or "J", styleName, variant), function() return Masonry.Wall(styleName, variant, a, b) end)
end
function Shape.SlantWall(add, styleName, variant)
	add(("Slant_%s_%d"):format(styleName, variant), function() return Masonry.Slant(styleName, variant) end)
end

function Shape.Bridge(add, styleName, _, ways, S)
	local a, b = ways.Joins and not joined(ways, 4), ways.Joins and not joined(ways, 2)
	add(("Bridge%s%s_%s"):format(a and "F" or "J", b and "F" or "J", styleName), function() return Masonry.Bridge(styleName, a, b) end)
	for _, s in ipairs({ 4, 2 }) do
		if ways.Joins == nil or joined(ways, s) then
			add("Haunch_" .. styleName, function() return Masonry.Haunch(styleName) end, s == 2 and 2 or 0, s == 2 and S.Cells[1] or 0, s == 2 and S.Cells[3] or 0)
		end
	end
end
function Shape.Stairs(add, styleName)
	add("Stairs_" .. styleName, function() return Masonry.Stairs(styleName) end)
end

function Shape.Gate(add, styleName, _, ways, S)
	local w, d = S.Cells[1], S.Cells[3]
	for _, turn in ipairs({ 0, 2 }) do
		add("GateFace_" .. styleName, function() return Masonry.GateFace(styleName) end, turn, turn == 2 and w or 0, turn == 2 and d or 0)
		local s = turn == 0 and 4 or 2
		local from
		for _, door in ipairs(ways.Doors or {}) do if door[1] == s then from = s == 4 and door[2] - 1 or d - door[2] - DOOR - 1 end end
		add(("GatePost%s_%s"):format(from or "", styleName), function() return Masonry.GatePost(styleName, from) end, turn, turn == 2 and w or 0, turn == 2 and d - 1 or 1)
	end
	local up = ways.Up or {}
	add(("GateTop_%s%s"):format(styleName, #up > 0 and "_" .. holesName(up) or ""), function() return Masonry.GateTop(styleName, up) end, 0, 0, 1)
	for k = 1, Masonry.Grates do
		add(("Grate%d_%s"):format(k, styleName), function() return Masonry.Grate(styleName, k) end, 0, S.Inside[1], 2).Lift = S.Ceiling - 3 * (k - 1)
	end
	ladders(add, styleName, ways, 0)
end

function CastleShapes.Of(shape: string, styleName: string, variant: number, ways)
	local S = B.Shapes[shape]
	local list = {}
	local function add(name, lay, turn, x, z, top)
		local e = { Name = name, Lay = lay, Turn = turn or 0, X = x or 0, Z = z or 0, Top = top or nil }
		table.insert(list, e)
		return e
	end
	ways = table.clone(ways or {})
	Shape[shape](add, styleName, variant, ways, S)
	if ways.Bare then return list end
	if ways.Pointed then pointed(add, styleName, shape, ways) else rim(add, styleName, shape, ways) end
	if S.Gate and not ways.Pointed then -- flags on the two front corners, when there are battlements to stand behind
		local corners = {}
		for _, e in ipairs(list) do if e.Name:match("^RimCorner") then corners[e.Turn] = true end end
		if corners[0] then add("GateFlag_" .. styleName, function() return Masonry.GateFlag(styleName) end, 0, 0, 0, true) end
		if corners[1] then add("GateFlag_" .. styleName, function() return Masonry.GateFlag(styleName) end, 1, S.Cells[1], 0, true) end
	end
	return list
end

-- the turned grids of a part: [f] = { X, Z, Yaw, Edge }
local frames = {}
function CastleShapes.Frames(shape: string)
	local body = B.Shapes[shape].Body
	if frames[body] == nil then
		if body == "Round" then
			frames[body] = table.create(Masonry.Facets)
			for j = 1, Masonry.Facets do frames[body][j] = Masonry.FacetFrames[j - 1] end
		elseif body == "Slant" then
			frames[body] = { [Masonry.Slanted] = Masonry.SlantFrame }
		else
			frames[body] = false
		end
	end
	return frames[body] or nil
end
-- the frame a look's frame f becomes when the look is turned
function CastleShapes.TurnedFrame(f: number, turn: number): number
	return f <= Masonry.Facets and (f - 1 + turn * Masonry.Facets // 4) % Masonry.Facets + 1 or f
end

return CastleShapes
