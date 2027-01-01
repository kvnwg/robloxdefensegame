-- CastleShapes: which looks a castle part is put together from, and where each lies (the looks: Util.CastleMasonry; no
-- Instances). A look is a wall's side, a corner, a floor, a run of battlements ...: laid once, drawn with meshes of its own, used by
-- every part that has it. So a doorway anywhere, a hatch anywhere or a gap in the battlements costs a small look or none, not a new part.
--
--   CastleShapes.Of(shape, style, variant, ways) -> { { Name, Lay = function(pause?) -> what it is laid as, Turn, X, Z, Top?, Lift? } }
--     A look is turned round its cell corner 0, 0 by quarter turns (front to right side to back) and then moved by X, Z cells: Place
--     Top = it rises above the part. Lift = the rows it can slide up (a gate's grate)
--   CastleShapes.Variant(shape, seed) -> variant     which of its looks a part has, by its number (attribute Seed)
--   CastleShapes.Place(entry, x, z) -> x, z          a point of the look (cells) -> of the part
--   CastleShapes.Frames(shape) -> { [f] = frame }    the turned grids of a part (Util.CastleLay), nil when it has none
--   CastleShapes.Openings(shape, style, variant, ways) -> its doorways and windows as seen from inside, for the furniture
--   ways = what Util.CastleWays works out for a part (Cuts), and what lies beside it (Util.CastleSeams), in the part's own space:
--     Doors = { { side, first cell } }, Up, Down = hatches { { x, z, Lean = } } (Lean: the side its ladder leans on, nil = it
--     stands free), Rails, Covered, Free = where there are no battlements, Pointed = a roof,
--     Joins = { [side] = { { a, b } } } = where a part of the same storey touches it (cells a to b - 1 along that side; nil = it
--       stands alone), Eaves = where a roof reaches out (Util.CastleSeams; nil = all round), Walled = { { side, first cell } } =
--       doorways that were walled up, Legs = { { x, 0 or 1 } } = pairs of legs under a bridge, from x on (0) or up to it (1),
--       Bare = nothing on top at all, Juts = where the part over it sticks out, High = it doesn't stand on the ground,
--       Trim = what it wears besides its walls (Util.CastleTrim.Of; nil: what its style has). A look with another form, colour or sign than
--       the style's own has a name of its own ("Rim6.0_Stone:Horns", "Cone_Stone~Violet"); banners are the same in every style,
--       Room = a special room, { { side, a, b } } = where its things hang (Util.RoomModels.Over): no banner there, no flag on its roof
local Shared = script.Parent.Parent
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local Trims = require(Shared.Data:WaitForChild("CastleTrims"))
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

---------------------------------------------------------------- what it wears besides its walls
local function ownTrim(styleName: string)
	local own = Trims.Own[Masonry.Near(styleName)]
	return { Teeth = own.Teeth, Roof = own.Roof, Paint = own.Paint, Flag = own.Flag, Sign = own.Sign, Own = own }
end
-- the same look with some of its roles in other colours
local function recolored(e, tag: string, roles)
	local lay = e.Lay
	e.Name ..= tag
	e.Lay = function(pause)
		local L = lay(pause)
		for _, st in ipairs(L.Stones) do st.Role = roles[st.Role] or st.Role end
		return L
	end
	return e
end
local function painted(e, trim) -- a piece of a roof
	if trim.Paint == trim.Own.Paint then return e end
	return recolored(e, "~" .. trim.Paint, { Roof = "Roof~" .. trim.Paint, RoofEdge = not trim.Own.GoldEdge and "Edge~" .. trim.Paint or nil })
end
local function flagged(e, trim) -- something with cloth on it
	if trim.Flag == trim.Own.Flag then return e end
	return recolored(e, "~" .. trim.Flag, { Cloth = "Cloth~" .. trim.Flag })
end

-- a banner before side s of a box w x d, its middle over cell `mid` of that side (from its left end), one cube out
local function hang(add, trim, s: number, mid: number, w: number, d: number, sign: string?)
	local turn, x, z = onSide(s, mid - (sign and 5 or 3), w, d)
	local px, pz = place(turn, x, z, 0, -1)
	add(("Banner_%s%s"):format(trim.Flag, sign and "." .. sign or ""), function() return Masonry.Banner(trim.Flag, sign) end, turn, px, pz)
end
-- is there room for one from cell a to b of side s (from the left)? Not where a part stands beside it or sticks out over it, nor
-- where the roof or the battlements of a lower one rise before it, or a special room has its hatch, its mouth or a lion
local besideOn
local function roomFor(ways, s: number, a: number, b: number, w: number, d: number): boolean
	if ways.Juts and ways.Juts[s] and #ways.Juts[s] > 0 then return false end
	for _, r in ipairs(besideOn(ways, s, w, d)) do if a < r[2] and b >= r[1] then return false end end
	for _, r in ipairs(ways.Rises and ways.Rises[s] or {}) do
		local from = fromLeft(s, r[1], r[2] - r[1], w, d)
		if a < from + r[2] - r[1] + 1 and b >= from - 1 then return false end -- (an eave, the ball on a post)
	end
	for _, r in ipairs(ways.Room or {}) do if r[1] == s and a < r[3] and b >= r[2] then return false end end
	return true
end

---------------------------------------------------------------- the straight sides of rooms and towers
-- The bays of a side n cubes long, between its corners: { { kind, wide, u, left, right, ornament, how wide its doorway is } }. doors =
-- { first cell from the left, Walled =, Wide = }; beside = the stretches another part touches (from the left): no window there
local function baysOf(styleName: string, n: number, doors, beside, variant: number)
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
		-- in the middle of the longest stretch nothing stands before
		local best, left = -1, nil
		local from = u
		for k = 1, #beside + 1 do
			local b = beside[k]
			local to = b and max(from, min(b[1], u + wide)) or u + wide
			if to - from >= win and to - from > best then best, left = to - from, from - u + (to - from - win) // 2 end
			if b then from = max(from, b[2]) end
		end
		if left then
			plain(u, left)
			table.insert(list, { "Window", win, u + left, 0, 0 })
			plain(u + left + win, wide - win - left)
		else
			plain(u, wide)
		end
	end
	local at, last = 2, n - 3
	for k, door in ipairs(doors) do
		local u = door[1]
		local room = u - at -- between what was there and this doorway
		local left = min(2, room)
		free(at, room - left)
		local wide = door.Wide or DOOR
		local after = (doors[k + 1] and doors[k + 1][1] or last + 1) - u - wide
		local right = min(2, after)
		table.insert(list, { door.Walled and "Walled" or "Door", left + wide + right, u - left, left, right, nil, door.Wide })
		at = u + wide + right
	end
	free(at, last + 1 - at)
	return list
end

local function side(add, styleName: string, n: number, s: number, doors, beside, variant: number)
	local v = (s + variant) % Data.Variants
	local bays = baysOf(styleName, n, doors, beside, v)
	-- the sides most castles are made of are one look each
	local name
	if #doors == 0 then
		name = "Blank"
		for _, b in ipairs(bays) do if b[1] == "Window" then name = b[3] == (n - b[2]) // 2 and "Window" or nil end end
	elseif #doors == 1 and doors[1][1] % B.Step == 0 and not doors[1].Walled and not doors[1].Wide then
		name = "Door" .. doors[1][1]
		for _, b in ipairs(bays) do if b[1] == "Window" then name = nil end end
	end
	if name then
		local turn, x, z = onSide(s, 0, n, n)
		add(("Side%d_%s_%s_%d"):format(n, styleName, name, v), function(pause)
			local parts = { { Masonry.Corner(styleName) }, { Masonry.Crown(styleName, n) } }
			for _, b in ipairs(bays) do
				if pause then pause() end
				table.insert(parts, { Masonry.Bay(styleName, b[1], b[2], b[4], b[5], b[6]), 0, b[3] })
			end
			if pause then pause() end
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
		put(("Bay_%s_%s%d.%d.%d%s"):format(styleName, b[1], b[2], b[4], b[5], b[6] or b[7] and "." .. b[7] or ""), b[3], function()
			return Masonry.Bay(styleName, b[1], b[2], b[4], b[5], b[6], b[7])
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
	styleName = Masonry.Near(styleName) -- (the same in every stonework that is like it: no new looks)
	for _, h in ipairs(ways.Up or {}) do
		local lean = h.Lean or 0
		local free = lean == 0
		local turn = ({ [0] = 0, 2, 3, 0, 1 })[lean]
		add(("Ladder%d_%s%s"):format(from, styleName, free and "_Free" or ""), function() return Masonry.Ladder(styleName, from, free) end,
			turn, h[1] + ((turn == 1 or turn == 2) and HATCH or 0), h[2] + ((turn == 2 or turn == 3) and HATCH or 0))
	end
end
local function decks(add, styleName: string, n: number, round: boolean, ways)
	styleName = Masonry.Near(styleName)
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
	for _, p in ipairs(ways.Posts or {}) do -- (a leg of a bridge stands there)
		for x = p[1], p[1] + 1 do for z = p[2], p[2] + 1 do cells[z * 64 + x] = nil end end
	end
	return cells, slanted, S
end

local function rim(add, styleName: string, shape: string, ways)
	local cells, slanted, S = railsOf(shape, ways)
	if not S then return end
	local form, own = ways.Trim.Teeth, styleName
	if form ~= ways.Trim.Own.Teeth then styleName ..= ":" .. form end -- (only in the names)
	local w, d = S.Cells[1], S.Cells[3]
	local function run(s, u, long)
		-- in lengths that begin where the pattern does, so that there are few looks
		while long > 0 do
			local phase = u % 6
			local n = phase > 0 and min(long, 6 - phase) or long >= 6 and long - long % 6 or long
			if phase == 3 and long % 6 == 0 then n = long end -- (between two corners)
			local turn, x, z = onSide(s, u, w, d)
			add(("Rim%d.%d_%s"):format(n, phase, styleName), function() return Masonry.Rim(own, n, phase, form) end, turn, x, z, true)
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
					add(("RimSlant%d_%d.%d_%s"):format(edge, a, b, styleName), function() return Masonry.RimSlant(own, edge == 2, a, b, form) end, 0, 0, 0, true)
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
				add("RimCorner_" .. styleName, function() return Masonry.RimCorner(own, form) end, turn, x, z, true)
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
				local trim = ways.Trim
				local tag = trim.Sign == trim.Own.Sign and trim.Flag == trim.Own.Flag and "" or "~" .. trim.Flag .. "." .. (trim.Sign or "")
				recolored(add("GateCrest_" .. own, function() return Masonry.GateCrest(own, trim.Sign) end, turn, x, z, true), tag, { Cloth = "Cloth~" .. trim.Flag, ClothTrim = "Mark~" .. trim.Flag })
				run(s, 18, b - 17)
			else
				run(s, a, b - a + 1)
			end
		end)
	end
	if round then
		local near, under = {}, ways.Covered or {} -- (steps that something stands on)
		for key in pairs(cells) do near[key] = true end
		for j = 0, 15 do
			local a = j * math.pi / 8
			local x, z = w / 2 + math.sin(a) * (w / 2 - 0.5), d / 2 - math.cos(a) * (d / 2 - 0.5)
			local found = 0
			for dx = -1, 1 do for dz = -1, 1 do if near[floor(z + dz) * 64 + floor(x + dx)] then found += 1 end end end
			local s, k = j // 4 + 1, j % 4
			local flat = k == 0 and ways.Flat[s]
			for t = -2.6, 2.6, 1.3 do -- (the whole tooth has to be free)
				for _, r in ipairs({ w / 2 + 0.2, w / 2 - 1.2 }) do
					local tx, tz = w / 2 + math.sin(a) * r + math.cos(a) * t, d / 2 - math.cos(a) * r + math.sin(a) * t
					if under[Grid.Key(floor(tx / B.Step), floor(tz / B.Step))] then flat = true end
					for _, p in ipairs(ways.Posts or {}) do if tx > p[1] - 0.6 and tx < p[1] + 2.6 and tz > p[2] - 0.6 and tz < p[2] + 2.6 then flat = true end end
				end
			end
			if found > 0 and not flat then
				local turn, sx, sz = onSide(s, 0, w, d)
				add(("RimRound%d_%s"):format(k, styleName), function() return Masonry.RimRound(own, k, form) end, turn, sx, sz, true)
			end
		end
	end
end

local function pointed(put, styleName: string, shape: string, ways)
	styleName = Masonry.Near(styleName)
	local trim = ways.Trim
	local form = trim.Roof ~= "Cone" and trim.Roof or nil
	local function add(...) return painted(put(...), trim) end
	local S = B.Shapes[shape]
	local w, d = S.Cells[1], S.Cells[3]
	if S.Body == "Round" then
		for s = 1, 4 do
			local turn, x, z = onSide(s, 0, w, d)
			add(("Cone%s_%s"):format(form or "", styleName), function() return Masonry.Cone(styleName, form) end, turn, x, z, true)
		end
		local free = {}
		for j = 0, 15 do free[j] = ways.Eaves == nil end
		for _, r in ipairs(ways.Eaves and ways.Eaves[1] or {}) do free[r[1]] = true end
		for s = 1, 4 do
			local turn, x, z = onSide(s, 0, w, d)
			local j = (s - 1) * 4
			if free[j] and free[j + 1] and free[j + 2] and free[j + 3] then
				add("ConeEave_" .. styleName, function() return Masonry.ConeEave(styleName) end, turn, x, z, true)
			else
				for k = 0, 3 do
					if free[j + k] then add(("ConeEave%d_%s"):format(k, styleName), function() return Masonry.ConeEave(styleName, k) end, turn, x, z, true) end
				end
			end
		end
		return
	end
	add(("Roof%s%dx%d_%s"):format(form or "", w, d, styleName), function() return Masonry.Roof(styleName, w, d, form) end, 0, 0, 0, true)
	-- a side's eaves, from its left end; they end where a part stands beside it
	local free = {}
	for s = 1, 4 do
		local n = (s == 1 or s == 3) and w or d
		free[s] = ways.Eaves == nil and { { 0, n } } or {}
		for _, r in ipairs(ways.Eaves and ways.Eaves[s] or {}) do
			local a = fromLeft(s, r[1], r[2] - r[1], w, d)
			table.insert(free[s], { a, a + r[2] - r[1] })
		end
	end
	for s = 1, 4 do
		local n, before = (s == 1 or s == 3) and w or d, (s + 2) % 4 + 1
		local corner, last = false, false
		for _, r in ipairs(free[s]) do
			local turn, x, z = onSide(s, r[1], w, d)
			add(("Eave%d_%s"):format(r[2] - r[1], styleName), function() return Masonry.Eave(styleName, r[2] - r[1]) end, turn, x, z, true)
			corner = corner or r[1] == 0
		end
		for _, r in ipairs(free[before]) do last = last or r[2] == ((before == 1 or before == 3) and w or d) end
		if corner and last then
			local turn, x, z = onSide(s, 0, w, d)
			add("EaveCorner_" .. styleName, function() return Masonry.EaveCorner(styleName) end, turn, x, z, true)
		end
	end
end

---------------------------------------------------------------- the shapes
local Shape = {}
local doorsOn

-- brackets under a part that sticks out over this one
local function jetties(add, styleName: string, ways, S)
	local w, d = S.Cells[1], S.Cells[3]
	for s = 1, 4 do
		local n = (s == 1 or s == 3) and w or d
		for _, j in ipairs(ways.Juts and ways.Juts[s] or {}) do
			local long = j[2] - j[1]
			local from = fromLeft(s, j[1], long, w, d)
			local far, deep, name, same = {}, 0, {}, 0
			for u = 0, long - 1 do
				local r = j[3]
				if j[4] then -- a round tower's edge
					local t = from + u + 0.5 - (s <= 2 and j[4] or n - j[4])
					r = min(r, max(0, floor(math.sqrt(max(0, B.Shapes.TowerRound.Cells[1] ^ 2 / 4 - t * t)) - j[5] - 0.2)))
				end
				if r == far[u] then same += 1 else
					if u > 0 then table.insert(name, same .. "x" .. far[u]) end
					same = 1
				end
				far[u + 1], deep = r, max(deep, r)
			end
			if deep == 0 then continue end
			table.insert(name, same .. "x" .. far[long])
			-- where the brackets are: none before a doorway; beside a gate's arch, not over it
			local a, b, list, posts = max(from, 0), min(from + long, n), {}, {}
			if S.Gate and (s == 1 or s == 3) then
				list = { 0, 4, n - 6, n - 2 }
			else
				local count = b - a < 5 and 1 or max(2, floor((b - a) / 6 + 0.5) + 1)
				for k = 1, count do list[k] = count == 1 and a or a + floor((b - a - 2) * (k - 1) / (count - 1) + 0.5) end
			end
			for _, u in ipairs(list) do
				local free = u >= a and u + 2 <= b and far[u - from + 1] > 0 and far[u - from + 2] > 0
				for _, gun in ipairs(ways.Guns and ways.Guns[s] or {}) do -- (a turret hangs there: no bracket in it, nor right beside it)
					local g = fromLeft(s, gun[1], gun[2] - gun[1], w, d)
					free = free and (u + 2 < g or u > g + gun[2] - gun[1] or gun[3] <= Masonry.JettyFoot(min(far[u - from + 1], far[u - from + 2])))
				end
				for _, door in ipairs(doorsOn(ways, s, w, d)) do free = free and (u + 2 < door[1] or u > door[1] + (door.Wide or DOOR)) end
				if free then table.insert(posts, u - from) end
			end
			local before = false -- does the slab of the side before come round the corner?
			for _, k in ipairs(ways.Juts[(s + 2) % 4 + 1] or {}) do
				local p = (s + 2) % 4 + 1
				before = before or from == 0 and not k[4] and (p <= 2 and k[2] > ((p == 1) and w or d) or p > 2 and k[1] < 0)
			end
			local turn, x, z = onSide(s, from, w, d)
			local px, pz = place(turn, x, z, 0, -deep)
			local wall = min(long, n - from)
			add(("Jetty%s_%s_%s%s%s"):format(table.concat(name, "."), styleName, table.concat(posts, "."), wall < long and "E" .. long - wall or "", before and "J" or ""), function()
				return Masonry.Jetty(styleName, far, posts, wall, before)
			end, turn, px, pz)
		end
	end
end

function doorsOn(ways, s: number, w: number, d: number)
	local list = {}
	for _, door in ipairs(ways.Doors or {}) do
		if door[1] == s then table.insert(list, { fromLeft(s, door[2], DOOR, w, d) }) end
	end
	for _, door in ipairs(ways.Walled or {}) do
		if door[1] == s then table.insert(list, { fromLeft(s, door[2], DOOR, w, d), Walled = true }) end
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	for k = #list, 2, -1 do -- two that overlap (onto two walks side by side) are one wide one
		local a, b = list[k - 1], list[k]
		if b[1] < a[1] + DOOR then
			if a.Walled == b.Walled then
				a.Wide = b[1] + (b.Wide or DOOR) - a[1]
				table.remove(list, k)
			else
				table.remove(list, a.Walled and k - 1 or k) -- (the open one)
			end
		end
	end
	return list
end
-- the stretches of a side that a part touches, from the left
function besideOn(ways, s: number, w: number, d: number)
	local list = {}
	for _, r in ipairs(ways.Joins and ways.Joins[s] or {}) do
		local a = fromLeft(s, r[1], r[2] - r[1], w, d)
		table.insert(list, { a, a + r[2] - r[1] })
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	return list
end
-- does a part of the same storey touch side s?
local function joined(ways, s: number): boolean
	local list = ways.Joins and ways.Joins[s]
	return list ~= nil and #list > 0
end

CastleShapes.Joined = joined

-- (a storey with another one on it hangs half as many banners: a tower full of them is wallpaper)
local function lower(ways): boolean return ways.Covered ~= nil and next(ways.Covered) ~= nil end

local function square(add, styleName, variant, ways, S)
	local n, trim = S.Cells[1], ways.Trim
	local all = trim.Full and not lower(ways)
	for s = 1, 4 do
		local doors, beside = doorsOn(ways, s, n, n), besideOn(ways, s, n, n)
		side(add, styleName, n, s, doors, beside, variant)
		-- narrow banners beside its windows and doors: in stone, or when the player chose some
		if trim.Sign and (trim.Full or Masonry.Near(styleName) == "Stone") then
			for _, b in ipairs(baysOf(styleName, n, doors, beside, (s + variant) % Data.Variants)) do
				local mid = b[3] + (b[2] - 1) // 2
				if b[1] == "Plain" and b[2] >= 5 and (all or b[6] == "B") and roomFor(ways, s, mid - 3, mid + 3, n, n) then hang(add, trim, s, mid, n, n) end
			end
		end
	end
	decks(add, styleName, n, false, ways)
	ladders(add, styleName, ways, 1)
end
Shape.Room, Shape.TowerSquare = square, square

function Shape.TowerRound(add, styleName, variant, ways, S)
	local n = S.Cells[1]
	ways.Flat = {}
	for s = 1, 4 do
		local door = doorsOn(ways, s, n, n)[1]
		ways.Flat[s] = door and { door[1] - (n - FLAT) / 2, door.Walled } or joined(ways, s) and {} or nil
	end
	for s = 1, 4 do
		local flat = ways.Flat[s]
		local turn, x, z = onSide(s, 0, n, n)
		if flat then
			local t, fx, fz = onSide(s, (n - FLAT) / 2, n, n)
			local left, walled = flat[1], flat[2]
			add(("Flat%s%s_%s"):format(left or "", walled and "W" or "", styleName), function() return Masonry.Flat(styleName, left, walled) end, t, fx, fz)
		else
			add("FacetWindow_" .. styleName, function() return Masonry.Facet(styleName, "Window") end, turn, x, z)
		end
		local a, b = flat ~= nil, ways.Flat[s % 4 + 1] ~= nil
		local orn = (s + variant) % 2 == 0 and "A" or "B"
		add(("Arc%s%s%s_%s"):format(a and "F" or "O", b and "F" or "O", orn, styleName), function() return Masonry.Arc(styleName, a, b, orn) end, turn, x, z)
		-- a banner between two windows, when the player chose one; not beside a part that is wider than the flat stretch it joins
		local trim = ways.Trim
		if trim.Full and trim.Sign and (orn == "A" or not lower(ways)) and roomFor(ways, s, (n + FLAT) // 2 + 1, n, n, n) and roomFor(ways, s % 4 + 1, 0, (n - FLAT) // 2 - 2, n, n) then
			add(("BannerRound_%s.%s"):format(trim.Flag, trim.Sign), function() return Masonry.Banner(trim.Flag, trim.Sign, Masonry.Flats + 3) end, turn, x, z)
		end
	end
	decks(add, styleName, n, true, ways)
	ladders(add, styleName, ways, 1)
end

function Shape.Wall(add, styleName, variant, ways, S)
	local a, b = not joined(ways, 4), not joined(ways, 2)
	add(("Wall%s%s_%s_%d"):format(a and "F" or "J", b and "F" or "J", styleName, variant), function(pause) return Masonry.Wall(styleName, variant, a, b, pause) end)
	local trim, w, d = ways.Trim, S.Cells[1], S.Cells[3]
	for k, s in ipairs({ 1, 3 }) do
		local at = trim.Sign and Masonry.BannerAt(styleName, variant, k == 2, trim.Full)
		if at then
			local mid = fromLeft(s, at, 1, w, d)
			if roomFor(ways, s, mid - 5, mid + 5, w, d) then hang(add, trim, s, mid, w, d, trim.Sign) end
		end
	end
end
function Shape.SlantWall(add, styleName, variant, ways)
	add(("Slant_%s_%d"):format(styleName, variant), function(pause) return Masonry.Slant(styleName, variant, pause) end)
	local trim, under = ways.Trim, false
	for s = 1, 4 do under = under or ways.Juts ~= nil and ways.Juts[s] ~= nil and #ways.Juts[s] > 0 or ways.Rises ~= nil and ways.Rises[s] ~= nil end
	for k = 1, 2 do
		if trim.Sign and not under and Masonry.BannerAt(styleName, variant, k == 2, trim.Full) then
			add(("BannerSlant%d_%s.%s"):format(k, trim.Flag, trim.Sign), function()
				return Masonry.Banner(trim.Flag, trim.Sign, Masonry.Slanted, Masonry.SlantLong // 2 - 1, k == 2)
			end)
		end
	end
end

function Shape.Bridge(add, styleName, _, ways, S)
	local a, b = ways.Joins and not joined(ways, 4), ways.Joins and not joined(ways, 2)
	add(("Bridge%s%s_%s"):format(a and "F" or "J", b and "F" or "J", styleName), function() return Masonry.Bridge(styleName, a, b) end)
	for _, s in ipairs({ 4, 2 }) do
		if ways.Joins == nil or joined(ways, s) then
			add("Haunch_" .. styleName, function() return Masonry.Haunch(styleName) end, s == 2 and 2 or 0, s == 2 and S.Cells[1] or 0, s == 2 and S.Cells[3] or 0)
		end
	end
	for _, leg in ipairs(ways.Legs or {}) do -- (a pair, one under each edge of the deck)
		for _, turn in ipairs(leg[2] == 1 and { 1, 2 } or { 0, 3 }) do
			add("Leg_" .. styleName, function() return Masonry.Leg(styleName) end, turn, leg[1], (turn == 2 or turn == 3) and S.Cells[3] or 0)
		end
	end
end
function Shape.Stairs(add, styleName)
	add("Stairs_" .. styleName, function() return Masonry.Stairs(styleName) end)
end

function Shape.Gate(add, styleName, _, ways, S)
	local w, d = S.Cells[1], S.Cells[3]
	for _, turn in ipairs({ 0, 2 }) do
		flagged(add("GateFace_" .. styleName, function() return Masonry.GateFace(styleName) end, turn, turn == 2 and w or 0, turn == 2 and d or 0), ways.Trim)
		local s = turn == 0 and 4 or 2
		-- (the post is the left one, turned for the right: its first cell from the front face on)
		local from, walled
		for k, list in ipairs({ ways.Doors or {}, ways.Walled or {} }) do
			for _, door in ipairs(list) do
				if door[1] == s and not from then from, walled = s == 4 and door[2] - 1 or d - door[2] - DOOR - 1, k == 2 end
			end
		end
		add(("GatePost%s%s_%s"):format(from or "", walled and "W" or "", styleName), function() return Masonry.GatePost(styleName, from, walled) end, turn, turn == 2 and w or 0, turn == 2 and d - 1 or 1)
	end
	local up = ways.Up or {}
	add(("GateTop_%s%s"):format(styleName, #up > 0 and "_" .. holesName(up) or ""), function() return Masonry.GateTop(styleName, up) end, 0, 0, 1)
	for k = 1, Masonry.Grates do
		add(("Grate%d_%s"):format(k, Masonry.Near(styleName)), function() return Masonry.Grate(Masonry.Near(styleName), k) end, 0, S.Inside[1], 2).Lift = S.Ceiling - 3 * (k - 1)
	end
	ladders(add, styleName, ways, 0)
end

-- the looks that go down to the foot of a wall
local FOOT = { "Side", "Corner", "Bay", "Facet", "Arc", "Flat", "Wall", "Slant", "GateFace", "GatePost", "Leg", "Stairs" }
local function raised(list, styleName: string) -- a part that stands on another one: Data.Upper
	local other = Data.Upper[styleName]
	for _, e in ipairs(other and list or {}) do
		local down = false
		for _, name in ipairs(FOOT) do down = down or e.Name:sub(1, #name) == name end
		if down then
			local lay = e.Lay
			e.Name ..= "_High"
			e.Lay = function(pause)
				local L = lay(pause)
				for _, st in ipairs(L.Stones) do
					local role = other[st.Role]
					if role then st.Role, st.Shade = role, (st.Shade - 1) % L.colors(role) + 1 end
				end
				return L
			end
		end
	end
end

-- which of its looks a part has, by its number
function CastleShapes.Variant(shape: string, seed: any): number
	return floor(math.abs(tonumber(seed) or 0)) % (shape == "Wall" and Data.Faces or Data.Variants)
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
	local trim = ways.Trim or ownTrim(styleName)
	ways.Trim = trim
	Shape[shape](add, styleName, variant, ways, S)
	if ways.High then raised(list, styleName) end
	jetties(add, styleName, ways, S)
	if ways.Bare then return list end
	local w, d = S.Cells[1], S.Cells[3]
	if ways.Pointed then
		pointed(add, styleName, shape, ways)
		if trim.Full and trim.Sign then
			local row, x, z = Masonry.RoofTop(trim.Roof, S.Body ~= "Round" and w or nil, d)
			local dome = trim.Roof == "Dome"
			add(("Pennant%d%s_%s"):format(row, dome and "S" or "", trim.Flag), function() return Masonry.Pennant(trim.Flag, row, dome) end, 0, x, z, true)
		end
		return list
	end
	rim(add, styleName, shape, ways)
	if not trim.Sign or not S.Gate and (ways.Room or not (trim.Full and S.Body == "Hollow")) then return list end
	-- flags on the two front corners of a gate, or a big one on a corner of a room (not of a special
	-- one, ways.Room: its chimney, sails or tank are up there), where there are battlements to stand behind
	local corners = {}
	for _, e in ipairs(list) do if e.Name:match("^RimCorner") then corners[e.Turn] = true end end
	local under = ways.Covered or {} -- (nor under what stands there)
	local at = Masonry.Behind(trim.Teeth)
	local function free(turn: number, long: number): boolean -- its corner, and so many steps along the way it flies
		if not corners[turn] then return false end
		local _, x, z = onSide(turn + 1, 0, w, d)
		for k = 0, long - 1 do
			local px, pz = place(turn, x, z, k * B.Step + 1, 1)
			if under[Grid.Key(px // B.Step, pz // B.Step)] then return false end
		end
		return true
	end
	if S.Gate then
		for turn = 0, 1 do
			if free(turn, 3) then
				flagged(add("GateFlag_" .. styleName .. (at ~= Masonry.Behind(trim.Own.Teeth) and ":" .. at or ""), function() return Masonry.GateFlag(styleName, at) end, turn, turn == 1 and w or 0, 0, true), trim)
			end
		end
		return list
	end
	for _, turn in ipairs({ 2, 3, 1, 0 }) do
		if free(turn, 5) then
			local _, x, z = onSide(turn + 1, 0, w, d)
			add(("Flag%d_%s.%s"):format(at, trim.Flag, trim.Sign), function() return Masonry.Flag(trim.Flag, trim.Sign, at) end, turn, x, z, true)
			break
		end
	end
	return list
end

---------------------------------------------------------------- what a room's inside has
-- The doorways and windows of each side as they are laid (above): Openings[side] = { Doors = { { middle, wide, Walled = } }, Windows =
-- { { middle, wide, first row, last row } } }: cells from the side's middle, to the right as one sees it from INSIDE; Flat[side]
-- = true: a round tower's straight sides
function CastleShapes.Openings(shape: string, styleName: string, variant: number, ways)
	local S = B.Shapes[shape]
	local w, d = S.Cells[1], S.Cells[3]
	local out, flats = {}, {}
	for s = 1, 4 do
		local n, at = (s == 1 or s == 3) and w or d, { Doors = {}, Windows = {} }
		out[s] = at
		local function add(list, u, wide, a, b) -- (from the left as seen from outside)
			local e = { n / 2 - u - wide / 2, wide, a, b }
			table.insert(list, e)
			return e
		end
		if S.Ends and table.find(S.Ends, s) then continue end -- (a gate's passage is open there)
		local doors = doorsOn(ways, s, w, d)
		if S.Body == "Round" then
			flats[s] = doors[1] ~= nil or joined(ways, s) or nil
			local O = Masonry.Openings.Slim
			if not flats[s] then add(at.Windows, (n - O.Width) / 2, O.Width, O.From, O.To) end
			doors = { doors[1] }
		elseif S.Gate then
			local first = nil -- (it has one a side, an open one before a walled one)
			for _, door in ipairs(doors) do if not first or first.Walled and not door.Walled then first = door end end
			doors = { first }
		else
			local O = Masonry.Openings.Window
			for _, b in ipairs(baysOf(styleName, n, doors, besideOn(ways, s, w, d), variant)) do
				if b[1] == "Window" then add(at.Windows, b[3] + (b[2] - O.Width) // 2, O.Width, O.From, O.To) end
			end
		end
		for _, door in ipairs(doors) do add(at.Doors, door[1], door.Wide or DOOR).Walled = door.Walled end
	end
	return out, S.Body == "Round" and flats or nil
end

-- the turned grids of a part: [f] = { X, Z, Yaw, Edge }
local frames = {}
function CastleShapes.Frames(shape: string)
	local body = B.Shapes[shape].Body
	if frames[body] == nil then
		if body == "Round" then
			frames[body] = table.create(Masonry.Facets)
			for j = 1, Masonry.Facets do frames[body][j] = Masonry.FacetFrames[j - 1] end
			for f, frame in pairs(Masonry.FlatFrames) do frames[body][f] = frame end -- (for the banners before them)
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
	local first = f <= Masonry.Facets and 1 or f > Masonry.Flats and Masonry.Flats + 1 or nil
	return first and (f - first + turn * Masonry.Facets // 4) % Masonry.Facets + first or f
end

return CastleShapes
