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
--   CastleFurniture.Room(room, theme?, seed) -> { { Id, Style, Tier, CF, Side, Cells, On? } }
--     room = { Size = Vector3, Wall, Floor = studs (Floor: the slab on top), Style, Tier, Open = { [side] = true }?, Hatch?, Ground? }
--       sides: 1 = the front (-Z, the room's own door), 2 = right (+X), 3 = back (+Z), 4 = left (-X)
--       Hatch = true (the usual spot, Data.Keep.Hatch) or { x, z, sx, sz } in studs in the part's space: free from the floor up
--       Ground = studs the floor you walk on lies above the part's foot (0 when left out)
--       Window = { Width, From, To } (studs above the floor; Data.Window when left out), Beams = { Down, { from Z, to Z }, ... }:
--         under the ceiling, all across the room. Util.CastleParts.Inside(shape) gives all but Style, Tier, Open and Hatch.
--       Pause = function() called now and then on the way: it may wait a frame, so that a room doesn't cost one frame everything
--     CF = the piece's place in the part's space (the middle of its solid box, front -Z). Side = the wall it stands against or
--       hangs on, nil = none. On = the piece a small thing stands on (it goes when that goes). Cells = { { x, y, z } }: the
--       room's cells (Data.CastleParts.Cube studs, 0 = left, bottom, front) it stands on, leans against or hangs from; cells the
--       room has no cube in don't count.
--     A side that opens takes away only what stood in its way (and what must make room for that); the rest stays where it is.
--     theme nil = Theme(seed), "" = an empty room.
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
local function kitOf(style): string return Data.KitOf[style] or Data.DefaultKit end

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
		if all or not theme.Special then table.insert(list, id) end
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

-- the box on side s: u along the wall (its middle), w wide, from n0 to n1 into the room, y0 to y1
local function onSide(R, s, u, w, n0, n1, y0, y1)
	local S = SIDES[s]
	local wall = (s == 1 or s == 3) and R.HalfZ or R.HalfX
	local ax, az = S.Right[1] * (u - w / 2) + S.In[1] * (n0 - wall), S.Right[2] * (u - w / 2) + S.In[2] * (n0 - wall)
	local bx, bz = S.Right[1] * (u + w / 2) + S.In[1] * (n1 - wall), S.Right[2] * (u + w / 2) + S.In[2] * (n1 - wall)
	return { min(ax, bx), y0, min(az, bz), max(ax, bx), y1, max(az, bz) }
end

-- What must stay free: the middle of every side that is or can be open, the hatch, and a way that joins them
-- (around = the ways round something in the middle, instead of the ones that meet there)
local function keepFree(R, open, hatch, around)
	local K = Data.Keep
	local free = {}
	local y0, y1, y2 = R.Bottom, min(R.Top, R.Bottom + K.Height), min(R.Top, R.Bottom + K.WayHeight)
	local half = K.Way / 2
	R.Doors, R.Hatch = {}, nil
	for s = 1, 4 do
		if open[s] or K.AllSides or (s == 1 and K.Front) then
			R.Doors[s] = true
			local far = ((s == 1 or s == 3) and R.HalfZ or R.HalfX)
			table.insert(free, onSide(R, s, 0, K.Width, 0, K.Depth, y0, y1))
			table.insert(free, onSide(R, s, 0, K.Width, 0, K.Reveal, y0, min(R.Top, R.Bottom + K.Hole)))
			if not around then table.insert(free, onSide(R, s, 0, K.Way, 0, far + half, y0, y2)) end
		end
	end
	if not around then table.insert(free, { -half, y0, -half, half, y2, half }) end
	for _, way in ipairs(around or {}) do table.insert(free, way) end
	if hatch then
		local x, z, sx, sz
		if type(hatch) == "table" then
			x, z, sx, sz = hatch[1], hatch[2], hatch[3] or K.Hatch.Size, hatch[4] or hatch[3] or K.Hatch.Size
		else
			sx, sz = min(K.Hatch.Size, R.HalfX * 2), min(K.Hatch.Size, R.HalfZ * 2)
			x, z = K.Hatch.X * (R.HalfX - sx / 2), K.Hatch.Z * (R.HalfZ - sz / 2)
		end
		R.Hatch = { x - sx / 2, R.Bottom, z - sz / 2, x + sx / 2, R.Top, z + sz / 2 }
		table.insert(free, R.Hatch)
		if R.Under then -- the short beam along the hole in the ceiling, on the side of the room's middle
			local side = x < 0 and x + sx / 2 or x - sx / 2 - K.Hatch.Beam
			table.insert(free, { side, R.Under, z - sz / 2 - K.Hatch.Beam, side + K.Hatch.Beam, R.Top, z + sz / 2 })
		end
		-- from under the hatch straight to the middle line, then along it to the middle
		if not around then
			table.insert(free, { min(x, 0) - half, y0, z - half, max(x, 0) + half, y2, z + half })
			table.insert(free, { -half, y0, min(z, 0) - half, half, y2, max(z, 0) + half })
		end
	end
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
	local T = Data.Themes[theme or CastleFurniture.Theme(seed)]
	if not T then return result end
	local themeId = theme or CastleFurniture.Theme(seed)
	local size, tier = room.Size, tierOf(room.Tier)
	local R = {
		Size = size,
		HalfX = size.X / 2 - room.Wall, HalfZ = size.Z / 2 - room.Wall,
		Bottom = -size.Y / 2 + (room.Ground or 0), Top = size.Y / 2 - room.Floor,
	}
	if R.HalfX < 1 or R.HalfZ < 1 or R.Top - R.Bottom < 2 then return result end
	local win, beams = room.Window or Data.Window, {}
	R.Under = R.Top - Data.Layout.HeadGap -- how high what stands on the floor may reach
	for n, b in ipairs(room.Beams or {}) do beams[n] = { -R.HalfX, R.Top - room.Beams.Down, b[1], R.HalfX, R.Top, b[2] } end
	if #beams > 0 then R.Under = R.Top - room.Beams.Down end
	local free = keepFree(R, {}, nil)
	local tall = R.Under - R.Bottom
	local L = Data.Layout
	local placed, boxesLeft, piecesLeft = {}, Data.Limits.Boxes, Data.Limits.Pieces
	local pause = room.Pause or function() end
	local used = {}

	local function clear(box, gap, flat) -- free of the ways and of what stands there already
		if box[1] < -R.HalfX - EPS or box[4] > R.HalfX + EPS or box[3] < -R.HalfZ - EPS or box[6] > R.HalfZ + EPS
			or box[2] < R.Bottom - EPS or box[5] > R.Top + EPS then return false end
		if not flat then
			for _, k in ipairs(free) do
				if meets(box, k, 0) then return false end
			end
		elseif R.Hatch and meets(box, R.Hatch, 0) then
			return false
		end
		for _, p in ipairs(placed) do
			if not flat and p.Kind ~= "Rug" and meets(box, p.Box, gap) then return false end -- (a rug lies under what stands on it)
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
		add({ Id = id, Box = box, Side = side, Piece = piece, Def = defs[id], CF = cf, Cells = cells, Kind = kind, Host = host, Spot = spot })
	end
	local function get(id) -- the piece, if there is still room for it in the budget
		if piecesLeft <= 0 then return nil end
		pause()
		local piece = CastleFurniture.Piece(id, room.Style, room.Tier)
		return #piece.Boxes <= boxesLeft and piece or nil
	end

	-- how much of a window's height (in the middle of a closed wall) a box w wide, y0 to y1, at u would hide: 0 to 1
	local function hides(side, u, w, y0, y1): number
		if side == 1 or R.Doors[side] or abs(u) >= (w + win.Width) / 2 - EPS then return 0 end
		return max(0, (min(y1 - R.Bottom, win.To) - max(y0 - R.Bottom, win.From) - EPS) / (win.To - win.From))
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

	-- against a wall: the best free place, by the order the seed gives and what looks right
	local function stand(id, hero): boolean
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
			if reach > -EPS and L.WallGap + d <= deep * 2 + EPS then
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
	local function around(p, open, hatch)
		local w, d, way = p.Box[4], p.Box[6], Data.Keep.Way
		local x, z, y0, y1 = w + way, d + way, R.Bottom, min(R.Top, R.Bottom + Data.Keep.WayHeight)
		local strips = {
			{ -x, y0, -z, x, y1, -d }, { w, y0, -z, x, y1, z }, { -x, y0, d, x, y1, z }, { -x, y0, -z, -w, y1, z },
		}
		local need = { true, open[2] or hatch or Data.Keep.AllSides, open[3] or Data.Keep.AllSides, open[4] or Data.Keep.AllSides }
		if type(hatch) == "table" then -- beside the table: along that side; anywhere else: all round
			local x = hatch[1]
			need = { true, open[2] or x >= w or abs(x) < w or Data.Keep.AllSides, open[3] or abs(x) < w or Data.Keep.AllSides, open[4] or x < w or Data.Keep.AllSides }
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
		if R.HalfX - w / 2 < way or R.HalfZ - d / 2 < way then return false end
		local box = { -w / 2, R.Bottom, -d / 2, w / 2, R.Bottom + h, d / 2 }
		put(id, piece, box, frame(0, R.Bottom, 0, 3), nil,
			cellsOf(R, box[1], R.Bottom - THIN, box[3], box[4], R.Bottom + (R.Bottom > -size.Y / 2 and 0 or THIN), box[6], {}), "Island")
		free = keepFree(R, {}, nil, around(placed[#placed], {}, nil))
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
		local best, bestU, bestY, bestScore = nil, nil, nil, -math.huge
		local own = hash(seed, themeId, id)
		for s = 1, 4 do
			local half, deep = R.HalfX, R.HalfZ
			if s == 2 or s == 4 then half, deep = deep, half end
			local reach = half - w / 2 - L.HangSide
			if def.Over or def.Window then reach = min(0, half - w / 2 + EPS) end
			if reach >= 0 and d <= deep * 2 and not (def.Window and (R.Doors[s] or s == 1)) then
				pause()
				local luck = stir(own, s)
				local walls, others = before(s, d, def.Window and 0 or L.HangGap), along(s)
				local n = floor(reach * 2 / L.Step + EPS)
				for i = 0, n + 1 do
					local u = i > n and 0 or -reach + i * L.Step
					local u0, u1 = u - w / 2, u + w / 2
					for k, y in ipairs(ys) do
						local y0, y1 = y - h / 2, y + h / 2
						local ok = y0 >= R.Bottom and (def.Window or hides(s, u, w, y0, y1) <= 0)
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
			cellsOf(R, back[1], back[2], back[3], back[4], back[5], back[6], {}), "Wall")
		return true
	end

	-- under the ceiling. Its neck (the top rows, Data.Layout.Neck deep) goes up between two beams
	local gaps = {}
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
		if #beams == 0 then return z end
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
				and not (R.Hatch and x0 < R.Hatch[4] - EPS and x1 > R.Hatch[1] + EPS and z0 < R.Hatch[6] - EPS and z1 > R.Hatch[3] + EPS) then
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
				local box = { p.X - hx, p.Y, p.Z - hz, p.X + hx, p.Y + h, p.Z + hz }
				local ok = box[5] <= R.Under + EPS
				for _, o in ipairs(placed) do
					if o ~= host and meets(box, o.Box, 0) then ok = false end
				end
				for _, k in ipairs(free) do
					if meets(box, k, 0) then ok = false end
				end
				if ok then
					put(id, piece, box, frame(p.X, p.Y, p.Z, host.Side or 3), host.Side, host.Cells, "Top", host, t)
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
		local there = { Hero = 0, Island = 0, Floor = 0, Wall = 0, Ceiling = 0, Rug = 0, Top = 0 }
		for _, p in ipairs(placed) do there[p.Kind] += 1 end
		local floorLeft = floor(count("Floor") * walls + 0.5) - there.Hero - there.Island - there.Floor
		local wallLeft = floor(count("Wall") * walls + 0.5) - there.Wall
		if there.Island == 0 and #placed == 0 then
			local first = sorted(T.Hero, tier, seed, "hero")[1]
			if first and defs[first.Id].Island and island(first.Id) then floorLeft -= 1 end
		end
		if there.Hero == 0 and not (placed[1] and placed[1].Kind == "Island") then floorLeft += some(T.Hero, 1, hero, "hero") - 1 end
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
		some(Data.Shared.Wall, min(wallLeft, L.SharedWall), hang, "wall2")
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

	-- First as if every side were closed. Then what stands or hangs in the way of the sides that are open goes, and only what
	-- went is made up for: so a room that gets a door keeps the rest of its furniture where it is.
	furnish()
	local open = {}
	for s = 1, 4 do open[s] = room.Open and room.Open[s] and not R.Doors[s] or nil end
	if next(open) or room.Hatch then
		free = keepFree(R, room.Open or {}, room.Hatch, placed[1] and placed[1].Kind == "Island" and around(placed[1], room.Open or {}, room.Hatch) or nil)
		local old, big = placed, nil
		placed, used, boxesLeft, piecesLeft = {}, {}, Data.Limits.Boxes, Data.Limits.Pieces
		local stays = {}
		for _, p in ipairs(old) do
			local ok = clear(p.Box, 0, p.Kind == "Rug")
			if ok and p.Def.Window and open[p.Side] then ok = false end
			stays[p] = ok
			if ok and (p.Kind == "Hero" or p.Kind == "Island") then
				big = true
				add(p)
			end
		end
		if not big then -- it finds another wall, and what is in its way goes
			if old[1] and old[1].Kind == "Island" then free = keepFree(R, room.Open or {}, room.Hatch) end
			some(T.Hero, 1, hero, "hero")
		end
		for _, p in ipairs(old) do
			if stays[p] and p.Kind ~= "Hero" and p.Kind ~= "Island" and (p.Kind ~= "Top" or stays[p.Host])
				and clear(p.Kind == "Top" and { p.Box[1], p.Box[2] + EPS, p.Box[3], p.Box[4], p.Box[5], p.Box[6] } or p.Box, p.Kind == "Floor" and L.Gap or 0, p.Kind == "Rug")
				and boxesLeft >= #p.Piece.Boxes and not used[p.Id] then
				add(p)
			else
				stays[p] = stays[p] and (p.Kind == "Hero" or p.Kind == "Island")
			end
		end
		furnish()
	end
	for _, p in ipairs(placed) do
		table.insert(result, { Id = p.Id, Style = room.Style, Tier = room.Tier, CF = p.CF, Side = p.Side, Cells = p.Cells, On = p.Host and p.Host.Id })
	end
	return result
end

return CastleFurniture
