-- CastleFurniture: which furniture stands in a castle room and what it is made of (docs/design-review/castle/BUILD.md part D;
-- user, 2026-12-31: "and also add furniture and decorations and stuff inside, voxel"). Only maths, no Instances: the same
-- arguments give the same result on every machine. Numbers, colours and themes: Data.CastleFurniture. The pieces themselves:
-- the modules in Shared.Furniture (drawn on Furniture.Canvas). Tests: tools/castle/furniture_tests.luau.
--
--   CastleFurniture.Piece(id, style, tier) -> piece or nil, worked out once per look and kept (don't change it):
--     { Size = Vector3 (studs), Boxes = { { x, y, z, sx, sy, sz, Color3, neon? } }, Mount = "Floor" | "Wall" | "Ceiling",
--       Solid = { x, y, z, sx, sy, sz } or nil (a box players bump into), Sway = true or nil (hangs loose), Flat = true or nil
--       (a rug: walk over it), Look = the name of its baked meshes in ReplicatedStorage.CastleFurniture }
--     x, y, z = the middle of a box in studs from the middle of the side the piece is fixed by; its front is -Z, up is +Y.
--   CastleFurniture.Look(id, style, tier) -> that name: styles and tiers that look the same share one
--   CastleFurniture.Room(room, theme?, seed) -> { { Id, Style, Tier, CF, Side, Cells, Back?, On?, Soft? } }
--     room = what Util.CastleParts.Inside(shape, style, seed, ways) gives, with Style and Tier:
--       Size = Vector3, Wall, WallZ = how thick the walls are along X and Z, Floor = the slab on top, Ground = how high the floor you
--         walk on lies above the part's foot (0 when left out)
--       Shape = "Room" | "TowerSquare" | "TowerRound" | "Gate" (Room when left out)
--       sides: 1 = the front (-Z, the room's own door), 2 = right (+X), 3 = back (+Z), 4 = left (-X)
--       Openings = { [side] = { Doors = { { u, width, Walled = true? } }, Windows = { { u, width, From, To } } } }: u = its middle, from the
--         side's middle to the right as one sees it from inside; From, To = studs above the floor. Walled = walled up
--       Hatches = { { x, z, sx, sz } } (ladders up and holes down: free from the floor to the ceiling), Cross = { { x0, z0, x1, z1 } } = the
--         cross beams beside them, Beams = { Down, { from Z, to Z }, ... } = under the ceiling, all across the room
--       Round = true: sixteen flat sides round the middle, Wall deep; Flat = { [side] = true } = where one side is straight instead
--       Ends = { [side] = true } = open all over: a passage, with things along its two walls only and the middle free (players don't
--         bump into them: Soft); Keep = { { x0, y0, z0, x1, y1, z1 } } = nothing there; Hooks = { z } = where something can hang
--       Instead of Openings and Hatches, for a plain room: Open = { [side] = true }? = a door in the middle of those sides (the front
--         always has one), Hatch = true (the usual spot, Data.Keep.Hatch) or { x, z, sx, sz }; Window = { Width, From, To } in the
--         middle of the others (Data.Window when left out)
--       Pause = function() called now and then on the way: it may wait a frame, so that a room doesn't cost one frame everything
--     CF = the piece's place in the part's space (the middle of its solid box, front -Z). Side = the wall it stands against or
--       hangs on, nil = none. On = the piece a small thing stands on (it goes when that goes). Cells = { { x, y, z } }: the
--       room's cells (Data.CastleParts.Cube studs, 0 = left, bottom, front) it stands on, leans against or hangs from; cells the
--       room has no cube in don't count. Back = { CFrame, size }: a box in the wall behind it, where that isn't a straight one
--       (Util.CastleParts.Within finds the cubes in it).
--     A side that opens takes away only what stood in its way (and what must make room for that); the rest stays where it is.
--     theme nil = Theme(seed), "" = an empty room; one that doesn't suit the shape is changed for one that does (ThemeFor).
--   CastleFurniture.ThemeFor(shape, theme?, seed) -> the theme a part of that shape gets (Data.ThemesOf): a gate has its guard post, a tower
--     what fits into it; a special room's own theme always stays (Special, and AlsoOf: a workshop in the windmill)
--   CastleFurniture.Theme(seed, neighbours?) -> the id of a theme that none of the neighbours ({ theme ids }) has
--   CastleFurniture.Looks() -> every look a room can ask for (the bake script's list)
--   CastleFurniture.Ids(), .Themes(all?) -> sorted lists (Themes: without the special rooms' own unless all)
local Shared = script.Parent.Parent
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleFurniture"))
local Parts = require(Shared:WaitForChild("Data"):WaitForChild("CastleParts"))
local Folder = Shared:WaitForChild("Furniture")
local Canvas = require(Folder:WaitForChild("Canvas"))

local CastleFurniture = {}

local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local CUBE = Data.Cube
local EPS = 1e-4

local defs, ids = {}, {} -- [id] = what its module says; the ids, sorted
for _, group in ipairs(Data.Groups) do
	for id, def in pairs(require(Folder:WaitForChild(group))) do
		assert(not defs[id], "two pieces called " .. id)
		defs[id] = def
		def.Group = group
		table.insert(ids, id)
	end
end
table.sort(ids)

---------------------------------------------------------------- random numbers that are the same everywhere
local function times(a: number, b: number): number -- a * b, the lowest 32 bits
	return ((a // 65536 * b) % 65536 * 65536 + a % 65536 * b) % 4294967296
end
local function stir(h: number, n: number): number -- one more number into the pot
	h = times(bit32.bxor(h, n % 4294967296), 2246822507)
	h = times(bit32.bxor(h, h // 8192), 3266489909)
	return bit32.bxor(h, h // 65536)
end
local function word(text: string): number
	local h = 17
	for i = 1, #text do h = (h * 131 + string.byte(text, i)) % 4294967296 end
	return h
end
local function hash(...): number
	local h = 17
	for _, part in ipairs({ ... }) do h = stir(h, type(part) == "number" and part or word(part)) end
	return h
end
local function part(h: number): number return h / 4294967296 end -- 0 to 1
local function unit(...): number return part(hash(...)) end
local function whole(seed): number
	local n = tonumber(seed) or 0
	return (n == n and abs(n) < 1e15) and floor(n) % 4294967296 or 0
end

---------------------------------------------------------------- colours
local function tierOf(tier): number -- 1 to 10
	if type(tier) == "number" then return min(10, max(1, floor(tier))) end
	return table.find(Data.Tiers, tier) or 1
end
local function rankOf(tier): number return Data.RankOf[tierOf(tier)] end
local function kitOf(style): string -- (a stonework of its own has what the material it is like has)
	local own = style and Parts.Styles[style]
	return Data.KitOf[own and own.Like or style] or Data.DefaultKit
end

local function shade(c, step: number)
	if step == 0 then return c end
	local k = min(1, abs(step) * Data.Shade)
	local to = step > 0 and Data.Light or Data.Dark
	return Color3.new(c.R + (to.R - c.R) * k, c.G + (to.G - c.G) * k, c.B + (to.B - c.B) * k)
end

-- a colour name -> Color3, glows?, follows the style?, follows the rank?
local function colorOf(name: string, kit: string, rank: number)
	local base, sign, n = string.match(name, "^(%a+%d*)([%+%-])(%d)$")
	base = base or name
	local step = sign and tonumber(n) * (sign == "-" and -1 or 1) or 0
	local own = Data.Kits[kit][base]
	if own then
		if type(own) == "table" then return shade(own[rank], step), Data.Neon[base], true, true end
		return shade(own, step), Data.Neon[base], true, false
	end
	local byRank = Data.ByRank[base]
	if byRank then return shade(byRank[rank], step), Data.Neon[base], false, true end
	return shade(Data.Colors[base] or error("no colour called " .. name), step), Data.Neon[base], false, false
end

---------------------------------------------------------------- one piece
local pieces, lookOf = {}, {}

local function make(id: string, kit: string, rank: number)
	local def = defs[id]
	local v = Canvas.new(def.Size, rank)
	def.Draw(v)
	local W, H, D = v.W, v.H, v.D
	local thick = def.Flat and Data.RugStep or CUBE -- a rug's cubes are this low
	local boxes, usesKit, usesRank = {}, false, v.usedRank
	for _, b in ipairs(Canvas.merge(v, def.Mount)) do
		local color, neon, byKit, byRank = colorOf(b[7], kit, rank)
		usesKit, usesRank = usesKit or byKit, usesRank or byRank
		local x = (W / 2 - b[1] - b[4] / 2) * CUBE -- the canvas is seen from the front: its left is +X
		local y = (b[2] + b[5] / 2) * thick
		local z = (b[3] + b[6] / 2 - D / 2) * CUBE
		if def.Mount == "Wall" then
			y, z = y - H * CUBE / 2, z - D * CUBE / 2
		elseif def.Mount == "Ceiling" then
			y -= H * CUBE
		end
		boxes[#boxes + 1] = { x, y, z, b[4] * CUBE, b[5] * thick, b[6] * CUBE, color, neon }
	end
	local solid
	if def.Solid then
		local s = def.Solid == true and { 0, 0, 0, W, H, D } or def.Solid
		solid = { (W / 2 - s[1] - s[4] / 2) * CUBE, (s[2] + s[5] / 2) * CUBE, (s[3] + s[6] / 2 - D / 2) * CUBE,
			s[4] * CUBE, s[5] * CUBE, s[6] * CUBE }
	end
	return {
		Id = id, Size = Vector3.new(W * CUBE, H * thick, D * CUBE), Boxes = boxes, Mount = def.Mount, Solid = solid,
		Sway = def.Sway, Flat = def.Flat, Outside = v.outside,
		Look = id .. (usesKit and "_" .. kit or "") .. (usesRank and "_" .. rank or ""),
	}
end

function CastleFurniture.Piece(id: string, style: string?, tier: any)
	if not defs[id] then return nil end
	local kit, rank = kitOf(style), rankOf(tier)
	local key = id .. "|" .. kit .. "|" .. rank
	local piece = pieces[key]
	if not piece then
		piece = make(id, kit, rank)
		-- (another style or tier may have given the very same look: share it)
		piece = lookOf[piece.Look] or piece
		lookOf[piece.Look], pieces[key] = piece, piece
	end
	return piece
end

function CastleFurniture.Look(id: string, style: string?, tier: any): string?
	local piece = CastleFurniture.Piece(id, style, tier)
	return piece and piece.Look
end

local STYLES = {}
for style in pairs(Data.KitOf) do table.insert(STYLES, style) end
table.sort(STYLES)

-- Every look a room can ask for: { { Look, Id, Style, Tier } }, sorted (what the bake script makes)
function CastleFurniture.Looks(): { any }
	local tiers = {} -- [id] = { [rank] = a tier of it }
	local function note(list)
		for _, e in ipairs(list or {}) do
			local own, from, to = e, 1, 10
			if type(e) == "table" then own, from, to = e[1], e[2] or 1, e[3] or 10 end
			for tier = from, to do
				tiers[own] = tiers[own] or {}
				tiers[own][rankOf(tier)] = tiers[own][rankOf(tier)] or tier
			end
		end
	end
	for _, T in pairs(Data.Themes) do
		for _, list in pairs({ T.Hero, T.Key, T.Fill, T.Wall, T.Ceiling, T.Rug, T.Top or {} }) do note(list) end
	end
	for _, list in pairs(Data.Shared) do note(list) end
	local list, have = {}, {}
	for _, id in ipairs(ids) do
		for rank = 1, 3 do
			local tier = tiers[id] and tiers[id][rank]
			for _, style in ipairs(tier and STYLES or {}) do
				local look = CastleFurniture.Look(id, style, tier)
				if not have[look] then
					have[look] = true
					table.insert(list, { Look = look, Id = id, Style = style, Tier = tier })
				end
			end
		end
	end
	return list
end

function CastleFurniture.Ids(): { string } return table.clone(ids) end
function CastleFurniture.Def(id: string) return defs[id] end

---------------------------------------------------------------- themes
function CastleFurniture.Themes(all: boolean?): { string }
	local list = {}
	for id, theme in pairs(Data.Themes) do
		if all or not theme.Special and not theme.Of then table.insert(list, id) end
	end
	table.sort(list)
	return list
end

function CastleFurniture.Theme(seed: any, neighbours: { [any]: string }?): string
	local taken = {}
	for _, id in pairs(neighbours or {}) do taken[id] = true end
	local list = CastleFurniture.Themes()
	local free = {}
	for _, id in ipairs(list) do
		if not taken[id] then table.insert(free, id) end
	end
	if #free == 0 then free = list end
	return free[1 + floor(unit("theme", whole(seed)) * #free)]
end

-- What a part of that shape becomes: rooms are as they were asked for; a gate and the towers have a list of their own, for what fits
-- in there. A special room's theme always stays
function CastleFurniture.ThemeFor(shape: string?, theme: string?, seed: any): string
	local list = Data.ThemesOf[shape or "Room"]
	if theme == "" or not list then return theme or CastleFurniture.Theme(seed) end
	if theme and (table.find(list, theme) or table.find(Data.AlsoOf[shape] or {}, theme) or Data.Themes[theme] and Data.Themes[theme].Special) then return theme end
	return list[1 + floor(unit("theme", shape, whole(seed)) * #list)]
end

---------------------------------------------------------------- a room
-- The four walls as seen from inside: Right = the way a piece's own +X runs along it, In = into the room (a piece's front)
local SIDES = {
	{ Right = { -1, 0 }, In = { 0, 1 }, Turn = { -1, 0, 0, -1 } },
	{ Right = { 0, -1 }, In = { -1, 0 }, Turn = { 0, 1, -1, 0 } },
	{ Right = { 1, 0 }, In = { 0, -1 }, Turn = { 1, 0, 0, 1 } },
	{ Right = { 0, 1 }, In = { 1, 0 }, Turn = { 0, -1, 1, 0 } },
}
local function frame(x, y, z, side) -- quarter turns written out: no rounding
	local t = SIDES[side].Turn
	return CFrame.new(x, y, z, t[1], 0, t[2], 0, 1, 0, t[3], 0, t[4])
end

-- boxes in the part's space: { x0, y0, z0, x1, y1, z1 }
local function meets(a, b, gap: number): boolean
	return a[1] < b[4] + gap - EPS and b[1] < a[4] + gap - EPS and a[2] < b[5] + gap - EPS and b[2] < a[5] + gap - EPS
		and a[3] < b[6] + gap - EPS and b[3] < a[6] + gap - EPS
end

---------------------------------------------------------------- things that stand at an angle (a round tower)
-- What a box covers of the floor: { x, z, half its width, half its depth, the way its width runs (x, z) }
local function rectOf(b) return { (b[1] + b[4]) / 2, (b[3] + b[6]) / 2, (b[4] - b[1]) / 2, (b[6] - b[3]) / 2, 1, 0 } end
local function covers(a, b, gap: number): boolean -- two of them, at any angle
	local dx, dz = b[1] - a[1], b[2] - a[2]
	for k = 1, 4 do
		local r = k <= 2 and a or b
		local x, z = r[5], r[6]
		if k % 2 == 0 then x, z = -z, x end
		local ra = a[3] * abs(a[5] * x + a[6] * z) + a[4] * abs(a[5] * z - a[6] * x)
		local rb = b[3] * abs(b[5] * x + b[6] * z) + b[4] * abs(b[5] * z - b[6] * x)
		if abs(dx * x + dz * z) >= ra + rb + gap - EPS then return false end
	end
	return true
end
-- the same for two boxes, Rect = nil for one that stands straight
local function touch(a, rectA, b, rectB, gap: number): boolean
	if not meets(a, b, gap) then return false end
	return not (rectA or rectB) or covers(rectA or rectOf(a), rectB or rectOf(b), gap)
end
local function boxRound(r, y0, y1) -- the straight box round one
	local hx, hz = r[3] * abs(r[5]) + r[4] * abs(r[6]), r[3] * abs(r[6]) + r[4] * abs(r[5])
	return { r[1] - hx, y0, r[2] - hz, r[1] + hx, y1, r[2] + hz }
end
local EIGHTH = math.pi / 8 -- between two of its sixteen sides
-- a frame against the wall in the direction `angle` (0 = the front, then towards the right), its front to the middle
local function angled(x, y, z, angle)
	local quarter = angle / (math.pi / 2)
	if abs(quarter - floor(quarter + 0.5)) < 1e-6 then return frame(x, y, z, floor(quarter + 0.5) % 4 + 1) end
	local c, n = math.cos(angle), math.sin(angle)
	return CFrame.new(x, y, z, -c, 0, n, 0, 1, 0, -n, 0, -c)
end
-- how far from the middle the back of something w wide can be in that direction, inside sixteen sides R.Radius away
local function reachOf(R, angle: number, w: number): number
	local r = math.huge
	for j = 0, 15 do
		local off = angle - j * EIGHTH
		local c = math.cos(off)
		if c > 0.3 then r = min(r, (R.Radius - w / 2 * abs(math.sin(off))) / c) end
	end
	return r
end
local function withinRound(R, b): boolean -- the corners of a straight box
	for j = 0, 15 do
		local x, z = math.sin(j * EIGHTH), -math.cos(j * EIGHTH)
		if (x > 0 and b[4] or b[1]) * x + (z > 0 and b[6] or b[3]) * z > R.Radius + EPS then return false end
	end
	return true
end

-- the box on side s: u along the wall (its middle), w wide, from n0 to n1 into the room, y0 to y1
local function onSide(R, s, u, w, n0, n1, y0, y1)
	local S = SIDES[s]
	local wall = (s == 1 or s == 3) and R.HalfZ or R.HalfX
	local ax, az = S.Right[1] * (u - w / 2) + S.In[1] * (n0 - wall), S.Right[2] * (u - w / 2) + S.In[2] * (n0 - wall)
	local bx, bz = S.Right[1] * (u + w / 2) + S.In[1] * (n1 - wall), S.Right[2] * (u + w / 2) + S.In[2] * (n1 - wall)
	return { min(ax, bx), y0, min(az, bz), max(ax, bx), y1, max(az, bz) }
end

---------------------------------------------------------------- the ways through it
-- { Doors, Walled = { [side] = { { u, width } } }, Windows = { [side] = { { u, width, From, To } } }, Hatches, Cross, Flat }. open: a door in the
-- middle of those sides and of the front, a window in the middle of the others
local function plainWays(room, open)
	local K, win = Data.Keep, room.Window or Data.Window
	local W = { Doors = {}, Walled = {}, Windows = {}, Hatches = {}, Cross = {}, Flat = {} }
	for s = 1, 4 do
		W.Doors[s], W.Walled[s], W.Windows[s] = {}, {}, {}
		if room.Ends then continue end
		if open[s] or K.AllSides or s == 1 and K.Front then
			W.Doors[s][1], W.Flat[s] = { 0, K.Width }, true
		elseif s ~= 1 then
			W.Windows[s][1] = { 0, win.Width, win.From, win.To }
		end
	end
	return W
end
local function waysOf(room, R)
	local K = Data.Keep
	if room.Openings then
		local W = { Doors = {}, Walled = {}, Windows = {}, Hatches = room.Hatches or {}, Cross = room.Cross or {}, Flat = room.Flat or {} }
		for s = 1, 4 do
			local o = room.Openings[s] or { Doors = {}, Windows = {} }
			W.Doors[s], W.Walled[s], W.Windows[s] = {}, {}, o.Windows
			for _, e in ipairs(o.Doors) do table.insert(e.Walled and W.Walled[s] or W.Doors[s], e) end
		end
		return W
	end
	local W = plainWays(room, room.Open or {})
	local hatch = room.Hatch
	if hatch then
		local x, z, sx, sz
		if type(hatch) == "table" then
			x, z, sx, sz = hatch[1], hatch[2], hatch[3] or K.Hatch.Size, hatch[4] or hatch[3] or K.Hatch.Size
		else
			sx, sz = min(K.Hatch.Size, R.HalfX * 2), min(K.Hatch.Size, R.HalfZ * 2)
			x, z = K.Hatch.X * (R.HalfX - sx / 2), K.Hatch.Z * (R.HalfZ - sz / 2)
		end
		W.Hatches[1] = { x, z, sx, sz }
		if room.Beams and #room.Beams > 0 then -- the short beam along the hole in the ceiling, on the side of the room's middle
			local side = x < 0 and x + sx / 2 or x - sx / 2 - K.Hatch.Beam
			W.Cross[1] = { side, z - sz / 2 - K.Hatch.Beam, side + K.Hatch.Beam, z + sz / 2 }
		end
	end
	return W
end
local function sameWays(a, b): boolean
	if #a.Hatches > 0 or #b.Hatches > 0 then return false end
	for s = 1, 4 do
		if (a.Flat[s] or false) ~= (b.Flat[s] or false) then return false end
		for _, kind in ipairs({ "Doors", "Walled", "Windows" }) do
			if #a[kind][s] ~= #b[kind][s] then return false end
			for k, e in ipairs(a[kind][s]) do
				for n = 1, 4 do if e[n] ~= b[kind][s][k][n] then return false end end
			end
		end
	end
	return true
end

-- a doorway's middle in the part's space, along x (sides 1 and 3) or z
local function across(s: number, u: number): number return s <= 2 and -u or u end

-- Where the ways meet: in the middle, unless another place makes them shorter
local function hubOf(R, W): (number, number)
	local xs, zs = { 0 }, { 0 }
	for s = 1, 4 do
		for _, d in ipairs(W.Doors[s]) do table.insert((s == 1 or s == 3) and xs or zs, across(s, d[1])) end
	end
	if R.HalfX < Data.Keep.Small then -- (a small room: a little nearer to the doors leaves more for what stands behind)
		for _, list in ipairs({ xs, zs }) do for _, v in ipairs({ -0.75, 0.75 }) do table.insert(list, v) end end
	end
	local best, bx, bz = math.huge, 0, 0
	for _, x in ipairs(xs) do
		for _, z in ipairs(zs) do
			local cost = (abs(x) + abs(z)) * 0.01
			for s = 1, 4 do
				for _, d in ipairs(W.Doors[s]) do
					local at = across(s, d[1])
					if s == 1 or s == 3 then cost += abs(at - x) + R.HalfZ + (s == 1 and z or -z) else cost += abs(at - z) + R.HalfX + (s == 4 and x or -x) end
				end
			end
			for _, h in ipairs(W.Hatches) do cost += abs(h[1] - x) + abs(h[2] - z) end
			if cost < best - EPS then best, bx, bz = cost, x, z end
		end
	end
	return bx, bz
end

-- What must stay free: in front of every doorway, the hatches, and a way that joins them
-- (around = the ways round something in the middle, instead of the ones that meet there)
local function keepFree(R, W, around)
	local K = Data.Keep
	local free = {}
	local y0, y1, y2 = R.Bottom, min(R.Top, R.Bottom + K.Height), min(R.Top, R.Bottom + K.WayHeight)
	local half = K.Way / 2
	R.Ways, R.Holes = W, {}
	local hx, hz = hubOf(R, W)
	for s = 1, 4 do
		for _, d in ipairs(W.Doors[s]) do
			local u, wide = d[1], d[2]
			table.insert(free, onSide(R, s, u, wide, 0, K.Depth, y0, y1))
			table.insert(free, onSide(R, s, u, wide, 0, K.Reveal, y0, min(R.Top, R.Bottom + K.Hole)))
			if not around and not R.Passage then -- straight in, then along to where the ways meet
				local at = across(s, u)
				if s == 1 or s == 3 then
					local z0, z1 = s == 1 and -R.HalfZ or hz - half, s == 1 and hz + half or R.HalfZ
					table.insert(free, { at - half, y0, z0, at + half, y2, z1 })
					if abs(at - hx) > EPS then table.insert(free, { min(at, hx) - half, y0, hz - half, max(at, hx) + half, y2, hz + half }) end
				else
					local x0, x1 = s == 4 and -R.HalfX or hx - half, s == 4 and hx + half or R.HalfX
					table.insert(free, { x0, y0, at - half, x1, y2, at + half })
					if abs(at - hz) > EPS then table.insert(free, { hx - half, y0, min(at, hz) - half, hx + half, y2, max(at, hz) + half }) end
				end
			end
		end
	end
	if R.Passage then
		table.insert(free, { -K.Passage / 2, y0, -R.HalfZ, K.Passage / 2, y2, R.HalfZ })
	elseif not around then
		table.insert(free, { hx - half, y0, hz - half, hx + half, y2, hz + half })
	end
	for _, way in ipairs(around or {}) do table.insert(free, way) end
	for _, box in ipairs(R.Keep) do
		table.insert(free, box)
		table.insert(R.Holes, box)
	end
	for _, h in ipairs(W.Hatches) do
		local x, z = h[1], h[2]
		local box = { x - h[3] / 2, R.Bottom, z - h[4] / 2, x + h[3] / 2, R.Top, z + h[4] / 2 }
		table.insert(free, box)
		table.insert(R.Holes, box)
		-- from under the hatch straight to the line the ways meet on, then along it
		if not around and not R.Passage then
			table.insert(free, { min(x, hx) - half, y0, z - half, max(x, hx) + half, y2, z + half })
			table.insert(free, { hx - half, y0, min(z, hz) - half, hx + half, y2, max(z, hz) + half })
		end
	end
	for _, c in ipairs(W.Cross) do table.insert(free, { c[1], R.Under, c[2], c[3], R.Top, c[4] }) end
	return free
end

-- the part's cells a box touches: those right under it, behind it or over it
local function cellsOf(R, x0, y0, z0, x1, y1, z1, list)
	local C = Parts.Cube
	local function range(a, b, size)
		local n = floor(size / C + 0.5)
		return min(n - 1, max(0, floor((a + size / 2) / C + EPS))), max(0, min(n - 1, floor((b + size / 2) / C - EPS)))
	end
	local ax, bx = range(x0, x1, R.Size.X)
	local ay, by = range(y0, y1, R.Size.Y)
	local az, bz = range(z0, z1, R.Size.Z)
	for y = ay, by do
		for z = az, bz do
			for x = ax, bx do table.insert(list, { x, y, z }) end
		end
	end
	return list
end

local THIN = 0.01 -- studs into the cells

-- where a rug is tried: { x, z, turn, number, how far off }, the nearest to the middle first
local NEAR = {}
do
	local L = Data.Layout
	for turn = 1, 2 do
		for i = -L.RugTries, L.RugTries do
			for k = -L.RugTries, L.RugTries do table.insert(NEAR, { i * L.RugStep, k * L.RugStep, turn, #NEAR }) end
		end
	end
	for _, at in ipairs(NEAR) do at[5] = abs(at[1]) + abs(at[2]) + (at[3] == 2 and L.RugTurn or 0) end -- how far off
	table.sort(NEAR, function(a, b)
		if a[5] ~= b[5] then return a[5] < b[5] end
		return a[4] < b[4]
	end)
end

local function sorted(list, tier: number, ...) -- the entries this tier may have, in an order of their own for this seed
	local out = {}
	for _, e in ipairs(list or {}) do
		local id, from, to = e, 1, 10
		if type(e) == "table" then id, from, to = e[1], e[2] or 1, e[3] or 10 end
		if tier >= from and tier <= to and defs[id] then
			table.insert(out, { Id = id, Key = unit(id, ...) })
		end
	end
	table.sort(out, function(a, b)
		if a.Key ~= b.Key then return a.Key < b.Key end
		return a.Id < b.Id
	end)
	return out
end

function CastleFurniture.Room(room, theme: string?, seed: any)
	local result = {}
	seed = whole(seed)
	if theme == "" then return result end
	local themeId = CastleFurniture.ThemeFor(room.Shape, theme, seed)
	local T = Data.Themes[themeId]
	if not T then return result end
	local size, tier = room.Size, tierOf(room.Tier)
	local R = {
		Size = size, Keep = room.Keep or {}, Passage = room.Ends ~= nil, Ends = room.Ends or {},
		HalfX = size.X / 2 - room.Wall, HalfZ = size.Z / 2 - (room.WallZ or room.Wall),
		Bottom = -size.Y / 2 + (room.Ground or 0), Top = size.Y / 2 - room.Floor,
	}
	R.Radius = room.Round and R.HalfX or nil
	if R.HalfX < 1 or R.HalfZ < 1 or R.Top - R.Bottom < 2 then return result end
	local beams = {}
	R.Under = R.Top - Data.Layout.HeadGap -- how high what stands on the floor may reach
	for n, b in ipairs(room.Beams or {}) do beams[n] = { -R.HalfX, R.Top - room.Beams.Down, b[1], R.HalfX, R.Top, b[2] } end
	if #beams > 0 then R.Under = R.Top - room.Beams.Down end
	local first, ways = plainWays(room, {}), waysOf(room, R)
	local free = keepFree(R, first, nil)
	local tall = R.Under - R.Bottom
	local L = Data.Layout
	local placed, boxesLeft, piecesLeft = {}, Data.Limits.Boxes, Data.Limits.Pieces
	local pause = room.Pause or function() end
	local used = {}

	local function clear(box, gap, flat, rect) -- free of the ways and of what stands there already (rect: it stands at an angle)
		if box[1] < -R.HalfX - EPS or box[4] > R.HalfX + EPS or box[3] < -R.HalfZ - EPS or box[6] > R.HalfZ + EPS
			or box[2] < R.Bottom - EPS or box[5] > R.Top + EPS then return false end
		if not flat then
			for _, k in ipairs(free) do
				if touch(box, rect, k, nil, 0) then return false end
			end
		else
			for _, k in ipairs(R.Holes) do
				if meets(box, k, 0) then return false end
			end
		end
		if R.Radius and not rect and not withinRound(R, box) then return false end
		for _, p in ipairs(placed) do
			if not flat and p.Kind ~= "Rug" and touch(box, rect, p.Box, p.Rect, gap) then return false end -- (a rug lies under what stands on it)
		end
		return true
	end
	-- everything in the way of a piece d deep against side s, as { from, to (along the wall), bottom, top }, gap added
	local function before(s, d, gap)
		local S, list = SIDES[s], {}
		local wall = (s == 1 or s == 3) and R.HalfZ or R.HalfX
		local along, into = S.Right[1] ~= 0 and 1 or 3, S.In[1] ~= 0 and 1 or 3
		local sign, inward = S.Right[1] + S.Right[2], S.In[1] + S.In[2]
		local function look(box, g)
			local n0 = wall + (inward > 0 and box[into] or -box[into + 3])
			if n0 >= d + g - EPS then return end
			local u0, u1 = box[along], box[along + 3]
			if sign < 0 then u0, u1 = -u1, -u0 end
			list[#list + 1] = { u0 - g + EPS, u1 + g - EPS, box[2] - g + EPS, box[5] + g - EPS }
		end
		for _, k in ipairs(free) do look(k, 0) end
		for _, k in ipairs(beams) do look(k, 0) end
		for _, p in ipairs(placed) do
			if p.Kind ~= "Rug" then look(p.Box, gap) end
		end
		return list
	end
	local function add(p)
		boxesLeft -= #p.Piece.Boxes
		piecesLeft -= 1
		used[p.Id] = true
		table.insert(placed, p)
	end
	local function put(id, piece, box, cf, side, cells, kind, host, spot)
		local p = { Id = id, Box = box, Side = side, Piece = piece, Def = defs[id], CF = cf, Cells = cells, Kind = kind, Host = host, Spot = spot }
		add(p)
		return p
	end
	local function get(id) -- the piece, if there is still room for it in the budget
		if piecesLeft <= 0 then return nil end
		pause()
		local piece = CastleFurniture.Piece(id, room.Style, room.Tier)
		return #piece.Boxes <= boxesLeft and piece or nil
	end

	-- how much of a window's height a box w wide, y0 to y1, at u would hide: 0 to 1
	local function hides(side, u, w, y0, y1): number
		local most = 0
		for _, win in ipairs(R.Ways.Windows[side]) do
			if abs(u - win[1]) < (w + win[2]) / 2 - EPS then
				most = max(most, (min(y1 - R.Bottom, win[4]) - max(y0 - R.Bottom, win[3]) - EPS) / (win[4] - win[3]))
			end
		end
		return most
	end
	local function onWalled(side, u, w, y0): boolean -- before a doorway that was walled up (it lies back in the wall)
		for _, d in ipairs(R.Ways.Walled[side]) do
			if abs(u - d[1]) < (w + d[2]) / 2 - EPS and y0 < R.Bottom + Data.Keep.Hole - EPS then return true end
		end
		return false
	end
	-- the middles of what a piece hangs in front of (Def.Window: curtains) or over (Def.Over: a window, a doorway; nothing there: the
	-- middle of the wall)
	local function middles(side, def): { number }
		local us = {}
		for _, win in ipairs(R.Ways.Windows[side]) do us[#us + 1] = win[1] end
		if not def.Window then
			for _, d in ipairs(R.Ways.Doors[side]) do us[#us + 1] = d[1] end
			for _, d in ipairs(R.Ways.Walled[side]) do us[#us + 1] = d[1] end
			if #us == 0 then us[1] = 0 end
		end
		return us
	end

	-- how what stands or hangs on side s already lies along it: { from, to, on the floor? }
	local function along(s)
		local list, axis = {}, (s == 1 or s == 3) and 1 or 3
		local sign = SIDES[s].Right[1] + SIDES[s].Right[2]
		for _, p in ipairs(placed) do
			if p.Side == s and p.Kind ~= "Top" then
				local u0, u1 = p.Box[axis], p.Box[axis + 3]
				if sign < 0 then u0, u1 = -u1, -u0 end
				list[#list + 1] = { u0, u1, p.Def.Mount == "Floor" }
			end
		end
		return list
	end

	-- what this piece belongs with (Data.Themes Sets) and stands here already
	local function fellows(id)
		local list = {}
		for _, set in ipairs(T.Sets or {}) do
			if table.find(set, id) then
				for _, p in ipairs(placed) do
					if p.Id ~= id and p.Kind ~= "Top" and p.Kind ~= "Island" and (table.find(set, p.Id) or p.Kind == "Hero" and table.find(set, "Hero")) then table.insert(list, p) end
				end
			end
		end
		return list
	end

	------------------------------------------------ along a round wall: sixteen flat sides, some of them one straight one instead
	local function lost(j: number): boolean -- the wall j sixteenths round (from the front to the right) is part of a straight side
		for s = 1, 4 do
			if R.Ways.Flat[s] and abs((j - (s - 1) * 4 + 8) % 16 - 8) < 1.6 then return true end
		end
		return false
	end
	-- where something w wide can stand or (flush: right against a wall, in the middle of one of the sixteen) hang:
	-- { angle, how far from the middle its back is, moved along by, side, number }. (The stones meet a little inside the sixteen corners.)
	local function places(w: number, flush: boolean)
		local list = {}
		for k = 0, 31 do
			local j = k / 2
			if not lost(j) and (not flush or k % 2 == 0 and w <= 2 * R.Radius * math.tan(EIGHTH / 2) + 0.05) then
				list[#list + 1] = { j * EIGHTH, (flush and R.Radius or reachOf(R, j * EIGHTH, w)) - 0.05, 0, floor(j / 4 + 0.5) % 4 + 1, k }
			end
		end
		for s = 1, 4 do
			local reach = (Data.Keep.Flat - w) / 2
			if R.Ways.Flat[s] and reach >= 0 then
				local n = floor(reach * 2 / L.Step + EPS) + 1
				for i = 0, n do
					list[#list + 1] = { (s - 1) * math.pi / 2, R.Radius, i == n and 0 or -reach + i * L.Step, s, 100 * s + i }
				end
			end
		end
		return list
	end
	local function rectAt(at, w: number, d: number) -- d deep, its back there
		local c, n = math.cos(at[1]), math.sin(at[1])
		return { n * (at[2] - d / 2) - c * at[3], -c * (at[2] - d / 2) - n * at[3], w / 2, d / 2, -c, -n }
	end
	local function hidesRound(at, w: number, y0: number, y1: number): number
		local most = 0
		for s = 1, 4 do
			local off = at[1] - (s - 1) * math.pi / 2
			if math.cos(off) > 0.3 then
				for _, win in ipairs(R.Ways.Windows[s]) do
					if abs(at[2] * math.sin(off)) < (w * math.cos(off) + win[2]) / 2 - EPS then
						most = max(most, (min(y1 - R.Bottom, win[4]) - max(y0 - R.Bottom, win[3]) - EPS) / (win[4] - win[3]))
					end
				end
			end
		end
		return most
	end
	local function freeRound(box, rect, gap: number): boolean
		if not clear(box, gap, false, rect) then return false end
		for _, b in ipairs(beams) do
			if touch(box, rect, b, nil, 0) then return false end
		end
		return true
	end
	-- it stands or hangs there: y = its foot, or its middle when it hangs
	local function putRound(id, piece, at, y: number, kind: string)
		local w, h, d = piece.Size.X, piece.Size.Y, piece.Size.Z
		local hangs = piece.Mount == "Wall"
		local rect = rectAt(at, w, d)
		local y0 = hangs and y - h / 2 or y
		local box = boxRound(rect, y0, y0 + h)
		local cells = {}
		if not hangs then -- the floor under it
			for _, c in ipairs(cellsOf(R, box[1], R.Bottom - THIN, box[3], box[4], R.Bottom, box[6], {})) do
				local x, z = (c[1] + 0.5) * Parts.Cube - size.X / 2, (c[3] + 0.5) * Parts.Cube - size.Z / 2
				if covers({ x, z, 0, 0, 1, 0 }, rect, 0) then cells[#cells + 1] = c end
			end
		end
		local c, n = math.cos(at[1]), math.sin(at[1])
		local x, z = n * at[2] - c * at[3], -c * at[2] - n * at[3]
		local cf = hangs and angled(x, y, z, at[1]) or angled(rect[1], y, rect[2], at[1])
		local p = put(id, piece, box, cf, at[4], cells, kind)
		p.Rect, p.At, p.U = rect, at, at[3]
		p.Back = { angled(n * (R.Radius + 0.75) - c * at[3], y0 + h / 2, -c * (R.Radius + 0.75) - n * at[3], at[1]), Vector3.new(w, h, 1.5) }
		return p
	end
	local function standRound(id, hero): boolean
		local piece = get(id)
		if not piece or piece.Size.Y > tall + EPS then return false end
		local w, h, d = piece.Size.X, piece.Size.Y, piece.Size.Z
		local best, bestScore = nil, -math.huge
		local own, with = hash(seed, themeId, id), fellows(id)
		for n, at in ipairs(places(w, false)) do
			if n % 8 == 0 then pause() end
			local rect = rectAt(at, w, d)
			local box = boxRound(rect, R.Bottom, R.Bottom + h)
			if freeRound(box, rect, L.Gap) then
				local luck = stir(own, at[5])
				local score = part(luck) * L.SideLuck + L.Side[at[4]]
				if hero then score += (at[5] % 8 == 0 and L.HeroMiddle or 0) + (at[4] == 3 and L.HeroBack or 0) end
				if at[5] % 2 == 0 then score += L.Prefer / 2 end
				if not defs[id].Cover then score -= L.HideWindow * min(1, hidesRound(at, w, R.Bottom, R.Bottom + h) * 1.5) end
				local near = 0
				for _, p in ipairs(with) do
					if touch(box, rect, p.Box, p.Rect, L.SetGap) then near = L.Together end
				end
				score += near
				for _, p in ipairs(near == 0 and placed or {}) do
					if p.Def.Mount == "Floor" and p.Kind ~= "Rug" and p.Kind ~= "Top" and touch(box, rect, p.Box, p.Rect, L.Beside) then score -= L.Crowd end
				end
				if score > bestScore then best, bestScore = at, score end
			end
		end
		if best then putRound(id, piece, best, R.Bottom, hero and "Hero" or "Floor") end
		return best ~= nil
	end
	local function hangRound(id, ys): boolean
		local piece = get(id)
		local def = defs[id]
		local w, h, d = piece.Size.X, piece.Size.Y, piece.Size.Z
		local best, bestY, bestScore = nil, nil, -math.huge
		local own = hash(seed, themeId, id)
		for n, at in ipairs(def.Window and {} or places(w, true)) do
			if n % 8 == 0 then pause() end
			local s, straight = at[4], R.Ways.Flat[at[4]] and at[5] >= 100
			if def.Over and not (straight and table.find(middles(s, def), at[3])) then continue end
			local rect = rectAt(at, w, d)
			for k, y in ipairs(ys) do
				local y0, y1 = y - h / 2, y + h / 2
				local box = boxRound(rect, y0, y1)
				if y0 >= R.Bottom and hidesRound(at, w, y0, y1) <= 0 and not (straight and onWalled(s, at[3], w, y0)) and freeRound(box, rect, L.HangGap) then
					local score = part(stir(own, at[5])) * L.SideLuck + L.Side[s] - k * L.HangOff
					for _, p in ipairs(placed) do
						if p.At and p.Kind ~= "Top" then
							local off = abs((p.At[1] - at[1] + math.pi) % (2 * math.pi) - math.pi)
							if p.Def.Mount == "Wall" then
								if off < EIGHTH * 1.5 then score -= L.CrowdWall end
							elseif off < 0.05 and abs(p.At[3] - at[3]) < 0.2 then
								score += L.Above
							end
						end
					end
					if score > bestScore then best, bestY, bestScore = at, y, score end
					break
				end
			end
		end
		if best then putRound(id, piece, best, bestY, "Wall") end
		return best ~= nil
	end
	-- What winds up the wall (Theme.Spiral): a step on every one of the sixteen sides, each a little higher than the one before, from
	-- beside a straight side as far round as the wall goes. Before a window there is a gap, over and under it there isn't
	local function spiral(): boolean
		local S = T.Spiral
		if not S or not R.Radius then return false end
		local from, long = 0, 0
		for j = 0, 15 do -- the longest stretch
			if lost(j - 1) and not lost(j) then
				local n = 0
				while n < 16 and not lost(j + n) do n += 1 end
				if n > long or n == long and unit(seed, "spiral", j) < 0.5 then from, long = j, n end
			end
		end
		if long == 0 then from, long = floor(unit(seed, "spiral") * 16), 15 end
		if long < S.Least then return false end
		local back = unit(seed, "spiral", "way") < 0.5 -- it goes up to the left
		local list = sorted(S.Pieces, tier, seed, "spiral")
		if #list == 0 then return false end
		local tallest = 0
		for _, e in ipairs(list) do tallest = max(tallest, CastleFurniture.Piece(e.Id, room.Style, room.Tier).Size.Y) end
		local rise = min(S.Rise, (tall - S.From - tallest) / (long - 1))
		local n = 0
		boxesLeft += Data.Limits.Spiral
		for k = 0, long - 1 do
			pause()
			local j = (back and from + long - 1 - k or from + k) % 16
			local id = list[n % #list + 1].Id
			local piece = CastleFurniture.Piece(id, room.Style, room.Tier)
			local at = { j * EIGHTH, R.Radius - 0.05, 0, floor(j / 4 + 0.5) % 4 + 1, 2 * j }
			local y0 = R.Bottom + S.From + k * rise
			local rect = rectAt(at, piece.Size.X, piece.Size.Z)
			if hidesRound(at, piece.Size.X, y0, y0 + piece.Size.Y) <= 0 and freeRound(boxRound(rect, y0, y0 + piece.Size.Y), rect, -0.15) then -- (their front corners meet a little)
				putRound(id, piece, at, y0 + piece.Size.Y / 2, "Spiral")
				piecesLeft += 1 -- (they don't count)
				n += 1
			end
		end
		return n > 0
	end

	-- against a wall: the best free place, by the order the seed gives and what looks right
	local function stand(id, hero): boolean
		if R.Radius then return standRound(id, hero) end
		local piece = get(id)
		if not piece then return false end
		local def = defs[id]
		local w, h, d = piece.Size.X, piece.Size.Y, piece.Size.Z
		if h > tall + EPS then return false end
		local y0, y1 = R.Bottom, R.Bottom + h
		local best, bestU, bestScore = nil, nil, -math.huge
		local own = hash(seed, themeId, id)
		local with = fellows(id)
		for s = 1, 4 do
			local half, deep = R.HalfX, R.HalfZ
			if s == 2 or s == 4 then half, deep = deep, half end
			local reach = half - w / 2
			if reach > -EPS and L.WallGap + d <= deep * 2 + EPS and not R.Ends[s] then
				pause()
				local luck = stir(own, s)
				local walls, others = before(s, L.WallGap + d, L.Gap), along(s)
				local n = floor(reach * 2 / L.Step + EPS)
				for i = 0, 2 * n + 2 do
					local u
					if i == 2 * n + 2 then u = 0 elseif i <= n then u = -reach + i * L.Step else u = reach - (i - n - 1) * L.Step end
					local u0, u1 = u - w / 2, u + w / 2
					local ok = true
					for _, b in ipairs(walls) do
						if u0 < b[2] and u1 > b[1] and y0 < b[4] and y1 > b[3] then ok = false break end
					end
					if ok then
						local corner = reach - abs(u) < EPS
						local middle = abs(u) < EPS
						local score = part(luck) * L.SideLuck + part(stir(luck, floor(u * 8 + 0.5))) * L.SpotLuck + L.Side[s]
						if hero then score += (middle and L.HeroMiddle or 0) + (s == 3 and L.HeroBack or 0) end
						if def.Spot == "Middle" and middle then score += L.Prefer end
						if def.Spot ~= "Middle" and corner then score += L.Prefer end
						-- next to what it belongs with: on the same wall, or round the corner from it
						local near = 0
						if #with > 0 then
							local box = onSide(R, s, u, w, L.WallGap, L.WallGap + d, y0, y1)
							for _, p in ipairs(with) do
								local b = p.Box
								if max(box[1] - b[4], b[1] - box[4]) <= L.SetGap and max(box[3] - b[6], b[3] - box[6]) <= L.SetGap then
									near = max(near, p.Side == s and L.Together or L.Together * L.RoundCorner)
								end
							end
							score += near
						end
						if not corner and not middle and near == 0 then score -= L.Prefer end
						if not def.Cover then score -= L.HideWindow * min(1, hides(s, u, w, y0, y1) * 1.5) end
						for _, o in ipairs(others) do
							if near == 0 and o[3] and u0 < o[2] + L.Beside and u1 > o[1] - L.Beside then score -= L.Crowd end
						end
						if score > bestScore then best, bestU, bestScore = s, u, score end
					end
				end
			end
		end
		if not best then return false end
		local box = onSide(R, best, bestU, w, L.WallGap, L.WallGap + d, y0, y1)
		local cf = frame((box[1] + box[4]) / 2, R.Bottom, (box[3] + box[6]) / 2, best)
		local cells = cellsOf(R, box[1], R.Bottom - THIN, box[3], box[4], R.Bottom + (R.Bottom > -size.Y / 2 and 0 or THIN), box[6], {})
		-- it leans against the wall behind it
		local back = onSide(R, best, bestU, w, -THIN * 2, -THIN, y0, y1)
		cellsOf(R, back[1], back[2], back[3], back[4], back[5], back[6], cells)
		put(id, piece, box, cf, best, cells, hero and "Hero" or "Floor")
		return true
	end

	-- Something low in the middle of the room (a table with its chairs). The ways don't meet in the middle then: they go round it,
	-- in front (side 1) and along the other sides as far as the openings ask for it
	local function roundIt(p, W)
		local w, d, way = p.Box[4], p.Box[6], Data.Keep.Way
		local x, z, y0, y1 = w + way, d + way, R.Bottom, min(R.Top, R.Bottom + Data.Keep.WayHeight)
		local strips = {
			{ -x, y0, -z, x, y1, -d }, { w, y0, -z, x, y1, z }, { -x, y0, d, x, y1, z }, { -x, y0, -z, -w, y1, z },
		}
		local need = {}
		for s = 1, 4 do need[s] = s == 1 or #W.Doors[s] > 0 end
		for _, h in ipairs(W.Hatches) do -- beside the table: along that side; anywhere else: all round
			local x = h[1]
			need = { true, need[2] or x >= w or abs(x) < w, need[3] or abs(x) < w, need[4] or x < w }
		end
		if need[3] and not need[2] and not need[4] then need[unit(seed, "round") < 0.5 and 2 or 4] = true end
		local list = {}
		for s = 1, 4 do
			if need[s] then table.insert(list, strips[s]) end
		end
		return list
	end
	local function island(id): boolean
		local piece = get(id)
		if not piece or piece.Size.Y > tall + EPS then return false end
		local w, h, d = piece.Size.X, piece.Size.Y, piece.Size.Z
		local way = Data.Keep.Way
		if R.HalfX - w / 2 < way or R.HalfZ - d / 2 < way or R.Radius or R.Passage then return false end
		local box = { -w / 2, R.Bottom, -d / 2, w / 2, R.Bottom + h, d / 2 }
		put(id, piece, box, frame(0, R.Bottom, 0, 3), nil,
			cellsOf(R, box[1], R.Bottom - THIN, box[3], box[4], R.Bottom + (R.Bottom > -size.Y / 2 and 0 or THIN), box[6], {}), "Island")
		free = keepFree(R, first, roundIt(placed[#placed], first))
		return true
	end

	-- on a wall
	local function hang(id): boolean
		local piece = get(id)
		if not piece then return false end
		local def = defs[id]
		local w, h, d = piece.Size.X, piece.Size.Y, piece.Size.Z
		-- the heights it may hang at, the best first
		local ys = {}
		local highest = R.Top - L.TopGap - h / 2
		if def.Over then
			ys[1] = highest
			ys[2] = R.Under - h / 2
		elseif def.Window then
			ys[1] = min(highest, R.Under - h / 2, R.Bottom + def.Window)
		else
			local want = min(max(R.Bottom + (def.At or L.Eye), R.Bottom + h / 2 + L.HangLow), highest)
			for k = 0, L.HangTries do
				if want + k * L.HangStep <= highest + EPS then ys[#ys + 1] = want + k * L.HangStep end
				if k > 0 and k <= L.HangDown then ys[#ys + 1] = want - k * L.HangStep end
			end
		end
		if ys[1] - h / 2 < R.Bottom then return false end
		if R.Radius then return hangRound(id, ys) end
		local best, bestU, bestY, bestScore = nil, nil, nil, -math.huge
		local own = hash(seed, themeId, id)
		for s = 1, 4 do
			local half, deep = R.HalfX, R.HalfZ
			if s == 2 or s == 4 then half, deep = deep, half end
			local reach = half - w / 2 - L.HangSide
			local only = (def.Over or def.Window) and middles(s, def)
			if only then reach = half - w / 2 + EPS end
			if reach >= 0 and d <= deep * 2 and not R.Ends[s] and not (only and #only == 0) then
				pause()
				local luck = stir(own, s)
				local walls, others = before(s, d, def.Window and 0 or L.HangGap), along(s)
				local n = only and #only - 1 or floor(reach * 2 / L.Step + EPS) + 1
				for i = 0, n do
					local u
					if only then u = only[i + 1] elseif i == n then u = 0 else u = -reach + i * L.Step end
					if abs(u) > reach then continue end
					local u0, u1 = u - w / 2, u + w / 2
					for k, y in ipairs(ys) do
						local y0, y1 = y - h / 2, y + h / 2
						local ok = y0 >= R.Bottom and (def.Window or hides(s, u, w, y0, y1) <= 0 and not onWalled(s, u, w, y0))
						if ok then
							for _, b in ipairs(walls) do
								if u0 < b[2] and u1 > b[1] and y0 < b[4] and y1 > b[3] then ok = false break end
							end
						end
						if ok then
							local score = part(luck) * L.SideLuck + part(stir(luck, floor(u * 8 + 0.5))) * L.SpotLuck + L.Side[s] - k * L.HangOff
							for _, o in ipairs(others) do
								if not o[3] then score -= L.CrowdWall elseif abs((o[1] + o[2]) / 2 - u) < 0.2 then score += L.Above end -- (right above something)
							end
							if score > bestScore then best, bestU, bestY, bestScore = s, u, y, score end
							break -- (the other heights are tried only when this one is taken)
						end
					end
				end
			end
		end
		if not best then return false end
		local y0, y1 = bestY - h / 2, bestY + h / 2
		local on = onSide(R, best, bestU, w, 0, 0, bestY, bestY)
		local back = onSide(R, best, bestU, w, -THIN * 2, -THIN, y0, y1)
		put(id, piece, onSide(R, best, bestU, w, 0, d, y0, y1), frame((on[1] + on[4]) / 2, bestY, (on[3] + on[6]) / 2, best), best,
			cellsOf(R, back[1], back[2], back[3], back[4], back[5], back[6], {}), "Wall").U = bestU
		return true
	end

	-- under the ceiling. Its neck (the top rows, Data.Layout.Neck deep) goes up between two beams
	local gaps = room.Hooks or {}
	if #beams > 0 then
		local at = -R.HalfZ
		for n = 1, #beams + 1 do
			local to = beams[n] and beams[n][3] or R.HalfZ
			if to - at >= L.Neck - EPS then gaps[#gaps + 1] = (at + to) / 2 end
			at = beams[n] and beams[n][6] or at
		end
	end
	local function between(k, d): number? -- where along Z something d deep hangs that should hang at k (-1 to 1)
		local z = k * max(0, R.HalfZ - d / 2 - L.HangSide)
		if #beams == 0 and not room.Hooks then return z end
		local best
		for _, g in ipairs(gaps) do
			if abs(g) + d / 2 <= R.HalfZ + EPS and (not best or abs(g - z) < abs(best - z) - EPS) then best = g end
		end
		return best
	end
	local function dangle(id): boolean
		local piece = get(id)
		if not piece then return false end
		local w, h, d = piece.Size.X, piece.Size.Y, piece.Size.Z
		local best, bestScore = nil, -math.huge
		for i, at in ipairs(L.CeilingSpots) do
			local x = at[1] * max(0, R.HalfX - w / 2 - L.HangSide)
			local z = between(at[2], d)
			local box = z and { x - w / 2, R.Top - h, z - d / 2, x + w / 2, R.Top, z + d / 2 }
			if box and clear(box, L.HangGap) then
				local score = unit(seed, id, i) * L.SpotLuck + (i == 1 and L.Prefer or 0)
				if score > bestScore then best, bestScore = { box, x, z }, score end
			end
		end
		if not best then return false end
		local x, z = best[2], best[3]
		local hold = defs[id].Hold or { w / CUBE, d / CUBE } -- cubes: what of its top is fixed
		local hx, hz = hold[1] * CUBE / 2, hold[2] * CUBE / 2
		put(id, piece, best[1], frame(x, R.Top, z, 3), nil, cellsOf(R, x - hx, R.Top + THIN, z - hz, x + hx, R.Top + THIN * 2, z + hz, {}),
			"Ceiling")
		return true
	end

	local function onHole(x0, z0, x1, z1): boolean
		for _, h in ipairs(R.Holes) do
			if x0 < h[4] - EPS and x1 > h[1] + EPS and z0 < h[6] - EPS and z1 > h[3] + EPS then return true end
		end
		return false
	end
	-- a rug, as near to the middle as it can lie with little of it under the furniture
	local function lay(id): boolean
		local piece = get(id)
		if not piece then return false end
		local best, bestScore = nil, math.huge
		local there = {} -- what stands on the floor already
		for _, p in ipairs(placed) do
			if p.Box[2] < R.Bottom + piece.Size.Y - EPS and p.Kind ~= "Island" then there[#there + 1] = p.Box end -- (a table goes on it)
		end
		local run -- a carpet that runs up to the room's big thing lies the way that stands
		if defs[id].Run then
			run = 1
			for _, p in ipairs(placed) do
				if p.Kind == "Hero" and (p.Side == 2 or p.Side == 4) then run = 2 end
			end
		end
		for _, at in ipairs(NEAR) do -- nearest to the middle first
			if at[5] >= bestScore then break end
			if run and at[3] ~= run then continue end
			local w, d = piece.Size.X, piece.Size.Z
			if at[3] == 2 then w, d = d, w end
			local x, z = at[1], at[2]
			local x0, z0, x1, z1 = x - w / 2, z - d / 2, x + w / 2, z + d / 2
			if x0 >= -R.HalfX - EPS and x1 <= R.HalfX + EPS and z0 >= -R.HalfZ - EPS and z1 <= R.HalfZ + EPS
				and not onHole(x0, z0, x1, z1) and not (R.Radius and not withinRound(R, { x0, 0, z0, x1, 0, z1 })) then
				local under = 0
				for _, b in ipairs(there) do under += max(0, min(x1, b[4]) - max(x0, b[1])) * max(0, min(z1, b[6]) - max(z0, b[3])) end
				under /= w * d
				local score = at[5] + under * L.RugUnder
				if under <= L.RugMost and score < bestScore - EPS then best, bestScore = { { x0, R.Bottom, z0, x1, R.Bottom + piece.Size.Y, z1 }, x, z, at[3] }, score end
			end
		end
		if not best then return false end
		local box = best[1]
		put(id, piece, box, frame(best[2], R.Bottom, best[3], best[4] == 1 and 3 or 2), nil,
			cellsOf(R, box[1], R.Bottom - THIN, box[3], box[4], R.Bottom + (R.Bottom > -size.Y / 2 and 0 or THIN), box[6], {}), "Rug")
		return true
	end

	-- something small on top of a table, a shelf, a bed
	local function top(host, id): boolean
		local piece = get(id)
		if not piece then return false end
		local w, h, d = piece.Size.X, piece.Size.Y, piece.Size.Z
		for _, t in ipairs(host.Def.Tops) do -- { x, y, z, w, d } on the host's canvas
			local taken = false
			for _, o in ipairs(placed) do taken = taken or o.Host == host and o.Spot == t end
			if not taken and w <= t[4] * CUBE + EPS and d <= t[5] * CUBE + EPS then
				local size2 = host.Def.Size
				local x, z = (size2[1] / 2 - t[1] - t[4] / 2) * CUBE, (t[3] + t[5] / 2 - size2[3] / 2) * CUBE
				local cf = host.CF * CFrame.new(x, t[2] * CUBE, z)
				local turned = host.Side == 2 or host.Side == 4
				local hx, hz = (turned and d or w) / 2, (turned and w or d) / 2
				local p = cf.Position
				local box, rect = { p.X - hx, p.Y, p.Z - hz, p.X + hx, p.Y + h, p.Z + hz }, nil
				if host.Rect then
					rect = { p.X, p.Z, w / 2, d / 2, host.Rect[5], host.Rect[6] }
					box = boxRound(rect, p.Y, p.Y + h)
				end
				local ok = box[5] <= R.Under + EPS
				for _, o in ipairs(placed) do
					if o ~= host and touch(box, rect, o.Box, o.Rect, 0) then ok = false end
				end
				for _, k in ipairs(free) do
					if touch(box, rect, k, nil, 0) then ok = false end
				end
				if ok then
					local on = put(id, piece, box, host.Rect and cf or frame(p.X, p.Y, p.Z, host.Side or 3), host.Side, host.Cells, "Top", host, t)
					on.Rect, on.Back = rect, host.Back
					return true
				end
			end
		end
		return false
	end

	local walls = max(1, (R.HalfX + R.HalfZ) / L.CountedFor) -- a bigger room takes more
	local function count(name) return Data.Count[name][tier] end
	local function some(list, n, how, tag)
		for _, e in ipairs(sorted(list, tier, seed, tag)) do
			if n <= 0 then break end
			if not used[e.Id] and how(e.Id) then n -= 1 end
		end
		return n
	end
	local function hero(id) return stand(id, true) end
	-- What isn't there yet: 1. the big thing the theme is known by, then some more on the floor; 2. rug and ceiling, the walls; 3. small
	-- things on the tables; 4. the rest of the floor. Every order and every liking hangs on the seed alone, not on what stands already.
	local function furnish()
		local there = { Hero = 0, Island = 0, Floor = 0, Wall = 0, Ceiling = 0, Rug = 0, Top = 0, Spiral = 0 }
		for _, p in ipairs(placed) do there[p.Kind] += 1 end
		local floorLeft = floor(count("Floor") * walls + 0.5) - there.Hero - there.Island - there.Floor
		local wallLeft = floor(count("Wall") * walls + 0.5) - there.Wall
		if there.Island == 0 and #placed == 0 then
			local first = sorted(T.Hero, tier, seed, "hero")[1]
			if first and defs[first.Id].Island and island(first.Id) then floorLeft -= 1 end
		end
		if there.Spiral == 0 and #placed == 0 and spiral() then there.Spiral = 1 end -- (then that is the big thing)
		if there.Hero == 0 and there.Spiral == 0 and not (placed[1] and placed[1].Kind == "Island") then floorLeft += some(T.Hero, 1, hero, "hero") - 1 end
		-- on the floor: some key pieces and one that is only now and then here, so that two rooms of one kind differ; the rest comes
		-- last (a room full of doors: the corners are for furniture before pictures)
		local function stock(list, upTo, tag)
			local stands = 0
			for _, p in ipairs(placed) do
				if p.Kind == "Hero" or p.Kind == "Island" or p.Kind == "Floor" then stands += 1 end
			end
			local n = min(floorLeft, upTo - stands)
			if n > 0 then floorLeft += some(list, n, stand, tag) - n end
		end
		local kept = 0 -- boxes of the rug and the ceiling piece this seed likes best: else the big ones never come
		for _, w in ipairs({ { T.Rug, "rug", there.Rug }, { T.Ceiling, "ceiling", there.Ceiling } }) do
			local first = w[3] == 0 and sorted(w[1], tier, seed, w[2])[1]
			if first then
				pause()
				kept += #CastleFurniture.Piece(first.Id, room.Style, room.Tier).Boxes
			end
		end
		piecesLeft -= Data.Limits.Kept -- held back for the walls, the ceiling and the floor
		boxesLeft -= kept
		stock(T.Key, L.FloorFirst - L.FillFirst, "key")
		stock(T.Fill, L.FloorFirst, "fill")
		stock(T.Key, L.FloorFirst, "key")
		piecesLeft += Data.Limits.Kept
		boxesLeft += kept
		some(T.Rug, 1 - there.Rug, lay, "rug")
		some(T.Ceiling, 1 - there.Ceiling, dangle, "ceiling")
		wallLeft = some(T.Wall, wallLeft, hang, "wall")
		some(T.Own and {} or Data.Shared.Wall, min(wallLeft, L.SharedWall), hang, "wall2")
		local tops = count("Top") - there.Top
		local hosts = {}
		for _, p in ipairs(placed) do
			if p.Def.Tops then table.insert(hosts, p) end
		end
		for _, host in ipairs(hosts) do
			for _, e in ipairs(sorted(T.Top or Data.Shared.Top, tier, seed, "top", host.Id)) do
				if tops <= 0 then break end
				if not used[e.Id] and top(host, e.Id) then tops -= 1 break end
			end
		end
		stock(T.Key, 99, "key")
		stock(T.Fill, 99, "fill")
	end

	-- First as if there were only the front door. Then what stands or hangs in the way of the real ways goes, and only what went is
	-- made up for: so a room that gets a door keeps the rest of its furniture where it is.
	furnish()
	if not sameWays(first, ways) then
		local table1 = placed[1] and placed[1].Kind == "Island" and placed[1]
		free = keepFree(R, ways, table1 and roundIt(table1, ways) or nil)
		local old, big = placed, nil
		placed, used, boxesLeft, piecesLeft = {}, {}, Data.Limits.Boxes, Data.Limits.Pieces
		-- is the wall it hangs on, the window it frames, the doorway it hangs over still there?
		local function still(p): boolean
			if p.Kind == "Spiral" then return false end
			if p.At then
				if p.At[5] >= 100 and not R.Ways.Flat[p.Side] or p.At[5] < 100 and lost(p.At[5] / 2) then return false end
			end
			if p.Kind ~= "Wall" then return true end
			local w, y0, y1 = p.Piece.Size.X, p.Box[2], p.Box[5]
			if p.Def.Window or p.Def.Over then return table.find(middles(p.Side, p.Def), p.U) ~= nil end
			if p.At then return hidesRound(p.At, w, y0, y1) <= 0 and not (p.At[5] >= 100 and onWalled(p.Side, p.U, w, y0)) end
			return hides(p.Side, p.U, w, y0, y1) <= 0 and not onWalled(p.Side, p.U, w, y0)
		end
		if old[1] and old[1].Kind == "Spiral" and spiral() then big = true end
		local stays = {}
		for _, p in ipairs(old) do
			local ok = still(p) and clear(p.Box, 0, p.Kind == "Rug", p.Rect)
			stays[p] = ok
			if ok and not big and (p.Kind == "Hero" or p.Kind == "Island") then
				big = true
				add(p)
			end
		end
		if not big then -- it finds another wall, and what is in its way goes
			if table1 then free = keepFree(R, ways) end
			some(T.Hero, 1, hero, "hero")
		end
		for _, p in ipairs(old) do
			if stays[p] and p.Kind ~= "Hero" and p.Kind ~= "Island" and (p.Kind ~= "Top" or stays[p.Host])
				and clear(p.Kind == "Top" and { p.Box[1], p.Box[2] + EPS, p.Box[3], p.Box[4], p.Box[5], p.Box[6] } or p.Box, p.Kind == "Floor" and L.Gap or 0, p.Kind == "Rug", p.Rect)
				and boxesLeft >= #p.Piece.Boxes and not used[p.Id] then
				add(p)
			else
				stays[p] = stays[p] and (p.Kind == "Hero" or p.Kind == "Island")
			end
		end
		furnish()
	end
	for _, p in ipairs(placed) do
		table.insert(result, { Id = p.Id, Style = room.Style, Tier = room.Tier, CF = p.CF, Side = p.Side, Cells = p.Cells, Back = p.Back, On = p.Host and p.Host.Id,
			Soft = R.Passage or nil })
	end
	return result
end

return CastleFurniture
