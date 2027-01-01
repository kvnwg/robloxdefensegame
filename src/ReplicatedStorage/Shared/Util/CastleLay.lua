-- CastleLay: laying stones into cells: what Util.CastleMasonry makes the looks of castle parts with (no Instances; colours in
-- Data.CastleParts).
--
--   CastleLay.New(styleName, seedText) -> L        an empty look; the same text gives the same random numbers on every machine
--     L.Stones[s] = { Role, Shade, Tint, Inset, Out, Low, Show, F, X0, Y0, Z0, X1, Y1, Z1 }: a box of cells (from 0 = left,
--       bottom, front of the look) that looks like one stone. Out = the ways it faces (Ways, added up): there it lies Inset
--       studs back from its cells' edge. Low = a flat stone; Show = it shows although cubes lie all round it; Hang = cloth: it
--       hangs from what is beside or over it; Lap = studs it reaches back (+z) into the wall of another look
--       Role: as in Data.CastleParts Styles; with a dye behind it ("Roof~Violet") in that one's colours
--     L.At[Key(x, y, z) + F * PerFrame] = the stone in a cell, or Away (a cube of another look is there), or Hold (stays empty)
--     L.Frame(f) = from now on cells are those of frame f. 0 = straight, as the look lies; the others are grids turned to any
--       angle (the facets of a round tower, a slanted wall): L.Frames[f] = { X, Z = where its cell corner 0, 0 is in straight
--       cells, Yaw = as in CFrame.Angles(0, Yaw, 0), Edge = function(z) -> the first and last
--       cell of row z and how much of them is cut off at the ends (cells; less than 0 = added) }.
--       Cells of two frames know nothing of each other
--     L.stone(role, x0, y0, z0, x1, y1, z1, o), L.hold(box), L.away(box), L.clear(box), L.free(x, y, z), L.cut(n, least, most)
--   CastleLay.Face(L, o) -> F                      one side of what is laid, with its own coordinates: u along it, y up, d cubes deep
--     o = { N = its length, X, Z = its first cell (the outermost cubes), Look = "Front" (-z), "Back", "Left" (-x) or "Right": u goes
--           along x, or along z, Out = the ways its stones face (else the way it looks) }
--     F.stone(role, u0, u1, y0, y1, o), F.both (the same mirrored too), F.course, F.post, F.fill (what is left becomes wall):
--     these from u = F.A to F.B
local Shared = script.Parent.Parent
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local Trim = require(Shared.Data:WaitForChild("CastleTrims"))

local CastleLay = {}

local floor, min, max = math.floor, math.min, math.max
local WAYS = { XMinus = 1, XPlus = 2, Down = 4, Up = 8, ZMinus = 16, ZPlus = 32 }
CastleLay.Ways = WAYS
CastleLay.All, CastleLay.Sideways = 63, 1 + 2 + 16 + 32

local HOLD, AWAY = -1, -2
CastleLay.Away = AWAY

-- cells from -4 to 59 up, any 64 in a row along x and z (what sticks out of a part: from -12 on), frames from 0 on
local PER_FRAME = 64 * 64 * 64
CastleLay.PerFrame = PER_FRAME
function CastleLay.Key(x: number, y: number, z: number): number
	return (x + 4) + 64 * ((y + 4) + 64 * (z + 4))
end
local keyOf = CastleLay.Key

function CastleLay.Rng(text: string)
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

-- A role's colours in a style: its own, else those of the role it stands for (Data.RoleOf, step by step), else the wall's. A dyed role
-- ("Roof~Violet", "Cloth~Red": Data.CastleTrims Dyes) has the same colours in every style, and so has the pole of a flag ("Mast")
local dyed = {}
function CastleLay.ColorsOf(style, role: string)
	local list = role and dyed[role]
	if list == nil and role then
		local part, dye = role:match("^(%a+)~(%a+)$")
		list = part and Trim.Dyes[dye][part] or role == "Mast" and Trim.Mast or false
		dyed[role] = list
	end
	if list then return list end
	while role and not style[role] do role = Data.RoleOf[role] end
	return style[role or "Wall"]
end

function CastleLay.New(styleName: string, seedText: string)
	local L = { At = {}, Stones = {}, Frames = {}, Rand = CastleLay.Rng(seedText), StyleName = styleName, Style = Data.Styles[styleName] }
	local at, style = L.At, L.Style
	local lastOf = {}
	local frame, base = nil, 0 -- the frame, and what is added to a cell's key in it

	function L.Frame(f: number, info)
		frame, base = f ~= 0 and f or nil, f * PER_FRAME
		if info then L.Frames[f] = info end
	end
	function L.colors(role): number
		return #CastleLay.ColorsOf(style, role)
	end
	function L.free(x, y, z): boolean
		return at[keyOf(x, y, z) + base] == nil
	end
	local function mark(what, x0, y0, z0, x1, y1, z1)
		for x = x0, x1 do for y = y0, y1 do for z = z0, z1 do at[keyOf(x, y, z) + base] = what end end end
	end
	function L.hold(...) mark(HOLD, ...) end
	function L.away(...) mark(AWAY, ...) end
	function L.isAway(x, y, z): boolean
		return at[keyOf(x, y, z) + base] == AWAY
	end
	function L.clear(...) mark(nil, ...) end
	-- one stone over these cells; where some are taken, a few smaller ones over the free ones
	function L.stone(role, x0, y0, z0, x1, y1, z1, o)
		o = o or {}
		if x0 > x1 then x0, x1 = x1, x0 end
		if z0 > z1 then z0, z1 = z1, z0 end
		local free, taken = 0, 0
		for x = x0, x1 do
			for y = y0, y1 do
				for z = z0, z1 do
					if at[keyOf(x, y, z) + base] == nil then free += 1 else taken += 1 end
				end
			end
		end
		if free == 0 then return nil end
		if taken > 0 then
			local function open(xa, ya, za, xb, yb, zb): boolean
				for x = xa, xb do for y = ya, yb do for z = za, zb do if at[keyOf(x, y, z) + base] ~= nil then return false end end end end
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
		local rand = L.Rand
		local n = L.colors(role)
		local shade = o.Shade
		if not shade then
			shade = 1 + floor(rand() * n)
			if n > 1 and shade == lastOf[role] then shade = shade % n + 1 end
		end
		lastOf[role] = shade
		local stone = {
			Role = role, Shade = shade, Tint = o.Tint or rand() * 2 - 1, Inset = o.Inset or 0, Out = o.Out or 0, Low = o.Low or nil, Show = o.Show or nil,
			Hang = o.Hang or nil, Lap = o.Lap or nil,
			F = frame, X0 = x0, Y0 = y0, Z0 = z0, X1 = x1, Y1 = y1, Z1 = z1,
		}
		table.insert(L.Stones, stone)
		local id = #L.Stones
		for x = x0, x1 do for y = y0, y1 do for z = z0, z1 do at[keyOf(x, y, z) + base] = id end end end
		return stone
	end
	function L.shadeAt(x, y, z): number?
		local s = at[keyOf(x, y, z) + base]
		return s and s > 0 and L.Stones[s].Shade or nil
	end
	-- lengths that add up to n, each from `least` to `most` (a rest too short goes to the one before)
	function L.cut(n: number, least: number, most: number): { number }
		local list = {}
		while n > 0 do
			local k = min(n, least + floor(L.Rand() * (most - least + 1)))
			if n - k > 0 and n - k < least then k = n <= most and n or max(least, n - least) end
			table.insert(list, k)
			n -= k
		end
		return list
	end
	return L
end

function CastleLay.Face(L, o)
	local x0, z0, look = o.X or 0, o.Z or 0, o.Look or "Front"
	local F = { N = o.N, L = L, A = 0, B = o.N - 1 }
	local out = o.Out or ({ Front = WAYS.ZMinus, Back = WAYS.ZPlus, Left = WAYS.XMinus, Right = WAYS.XPlus })[look]
	local function cell(u, d)
		if look == "Front" then return x0 + u, z0 + d elseif look == "Back" then return x0 + u, z0 - d end
		return x0 + (look == "Left" and d or -d), z0 + u
	end
	function F.free(u, y, d): boolean
		local x, z = cell(u, d or 0)
		return u >= 0 and u < F.N and L.free(x, y, z)
	end
	-- p = { Inset, Shade, Low, Show, Out, D = first cube deep, Deep = how many cubes deep }
	function F.stone(role, u0, u1, y0, y1, p)
		p = p or {}
		u0, u1 = max(u0, 0), min(u1, F.N - 1)
		if u0 > u1 then return nil end
		local d0 = p.D or 0
		local xa, za = cell(u0, d0)
		local xb, zb = cell(u1, d0 + (p.Deep or 1) - 1)
		return L.stone(role, xa, y0, za, xb, y1, zb, { Inset = p.Inset, Shade = p.Shade, Low = p.Low, Show = p.Show, Out = p.Out or out })
	end
	function F.both(role, u0, u1, y0, y1, p)
		F.stone(role, u0, u1, y0, y1, p)
		F.stone(role, F.N - 1 - u1, F.N - 1 - u0, y0, y1, p)
	end
	function F.hold(u0, u1, y0, y1, deep)
		local xa, za = cell(u0, 0)
		local xb, zb = cell(u1, deep - 1)
		L.hold(min(xa, xb), y0, min(za, zb), max(xa, xb), y1, max(za, zb))
	end
	function F.clear(u, y, deep) -- cells that were held are free again
		for d = 0, deep - 1 do
			local x, z = cell(u, d)
			L.clear(x, y, z, x, y, z)
		end
	end
	function F.shade(u, y): number?
		local x, z = cell(u, 0)
		return L.shadeAt(x, y, z)
	end
	-- a course of stones all along the side, h rows high, wherever that many are free
	function F.course(role, y, h, least, most, p)
		local u, last = F.A, F.B
		local function open(at): boolean
			for yy = y, y + h - 1 do if not F.free(at, yy) then return false end end
			return true
		end
		while u <= last do
			local k = 0
			while u + k <= last and open(u + k) do k += 1 end
			for _, w in ipairs(L.cut(k, least, most)) do
				F.stone(role, u, u + w - 1, y, y + h - 1, p)
				u += w
			end
			if k == 0 then u += 1 end
		end
	end
	-- a post of stones one over the other
	function F.post(role, u0, u1, y0, y1, least, most, p)
		local y = y0
		for _, k in ipairs(L.cut(y1 - y0 + 1, least, most)) do
			F.stone(role, u0, u1, y, y + k - 1, p)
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

return CastleLay
