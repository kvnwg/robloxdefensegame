-- CastleMasonry: what the cubes of a castle part are laid as (no Instances; colours and sizes in Data.CastleParts). User
-- request 2026-12-31: "make the structures have more cubes": the small cubes show as masonry (stones of different sizes,
-- plinths, buttresses, corbels, arched doors and windows, beams and braces, tiled roofs, panelled rooms), not as a finer grid.
-- Only Util.CastleParts uses it.
--
--   CastleMasonry.Wall(style, variant, pause?) -> lay           a wall: both faces, the walk on top, rubble inside
--   CastleMasonry.Side(style, kind, variant, pause?) -> lay     one side of a room, with a "Door" or a "Window" in its middle, laid as
--     the front one. The other three are the same turned round. They go round a room like the sails of a windmill: a side has the
--     corner at its left and ends where the next side's corner begins
--   CastleMasonry.Floor(style, hole) -> lay                     a room's floor; hole = the ladder from below comes up through it
--   CastleMasonry.Ceiling(style, hatch) -> lay                  its ceiling with the beams; hatch = a hole in it, and the ladder up
--   CastleMasonry.Top(shape, style, roof) -> lay                what rises above a part: battlements or a pointed roof
--     lay.Stones[s] = { Role, Shade, Tint, Inset, Out, Low, X0, Y0, Z0, X1, Y1, Z1 }: a box of cells (0 = left, bottom, front)
--       that looks like one stone. Out = the ways it faces (WAYS, added up): there it lies Inset studs back from its cells' edge.
--       Show = it shows although cubes lie all round it
--     lay.At[key(x, y, z)] = the stone in a cell, or CastleMasonry.Away: a cube of another of these is always there. What the
--       others have beside a lay never depends on which of them it is, so any side goes with any floor, ceiling and other side.
--
-- How it works: details are laid first, the plain wall fills what is left. A side of a part is a "face" with its own
-- coordinates: u along it, y up, d cubes deep (0 = the outer cube, 1 = the inner one of a room's wall).
-- The rows follow from the height (planOf) and are the same for every style and shape so that parts line up: the foot, the wall, a
-- string course (a door's keystone sits in it), what carries the top (corbels, joists), the band, the walk.
local Data = require(script.Parent.Parent:WaitForChild("Data"):WaitForChild("CastleParts"))

local CastleMasonry = {}

local floor, min, max = math.floor, math.min, math.max
local WAYS = { XMinus = 1, XPlus = 2, Down = 4, Up = 8, ZMinus = 16, ZPlus = 32 }
local ALL, SIDEWAYS = 63, 1 + 2 + 16 + 32
CastleMasonry.Ways = WAYS

---------------------------------------------------------------- random numbers that are the same everywhere
local function newRng(text: string)
	local h = 17
	for i = 1, #text do h = (h * 31 + string.byte(text, i)) % 1000003 end
	local s = (h * 7919 + 104729) % 2147483646 + 1
	local function unit(): number
		s = (s * 16807) % 2147483647
		return (s - 1) / 2147483646
	end
	for _ = 1, 3 do unit() end
	return unit
end

-- A role's colours in a style: its own, else those of the role it stands for (Data.RoleOf, step by step), else the wall's
function CastleMasonry.ColorsOf(style, role: string)
	while role and not style[role] do role = Data.RoleOf[role] end
	return style[role or "Wall"]
end

-- cells from -4 to 59 along each way
function CastleMasonry.Key(x: number, y: number, z: number): number
	return (x + 4) + 64 * ((y + 4) + 64 * (z + 4))
end
local keyOf = CastleMasonry.Key

---------------------------------------------------------------- laying stones
local HOLD = -1 -- a cell that stays empty
local AWAY = -2 -- a cell where a cube of another look is, whichever that is
CastleMasonry.Away = AWAY

local function newLay(styleName: string, seedText: string)
	local L = { At = {}, Stones = {}, Rand = newRng(seedText), StyleName = styleName, Style = Data.Styles[styleName] }
	local at, rand, style = L.At, L.Rand, L.Style
	local lastOf = {}

	function L.colors(role): number
		return #CastleMasonry.ColorsOf(style, role)
	end
	function L.free(x, y, z): boolean
		return at[keyOf(x, y, z)] == nil
	end
	local function mark(what, x0, y0, z0, x1, y1, z1)
		for x = x0, x1 do for y = y0, y1 do for z = z0, z1 do at[keyOf(x, y, z)] = what end end end
	end
	function L.hold(...) mark(HOLD, ...) end
	function L.away(...) mark(AWAY, ...) end
	-- one stone over these cells; where some are taken, a few smaller ones over the free ones
	function L.stone(role, x0, y0, z0, x1, y1, z1, o)
		o = o or {}
		if x0 > x1 then x0, x1 = x1, x0 end
		if z0 > z1 then z0, z1 = z1, z0 end
		local free, taken = 0, 0
		for x = x0, x1 do
			for y = y0, y1 do
				for z = z0, z1 do
					if at[keyOf(x, y, z)] == nil then free += 1 else taken += 1 end
				end
			end
		end
		if free == 0 then return nil end
		if taken > 0 then
			local function open(xa, ya, za, xb, yb, zb): boolean
				for x = xa, xb do for y = ya, yb do for z = za, zb do if at[keyOf(x, y, z)] ~= nil then return false end end end end
				return true
			end
			for x = x0, x1 do
				for y = y0, y1 do
					for z = z0, z1 do
						if open(x, y, z, x, y, z) then
							local xb, yb, zb = x, y, z
							while yb < y1 and open(x, yb + 1, z, x, yb + 1, z) do yb += 1 end
							while xb < x1 and open(xb + 1, y, z, xb + 1, yb, z) do xb += 1 end
							while zb < z1 and open(x, y, zb + 1, xb, yb, zb + 1) do zb += 1 end
							L.stone(role, x, y, z, xb, yb, zb, o)
						end
					end
				end
			end
			return nil
		end
		local n = L.colors(role)
		local shade = o.Shade
		if not shade then
			shade = 1 + floor(rand() * n)
			if n > 1 and shade == lastOf[role] then shade = shade % n + 1 end
		end
		lastOf[role] = shade
		local stone = {
			Role = role, Shade = shade, Tint = o.Tint or rand() * 2 - 1, Inset = o.Inset or 0, Out = o.Out or 0, Low = o.Low or nil, Show = o.Show or nil,
			X0 = x0, Y0 = y0, Z0 = z0, X1 = x1, Y1 = y1, Z1 = z1,
		}
		table.insert(L.Stones, stone)
		local id = #L.Stones
		for x = x0, x1 do for y = y0, y1 do for z = z0, z1 do at[keyOf(x, y, z)] = id end end end
		return stone
	end
	function L.shadeAt(x, y, z): number?
		local s = at[keyOf(x, y, z)]
		return s and s > 0 and L.Stones[s].Shade or nil
	end
	-- lengths that add up to n, each from `least` to `most` (a rest too short goes to the one before)
	function L.cut(n: number, least: number, most: number): { number }
		local list = {}
		while n > 0 do
			local k = min(n, least + floor(rand() * (most - least + 1)))
			if n - k > 0 and n - k < least then k = n <= most and n or max(least, n - least) end
			table.insert(list, k)
			n -= k
		end
		return list
	end
	return L
end

-- One side of a part of nx by nz cells. shape "Wall": side 1 or 3, all of its length. "Side": a room's front, from its left corner
-- on; "Inside": the same seen from the room (the inner cubes).
-- F.N = its length; F.A to F.B = what lies between the corners; the corners themselves are Corner's (rows of the wall) or course's
local function newFace(L, nx, nz, s, shape: string)
	local room, layer = shape ~= "Wall", shape == "Inside" and 1 or 0
	local F = { N = nx, L = L, A = room and 2 or 0, B = room and nx - 3 or nx - 1 }
	local out = shape == "Inside" and WAYS.ZPlus or (s == 1 and WAYS.ZMinus or WAYS.ZPlus)
	local function cell(u, d)
		if s == 1 then return u, d end
		return u, nz - 1 - d
	end
	function F.free(u, y, d): boolean
		local x, z = cell(u, layer + (d or 0))
		return u >= 0 and u < F.N and L.free(x, y, z)
	end
	-- o = { Inset, Shade, Low, D = first cube deep, Deep = how many cubes deep }
	function F.stone(role, u0, u1, y0, y1, o)
		o = o or {}
		local d0 = layer + (o.D or 0)
		local x0, z0 = cell(u0, d0)
		local x1, z1 = cell(min(u1, F.N - 1), d0 + (o.Deep or 1) - 1)
		return L.stone(role, x0, y0, z0, x1, y1, z1, { Inset = o.Inset, Shade = o.Shade, Low = o.Low, Out = o.Out or out })
	end
	-- the same at both ends of the side
	function F.both(role, u0, u1, y0, y1, o)
		F.stone(role, u0, u1, y0, y1, o)
		F.stone(role, F.N - 1 - u1, F.N - 1 - u0, y0, y1, o)
	end
	function F.hold(u0, u1, y0, y1, deep)
		local x0, z0 = cell(u0, 0)
		local x1, z1 = cell(u1, deep - 1)
		L.hold(min(x0, x1), y0, min(z0, z1), max(x0, x1), y1, max(z0, z1))
	end
	function F.clear(u, y, deep) -- cells that were held are free again
		for d = 0, deep - 1 do
			local x, z = cell(u, d)
			L.At[keyOf(x, y, z)] = nil
		end
	end
	function F.shade(u, y): number?
		local x, z = cell(u, layer)
		return L.shadeAt(x, y, z)
	end
	-- a course of stones all along the side, h rows high, wherever that many are free; a room's begins with a block round the corner
	function F.course(role, y, h, least, most, o)
		o = o or {}
		local u, last = F.A, F.B
		if shape == "Side" then
			L.stone(role, 0, y, 0, 0, y + h - 1, 1, { Inset = o.Inset, Shade = o.Shade, Out = WAYS.XMinus + WAYS.ZMinus })
			u = 1
		end
		local function open(at): boolean
			for yy = y, y + h - 1 do if not F.free(at, yy) then return false end end
			return true
		end
		while u <= last do
			local k = 0
			while u + k <= last and open(u + k) do k += 1 end
			for _, w in ipairs(L.cut(k, least, most)) do
				F.stone(role, u, u + w - 1, y, y + h - 1, o)
				u += w
			end
			if k == 0 then u += 1 end
		end
	end
	-- a post of stones one over the other
	function F.post(role, u0, u1, y0, y1, least, most, o)
		local y = y0
		for _, k in ipairs(L.cut(y1 - y0 + 1, least, most)) do
			F.stone(role, u0, u1, y, y + k - 1, o)
			y += k
		end
	end
	-- What is still free of rows y0..y1 becomes wall. blocks = { { wide, high, weight } }; insets: one at random per stone
	function F.fill(role, y0, y1, blocks, insets)
		local rand = L.Rand
		local shades = L.colors(role)
		local function fits(u, y, w, h): boolean
			if u + w - 1 > F.B or y + h - 1 > y1 then return false end
			for a = 0, w - 1 do
				for c = 0, h - 1 do if not F.free(u + a, y + c) then return false end end
			end
			return true
		end
		for y = y0, y1 do
			for u = F.A, F.B do
				if F.free(u, y) then
					local w, h = 1, 1
					local can, total = {}, 0
					for _, b in ipairs(blocks) do
						if fits(u, y, b[1], b[2]) then
							table.insert(can, b)
							total += b[3]
						end
					end
					local at = rand() * total
					for _, b in ipairs(can) do
						at -= b[3]
						w, h = b[1], b[2]
						if at <= 0 then break end
					end
					local shade = 1 + floor(rand() * shades)
					for _ = 1, shades do -- never the shade of the stone beside it or under it
						if shade ~= F.shade(u - 1, y) and shade ~= F.shade(u, y - 1) and shade ~= F.shade(u + w - 1, y - 1) then break end
						shade = shade % shades + 1
					end
					F.stone(role, u, u + w - 1, y, y + h - 1, { Shade = shade, Inset = insets[1 + floor(rand() * #insets)] })
				end
			end
		end
	end
	return F
end

-- stones a wall is filled with: { wide, high, how often }
local ASHLAR = { { 3, 2, 5 }, { 2, 2, 4 }, { 4, 2, 2 }, { 3, 1, 3 }, { 2, 1, 2 }, { 1, 2, 1 }, { 1, 1, 0.5 } }
local COURSES = { { 4, 1, 4 }, { 3, 1, 3 }, { 5, 1, 2 }, { 4, 2, 3 }, { 3, 2, 3 }, { 2, 2, 2 }, { 2, 1, 1 }, { 1, 2, 1 }, { 1, 1, 0.5 } }
local SLABS = { { 3, 3, 4 }, { 4, 2, 3 }, { 3, 2, 4 }, { 2, 2, 3 }, { 1, 3, 2 }, { 1, 2, 2 }, { 2, 1, 1 }, { 1, 1, 1 } }
local PLASTER = { { 6, 3, 3 }, { 5, 3, 3 }, { 4, 3, 3 }, { 3, 3, 3 }, { 3, 2, 2 }, { 2, 3, 2 }, { 2, 2, 2 }, { 1, 3, 1 }, { 1, 2, 1 }, { 2, 1, 1 }, { 1, 1, 1 } }
local PANEL = { { 6, 4, 4 }, { 6, 3, 4 }, { 4, 4, 3 }, { 4, 3, 3 }, { 3, 4, 3 }, { 3, 3, 3 }, { 2, 4, 2 }, { 2, 3, 2 }, { 3, 2, 1 }, { 2, 2, 1 }, { 1, 4, 0.3 }, { 1, 3, 0.3 }, { 1, 2, 0.2 }, { 2, 1, 0.2 }, { 1, 1, 0.1 } } -- (plaster inside)

-- The rows of a part ny cubes high: 0 to Foot - 1 the foot, Low to High the wall (Mid = its middle row), then one row each
local function planOf(ny)
	local P = { Foot = 3, Low = 3, High = ny - 5, String = ny - 4, Carry = ny - 3, Band = ny - 2, Walk = ny - 1 }
	P.Mid = (P.Low + P.High) // 2
	return P
end

---------------------------------------------------------------- doors and windows
local ROOM = Data.Shapes.Room

-- the cells of an opening: across [a, b], rows from .. to, the top row only [ta, tb]
local function openingOf(kind: string, n: number)
	local O = ROOM[kind]
	local a = (n - O.Width) // 2
	local ta = (n - O.Arch) // 2
	return a, a + O.Width - 1, O.From, O.To, ta, ta + O.Arch - 1
end

local function opening(f, kind: string)
	local a, b, y0, y1, ta, tb = openingOf(kind, f.N)
	f.hold(a, b, y0, y1 - 1, 2)
	f.hold(ta, tb, y1, y1, 2)
	if kind == "Door" then -- the threshold, as high as the floor: rooms that join meet without a step
		f.stone("Base", a, (a + b) // 2, 0, 0, { Inset = 0 })
		f.stone("Base", (a + b) // 2 + 1, b, 0, 0, { Inset = 0 })
	end
	return a, b, y0, y1, ta, tb
end
-- the panes: they lie in the outer cube of the wall, so the frame throws a shadow on them. screen(u, y) = true for a carved
-- cube before the glass, false for a small pane beside one, nil where there is no screen
local function panes(f, a, b, y0, y1, ta, tb, screen)
	for y = y0, y1 do for u = y == y1 and ta or a, y == y1 and tb or b do f.clear(u, y, 1) end end
	local y = y0
	while y <= y1 do -- (tall panes, two cubes high)
		for u = y == y1 and ta or a, y == y1 and tb or b do
			if screen and screen(u, y) ~= nil then
				f.stone(screen(u, y) and "Screen" or "Window", u, u, y, y, { Inset = screen(u, y) and 0.34 or 0.48 })
			else
				f.stone("Window", u, u, y, min(y + 1, max(y, y1 - 1)), { Inset = 0.48 })
			end
		end
		y += (y == y1 or screen and screen(a, y) ~= nil) and 1 or min(2, max(1, y1 - y))
	end
end

-- jambs and an arch of stones round an opening, a keystone on top; from = the lowest row of the jambs
local function arch(f, a, b, from, y1, ta, tb, inset)
	f.post("Frame", a - 1, a - 1, from, y1 - 1, 1, 2, { Inset = inset })
	f.post("Frame", b + 1, b + 1, from, y1 - 1, 1, 2, { Inset = inset })
	f.stone("Frame", a - 1, ta - 1, y1, y1, { Inset = inset })
	f.stone("Frame", tb + 1, b + 1, y1, y1, { Inset = inset })
	f.stone("Frame", a, ta - 1, y1 + 1, y1 + 1, { Inset = inset + 0.05 })
	f.stone("Frame", tb + 1, b, y1 + 1, y1 + 1, { Inset = inset + 0.05 })
	f.stone("Key", ta, tb, y1 + 1, y1 + 1, { Inset = 0 })
end
-- a second row of stones round a door, standing out from the first
local function outerArch(f, role, a, b, y1, inset)
	f.post(role, a - 2, a - 2, 0, y1 + 1, 1, 3, { Inset = inset })
	f.post(role, b + 2, b + 2, 0, y1 + 1, 1, 3, { Inset = inset })
end

---------------------------------------------------------------- the four styles, outside
-- Each lays what makes one side its own, then fills the rest. what = "Wall" (a wall's long side), "Door" or "Window" (a room's).
-- What stands beside an opening is laid once and mirrored (F.both), so a side reads as one design from afar.
local Outside = {}

-- a cross-shaped arrow slit in a panel of dressed stone, its middle at u, row y
local function slit(f, u, y)
	f.both("Slit", u, u, y - 2, y + 2, { Inset = 0.62 })
	f.both("Slit", u - 1, u - 1, y, y, { Inset = 0.62 })
	f.both("Slit", u + 1, u + 1, y, y, { Inset = 0.62 })
	f.both("Trim", u - 1, u + 1, y - 3, y - 3, { Inset = 0.06 })
	f.both("Trim", u - 1, u + 1, y + 3, y + 3, { Inset = 0.06 })
	for _, d in ipairs({ -1, 1 }) do
		f.both("Trim", u + d, u + d, y - 2, y - 1, { Inset = 0.14 })
		f.both("Trim", u + d, u + d, y + 1, y + 2, { Inset = 0.14 })
	end
end

function Outside.Stone(f, what, P)
	local rand = f.L.Rand
	if what == "Door" then
		local a, b, _, y1, ta, tb = opening(f, what)
		arch(f, a, b, 0, y1, ta, tb, 0.16)
		outerArch(f, "Quoin", a, b, y1, 0.02)
		-- a banner on each side: gold rod, a gold mark on the cloth, a gold hem, two tails
		local top = P.High - 1
		local cloth, gold = { Inset = 0.1, Shade = 1 }, { Inset = 0.07 }
		f.both("ClothTrim", 2, 6, top, top, { Inset = 0.02 })
		f.both("Cloth", 3, 5, top - 1, top - 1, cloth)
		f.both("Cloth", 3, 3, top - 3, top - 2, cloth)
		f.both("ClothTrim", 4, 4, top - 3, top - 2, gold)
		f.both("Cloth", 5, 5, top - 3, top - 2, cloth)
		f.both("Cloth", 3, 5, top - 4, top - 4, cloth)
		f.both("ClothTrim", 3, 5, top - 5, top - 5, gold)
		f.both("Cloth", 3, 3, top - 6, top - 6, cloth)
		f.both("Cloth", 5, 5, top - 6, top - 6, cloth)
	elseif what == "Window" then
		local a, b, y0, y1, ta, tb = opening(f, what)
		f.stone("Hood", a - 2, (a + b) // 2, y0 - 1, y0 - 1, { Inset = 0 })
		f.stone("Hood", (a + b) // 2 + 1, b + 2, y0 - 1, y0 - 1, { Inset = 0 })
		arch(f, a, b, y0, y1, ta, tb, 0.05)
		panes(f, a, b, y0, y1, ta, tb)
		slit(f, 5, P.Mid)
	else
		for _, u in ipairs({ 2, f.N // 2 - 1, f.N - 4 }) do -- buttresses, stepping back at the top
			f.post("Quoin", u, u + 1, P.Low - 1, P.High - 3, 1, 2, { Inset = 0.02 })
			f.stone("Quoin", u, u + 1, P.High - 2, P.High - 1, { Inset = 0.13 })
			f.stone("Quoin", u, u + 1, P.High, P.High, { Inset = 0.24 })
		end
		slit(f, 7, P.Mid)
	end
	f.course("Base", 0, 2, 2, 4, { Inset = 0 })
	f.course("Base", 2, 1, 2, 4, { Inset = 0.13 })
	f.course("String", P.String, 1, 3, 5, { Inset = 0.12 })
	for u = 2, f.B, 3 do f.stone("Corbel", u, u + 1, P.Carry, P.Carry, { Inset = 0.02 }) end
	if f.A == 0 then f.stone("Corbel", 0, 0, P.Carry, P.Carry, { Inset = 0.02 }) end
	f.course("Wall", P.Carry, 1, 1, 1, { Inset = 0.42, Shade = 4 })
	f.course("Cornice", P.Band, 1, 3, 5, { Inset = 0 })
	f.course("Wall", P.Walk, 1, 2, 4, { Inset = 0.06 })
	-- moss: single cubes low on the wall, in a few clumps
	for _ = 1, 3 do
		local u = f.A + 1 + floor(rand() * (f.B - f.A - 3))
		local turn = rand() < 0.5 and 1 or -1
		for _, m in ipairs({ { 0, 0 }, { turn, 0 }, { turn, 1 }, { -turn, rand() < 0.5 and 0 or 3 }, { 2 * turn, 2 } }) do
			local at, y = u + 1 + m[1], P.Low + m[2]
			if at >= f.A and at <= f.B and f.free(at, y) then f.stone("Moss", at, at, y, y, { Inset = 0.2 + rand() * 0.08 }) end
		end
	end
	f.fill("Wall", P.Low, P.High, ASHLAR, { 0.3, 0.34, 0.38, 0.3, 0.36, 0.22 })
end

function Outside.Timber(f, what, P)
	local beam, soft = { Inset = 0.08 }, { Inset = 0.14 }
	-- a slanting beam over four rows, two cubes a step so that it holds together; way = 1 or -1
	local function slant(u, way, y)
		for i = 0, 3 do f.both("Trim", u + way * i, u + way * i, y + i, min(y + i + 1, y + 3), soft) end
	end
	if what == "Door" then
		local a, b, _, y1, ta, tb = opening(f, what)
		f.both("Trim", a - 1, a - 1, 0, y1, { Inset = 0.02 })
		f.stone("Trim", a, ta - 1, y1, y1, soft)
		f.stone("Trim", tb + 1, b, y1, y1, soft)
		f.stone("Trim", a - 1, (a + b) // 2, y1 + 1, y1 + 1, { Inset = 0 })
		f.stone("Trim", (a + b) // 2 + 1, b + 1, y1 + 1, y1 + 1, { Inset = 0 })
		-- the two leaves of the door stand open against the wall
		local w = (b - a + 1) // 2
		for _, y in ipairs({ 3, y1 - 3 }) do f.both("Trim", a - 1 - w, a - 2, y, y, { Inset = 0.04 }) end
		for k = 0, w - 1 do
			for _, r in ipairs({ { 0, 2 }, { 4, y1 - 4 }, { y1 - 2, y1 - 1 } }) do
				f.both("Shutter", a - 2 - k, a - 2 - k, r[1], r[2], { Inset = 0.12, Shade = 1 + k % 2 })
			end
		end
	elseif what == "Window" then
		local a, b, y0, y1, ta, tb = opening(f, what)
		-- a flower box under the window, shutters beside it
		f.stone("Trim", a - 1, (a + b) // 2, y0 - 2, y0 - 2, { Inset = 0 })
		f.stone("Trim", (a + b) // 2 + 1, b + 1, y0 - 2, y0 - 2, { Inset = 0 })
		for u = a - 1, b + 1 do
			local flower = u % 2 == 0
			f.stone(flower and "Flower" or "Leaf", u, u, y0 - 1, y0 - 1, { Inset = flower and 0.04 or 0.12 })
		end
		panes(f, a, b, y0, y1, ta, tb)
		f.both("Trim", a - 1, a - 1, y0, y1, soft)
		f.stone("Trim", a, ta - 1, y1, y1, soft)
		f.stone("Trim", tb + 1, b, y1, y1, soft)
		f.stone("Trim", a - 1, b + 1, y1 + 1, y1 + 1, { Inset = 0.04 })
		for k, r in ipairs({ { y0, y0 }, { y0 + 1, y0 + 2 }, { y0 + 3, y0 + 3 }, { y0 + 4, y1 - 1 }, { y1, y1 } }) do
			f.both("Shutter", a - 3, a - 2, r[1], r[2], { Inset = k % 2 == 1 and 0.14 or 0.24, Shade = 1 + (k + 1) % 2 })
		end
		-- a post, and braces that meet at it
		f.both("Trim", 6, 6, P.Low, P.High, beam)
		slant(2, 1, P.Low)
		slant(5, -1, P.Mid + 1)
		f.both("Trim", 2, 5, P.Mid, P.Mid, soft)
	else
		for _, u in ipairs({ 2, 8 }) do f.both("Trim", u, u, P.Low, P.High, beam) end
		slant(4, 1, P.Low)
		slant(7, -1, P.Mid + 1)
		-- a cross in the middle bay
		local m = f.N // 2 - 2
		for i = 0, 3 do
			f.stone("Trim", m + i, m + i, P.Low + i, P.Low + i, soft)
			f.stone("Trim", m + 3 - i, m + 3 - i, P.Low + i, P.Low + i, soft)
		end
		f.course("Trim", P.Mid, 1, 3, 5, soft)
	end
	f.course("Base", 0, 2, 2, 4, { Inset = 0 })
	f.course("Trim", 2, 1, 4, 6, { Inset = 0.04 })
	f.course("Trim", P.String, 1, 4, 6, { Inset = 0.08 })
	for u = 2, f.B, 3 do f.stone("Corbel", u, u, P.Carry, P.Carry, { Inset = 0 }) end -- the ends of the joists
	f.course("Trim", P.Carry, 1, 2, 4, { Inset = 0.24 })
	f.course("Plank", P.Band, 1, 2, 2, { Inset = 0.1 })
	f.course("Trim", P.Walk, 1, 4, 6, { Inset = 0.02 })
	f.fill("Wall", P.Low, P.High, PLASTER, { 0.36 })
end

-- a diamond of cubes round (u, y): roles by how far from its middle
local function diamond(f, u, y, roles, inset)
	local r = #roles - 1
	for dy = -r, r do
		for du = -r, r do
			local d = math.abs(du) + math.abs(dy)
			if d <= r then f.both(roles[d + 1], u + du, u + du, y + dy, y + dy, { Inset = inset }) end
		end
	end
end

function Outside.Sandstone(f, what, P)
	if what == "Wall" then
		-- a frieze of tiles: diamonds, one every six cubes
		local y0, y1 = P.Mid - 1, P.Mid + 2
		local ring = { "Cream", "Band", "Trim", "Cream" }
		for u = f.A, f.B do
			for y = y0, y1 do
				f.stone(ring[floor(math.abs(u % 6 - 2.5) + math.abs(y - (y0 + y1) / 2))], u, u, y, y, { Inset = 0.2 })
			end
		end
		f.course("Trim", y0 - 1, 1, 3, 5, { Inset = 0.1 })
		f.course("Trim", y1 + 1, 1, 3, 5, { Inset = 0.1 })
	else
		local a, b, y0, y1, ta, tb = opening(f, what)
		arch(f, a, b, what == "Door" and 0 or y0, y1, ta, tb, 0.05)
		-- a tall tiled frame round it
		for y = what == "Door" and 0 or y0 - 1, y1 + 1, 2 do f.both(y // 2 % 2 == 0 and "Band" or "Cream", a - 2, a - 2, y, min(y + 1, y1 + 1), { Inset = 0.16 }) end
		diamond(f, what == "Door" and 4 or 5, P.Mid, { "Trim", "Cream", "Band" }, 0.18)
		if what == "Window" then
			f.stone("Hood", a - 1, (a + b) // 2, y0 - 1, y0 - 1, { Inset = 0 })
			f.stone("Hood", (a + b) // 2 + 1, b + 1, y0 - 1, y0 - 1, { Inset = 0 })
			panes(f, a, b, y0, y1, ta, tb, function(u, y) if y < P.Mid then return (u + y) % 2 == 0 end return nil end) -- a carved screen before the lower half
		end
	end
	f.course("Base", 0, 2, 3, 5, { Inset = 0 })
	f.course("Base", 2, 1, 3, 5, { Inset = 0.14 })
	f.course("Trim", P.String, 1, 3, 5, { Inset = 0.12 })
	for u = 2, f.B, 3 do f.stone("Cream", u, u + 1, P.Carry, P.Carry, { Inset = 0.04 }) end -- dentils
	for u = 1, f.B, 3 do f.stone("Band", u, u, P.Carry, P.Carry, { Inset = 0.3 }) end
	f.course("Cream", P.Carry, 1, 1, 1, { Inset = 0.04 })
	f.course("Cornice", P.Band, 1, 3, 5, { Inset = 0 })
	f.course("Wall", P.Walk, 1, 3, 5, { Inset = 0.05 })
	f.fill("Wall", P.Low, P.High, COURSES, { 0.3, 0.34, 0.38 })
end

function Outside.Marble(f, what, P)
	local function pilaster(u) -- two flutes between gold
		f.both("Trim", u, u + 1, P.Low, P.Low, { Inset = 0.02 })
		f.both("Post", u, u, P.Low + 1, P.High - 1, { Inset = 0.1, Shade = 1 })
		f.both("Post", u + 1, u + 1, P.Low + 1, P.High - 1, { Inset = 0.1, Shade = 1 })
		f.both("Trim", u, u + 1, P.High, P.High, { Inset = 0.02 })
	end
	if what == "Wall" then
		pilaster(2)
		pilaster(f.N // 2 - 1)
		diamond(f, 7, P.Mid, { "Trim", "Inlay", "Post", "Inlay" }, 0.16)
	else
		local a, b, y0, y1, ta, tb = opening(f, what)
		arch(f, a, b, what == "Door" and 0 or y0, y1, ta, tb, 0.05)
		if what == "Window" then
			f.stone("Hood", a - 2, (a + b) // 2, y0 - 1, y0 - 1, { Inset = 0 })
			f.stone("Hood", (a + b) // 2 + 1, b + 2, y0 - 1, y0 - 1, { Inset = 0 })
			panes(f, a, b, y0, y1, ta, tb)
			diamond(f, 5, P.Mid, { "Trim", "Inlay", "Post" }, 0.16)
		else
			outerArch(f, "Post", a, b, y1, 0.02)
			diamond(f, 4, P.Mid, { "Trim", "Inlay", "Post" }, 0.16)
		end
	end
	f.course("Base", 0, 2, 3, 5, { Inset = 0 })
	f.course("Trim", 2, 1, 4, 6, { Inset = 0.12 })
	f.course("Post", P.String, 1, 3, 5, { Inset = 0.1 })
	for u = 1, f.B, 4 do f.stone("Post", u, u + 1, P.Carry, P.Carry, { Inset = 0.06 }) end -- dentils
	for u = 3, f.B, 4 do f.stone("Wall", u, u + 1, P.Carry, P.Carry, { Inset = 0.4 }) end
	f.course("Wall", P.Carry, 1, 1, 1, { Inset = 0.4 })
	f.course("Cornice", P.Band, 1, 4, 6, { Inset = 0 })
	f.course("Post", P.Walk, 1, 3, 5, { Inset = 0.1 })
	f.fill("Wall", P.Low, P.High, SLABS, { 0.3, 0.33, 0.36 })
end

-- The corner of a room, two cubes wide on both sides: blocks that reach round it in turn, a thick post, or a column.
-- block(role, y0, y1, "X" | "Z" | "Both", inset, shade?): its long way; plain(role, y0, y1, "X" | "Z", inset) = the cube beside a short one
local Corner = {
	Stone = function(block, plain, P)
		local y, k = P.Low, 0
		while y <= P.High do
			local to = min(y + 1, P.High)
			block("Quoin", y, to, k % 2 == 0 and "X" or "Z", 0.05)
			plain("Wall", y, to, k % 2 == 0 and "Z" or "X", 0.3)
			y, k = to + 1, k + 1
		end
	end,
	Timber = function(block, plain, P) block("Trim", P.Low, P.High, "Both", 0.03, 1) end,
	Sandstone = function(block, plain, P)
		local y, k = P.Low, 0
		while y <= P.High do
			local to, role = min(y + 1, P.High), k % 2 == 0 and "Wall" or "Base"
			block(role, y, to, k % 2 == 0 and "X" or "Z", 0.08)
			plain(k % 2 == 0 and "Base" or "Wall", y, to, k % 2 == 0 and "Z" or "X", 0.12)
			y, k = to + 1, k + 1
		end
	end,
	Marble = function(block, plain, P)
		block("Trim", P.Low, P.Low, "Both", 0)
		block("Post", P.Low + 1, P.High - 1, "Both", 0.06, 1)
		block("Trim", P.High, P.High, "Both", 0)
	end,
}
local function corner(L, styleName, P)
	local around = WAYS.XMinus + WAYS.ZMinus
	local function plain(role, y0, y1, way, inset, shade)
		if way == "X" then
			L.stone(role, 1, y0, 0, 1, y1, 0, { Inset = inset, Out = WAYS.ZMinus, Shade = shade })
		else
			L.stone(role, 0, y0, 1, 0, y1, 1, { Inset = inset, Out = WAYS.XMinus, Shade = shade })
		end
	end
	local function block(role, y0, y1, way, inset, shade)
		local o = { Inset = inset, Out = around, Shade = shade }
		if way == "Z" then L.stone(role, 0, y0, 0, 0, y1, 1, o) else L.stone(role, 0, y0, 0, 1, y1, 0, o) end
		if way == "Both" then plain(role, y0, y1, "Z", inset, shade) end
	end
	Corner[styleName](block, plain, P)
end

---------------------------------------------------------------- inside a room
-- the inner cubes of a side, from the floor to the ceiling: wainscot, a rail, plaster, a cornice
local function inside(f, styleName, kind, P)
	local rand, lo, hi = f.L.Rand, f.A, f.B
	local rail, top = P.Low + 2, P.Band -- the rail; the row under the ceiling
	-- a wooden (or gold) frame round the opening
	local a, b, y0, y1, ta, tb = openingOf(kind, f.N)
	f.both("InnerBand", a - 1, a - 1, y0, y1, { Inset = 0 })
	f.both("InnerBand", a, ta - 1, y1, y1, { Inset = 0.04 })
	f.stone("InnerBand", a - 1, (a + b) // 2, y1 + 1, y1 + 1, { Inset = 0 })
	f.stone("InnerBand", (a + b) // 2 + 1, b + 1, y1 + 1, y1 + 1, { Inset = 0 })
	if kind == "Window" then f.stone("InnerBand", a - 1, b + 1, y0 - 1, y0 - 1, { Inset = 0 }) end
	local function panels(role, other, wide, high, inset) -- upright ones, wide cubes across
		local n = 0
		for u = lo, hi, wide do
			n += 1
			f.stone(n % 2 == 0 and other or role, u, min(u + wide - 1, hi), 1, high, { Inset = inset })
		end
	end
	if styleName == "Sandstone" then
		for u = lo, hi, 2 do -- big tiles in two colours
			for k = 0, 1 do f.stone(((u - lo) // 2 + k) % 2 == 0 and "InnerLow" or "InnerTile", u, u + 1, 1 + 2 * k, 2 + 2 * k, { Inset = 0.08 }) end
		end
		f.course("InnerBand", rail, 1, 4, 6, { Inset = 0.04 })
		f.course("InnerBand", top - 2, 1, 4, 6, { Inset = 0.06 })
		for u = lo, hi, 4 do f.stone((u - lo) % 8 == 0 and "InnerLow" or "InnerTile", u, min(u + 3, hi), top - 1, top - 1, { Inset = 0.1 }) end
		f.course("InnerBand", top, 1, 4, 6, { Inset = 0.03 })
	elseif styleName == "Marble" then
		panels("InnerLow", "InnerLow", 2, rail - 1, 0.1)
		f.course("InnerBand", rail, 1, 5, 7, { Inset = 0.04 })
		for _, u in ipairs({ 5 }) do f.both("InnerLow", u, u + 1, rail + 1, top - 2, { Inset = 0.06, Shade = 1 }) end -- white pilasters
		f.course("InnerLow", top - 1, 1, 4, 6, { Inset = 0.06 })
		f.course("InnerBand", top, 1, 5, 7, { Inset = 0.02 })
	elseif styleName == "Timber" then
		for y = 1, rail - 1 do f.course("InnerLow", y, 1, 4, 7, { Inset = 0.08 }) end -- planks
		f.course("InnerBand", rail, 1, 5, 7, { Inset = 0.03 })
		f.both("InnerBand", 5, 5, rail + 1, top - 2, { Inset = 0.05 })
		f.course("InnerLow", top - 1, 1, 4, 7, { Inset = 0.08 })
		f.course("InnerBand", top, 1, 5, 7, { Inset = 0.02 })
	else
		panels("InnerLow", "InnerLow", 2, rail - 2, 0.09) -- panelling with a frieze over it
		f.course("InnerLow", rail - 1, 1, 4, 6, { Inset = 0.04 })
		f.course("InnerBand", rail, 1, 5, 7, { Inset = 0.02 })
		f.both("InnerBand", 5, 5, rail + 1, top - 2, { Inset = 0.05 })
		for _, m in ipairs({ { 0, 3, 1 }, { 1, 4, 1 } }) do -- the stones show through where plaster fell off
			local u = rand() < 0.5 and lo or hi - 2
			f.stone("Patch", u + m[1], u + m[1] + m[3], rail + m[2], rail + m[2], { Inset = 0.16 })
		end
		f.course("InnerLow", top - 1, 1, 4, 6, { Inset = 0.08 })
		f.course("InnerBand", top, 1, 5, 7, { Inset = 0.02 })
	end
	f.fill("Inner", 1, top, PANEL, { 0.12 })
end

---------------------------------------------------------------- a wall
function CastleMasonry.Wall(styleName: string, variant: number, pause: (() -> ())?)
	local L = newLay(styleName, "Wall" .. styleName .. variant)
	local S = Data.Shapes.Wall
	local nx, ny, nz = S.Cells[1], S.Cells[2], S.Cells[3]
	local P = planOf(ny)
	for _, side in ipairs({ 1, 3 }) do
		Outside[styleName](newFace(L, nx, nz, side, "Wall"), "Wall", P)
		if pause then pause() end
	end
	-- the walk on top, boards or flags between the two rims
	for z = 1, nz - 2 do
		local x = 0
		for _, w in ipairs(L.cut(nx, 4, 7)) do
			L.stone("Deck", x, ny - 1, z, x + w - 1, ny - 1, z, { Inset = 0.06 + 0.03 * (z % 2), Out = WAYS.Up })
			x += w
		end
	end
	-- rubble in between: you see it when the wall breaks open
	for y = 0, ny - 2 do
		for z = 1, nz - 2, 2 do
			local x = 0
			for _, w in ipairs(L.cut(nx, 2, 3)) do
				L.stone("Fill", x, y, z, x + w - 1, y, z + 1, nil)
				x += w
			end
		end
		if pause then pause() end
	end
	return L
end

---------------------------------------------------------------- a room, in pieces
local CELLS = ROOM.Cells
local NX, NY, NZ = CELLS[1], CELLS[2], CELLS[3]
assert(NX == NZ, "a room is square: its sides are one look, turned")

function CastleMasonry.Side(styleName: string, kind: string, variant: number, pause: (() -> ())?)
	local L = newLay(styleName, "Side" .. styleName .. kind .. variant)
	local P, last = planOf(NY), NX - 1
	local a, b = openingOf("Door", NX)
	-- what is always there beside it: the next side's corner and the end of the one before; floor and ceiling over the inner
	-- cubes (but for the sill in the middle, a door's or not); the floor behind the sill
	L.away(last - 1, 0, 0, last, NY - 1, 1)
	L.away(0, 0, 2, 1, NY - 1, 2)
	L.away(1, 0, 1, a - 1, 0, 1)
	L.away(b + 1, 0, 1, last - 2, 0, 1)
	L.away(1, NY - 1, 1, last - 2, NY - 1, 1)
	L.away(a, 0, 2, b, 0, 2)
	corner(L, styleName, P)
	L.stone("InnerBand", 1, 1, 1, 1, NY - 2, 1, { Show = true }) -- a bead down the corner, where two walls meet
	Outside[styleName](newFace(L, NX, NZ, 1, "Side"), kind, P)
	if pause then pause() end
	inside(newFace(L, NX, NZ, 1, "Inside"), styleName, kind, P)
	L.stone("FloorEdge", a, 0, 1, (a + b) // 2, 0, 1, { Inset = 0.02, Out = WAYS.Up })
	L.stone("FloorEdge", (a + b) // 2 + 1, 0, 1, b, 0, 1, { Inset = 0.02, Out = WAYS.Up })
	return L
end

-- stones in a ring k cubes in from the walls, one row high
local function border(L, y, k, role, least, most, o)
	local x0, x1, z0, z1 = k, NX - 1 - k, k, NZ - 1 - k
	for _, z in ipairs({ z0, z1 }) do
		local x = x0
		for _, w in ipairs(L.cut(x1 - x0 + 1, least, most)) do L.stone(role, x, y, z, x + w - 1, y, z, o) x += w end
	end
	for _, x in ipairs({ x0, x1 }) do
		local z = z0 + 1
		for _, w in ipairs(L.cut(z1 - z0 - 1, least, most)) do L.stone(role, x, y, z, x, y, z + w - 1, o) z += w end
	end
end

local HATCH = ROOM.Hatch
local LADDER_Z = NZ - 1 - ROOM.Thick
-- the hole for the ladder in row y, and a rim along its two open edges
local function hole(L, y, role, o)
	local x0, x1, z0, z1 = HATCH.X[1], HATCH.X[2], HATCH.Z[1], HATCH.Z[2]
	L.hold(x0, y, z0, x1, y, z1)
	L.stone(role, x0 - 1, y, z0 - 1, x0 - 1, y, z1, o)
	L.stone(role, x0, y, z0 - 1, x1, y, z0 - 1, o)
end
-- the ladder on the back wall, rows y0 to y1. Its rungs count from the floor, so the ladders of two storeys are one
local function ladder(L, y0, y1)
	local a, b = HATCH.Ladder[1], HATCH.Ladder[2]
	local function piece(xa, xb, ya, yb, inset, shade) -- (shade: 1 = a rail's colour, 2 = a rung's)
		for x = xa, xb do for y = ya, yb do L.At[keyOf(x, y, LADDER_Z)] = nil end end
		L.stone("Ladder", xa, ya, LADDER_Z, xb, yb, LADDER_Z, { Inset = inset, Out = ALL, Shade = shade, Tint = 0 })
	end
	for _, x in ipairs({ a, b }) do
		local y = y0
		while y <= y1 do -- (in lengths, so that it breaks bit by bit)
			local to = min(y1, y - y % 6 + 5)
			piece(x, x, y, to, 0.18, 1)
			y = to + 1
		end
	end
	for y = y0, y1 do
		if y % HATCH.Step == 0 then piece(a + 1, b - 1, y, y, 0.24, 2) end
	end
end

function CastleMasonry.Floor(styleName: string, open: boolean)
	local L = newLay(styleName, "Floor" .. styleName)
	local a, b = openingOf("Door", NX)
	local lx, lz = NX - 1, NZ - 1
	-- what is always there: the outer ring, the sills of the four sides, the walls on the edge of the floor
	for _, r in ipairs({ { 0, 0, lx, 0 }, { 0, lz, lx, lz }, { 0, 0, 0, lz }, { lx, 0, lx, lz }, { a, 1, b, 1 }, { a, lz - 1, b, lz - 1 }, { 1, a, 1, b }, { lx - 1, a, lx - 1, b } }) do
		L.away(r[1], 0, r[2], r[3], 0, r[4])
	end
	for _, r in ipairs({ { 1, a - 1 }, { b + 1, lx - 1 } }) do -- (not in the middle: there may be a doorway)
		for _, k in ipairs({ 1, lx - 1 }) do
			L.away(r[1], 1, k, r[2], 1, k)
			L.away(k, 1, r[1], k, 1, r[2])
		end
	end
	local o = { Inset = 0.02, Out = WAYS.Up }
	if open then
		hole(L, 0, "FloorEdge", o)
		ladder(L, 0, 0)
	end
	for _, r in ipairs({ { 1, a - 1 }, { b + 1, lx - 1 } }) do -- under the walls
		L.stone("FloorEdge", r[1], 0, 1, r[2], 0, 1, o)
		L.stone("FloorEdge", r[1], 0, lz - 1, r[2], 0, lz - 1, o)
		local z0, z1 = max(r[1], 2), min(r[2], lz - 2)
		L.stone("FloorEdge", 1, 0, z0, 1, 0, z1, o)
		L.stone("FloorEdge", lx - 1, 0, z0, lx - 1, 0, z1, o)
	end
	border(L, 0, 2, "FloorEdge", 3, 5, o)
	local x0, x1, z0, z1 = 3, NX - 4, 3, NZ - 4
	if styleName == "Sandstone" then -- big tiles: a star in the middle, rings round it
		local m = (NX - 1) / 2
		for z = z0, z1, 2 do
			for x = x0, x1, 2 do
				local k = floor((math.abs(x + 0.5 - m) + math.abs(z + 0.5 - m)) / 2 + 0.5) % 4
				L.stone(k == 0 and "FloorTile" or k == 2 and "FloorEdge" or "Floor", x, 0, z, x + 1, 0, z + 1, o)
			end
		end
	elseif styleName == "Marble" then
		for z = z0, z1, 3 do
			for x = x0, x1, 3 do
				L.stone(((x - x0) // 3 + (z - z0) // 3) % 2 == 0 and "FloorTile" or "Floor", x, 0, z, x + 2, 0, z + 2, o)
			end
		end
	else
		for z = z0, z1 do -- boards
			local x = x0
			for _, w in ipairs(L.cut(x1 - x0 + 1, 4, 7)) do L.stone("Floor", x, 0, z, x + w - 1, 0, z, o) x += w end
		end
	end
	return L
end

function CastleMasonry.Ceiling(styleName: string, open: boolean)
	local L = newLay(styleName, "Ceiling" .. styleName)
	local lx, lz, y = NX - 1, NZ - 1, NY - 1
	-- what is always there: the walk's rim round it, the walls under its edge (up to the hatch's floor, where the ladder is)
	for _, r in ipairs({ { 0, 0, lx, 0 }, { 0, lz, lx, lz }, { 0, 0, 0, lz }, { lx, 0, lx, lz } }) do L.away(r[1], y, r[2], r[3], y, r[4]) end
	for _, r in ipairs({ { 1, 1, lx - 1, 1 }, { 1, lz - 1, lx - 1, lz - 1 }, { 1, 1, 1, lz - 1 }, { lx - 1, 1, lx - 1, lz - 1 } }) do
		L.away(r[1], y - 1, r[2], r[3], y - 1, r[4])
	end
	local beam = { Inset = 0.06, Out = WAYS.Down, Shade = 1 }
	local function along(z, x0, x1) -- a beam in two halves
		local half = NX // 2
		L.stone("Beam", x0, y - 1, z, min(half - 1, x1), y - 1, z, beam)
		if x1 >= half then L.stone("Beam", half, y - 1, z, x1, y - 1, z, beam) end
	end
	if open then
		L.away(HATCH.Ladder[1], 0, LADDER_Z, HATCH.Ladder[2], 0, LADDER_Z)
		L.away(HATCH.Ladder[1], 1, lz - 1, HATCH.Ladder[2], y - 1, lz - 1)
		hole(L, y, "FloorEdge", { Inset = 0.03, Out = WAYS.Up })
		ladder(L, 1, y)
		-- the beam it cuts ends at a cross beam
		for _, z in ipairs(ROOM.Beams) do
			local cut = z >= HATCH.Z[1] and z <= HATCH.Z[2]
			along(z, 2, cut and HATCH.X[1] - 2 or NX - 3)
			if cut then
				local from = z
				for _, other in ipairs(ROOM.Beams) do if other < HATCH.Z[1] then from = other + 1 end end
				L.stone("Beam", HATCH.X[1] - 1, y - 1, from, HATCH.X[1] - 1, y - 1, NZ - 3, beam)
			end
		end
	else
		for _, z in ipairs(ROOM.Beams) do along(z, 2, NX - 3) end
	end
	-- the ceiling, and the deck you walk on above it: boards, or flags two cubes deep
	local deep = (styleName == "Sandstone" or styleName == "Marble") and 2 or 1
	for z = 1, lz - 1, deep do
		local x = 1
		for _, w in ipairs(L.cut(NX - 2, 5, 8)) do
			local o = { Inset = 0.06 + 0.03 * (z // deep % 2), Out = WAYS.Up }
			-- (beside the hatch a board ends where it ends)
			local from
			for k = x, x + w do
				local free = k < x + w and (L.free(k, y, z) or L.free(k, y, z + deep - 1))
				if free and not from then from = k elseif not free and from then
					L.stone("Deck", from, y, z, k - 1, y, z + deep - 1, o)
					from = nil
				end
			end
			x += w
		end
	end
	return L
end

---------------------------------------------------------------- what is on top
-- all round the rim: spots = where a merlon starts and how wide it is
local function battlements(L, styleName, nx, ny, nz, room)
	local lx, lz = nx - 1, nz - 1
	-- (a wall's go on in the next wall at the same steps)
	local spots = room and { { 0, 3 }, { 5, 3 }, { nx // 2 - 2, 4 }, { nx - 8, 3 }, { nx - 3, 3 } } or { { 1, 4 }, { 7, 4 }, { nx - 11, 4 }, { nx - 5, 4 } }
	local sides = room and { 1, 2, 3, 4 } or { 1, 3 }
	for _, s in ipairs(sides) do
		local n = (s == 1 or s == 3) and nx or nz
		local first, last = 0, n - 1
		if s == 2 or s == 4 then first, last = 1, n - 2 end -- (the corners belong to the front and the back)
		local function rim(u0, u1, y0, y1, role, o)
			u0, u1 = max(u0, first), min(u1, last)
			if u0 > u1 then return end
			local x0, z0, x1, z1
			if s == 1 then x0, z0, x1, z1 = u0, 0, u1, 0 elseif s == 3 then x0, z0, x1, z1 = u0, lz, u1, lz
			elseif s == 2 then x0, z0, x1, z1 = lx, u0, lx, u1 else x0, z0, x1, z1 = 0, u0, 0, u1 end
			o.Out = o.Out or ALL
			L.stone(role, x0, y0, z0, x1, y1, z1, o)
		end
		local function low(role, least, most, o) -- a course all along
			local u = first
			for _, w in ipairs(L.cut(last - first + 1, least, most)) do
				rim(u, u + w - 1, ny, ny, role, { Inset = o.Inset, Low = o.Low, Out = SIDEWAYS })
				u += w
			end
		end
		if styleName == "Sandstone" then
			-- a low wall with stepped teeth on it
			low("Merlon", 3, 5, { Inset = 0.08 })
			for _, p in ipairs(spots) do
				local u, w = p[1], p[2]
				rim(u, u + w - 1, ny + 1, ny + 1, "Merlon", { Inset = 0.08 })
				if room and u == 0 then rim(0, 1, ny + 2, ny + 2, "Cap", { Inset = 0.08 })
				elseif room and u + w == n then rim(n - 2, n - 1, ny + 2, ny + 2, "Cap", { Inset = 0.08 })
				elseif w == 3 then rim(u + 1, u + 1, ny + 2, ny + 2, "Cap", { Inset = 0.08 })
				else rim(u + 1, u + 2, ny + 2, ny + 2, "Cap", { Inset = 0.08 }) end
			end
		elseif styleName == "Marble" then
			-- a balustrade: posts with a gold ball, balusters, a rail
			local posts = room and { 0, nx // 2 - 1, n - 2 } or { 2, nx // 2 - 1, n - 4 }
			for _, u in ipairs(posts) do
				rim(u, u + 1, ny, ny + 1, "Merlon", { Inset = 0.03 })
				rim(u, u + 1, ny + 2, ny + 2, "Finial", { Inset = 0.16 })
			end
			local function open(k, y)
				local x, z = k, 0
				if s == 2 then x, z = lx, k elseif s == 3 then x, z = k, lz elseif s == 4 then x, z = 0, k end
				return k >= first and k <= last and L.free(x, y, z)
			end
			local u = first
			while u <= last do
				local w = 0
				while open(u + w, ny + 1) do w += 1 end
				if w > 0 then
					local from = u == 0 and 1 or u + w > n - 1 and 0 or 1 -- (every other cube, beginning away from the post)
					for k = from, w - 1, 2 do rim(u + k, u + k, ny, ny, "Rail", { Inset = 0.16, Out = SIDEWAYS }) end
					local at = u
					for _, k in ipairs(L.cut(w, 3, 6)) do rim(at, at + k - 1, ny + 1, ny + 1, "Rail", { Inset = 0.06, Low = true }) at += k end
				end
				u += max(w, 1)
			end
		elseif styleName == "Timber" then
			for _, p in ipairs(spots) do -- boards, the ones in the middle taller
				for k = 0, p[2] - 1 do
					local tall = p[2] == 4 and (k == 1 or k == 2) or p[2] == 3 and (room and p[1] == 0 and k == 0 or room and p[1] + 3 == n and k == 2 or p[1] > 0 and p[1] + 3 < n and k == 1)
					rim(p[1] + k, p[1] + k, ny, ny + (tall and 2 or 1), "Merlon", { Inset = 0.1 })
				end
			end
			low("Trim", 4, 6, { Inset = 0.2, Low = true }) -- a rail between them
		else
			for _, p in ipairs(spots) do
				rim(p[1], p[1] + p[2] - 1, ny, ny + 1, "Merlon", { Inset = 0.1 })
				rim(p[1], p[1] + p[2] - 1, ny + 2, ny + 2, "Cap", { Inset = 0, Low = true })
			end
			low("Merlon", 2, 3, { Inset = 0.16, Low = true })
		end
	end
end

-- Rings of tiles, each a cube further in and a cube higher. The lowest lies on the wall and sticks out Eave cubes past it.
local function pointed(L, nx, ny, nz)
	local e = Data.Eave
	local rand = L.Rand
	local function ring(k, y, role, offset, insets, wide)
		local x0, x1, z0, z1 = k, nx - 1 - k, k, nz - 1 - k
		local function edge(x, z) L.stone("RoofEdge", x, y, z, x, y, z, { Inset = 0, Out = ALL }) end
		if role == "Roof" then
			edge(x0, z0) edge(x1, z0) edge(x0, z1) edge(x1, z1)
		end
		local shades = L.colors(role)
		local function row(fixed, alongX, from, to)
			local at, first, tile = from, true, offset
			while at <= to do
				local w = min(first and offset or wide, to - at + 1)
				first = false
				tile += 1
				local shade = rand() < 0.14 and shades or tile % 2 + 1
				local o = { Shade = min(shade, shades), Inset = insets[tile % #insets + 1], Out = ALL }
				if alongX then L.stone(role, at, y, fixed, at + w - 1, y, fixed, o) else L.stone(role, fixed, y, at, fixed, y, at + w - 1, o) end
				at += w
			end
		end
		local c = role == "Roof" and 1 or 0
		row(z0, true, x0 + c, x1 - c)
		row(z1, true, x0 + c, x1 - c)
		row(x0, false, z0 + 1, z1 - 1)
		row(x1, false, z0 + 1, z1 - 1)
	end
	-- the eaves: a board all round, and what lies behind it as far as the wall
	ring(-e, ny, "Eave", 4, { 0 }, 6)
	for k = 1 - e, 0 do ring(k, ny, "Eave", 3 + 2 * (k % 2), { 0.1 }, 7) end
	local i = 0
	while true do
		local k, y = i - e + 1, ny + 1 + i
		if k * 2 >= nx - 2 then
			L.stone("RoofEdge", k, y, k, nx - 1 - k, y, nz - 1 - k, { Inset = 0, Out = ALL })
			L.stone("Finial", nx // 2 - 1, y + 1, nz // 2 - 1, nx // 2, y + 1, nz // 2, { Inset = 0.3, Out = ALL })
			L.stone("Finial", nx // 2 - 1, y + 2, nz // 2 - 1, nx // 2, y + 2, nz // 2, { Inset = 0.52, Out = ALL })
			break
		end
		ring(k, y, "Roof", 1 + (i * 2 + i // 2) % 4, { 0, 0.09 }, 4)
		i += 1
	end
end

function CastleMasonry.Top(shape: string, styleName: string, roof: string)
	local L = newLay(styleName, shape .. styleName .. roof)
	local S = Data.Shapes[shape]
	local nx, ny, nz = S.Cells[1], S.Cells[2], S.Cells[3]
	if roof == "Pointed" and S.Hollow then
		pointed(L, nx, ny, nz)
	else
		battlements(L, styleName, nx, ny, nz, S.Hollow)
	end
	return L
end

return CastleMasonry
