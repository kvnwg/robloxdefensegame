-- CastleMasonry: what the cubes of castle parts are laid as (no Instances; colours and sizes in Data.CastleParts). User requests
-- 2026-12-31: "make the structures have more cubes", "i want it to feel like a gaem where u can actualyl build a sick looking
-- castle": the small cubes show as masonry (stones of different sizes, plinths, corbels, arched doors and windows, beams and
-- braces, tiled roofs, panelled rooms), not as a finer grid.
--
-- A part isn't laid as one: it is put together from looks (which ones and where: Util.CastleShapes), so a doorway anywhere, a hatch
-- anywhere and a gap in the battlements cost a few more looks and not a new part. Each function here lays one (Util.CastleLay), in
-- its own cells from 0 on, as if it faced the front (-Z). lay.Plan = where its sections begin, lay.Wall = it is a piece of a wall.
--   Straight walls of rooms and towers, two cubes thick (rows 0 to 12, and 13 to 15 = the crown):
--     Bay(style, kind, wide, left, right, orn, door)   a stretch of it (door = cubes, when its doorway is a wider one). kind "Door": a doorway with jambs `left` and `right` cubes wide;
--       "Window" (WindowBay[style] wide); "Plain" with an ornament, "A" or "B", when there is room
--     Corner(style)          2 x 2 cubes
--     Crown(style, n)        of a side n long, laid like the sails of a windmill: from its left corner up to the next side's
--   Round tower (16 flat facets, rows 0 to 15): Facet(style, orn) the one in the middle of a side; Arc(style, left, right) the
--     three between the middles of two sides (left, right: that side is flat); Flat(style, left) a side that is flat, where a part
--     joins: with a doorway whose jamb is `left` wide, or without one
--   Floor(style, nx, nz, holes, round), Ceiling(...)   holes = { { x, z } }, the first cells of the hatches; Ladder(style, from, free)
--   On top: Rim(style, long, phase, form), RimCorner(style, form), RimRound(style, k, form), RimSlant(style, back, a, b, form),
--     Roof(style, nx, nz, form), Eave(style, n), EaveCorner(style), Cone(style, form) = a quarter of a round tower's roof, ConeEave(style)
--     form = the battlements or roof (Data.CastleTrims Tops; nil: the style's own). RoofTop(form, nx, nz or nil = round) -> the row over it
--   Banners, the same in every style (dye, sign: Data.CastleTrims; sign nil = only a stripe): they hang one cube before a wall, whose first cube is behind their cell 0, 0, 1:
--     Banner(dye, sign), Banner(dye, sign, f) before facet f of a round tower or a slanted wall (back = its other side);
--     Flag(dye, sign) on a pole behind a corner's battlements, Pennant(dye, row) on a roof's point
--   Wall(style, variant, freeLeft, freeRight), Slant(style, variant), Bridge(style), Haunch(style), Stairs(style)
--   Jetty(style, far, posts, wall, joined)   stone brackets under a part that sticks out over this one; JettyFoot(w) = the lowest
--                                            row of one that reaches w cubes out
--   GateFace(style), GatePost(style, door), GateTop(style, holes), Grate(style, k), GateCrest(style, sign), GateFlag(style)
--
-- How it works: details are laid first, the plain wall fills what is left. The rows follow from the height and are the same for
-- every style and shape so that parts line up: the foot, the wall, a string course (a door's keystone sits in it), what carries
-- the top (corbels, joists), the band, the walk.
local Data = require(script.Parent.Parent:WaitForChild("Data"):WaitForChild("CastleParts"))
local Trims = require(script.Parent.Parent:WaitForChild("Data"):WaitForChild("CastleTrims"))
local Lay = require(script.Parent:WaitForChild("CastleLay"))

local CastleMasonry = {}

local floor, min, max = math.floor, math.min, math.max
local WAYS, ALL, SIDEWAYS = Lay.Ways, Lay.All, Lay.Sideways
local UP, DOWN, FRONT, BACK, LEFT, RIGHT = WAYS.Up, WAYS.Down, WAYS.ZMinus, WAYS.ZPlus, WAYS.XMinus, WAYS.XPlus
CastleMasonry.Ways, CastleMasonry.Key, CastleMasonry.Away, CastleMasonry.ColorsOf = WAYS, Lay.Key, Lay.Away, Lay.ColorsOf

local ROWS = Data.Build.Rows
local P = { Foot = 3, Low = 3, High = ROWS - 5, String = ROWS - 4, Carry = ROWS - 3, Band = ROWS - 2, Walk = ROWS - 1 }
P.Mid = (P.Low + P.High) // 2
CastleMasonry.Rows = P

local function new(styleName: string, name: string)
	return Lay.New(styleName, name .. styleName)
end
-- The material a stonework is nearest to (Data.CastleParts like): itself for the four. perStyle = a table by style; one that isn't in
-- it has what its material has
local function near(styleName: string): string return Data.Styles[styleName].Like or styleName end
CastleMasonry.Near = near
local function perStyle(list) return setmetatable(list, { __index = function(_, name) return rawget(list, near(name)) end }) end

-- stones a wall is filled with: { wide, high, how often }
local ASHLAR = { { 3, 2, 5 }, { 2, 2, 4 }, { 4, 2, 2 }, { 3, 1, 3 }, { 2, 1, 2 }, { 1, 2, 1 }, { 1, 1, 0.5 } }
local COURSES = { { 4, 1, 4 }, { 3, 1, 3 }, { 5, 1, 2 }, { 4, 2, 3 }, { 3, 2, 3 }, { 2, 2, 2 }, { 2, 1, 1 }, { 1, 2, 1 }, { 1, 1, 0.5 } }
local SLABS = { { 3, 3, 4 }, { 4, 2, 3 }, { 3, 2, 4 }, { 2, 2, 3 }, { 1, 3, 2 }, { 1, 2, 2 }, { 2, 1, 1 }, { 1, 1, 1 } }
local PLASTER = { { 6, 3, 3 }, { 5, 3, 3 }, { 4, 3, 3 }, { 3, 3, 3 }, { 3, 2, 2 }, { 2, 3, 2 }, { 2, 2, 2 }, { 1, 3, 1 }, { 1, 2, 1 }, { 2, 1, 1 }, { 1, 1, 1 } }
local PANEL = { { 6, 4, 4 }, { 6, 3, 4 }, { 4, 4, 3 }, { 4, 3, 3 }, { 3, 4, 3 }, { 3, 3, 3 }, { 2, 4, 2 }, { 2, 3, 2 }, { 3, 2, 1 }, { 2, 2, 1 }, { 1, 4, 0.3 }, { 1, 3, 0.3 }, { 1, 2, 0.2 }, { 2, 1, 0.2 }, { 1, 1, 0.1 } } -- (plaster inside)

---------------------------------------------------------------- doors and windows
-- how wide they are, the rows they reach over (the topmost one is an arch), and how much of the arch is open
local OPEN = { Door = Data.Shapes.Room.Door, Window = Data.Shapes.Room.Window, Slim = { Width = 3, From = 4, To = 10, Arch = 1 } }
CastleMasonry.Openings = OPEN

-- an opening from u = a on -> its first and last cell, its rows, the first and last cell of the arch
local function openingOf(f, kind: string, a: number) -- (f.Wide = a doorway wider than usual)
	local O = OPEN[kind]
	local wide = kind == "Door" and f.Wide or O.Width
	local open = O.Arch + wide - O.Width
	local ta = a + (O.Width - O.Arch) // 2
	return a, a + wide - 1, O.From, O.To, ta, ta + open - 1
end

local function opening(f, kind: string, at: number)
	local a, b, y0, y1, ta, tb = openingOf(f, kind, at)
	if f.Low then y0 = 0 end -- (a gate has no floor)
	f.hold(a, b, y0, y1 - 1, 2)
	f.hold(ta, tb, y1, y1, 2)
	if kind == "Door" and not f.Low then -- the threshold, as high as the floor: rooms that join meet without a step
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

-- An opening walled up by hand: rough stones between its jambs, a little further in than the wall, so that one sees where it was
local function wallUp(L, f, g, at)
	local a, b, y0, y1, ta, tb = openingOf(f, "Door", at)
	if f.Low then y0 = 0 end
	for y = y0, y1 do for u = y == y1 and ta or a, y == y1 and tb or b do f.clear(u, y, 2) end end
	for _, face in ipairs({ f, g }) do
		for y = y0, y1, 2 do
			local x0, x1 = y == y1 and ta or a, y == y1 and tb or b
			local u = x0 - ((y - y0) // 2 % 2)
			while u <= x1 do
				if u + 1 >= x0 then face.stone("Base", max(u, x0), min(u + 1, x1), y, min(y + 1, max(y, y1 - 1)), { Inset = 0.36 + 0.04 * ((u + y) % 2) }) end
				u += 2
			end
		end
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
local function hood(f, a, b, y)
	f.stone("Hood", a, (a + b) // 2, y, y, { Inset = 0 })
	f.stone("Hood", (a + b) // 2 + 1, b, y, y, { Inset = 0 })
end

---------------------------------------------------------------- ornaments
-- a cross-shaped arrow slit in a panel of dressed stone, its middle at u, row y
local function slit(f, u, y)
	f.stone("Slit", u, u, y - 2, y + 2, { Inset = 0.62 })
	for _, d in ipairs({ -1, 1 }) do
		f.stone("Slit", u + d, u + d, y, y, { Inset = 0.62 })
		f.stone("Trim", u - 1, u + 1, y + 3 * d, y + 3 * d, { Inset = 0.06 })
		f.stone("Trim", u + d, u + d, y - 2, y - 1, { Inset = 0.14 })
		f.stone("Trim", u + d, u + d, y + 1, y + 2, { Inset = 0.14 })
	end
end

-- a diamond of cubes round (u, y): roles by how far from its middle
local function diamond(f, u, y, roles, inset)
	local r = #roles - 1
	for dy = -r, r do
		for du = -r, r do
			local d = math.abs(du) + math.abs(dy)
			if d <= r then f.stone(roles[d + 1], u + du, u + du, y + dy, y + dy, { Inset = inset }) end
		end
	end
end

-- a niche with a carved screen, five cubes wide, its middle at u
local function niche(f, mid)
	for y = P.Mid - 2, P.Mid + 2 do
		for u = mid - 1, mid + 1 do
			if y < P.Mid + 2 or u == mid then f.stone("Screen", u, u, y, y, { Inset = (u + y) % 2 == 0 and 0.4 or 0.6 }) end
		end
	end
	f.post("Trim", mid - 2, mid - 2, P.Mid - 2, P.Mid + 2, 1, 2, { Inset = 0.12 })
	f.post("Trim", mid + 2, mid + 2, P.Mid - 2, P.Mid + 2, 1, 2, { Inset = 0.12 })
	f.stone("Trim", mid - 1, mid + 1, P.Mid + 3, P.Mid + 3, { Inset = 0.08 })
	f.stone("Trim", mid - 1, mid - 1, P.Mid + 2, P.Mid + 2, { Inset = 0.12 })
	f.stone("Trim", mid + 1, mid + 1, P.Mid + 2, P.Mid + 2, { Inset = 0.12 })
	f.stone("Hood", mid - 2, mid + 2, P.Mid - 3, P.Mid - 3, { Inset = 0 })
end

local function moss(f, clumps)
	local rand = f.L.Rand
	for _ = 1, clumps do -- single cubes low on the wall
		local u = f.A + floor(rand() * (f.B - f.A + 1))
		local turn = rand() < 0.5 and 1 or -1
		for _, m in ipairs({ { 0, 0 }, { turn, 0 }, { turn, 1 }, { -turn, rand() < 0.5 and 0 or 3 }, { 2 * turn, 2 } }) do
			local at, y = u + m[1], P.Low + m[2]
			if at >= f.A and at <= f.B and f.free(at, y) then f.stone("Moss", at, at, y, y, { Inset = 0.2 + rand() * 0.08 }) end
		end
	end
end

---------------------------------------------------------------- the four styles, outside
-- Body[style](f, what, a, orn): rows 0 to 12. what = "Door", "Window" or "Slim" (from u = a on), "Plain", or "Wall" (a whole wall)
local Body = perStyle({})

-- What a wall's face has in its bays, from the left: Data.Faces of them, and the wall's back has one three further on. A letter a bay:
-- O = the style's own (an arrow slit, an inlay), B = a banner (a look of its own that hangs before it: BannerAt), P = plain; Timber: S = a brace, X = a cross of two;
-- Sandstone: D = tiles, N = a niche. Quiet stretches between the others, and no two of the same next to each other in a long wall
local TWO = { "OO", "PB", "OP", "BO", "PO", "BP" }
local FACES = perStyle({
	Stone = TWO, Marble = TWO, Timber = { "SXS", "PBP", "SPS", "XPX", "PXP", "BPB" },
	Sandstone = { "DDDD", "PNNP", "DPPD", "PBBP", "DNND", "PDDP" },
	DragonboneBarricade = TWO, MagmaRampart = TWO, StarwheelHall = TWO,
})
local function facesOf(styleName: string, variant: number, back: boolean): string
	return FACES[styleName][(variant + (back and 3 or 0)) % Data.Faces + 1]
end
-- The middle of the banner on a wall's face, cells from its left end as one looks at it: one a face, over one of its bays (timber: before
-- the middle one). Every face has room for one; without every only those whose letters say so have it, else nil
function CastleMasonry.BannerAt(styleName: string, variant: number, back: boolean, every: boolean?): number?
	local letters = facesOf(styleName, variant, back)
	local first = letters:find("B")
	if not first and not every then return nil end
	if near(styleName) == "Timber" then return 11 + variant % 2 end
	first = first or 1 + (variant + (back and 1 or 0)) % 2
	if #letters == 4 then return ({ 8, 8, 15, 15 })[first] end
	return first == 1 and 7 or 16
end

function Body.Stone(f, what, at, orn)
	local mid = (f.N - 1) // 2
	if what == "Door" then
		local a, b, _, y1, ta, tb = opening(f, what, at)
		arch(f, a, b, 0, y1, ta, tb, 0.16)
		outerArch(f, "Quoin", a, b, y1, 0.02)
	elseif what == "Window" or what == "Slim" then
		local a, b, y0, y1, ta, tb = opening(f, what, at)
		hood(f, a - 2, b + 2, y0 - 1)
		arch(f, a, b, y0, y1, ta, tb, 0.05)
		panes(f, a, b, y0, y1, ta, tb)
	elseif what == "Wall" then
		local half = f.N // 2 - 1
		for _, u in ipairs({ 2, half, f.N - 4 }) do -- buttresses, stepping back at the top (none beside a dressed end)
			if u < f.A + 2 and f.A > 0 or u > f.B - 3 and f.B < f.N - 1 then continue end
			f.post("Quoin", u, u + 1, P.Low - 1, P.High - 3, 1, 2, { Inset = 0.02 })
			f.stone("Quoin", u, u + 1, P.High - 2, P.High - 1, { Inset = 0.13 })
			f.stone("Quoin", u, u + 1, P.High, P.High, { Inset = 0.24 })
		end
		local u = (3 + half) // 2
		for k, at2 in ipairs({ u, f.N - 1 - u }) do
			local kind = orn:sub(k, k)
			if kind == "O" then slit(f, at2, P.Mid) end
		end
	elseif orn == "A" then
		slit(f, mid, P.Mid)
	end
	f.course("Base", 0, 2, 2, 4, { Inset = 0 })
	f.course("Base", 2, 1, 2, 4, { Inset = 0.13 })
	f.course("String", P.String, 1, 3, 5, { Inset = 0.12 })
	moss(f, f.N > 12 and 3 or f.N > 5 and 1 or 0)
	f.fill("Wall", P.Low, P.High, ASHLAR, { 0.3, 0.34, 0.38, 0.3, 0.36, 0.22 })
end

function Body.Timber(f, what, at, orn)
	local beam, soft = { Inset = 0.08 }, { Inset = 0.14 }
	-- a beam from corner to corner of the panel from column a to b, / (way 1) or \ (-1); each cube on overlaps the one before, so
	-- that it holds together
	local function brace(a, b, way)
		local tall, wide = P.High - P.Low, b - a
		for i = 0, wide do
			local y0 = max(0, floor(tall * (i - 0.5) / wide + 0.5))
			local y1 = min(tall, floor(tall * (i + 0.5) / wide + 0.5))
			local u = way == 1 and a + i or b - i
			f.stone("Trim", u, u, P.Low + y0, P.Low + y1, soft)
		end
	end
	if what == "Door" then
		local a, b, _, y1, ta, tb = opening(f, what, at)
		f.both("Trim", a - 1, a - 1, 0, y1, { Inset = 0.02 })
		f.stone("Trim", b + 1, b + 1, 0, y1, { Inset = 0.02 })
		f.stone("Trim", a - 1, a - 1, 0, y1, { Inset = 0.02 })
		f.stone("Trim", a, ta - 1, y1, y1, soft)
		f.stone("Trim", tb + 1, b, y1, y1, soft)
		f.stone("Trim", a - 1, (a + b) // 2, y1 + 1, y1 + 1, { Inset = 0 })
		f.stone("Trim", (a + b) // 2 + 1, b + 1, y1 + 1, y1 + 1, { Inset = 0 })
		for _, u in ipairs({ a - 2, b + 2 }) do -- a carved board beside each post
			f.stone("Shutter", u, u, P.Foot, P.High, { Inset = 0.12, Shade = 1 })
		end
	elseif what == "Window" or what == "Slim" then
		local a, b, y0, y1, ta, tb = opening(f, what, at)
		-- a flower box under the window, shutters beside it
		f.stone("Trim", a - 1, (a + b) // 2, y0 - 2, y0 - 2, { Inset = 0 })
		f.stone("Trim", (a + b) // 2 + 1, b + 1, y0 - 2, y0 - 2, { Inset = 0 })
		for u = a - 1, b + 1 do
			local flower = u % 2 == 0
			f.stone(flower and "Flower" or "Leaf", u, u, y0 - 1, y0 - 1, { Inset = flower and 0.04 or 0.12 })
		end
		panes(f, a, b, y0, y1, ta, tb)
		for _, u in ipairs({ a - 1, b + 1 }) do f.stone("Trim", u, u, y0, y1, soft) end
		f.stone("Trim", a, ta - 1, y1, y1, soft)
		f.stone("Trim", tb + 1, b, y1, y1, soft)
		f.stone("Trim", a - 1, b + 1, y1 + 1, y1 + 1, { Inset = 0.04 })
		for k, r in ipairs({ { y0, y0 }, { y0 + 1, y0 + 2 }, { y0 + 3, y0 + 3 }, { y0 + 4, y1 - 1 }, { y1, y1 } }) do
			for _, u in ipairs({ a - 3, b + 2 }) do
				f.stone("Shutter", u, u + 1, r[1], r[2], { Inset = k % 2 == 1 and 0.14 or 0.24, Shade = 1 + (k + 1) % 2 })
			end
		end
	elseif what == "Wall" then
		for _, u in ipairs({ 2, 8 }) do
			f.stone("Trim", u, u, P.Low, P.High, beam)
			f.stone("Trim", f.N - 1 - u, f.N - 1 - u, P.Low, P.High, beam)
		end
		for k, bay in ipairs({ { 3, 7 }, { 9, f.N - 10 }, { f.N - 8, f.N - 4 } }) do
			local kind = orn:sub(k, k)
			if kind == "X" or kind == "S" then
				brace(bay[1], bay[2], k == 3 and -1 or 1)
				if kind == "X" then brace(bay[1], bay[2], k == 3 and 1 or -1) end
			else
				for u = bay[1], bay[2], 3 do f.stone("Trim", u, min(u + 2, bay[2]), P.Mid, P.Mid, soft) end
			end
		end
	elseif f.Round then -- a facet of a round tower: one post (the next facet has the other), a rail, boards below it (too narrow for
		f.stone("Trim", 0, 0, P.Low, P.High, beam) -- braces: over the whole height they look like lightning, over half of it like hooks)
		f.stone("Trim", 1, f.N - 1, P.Mid, P.Mid, soft)
		for u = 1, f.N - 1, 2 do f.stone("Plank", u, min(u + 1, f.N - 1), P.Low, P.Mid - 1, { Inset = 0.2 }) end
	elseif f.N >= 3 then -- a panel between two posts: one brace, or where it is narrower than a bay of a wall a rail across
		f.both("Trim", 0, 0, P.Low, P.High, beam)
		if f.N >= 7 then brace(1, f.N - 2, orn == "B" and 1 or -1) else f.course("Trim", P.Mid, 1, 3, 5, soft) end
	elseif f.N == 1 then
		f.stone("Trim", 0, 0, P.Low, P.High, beam)
	end
	f.course("Base", 0, 2, 2, 4, { Inset = 0 })
	f.course("Trim", 2, 1, 4, 6, { Inset = 0.04 })
	f.course("Trim", P.String, 1, 4, 6, { Inset = 0.08 })
	f.fill("Wall", P.Low, P.High, PLASTER, { 0.36 })
end

function Body.Sandstone(f, what, at, orn)
	local mid = (f.N - 1) // 2
	if what == "Wall" then
		-- between two bands: a frieze of diamonds, one every six cubes, niches, banners, or nothing
		local y0, y1 = P.Mid - 1, P.Mid + 2
		local ring = { "Cream", "Band", "Trim", "Cream" }
		local from = (f.N - 24) // 2
		local function kindAt(u): string
			local k = max(1, min(4, (u - from) // 6 + 1))
			return orn:sub(k, k)
		end
		for k, u in ipairs({ from + 8, f.N - 1 - from - 8 }) do
			local kind = orn:sub(k + 1, k + 1)
			if kind == "N" then niche(f, u) end
		end
		for u = f.A, f.B do
			if kindAt(u) == "D" then
				for y = y0, y1 do
					f.stone(ring[floor(math.abs((u - from) % 6 - 2.5) + math.abs(y - (y0 + y1) / 2))], u, u, y, y, { Inset = 0.2 })
				end
			elseif kindAt(u) == "P" and (u > f.A and kindAt(u - 1) == "D" or u < f.B and kindAt(u + 1) == "D") then
				f.stone("Trim", u, u, y0, y1, { Inset = 0.1 }) -- (where the tiles end)
			end
		end
		f.course("Trim", y0 - 1, 1, 3, 5, { Inset = 0.1 })
		f.course("Trim", y1 + 1, 1, 3, 5, { Inset = 0.1 })
	elseif what ~= "Plain" then
		local a, b, y0, y1, ta, tb = opening(f, what, at)
		arch(f, a, b, what == "Door" and 0 or y0, y1, ta, tb, 0.05)
		-- a tall tiled frame round it
		for y = what == "Door" and 0 or y0 - 1, y1 + 1, 2 do
			for _, u in ipairs({ a - 2, b + 2 }) do f.stone(y // 2 % 2 == 0 and "Band" or "Cream", u, u, y, min(y + 1, y1 + 1), { Inset = 0.16 }) end
		end
		if what ~= "Door" then
			hood(f, a - 1, b + 1, y0 - 1)
			panes(f, a, b, y0, y1, ta, tb, function(u, y) if y < P.Mid then return (u + y) % 2 == 0 end return nil end) -- a carved screen before the lower half
		end
	elseif orn == "A" then
		diamond(f, mid, P.Mid, { "Trim", "Cream", "Band" }, 0.18)
	elseif orn == "B" then
		niche(f, mid)
	end
	f.course("Base", 0, 2, 3, 5, { Inset = 0 })
	f.course("Base", 2, 1, 3, 5, { Inset = 0.14 })
	f.course("Trim", P.String, 1, 3, 5, { Inset = 0.12 })
	f.fill("Wall", P.Low, P.High, COURSES, { 0.3, 0.34, 0.38 })
end

function Body.Marble(f, what, at, orn)
	local mid = (f.N - 1) // 2
	local function pilaster(u) -- two flutes, a foot and a head of darker stone
		f.stone("Base", u, u + 1, P.Low, P.Low, { Inset = 0.02 })
		f.stone("Post", u, u, P.Low + 1, P.High - 1, { Inset = 0.1, Shade = 1 })
		f.stone("Post", u + 1, u + 1, P.Low + 1, P.High - 1, { Inset = 0.1, Shade = 1 })
		f.stone("Base", u, u + 1, P.High, P.High, { Inset = 0.02 })
	end
	if what == "Wall" then
		local half = f.N // 2 - 1
		for _, u in ipairs({ 2, half, f.N - 4 }) do
			if not (u < f.A + 2 and f.A > 0 or u > f.B - 3 and f.B < f.N - 1) then pilaster(u) end
		end
		local u = (3 + half) // 2
		for k, at2 in ipairs({ u, f.N - 1 - u }) do
			local kind = orn:sub(k, k)
			if kind == "O" then diamond(f, at2, P.Mid, { "Trim", "Inlay", "Post", "Inlay" }, 0.16) end
		end
	elseif what ~= "Plain" then
		local a, b, y0, y1, ta, tb = opening(f, what, at)
		arch(f, a, b, what == "Door" and 0 or y0, y1, ta, tb, 0.05)
		if what ~= "Door" then
			hood(f, a - 2, b + 2, y0 - 1)
			panes(f, a, b, y0, y1, ta, tb)
		else
			outerArch(f, "Post", a, b, y1, 0.02)
		end
	elseif orn == "A" then
		diamond(f, mid, P.Mid, { "Trim", "Inlay", "Post" }, 0.16)
	elseif orn == "B" then
		pilaster(mid)
	end
	f.course("Base", 0, 2, 3, 5, { Inset = 0 })
	f.course("Foot", 2, 1, 4, 6, { Inset = 0.12 })
	f.course("Post", P.String, 1, 3, 5, { Inset = 0.1 })
	f.fill("Wall", P.Low, P.High, SLABS, { 0.3, 0.33, 0.36 })
end

-- Rolled structures with stonework of their own. A picture on a wall is drawn in letters, a row after the other from the top (P.High), its
-- middle at u: what each letter is laid with = { role, inset, how many rows one stone may be high }, a dot = the wall. What is the same
-- letter in a row is one stone, so that it costs few (BUILD.md part E)
local function picture(f, u: number, rows: any, with)
	if f.N == 5 then rows = rows.Slim or rows end -- (a facet of a round tower)
	local half, laid = #rows[1] // 2, {}
	local function run(k: number, from: number): number -- where the run of that letter ends
		local row = rows[k]
		local to = from
		while to < #row and row:sub(to + 1, to + 1) == row:sub(from, from) do to += 1 end
		return to
	end
	for k, row in ipairs(rows) do
		local from = 1
		while from <= #row do
			local c, to = row:sub(from, from), run(k, from)
			local own = with[c]
			if own and not laid[k * 16 + from] then
				local last = k
				while last < #rows and last - k + 1 < (own[3] or 1) and rows[last + 1]:sub(from, from) == c and run(last + 1, from) == to
					and (from == 1 or rows[last + 1]:sub(from - 1, from - 1) ~= c) do last += 1 end
				for j = k, last do laid[j * 16 + from] = true end
				local u0, u1 = u - half + from - 1, u - half + to - 1
				if u0 >= f.A and u1 <= f.B then f.stone(own[1], u0, u1, P.High + 1 - last, P.High + 1 - k, { Inset = own[2] }) end
			end
			from = to + 1
		end
	end
end
local STRAIGHT = Data.Build.Shapes.Wall.Cells[1]
-- the places for them: the middles of a wall's two bays (with its buttresses between them), of a bay beside them, of a facet
local function bays(f, what, orn, fn)
	if what == "Wall" and f.N > STRAIGHT then -- (a slanted wall's piers cover its ends: one in the middle, where its banner hangs too)
		fn(f.N // 2 - 1, orn:find("B") and "B" or orn:sub(1, 1))
	elseif what == "Wall" then
		local half = f.N // 2 - 1
		for k, u in ipairs({ (3 + half) // 2, f.N - 1 - (3 + half) // 2 }) do fn(u, orn:sub(k, k)) end
	elseif what == "Plain" and f.N >= 5 then
		fn((f.N - 1) // 2, orn == "A" and "O" or "P")
	end
end
local function buttresses(f, what, fn)
	if what ~= "Wall" then return end
	local half = f.N // 2 - 1
	for _, u in ipairs(f.N > STRAIGHT and { half - 8, half + 7 } or { 2, half, f.N - 4 }) do
		if not (u < f.A + 2 and f.A > 0 or u > f.B - 3 and f.B < f.N - 1) then fn(u) end
	end
end
local function framed(f, what, at, inset) -- a doorway or a window
	if what == "Plain" or what == "Wall" then return end
	local a, b, y0, y1, ta, tb = opening(f, what, at)
	arch(f, a, b, what == "Door" and 0 or y0, y1, ta, tb, inset)
	if what == "Door" then
		outerArch(f, "Quoin", a, b, y1, 0.02)
	else
		hood(f, a - 1, b + 1, y0 - 1)
		panes(f, a, b, y0, y1, ta, tb)
	end
end

local function plinth(f) -- (on a facet of a round tower one row of stones)
	if f.N == 5 then f.course("Base", 0, 3, 2, 3, { Inset = 0 }) return end
	f.course("Base", 0, 2, 2, 4, { Inset = 0 })
	f.course("Base", 2, 1, 2, 4, { Inset = 0.13 })
end

local SKULL = { "#.....#", "##...##", ".#####.", "#######", "#oo#oo#", "#oo#oo#", ".##o##.", ".#####.", ".#.#.#.",
	Slim = { ".....", ".###.", "#####", "#o#o#", "#o#o#", "##o##", ".###.", ".#.#.", "....." } }
local RIBS = { "..#.#..", ".##.##.", ".#...#.", "##...##", "##...##", "##...##", "##...##", ".##.##.", "..#.#..",
	Slim = { ".#.#.", "##.##", "#...#", "#...#", "#...#", "#...#", "#...#", "#...#", "##.##" } } -- (a pair, bent towards each other)
function Body.DragonboneBarricade(f, what, at, orn)
	framed(f, what, at, 0.05)
	buttresses(f, what, function(u) -- a long bone, thick at both ends
		for _, y in ipairs({ P.Low, P.High }) do f.stone("Trim", u, u, y, y, { Inset = 0 }) f.stone("Trim", u + 1, u + 1, y, y, { Inset = 0 }) end
		f.stone("Trim", u, u + 1, P.Low + 1, P.High - 1, { Inset = 0.16, Shade = 1 })
	end)
	bays(f, what, orn, function(u, kind)
		if kind == "B" then return end
		picture(f, u, kind == "O" and SKULL or RIBS, { ["#"] = { "Trim", kind == "O" and 0.04 or 0.1, kind == "O" and 2 or 6 }, o = { "Slit", 0.6, 2 } })
	end)
	plinth(f)
	for u = f.A - f.A % 3, f.B, 3 do -- a spine all round the castle
		f.stone("Trim", max(u, f.A), min(u + 1, f.B), P.String, P.String, { Inset = 0.02 })
		if u + 2 <= f.B then f.stone("Trim", u + 2, u + 2, P.String, P.String, { Inset = 0.3, Shade = 2 }) end
	end
	f.fill("Wall", P.Low, P.High, PANEL, { 0.42, 0.46, 0.5 })
end

local BASALT = { { 3, 5, 4 }, { 2, 5, 4 }, { 3, 4, 3 }, { 2, 4, 3 }, { 1, 5, 1 }, { 3, 3, 2 }, { 2, 3, 2 }, { 1, 4, 0.6 }, { 1, 3, 0.5 }, { 3, 2, 0.6 }, { 2, 2, 0.5 }, { 1, 2, 0.3 }, { 3, 1, 0.2 }, { 2, 1, 0.2 }, { 1, 1, 0.1 } } -- columns
local CRACKS = { -- one that forks, and one that doesn't
	O = { "#...#..", "#...##.", "##...#.", ".#..##.", ".####..", "...#...", "...##..", "....#..", "...##..",
		Slim = { "#...#", "#..##", "##.#.", ".###.", "..#..", "..##.", "...#.", "...#.", "..##." } },
	P = { ".......", ".....#.", ".....#.", "....##.", "....#..", "..###..", "..#....", "..#....", ".##...." },
}
function Body.MagmaRampart(f, what, at, orn)
	framed(f, what, at, 0.05)
	buttresses(f, what, function(u) -- two columns of basalt, one higher than the other
		f.stone("Quoin", u, u, P.Low, P.High, { Inset = 0.02 })
		f.stone("Quoin", u + 1, u + 1, P.Low, P.High - 3, { Inset = 0.1 })
	end)
	bays(f, what, orn, function(u, kind)
		if CRACKS[kind] and not (f.N == 5 and kind == "P") then picture(f, u, CRACKS[kind], { ["#"] = { "Window", 0.5, 3 } }) end
	end)
	if f.N ~= 5 then for u = f.A, f.B do if (u * 5 + u // 4) % 7 < 2 then f.stone("Window", u, u, 2, 2, { Inset = 0.3 }) end end end -- it glows along its foot
	plinth(f)
	f.course("String", P.String, 1, 2, 4, { Inset = 0.12 })
	f.fill("Wall", P.Low, P.High, BASALT, { 0.2, 0.28, 0.34, 0.24 })
end

local WHEEL = { ".......", "..#.#..", ".#####.", "###.###", ".#.o.#.", "###.###", ".#####.", "..#.#..", ".......",
	Slim = { ".....", "#.#.#", ".###.", "##.##", "#.o.#", "##.##", ".###.", "#.#.#", "....." } }
local CLOCK = { "..###..", ".#ooo#.", "#oo-oo#", "#oo-oo#", "#oo--o#", "#ooooo#", ".#ooo#.", "..###..", ".......",
	Slim = { ".....", "..#..", ".#-#.", "#o-o#", "#o--#", "#ooo#", ".#o#.", "..#..", "....." } }
function Body.StarwheelHall(f, what, at, orn)
	framed(f, what, at, 0.05)
	buttresses(f, what, function(u) -- a pipe with a ring at each end
		f.stone("Quoin", u, u + 1, P.Low, P.Low, { Inset = 0 })
		f.stone("Quoin", u, u + 1, P.High, P.High, { Inset = 0 })
		f.stone("Quoin", u, u + 1, P.Low + 1, P.High - 1, { Inset = 0.16, Shade = 2 })
	end)
	bays(f, what, orn, function(u, kind)
		local wheel = kind == "O"
		if kind == "B" or f.N == 5 and not wheel then return end
		picture(f, u, wheel and WHEEL or CLOCK, { ["#"] = { "Trim", 0.04, 2 }, o = { "Window", 0.2, 2 }, ["-"] = { "Slit", 0.1, 3 } })
	end)
	plinth(f)
	f.course("String", P.String, 1, 3, 5, { Inset = 0.1 })
	f.fill("Wall", P.Low, P.High, PANEL, { 0.32, 0.36 })
end

-- Crown[style](f): rows 13 to 15, from f.A to f.B
local Crown = perStyle({})
-- what carries the band, every 3 cubes (on a facet of a round tower one on each side of its middle)
local function brackets(f, role, wide, inset, first)
	if f.N == 5 then
		for _, u in ipairs({ 1, 3 }) do f.stone(role, u, u, P.Carry, P.Carry, { Inset = inset }) end
	else
		for u = first or 2, f.B, 3 do f.stone(role, u, min(u + wide - 1, f.B), P.Carry, P.Carry, { Inset = inset }) end
	end
end
function Crown.Stone(f)
	brackets(f, "Corbel", 2, 0.02)
	f.course("Wall", P.Carry, 1, 1, 1, { Inset = 0.42, Shade = 4 })
	f.course("Cornice", P.Band, 1, 3, 5, { Inset = 0 })
	f.course("Wall", P.Walk, 1, 2, 4, { Inset = 0.06 })
end
function Crown.Timber(f)
	brackets(f, "Corbel", 1, 0) -- the ends of the joists
	f.course("Trim", P.Carry, 1, 2, 4, { Inset = 0.24 })
	f.course("Plank", P.Band, 1, 2, 2, { Inset = 0.1 })
	f.course("Trim", P.Walk, 1, 4, 6, { Inset = 0.02 })
end
function Crown.Sandstone(f)
	brackets(f, "Cream", 2, 0.04) -- dentils
	f.course("Band", P.Carry, 1, 1, 1, { Inset = 0.3 })
	f.course("Cornice", P.Band, 1, 3, 5, { Inset = 0 })
	f.course("Wall", P.Walk, 1, 3, 5, { Inset = 0.05 })
end
function Crown.Marble(f)
	brackets(f, "Post", 2, 0.06) -- dentils
	f.course("Wall", P.Carry, 1, 1, 1, { Inset = 0.4 })
	f.course("Cornice", P.Band, 1, 4, 6, { Inset = 0 })
	f.course("Post", P.Walk, 1, 3, 5, { Inset = 0.1 })
end

---------------------------------------------------------------- inside a room
-- the inner cubes of a wall, rows 1 to 12: wainscot, a rail, plaster
local RAIL = P.Low + 2
local function inside(f, styleName, what, at)
	styleName = near(styleName)
	local rand, lo, hi = f.L.Rand, f.A, f.B
	if what ~= "Plain" then -- a wooden (or gold) frame round the opening
		local a, b, y0, y1, ta, tb = openingOf(f, what, at)
		for _, u in ipairs({ a - 1, b + 1 }) do f.stone("InnerBand", u, u, y0, y1, { Inset = 0 }) end
		f.stone("InnerBand", a, ta - 1, y1, y1, { Inset = 0.04 })
		f.stone("InnerBand", tb + 1, b, y1, y1, { Inset = 0.04 })
		f.stone("InnerBand", a - 1, (a + b) // 2, y1 + 1, y1 + 1, { Inset = 0 })
		f.stone("InnerBand", (a + b) // 2 + 1, b + 1, y1 + 1, y1 + 1, { Inset = 0 })
		if what ~= "Door" then f.stone("InnerBand", a - 1, b + 1, y0 - 1, y0 - 1, { Inset = 0 }) end
	end
	local function panels(wide, high, inset) -- upright ones, wide cubes across
		for u = lo, hi, wide do f.stone("InnerLow", u, min(u + wide - 1, hi), 1, high, { Inset = inset }) end
	end
	local mid = (lo + hi) // 2
	if styleName == "Sandstone" then
		for u = lo, hi, 2 do -- big tiles in two colours
			for k = 0, 1 do f.stone(((u - lo) // 2 + k) % 2 == 0 and "InnerLow" or "InnerTile", u, min(u + 1, hi), 1 + 2 * k, 2 + 2 * k, { Inset = 0.08 }) end
		end
		f.course("InnerBand", RAIL, 1, 4, 6, { Inset = 0.04 })
		f.course("InnerBand", P.String, 1, 4, 6, { Inset = 0.06 })
	elseif styleName == "Marble" then
		panels(2, RAIL - 1, 0.1)
		f.course("InnerBand", RAIL, 1, 5, 7, { Inset = 0.04 })
		if what == "Plain" and hi - lo >= 4 then f.stone("InnerLow", mid, mid + 1, RAIL + 1, P.String, { Inset = 0.06, Shade = 1 }) end -- white pilasters
	elseif styleName == "Timber" then
		for y = 1, RAIL - 1 do f.course("InnerLow", y, 1, 4, 7, { Inset = 0.08 }) end -- planks
		f.course("InnerBand", RAIL, 1, 5, 7, { Inset = 0.03 })
		if what == "Plain" and hi - lo >= 4 then f.stone("InnerBand", mid, mid, RAIL + 1, P.String, { Inset = 0.05 }) end
	else
		panels(2, RAIL - 2, 0.09) -- panelling with a frieze over it
		f.course("InnerLow", RAIL - 1, 1, 4, 6, { Inset = 0.04 })
		f.course("InnerBand", RAIL, 1, 5, 7, { Inset = 0.02 })
		if what == "Plain" and hi - lo >= 5 then -- the stones show through where plaster fell off
			local u = rand() < 0.5 and lo or hi - 2
			f.stone("Patch", u, u + 1, RAIL + 3, RAIL + 3, { Inset = 0.16 })
			f.stone("Patch", u + 1, u + 2, RAIL + 4, RAIL + 4, { Inset = 0.16 })
		end
	end
	f.fill("Inner", 1, P.String, PANEL, { 0.12 })
end
-- the two rows under the ceiling
local function cornice(f, styleName)
	styleName = near(styleName)
	if styleName == "Sandstone" then
		for u = f.A, f.B, 4 do f.stone((u - f.A) % 8 == 0 and "InnerLow" or "InnerTile", u, min(u + 3, f.B), P.Carry, P.Carry, { Inset = 0.1 }) end
		f.course("InnerBand", P.Band, 1, 4, 6, { Inset = 0.03 })
	else
		f.course("InnerLow", P.Carry, 1, 4, 6, { Inset = styleName == "Marble" and 0.06 or 0.08 })
		f.course("InnerBand", P.Band, 1, 5, 7, { Inset = 0.02 })
	end
end

---------------------------------------------------------------- straight walls, two cubes thick
CastleMasonry.WindowBay = perStyle({ Stone = 8, Timber = 10, Sandstone = 8, Marble = 8 })

function CastleMasonry.Bay(styleName: string, kind: string, wide: number, left: number?, right: number?, orn: string?, door: number?)
	local walled = kind == "Walled"
	local at = (kind == "Door" or walled) and left or kind == "Window" and (wide - OPEN.Window.Width) // 2 or 0
	local L = new(styleName, ("Bay%s%d.%d.%d%s"):format(kind, wide, left or 0, right or 0, orn or ""))
	L.away(-1, 0, 0, -1, P.String, 1)
	L.away(wide, 0, 0, wide, P.String, 1)
	L.away(0, P.Carry, 0, wide - 1, P.Carry, 1)
	L.away(0, 0, 2, wide - 1, 0, 2) -- the floor
	local f, g = Lay.Face(L, { N = wide }), Lay.Face(L, { N = wide, Z = 1, Out = BACK })
	if walled then kind = "Door" end
	f.Wide, g.Wide = door, door
	Body[styleName](f, kind, at, orn)
	inside(g, styleName, kind, at)
	if walled then wallUp(L, f, g, at) end
	-- the floor under it: it shows in a doorway
	local a, b = at, at + (door or OPEN.Door.Width) - 1
	if kind == "Door" then
		L.stone("FloorEdge", a, 0, 1, (a + b) // 2, 0, 1, { Inset = 0.02, Out = UP, Show = true })
		L.stone("FloorEdge", (a + b) // 2 + 1, 0, 1, b, 0, 1, { Inset = 0.02, Out = UP, Show = true })
	end
	L.stone("FloorEdge", 0, 0, 1, wide - 1, 0, 1, { Inset = 0.02, Out = UP, Show = true })
	L.Plan = { X = wide > 8 and { wide // 2 } or {}, Z = {}, Rows = 7 }
	return L
end

-- blocks that reach round the corner in turn, a thick post, or a column: block(role, y0, y1, "X" | "Z" | "Both", inset,
-- shade?) = its long way; plain(role, y0, y1, "X" | "Z", inset) = the cube beside a short one
local Quoins = perStyle({
	Stone = function(block, plain)
		local y, k = P.Low, 0
		while y <= P.High do
			local to = min(y + 1, P.High)
			block("Quoin", y, to, k % 2 == 0 and "X" or "Z", 0.05)
			plain("Wall", y, to, k % 2 == 0 and "Z" or "X", 0.3)
			y, k = to + 1, k + 1
		end
	end,
	Timber = function(block) block("Trim", P.Low, P.High, "Both", 0.03, 1) end,
	Sandstone = function(block, plain)
		local y, k = P.Low, 0
		while y <= P.High do
			local to, role = min(y + 1, P.High), k % 2 == 0 and "Wall" or "Base"
			block(role, y, to, k % 2 == 0 and "X" or "Z", 0.08)
			plain(k % 2 == 0 and "Base" or "Wall", y, to, k % 2 == 0 and "Z" or "X", 0.12)
			y, k = to + 1, k + 1
		end
	end,
	Marble = function(block)
		block("Base", P.Low, P.Low, "Both", 0)
		block("Post", P.Low + 1, P.High - 1, "Both", 0.06, 1)
		block("Base", P.High, P.High, "Both", 0)
	end,
})
-- foot and string course round a corner
local CORNER_ROWS = perStyle({
	Stone = { { 0, 1, "Base", 0 }, { 2, 2, "Base", 0.13 }, { P.String, P.String, "String", 0.12 } },
	Timber = { { 0, 1, "Base", 0 }, { 2, 2, "Trim", 0.04 }, { P.String, P.String, "Trim", 0.08 } },
	Sandstone = { { 0, 1, "Base", 0 }, { 2, 2, "Base", 0.14 }, { P.String, P.String, "Trim", 0.12 } },
	Marble = { { 0, 1, "Base", 0 }, { 2, 2, "Foot", 0.12 }, { P.String, P.String, "Post", 0.1 } },
})
-- The dressed corner of a part: 2 x 2 cubes from (x, z) on, going on along sx and sz (1 or -1), as high as the walk.
-- only = "X" or "Z": just the cubes in the row along that way (the others are laid with another look; the colours are the same)
local TOPS = perStyle({
	Stone = { { "Corbel", 0.02 }, { "Cornice", 0 }, { "Wall", 0.06 } }, Timber = { { "Trim", 0.02 }, { "Trim", 0.06 }, { "Trim", 0.02 } },
	Sandstone = { { "Cream", 0.04 }, { "Cornice", 0 }, { "Wall", 0.05 } }, Marble = { { "Post", 0.06 }, { "Cornice", 0 }, { "Post", 0.1 } },
})
local function quoined(L, styleName: string, x: number, z: number, sx: number, sz: number, top: boolean?, only: string?)
	local side, front = sx == 1 and LEFT or RIGHT, sz == 1 and FRONT or BACK
	local function lay(role, x0, z0, x1, z1, y0, y1, o)
		o.Shade, o.Tint = o.Shade or 1 + (y0 + (x1 ~= x0 and 1 or 0)) % L.colors(role), 0
		if only == "X" then
			if z0 ~= z then return end
			z1 = z
		elseif only == "Z" then
			if z1 == z then return end
			z0 = z1
			o.Out = side
		end
		L.stone(role, x0, y0, z0, x1, y1, z1, o)
	end
	local function plain(role, y0, y1, way, inset, shade)
		if way == "X" then
			lay(role, x + sx, z, x + sx, z, y0, y1, { Inset = inset, Out = front, Shade = shade })
		else
			lay(role, x, z + sz, x, z + sz, y0, y1, { Inset = inset, Out = side, Shade = shade })
		end
	end
	local function block(role, y0, y1, way, inset, shade)
		local o = { Inset = inset, Out = side + front, Shade = shade }
		if way == "Z" then lay(role, x, z, x, z + sz, y0, y1, o) else lay(role, x, z, x + sx, z, y0, y1, o) end
		if way == "Both" then plain(role, y0, y1, "Z", inset, shade) end
	end
	Quoins[styleName](block, plain)
	for k, r in ipairs(CORNER_ROWS[styleName]) do
		block(r[3], r[1], r[2], k % 2 == 1 and "X" or "Z", r[4])
		plain(r[3], r[1], r[2], k % 2 == 1 and "Z" or "X", r[4])
	end
	if top then
		for k, t in ipairs(TOPS[styleName]) do lay(t[1], x, z, x, z, P.Carry + k - 1, P.Carry + k - 1, { Inset = t[2], Out = side + front }) end
	end
end

function CastleMasonry.Corner(styleName: string)
	local L = new(styleName, "Corner")
	L.away(2, 0, 0, 2, P.String, 1)
	L.away(0, 0, 2, 1, P.String, 2)
	L.away(0, P.Carry, 0, 1, P.Carry, 1)
	quoined(L, styleName, 0, 0, 1, 1)
	L.stone("InnerBand", 1, 0, 1, 1, P.String, 1, { Show = true }) -- a bead down the corner, where two walls meet
	L.Plan = { X = {}, Z = {}, Rows = 7 }
	return L
end

-- One side of the ring under the walk, n cubes long: its left corner is its own, the last cube is the next side's
function CastleMasonry.Crown(styleName: string, n: number)
	local L = new(styleName, "Crown" .. n)
	L.away(n - 1, P.Carry, 0, n - 1, P.Walk, 1)
	L.away(n - 2, P.Carry, 1, n - 2, P.Walk, 1)
	L.away(0, P.Carry, 1, 0, P.Walk, 1)
	L.away(0, P.String, 0, n - 2, P.String, 1)
	L.away(1, P.Walk, 1, n - 3, P.Walk, 1)
	local f = Lay.Face(L, { N = n - 1 })
	for k, t in ipairs(TOPS[styleName]) do -- a cube in the corner itself that faces both ways
		L.stone(t[1], 0, P.Carry + k - 1, 0, 0, P.Carry + k - 1, 0, { Inset = t[2], Out = LEFT + FRONT })
	end
	f.A = 1
	Crown[styleName](f)
	local g = Lay.Face(L, { N = n - 3, X = 1, Z = 1, Out = BACK })
	g.stone("InnerBand", 0, 0, P.Carry, P.Band, { Show = true })
	g.A = 1
	cornice(g, styleName)
	L.Plan = { X = { n // 3, 2 * n // 3 }, Z = {}, Rows = 16 }
	return L
end

---------------------------------------------------------------- a round tower
-- Sixteen flat sides, each a grid of its own turned to face outwards: five cubes wide, the outer ones cut to fit
local ROUND = Data.Build.Shapes.TowerRound
local RADIUS = ROUND.Cells[1] / 2 -- from its middle to a facet
local FACETS = 16
local EIGHTH = 2 * math.pi / FACETS
local WIDE = 5
CastleMasonry.Facets = FACETS

local function facetWidth(depth: number): number -- of the facet's face that many cubes further in
	return 2 * (RADIUS - depth) * math.tan(EIGHTH / 2)
end
-- how many cubes of a facet that many cubes further in has: five on the wall, less towards the point of the roof
local function columnsAt(depth: number): number
	local w = facetWidth(depth)
	return w > 3.7 and 5 or w > 1.9 and 3 or 1
end
local function edgeOf(depth: number): (number, number, number)
	local n = columnsAt(depth)
	local first = (WIDE - n) // 2
	return first, first + n - 1, (n - facetWidth(depth)) / 2
end
-- the grid of facet j: 0 = the middle of the front, then towards the right
local facets = {}
for j = -FACETS, FACETS do
	local a = j * EIGHTH
	local nx, nz = math.sin(a), -math.cos(a)
	local tx, tz = math.cos(a), math.sin(a)
	facets[j] = { X = RADIUS + nx * RADIUS - tx * WIDE / 2, Z = RADIUS + nz * RADIUS - tz * WIDE / 2, Yaw = -a, Edge = edgeOf }
end
CastleMasonry.FacetFrames = facets
-- the same once more for what hangs before a facet and isn't cut to its width: their numbers go on after the slanted wall's
local FLATS = FACETS + 1
local flatFacets = {}
for j = 0, FACETS - 1 do flatFacets[FLATS + 1 + j] = { X = facets[j].X, Z = facets[j].Z, Yaw = facets[j].Yaw } end
CastleMasonry.Flats, CastleMasonry.FlatFrames = FLATS, flatFacets
-- cells of facet j where the flat stretch of a side is (that side's middle is facet `at`); those at its very ends stay, inside its
-- jambs, so that no daylight shows between the two
local FLAT = Data.Build.FlatFace
local function flatAway(L, j: number, at: number, y0: number, y1: number)
	local info = facets[j - at]
	local c, s = math.cos(info.Yaw), math.sin(info.Yaw)
	for u = 0, WIDE - 1 do
		for d = 0, 1 do
			local x, z = u + 0.5, d + 0.5
			local px, pz = info.X + x * c + z * s - RADIUS, info.Z - x * s + z * c
			if math.abs(px) < FLAT / 2 - 0.6 and pz < RADIUS then L.away(u, y0, d, u, y1, d) end
		end
	end
end

local function facet(L, styleName, j, what, orn)
	local f, g = Lay.Face(L, { N = WIDE }), Lay.Face(L, { N = WIDE, Z = 1, Out = BACK })
	f.Round = j
	Body[styleName](f, what, 1, orn)
	Crown[styleName](f)
	inside(g, styleName, what, 1)
	cornice(g, styleName)
	L.stone("FloorEdge", 0, 0, 1, WIDE - 1, 0, 1, { Inset = 0.05, Out = UP, Show = true }) -- (lower than the floor that reaches into it)
	L.stone("InnerBand", 0, P.Walk, 1, WIDE - 1, P.Walk, 1, { Inset = 0.02, Out = UP })
end

-- orn "Window", or what a Plain bay has
function CastleMasonry.Facet(styleName: string, orn: string?)
	local L = new(styleName, "Facet" .. (orn or ""))
	L.Frame(1, facets[0])
	if orn == "Window" then facet(L, styleName, 0, "Slim") else facet(L, styleName, 0, "Plain", orn) end
	L.Plan = { X = {}, Z = {}, Rows = 7 }
	return L
end

function CastleMasonry.Arc(styleName: string, left: boolean, right: boolean, orn: string?)
	local L = new(styleName, "Arc" .. (orn or ""))
	for j = 1, 3 do
		L.Frame(j + 1, facets[j])
		if left then flatAway(L, j, 0, 0, P.Walk) end
		if right then flatAway(L, j, 4, 0, P.Walk) end
		facet(L, styleName, j, "Plain", j == 2 and orn or nil)
	end
	L.Plan = { X = {}, Z = {}, Rows = 7 }
	return L
end

function CastleMasonry.Flat(styleName: string, left: number?, walled: boolean?)
	local L = new(styleName, "Flat" .. (left or ""))
	L.away(0, 0, 2, FLAT - 1, 0, 2)
	for k = 1, 2 do -- it stands out from the round wall: its ends are dressed too
		local x, sx = k == 1 and 0 or FLAT - 1, k == 1 and 1 or -1
		quoined(L, styleName, x, 0, sx, 1, false, "Z")
		for n, t in ipairs(TOPS[styleName]) do L.stone(t[1], x, P.Carry + n - 1, 1, x, P.Carry + n - 1, 1, { Inset = t[2], Out = k == 1 and LEFT or RIGHT }) end
	end
	local f, g = Lay.Face(L, { N = FLAT }), Lay.Face(L, { N = FLAT, Z = 1, Out = BACK })
	Body[styleName](f, left and "Door" or "Plain", left or 0, left == nil and "A" or nil)
	Crown[styleName](f)
	inside(g, styleName, left and "Door" or "Plain", left or 0)
	cornice(g, styleName)
	if left and walled then wallUp(L, f, g, left) end
	L.stone("FloorEdge", 0, 0, 1, FLAT - 1, 0, 1, { Inset = 0.02, Out = UP, Show = true })
	L.stone("InnerBand", 0, P.Walk, 1, FLAT - 1, P.Walk, 1, { Inset = 0.02, Out = UP })
	L.Plan = { X = { FLAT // 2 }, Z = {}, Rows = 7 }
	return L
end

---------------------------------------------------------------- floors, ceilings, ladders
local HATCH = Data.Build.Hatch
-- is the cell (x, z) part of a floor inside walls two cubes thick?
local function insideOf(nx, nz, round: boolean?, slack: number)
	if not round then return function(x, z) return x >= 2 - slack and z >= 2 - slack and x < nx - 2 + slack and z < nz - 2 + slack end end
	-- (it reaches a little way into the round wall, between its facets)
	local reach = RADIUS - 2 + 0.2
	return function(x, z)
		if x < 2 or z < 2 or x > nx - 3 or z > nz - 3 then return false end
		local dx, dz = max(0, math.abs(x + 0.5 - RADIUS) - 0.5), max(0, math.abs(z + 0.5 - RADIUS) - 0.5)
		return dx * dx + dz * dz < reach * reach
	end
end
local function mask(L, y, nx, nz, inside)
	for x = -1, nx do for z = -1, nz do if not inside(x, z) then L.hold(x, y, z, x, y, z) end end end
end
-- the holes for ladders in row y, with a rim along their open edges
local function holes(L, y, list, inside, role, o)
	for _, h in ipairs(list) do L.hold(h[1], y, h[2], h[1] + HATCH - 1, y, h[2] + HATCH - 1) end
	for _, h in ipairs(list) do
		local x0, z0, x1, z1 = h[1] - 1, h[2] - 1, h[1] + HATCH, h[2] + HATCH
		for _, z in ipairs({ z0, z1 }) do
			L.stone(role, x0, y, z, x0 + HATCH // 2, y, z, o)
			L.stone(role, x0 + HATCH // 2 + 1, y, z, x1, y, z, o)
		end
		for _, x in ipairs({ x0, x1 }) do
			L.stone(role, x, y, z0 + 1, x, y, z0 + HATCH // 2, o)
			L.stone(role, x, y, z0 + HATCH // 2 + 1, x, y, z1 - 1, o)
		end
	end
end
local function thirds(n) return { n // 3, 2 * n // 3 } end

-- Which board or tile lies where never depends on the holes (they are cut out of the finished floor), so only the sections with a
-- hatch differ from those of the whole floor
function CastleMasonry.Floor(styleName: string, nx: number, nz: number, list, round: boolean?)
	local L = new(styleName, "Floor" .. nx .. (round and "Round" or ""))
	local o = { Inset = 0.02, Out = UP }
	local inside = insideOf(nx, nz, round, 0)
	mask(L, 0, nx, nz, inside)
	if not round then L.away(1, 0, 1, nx - 2, 0, 1) L.away(1, 0, nz - 2, nx - 2, 0, nz - 2) L.away(1, 0, 1, 1, 0, nz - 2) L.away(nx - 2, 0, 1, nx - 2, 0, nz - 2) end
	holes(L, 0, list, inside, "FloorEdge", { Inset = 0.02, Out = UP, Shade = 1, Tint = 0 })
	local random = Lay.Rng("Floor" .. styleName .. nx)
	local shades = {}
	local function shade(role) -- (its own random numbers: the same with and without a hole)
		local n = L.colors(role)
		local s = 1 + floor(random() * n)
		if n > 1 and s == shades[role] then s = s % n + 1 end
		shades[role] = s
		return { Inset = 0.02, Out = UP, Shade = s, Tint = random() * 2 - 1 }
	end
	local function put(role, x0, z0, x1, z1)
		L.stone(role, x0, 0, z0, x1, 0, z1, shade(role))
	end
	local k0 = round and 0 or 3
	if not round then
		for _, z in ipairs({ 2, nz - 3 }) do for x = 2, nx - 3, 4 do put("FloorEdge", x, z, min(x + 3, nx - 3), z) end end
		for _, x in ipairs({ 2, nx - 3 }) do for z = 3, nz - 4, 4 do put("FloorEdge", x, z, x, min(z + 3, nz - 4)) end end
	else -- a ring of dressed stones along the round wall
		for x = 0, nx - 1 do
			for z = 0, nz - 1 do
				local dx, dz = x + 0.5 - nx / 2, z + 0.5 - nz / 2
				if dx * dx + dz * dz > 8.6 * 8.6 and L.free(x, 0, z) then put("FloorEdge", x, z, x, z) end
			end
		end
	end
	local x0, x1, z0, z1 = k0, nx - 1 - k0, k0, nz - 1 - k0
	if styleName == "Sandstone" then -- big tiles: a star in the middle, rings round it
		local m = (nx - 1) / 2
		for z = z0, z1, 2 do
			for x = x0, x1, 2 do
				local k = floor((math.abs(x + 0.5 - m) + math.abs(z + 0.5 - m)) / 2 + 0.5) % 4
				put(k == 0 and "FloorTile" or k == 2 and "FloorEdge" or "Floor", x, z, min(x + 1, x1), min(z + 1, z1))
			end
		end
	elseif styleName == "Marble" then
		for z = z0, z1, 3 do
			for x = x0, x1, 3 do put(((x - x0) // 3 + (z - z0) // 3) % 2 == 0 and "FloorTile" or "Floor", x, z, min(x + 2, x1), min(z + 2, z1)) end
		end
	else
		for z = z0, z1 do -- boards
			local x = x0
			while x <= x1 do
				local w = 4 + floor(random() * 4)
				if x1 - (x + w - 1) < 3 then w = x1 - x + 1 end
				put("Floor", x, z, x + w - 1, z)
				x += w
			end
		end
	end
	L.Plan = { X = thirds(nx), Z = thirds(nz), Rows = 16 }
	return L
end

CastleMasonry.Beams = { [24] = { 4, 9, 14, 19 }, [18] = { 5, 12 } } -- the cells along Z the ceiling's beams lie in, by its size

-- A hatch that cuts beams has a cross beam on either side, from the beam before it to the one behind it, or to the wall:
-- { { x, first z, last z } } (cells)
function CastleMasonry.CrossBeams(nx: number, nz: number, list, round: boolean?)
	local beams, spanned, out = CastleMasonry.Beams[nx], insideOf(nx, nz, round, 0), {}
	for _, h in ipairs(list) do
		local hits = false
		for _, z in ipairs(beams) do hits = hits or (z >= h[2] and z < h[2] + HATCH) end
		if hits then
			local a, b = h[2], h[2] + HATCH - 1
			while spanned(h[1], a - 1) and not table.find(beams, a - 1) do a -= 1 end
			while spanned(h[1], b + 1) and not table.find(beams, b + 1) do b += 1 end
			for _, x in ipairs({ h[1] - 1, h[1] + HATCH }) do
				if spanned(x, h[2]) then table.insert(out, { x, a, b }) end
			end
		end
	end
	return out
end

function CastleMasonry.Ceiling(styleName: string, nx: number, nz: number, list, round: boolean?)
	local L = new(styleName, "Ceiling" .. nx .. (round and "Round" or ""))
	local y = P.Walk
	local inside = insideOf(nx, nz, round, 1)
	mask(L, y, nx, nz, inside)
	if not round then -- the walk's rim round it, the walls under its edge
		L.away(0, y, 0, nx - 1, y, 0) L.away(0, y, nz - 1, nx - 1, y, nz - 1) L.away(0, y, 0, 0, y, nz - 1) L.away(nx - 1, y, 0, nx - 1, y, nz - 1)
		L.away(1, y - 1, 1, nx - 2, y - 1, 1) L.away(1, y - 1, nz - 2, nx - 2, y - 1, nz - 2)
		L.away(1, y - 1, 1, 1, y - 1, nz - 2) L.away(nx - 2, y - 1, 1, nx - 2, y - 1, nz - 2)
	end
	-- the beams; one that a hatch cuts ends at a cross beam
	local beam = { Inset = 0.06, Out = DOWN, Shade = 1, Tint = 0 }
	local spanned = insideOf(nx, nz, round, 0)
	local beams = CastleMasonry.Beams[nx]
	local function cut(x, z)
		for _, h in ipairs(list) do if x >= h[1] - 1 and x <= h[1] + HATCH and z >= h[2] and z < h[2] + HATCH then return h end end
		return nil
	end
	for _, z in ipairs(beams) do
		local from
		for x = 0, nx do
			local free = x < nx and spanned(x, z) and not cut(x, z)
			if free and not from then from = x end
			if from and (not free or (x - from) >= 8) then
				L.stone("Beam", from, y - 1, z, x - 1, y - 1, z, beam)
				from = free and x or nil
			end
		end
	end
	for _, c in ipairs(CastleMasonry.CrossBeams(nx, nz, list, round)) do L.stone("Beam", c[1], y - 1, c[2], c[1], y - 1, c[3], beam) end
	holes(L, y, list, inside, "FloorEdge", { Inset = 0.03, Out = UP, Shade = 1, Tint = 0 })
	-- the ceiling, and the deck you walk on above it: boards, or flags two cubes deep
	local random = Lay.Rng("Ceiling" .. styleName .. nx)
	local deep = (styleName == "Sandstone" or styleName == "Marble") and 2 or 1
	local colors, last = L.colors("Deck"), 0
	for z = 0, nz - 1, deep do
		local x = 0
		while x < nx do
			local w = min(5 + floor(random() * 4), nx - x)
			if nx - x - w < 4 then w = nx - x end
			local s = 1 + floor(random() * colors)
			if s == last then s = s % colors + 1 end
			last = s
			L.stone("Deck", x, y, z, x + w - 1, y, min(z + deep - 1, nz - 1), { Inset = 0.06 + 0.03 * (z // deep % 2), Out = UP, Shade = s, Tint = random() * 2 - 1 })
			x += w
		end
	end
	L.Plan = { X = thirds(nx), Z = thirds(nz), Rows = 16 }
	return L
end

-- The ladder in a hatch: its 6 x 6 cells, leaning on the back. from = its lowest row (0: a gate's), free = it stands in the middle.
-- Its rungs count from the floor, so the ladders of two storeys are one; its top stands in the hole of the room above
function CastleMasonry.Ladder(styleName: string, from: number, free: boolean?)
	local L = new(styleName, "Ladder")
	local z, a, b = free and 2 or HATCH - 1, 1, HATCH - 2
	local function piece(xa, xb, ya, yb, inset, shade) -- (shade: 1 = a rail's colour, 2 = a rung's)
		L.stone("Ladder", xa, ya, z, xb, yb, z, { Inset = inset, Out = ALL, Shade = shade, Tint = 0 })
	end
	for _, x in ipairs({ a, b }) do
		local y = from
		while y <= ROWS do -- (in lengths, so that it breaks bit by bit)
			local to = min(ROWS, y - y % 6 + 5)
			piece(x, x, y, to, 0.18, 1)
			y = to + 1
		end
	end
	for y = from, ROWS do
		if y % 2 == 0 then piece(a + 1, b - 1, y, y, 0.24, 2) end
	end
	L.Plan = { X = {}, Z = {}, Rows = 32 }
	return L
end

---------------------------------------------------------------- battlements
-- A run of them along the front, `long` cubes. place(u) = where cube u is in the six cubes that repeat, so that runs, corners and the
-- walls beside them go on in the same steps. put(role, u0, u1, y0, y1, o)
-- form = Square, Steps, Balls, Stakes, Horns, Fangs, Rocks or Cogs: the shape. The colours stay the style's. turn = which facet of a tower.
-- Two runs meet between the places 5 and 0, or 2 and 3. SEAM = so many rows over the first a form always goes on there
local SEAM = { Fangs = 0, Rocks = 0, Cogs = 3 }
local FANG = { { 0, 3 }, { 1, 3 }, { 1, 3 }, { 2, 4 }, { 3, 4 }, { 4, 4 } } -- a long one and a short one, row by row
local TOOTH = { { 1, 3 }, { 2, 3 }, { 3, 3 } }
local ROCKS = { { 1, 2, 4, 5, 3, 1 }, { 2, 1, 1, 3, 3, 1 }, { 1, 3, 4, 2, 5, 2 } } -- (how high at each place, three in turns)
local STAKES = { Stone = { "Floor", "InnerBand" }, Sandstone = { "Screen", "Trim" }, Marble = { "Merlon", "Trim" } } -- (wood, where the style has some)
local function railOf(styleName) return Data.Styles[styleName].Rail and "Rail" or "Trim" end
local function teeth(styleName, form, long, place, put, cut, turn)
	local y = ROWS
	local rail = railOf(styleName)
	local function runs(from, to, fn) -- the stretches of cubes with from <= place <= to
		local u = 0
		while u < long do
			local w = 0
			while u + w < long and place(u + w) >= from and place(u + w) <= to do w += 1 end
			if w > 0 then fn(u, u + w - 1) end
			u += max(w, 1)
		end
	end
	local function low(role, least, most, o)
		local u = 0
		for _, w in ipairs(cut(long, least, most)) do
			put(role, u, u + w - 1, y, y, o)
			u += w
		end
	end
	if form == "Steps" then -- a low wall with stepped teeth on it
		low("Merlon", 3, 5, { Inset = 0.08, Out = SIDEWAYS })
		runs(1, 4, function(a, b) put("Merlon", a, b, y + 1, y + 1, { Inset = 0.08, Out = ALL }) end)
		runs(2, 3, function(a, b) put("Cap", a, b, y + 2, y + 2, { Inset = 0.08, Out = ALL }) end)
	elseif form == "Balls" then -- a balustrade: posts with a gold ball, balusters, a rail
		runs(2, 3, function(a, b)
			put("Merlon", a, b, y, y + 1, { Inset = 0.03, Out = ALL })
			put("Finial", a, b, y + 2, y + 2, { Inset = 0.16, Out = ALL })
		end)
		for _, m in ipairs({ 0, 5 }) do runs(m, m, function(a, b) put(rail, a, b, y, y, { Inset = 0.16, Out = SIDEWAYS }) end) end
		for _, m in ipairs({ { 0, 1 }, { 4, 5 } }) do
			runs(m[1], m[2], function(a, b) put(rail, a, b, y + 1, y + 1, { Inset = 0.06, Out = SIDEWAYS, Low = true }) end)
		end
	elseif form == "Stakes" then -- boards, the ones in the middle taller, a rail between them
		local wood = STAKES[styleName] or { "Merlon", "Trim" }
		for m = 1, 4 do runs(m, m, function(a, b) put(wood[1], a, b, y, y + ((m == 2 or m == 3) and 2 or 1), { Inset = 0.1, Out = ALL }) end) end
		low(wood[2], 4, 6, { Inset = 0.2, Low = true, Out = SIDEWAYS })
	elseif form == "Horns" then -- each tooth split in two points
		runs(1, 4, function(a, b) put("Merlon", a, b, y, y, { Inset = 0.1, Out = ALL }) end)
		for _, m in ipairs({ 1, 4 }) do
			runs(m, m, function(a, b)
				put("Merlon", a, b, y + 1, y + 1, { Inset = 0.1, Out = ALL })
				put("Cap", a, b, y + 2, y + 2, { Inset = 0.04, Out = ALL })
			end)
		end
		low("Merlon", 2, 3, { Inset = 0.16, Low = true, Out = SIDEWAYS })
	elseif form == "Fangs" then -- claws that bend over to one side, every other one long
		for u = -place(0), long - 1, 6 do
			local whole = u >= 0 and u + 5 < long or turn ~= nil
			local claw = whole and ((turn or (u + place(0)) // 6) % 2 == 1) and FANG or TOOTH
			for k, m in ipairs(claw) do
				local a, b
				for w = max(u, 0), min(u + 5, long - 1) do if place(w) >= m[1] and place(w) <= m[2] then a, b = a or w, w end end
				if a then put(k == #claw and "Cap" or "Merlon", a, b, y + k - 1, y + k - 1, { Inset = k == #claw and 0.14 or 0.05 * (k % 2), Out = ALL }) end
			end
		end
		low("Merlon", 2, 3, { Inset = 0.16, Low = true, Out = SIDEWAYS })
	elseif form == "Rocks" then -- columns of black rock, broken off anywhere
		for u = 0, long - 1 do
			local p = place(u)
			local k = ((turn or 0) + (u - p) // 6) % 3 + 1
			put("Merlon", u, u, y, y + ROCKS[k][p + 1] - 1, { Inset = 0.03 + 0.05 * ((p + k) % 3), Out = ALL })
		end
	elseif form == "Cogs" then -- the rim of a wheel: a high edge, and teeth as wide as the gaps
		low("Merlon", 4, 6, { Inset = 0.1, Out = SIDEWAYS })
		for _, w in ipairs({ { 0, 2 }, { 3, 5 } }) do runs(w[1], w[2], function(a, b) put("Merlon", a, b, y + 1, y + 1, { Inset = 0.02, Out = ALL }) end) end
		runs(1, 3, function(a, b) put("Merlon", a, b, y + 2, y + 3, { Inset = 0.1, Out = ALL }) end)
	else
		runs(1, 4, function(a, b)
			put("Merlon", a, b, y, y + 1, { Inset = 0.1, Out = ALL })
			put("Cap", a, b, y + 2, y + 2, { Inset = 0, Low = true, Out = ALL })
		end)
		low("Merlon", 2, 3, { Inset = 0.16, Low = true, Out = SIDEWAYS })
	end
end

local function formOf(styleName: string, form: string?): string return form or Trims.Own[near(styleName)].Teeth end
function CastleMasonry.Rim(styleName: string, long: number, phase: number, form: string?)
	local L = new(styleName, "Rim" .. long .. "." .. phase)
	form = formOf(styleName, form)
	local on = ROWS + (SEAM[form] or 2)
	L.away(-1, ROWS, 0, -1, on, 0) -- (a tooth goes on into the next run without a gap)
	L.away(long, ROWS, 0, long, on, 0)
	teeth(styleName, form, long, function(u) return (u + phase) % 6 end, function(role, u0, u1, y0, y1, o) L.stone(role, u0, y0, 0, u1, y1, 0, o) end, L.cut)
	L.Plan = { X = long > 12 and { 6, 12, 18 } or { 6 }, Z = {}, Rows = 6 }
	L.Top = true
	return L
end

-- the corner of a rim, three cubes each way; the runs beside it begin with phase 3
function CastleMasonry.RimCorner(styleName: string, form: string?)
	local L = new(styleName, "RimCorner")
	local y = ROWS
	form = formOf(styleName, form)
	local rail = railOf(styleName)
	local on = y + (SEAM[form] or 2)
	L.away(3, y, 0, 3, on, 0)
	L.away(0, y, 3, 0, on, 3)
	local function around(role, y0, y1, o) -- in two stones
		L.stone(role, 0, y0, 0, 2, y1, 0, o)
		L.stone(role, 0, y0, 1, 0, y1, 2, o)
	end
	if form == "Steps" then
		around("Merlon", y, y + 1, { Inset = 0.08, Out = ALL })
		L.stone("Cap", 0, y + 2, 0, 1, y + 2, 0, { Inset = 0.08, Out = ALL })
		L.stone("Cap", 0, y + 2, 1, 0, y + 2, 1, { Inset = 0.08, Out = ALL })
	elseif form == "Balls" then
		L.stone("Merlon", 0, y, 0, 1, y + 1, 1, { Inset = 0.03, Out = ALL })
		L.stone("Finial", 0, y + 2, 0, 1, y + 2, 1, { Inset = 0.16, Out = ALL })
		L.stone(rail, 2, y, 0, 2, y, 0, { Inset = 0.16, Out = SIDEWAYS })
		L.stone(rail, 0, y, 2, 0, y, 2, { Inset = 0.16, Out = SIDEWAYS })
		L.stone(rail, 2, y + 1, 0, 2, y + 1, 0, { Inset = 0.06, Out = SIDEWAYS, Low = true })
		L.stone(rail, 0, y + 1, 2, 0, y + 1, 2, { Inset = 0.06, Out = SIDEWAYS, Low = true })
	elseif form == "Stakes" then
		local wood = STAKES[styleName] or { "Merlon", "Trim" }
		L.stone(wood[2], 0, y, 0, 0, y + 2, 0, { Inset = 0.03, Out = ALL, Shade = 1 })
		for k = 1, 2 do
			L.stone(wood[1], k, y, 0, k, y + 1, 0, { Inset = 0.1, Out = ALL })
			L.stone(wood[1], 0, y, k, 0, y + 1, k, { Inset = 0.1, Out = ALL })
		end
	elseif form == "Horns" then -- (its point on the corner, the ends low)
		around("Merlon", y, y, { Inset = 0.1, Out = ALL })
		L.stone("Merlon", 0, y + 1, 0, 0, y + 1, 0, { Inset = 0.1, Out = ALL })
		L.stone("Cap", 0, y + 2, 0, 0, y + 2, 0, { Inset = 0.04, Out = ALL })
		for k = 1, 2 do
			local x, z = k == 1 and 2 or 0, k == 1 and 0 or 2
			L.stone("Merlon", x, y + 1, z, x, y + 1, z, { Inset = 0.1, Out = ALL })
		end
	elseif form == "Fangs" then -- (a tusk in the corner)
		around("Merlon", y, y, { Inset = 0.1, Out = ALL })
		around("Merlon", y + 1, y + 1, { Inset = 0.05, Out = ALL })
		for k, c in ipairs({ { 1, 0 }, { 0, 1 } }) do L.stone("Merlon", c[1], y + 2, c[2], c[1], y + 1 + k, c[2], { Inset = 0.08, Out = ALL }) end
		L.stone("Merlon", 0, y + 2, 0, 0, y + 4, 0, { Inset = 0.02, Out = ALL })
		L.stone("Cap", 0, y + 5, 0, 0, y + 5, 0, { Inset = 0.14, Out = ALL })
	elseif form == "Rocks" then
		for _, c in ipairs({ { 0, 0, 4 }, { 1, 0, 3 }, { 2, 0, 1 }, { 0, 1, 2 }, { 0, 2, 3 } }) do L.stone("Merlon", c[1], y, c[2], c[1], y + c[3] - 1, c[2], { Inset = 0.03 + 0.05 * (c[3] % 3), Out = ALL }) end
	elseif form == "Cogs" then
		around("Merlon", y, y, { Inset = 0.1, Out = ALL })
		around("Merlon", y + 1, y + 1, { Inset = 0.02, Out = ALL })
		L.stone("Merlon", 1, y + 2, 0, 2, y + 3, 0, { Inset = 0.1, Out = ALL })
		L.stone("Merlon", 0, y + 2, 2, 0, y + 3, 2, { Inset = 0.1, Out = ALL })
	else
		around("Merlon", y, y + 1, { Inset = 0.1, Out = ALL })
		around("Cap", y + 2, y + 2, { Inset = 0, Low = true, Out = ALL })
	end
	L.Plan = { X = {}, Z = {}, Rows = 6 }
	L.Top = true
	return L
end

-- those of one facet of a round tower (k = 0 to 3 in its quarter): a tooth on every one
local ON_FACET = { [0] = 0, 1, 2, 4, 5 } -- (five cubes: one of the middle two is missing)
function CastleMasonry.RimRound(styleName: string, k: number, form: string?)
	local L = new(styleName, "RimRound" .. k)
	L.Frame(k + 1, facets[k])
	teeth(styleName, formOf(styleName, form), WIDE, function(u) return ON_FACET[u] end, function(role, u0, u1, y0, y1, o) L.stone(role, u0, y0, 0, u1, y1, 0, o) end, L.cut, k)
	L.Plan = { X = {}, Z = {}, Rows = 6 }
	L.Top = true
	return L
end

---------------------------------------------------------------- roofs
-- Rings of tiles, each a cube further in and a cube higher, over a part nx by nz. Its lowest rows, k = 0, lie on the wall; what
-- sticks out over it are the eaves (Eave, EaveCorner), which a side may do without
local function tiles(L, role, from, to, offset, insets, wide, fn)
	local shades = L.colors(role)
	local at, first, tile = from, true, offset
	while at <= to do
		local w = min(first and offset or wide, to - at + 1)
		first = false
		tile += 1
		local shade = L.Rand() < 0.14 and shades or tile % 2 + 1
		fn(at, at + w - 1, { Shade = min(shade, shades), Inset = insets[tile % #insets + 1], Out = ALL })
		at += w
	end
end

-- The rows each ring of a roof reaches over, from its lowest on: { first, last } for ring k = 0 to n - 1 (n rings from the wall in).
-- Cone: a row for each, on a round tower two towards the point. Dome: a half circle. Spire: a witch's hat, steeper and steeper
local function ringsOf(form: string?, n: number, round: boolean?)
	local list, last = {}, -1
	for k = 0, n - 1 do
		local top
		if form == "Dome" then
			local r = n + 1
			top = max(1, floor(r * math.sqrt(1 - ((r - k - 1) / r) ^ 2) + 0.5)) - 1
		else
			top = last + (form == "Spire" and floor(1.5 + 2.4 * k / max(n - 1, 1)) or round and k >= 5 and 2 or 1)
		end
		list[k] = { min(top, last + 1), top } -- (a dome's last rings lie flat, in one row)
		last = top
	end
	return list, last
end
local function squareRings(nx, nz) return (min(nx, nz) - 1) // 2 end

-- the first row over the point of such a roof, and the point's first cell along x and z (nx nil: a round tower's)
function CastleMasonry.RoofTop(form: string?, nx: number?, nz: number?): (number, number, number)
	local n = nx and squareRings(nx, nz) or RADIUS - 1
	local _, last = ringsOf(form, n, nx == nil)
	local row = ROWS + 2 + last + (nx and 4 or 5) + (form == "Dome" and 1 or 0)
	if not nx then return row, RADIUS - 1, RADIUS - 1 end
	return row, nx - 1 - 2 * n > 3 and n or nx // 2 - 1, nz // 2 - 1
end

function CastleMasonry.Roof(styleName: string, nx: number, nz: number, form: string?)
	local L = new(styleName, ("Roof%dx%d"):format(nx, nz))
	local function ring(k, y, role, offset, insets, wide, to)
		local x0, x1, z0, z1 = k, nx - 1 - k, k, nz - 1 - k
		local c = role == "Roof" and 1 or 0
		to = to or y
		if c == 1 then
			for _, x in ipairs({ x0, x1 }) do for _, z in ipairs({ z0, z1 }) do L.stone("RoofEdge", x, y, z, x, to, z, { Inset = 0, Out = ALL }) end end
		end
		for _, z in ipairs({ z0, z1 }) do tiles(L, role, x0 + c, x1 - c, offset, insets, wide, function(a, b, o) L.stone(role, a, y, z, b, to, z, o) end) end
		for _, x in ipairs({ x0, x1 }) do tiles(L, role, z0 + 1, z1 - 1, offset, insets, wide, function(a, b, o) L.stone(role, x, y, a, x, to, b, o) end) end
	end
	ring(0, ROWS, "Eave", 3, { 0.02 }, 7)
	ring(0, ROWS + 1, "Eave", 5, { 0.05 }, 7)
	local n = squareRings(nx, nz)
	local rings, last = ringsOf(form, n)
	for k = 0, n - 1 do
		for y = rings[k][1], rings[k][2], 2 do
			ring(k, ROWS + 2 + y, "Roof", 1 + ((k + 1 + y - rings[k][1]) * 2 + (k + 1) // 2) % 4, { 0, 0.09 }, 4, ROWS + 2 + min(y + 1, rings[k][2]))
		end
	end
	local y, a, b, c, d = ROWS + 3 + last, n, nx - 1 - n, n, nz - 1 - n
	L.stone("RoofEdge", a, y, c, b, y, d, { Inset = 0, Out = ALL })
	-- a gold point on top, one at each end of a ridge
	local ends = b - a > 3 and { { a, a + 1 }, { b - 1, b } } or { { nx // 2 - 1, nx // 2 } }
	if d - c > 3 then ends = { { nx // 2 - 1, nx // 2 } } end
	local ball = form == "Dome" and 1 or 0
	for _, e in ipairs(ends) do
		L.stone("Finial", e[1], y + 1, nz // 2 - 1, e[2], y + 1 + ball, nz // 2, { Inset = ball > 0 and 0.12 or 0.3, Out = ALL })
		L.stone("Finial", e[1], y + 2 + ball, nz // 2 - 1, e[2], y + 2 + ball, nz // 2, { Inset = 0.52, Out = ALL })
	end
	L.Plan = { X = nx > 18 and { 8, 16 } or { 6, 12 }, Z = nz > 18 and { 8, 16 } or nz > 12 and { 6, 12 } or { 6 }, Rows = 6 }
	L.Top = true
	return L
end

-- along a side n long: a board, what lies behind it as far as the wall, the lowest row of tiles
function CastleMasonry.Eave(styleName: string, n: number)
	local L = new(styleName, "Eave" .. n)
	L.away(0, ROWS, 0, n - 1, ROWS + 1, 0)
	tiles(L, "Eave", 0, n - 1, 4, { 0 }, 6, function(a, b, o) L.stone("Eave", a, ROWS, -2, b, ROWS, -2, o) end)
	tiles(L, "Eave", 0, n - 1, 5, { 0.12 }, 7, function(a, b, o) L.stone("Eave", a, ROWS, -1, b, ROWS, -1, o) end)
	tiles(L, "Roof", 0, n - 1, 1, { 0, 0.09 }, 4, function(a, b, o) L.stone("Roof", a, ROWS + 1, -1, b, ROWS + 1, -1, o) end)
	L.Plan = { X = thirds(n), Z = {}, Rows = 6 }
	L.Top = true
	return L
end
function CastleMasonry.EaveCorner(styleName: string)
	local L = new(styleName, "EaveCorner")
	L.stone("Eave", -2, ROWS, -2, -1, ROWS, -2, { Inset = 0, Out = ALL, Shade = 1 })
	L.stone("Eave", -2, ROWS, -1, -1, ROWS, -1, { Inset = 0, Out = ALL, Shade = 1 })
	L.stone("RoofEdge", -1, ROWS + 1, -1, -1, ROWS + 1, -1, { Inset = 0, Out = ALL })
	L.Plan = { X = {}, Z = {}, Rows = 6 }
	L.Top = true
	return L
end

-- The roof of a round tower: a quarter of it
function CastleMasonry.Cone(styleName: string, form: string?)
	local L = new(styleName, "Cone")
	local rings, last = ringsOf(form, RADIUS - 1, true)
	local dome = form == "Dome"
	local out = UP + LEFT + RIGHT -- (tiles lie higher and lower, never further back: one would look in between two steps)
	for j = 0, 3 do
		L.Frame(j + 1, facets[j])
		L.stone("Eave", 0, ROWS, 0, WIDE - 1, ROWS, 0, { Inset = 0.02, Out = ALL })
		L.stone("Eave", 0, ROWS + 1, 0, WIDE - 1, ROWS + 1, 0, { Inset = 0.13, Out = ALL }) -- (behind the lap of the first tiles)
		for k = 0, RADIUS - 2 do
			local n = columnsAt(k)
			local a, b = (WIDE - n) // 2, (WIDE - n) // 2 + n - 1
			local band = not dome and k % (form == "Spire" and 3 or 4) == (form == "Spire" and 2 or 3)
			if dome and j % 2 == 0 then -- (ribs from the wall to the point; the others have rings of them)
				L.stone("RoofEdge", a, ROWS + 2 + rings[k][1], k, a, ROWS + 2 + rings[k][2], k, { Shade = 1, Inset = 0, Out = out })
				a += 1
			end
			for from = rings[k][1], rings[k][2], dome and 3 or 9 do
				local y, y1 = ROWS + 2 + from, ROWS + 2 + min(from + (dome and 2 or 9), rings[k][2])
				local shade = (k + j + (from - rings[k][1]) // 2) % 2 + 1
				if b - a >= 3 and not band and not (dome and (j + k) % 2 == 0) then
					local at = a + (b - a > 3 and 1 or 0) + (k + j + from) % (b - a > 3 and 3 or 2)
					L.stone("Roof", a, y, k, at, y1, k, { Shade = shade, Inset = 0, Out = out })
					L.stone("Roof", at + 1, y, k, b, y1, k, { Shade = 3 - shade, Inset = 0.09, Out = out })
				elseif b >= a then
					L.stone(band and "RoofEdge" or "Roof", a, y, k, b, y1, k, { Shade = band and 1 or shade, Inset = 0, Out = out })
				end
			end
		end
	end
	L.Frame(0)
	local top = ROWS + 3 + last
	local c, ball = RADIUS, dome and 1 or 0 -- the point: a quarter of it
	L.stone("RoofEdge", c, top - 1, c - 1, c, top, c - 1, { Inset = 0, Out = RIGHT + FRONT + UP })
	L.stone("Finial", c, top + 1, c - 1, c, top + 1 + ball, c - 1, { Inset = dome and 0 or 0.1, Out = RIGHT + FRONT + UP })
	L.stone("Finial", c, top + 2 + ball, c - 1, c, top + 3 + ball, c - 1, { Inset = dome and 0.45 or 0.3, Out = RIGHT + FRONT + UP })
	L.away(c - 1, top - 1, c - 1, c - 1, top + 3 + ball, c - 1)
	L.away(c, top - 1, c, c, top + 3 + ball, c)
	L.Plan = { X = {}, Z = {}, Rows = 8 }
	L.Top = true
	return L
end
function CastleMasonry.ConeEave(styleName: string, only: number?)
	local L = new(styleName, "ConeEave")
	for j = only or 0, only or 3 do
		L.Frame(j + 1, facets[j])
		L.away(0, ROWS, 0, WIDE - 1, ROWS + 1, 0)
		L.stone("Eave", 0, ROWS, -2, WIDE - 1, ROWS, -2, { Inset = 0, Out = ALL, Shade = 1 })
		L.stone("Eave", 0, ROWS, -1, WIDE - 1, ROWS, -1, { Inset = 0.12, Out = ALL, Shade = 1 })
		L.stone("Roof", 0, ROWS + 1, -1, 2, ROWS + 1, -1, { Inset = 0, Out = ALL, Shade = 1 + j % 2 })
		L.stone("Roof", 3, ROWS + 1, -1, WIDE - 1, ROWS + 1, -1, { Inset = 0.09, Out = ALL, Shade = 2 - j % 2 })
	end
	L.Plan = { X = {}, Z = {}, Rows = 6 }
	L.Top = true
	return L
end

-- The slanted wall: a straight one in a grid turned by 45 degrees, between two dressed piers that lie straight and meet the next parts
local SLANT = Data.Build.Shapes.SlantWall
local LONG, DEEP, R = 28, 7, math.sqrt(0.5)
local SLANTED = FACETS + 1 -- the number of its frame
CastleMasonry.Slanted = SLANTED
local slantFrame = {}
do
	local mid = (SLANT.Band[1] + SLANT.Band[2]) / 2
	local mx = (SLANT.Cells[1] - mid) / 2
	slantFrame.X = mx - R * LONG / 2 + R * DEEP / 2
	slantFrame.Z = mx + mid - R * LONG / 2 - R * DEEP / 2
	slantFrame.Yaw = -math.pi / 4
end
CastleMasonry.SlantFrame, CastleMasonry.SlantLong, CastleMasonry.SlantDeep = slantFrame, LONG, DEEP

---------------------------------------------------------------- banners and flags
-- They are looks of their own: a wall has nothing of them in it, so another colour or sign costs one small look and no new wall
-- the picture on the cloth in as few boxes as it takes: fn(is it the sign?, first and last column, first and last row from the top). double:
-- eight columns wide, its middle one twice
local function emblem(sign: string, double: boolean?, fn)
	local art, grid, wide = Trims.Art[sign], {}, double and 8 or 7
	for r = 1, 7 do
		grid[r] = {}
		for u = 1, wide do grid[r][u] = art[r][double and u > 4 and u - 1 or u] and 1 or 0 end
	end
	for r = 1, 7 do
		for u = 1, wide do
			local what = grid[r][u]
			if what then
				local to, down = u, r
				while to < wide and grid[r][to + 1] == what do to += 1 end
				local same = true
				while same and down < 7 do
					for x = u, to do same = same and grid[down + 1][x] == what end
					if same then down += 1 end
				end
				for y = r, down do for x = u, to do grid[y][x] = nil end end
				fn(what == 1, u - 1, to - 1, r - 1, down - 1)
			end
		end
	end
end

-- before a straight wall (its middle over cell 5), or before facet f of a round tower or a slanted wall (then its middle is cell `at`)
function CastleMasonry.Banner(dye: string, sign: string?, f: number?, at: number?, back: boolean?)
	local L = Lay.New("Stone", "Banner" .. dye) -- (none of its roles depends on the style)
	local half = sign and 4 or 2
	local first, z, way = 0, 0, FRONT
	if f then
		L.Frame(f, f == SLANTED and slantFrame or flatFacets[f])
		first, z = (at or 2) - half - 1, -1
		if back then z, way = DEEP, BACK end
		for u = max(first, 0), first + 2 * half + 2 do if f == SLANTED or u < WIDE then L.away(u, 0, back and z - 1 or 0, u, P.Walk, back and z - 1 or 0) end end
	else
		L.away(0, 0, 1, 2 * half + 2, P.Walk, 1)
	end
	local cloth, gold = "Cloth~" .. dye, "Mark~" .. dye
	local function put(role, u0, u1, y0, y1, inset, shade)
		if back then u0, u1 = 2 * half + 2 - u1, 2 * half + 2 - u0 end
		L.stone(role, first + u0, y0, z, first + u1, y1, z, { Inset = inset, Out = way, Shade = shade or 1, Hang = true })
	end
	put("Finial", 0, 0, P.String, P.String, 0.2)
	put("Finial", 2 * half + 2, 2 * half + 2, P.String, P.String, 0.2)
	put("Mast", 1, 2 * half + 1, P.String, P.String, 0.28)
	put(cloth, 1, 2 * half + 1, P.High, P.High, 0.42, 2)
	if sign then
		put(cloth, 1, 1, 4, 10, 0.42)
		put(cloth, 9, 9, 4, 10, 0.42)
		emblem(sign, false, function(mark, u0, u1, r0, r1) put(mark and gold or cloth, 2 + u0, 2 + u1, 10 - r1, 10 - r0, mark and 0.34 or 0.42) end)
	else -- too narrow for a sign: a long diamond (three rows in the middle: with one it is a cross)
		put(gold, 3, 3, 9, 9, 0.34)
		put(gold, 2, 4, 6, 8, 0.34)
		put(gold, 3, 3, 5, 5, 0.34)
		put(cloth, 1, 5, 10, 10, 0.42)
		put(cloth, 1, 1, 5, 9, 0.42)
		put(cloth, 5, 5, 5, 9, 0.42)
		for _, u in ipairs({ 2, 4 }) do for _, y in ipairs({ 5, 9 }) do put(cloth, u, u, y, y, 0.42) end end
		put(cloth, 1, 5, 4, 4, 0.42)
	end
	put(gold, 1, 2 * half + 1, 3, 3, 0.36)
	local tail = sign and 3 or 2
	put(cloth, 1, tail, 2, 2, 0.42)
	put(cloth, 2 * half + 2 - tail, 2 * half + 1, 2, 2, 0.42)
	L.Plan = { X = {}, Z = {}, Rows = 16 }
	return L
end

-- what stands behind a corner keeps clear of what is on it: the first free cell each way
function CastleMasonry.Behind(form: string): number return form == "Balls" and 2 or 1 end

-- a big flag with the sign on a pole just inside a corner, whose first free cell is `at`; it flies towards +x
function CastleMasonry.Flag(dye: string, sign: string, at: number)
	local L = Lay.New("Stone", "Flag" .. dye)
	local o = at - 1
	local y0, top = ROWS, ROWS + 14
	local cloth, gold = "Cloth~" .. dye, "Mark~" .. dye
	for y = y0, top, 5 do L.stone("Mast", at, y, at, at, y + 4, at, { Inset = 0.18, Out = SIDEWAYS, Shade = 1 }) end
	L.stone("Finial", at, top + 1, at, at, top + 1, at, { Inset = 0.06, Out = ALL })
	local function put(role, x0, x1, r0, r1, inset, shade) -- rows from the top of the cloth
		L.stone(role, x0 + o, top - r1, at, x1 + o, top - r0, at, { Inset = inset, Out = FRONT + BACK, Shade = shade or 1, Hang = true })
	end
	put(cloth, 2, 10, 0, 0, 0.26, 2)
	put(cloth, 2, 10, 8, 8, 0.26, 2)
	put(cloth, 2, 2, 1, 7, 0.26)
	put(cloth, 10, 10, 1, 7, 0.26)
	put(cloth, 11, 11, 0, 2, 0.26) -- (two tails)
	put(cloth, 11, 11, 6, 8, 0.26)
	put(cloth, 12, 12, 0, 1, 0.26, 2)
	put(cloth, 12, 12, 7, 8, 0.26, 2)
	emblem(sign, false, function(mark, u0, u1, r0, r1) put(mark and gold or cloth, 3 + u0, 3 + u1, 1 + r0, 1 + r1, mark and 0.2 or 0.26) end)
	L.Plan = { X = {}, Z = {}, Rows = 16 }
	L.Top = true
	return L
end

-- on the point of a roof, whose first free row is `row`: its mast stands on the four cells round the point, 0 to 1 each way
-- (short = over a dome, whose top is flat: the mast stands on what hangs there already, and nothing may hang much further out)
function CastleMasonry.Pennant(dye: string, row: number, short: boolean?)
	local L = Lay.New("Stone", "Pennant" .. dye)
	L.stone("Mast", 0, row, 0, 1, row + 5, 1, { Inset = 0.55, Out = SIDEWAYS, Shade = 1 })
	L.stone("Finial", 0, row + 6, 0, 1, row + 6, 1, { Inset = 0.45, Out = ALL })
	for k, r in ipairs(short and { { 2, 5 }, { 3, 5 }, { 3, 4 }, { 4, 4 } } or { { 2, 5 }, { 2, 5 }, { 3, 5 }, { 3, 4 }, { 4, 4 } }) do
		L.stone("Cloth~" .. dye, k * 2, row + r[1], 0, k * 2 + 1, row + r[2], 1, { Inset = 0.6, Out = FRONT + BACK, Shade = 1 + k % 2, Hang = true })
	end
	L.Plan = { X = {}, Z = {}, Rows = 16 }
	L.Top = true
	return L
end

---------------------------------------------------------------- solid parts: walls, stairs, bridges
-- what nobody sees until it breaks: big stones in all cells of a box that are still free
local function filled(L, x0, x1, y0, y1, z0, z1)
	for y = y0, y1, 2 do
		for z = z0, z1, 2 do
			local x = x0
			while x <= x1 do
				local w = min(3 + floor(L.Rand() * 2), x1 - x + 1)
				-- (at an end where a part joins they are drawn: that one may be down)
				L.stone("Fill", x, y, z, x + w - 1, min(y + 1, y1), min(z + 1, z1), { Show = L.isAway(x - 1, y, z) or L.isAway(x + w, y, z) })
				x += w
			end
		end
	end
end
-- the walk on top: boards or flags across it
local function walk(L, x0, x1, z0, z1, y, back)
	local style = near(L.StyleName)
	local wide = (style == "Sandstone" or style == "Marble") and 3 or 1
	local colors, last, n = L.colors("Deck"), 0, 0
	for x = x0, x1, wide do
		local s = 1 + floor(L.Rand() * colors)
		if s == last then s = s % colors + 1 end
		last, n = s, n + 1
		L.stone("Deck", x, y, z0, min(x + wide - 1, x1), y, z1, { Inset = (back or 0.06) + 0.03 * (n % 2), Out = UP, Shade = s })
	end
end
-- one end of a solid part that stands free: dressed corners, a narrow face between them
local function freeEnd(L, styleName, k, nx, nz)
	local x, sx = k == 1 and 0 or nx - 1, k == 1 and 1 or -1
	quoined(L, styleName, x, 0, sx, 1, true)
	quoined(L, styleName, x, nz - 1, sx, -1, true)
	local f = Lay.Face(L, { N = nz, X = x, Look = k == 1 and "Left" or "Right" })
	Body[styleName](f, "Plain", 0)
	Crown[styleName](f)
end

local WALL = Data.Build.Shapes.Wall.Cells
function CastleMasonry.Wall(styleName: string, variant: number, freeLeft: boolean?, freeRight: boolean?, pause: (() -> ())?)
	local L = new(styleName, "Wall" .. variant)
	local nx, nz = WALL[1], WALL[3]
	if freeLeft then freeEnd(L, styleName, 1, nx, nz) else L.away(-1, 0, 0, -1, P.Walk, nz - 1) end
	if freeRight then freeEnd(L, styleName, 2, nx, nz) else L.away(nx, 0, 0, nx, P.Walk, nz - 1) end
	for _, look in ipairs({ "Front", "Back" }) do
		local f = Lay.Face(L, { N = nx, Z = look == "Back" and nz - 1 or 0, Look = look })
		f.A, f.B = freeLeft and 2 or 0, freeRight and nx - 3 or nx - 1
		Body[styleName](f, "Wall", 0, facesOf(styleName, variant, look == "Back"))
		f.A, f.B = freeLeft and 1 or 0, freeRight and nx - 2 or nx - 1
		Crown[styleName](f)
		if pause then pause() end
	end
	filled(L, 0, nx - 1, 0, P.Band, 1, nz - 2)
	walk(L, 0, nx - 1, 1, nz - 2, P.Walk)
	L.Plan = { X = { 6, 12, 18 }, Z = {}, Rows = 6 }
	return L
end

local PIERS = { { 0, 0, 2, 7 }, { 16, 21, 23, 23 } }
local function slantHeld(u, d): boolean -- is that column outside the part's box, or in a pier?
	local a, b = (u + 0.5) * R, (d + 0.5) * R
	local x, z = slantFrame.X + a - b, slantFrame.Z + a + b
	if x < 0.75 or z > SLANT.Cells[3] - 0.75 then return true end
	for _, p in ipairs(PIERS) do
		if x > p[1] and x < p[3] + 0.7 and z > p[2] and z < p[4] + 0.7 and x > p[1] - 1 and (p[1] == 0 or x > p[1] + 0.3) and (p[2] == 0 or z > p[2] + 0.3) then return true end
	end
	return false
end

function CastleMasonry.Slant(styleName: string, variant: number, pause: (() -> ())?)
	local L = new(styleName, "Slant" .. variant)
	for _, p in ipairs(PIERS) do
		local x0, z0, x1, z1 = p[1], p[2], p[3], p[4]
		quoined(L, styleName, x0, z0, 1, 1, true)
		quoined(L, styleName, x1, z1, -1, -1, true)
		quoined(L, styleName, x0, z1, 1, -1, true)
		quoined(L, styleName, x1, z0, -1, 1, true)
		for _, look in ipairs({ "Front", "Right", "Back", "Left" }) do
			local across = look == "Front" or look == "Back"
			local f = Lay.Face(L, { N = across and x1 - x0 + 1 or z1 - z0 + 1, X = look == "Right" and x1 or x0, Z = look == "Back" and z1 or z0, Look = look })
			Body[styleName](f, "Plain", 0)
			Crown[styleName](f)
		end
		filled(L, x0, x1, 0, P.Band, z0, z1)
		walk(L, x0, x1, z0, z1, P.Walk)
		if pause then pause() end
	end
	L.Frame(SLANTED, slantFrame)
	for u = 0, LONG - 1 do
		for d = 0, DEEP - 1 do if slantHeld(u, d) then L.hold(u, 0, d, u, P.Walk, d) end end
	end
	for _, look in ipairs({ "Front", "Back" }) do
		local f = Lay.Face(L, { N = LONG, Z = look == "Back" and DEEP - 1 or 0, Look = look })
		Body[styleName](f, "Wall", 0, facesOf(styleName, variant, look == "Back"))
		Crown[styleName](f)
		if pause then pause() end
	end
	filled(L, 0, LONG - 1, 0, P.Band, 1, DEEP - 2)
	walk(L, 0, LONG - 1, 1, DEEP - 2, P.Walk, 0.075)
	L.Plan = { X = { 7, 14, 21 }, Z = {}, Rows = 6 }
	return L
end

-- battlements along one of its two faces, over the cells a to b of its length
function CastleMasonry.RimSlant(styleName: string, back: boolean, a: number, b: number, form: string?)
	local L = new(styleName, "RimSlant")
	L.Frame(SLANTED, slantFrame)
	local z = back and DEEP - 1 or 0
	teeth(styleName, formOf(styleName, form), b - a + 1, function(u) return (u + a + 1) % 6 end, function(role, u0, u1, y0, y1, o) L.stone(role, u0 + a, y0, z, u1 + a, y1, z, o) end, L.cut)
	L.Plan = { X = { 7, 14, 21 }, Z = {}, Rows = 6 }
	L.Top = true
	return L
end

local BRIDGE = Data.Build.Shapes.Bridge.Cells
function CastleMasonry.Bridge(styleName: string, freeLeft: boolean?, freeRight: boolean?)
	local L = new(styleName, "Bridge")
	local nx, nz = BRIDGE[1], BRIDGE[3]
	for k, free in ipairs({ freeLeft or false, freeRight or false }) do
		local x = k == 1 and 0 or nx - 1
		if free then Crown[styleName](Lay.Face(L, { N = nz, X = x, Look = k == 1 and "Left" or "Right" }))
		else L.away(k == 1 and -1 or nx, P.Carry, 0, k == 1 and -1 or nx, P.Walk, nz - 1) end
	end
	for _, look in ipairs({ "Front", "Back" }) do Crown[styleName](Lay.Face(L, { N = nx, Z = look == "Back" and nz - 1 or 0, Look = look })) end
	-- from below: beams across, boards between them
	for x = 1, nx - 2, 5 do L.stone("Beam", x, P.Carry, 1, x + 1, P.Carry, nz - 2, { Inset = 0.04, Out = DOWN }) end
	for x = 0, nx - 1, 2 do L.stone("Deck", x, P.Carry, 1, x + 1, P.Carry, nz - 2, { Inset = 0.24, Out = DOWN }) end
	filled(L, 0, nx - 1, P.Band, P.Band, 1, nz - 2)
	walk(L, 0, nx - 1, 1, nz - 2, P.Walk)
	L.Plan = { X = { 6, 12, 18 }, Z = {}, Rows = 16 }
	return L
end
-- what carries it where it joins a part: half an arch under its left end (Timber: a strut)
function CastleMasonry.Haunch(styleName: string)
	local L = new(styleName, "Haunch")
	local nz = BRIDGE[3]
	L.away(0, P.Carry, 0, 7, P.Carry, nz - 1)
	if near(styleName) == "Timber" then
		for _, z in ipairs({ 0, nz - 1 }) do
			for i = 0, 5 do L.stone("Trim", max(0, i - 1), P.String - 5 + i, z, i, P.String - 5 + i, z, { Inset = 0.1, Out = SIDEWAYS + DOWN }) end
		end
		L.stone("Trim", 0, P.String - 6, 0, 0, P.String - 6, nz - 1, { Inset = 0.04, Out = ALL })
		L.stone("Trim", 5, P.String, 1, 5, P.String, nz - 2, { Inset = 0.14, Out = ALL })
	else
		for k, w in ipairs({ 7, 4, 3, 2, 1, 1 }) do
			local y = P.String + 1 - k
			local shade = k % 2 + 1
			for _, z in ipairs({ 0, nz - 1 }) do -- the arch's own stones at its edge, wall over them
				local edge = max(0, w - (k == 1 and 4 or 2))
				L.stone("Frame", edge, y, z, w - 1, y, z, { Inset = 0.05, Out = SIDEWAYS + DOWN, Shade = shade })
				if edge > 0 then L.stone("Wall", 0, y, z, edge - 1, y, z, { Inset = 0.3, Out = FRONT + BACK }) end
			end
			L.stone("Base", 0, y, 1, w - 1, y, nz - 2, { Inset = 0.12, Out = SIDEWAYS + DOWN, Shade = shade })
		end
	end
	L.Plan = { X = {}, Z = {}, Rows = 16 }
	return L
end

-- One leg of a bridge that stands on something: a post 2 x 2 cubes thick, from the part below up to the deck
function CastleMasonry.Leg(styleName: string)
	local L = new(styleName, "Leg")
	L.away(0, P.Carry, 0, 1, P.Carry, 1)
	quoined(L, styleName, 0, 0, 1, 1)
	local role = ({ Stone = "Quoin", Timber = "Trim", Sandstone = "Wall", Marble = "Post" })[near(styleName)]
	for y = 0, P.String, 2 do L.stone(role, 1, y, 1, 1, min(y + 1, P.String), 1, { Inset = 0.06, Out = RIGHT + BACK, Shade = 1 }) end
	L.Plan = { X = {}, Z = {}, Rows = 16 }
	return L
end

local STAIRS = Data.Build.Shapes.Stairs
function CastleMasonry.Stairs(styleName: string)
	local L = new(styleName, "Stairs")
	local nx, nz, run = STAIRS.Cells[1], STAIRS.Cells[3], STAIRS.Run
	local function high(z): number -- rows under the step at z
		return z >= run and ROWS or max(1, floor((z + 0.5) * ROWS / run + 0.5))
	end
	for z = 0, run - 1 do
		L.hold(1, high(z), z, nx - 2, P.Walk, z)
		for _, x in ipairs({ 0, nx - 1 }) do if high(z) + 1 <= P.Walk then L.hold(x, high(z) + 1, z, x, P.Walk, z) end end
	end
	for z = 0, run - 1 do
		local y = high(z)
		if y <= P.Walk then
			for _, x in ipairs({ 0, nx - 1 }) do L.stone("Hood", x, y, z, x, y, z, { Inset = 0.03, Out = ALL }) end -- a coping up both sides
			for _, x in ipairs({ 0, nx - 1 }) do L.stone("Frame", x, y - 1, z, x, y - 1, z, { Inset = 0.12, Out = (x == 0 and LEFT or RIGHT) + FRONT }) end
		end
		-- (it goes on down behind the step before it, so no daylight shows between them)
		L.stone("Step", 1, max(y - 2, 0), z, nx - 2, y - 1, z, { Inset = 0.04, Out = UP + FRONT, Shade = 1 + z % 2 })
	end
	quoined(L, styleName, 0, nz - 1, 1, -1, true)
	quoined(L, styleName, nx - 1, nz - 1, -1, -1, true)
	for _, look in ipairs({ "Left", "Right" }) do
		local x = look == "Left" and 0 or nx - 1
		local top = Lay.Face(L, { N = nz - run, X = x, Z = run, Look = look })
		Crown[styleName](top)
		Body[styleName](Lay.Face(L, { N = 7, X = x, Z = run - 5, Look = look }), "Plain", 0, "A")
		Body[styleName](Lay.Face(L, { N = nz, X = x, Look = look }), "Plain", 0)
	end
	local back = Lay.Face(L, { N = nx, Z = nz - 1, Look = "Back" })
	Body[styleName](back, "Plain", 0)
	Crown[styleName](back)
	filled(L, 1, nx - 2, 0, P.Band, 0, nz - 2)
	walk(L, 1, nx - 2, run, nz - 2, P.Walk)
	L.Plan = { X = {}, Z = { 6, 12, 18 }, Rows = 6 }
	return L
end

---------------------------------------------------------------- what carries a part that sticks out over this one
local LAP = 0.437 -- studs into the wall (no face of a wall's stones lies that deep)
-- A slab right under it, far[u + 1] cubes out from the wall in column u, and brackets of two cubes at the columns in posts, which
-- step back to the wall below. Its cells: z = 0 is the outermost row, the wall comes after the last, behind the first `wall`
-- columns (the others go on round its corner). joined = the slab of the side before comes round the corner to its left end
local function step(w: number): number return w == 1 and 0 or floor(w * 0.62 + 0.5) end -- the next one down of a bracket w cubes long
function CastleMasonry.JettyFoot(w: number): number -- the lowest row of such a bracket
	local y = P.Band + 1
	while w > 0 do w, y = step(w), y - 1 end
	return y
end
function CastleMasonry.Jetty(styleName: string, far: { number }, posts: { number }, wall: number, joined: boolean?)
	local L = new(styleName, "Jetty" .. #far .. "." .. #posts)
	local n, deep = #far, 0
	for _, r in ipairs(far) do deep = max(deep, r) end
	L.away(0, 0, deep, wall - 1, P.Walk, deep)
	if wall < n then L.away(wall, P.Walk, deep, n - 1, P.Walk, deep) end
	if joined then L.away(-1, P.Walk, 0, -1, P.Walk, deep - 1) end
	local wood = near(styleName) == "Timber"
	local role = ({ Stone = "Quoin", Timber = "Trim", Sandstone = "Cream", Marble = "Post" })[near(styleName)]
	for _, u in ipairs(posts) do
		local w, y = min(far[u + 1], far[u + 2]), P.Band
		local first = w
		while w > 0 do
			local next = step(w)
			local to = wood and max(next - 1, 0) or 0 -- (a strut; of stone it is solid)
			L.stone(role, u, y, deep - w, u + 1, y, deep - 1 - to, { Inset = 0.105, Out = ALL, Shade = 1 + (P.Band - y) % L.colors(role), Lap = LAP })
			if y == P.Band and first > 2 then -- small stones beside its head: the slab looks carried by arches
				for _, side in ipairs({ u - 1, u + 2 }) do
					if side >= 0 and side < n and far[side + 1] == first then L.stone(role, side, y, deep - w, side, y, deep - w, { Inset = 0.165, Out = ALL, Shade = 1, Lap = LAP }) end
				end
			end
			w, y = next, y - 1
		end
	end
	local u = 0
	while u < n do -- the slab: a kerb along its edge, boards or flags behind it
		local r, to = far[u + 1], u
		while to + 1 < n and to + 1 ~= wall and far[to + 2] == r and to - u < 5 do to += 1 end
		if r > 0 then
			-- (at its ends it only touches: another one may reach into the same corner of the wall)
			local function lap(a, b) return a < wall and ((a == 0 or b >= wall - 1) and 0.03 or LAP) or nil end
			L.stone(wood and "Trim" or "Cornice", u, P.Walk, deep - r, to, P.Walk, deep - r, { Inset = 0.045, Out = SIDEWAYS + DOWN, Lap = lap(u, to) })
			for x = u, to, 3 do
				local y = min(x + 2, to)
				if r > 1 then L.stone("Deck", x, P.Walk, deep - r + 1, y, P.Walk, deep - 1, { Inset = 0.145, Out = SIDEWAYS + DOWN, Lap = lap(x, y) }) end
			end
		end
		u = to + 1
	end
	L.Plan = { X = { 8, 16, 24 }, Z = {}, Rows = 16 }
	return L
end

---------------------------------------------------------------- the gate
local GATE = Data.Build.Shapes.Gate
local POST, LAST = GATE.Inside[1], GATE.Inside[3] - 1 -- the passage: from POST to LAST
local ARCH = { [GATE.Ceiling - 1] = 4, [GATE.Ceiling - 2] = 2, [GATE.Ceiling - 3] = 1 } -- cells closed on both sides of its topmost rows

-- one end of it, a cube deep, with the big arch; the other end is the same turned round
function CastleMasonry.GateFace(styleName: string)
	local L = new(styleName, "GateFace")
	local nx = GATE.Cells[1]
	for y = 0, GATE.Ceiling - 1 do
		local c = ARCH[y] or 0
		L.hold(POST + c, y, 0, LAST - c, y, 0)
	end
	L.away(0, 0, 1, POST - 1, P.String, 1)
	L.away(LAST + 1, 0, 1, nx - 1, P.String, 1)
	L.away(0, P.Carry, 1, nx - 1, P.Walk, 1)
	local f = Lay.Face(L, { N = nx })
	quoined(L, styleName, 0, 0, 1, 1, true, "X")
	quoined(L, styleName, nx - 1, 0, -1, 1, true, "X")
	-- a valance across the whole arch in the castle's colour, with a gold hem and points, and a shield in its middle: the gate is
	-- known from far away, also with a tower on top of it
	local mid = nx // 2 -- (its two middle cubes: mid - 1 and mid)
	f.stone("ClothTrim", mid - 2, mid + 1, P.Carry, P.Band, { Inset = 0 })
	f.stone("ClothTrim", mid - 1, mid, P.Carry - 1, P.Carry - 1, { Inset = 0.02 })
	f.both("ClothTrim", POST - 1, mid - 1, P.Walk, P.Walk, { Inset = 0 }) -- the rod
	for k, u in ipairs({ POST - 1, POST + 1, POST + 3 }) do
		f.both("Cloth", u, u + 1, P.Carry, P.Band, { Inset = k == 2 and 0.12 or 0.07, Shade = k == 2 and 2 or 1 })
		f.both(k == 2 and "ClothTrim" or "Cloth", u, u + 1, P.Carry - 1, P.Carry - 1, { Inset = k == 2 and 0.09 or 0.07, Shade = 1 })
	end
	-- the arch in two rows of stones, the outer one standing out in gold in every style: no other opening of a castle has that
	f.post("Frame", POST - 1, POST - 1, 0, GATE.Ceiling - 4, 1, 2, { Inset = 0.12 })
	f.post("Frame", LAST + 1, LAST + 1, 0, GATE.Ceiling - 4, 1, 2, { Inset = 0.12 })
	for y = 0, GATE.Ceiling - 3, 2 do
		f.both(y == 0 and "Quoin" or "ClothTrim", POST - 2, POST - 2, y, min(y + 1, GATE.Ceiling - 3), { Inset = 0, Shade = 1 + y // 2 % 2 })
	end
	for y = GATE.Ceiling - 3, GATE.Ceiling - 1 do
		local c = ARCH[y]
		f.both("Frame", POST - 1, POST + c - 1, y, y, { Inset = 0.12 })
	end
	f.both("Quoin", POST - 1, POST + 1, GATE.Ceiling, GATE.Ceiling, { Inset = 0 })
	f.both("Quoin", POST + 2, POST + 4, GATE.Ceiling, GATE.Ceiling, { Inset = 0, Shade = 2 })
	f.stone("Key", nx // 2 - 1, nx // 2, GATE.Ceiling - 1, GATE.Ceiling + 1, { Inset = 0 })
	-- a tall banner on each post
	for _, u in ipairs({ 2, nx - 3 }) do
		f.stone("ClothTrim", u - 1, u + 1, P.High, P.High, { Inset = 0.02 })
		for y = P.High - 1, P.Low + 1, -1 do
			local gold = y == P.Low + 2 or y == P.High - 3 or y == P.High - 4
			if y == P.Low + 1 then
				f.stone("Cloth", u - 1, u - 1, y, y, { Inset = 0.1, Shade = 1 })
				f.stone("Cloth", u + 1, u + 1, y, y, { Inset = 0.1, Shade = 1 })
			elseif y == P.High - 3 or y == P.High - 4 then
				f.stone("Cloth", u - 1, u - 1, y, y, { Inset = 0.1, Shade = 1 })
				f.stone("ClothTrim", u, u, y, y, { Inset = 0.07 })
				f.stone("Cloth", u + 1, u + 1, y, y, { Inset = 0.1, Shade = 1 })
			else
				f.stone(gold and "ClothTrim" or "Cloth", u - 1, u + 1, y, y, { Inset = gold and 0.07 or 0.1, Shade = 1 })
			end
		end
	end
	Body[styleName](f, "Plain", 0)
	f.A, f.B = 1, nx - 2
	Crown[styleName](f)
	L.Plan = { X = { 6, 12, 18 }, Z = {}, Rows = 7 }
	return L
end

-- the left post behind that face: door = the first of its cubes (from the face on) that a doorway lies in, or nil
function CastleMasonry.GatePost(styleName: string, door: number?, walled: boolean?)
	local L = new(styleName, "GatePost" .. (door or ""))
	local nz = GATE.Cells[3] - 2
	L.away(0, 0, -1, POST - 1, P.String, -1)
	L.away(0, 0, nz, POST - 1, P.String, nz)
	L.away(0, P.Carry, 0, POST - 1, P.Carry, nz - 1)
	quoined(L, styleName, 0, -1, 1, 1, false, "Z")
	quoined(L, styleName, 0, nz, 1, -1, false, "Z")
	local a, b = door or 0, (door or 0) + OPEN.Door.Width - 1
	for _, look in ipairs({ "Left", "Right" }) do
		local f = Lay.Face(L, { N = nz, X = look == "Left" and 0 or POST - 1, Look = look })
		f.Low = true
		Body[styleName](f, door and "Door" or "Plain", door or 0, look == "Left" and "A" or nil)
		if door and walled then wallUp(L, f, nil, door) end
	end
	if door and not walled then -- the way through it
		local top = OPEN.Door.To
		L.hold(1, 0, a, POST - 2, top - 1, b)
		L.hold(1, top, a + 2, POST - 2, top, b - 2)
		for _, z in ipairs({ a - 1, b + 1 }) do
			if z >= 0 and z < nz then
				for y = 0, top - 1, 2 do L.stone("Frame", 1, y, z, POST - 2, min(y + 1, top - 1), z, { Inset = 0.14, Out = FRONT + BACK }) end
			end
		end
		L.stone("Frame", 1, top, a, POST - 2, top, a + 1, { Inset = 0.14, Out = DOWN + BACK })
		L.stone("Frame", 1, top, b - 1, POST - 2, top, b, { Inset = 0.14, Out = DOWN + FRONT })
		L.stone("Frame", 1, top + 1, a, POST - 2, top + 1, b, { Inset = 0.14, Out = DOWN })
	end
	filled(L, 1, POST - 2, 0, P.String, 0, nz - 1)
	L.Plan = { X = {}, Z = { 5 }, Rows = 7 }
	return L
end

-- over the passage and the posts, between the two faces: rows 13 to 15. list = the hatches (cells of the gate)
function CastleMasonry.GateTop(styleName: string, list)
	local L = new(styleName, "GateTop")
	local nx, nz = GATE.Cells[1], GATE.Cells[3] - 2
	L.away(0, P.Carry, -1, nx - 1, P.Walk, -1)
	L.away(0, P.Carry, nz, nx - 1, P.Walk, nz)
	L.away(0, P.String, 0, POST - 1, P.String, nz - 1)
	L.away(LAST + 1, P.String, 0, nx - 1, P.String, nz - 1)
	local own = {}
	for n, h in ipairs(list) do own[n] = { h[1], h[2] - 1 } end
	local function all() return true end
	for y = P.Carry, P.Band do for _, h in ipairs(own) do L.hold(h[1], y, h[2], h[1] + HATCH - 1, y, h[2] + HATCH - 1) end end
	Crown[styleName](Lay.Face(L, { N = nz, Look = "Left" }))
	Crown[styleName](Lay.Face(L, { N = nz, X = nx - 1, Look = "Right" }))
	holes(L, P.Walk, own, all, "FloorEdge", { Inset = 0.03, Out = UP, Shade = 1, Tint = 0 })
	for z = 0, nz - 1, 3 do -- heavy beams over the passage, boards between them
		for x = POST, LAST, 6 do L.stone("Beam", x, P.Carry, z, x + 5, P.Carry, z, { Inset = 0.03, Out = DOWN, Shade = 1 }) end
	end
	for x = POST, LAST, 2 do L.stone("Deck", x, P.Carry, 0, x + 1, P.Carry, nz - 1, { Inset = 0.3, Out = DOWN }) end
	filled(L, 1, nx - 2, P.Carry, P.Band, 0, nz - 1)
	walk(L, 1, nx - 2, 0, nz - 1, P.Walk)
	L.Plan = { X = { 6, 12, 18 }, Z = {}, Rows = 16 }
	return L
end

-- The grate in the passage: strip k (1 = the lowest) of 4, each three rows high (they slide up into the masonry, one behind the
-- other, when a player comes near)
CastleMasonry.Grates = 4
function CastleMasonry.Grate(styleName: string, k: number)
	local L = new(styleName, "Grate" .. k)
	local wide = LAST - POST + 1
	local y0 = 3 * (k - 1)
	local y1 = k == CastleMasonry.Grates and GATE.Ceiling - 1 or y0 + 2
	for y = y0 + 1, y1, 3 do
		for x = 0, wide - 1, 4 do L.stone("Grate", x, y, 0, x + 3, y, 0, { Inset = 0.14, Out = ALL, Shade = 1 }) end
	end
	for x = 1, wide - 2, 3 do
		if k > 1 then L.away(x, y0 - 1, 0, x, y0 - 1, 0) end
		if k < CastleMasonry.Grates then L.away(x, y1 + 1, 0, x, y1 + 1, 0) end
		for _, y in ipairs({ y0, y0 + 2, y1 }) do
			local point = y == 0
			L.stone(point and "GratePoint" or "Grate", x, y, 0, x, y, 0, { Inset = point and 0.2 or 0.14, Out = ALL, Shade = 2 })
		end
	end
	L.Plan = { X = {}, Z = {}, Rows = 16 }
	return L
end

-- a gable over the arch, on the battlements' line, 12 cubes wide, with the sign on it (its middle column twice as wide: the gate has an
-- even number of cubes), or without one a shield with a cross
function CastleMasonry.GateCrest(styleName: string, sign: string?)
	local L = new(styleName, "GateCrest")
	local wide = LAST - POST + 1
	local f = Lay.Face(L, { N = wide, Out = SIDEWAYS })
	local y0 = ROWS
	-- the outline: the cubes closed on both sides of every row
	local steps = sign and { 0, 0, 0, 0, 0, 0, 1, 3, 5 } or { 0, 0, 0, 1, 2, 3, 4, 5 }
	for k, c in ipairs(steps) do
		local next = steps[k + 1] or 6
		if next > c then f.both("Cap", c, next - 1, y0 + k - 1, y0 + k - 1, { Inset = 0, Out = ALL }) end
	end
	f.stone("Finial", 5, 6, y0 + #steps, y0 + #steps, { Inset = 0.2, Out = ALL })
	if sign then
		emblem(sign, true, function(mark, u0, u1, r0, r1)
			f.stone(mark and "ClothTrim" or "Cloth", 2 + u0, 2 + u1, y0 + 6 - r1, y0 + 6 - r0, { Inset = mark and 0.02 or 0.08, Out = SIDEWAYS, Shade = 1 })
		end)
	else
		for y = y0 + 1, y0 + 5 do
			local c = y == y0 + 1 and 5 or 4
			for u = c, wide - 1 - c do
				local gold = (y == y0 + 4) or (u == 5 or u == 6)
				f.stone(gold and "ClothTrim" or "Cloth", u, u, y, y, { Inset = 0.02, Out = SIDEWAYS, Shade = 1 })
			end
		end
	end
	for k, c in ipairs(steps) do
		f.stone("Merlon", c, wide - 1 - c, y0 + k - 1, y0 + k - 1, { Inset = 0.14, Out = ALL })
	end
	L.Plan = { X = { 6 }, Z = {}, Rows = 16 }
	L.Top = true
	return L
end

-- a flag on a pole, standing on the walk just inside a corner; it flies towards +x
function CastleMasonry.GateFlag(styleName: string, at: number)
	local L = new(styleName, "GateFlag")
	local y0, y1 = ROWS, ROWS + 12
	for y = y0, y1 - 1, 4 do L.stone("Pole", at, y, at, at, y + 3, at, { Inset = 0.2, Out = SIDEWAYS, Shade = 1 }) end
	L.stone("Finial", at, y1, at, at, y1, at, { Inset = 0.1, Out = ALL })
	for u = 0, 4 do -- the cloth hangs in a wave
		local sag = ({ 0, 0, 1, 1, 0 })[u + 1]
		local top = y1 - 1 - sag
		local x = at + 1 + u
		L.stone("Cloth", x, top - 1, at, x, top, at, { Inset = 0.24, Out = ALL, Shade = 1 + u // 2 % 2, Hang = true })
		L.stone("ClothTrim", x, top - 2, at, x, top - 2, at, { Inset = 0.24, Out = ALL, Shade = 1, Hang = true })
		if u ~= 4 then L.stone("Cloth", x, top - 4, at, x, top - 3, at, { Inset = 0.24, Out = ALL, Shade = 1 + u // 2 % 2, Hang = true }) end
	end
	L.Plan = { X = {}, Z = {}, Rows = 16 }
	L.Top = true
	return L
end

return CastleMasonry
