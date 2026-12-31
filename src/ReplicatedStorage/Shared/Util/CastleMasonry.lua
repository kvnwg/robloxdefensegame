-- CastleMasonry: what the cubes of a castle part are laid as (no Instances; colours and sizes in Data.CastleParts). User
-- request 2026-12-31: "make the structures have more cubes": the small cubes show as masonry (stones of different sizes,
-- plinths, buttresses, corbels, arched doors and windows, beams and braces, tiled roofs, panelled rooms), not as a finer grid.
-- Only Util.CastleParts uses it.
--
--   CastleMasonry.Body(shape, style, variant, pause?) -> lay    the part's box: walls, floor, ceiling, inside
--   CastleMasonry.Top(shape, style, roof) -> lay        what rises above it: battlements or a pointed roof (nil for "Flat")
--     lay.Stones[s] = { Role, Shade, Tint, Inset, Out, Low, X0, Y0, Z0, X1, Y1, Z1 }: a box of cells (0 = left, bottom, front)
--       that looks like one stone. Out = the ways it faces (WAYS, added up): there it lies Inset studs back from its cells' edge.
--       Show = it shows although cubes lie all round it
--     lay.At[key(x, y, z)] = the stone in a cell
--
-- How it works: details are laid first, the plain wall fills what is left. A side of a part is a "face" with its own
-- coordinates: u along it, y up, d cubes deep (0 = the outer cube, 1 = the inner one of a room's wall).
-- Rows, the same for every style and shape so that parts line up: 0-1 the foot, 2-8 the wall, 9 what carries the top (corbels, joists),
-- 10 the band, 11 the walk.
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
	function L.hold(x0, y0, z0, x1, y1, z1)
		for x = x0, x1 do for y = y0, y1 do for z = z0, z1 do at[keyOf(x, y, z)] = HOLD end end end
	end
	-- one stone over these cells; where some are taken, only the free ones, each on its own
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
			for x = x0, x1 do
				for y = y0, y1 do
					for z = z0, z1 do
						if at[keyOf(x, y, z)] == nil then L.stone(role, x, y, z, x, y, z, o) end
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
			Role = role, Shade = shade, Tint = rand() * 2 - 1, Inset = o.Inset or 0, Out = o.Out or 0, Low = o.Low or nil, Show = o.Show or nil,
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
			if n - k > 0 and n - k < least then k = n - k + k <= most and n or max(least, n - least) end
			table.insert(list, k)
			n -= k
		end
		return list
	end
	return L
end

-- Side s of a part of nx by nz cells, seen from outside or (inward) from inside, d cubes deep
local function newFace(L, nx, nz, s, inward: boolean?)
	local F = { Side = s, N = (s == 1 or s == 3) and nx or nz, L = L }
	local layer = inward and 1 or 0
	local out = ({ WAYS.ZMinus, WAYS.XPlus, WAYS.ZPlus, WAYS.XMinus })[inward and (s + 1) % 4 + 1 or s]
	local function cell(u, d)
		if s == 1 then return u, d elseif s == 2 then return nx - 1 - d, u elseif s == 3 then return u, nz - 1 - d end
		return d, u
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
		local x1, z1 = cell(u1, d0 + (o.Deep or 1) - 1)
		return L.stone(role, x0, y0, z0, x1, y1, z1, { Inset = o.Inset, Shade = o.Shade, Low = o.Low, Out = o.Out or out })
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
	-- a course of stones along the side, h rows high
	function F.course(role, u0, u1, y, h, least, most, o)
		local u = u0
		for _, k in ipairs(L.cut(u1 - u0 + 1, least, most)) do
			F.stone(role, u, u + k - 1, y, y + h - 1, o)
			u += k
		end
	end
	-- upright boards or posts of height h, one cube wide
	function F.boards(role, u0, u1, y0, y1, o)
		for u = u0, u1 do F.stone(role, u, u, y0, y1, o) end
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
	function F.fill(role, y0, y1, blocks, insets, u0, u1)
		local rand = L.Rand
		local total = 0
		for _, b in ipairs(blocks) do total += b[3] end
		u0, u1 = u0 or 0, u1 or F.N - 1
		local shades = L.colors(role)
		for y = y0, y1 do
			for u = u0, u1 do
				if F.free(u, y) then
					local w, h = 1, 1
					for _ = 1, 5 do -- a few tries for a stone that fits, else a single cube
						local r, b = rand() * total, blocks[1]
						for _, e in ipairs(blocks) do
							r -= e[3]
							b = e
							if r <= 0 then break end
						end
						local fits = u + b[1] - 1 <= u1 and y + b[2] - 1 <= y1
						for a = 0, b[1] - 1 do
							for c = 0, b[2] - 1 do
								if fits and not F.free(u + a, y + c) then fits = false end
							end
						end
						if fits then w, h = b[1], b[2] break end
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
	-- bricks in courses: stones `long` cubes long, their joints never over each other
	function F.bricks(role, y0, y1, long, insets)
		local rand = L.Rand
		local joints = {}
		local shades = L.colors(role)
		for y = y0, y1 do
			local next = {}
			local u = 0
			while u < F.N do
				if F.free(u, y) then
					local k = long[1 + floor(rand() * #long)]
					for try = 1, 3 do
						if joints[u + k] then k = k % 3 + 1 end
						if try == 3 or not joints[u + k] then break end
					end
					local w = 1
					while w < k and F.free(u + w, y) do w += 1 end
					local shade = 1 + floor(rand() * shades)
					if shade == F.shade(u - 1, y) then shade = shade % shades + 1 end
					F.stone(role, u, u + w - 1, y, y, { Shade = shade, Inset = insets[1 + floor(rand() * #insets)] })
					u += w
				else
					u += 1
				end
				next[u] = true
			end
			joints = next
		end
	end
	return F
end

local ASHLAR = { { 2, 1, 6 }, { 1, 1, 5 }, { 2, 2, 2 }, { 1, 2, 1 }, { 3, 1, 2 } }
local SLABS = { { 2, 2, 5 }, { 3, 2, 3 }, { 2, 1, 3 }, { 1, 2, 2 }, { 1, 1, 1 } }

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
	return a, b, y0, y1, ta, tb
end
-- the panes: they lie in the outer cube of the wall, so the frame throws a shadow on them
local function panes(f, a, b, y0, y1, ta, tb, screen)
	local function pane(u, y)
		f.clear(u, y, 1)
		if screen and screen(u, y) then
			f.stone("Screen", u, u, y, y, { Inset = 0.34 })
		else
			f.stone("Window", u, u, y, y, { Inset = 0.48 })
		end
	end
	for y = y0, y1 - 1 do for u = a, b do pane(u, y) end end
	for u = ta, tb do pane(u, y1) end
end

-- jambs and an arch of stones round an opening, a keystone on top
local function arch(f, a, b, y0, y1, ta, tb, inset)
	f.post("Frame", a - 1, a - 1, y0, y1 - 1, 1, 2, { Inset = inset })
	f.post("Frame", b + 1, b + 1, y0, y1 - 1, 1, 2, { Inset = inset })
	f.stone("Frame", a - 1, ta - 1, y1, y1, { Inset = inset })
	f.stone("Frame", tb + 1, b + 1, y1, y1, { Inset = inset })
	f.stone("Frame", a, ta - 1, y1 + 1, y1 + 1, { Inset = inset + 0.05 })
	f.stone("Frame", tb + 1, b, y1 + 1, y1 + 1, { Inset = inset + 0.05 })
	f.stone("Key", ta, tb, y1 + 1, y1 + 1, { Inset = 0 })
end

---------------------------------------------------------------- the four styles, outside
-- Each lays what makes one side its own, then fills the rest. what = "Wall" (a wall's long side), "Door" or "Window" (a room's)
local Outside = {}

function Outside.Stone(f, what)
	local n = f.N
	f.course("Base", 0, n - 1, 0, 1, 2, 4, { Inset = 0 })
	local a, b, y0, y1, ta, tb
	if what ~= "Wall" then a, b, y0, y1, ta, tb = opening(f, what) end
	if what == "Door" then
		arch(f, a, b, y0, y1, ta, tb, 0.03)
		for _, u in ipairs({ 3, n - 4 }) do -- banners beside the door: gold rod, cloth, a point below
			f.stone("ClothTrim", u - 1, u + 1, 8, 8, { Inset = 0.02 })
			f.stone("Cloth", u - 1, u + 1, 5, 7, { Inset = 0.1, Shade = 1 })
			f.stone("ClothTrim", u, u, 4, 4, { Inset = 0.1 })
			f.stone("Cloth", u - 1, u - 1, 4, 4, { Inset = 0.1, Shade = 1 })
			f.stone("Cloth", u + 1, u + 1, 4, 4, { Inset = 0.1, Shade = 1 })
			f.stone("Cloth", u, u, 3, 3, { Inset = 0.1, Shade = 1 })
		end
	elseif what == "Window" then
		f.course("Hood", a - 1, b + 1, y0 - 1, 1, 2, 3, { Inset = 0 })
		arch(f, a, b, y0, y1, ta, tb, 0.05)
		panes(f, a, b, y0, y1, ta, tb)
	else
		for _, u in ipairs({ 3, 11 }) do -- buttresses, stepping back at the top
			f.post("Quoin", u, u + 1, 1, 6, 1, 2, { Inset = 0.03 })
			f.stone("Quoin", u, u + 1, 7, 7, { Inset = 0.17 })
		end
		for _, u in ipairs({ 6, 9 }) do -- arrow slits
			f.stone("Trim", u - 1, u + 1, 3, 3, { Inset = 0.14 })
			f.stone("Slit", u, u, 4, 6, { Inset = 0.62 })
			f.stone("Trim", u - 1, u + 1, 7, 7, { Inset = 0.14 })
		end
	end
	f.course("Base", 0, n - 1, 1, 1, 2, 3, { Inset = 0.13 })
	for u = 1, n - 2, 2 do f.stone("Corbel", u, u, 9, 9, { Inset = 0.02 }) end
	f.course("Wall", 0, n - 1, 9, 1, 1, 1, { Inset = 0.42, Shade = 4 })
	f.course("Cornice", 0, n - 1, 10, 1, 2, 4, { Inset = 0 })
	f.course("Wall", 0, n - 1, 11, 1, 2, 3, { Inset = 0.06 })
	-- moss: a few single cubes low on the wall, in one or two clumps
	local rand = f.L.Rand
	for _ = 1, 2 do
		local u = 1 + floor(rand() * (n - 4))
		local turn = rand() < 0.5 and 1 or -1
		for _, m in ipairs({ { 0, 2 }, { turn, 2 }, { turn, 3 }, { -turn, rand() < 0.5 and 2 or 5 }, { 2 * turn, 4 } }) do
			local at = u + 1 + m[1]
			if f.free(at, m[2]) then f.stone("Moss", at, at, m[2], m[2], { Inset = 0.2 + rand() * 0.08 }) end
		end
	end
	f.fill("Wall", 2, 8, ASHLAR, { 0.3, 0.34, 0.38, 0.3, 0.36, 0.22 })
end

function Outside.Timber(f, what)
	local n = f.N
	f.course("Base", 0, n - 1, 0, 1, 2, 3, { Inset = 0 })
	local a, b, y0, y1, ta, tb
	if what ~= "Wall" then a, b, y0, y1, ta, tb = opening(f, what) end
	local beam, soft = { Inset = 0.08 }, { Inset = 0.14 }
	if what == "Door" then
		f.stone("Trim", a - 1, a - 1, y0, y1, { Inset = 0.02 })
		f.stone("Trim", b + 1, b + 1, y0, y1, { Inset = 0.02 })
		f.stone("Trim", a, ta - 1, y1, y1, soft)
		f.stone("Trim", tb + 1, b, y1, y1, soft)
	elseif what == "Window" then
		-- a flower box under the window, shutters beside it
		f.stone("Trim", a - 1, b + 1, 2, 2, { Inset = 0 })
		for u = a - 1, b + 1 do
			local flower = (u + f.Side) % 2 == 0
			if u >= a and u <= b then f.clear(u, 3, 2) end -- (the window starts a row higher)
			f.stone(flower and "Flower" or "Leaf", u, u, 3, 3, { Inset = flower and 0.04 or 0.12 })
		end
		panes(f, a, b, y0 + 1, y1, ta, tb)
		f.stone("Trim", a - 1, a - 1, 4, 8, soft)
		f.stone("Trim", b + 1, b + 1, 4, 8, soft)
		f.stone("Trim", a, ta - 1, y1, y1, soft)
		f.stone("Trim", tb + 1, b, y1, y1, soft)
		f.stone("Trim", a, b, 8, 8, soft)
		for _, u in ipairs({ a - 3, b + 2 }) do
			f.stone("Shutter", u, u + 1, 4, 4, { Inset = 0.16, Shade = 1 })
			f.stone("Shutter", u, u + 1, 5, 5, { Inset = 0.22, Shade = 2 })
			f.stone("Shutter", u, u + 1, 6, 6, { Inset = 0.16, Shade = 1 })
			f.stone("Shutter", u, u + 1, 7, 7, { Inset = 0.22, Shade = 2 })
			f.stone("Shutter", u, u + 1, 8, 8, { Inset = 0.16, Shade = 1 })
		end
	else
		for _, u in ipairs({ 5, 10 }) do f.stone("Trim", u, u, 2, 8, beam) end
		-- braces: a cross in the middle bay, slanting beams in the outer ones
		for i = 0, 3 do
			f.stone("Trim", 6 + i, 6 + i, 4 + i, 4 + i, soft)
			f.stone("Trim", 9 - i, 9 - i, 4 + i, 4 + i, soft)
		end
	end
	if what ~= "Window" then
		-- slanting beams, two cubes a step so that they hold together
		for i = 0, 3 do
			f.stone("Trim", 1 + i, 1 + i, 3 + i, 4 + i, soft)
			f.stone("Trim", n - 2 - i, n - 2 - i, 3 + i, 4 + i, soft)
		end
	end
	f.course("Base", 0, n - 1, 1, 1, 1, 3, { Inset = 0.1 })
	f.course("Trim", 0, n - 1, 2, 1, 3, 5, { Inset = 0.04 })
	for u = 1, n - 2, 3 do f.stone("Corbel", u, u, 9, 9, { Inset = 0 }) end -- the ends of the joists
	f.course("Trim", 0, n - 1, 9, 1, 2, 4, { Inset = 0.2 })
	f.boards("Plank", 0, n - 1, 10, 10, { Inset = 0.1 })
	f.course("Trim", 0, n - 1, 11, 1, 3, 5, { Inset = 0.02 })
	f.fill("Wall", 3, 8, { { 4, 2, 1 }, { 3, 2, 2 }, { 2, 2, 3 }, { 2, 1, 2 }, { 1, 1, 1 } }, { 0.36 })
end

function Outside.Sandstone(f, what)
	local n = f.N
	f.course("Base", 0, n - 1, 0, 1, 3, 4, { Inset = 0 })
	local a, b, y0, y1, ta, tb
	if what ~= "Wall" then a, b, y0, y1, ta, tb = opening(f, what) end
	if what ~= "Wall" then
		arch(f, a, b, y0, y1, ta, tb, 0.05)
		-- a tall tiled frame round it
		for _, u in ipairs({ a - 2, b + 2 }) do
			for y = 2, 8 do f.stone(y % 2 == 0 and "Band" or "Cream", u, u, y, y, { Inset = 0.16 }) end
		end
		if what == "Window" then
			f.course("Hood", a - 1, b + 1, y0 - 1, 1, 2, 3, { Inset = 0 })
			panes(f, a, b, y0, y1, ta, tb, function(u, y) return (u + y) % 2 == 0 and y < y1 end) -- a carved screen
		end
	else
		-- a frieze of diamonds
		for u = 0, n - 1 do
			local m = u % 4
			f.stone((m == 1 or m == 2) and "Band" or "Cream", u, u, 5, 5, { Inset = 0.2 })
			f.stone((m == 0 or m == 3) and "Band" or "Cream", u, u, 6, 6, { Inset = 0.2 })
		end
		f.course("Trim", 0, n - 1, 4, 1, 3, 5, { Inset = 0.12 })
		f.course("Trim", 0, n - 1, 7, 1, 3, 5, { Inset = 0.12 })
	end
	f.course("Base", 0, n - 1, 1, 1, 2, 4, { Inset = 0.1 })
	f.course("Base", 0, n - 1, 2, 1, 2, 4, { Inset = 0.2 })
	for u = 0, n - 1 do -- dentils
		f.stone(u % 2 == 0 and "Cream" or "Band", u, u, 9, 9, { Inset = u % 2 == 0 and 0.04 or 0.3 })
	end
	f.course("Cornice", 0, n - 1, 10, 1, 3, 5, { Inset = 0 })
	f.course("Wall", 0, n - 1, 11, 1, 2, 4, { Inset = 0.05 })
	f.bricks("Wall", 3, 8, { 2, 2, 3 }, { 0.3, 0.34, 0.38 })
end

function Outside.Marble(f, what)
	local n = f.N
	f.course("Base", 0, n - 1, 0, 1, 3, 5, { Inset = 0 })
	local a, b, y0, y1, ta, tb
	if what ~= "Wall" then a, b, y0, y1, ta, tb = opening(f, what) end
	local function pilaster(u, w)
		f.stone("Trim", u, u + w - 1, 2, 2, { Inset = 0.02 })
		f.post("Post", u, u + w - 1, 3, 7, 5, 5, { Inset = 0.1 })
		f.stone("Trim", u, u + w - 1, 8, 8, { Inset = 0.02 })
	end
	if what ~= "Wall" then
		arch(f, a, b, y0, y1, ta, tb, 0.05)
		if what == "Window" then
			f.course("Hood", a - 1, b + 1, y0 - 1, 1, 2, 3, { Inset = 0 })
			panes(f, a, b, y0, y1, ta, tb)
		end
		pilaster(2, 1)
		pilaster(n - 3, 1)
	else
		pilaster(3, 1)
		pilaster(12, 1)
		-- a diamond of rose stone in a gold frame
		for y = 3, 7 do
			local half = 3 - math.abs(y - 5)
			for u = 8 - half, 7 + half do f.stone(y == 5 and (u == 7 or u == 8) and "Trim" or "Inlay", u, u, y, y, { Inset = 0.16 }) end
		end
	end
	f.course("Trim", 0, n - 1, 1, 1, 4, 6, { Inset = 0.12 })
	for u = 0, n - 1 do f.stone(u % 2 == 0 and "Post" or "Wall", u, u, 9, 9, { Inset = u % 2 == 0 and 0.06 or 0.4 }) end
	f.course("Cornice", 0, n - 1, 10, 1, 4, 6, { Inset = 0 })
	f.course("Post", 0, n - 1, 11, 1, 3, 5, { Inset = 0.04 })
	f.fill("Wall", 2, 8, SLABS, { 0.3, 0.33, 0.36 })
end

-- the corner of a room, a column of cells: quoins that reach round it, a post, or a pilaster
local Corner = {
	Stone = function(L, stone)
		for y = 2, 8 do stone("Quoin", y, y, y % 2 == 0 and 1 or 0, y % 2 == 1 and 1 or 0, 0.05) end
	end,
	Timber = function(L, stone) stone("Trim", 2, 8, 0, 0, 0.03) end,
	Sandstone = function(L, stone)
		for y = 3, 8 do stone(y % 2 == 0 and "Wall" or "Base", y, y, y % 2 == 0 and 1 or 0, y % 2 == 1 and 1 or 0, 0.08) end
	end,
	Marble = function(L, stone)
		stone("Trim", 2, 2, 0, 0, 0)
		stone("Post", 3, 7, 0, 0, 0.06)
		stone("Trim", 8, 8, 0, 0, 0)
	end,
}

---------------------------------------------------------------- inside a room
-- the inner cubes of the walls, rows 1 to 10
local function inside(f, styleName, kind)
	local L, rand = f.L, f.L.Rand
	local lo, hi = 2, f.N - 3
	-- a wooden (or gold) frame round the opening
	if kind then
		local a, b, y0, y1, ta, tb = openingOf(kind, f.N)
		f.stone("InnerBand", a - 1, a - 1, y0, y1, { Inset = 0 })
		f.stone("InnerBand", b + 1, b + 1, y0, y1, { Inset = 0 })
		f.stone("InnerBand", a, ta - 1, y1, y1, { Inset = 0.04 })
		f.stone("InnerBand", tb + 1, b, y1, y1, { Inset = 0.04 })
		f.stone("InnerBand", a - 1, b + 1, y1 + 1, y1 + 1, { Inset = 0 })
		if kind == "Window" then f.stone("InnerBand", a - 1, b + 1, y0 - 1, y0 - 1, { Inset = 0 }) end
	end
	local plaster = { { 4, 2, 1 }, { 3, 2, 2 }, { 2, 2, 2 }, { 3, 1, 1 }, { 2, 1, 1 }, { 1, 1, 1 } }
	if styleName == "Sandstone" then
		for u = lo, hi, 2 do -- big tiles in two colours
			f.stone((u - lo) % 4 == 0 and "InnerLow" or "InnerTile", u, min(u + 1, hi), 1, 2, { Inset = 0.08 })
		end
		f.course("InnerBand", lo, hi, 3, 1, 3, 5, { Inset = 0.04 })
		for u = lo, hi do
			if f.free(u, 9) then f.stone(u % 2 == 0 and "InnerLow" or "InnerTile", u, u, 9, 9, { Inset = 0.1 }) end
		end
		f.course("InnerBand", lo, hi, 10, 1, 3, 5, { Inset = 0.04 })
	elseif styleName == "Marble" then
		for u = lo, hi, 2 do f.stone("InnerLow", u, min(u + 1, hi), 1, 3, { Inset = 0.1 }) end
		f.course("InnerBand", lo, hi, 4, 1, 4, 6, { Inset = 0.04 })
		f.course("InnerLow", lo, hi, 9, 1, 3, 5, { Inset = 0.08 })
		f.course("InnerBand", lo, hi, 10, 1, 4, 6, { Inset = 0.03 })
	elseif styleName == "Timber" then
		for y = 1, 4 do f.course("InnerLow", lo, hi, y, 1, 3, 5, { Inset = 0.08 }) end -- planks
		f.course("InnerBand", lo, hi, 5, 1, 4, 6, { Inset = 0.03 })
		f.course("InnerBand", lo, hi, 10, 1, 4, 6, { Inset = 0.03 })
	else
		f.boards("InnerLow", lo, hi, 1, 3, { Inset = 0.08 }) -- panelling
		f.course("InnerBand", lo, hi, 4, 1, 4, 6, { Inset = 0.03 })
		local u = rand() < 0.5 and lo or hi - 2 -- the stones show through where plaster fell off, beside the opening's frame
		for _, m in ipairs({ { 0, 7, 1 }, { 1, 8, 1 } }) do
			f.stone("Patch", u + m[1], u + m[1] + m[3], m[2], m[2], { Inset = 0.16 })
		end
		f.course("InnerBand", lo, hi, 10, 1, 4, 6, { Inset = 0.03 })
	end
	f.fill("Inner", 1, 10, plaster, { 0.12 }, lo, hi)
end

-- row 0 inside the walls: what you walk on
local function groundFloor(L, styleName, nx, nz)
	local a, bx, bz = 1, nx - 2, nz - 2
	local o = { Inset = 0.02, Out = WAYS.Up }
	-- a border along the walls
	local function border(k, role, least, most)
		local x0, x1, z0, z1 = a + k, bx - k, a + k, bz - k
		for _, z in ipairs({ z0, z1 }) do
			local x = x0
			for _, w in ipairs(L.cut(x1 - x0 + 1, least, most)) do L.stone(role, x, 0, z, x + w - 1, 0, z, o) x += w end
		end
		for _, x in ipairs({ x0, x1 }) do
			local z = z0 + 1
			for _, w in ipairs(L.cut(z1 - z0 - 1, least, most)) do L.stone(role, x, 0, z, x, 0, z + w - 1, o) z += w end
		end
	end
	border(0, "FloorEdge", 3, 5) -- (under the wall)
	border(1, "FloorEdge", styleName == "Marble" and 3 or 2, 4)
	if styleName == "Sandstone" then
		for z = a + 2, bz - 2 do
			for x = a + 2, bx - 2 do
				local dx, dz = math.abs(x - (nx - 1) / 2), math.abs(z - (nz - 1) / 2)
				local role = floor(dx + dz) % 4 == 0 and "FloorTile" or (floor(dx + dz) % 4 == 2 and "FloorEdge" or "Floor")
				L.stone(role, x, 0, z, x, 0, z, o)
			end
		end
	elseif styleName == "Marble" then
		for z = a + 2, bz - 2, 2 do
			for x = a + 2, bx - 2, 2 do
				L.stone(((x + z) // 2) % 2 == 0 and "FloorTile" or "Floor", x, 0, z, x + 1, 0, z + 1, o)
			end
		end
	else
		for z = a + 2, bz - 2 do -- boards
			local x = a + 2
			for _, w in ipairs(L.cut(bx - a - 3, 2, 5)) do L.stone("Floor", x, 0, z, x + w - 1, 0, z, o) x += w end
		end
	end
end

---------------------------------------------------------------- a whole body
local function wallBody(L, styleName, S)
	local nx, ny, nz = S.Cells[1], S.Cells[2], S.Cells[3]
	Outside[styleName](newFace(L, nx, nz, 1), "Wall")
	Outside[styleName](newFace(L, nx, nz, 3), "Wall")
	-- the walk on top, boards or flags between the two rims
	for z = 1, nz - 2 do
		local x = 0
		for _, w in ipairs(L.cut(nx, 2, 5)) do
			L.stone("Deck", x, ny - 1, z, x + w - 1, ny - 1, z, { Inset = 0.06 + 0.03 * (z % 2), Out = WAYS.Up })
			x += w
		end
	end
	-- rubble in between: you see it when the wall breaks open
	for y = 0, ny - 2 do
		for z = 1, nz - 2, 2 do
			local x = 0
			for _, w in ipairs(L.cut(nx, 1, 3)) do
				L.stone("Fill", x, y, z, x + w - 1, y, z + 1, nil)
				x += w
			end
		end
	end
end

local function roomBody(L, styleName, S, pause)
	local nx, ny, nz = S.Cells[1], S.Cells[2], S.Cells[3]
	local lx, lz = nx - 1, nz - 1
	for _, c in ipairs({ { 0, 0, 1, 1 }, { lx, 0, -1, 1 }, { lx, lz, -1, -1 }, { 0, lz, 1, -1 } }) do
		local x, z = c[1], c[2]
		local out = (x == 0 and WAYS.XMinus or WAYS.XPlus) + (z == 0 and WAYS.ZMinus or WAYS.ZPlus)
		Corner[styleName](L, function(role, y0, y1, alongX, alongZ, inset)
			L.stone(role, x, y0, z, x + c[3] * alongX, y1, z + c[4] * alongZ, { Inset = inset, Out = out })
		end)
	end
	for side = 1, 4 do
		local f = newFace(L, nx, nz, side)
		if side == 1 then -- the doorstep, a low flat stone before the floor
			local a, b = openingOf("Door", nx)
			f.stone("Base", a, (a + b) // 2, 0, 0, { Low = true })
			f.stone("Base", (a + b) // 2 + 1, b, 0, 0, { Low = true })
		end
		Outside[styleName](f, side == 1 and "Door" or "Window")
		if pause then pause() end
	end
	-- (the inner cubes in the corners belong to the beads)
	for side = 1, 4 do inside(newFace(L, nx, nz, side, true), styleName, side == 1 and "Door" or "Window") end
	for _, x in ipairs({ 1, lx - 1 }) do -- a bead down each corner, where two walls meet
		for _, z in ipairs({ 1, lz - 1 }) do L.stone("InnerBand", x, 1, z, x, ny - 2, z, { Show = true }) end
	end
	if pause then pause() end
	groundFloor(L, styleName, nx, nz)
	for _, z in ipairs(S.Beams) do
		local half = nx // 2
		L.stone("Beam", 2, ny - 2, z, half - 1, ny - 2, z, { Inset = 0.06, Out = WAYS.Down, Shade = 1 })
		L.stone("Beam", half, ny - 2, z, nx - 3, ny - 2, z, { Inset = 0.06, Out = WAYS.Down, Shade = 1 })
	end
	for z = 1, lz - 1 do -- the ceiling, and the deck you walk on above it
		local x = 1
		for _, w in ipairs(L.cut(nx - 2, 3, 5)) do
			L.stone("Deck", x, ny - 1, z, x + w - 1, ny - 1, z, { Inset = 0.06 + 0.03 * (z % 2), Out = WAYS.Up })
			x += w
		end
	end
end

function CastleMasonry.Body(shape: string, styleName: string, variant: number, pause: (() -> ())?)
	local L = newLay(styleName, shape .. styleName .. variant)
	local S = Data.Shapes[shape]
	if S.Hollow then roomBody(L, styleName, S, pause) else wallBody(L, styleName, S) end
	return L
end

---------------------------------------------------------------- what is on top
-- all round the rim: spots = where a merlon starts and how wide it is
local function battlements(L, styleName, nx, ny, nz, room)
	local lx, lz = nx - 1, nz - 1
	local spots = room and { { 0, 2 }, { 4, 3 }, { 9, 3 }, { 14, 2 } } or { { 1, 2 }, { 5, 2 }, { 9, 2 }, { 13, 2 } }
	local sides = room and { 1, 2, 3, 4 } or { 1, 3 }
	local function rim(s, u0, u1, y0, y1, role, o)
		local x0, z0, x1, z1
		if s == 1 then x0, z0, x1, z1 = u0, 0, u1, 0 elseif s == 3 then x0, z0, x1, z1 = u0, lz, u1, lz
		elseif s == 2 then x0, z0, x1, z1 = lx, u0, lx, u1 else x0, z0, x1, z1 = 0, u0, 0, u1 end
		o.Out = o.Out or ALL
		L.stone(role, x0, y0, z0, x1, y1, z1, o)
	end
	for _, s in ipairs(sides) do
		local n = (s == 1 or s == 3) and nx or nz
		if styleName == "Sandstone" then
			-- a low wall with stepped teeth on it
			local u = 0
			for _, w in ipairs(L.cut(n, 3, 5)) do rim(s, u, u + w - 1, ny, ny, "Merlon", { Inset = 0.08, Out = SIDEWAYS }) u += w end
			for _, p in ipairs(spots) do
				rim(s, p[1], p[1] + p[2] - 1, ny + 1, ny + 1, "Merlon", { Inset = 0.08 })
				if p[2] == 3 then rim(s, p[1] + 1, p[1] + 1, ny + 2, ny + 2, "Cap", { Inset = 0.08 })
				elseif not room then rim(s, p[1], p[1] + 1, ny + 2, ny + 2, "Cap", { Inset = 0.08, Low = true })
				else
					local c = p[1] == 0 and 0 or n - 1
					rim(s, c, c, ny + 2, ny + 2, "Cap", { Inset = 0.08 })
				end
			end
		elseif styleName == "Marble" then
			-- a balustrade: posts with a gold ball, balusters, a rail
			local posts = room and { 0, 5, 10, n - 1 } or { 3, 12 }
			for _, u in ipairs(posts) do
				rim(s, u, u, ny, ny + 1, "Merlon", { Inset = 0.03 })
				rim(s, u, u, ny + 2, ny + 2, "Finial", { Inset = 0.14 })
			end
			for u = 0, n - 1 do
				if (u + (u > 7 and 1 or 0)) % 2 == 1 then rim(s, u, u, ny, ny, "Rail", { Inset = 0.16, Out = SIDEWAYS }) end
			end
			local u = 0
			while u < n do
				local w = 0
				local function open(k)
					local x, z = k, 0
					if s == 2 then x, z = lx, k elseif s == 3 then x, z = k, lz elseif s == 4 then x, z = 0, k end
					return k < n and L.free(x, ny + 1, z)
				end
				while open(u + w) and w < 6 do w += 1 end
				if w > 0 then rim(s, u, u + w - 1, ny + 1, ny + 1, "Rail", { Inset = 0.06, Low = true }) end
				u += max(w, 1)
			end
		elseif styleName == "Timber" then
			for _, p in ipairs(spots) do
				for k = 0, p[2] - 1 do
					rim(s, p[1] + k, p[1] + k, ny, ny + ((p[2] == 3 and k == 1 or p[2] == 2 and k == 0) and 2 or 1), "Merlon", { Inset = 0.1 })
				end
			end
			local u = 0
			for _, w in ipairs(L.cut(n, 3, 5)) do -- a rail between them
				rim(s, u, u + w - 1, ny, ny, "Trim", { Inset = 0.2, Low = true })
				u += w
			end
		else
			for _, p in ipairs(spots) do
				rim(s, p[1], p[1] + p[2] - 1, ny, ny + 1, "Merlon", { Inset = 0.1 })
				rim(s, p[1], p[1] + p[2] - 1, ny + 2, ny + 2, "Cap", { Inset = 0, Low = true })
			end
		end
	end
end

-- Rings of tiles, each a cube further in and a cube higher. The lowest lies on the wall and sticks out Eave cubes past it.
local function pointed(L, nx, ny, nz)
	local e = Data.Eave
	local rand = L.Rand
	local function ring(k, y, role, offset, insets, wide)
		local x0, x1, z0, z1 = k, nx - 1 - k, k, nz - 1 - k
		local function corner(x, z) L.stone("RoofEdge", x, y, z, x, y, z, { Inset = 0, Out = ALL }) end
		if role == "Roof" then
			corner(x0, z0) corner(x1, z0) corner(x0, z1) corner(x1, z1)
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
	ring(-e, ny, "Eave", 4, { 0 }, 4)
	for k = 1 - e, 0 do ring(k, ny, "Eave", 2 + 2 * (k % 2), { 0.1 }, 5) end
	local i = 0
	while true do
		local k, y = i - e + 1, ny + 1 + i
		if k * 2 >= nx - 2 then
			L.stone("RoofEdge", k, y, k, nx - 1 - k, y, nz - 1 - k, { Inset = 0, Out = ALL })
			L.stone("Finial", nx // 2 - 1, y + 1, nz // 2 - 1, nx // 2, y + 1, nz // 2, { Inset = 0.3, Out = ALL })
			L.stone("Finial", nx // 2 - 1, y + 2, nz // 2 - 1, nx // 2, y + 2, nz // 2, { Inset = 0.52, Out = ALL })
			break
		end
		ring(k, y, "Roof", 1 + i % 2, { 0, 0.09 }, 2)
		i += 1
	end
end

function CastleMasonry.Top(shape: string, styleName: string, roof: string)
	if roof == "Flat" then return nil end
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
