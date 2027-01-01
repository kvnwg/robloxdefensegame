-- RoomModels: what is loose on a castle's special rooms (Data.CastleRooms): the cook in his hatch, the chimney, the bellows, the
-- sails, the lions' heads, the thundercloud, the kettle, the dome. The room itself is a castle part like any other, in any look; these are what one knows it by. Plain
-- boxes, sizes in cubes (0.75 studs) unless a line says studs; each thing is a group of its own with its own frame, so that it can
-- move, and so that its look can be drawn anew without touching anything else. Plain maths, no Instances. Drawn by
-- Controllers.CastleRoomsController (at the castle), Controllers.CastleGhost and Util.CastleSketch users (in your hand, cards).
--
--   Spots(kind, sides, doors, load, n, roofless) -> { { Side, U } }     where its things go on the outside: sides = its own sides that are free
--       (Util.RoomRules Outer), doors = { { side, first cell } }, load = { { x0, y0, z0, x1, y1, z1 } } what hangs there (studs from the middle
--       of the part), n = how many it may have, roofless = something stands on it. U = cubes from the middle of the side. A doorway or a turret
--       in the way: beside it, or on the next side
--   Corner(kind, free, load, last) -> 1..4 or 0    the corner of its roof for its chimney or tank (seen from above: 1 front left, 2 front
--       right, 3 back right, 4 back left), clear of free = { { x0, z0, x1, z1 } } (cells) and of turrets; last = where it was. 0: no room.
--       The Ice House has a crown on the rim of its roof: which corners it has, 1 + 2 + 4 + 8
--   Dress(kind, sides, n, cuts, doors, load, last) -> spots, corner      both for a part of a castle: cuts = its CastleWays Cuts (what of its
--       roof is a hatch or lies under something is taken)
--   Over(room, spots) -> { { side, a, b } } or nil: not a special room      what of its sides they cover (no banner hangs there:
--       Util.CastleShapes ways.Room): cells from that side's left end, looking at it from outside. Both are attributes of its model (Room, RoomSpots)
--   Rect(kind, corner) -> { x0, z0, x1, z1 } or nil           that corner in cells (nobody hangs a turret there)
--   Things(kind, ctx) -> { { Id, K, Frame = CFrame, Boxes = { { CFrame, Size, Color, Glow?, Clear?, Shine? } }, Spin?, With?, Rest? } }     in the space of
--       the part's cells (Util.CastleBody.Cells), studs. ctx = { Spots, Corner, Serves, Snacks = { snack names on the plates }, Dye }.
--       Spin = it always turns about its own Y, radians a second. With = it moves as the thing with that Id does. Rest = how it is held
--       where nothing moves (Boxes)
--   Dye(style, trim) -> dye       what colour its cloth has (the Kitchen's awning, the sails): the one of the banners it wears
--       (Util.CastleTrim), so they go with the rest of the castle
--   Picture(kind, serves, style, trim) -> ctx     as it is shown on a card and in your hand
--   Boxes(kind, ctx) -> { box }                   all of them in the space of the part
--   Snack(name) -> { box }                        what the cook throws, about its own middle
--   Token(room id) -> { box }                     what stands beside a turret it serves: a bowl, embers, a little pinwheel (studs, foot = 0)
--   Beside(room id, size) -> CFrame or nil        where that stands, from the middle of the turret's hitbox of that size
--   Face(kind, side, u) -> CFrame                 the foot of a side of it, looking out (u = cubes from its middle)
--   Hand(kind, ctx) -> Vector3 (in the part's space)      where the cook's snack leaves, where the spire's wires are tied
local Shared = script.Parent.Parent
local Data = require(Shared:WaitForChild("Data"):WaitForChild("CastleRooms"))
local Parts = require(Shared.Data:WaitForChild("CastleParts"))
local Dyes = require(Shared.Data:WaitForChild("CastleTrims")).Dyes
local Grid = require(script.Parent:WaitForChild("CastleGrid"))
local Trim = require(script.Parent:WaitForChild("CastleTrim"))
local B, CUBE = Parts.Build, Parts.Cube
local ROWS = B.Rows
local rgb = Color3.fromRGB

local RoomModels = {}

-- Wall = the place its thing takes on a side: cubes wide, from row to row. Many: one on each side instead of one in all. Back: a second one on the
-- side across from it, or where that isn't free, a small one on the edge of the roof, over a corner of it, so one sees it from all around (its U
-- is EDGE or -EDGE). Over a doorway smaller ones, whose sails go over one's head (U is HIGH)
-- Top = cubes square on a corner of the roof. Small = a smaller one beside a doorway: cubes wide, how far from the middle (so U says which it is)
-- High = another one over a doorway: cubes wide, from row to row (its U is HIGH)
-- Crown = its thing on the roof stands on the rim in every corner that is free, from so many cells to so many, and takes nobody's place
local PLACE = {
	Kitchen = { Wall = { 14, 4, 15 }, Small = { 8, 7 }, Top = 8 },
	Forge = { Wall = { 16, 0, 14 }, Small = { 8, 7 }, Top = 6 },
	Windmill = { Wall = { 7, 12, 16 }, Back = { 11, 17, 33 } },
	WaterSpout = { Wall = { 11, 4, 15 }, Small = { 5, 5.5 }, Many = true, Top = 8 },
	StormSpire = { Wall = { 8, 4, 15 }, Small = { 5, 5.5 }, Top = 6 },
	Observatory = { Wall = { 8, 5, 14 }, Small = { 5, 5.5 }, Top = 8 },
	IceHouse = { Wall = { 10, 0, 12 }, High = { 10, 12, 16 }, Many = true, Crown = { 1, 8.5 } },
	TarKettle = { Wall = { 10, 12, 16 }, Many = true },
}
local EDGE, HIGH = 0.5, 0.25
RoomModels.Place = PLACE

local C = {
	Brick = rgb(176, 84, 62), BrickDark = rgb(146, 66, 50), Soot = rgb(48, 42, 46), Wood = rgb(142, 96, 56), WoodDark = rgb(104, 68, 40),
	WoodLight = rgb(196, 146, 90), Inside = rgb(70, 44, 34), Red = rgb(222, 62, 52), White = rgb(250, 246, 238), Skin = rgb(244, 190, 150),
	Copper = rgb(214, 126, 74), CopperDark = rgb(176, 92, 52), Plate = rgb(238, 242, 250), Iron = rgb(62, 62, 74), IronLight = rgb(104, 104, 120),
	Ember = rgb(255, 112, 32), Flame = rgb(255, 190, 70), Leather = rgb(150, 82, 48), Cloth = rgb(246, 236, 212), ClothShade = rgb(226, 206, 168),
	Tile = rgb(46, 128, 214), TileDark = rgb(30, 96, 178), Water = rgb(118, 206, 255), Stone = rgb(206, 196, 178), Mane = rgb(226, 138, 44), ManeDark = rgb(178, 96, 36),
	Face = rgb(252, 206, 104), Muzzle = rgb(255, 240, 206), Nose = rgb(126, 66, 44), Duck = rgb(255, 214, 52), Beak = rgb(255, 128, 36),
	Dark = rgb(34, 30, 40), Moustache = rgb(74, 48, 34), Soup = rgb(255, 196, 72), Coal = rgb(74, 68, 80), CoalDark = rgb(54, 49, 60), Fish = rgb(120, 176, 214), FishDark = rgb(78, 132, 182),
	Bellows = rgb(192, 78, 54), BellowsDark = rgb(132, 46, 36),
	Night = rgb(44, 52, 92), NightLight = rgb(72, 84, 140), Bolt = rgb(255, 224, 70), Spark = rgb(160, 220, 255), Cloud = rgb(112, 122, 156), CloudTop = rgb(150, 160, 192), CloudLow = rgb(78, 84, 116),
	Shock = rgb(64, 150, 255), Shard = rgb(96, 180, 240), ShardDark = rgb(62, 138, 216), Ice = rgb(176, 226, 250), IceDeep = rgb(118, 190, 236), IceWhite = rgb(240, 250, 255), Cold = rgb(70, 150, 220), Penguin = rgb(42, 46, 66),
	Tar = rgb(38, 26, 24), TarLight = rgb(84, 54, 40), Chain = rgb(128, 128, 142), Crow = rgb(58, 54, 84),
	Dome = rgb(138, 98, 232), DomeDark = rgb(112, 76, 206), DomeLight = rgb(172, 138, 250), Bone = rgb(246, 238, 218), Gold = rgb(246, 186, 46), Moon = rgb(255, 240, 180), Lens = rgb(190, 160, 255),
}

local function shapeOf(kind) return B.Shapes[Data.Rooms[kind].Shape].Cells end

---------------------------------------------------------------- where things go

-- cubes across a side, and how much of it is flat (a round tower)
local function long(kind, side)
	local cells = shapeOf(kind)
	return (side == 1 or side == 3) and cells[1] or cells[3]
end

-- the outside of a side: its foot in the middle, looking out (its right = +X of the frame)
local TURN = { 0, -math.pi / 2, math.pi, math.pi / 2 }
local function face(kind, side, u)
	local cells = shapeOf(kind)
	local deep = (side == 1 or side == 3) and cells[3] or cells[1]
	return CFrame.Angles(0, TURN[side], 0) * CFrame.new((u or 0) * CUBE, -ROWS / 2 * CUBE, -deep / 2 * CUBE)
end

RoomModels.Face = face

-- on the edge of a tower's roof, looking out over the corner right or left of a side (its foot on the floor of the part, like face)
local function edge(side, u)
	return CFrame.Angles(0, TURN[side] - (u > 0 and 1 or -1) * math.pi / 4, 0) * CFrame.new(0, -ROWS / 2 * CUBE, -10.8 * CUBE)
end

local function isSmall(kind, spot): boolean
	local s = PLACE[kind].Small
	return s ~= nil and math.abs(spot.U) >= s[2]
end
local function isHigh(kind, spot): boolean return PLACE[kind].High ~= nil and spot.U == HIGH end

-- a box of what stands on it, seen from a side: does it lie before or behind this stretch of it (cubes; deep = how far in)?
local function inWay(at, b, x0, x1, y0, y1, deep): boolean
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for i = 0, 7 do
		local p = at:PointToObjectSpace(Vector3.new(i % 2 == 0 and b[1] or b[4], i // 2 % 2 == 0 and b[2] or b[5], i // 4 == 0 and b[3] or b[6])) / CUBE
		lo, hi = lo:Min(p), hi:Max(p)
	end
	return lo.Z < deep and hi.Z > -8 and lo.X < x1 and hi.X > x0 and lo.Y < y1 and hi.Y > y0
end

local TRY = { 0, -3, 3, -4, 4 }
function RoomModels.Spots(kind, sides, doors, load, n, roofless)
	local P = PLACE[kind]
	if not P then return {} end
	local wide, y0, y1 = P.Wall[1], P.Wall[2], P.Wall[3]
	local out, doorway = {}, {}
	for _, d in ipairs(doors) do doorway[d[1]] = true end
	for _, side in ipairs(sides) do
		local l = long(kind, side)
		local flat = B.Shapes[Data.Rooms[kind].Shape].Body == "Round" and B.FlatFace or l
		local at = face(kind, side)
		local tries = {}
		for _, u in ipairs(TRY) do table.insert(tries, { u, wide, y0, y1 }) end
		if P.Small then
			table.insert(tries, { -P.Small[2], P.Small[1], y0, y1 })
			table.insert(tries, { P.Small[2], P.Small[1], y0, y1 })
		end
		if P.High then table.insert(tries, { HIGH, table.unpack(P.High) }) end
		for _, try in ipairs(tries) do
			local u, wide, y0, y1 = table.unpack(try)
			local ok = math.abs(u) + wide / 2 <= math.max(flat / 2 - 1, wide / 2) + HIGH
			for _, d in ipairs(ok and doors or {}) do
				if d[1] == side and y0 < B.Door.Top then
					-- (a cell counts from the corner with the smallest x or z; a side's frame may run the other way)
					local mid = d[2] + B.Door.Width / 2 - l / 2
					if side >= 3 then mid = -mid end
					if math.abs(mid - u) < (wide + B.Door.Width) / 2 then ok = false end
				end
			end
			for _, b in ipairs(ok and load or {}) do
				if inWay(at, b, u - wide / 2, u + wide / 2, y0, y1, -0.2) then ok = false end
			end
			if ok then
				table.insert(out, { Side = side, U = P.Back and doorway[side] and HIGH or u })
				break
			end
		end
		if #out >= (P.Many and n or 1) then break end
	end
	if P.Back and out[1] then
		local side = (out[1].Side + 1) % 4 + 1
		local tries = {}
		if table.find(sides, side) then table.insert(tries, { doorway[side] and HIGH or 0, face(kind, side), -0.2, wide / 2, y0, y1 }) end
		if not roofless then
			for _, u in ipairs({ EDGE, -EDGE }) do table.insert(tries, { u, edge(side, u), 2, P.Back[1] / 2, P.Back[2], P.Back[3] }) end
		end
		for _, try in ipairs(tries) do
			local u, at, deep, w, low, high = table.unpack(try)
			local clear = true
			for _, b in ipairs(load) do clear = clear and not inWay(at, b, -w, w, low, high, deep) end
			if clear then
				table.insert(out, { Side = side, U = u })
				break
			end
		end
	end
	return out
end

function RoomModels.Rect(kind, corner: number)
	local P = PLACE[kind]
	if not P or not P.Top or corner == 0 then return nil end
	local cells, k = shapeOf(kind), P.Top
	local x = (corner == 1 or corner == 4) and 0 or cells[1] - k
	local z = corner <= 2 and 0 or cells[3] - k
	return { x, z, x + k, z + k }
end

local CORNERS = { 3, 4, 2, 1 }
function RoomModels.Corner(kind, free, load, last: number?)
	local cells = shapeOf(kind)
	local rim = PLACE[kind] and PLACE[kind].Crown
	if rim then
		local out = 0
		for corner = 1, 4 do
			local a, b, clear = rim[1], rim[2], true
			local x = (corner == 1 or corner == 4) and a or cells[1] - b
			local z = corner <= 2 and a or cells[3] - b
			for _, f in ipairs(free) do
				if f[1] < x + b - a and f[3] > x and f[2] < z + b - a and f[4] > z then clear = false break end
			end
			if clear then out += 2 ^ (corner - 1) end
		end
		return out
	end
	local function open(corner)
		local r = RoomModels.Rect(kind, corner)
		if not r then return false end
		for _, f in ipairs(free) do
			if f[1] < r[3] and f[3] > r[1] and f[2] < r[4] and f[4] > r[2] then return false end
		end
		for _, b in ipairs(load) do -- (on the roof)
			if b[2] > (ROWS / 2 - 1) * CUBE and b[1] / CUBE + cells[1] / 2 < r[3] - 1 and b[4] / CUBE + cells[1] / 2 > r[1] + 1
				and b[3] / CUBE + cells[3] / 2 < r[4] - 1 and b[6] / CUBE + cells[3] / 2 > r[2] + 1 then return false end
		end
		return true
	end
	if last and last > 0 and open(last) then return last end
	for _, corner in ipairs(CORNERS) do if open(corner) then return corner end end
	return 0
end

function RoomModels.Dress(kind, sides, n, cuts, doors, load, last: number?)
	local free, cells = table.clone(cuts and cuts.Free or {}), shapeOf(kind)
	for x = 0, cells[1] - B.Step, B.Step do
		for z = 0, cells[3] - B.Step, B.Step do
			if cuts and cuts.Covered[Grid.Key(x / B.Step, z / B.Step)] then table.insert(free, { x, z, x + B.Step, z + B.Step }) end
		end
	end
	return RoomModels.Spots(kind, sides, doors, load, n, cuts ~= nil and next(cuts.Covered) ~= nil), RoomModels.Corner(kind, free, load, last)
end

---------------------------------------------------------------- boxes

-- a group under construction: box(x0, y0, z0, x1, y1, z1, colour, more?) in cubes from its frame. k = its size (Things' K)
local function group(list, id, frame, k)
	local g = { Id = id, Frame = frame, Boxes = {}, K = k or 1 }
	local C1 = CUBE * g.K
	table.insert(list, g)
	return g, function(x0, y0, z0, x1, y1, z1, color, more)
		local b = { CFrame = CFrame.new((x0 + x1) / 2 * C1, (y0 + y1) / 2 * C1, (z0 + z1) / 2 * C1), Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0) * C1, Color = color }
		if more then
			if more.Turn then b.CFrame *= more.Turn end
			b.Glow, b.Clear, b.Shine = more.Glow, more.Clear, more.Shine
		end
		table.insert(g.Boxes, b)
		return b
	end
end
local GLOW = { Glow = true }

-- the corner of the roof: its middle, on the walk
local function top(kind, corner)
	local r, cells = RoomModels.Rect(kind, corner), shapeOf(kind)
	return CFrame.new(((r[1] + r[3]) / 2 - cells[1] / 2) * CUBE, ROWS / 2 * CUBE, ((r[2] + r[4]) / 2 - cells[3] / 2) * CUBE)
end

-- the colour of its cloth, and the one that goes with it
local function cloth(ctx): (Color3, Color3)
	local d = Dyes[ctx.Dye or "Red"] or Dyes.Red
	if d == Dyes.White then return C.White, d.Mark[1] end
	return d.Cloth[1], C.White
end
function RoomModels.Dye(style: string?, trim: string?): string return Trim.Of(style, trim).Flag end

local SNACKS = {
	Bun = { { 0, 0, 0, 2, 1, 1.4, rgb(226, 158, 82) }, { 0, 0.7, 0, 1.5, 0.6, 1, rgb(242, 186, 110) } },
	Cheese = { { 0, 0, 0, 1.8, 1.1, 1.4, rgb(255, 208, 70) }, { 0.4, 0.3, -0.72, 0.5, 0.5, 0.1, rgb(226, 160, 40) } },
	Fish = { { 0, 0, 0, 2, 0.8, 0.6, rgb(120, 176, 214) }, { 1.3, 0, 0, 0.6, 1.3, 0.4, rgb(90, 142, 186) }, { -0.7, 0.2, 0, 0.25, 0.25, 0.7, rgb(24, 24, 32) } },
	Banana = { { 0, -0.2, 0, 1.6, 0.6, 0.6, rgb(255, 222, 74) }, { -0.95, 0.2, 0, 0.6, 0.6, 0.6, rgb(255, 222, 74) }, { 0.95, 0.2, 0, 0.6, 0.6, 0.6, rgb(150, 104, 44) } },
	Corn = { { 0, 0, 0, 1.9, 0.8, 0.8, rgb(255, 214, 66) }, { 0.9, 0, 0, 0.9, 1, 1, rgb(104, 176, 74) } },
	Bone = { { 0, 0, 0, 1.8, 0.5, 0.5, rgb(250, 244, 226) }, { 1, 0, 0, 0.5, 1.2, 0.6, rgb(250, 244, 226) }, { -1, 0, 0, 0.5, 1.2, 0.6, rgb(250, 244, 226) } },
	Potato = { { 0, 0, 0, 1.7, 1.2, 1.2, rgb(190, 132, 74) }, { 0.3, 0.3, -0.62, 0.3, 0.3, 0.1, rgb(120, 78, 44) } },
	Cream = { { 0, -0.2, 0, 1.6, 0.9, 1.6, rgb(255, 250, 240) }, { 0, 0.5, 0, 0.9, 0.6, 0.9, rgb(255, 250, 240) }, { 0, 1, 0, 0.5, 0.5, 0.5, rgb(236, 58, 70) } },
	Honey = { { 0, 0, 0, 1.4, 1.4, 1.4, rgb(255, 178, 40) }, { 0, 0.85, 0, 1.6, 0.4, 1.6, rgb(170, 108, 52) } },
	Meat = { { 0, 0, 0, 1.6, 1.3, 1.1, rgb(196, 84, 60) }, { 1.1, 0, 0, 1, 0.4, 0.4, rgb(250, 244, 226) } },
	Peanut = { { -0.5, 0, 0, 1, 1, 1, rgb(214, 164, 96) }, { 0.5, 0, 0, 1, 1, 1, rgb(226, 178, 110) } },
	Pie = { { 0, -0.2, 0, 2, 0.7, 2, rgb(222, 150, 74) }, { 0, 0.3, 0, 1.5, 0.4, 1.5, rgb(190, 56, 74) } },
}
function RoomModels.Snack(name)
	local out = {}
	for i, s in ipairs(SNACKS[name] or SNACKS.Bun) do
		out[i] = { CFrame = CFrame.new(s[1] * CUBE, s[2] * CUBE, s[3] * CUBE), Size = Vector3.new(s[4], s[5], s[6]) * CUBE, Color = s[7] }
	end
	return out
end

function RoomModels.Over(room: string?, spots: string?)
	local item = Data.Items[string.match(room or "", "^[%w_]+")]
	if not item then return nil end
	local kind, out = item[1], {}
	local P = PLACE[kind]
	for side, u in string.gmatch(P and spots or "", "(%d):([-%d.]+)") do
		local s, at = tonumber(side), tonumber(u)
		if P.Back and math.abs(at) == EDGE then continue end -- (over its roof)
		if P.Back then -- (the sails go over all of that side)
			table.insert(out, { s, 0, long(kind, s) })
			continue
		end
		local half = (isSmall(kind, { U = at }) and P.Small[1] or P.Wall[1]) / 2
		local mid = long(kind, s) / 2 + at
		table.insert(out, { s, math.floor(mid - half), math.ceil(mid + half) })
	end
	return out
end

local BUILD = {}

function BUILD.Kitchen(list, ctx)
	local spot = ctx.Spots[1]
	if spot then
		local at = face("Kitchen", spot.Side, spot.U)
		local small = isSmall("Kitchen", spot)
		local h = small and 3 or 5 -- (half the opening)
		-- the hatch: a dark opening in a frame of wood, a sill with a plate for each it feeds, and over it a great striped awning
		local _, box = group(list, "Hatch", at)
		box(-h, 4.8, -0.35, h, 13, 0.1, C.Inside)
		for _, x in ipairs({ -h - 1, h }) do box(x, 4.4, -0.9, x + 1, 13.4, 0.1, C.Wood) end
		box(-h - 1.4, 4, -2.3, h + 1.4, 4.8, 0.1, C.WoodLight)
		for _, x in ipairs({ 0.4 - h, h - 1.4 }) do box(x, 2.8, -1.5, x + 1, 4, 0.1, C.WoodDark) end
		local w, n = small and 4 or 7, small and 5 or 7 -- (half as wide as the awning, its stripes)
		local each = w * 2 / n
		local a, b = cloth(ctx)
		for step = 0, 2 do
			local y, z = 14.6 - step * 1.2, -1.7 - step * 1.6
			box(-w + 0.1, y, z, w - 0.1, y + 1.2, z + 1.7, b)
			for k = 0, n - 1, 2 do box(-w + k * each, y - 0.08, z - 0.08, -w + (k + 1) * each, y + 1.28, z + 1.62, a) end
		end
		for k = 0, n - 1 do box(-w + k * each, k % 2 == 0 and 10.8 or 11.3, -5.4, -w + (k + 1) * each, 12.9, -4.98, k % 2 == 0 and a or b) end
		-- copper pots on their hooks
		for k, x in ipairs(small and {} or { -4.4, 2.8 }) do
			box(x, 9.6 - k * 0.3, -1.1, x + 1.8, 11 - k * 0.3, 0, k == 1 and C.Copper or C.CopperDark, { Shine = 0.35 })
			box(x + 0.7, 11 - k * 0.3, -0.7, x + 1.1, 12.8, -0.3, C.Iron)
		end
		local n = math.max(ctx.Serves or 2, 1)
		for i = 1, n do
			local x = (i - (n + 1) / 2) * math.min(3.2, (h * 2 + 1) / n)
			local _, plate = group(list, "Plate" .. i, at * CFrame.new(x * CUBE, 4.8 * CUBE, -1.35 * CUBE))
			plate(-1, 0, -0.75, 1, 0.3, 0.75, C.Plate)
			if ctx.Snacks and ctx.Snacks[i] then
				for _, b in ipairs(RoomModels.Snack(ctx.Snacks[i])) do
					local g = list[#list]
					table.insert(g.Boxes, { CFrame = CFrame.new(0, 0.72 * CUBE, 0) * CFrame.new(b.CFrame.Position * 0.8) * b.CFrame.Rotation, Size = b.Size * 0.8, Color = b.Color })
				end
			end
		end
		-- the cook: he looks out of it, his arm is a group of its own
		local _, cook = group(list, "Cook", at * CFrame.new(0, 4.8 * CUBE, -0.6 * CUBE))
		cook(-1.6, 0, -0.5, 1.6, 2.4, 0.4, C.White)
		cook(-1.3, 2.4, -0.7, 1.3, 4.6, 0.4, C.Skin)
		cook(-1.1, 2.9, -0.95, 1.1, 3.3, -0.65, C.Moustache)
		for _, x in ipairs({ -0.8, 0.4 }) do cook(x, 3.7, -0.8, x + 0.4, 4.1, -0.65, C.Dark) end
		cook(-0.25, 3.2, -1.1, 0.25, 3.7, -0.65, rgb(236, 160, 126))
		cook(-1.4, 4.6, -0.8, 1.4, 5.2, 0.5, C.White)
		cook(-1.7, 5.2, -1.1, 1.7, 6.6, 0.8, C.White)
		local _, arm = group(list, "Arm", at * CFrame.new(1.7 * CUBE, 6.6 * CUBE, -0.8 * CUBE))
		arm(-0.4, -0.4, -0.4, 0.5, 2.2, 0.4, C.White)
		arm(-0.35, 2.2, -0.35, 0.45, 2.9, 0.35, C.Skin)
	end
	if ctx.Corner > 0 then -- the biggest pot of soup there is, on a stove of brick: one knows the Kitchen by it from afar
		local at = top("Kitchen", ctx.Corner)
		local _, box = group(list, "Chimney", at)
		box(-2.6, 0, -2.6, 2.6, 4.6, 2.6, C.Brick)
		for k = 0, 1 do box(-2.75, 0.9 + k * 2, -2.75, 2.75, 1.8 + k * 2, 2.75, C.BrickDark) end
		box(-1.3, 0.5, -2.95, 1.3, 2.9, 2.95, C.Ember, GLOW) -- (its fire, seen from before and behind)
		box(-3.3, 4.6, -3.3, 3.3, 5.3, 3.3, C.Iron)
		box(-2.9, 5.3, -2.9, 2.9, 6.2, 2.9, C.Red) -- (round: narrower below, and three across each other)
		box(-2.6, 6.2, -3.9, 2.6, 10, 3.9, C.Red)
		box(-3.9, 6.2, -2.6, 3.9, 10, 2.6, C.Red)
		box(-3.4, 6.2, -3.4, 3.4, 10, 3.4, C.Red)
		box(-2.9, 10, -4.2, 2.9, 11, 4.2, C.White)
		box(-4.2, 10, -2.9, 4.2, 11, 2.9, C.White)
		box(-3.6, 10, -3.6, 3.6, 10.9, 3.6, C.White)
		box(-2.5, 11, -3.4, 2.5, 11.2, 3.4, C.Soup)
		box(-3.4, 11, -2.5, 3.4, 11.2, 2.5, C.Soup)
		for _, m in ipairs({ -1, 1 }) do box(m * 4.4 - 0.6, 8, -1.3, m * 4.4 + 0.6, 9.2, 1.3, C.Iron) end
		-- the tail of a fish looks out of it
		local fish = CFrame.new(-1.7 * CUBE, 11 * CUBE, 1.4 * CUBE) * CFrame.Angles(0, 0.5, math.rad(16))
		for _, b in ipairs({ box(-0.8, -0.4, -0.5, 0.8, 2.3, 0.5, C.Fish), box(-1.6, 2.3, -0.35, 1.6, 3.3, 0.35, C.FishDark), box(-2.3, 3.3, -0.3, -0.7, 4.5, 0.3, C.FishDark), box(0.7, 3.3, -0.3, 2.3, 4.5, 0.3, C.FishDark) }) do b.CFrame = fish * b.CFrame end
		-- and the spoon goes round and round
		local g, stir = group(list, "Spoon", at * CFrame.new(0, 11 * CUBE, 0))
		g.Spin = 1.3
		local lean = CFrame.new(0.9 * CUBE, 0, 0) * CFrame.Angles(0, 0, math.rad(-20))
		for _, b in ipairs({ stir(-0.45, -0.4, -0.45, 0.45, 5.2, 0.45, C.WoodLight), stir(-1, 5.2, -0.75, 1, 7.2, 0.75, C.Wood) }) do b.CFrame = lean * b.CFrame end
		group(list, "Smoke", at * CFrame.new(-0.8 * CUBE, 11.6 * CUBE, -0.6 * CUBE))
	elseif spot then -- (something stands on it: a pipe out of the wall)
		local at = face("Kitchen", spot.Side, spot.U) * CFrame.new((isSmall("Kitchen", spot) and 2.6 or 5.4) * CUBE, 15 * CUBE, 0)
		local _, box = group(list, "Chimney", at)
		box(-0.8, 0, -2.2, 0.8, 4, -0.6, C.Iron)
		box(-1.2, 4, -2.6, 1.2, 4.8, -0.2, C.IronLight)
		group(list, "Smoke", at * CFrame.new(0, 5 * CUBE, -1.4 * CUBE))
	end
end

function BUILD.Forge(list, ctx)
	local spot = ctx.Spots[1]
	local size = spot and isSmall("Forge", spot) and 0.62 or 1
	if spot then
		local at = face("Forge", spot.Side, spot.U) * CFrame.new(-2.5 * CUBE * size, 0, 0)
		-- a furnace with a face: dark iron, teeth, and fire behind them
		local _, box = group(list, "Mouth", at, size)
		for _, m in ipairs({ -1, 1 }) do
			local function side(x0, y0, z0, x1, y1, z1, color, more) return box(m < 0 and -x1 or x0, y0, z0, m < 0 and -x0 or x1, y1, z1, color, more) end
			side(3.6, 1.2, -1.6, 5.3, 9, 0.1, C.Coal)
			side(2.2, 7.8, -1.5, 3.6, 9, 0.1, C.Coal)
			side(1.1, 10.3, -1.9, 3.5, 11.6, -1.5, C.Flame, GLOW)
			side(0.8, 11.5, -2.3, 3.9, 12.3, -1.5, C.CoalDark, { Turn = CFrame.Angles(0, 0, m * math.rad(14)) })
			side(0.5, 7.4, -1.45, 1.5, 9.1, -1, C.IronLight)
			side(1.6, 1.1, -1.45, 2.6, 2.6, -1, C.IronLight)
		end
		box(-5.3, 9, -1.6, 5.3, 12.4, 0.1, C.Coal)
		box(-4, 12.4, -1.3, 4, 13.8, 0.1, C.CoalDark)
		box(-5.9, 0, -2.6, 5.9, 1.2, 0.1, C.IronLight)
		local _, fire = group(list, "Coals", at, size)
		fire(-3.7, 0.9, -0.5, 3.7, 9, 0.1, C.Ember, GLOW)
		fire(-3, 1, -0.8, 3, 3.6, -0.4, C.Flame, GLOW)
		fire(-2.2, 3.6, -0.7, -0.6, 5.6, -0.4, C.Flame, GLOW)
		fire(0.6, 3.6, -0.7, 1.8, 6.6, -0.4, C.Flame, GLOW)
		-- the stones round it are hot: embers in their joints
		local _, vein = group(list, "Veins", at, size)
		for _, v in ipairs({ { 5.9, 10.4, 0.5, 2.2 }, { 5.9, 9.9, 2, 0.5 }, { 7.4, 8.4, 0.5, 1.5 }, { 4.9, 12.9, 1.5, 0.5 } }) do
			vein(v[1], v[2], -0.3, v[1] + v[3], v[2] + v[4], 0.1, C.Ember, GLOW)
		end
		-- the bellows beside it, on two legs: folds of red leather between two boards, and a pipe of brass into the fire
		local k = size * 1.3
		local by = at * CFrame.new(Vector3.new(8, 1.8, -2.1) * CUBE * size)
		local _, bag = group(list, "Bag", by, k)
		for i = 0, 2 do
			bag(-1.6, i, -1.5, 1.6, i + 0.62, 1.5, C.Bellows)
			bag(-1.25, i + 0.62, -1.15, 1.25, i + 1, 1.15, C.BellowsDark)
		end
		local _, board = group(list, "Board", by * CFrame.new(0, 3 * CUBE * k, 0), k)
		board(-1.9, 0, -1.8, 1.9, 0.5, 1.7, C.WoodLight)
		board(-0.4, 0.1, -3.4, 0.4, 0.7, -1.8, C.WoodDark)
		local _, foot = group(list, "Bench", by, k)
		foot(-1.9, -0.5, -1.8, 1.9, 0, 1.7, C.WoodLight)
		for _, z in ipairs({ -1.4, 0.7 }) do foot(-1.4, -1.38, z, 1.4, -0.5, z + 0.6, C.WoodDark) end
		foot(-2.9, -0.95, -0.45, -1.4, -0.1, 0.45, C.Copper)
	end
	local at = ctx.Corner > 0 and top("Forge", ctx.Corner) or spot and face("Forge", spot.Side, spot.U) * CFrame.new(Vector3.new(-2.5, 13.8, -1.4) * CUBE * size)
	if at then -- a tall square chimney: the fire shows through its slits on every side, embers in its top
		local k = ctx.Corner > 0 and 1 or 0.5
		local _, box = group(list, "Chimney", at, k)
		box(-2.4, 0, -2.4, 2.4, 12, 2.4, C.Coal)
		for _, y in ipairs({ 4.2, 7.6 }) do
			box(-1.3, y, -2.5, 1.3, y + 2, 2.5, C.Ember, GLOW)
			box(-2.5, y, -1.3, 2.5, y + 2, 1.3, C.Ember, GLOW)
		end
		box(-2.7, 6.5, -2.7, 2.7, 7.3, 2.7, C.IronLight)
		box(-3, 10.6, -3, 3, 12.6, 3, C.CoalDark)
		box(-2.1, 12.6, -2.1, 2.1, 12.8, 2.1, C.Ember, GLOW)
		group(list, "Sparks", at * CFrame.new(0, 12.9 * k * CUBE, 0))
	end
end

-- four blades about an axle, two and two in one colour: a ladder of wood with cloth on one side of its pole
local function blades(box, k, from, to, wide, rungs, a, b)
	for n = 0, k - 1 do
		local turn = CFrame.Angles(0, 0, n * 2 * math.pi / k)
		local function arm(x0, y0, z0, x1, y1, z1, color)
			local b = box(x0, y0, z0, x1, y1, z1, color)
			b.CFrame = turn * b.CFrame
		end
		arm(-0.45, from, -0.6, 0.45, to, 0.1, C.WoodDark)
		arm(0.45, from + 1.5, -0.42, 0.45 + wide, to - 0.3, -0.1, n % 2 == 0 and a or b)
		for i = 0, rungs - 1 do
			local y = from + 1.2 + i * (to - from - 1.8) / (rungs - 1)
			arm(0.45, y, -0.6, 0.75 + wide, y + 0.6, 0.02, C.WoodDark)
		end
	end
end

function BUILD.Windmill(list, ctx)
	local a, b = cloth(ctx)
	for i, spot in ipairs(ctx.Spots) do
		local name = i == 1 and "" or "2"
		if math.abs(spot.U) ~= EDGE then -- great sails before the whole front of it, on a little house of their own; the same on its back
			local k = spot.U == HIGH and 0.66 or 1
			local at = face("Windmill", spot.Side, 0) * CFrame.new(0, (k < 1 and 15.4 or 13.5) * CUBE, 0)
			local _, box = group(list, "Axle" .. name, at)
			if k == 1 then
				box(-2.5, -2, -1.6, 2.5, 1.5, 0.1, C.Wood)
				box(-3.1, 1.5, -2.1, 3.1, 2.4, 0.1, C.WoodDark)
			end
			box(-0.8, -0.8, -3, 0.8, 0.8, 0.1, C.Iron)
			local g, sail = group(list, "Sails" .. name, at * CFrame.new(0, 0, -3 * CUBE), k)
			if i > 1 then g.With = "Sails" end
			sail(-1.4, -1.4, -1.1, 1.4, 1.4, 0.3, C.WoodDark)
			sail(-0.8, -0.8, -1.6, 0.8, 0.8, -1.1, C.Duck)
			blades(sail, 4, 1.4, 12.2, 5, 3, a, b)
		else -- a part of the castle stands there: a small one on the edge of its roof
			local at = edge(spot.Side, spot.U) * CFrame.new(0, 26 * CUBE, 0)
			local _, box = group(list, "Axle" .. name, at)
			box(-0.6, -10.2, -0.3, 0.6, 1, 1.1, C.WoodDark)
			box(-1.5, -10.2, -0.7, 1.5, -8.6, 1.5, C.Wood)
			local g, fan = group(list, "Fan", at * CFrame.new(0, 0, -0.5 * CUBE))
			g.With = "Sails"
			fan(-1.1, -1.1, -0.9, 1.1, 1.1, 0.2, C.Duck)
			blades(fan, 4, 0.8, 6.2, 3.2, 2, a, b)
		end
	end
end

function BUILD.WaterSpout(list, ctx)
	for i, spot in ipairs(ctx.Spots) do -- a stone lion looks out of every wall it wets
		local at = face("WaterSpout", spot.Side, spot.U) * CFrame.new(0, 10 * CUBE, 0)
		local small = isSmall("WaterSpout", spot)
		local size, w = small and 0.78 or 1.25, small and 2.7 or 5
		-- on a field of blue tiles in a white frame
		local _, tile = group(list, "Niche" .. i, at)
		tile(-w - 0.5, -5.8, -0.6, w + 0.5, 5.7, 0.1, C.White)
		tile(-w + 0.4, -4.9, -0.8, w - 0.4, 4.8, 0, C.Tile)
		tile(-w + 1.3, -4, -0.9, w - 1.3, 3.9, 0, C.TileDark)
		local _, box = group(list, "Lion" .. i, at, size)
		box(-3.2, -3, -0.8, 3.2, 3.2, 0.1, C.ManeDark)
		box(-2.6, -3.4, -1.2, 2.6, 3.7, -0.2, C.Mane)
		box(-3.6, -1.9, -1.1, 3.6, 2.1, -0.2, C.Mane)
		for _, x in ipairs({ -2.9, 1.6 }) do box(x, 2.5, -1.7, x + 1.3, 3.9, -0.8, C.Face) end
		box(-2, -1.3, -2.3, 2, 2.2, -1, C.Face)
		for _, m in ipairs({ -1, 1 }) do
			box(m * 1.1 - 0.6, 0.6, -2.5, m * 1.1 + 0.6, 1.7, -2.2, C.White)
			box(m * 0.85 - 0.3, 0.7, -2.62, m * 0.85 + 0.3, 1.4, -2.4, C.Dark)
			box(m * 1.15 - 0.8, 1.65, -2.75, m * 1.15 + 0.8, 2.1, -2.2, C.ManeDark)
		end
		box(-1.25, -0.9, -3.1, 1.25, 0.5, -2.2, C.Muzzle)
		box(-0.6, 0.1, -3.35, 0.6, 0.7, -2.9, C.Nose)
		-- its jaw and its cheeks, which fill before it spits
		local _, jaw = group(list, "Jaw" .. i, at * CFrame.new(Vector3.new(0, -0.8, -2.2) * CUBE * size), size)
		jaw(-1.1, -1.2, -0.7, 1.1, -0.5, 0.8, C.Muzzle)
		jaw(-0.85, -0.55, -0.6, 0.85, 0.2, 0.6, C.Water, { Glow = true })
		local _, cheek = group(list, "Cheeks" .. i, at * CFrame.new(Vector3.new(0, -0.3, -1.6) * CUBE * size), size)
		for _, x in ipairs({ -2.4, 1.2 }) do cheek(x, -0.8, -0.95, x + 1.2, 0.6, 0.4, C.Muzzle) end
	end
	if ctx.Corner > 0 then -- the tank they drink from, on legs, and who swims in it
		local at = top("WaterSpout", ctx.Corner)
		local _, box = group(list, "Tank", at)
		for _, x in ipairs({ -3.5, 2.1 }) do for _, z in ipairs({ -3.5, 2.1 }) do box(x, 0, z, x + 1.4, 4.4, z + 1.4, C.Stone) end end
		box(-3.6, 4.4, -3.6, 3.6, 10, 3.6, C.Tile)
		box(-3.7, 6.2, -3.7, 3.7, 8, 3.7, C.White)
		box(-4, 10, -4, 4, 11, 4, C.White)
		group(list, "Water", at * CFrame.new(0, 11 * CUBE, 0))
		local g = list[#list]
		table.insert(g.Boxes, { CFrame = CFrame.new(0, 0.1 * CUBE, 0), Size = Vector3.new(6.6, 0.3, 6.6) * CUBE, Color = C.Water, Glow = true })
		local _, duck = group(list, "Duck", at * CFrame.new(0, 11.1 * CUBE, 0) * CFrame.Angles(0, 0.7, 0), 1.75)
		duck(-1.1, 0, -1.2, 1.1, 1.3, 1.6, C.Duck)
		duck(-0.8, 1.2, -1.6, 0.8, 2.8, 0, C.Duck)
		duck(-0.5, 1.4, -2.4, 0.5, 1.9, -1.6, C.Beak)
		for _, x in ipairs({ -0.86, 0.7 }) do duck(x, 2, -1.35, x + 0.16, 2.4, -0.95, C.Dark) end
		duck(-0.6, 0.9, 1.4, 0.6, 1.8, 2, C.Duck)
	end
end

function BUILD.StormSpire(list, ctx)
	local spot = ctx.Spots[1]
	if spot then -- a bolt as high as a door on a dark plate
		local at = face("StormSpire", spot.Side, spot.U) * CFrame.new(0, 9.5 * CUBE, 0)
		local size = isSmall("StormSpire", spot) and 0.68 or 1
		local _, box = group(list, "Sign", at, size)
		box(-3.4, -5, -0.5, 3.4, 5, 0.1, C.Night)
		for _, x in ipairs({ -3.9, 3.1 }) do box(x, -5.4, -0.9, x + 0.8, 5.4, 0.1, C.Copper) end
		for _, y in ipairs({ -5.5, 4.7 }) do box(-3.4, y, -0.8, 3.4, y + 0.8, 0.1, C.CopperDark) end
		local _, bolt = group(list, "Bolt", at, size)
		for _, b in ipairs({ { 0.2, 2.9, 2.5, 4.2 }, { -0.5, 1.7, 1.9, 2.9 }, { -1.3, 0.6, 1.2, 1.7 }, { -2.1, -0.5, 2.1, 0.6 }, { -0.5, -1.7, 1.5, -0.5 }, { -1.1, -2.9, 0.7, -1.7 }, { -1.7, -4.2, 0, -2.9 } }) do
			bolt(b[1], b[2], -0.95, b[3], b[4], -0.4, C.Bolt, GLOW)
		end
	end
	-- the mast: iron, rings of copper round it, a ball on its needle
	local at, k = nil, 1
	if ctx.Corner > 0 then
		at = top("StormSpire", ctx.Corner)
	elseif spot then
		at, k = face("StormSpire", spot.Side, spot.U) * CFrame.new(3.2 * CUBE, 13 * CUBE, -1.3 * CUBE), 0.6
	end
	if not at then return end
	local _, box = group(list, "Mast", at, k)
	box(-2.4, 0, -2.4, 2.4, 1.2, 2.4, C.Iron)
	box(-1.7, 1.2, -1.7, 1.7, 2.2, 1.7, C.IronLight)
	box(-0.6, 2.2, -0.6, 0.6, 11, 0.6, C.Iron)
	box(-1.7, 9.4, -0.35, 1.7, 10.1, 0.35, C.WoodDark)
	box(-0.35, 9.4, -1.7, 0.35, 10.1, 1.7, C.WoodDark)
	local _, coil = group(list, "Coil", at, k)
	for i = 0, 2 do
		local w = 2.7 - 0.45 * i
		coil(-w, 3 + i * 2, -w, w, 4.2 + i * 2, w, i == 1 and C.CopperDark or C.Copper)
	end
	local _, ball = group(list, "Ball", at * CFrame.new(0, 12 * CUBE * k, 0), k)
	ball(-1.5, -1.1, -1.1, 1.5, 1.1, 1.1, C.Shock, GLOW)
	ball(-1.1, -1.5, -1.1, 1.1, 1.5, 1.1, C.Shock, GLOW)
	ball(-1.1, -1.1, -1.5, 1.1, 1.1, 1.5, C.Shock, GLOW)
	ball(-1.9, -2, -1.9, 1.9, -1.3, 1.9, C.Copper)
	-- and its own little thundercloud, which is in a bad mood, with a bolt ready
	local _, cloud = group(list, "Cloud", at * CFrame.new(0, 23.5 * CUBE * k, 0), k * 1.5)
	cloud(-4.2, -1.2, -2.2, 4.2, 0.9, 2.2, C.Cloud)
	cloud(-5.2, -0.8, -1.5, -4.1, 0.5, 1.5, C.Cloud)
	cloud(4.1, -0.9, -1.4, 5.3, 0.4, 1.4, C.Cloud)
	cloud(-3.5, 0.7, -1.7, -0.9, 2.2, 1.6, C.CloudTop)
	cloud(-1.3, 0.6, -1.9, 2.1, 3.2, 1.9, C.CloudTop)
	cloud(1.8, 0.5, -1.5, 3.9, 1.8, 1.4, C.CloudTop)
	cloud(-3.4, -1.9, -1.8, 3.5, -1.1, 1.8, C.CloudLow)
	for _, m in ipairs({ -1, 1 }) do
		cloud(m * 1.5 - 0.65, -0.6, -2.5, m * 1.5 + 0.65, 0.55, -2.1, C.White)
		cloud(m * 1.25 - 0.3, -0.55, -2.65, m * 1.25 + 0.3, 0.1, -2.4, C.Dark)
		cloud(m * 1.5 - 0.95, 0.4, -2.75, m * 1.5 + 0.95, 0.95, -2.1, C.Dark, { Turn = CFrame.Angles(0, 0, math.rad(20) * m) })
	end
	cloud(-0.8, -1.15, -2.5, 0.8, -0.85, -2.1, C.Dark)
	-- (of its own, so that it stays yellow when the cloud goes dark)
	local g, bolt = group(list, "Cloud2", at * CFrame.new(0, 23.5 * CUBE * k, 0), k * 1.5)
	g.With = "Cloud"
	bolt(0.2, -3.2, -0.5, 1.7, -1.8, 0.5, C.Bolt, GLOW)
	bolt(-1.1, -4.1, -0.5, 1.3, -3.1, 0.5, C.Bolt, GLOW)
	bolt(-0.9, -5.3, -0.4, 0.2, -4, 0.4, C.Bolt, GLOW)
end

function BUILD.Observatory(list, ctx)
	local spot = ctx.Spots[1]
	if spot then -- a window full of night: the moon and some stars, in gold
		local at = face("Observatory", spot.Side, spot.U) * CFrame.new(0, 9.5 * CUBE, 0)
		local size = isSmall("Observatory", spot) and 0.66 or 1
		local _, box = group(list, "Sign", at, size)
		for _, b in ipairs({ { 4.2, 2.3 }, { 3.5, 3.5 }, { 2.3, 4.2 } }) do
			box(-b[1], -b[2], -0.55, b[1], b[2], 0.1, C.Gold)
			box(-b[1] + 0.7, -b[2] + 0.7, -0.8, b[1] - 0.7, b[2] - 0.7, -0.4, C.Night)
		end
		local _, moon = group(list, "Moon", at, size)
		for _, b in ipairs({ { -1, 1.5, 1, 2.3 }, { -1.9, 0.6, 0, 1.5 }, { -2.2, -0.8, -0.6, 0.6 }, { -1.9, -1.7, 0, -0.8 }, { -1, -2.5, 1, -1.7 } }) do moon(b[1], b[2], -1.1, b[3], b[4], -0.7, C.Moon, GLOW) end
		for _, b in ipairs({ { 1.9, 1, 0.55 }, { 1.1, -0.4, 0.4 }, { 2.3, -1.2, 0.4 } }) do moon(b[1] - b[3] / 2, b[2] - b[3] / 2, -1.05, b[1] + b[3] / 2, b[2] + b[3] / 2, -0.7, C.White, GLOW) end
	end
	local at, k = nil, 1
	if ctx.Corner > 0 then
		-- (a little over the edge of the roof: one sees it better and it is nearer to nobody's turret)
		local x, z = (ctx.Corner == 1 or ctx.Corner == 4) and -0.25 or 0.25, ctx.Corner <= 2 and -0.25 or 0.25
		at, k = top("Observatory", ctx.Corner) * CFrame.new(x * CUBE, 0, z * CUBE), 1.05
	elseif spot then
		at, k = face("Observatory", spot.Side, spot.U) * CFrame.new(0, 14 * CUBE, -2 * CUBE), 0.55
	end
	if not at then return end
	local function ring(box, r, y0, y1, color) -- as round as three boxes make it
		box(-r, y0, -0.42 * r, r, y1, 0.42 * r, color)
		box(-0.42 * r, y0, -r, 0.42 * r, y1, r, color)
		box(-0.77 * r, y0, -0.77 * r, 0.77 * r, y1, 0.77 * r, color)
	end
	local _, drum = group(list, "Drum", at, k)
	ring(drum, 4.1, 0, 3.9, C.Night)
	ring(drum, 5.3, 3.6, 4.4, C.Gold)
	-- the dome turns: darker below, lighter on top, a dark slit from its foot to its crown, and a big telescope looks out of that
	local turn = at * CFrame.new(0, 4.4 * CUBE * k, 0)
	local _, dome = group(list, "Dome", turn, k)
	for i, l in ipairs({ { 0, 2, 4.9 }, { 2, 3.8, 4.5 }, { 3.8, 5.2, 3.7 }, { 5.2, 6.2, 2.5 } }) do
		local y0, y1, r = l[1], l[2], l[3]
		ring(dome, r, y0, y1, i <= 1 and C.DomeDark or i <= 2 and C.Dome or C.DomeLight)
		dome(-1, y0 + 0.05, -r - 0.12, 1, y1 + 0.05, -0.5, C.Dark)
		for _, x in ipairs({ -1.5, 1 }) do dome(x, y0 + 0.08, -r - 0.3, x + 0.5, y1 + 0.12, -0.6, C.Gold) end
	end
	dome(-0.9, 6.2, -0.7, 0.9, 7, 1.1, C.Gold)
	local g, scope = group(list, "Scope", turn * CFrame.new(0, 2.4 * CUBE * k, -1.6 * CUBE * k), k)
	g.Rest = CFrame.Angles(math.rad(34), 0, 0)
	scope(-0.8, -0.8, -3.6, 0.8, 0.8, 0, C.Copper, { Shine = 0.3 })
	scope(-1.1, -1.1, -3.9, 1.1, 1.1, -3.2, C.Gold)
	scope(-1, -1, -6, 1, 1, -3.8, C.CopperDark)
	scope(-1.6, -1.05, -7, 1.6, 1.05, -5.8, C.Gold) -- (round: two across each other)
	scope(-1.05, -1.6, -7, 1.05, 1.6, -5.8, C.Gold)
	scope(-1.25, -0.8, -7.15, 1.25, 0.8, -6.8, C.Lens, GLOW)
	scope(-0.8, -1.25, -7.15, 0.8, 1.25, -6.8, C.Lens, GLOW)
	scope(-0.75, 0.2, -7.25, -0.15, 0.75, -7, C.White, GLOW)
end

-- three bars across each other: a snow crystal (cubes, flat)
local function crystal(box, x, y, z, r, color)
	for k = 0, 2 do
		box(x - 0.2, y - r, z - 0.15, x + 0.2, y + r, z + 0.15, color, { Turn = CFrame.Angles(0, 0, k * math.pi / 3), Glow = true })
	end
end

-- a shard of ice: its foot, how wide, how high, which way it leans
local function shard(box, foot: CFrame, w: number, h: number, color)
	local tall = h > 7.2 -- (a tall one has a step more)
	for _, l in ipairs({ { w, 0, h * (tall and 0.72 or 0.8), color }, { w * (tall and 0.72 or 0.6), h * 0.7, h, C.Ice }, tall and { w * 0.4, h - 0.2, h * 1.18, C.IceWhite } or nil }) do
		local b = box(0, 0, 0, l[1], l[3] - l[2], l[1], l[4])
		b.CFrame = CFrame.new(foot.Position * CUBE) * foot.Rotation * CFrame.new(0, (l[2] + l[3]) / 2 * CUBE, 0)
	end
end

function BUILD.IceHouse(list, ctx)
	local function has(corner) return ctx.Corner // 2 ^ (corner - 1) % 2 == 1 end
	if ctx.Corner > 0 then -- ice grows out of the rim of its roof, higher at the back: a crown, from all around
		local _, box = group(list, "Crown", CFrame.new(0, ROWS / 2 * CUBE, 0))
		for k = 0, 3 do
			if not has((k + 1) % 4 + 1) then continue end
			local back = k == 1 or k == 2
			local at = CFrame.Angles(0, -math.pi / 4 - k * math.pi / 2, 0) * CFrame.new(0, -0.5, -10.2)
			shard(box, at * CFrame.Angles(math.rad(-7), 0.6, 0), 3.7, back and 11.5 or 7.5, C.Shard)
			shard(box, at * CFrame.new(-3.3, 0, 0.9) * CFrame.Angles(math.rad(-9), 0.3, math.rad(12)), 2.6, back and 7 or 5, C.ShardDark)
			shard(box, at * CFrame.new(3.2, 0, 0.8) * CFrame.Angles(math.rad(-8), 0.9, math.rad(-14)), 2.3, back and 5.5 or 6, C.ShardDark)
		end
	end
	local first = ctx.Spots[1]
	local front = first and first.Side or 1
	local crowned = has(front) and has(front % 4 + 1) -- (the ice on both sides of it)
	if first or crowned then -- who lives there: big, on a block of ice over its front
		local high = first and isHigh("IceHouse", first)
		local at = crowned and face("IceHouse", front, 0) * CFrame.new(0, 19.4 * CUBE, 0.9 * CUBE)
			or face("IceHouse", first.Side, high and 0 or first.U) * CFrame.new(2.4 * CUBE, ((high and 15.2 or 8.6) + 2) * CUBE, -1.1 * CUBE)
		local size = crowned and 1.95 or 1.15
		if crowned then
			local _, box = group(list, "Block", at)
			box(-2.9, -3.5, -2.3, 2.9, -0.5, 2, C.Ice)
			box(-3.2, -0.6, -2.6, 3.2, 0, 2.2, C.IceWhite)
		end
		local _, bird = group(list, "Penguin", at, size)
		bird(-1, 0.3, -0.8, 1, 2.9, 0.9, C.Penguin)
		bird(-0.7, 0.4, -1, 0.7, 2.4, -0.7, C.White)
		bird(-0.9, 2.7, -0.8, 0.9, 4, 0.8, C.Penguin)
		bird(-0.65, 2.8, -0.95, 0.65, 3.5, -0.7, C.White)
		for _, x in ipairs({ -0.5, 0.25 }) do bird(x, 3.15, -1.05, x + 0.25, 3.45, -0.85, C.Dark) end
		bird(-0.25, 2.75, -1.6, 0.25, 3.1, -0.9, C.Beak)
		for _, x in ipairs({ -0.9, 0.2 }) do bird(x, 0, -1.2, x + 0.7, 0.3, 0.3, C.Beak) end
		for n, m in ipairs({ -1, 1 }) do
			local _, wing = group(list, "Wing" .. n, at * CFrame.new(Vector3.new(m * 1.02, 2.6, 0) * size * CUBE), size)
			wing(m < 0 and -0.3 or 0, -1.9, -0.5, m < 0 and 0 or 0.3, 0, 0.6, C.Penguin)
		end
	end
	for i, spot in ipairs(ctx.Spots) do
		-- an arch of ice blocks with double doors: a whole one on the ground, a low one over a doorway
		local high = isHigh("IceHouse", spot)
		local at = face("IceHouse", spot.Side, high and 0 or spot.U) * CFrame.new(0, (high and 12.3 or 0) * CUBE, 0)
		local w, h = 3.3, high and 2.9 or 8.6
		local _, box = group(list, "Arch" .. i, at)
		box(-w, 0, -0.3, w, h, 0.1, C.Cold, GLOW)
		for _, m in ipairs({ -1, 1 }) do
			for k = 0, high and 0 or 2 do
				local y, step = k * 2.9, high and 2.9 or 2.9
				local out = k % 2 == 0 and 1.7 or 1.2
				box(m > 0 and w or -w - out, y, -1.5 - 0.3 * (k % 2), m > 0 and w + out or -w, y + step, 0.1, k % 2 == 0 and C.Ice or C.IceDeep)
			end
		end
		box(-w - 1.3, h, -1.9, w + 1.3, h + 1.7, 0.1, C.Ice)
		box(-w - 1.6, h + 1.3, -2.3, w + 1.6, h + 2, 0.1, C.IceWhite) -- (snow on it)
		for k, l in ipairs(i == 1 and { 1.3, 0.8, 1.7, 0.7, 1.4 } or { 1.5, 0.9 }) do -- (the first is the one in front)
			local x = i == 1 and -4.5 + k * 1.5 or -4.4 + k * 2.4
			box(x - 0.36, h + 0.1 - l * (high and 0.6 or 1), -2.05, x + 0.36, h + 0.2, -1.6, C.IceWhite)
		end
		if not high and i == 1 then
			crystal(box, 0, h + 0.75, -2, 1.15, C.White)
			box(w - 0.4, 0.05, -2.6, w + 2.2, 0.6, 0.06, C.IceWhite)
		end
		for n, m in ipairs({ -1, 1 }) do -- its doors, each on its hinge
			local _, door = group(list, (n == 1 and "Left" or "Right") .. i, at * CFrame.new(m * w * CUBE, 0, -0.9 * CUBE))
			local a, b = m < 0 and 0 or -w, m < 0 and w or 0
			door(a + 0.06, 0.1, -0.4, b - 0.06, h - 0.1, 0.25, C.White)
			for k = 0, (high or i > 1) and 0 or 1 do
				local y = high and 1.1 or i > 1 and 5.8 or 1.4 + k * 4.8
				door(a + 0.1, y, -0.6, b - 0.1, y + 0.8, -0.3, C.Cold)
			end
			door(m < 0 and w - 0.9 or -w + 0.5, h * 0.42, -0.95, m < 0 and w - 0.5 or -w + 0.9, h * 0.42 + 1.4, -0.3, C.Iron)
		end
	end
end

function BUILD.TarKettle(list, ctx)
	for i, spot in ipairs(ctx.Spots) do
		-- two beams out of the wall, and a black kettle between them that tips over
		local at = face("TarKettle", spot.Side, spot.U) * CFrame.new(0, 16 * CUBE, 0)
		local _, box = group(list, "Beams" .. i, at)
		for _, m in ipairs({ -1, 1 }) do
			local x = m * 4.3
			box(x - 0.55, 0.1, -7.4, x + 0.55, 1.2, 1.6, C.Wood)
			box(x - 0.7, -0.1, -7.8, x + 0.7, 1.4, -7.2, C.Iron)
			box(x - 0.4, -2.5, -2.7, x + 0.4, -1.7, 1.6, C.WoodDark, { Turn = CFrame.Angles(math.rad(-42), 0, 0) })
			for k = 0, 1 do box(x - m * 0.35 - (k % 2 == 0 and 0.35 or 0.15), -1.25 + k * 0.75, -4.9 - (k % 2 == 0 and 0.15 or 0.35), x - m * 0.35 + (k % 2 == 0 and 0.35 or 0.15), -0.4 + k * 0.75, -4.9 + (k % 2 == 0 and 0.15 or 0.35), C.Chain) end
		end
		local hang = at * CFrame.new(0, -1.6 * CUBE, -4.9 * CUBE)
		local _, pot = group(list, "Pot" .. i, hang)
		pot(-3.3, -3.4, -2.6, 3.3, 0.6, 2.6, C.Iron)
		pot(-2.6, -3.4, -3.3, 2.6, 0.6, 3.3, C.Iron)
		pot(-2.4, -4.4, -2.4, 2.4, -3.4, 2.4, C.Soot)
		pot(-3.7, 0.6, -2.9, 3.7, 1.6, 2.9, C.IronLight)
		pot(-2.9, 0.6, -3.7, 2.9, 1.6, 3.7, C.IronLight)
		pot(-4.2, -0.35, -0.35, 4.2, 0.35, 0.35, C.IronLight)
		pot(-2.1, -4.8, -2.1, 2.1, -4.3, 2.1, C.Ember, GLOW) -- (still hot from the fire)
		-- a skull on it: whoever can't read knows what is in there
		pot(-1.9, -2, -3.6, 1.9, 0.2, -3.2, C.Bone)
		pot(-1.2, -3, -3.55, 1.2, -1.9, -3.2, C.Bone)
		for _, x in ipairs({ -1.35, 0.45 }) do pot(x, -1.6, -3.7, x + 0.9, -0.6, -3.5, C.Dark) end
		pot(-0.25, -2.9, -3.65, 0.25, -2.2, -3.5, C.Dark)
		for _, d in ipairs(i == 1 and { { -2.8, 2.6 }, { 2.02, 3.4 } } or {}) do pot(d[1], 1.65 - d[2], -3.9, d[1] + 0.8, 1.65, -3, C.Tar) end
		local _, tar = group(list, "Tar" .. i, hang)
		tar(-3.1, 1.4, -2.3, 3.1, 1.85, 2.3, C.Tar)
		tar(-2.3, 1.4, -3.1, 2.3, 1.85, 3.1, C.Tar)
		tar(-1.6, 1.8, -0.6, -0.4, 2.05, 0.6, C.TarLight)
		if i == 1 then tar(0.5, 1.8, 0.4, 1.4, 2, 1.3, C.TarLight) end
		if i == 1 then -- two crows on the ends of the beams, who have seen it all before
			for n, m in ipairs({ 1, -1 }) do
				local g, crow = group(list, n == 1 and "Crow" or "Crow2", at * CFrame.new(m * 4.3 * CUBE, 1.2 * CUBE, -5.9 * CUBE) * CFrame.Angles(0, m * 0.5, 0), 1.45)
				if n == 2 then g.With = "Crow" end
				crow(-0.8, 0.5, -1, 0.8, 2, 1.1, C.Crow)
				crow(-0.65, 1.8, -1.5, 0.65, 3, -0.2, C.Crow)
				crow(-0.25, 2, -2.3, 0.25, 2.5, -1.4, C.Bolt)
				crow(-0.5, 0.9, 1, 0.5, 1.4, 2.4, C.Crow)
				for _, x in ipairs({ -0.72, 0.56 }) do crow(x, 2.3, -1.25, x + 0.16, 2.65, -0.9, C.White) end
				for _, x in ipairs({ -0.5, 0.25 }) do crow(x, 0, -0.3, x + 0.25, 0.5, 0, C.Bolt) end
			end
		end
	end
end

function RoomModels.Things(kind, ctx)
	local list = {}
	if BUILD[kind] then BUILD[kind](list, ctx) end
	return list
end

function RoomModels.Picture(kind, serves: number?, style: string?, trim: string?)
	local n = serves or 2
	return { Dye = RoomModels.Dye(style, trim), Spots = RoomModels.Spots(kind, { 1, 2, 4, 3 }, {}, {}, n), Corner = PLACE[kind] and (PLACE[kind].Top and 3 or PLACE[kind].Crown and 15) or 0, Serves = n, Snacks = { "Bun" } }
end

function RoomModels.Boxes(kind, ctx)
	local out = {}
	for _, g in ipairs(RoomModels.Things(kind, ctx)) do
		for _, b in ipairs(g.Boxes) do
			table.insert(out, { Kind = "Solid", CFrame = g.Frame * (g.Rest or CFrame.identity) * b.CFrame, Size = b.Size, Color = b.Color, Glow = b.Glow, Clear = b.Clear })
		end
	end
	return out
end

function RoomModels.Hand(kind, ctx): Vector3
	local spot = ctx.Spots[1]
	if kind == "StormSpire" then
		if ctx.Corner > 0 then return (top(kind, ctx.Corner) * CFrame.new(0, 9.9 * CUBE, 0)).Position end
		return spot and (face(kind, spot.Side, spot.U) * CFrame.new(3.2 * CUBE, 19 * CUBE, -1.3 * CUBE)).Position or Vector3.new(0, ROWS / 2 * CUBE + 1, 0)
	end
	if not spot then return Vector3.new(0, ROWS / 2 * CUBE + 1, 0) end
	return (face(kind, spot.Side, spot.U) * CFrame.new(1.7 * CUBE, 9.5 * CUBE, -1.6 * CUBE)).Position
end

-- beside the foot of a turret it serves (studs)
local TOKENS = {
	Kitchen = { { 0, 0.3, 0, 1.7, 0.6, 1.7, rgb(214, 74, 62) }, { 0, 0.62, 0, 1.3, 0.2, 1.3, rgb(255, 214, 120) } },
	Forge = { { 0, 0.3, 0, 0.8, 0.6, 0.8, C.Ember, true }, { 0.75, 0.2, 0.2, 0.55, 0.4, 0.55, C.Soot }, { -0.6, 0.2, -0.35, 0.5, 0.4, 0.5, C.Flame, true }, { 0.15, 0.18, -0.75, 0.5, 0.36, 0.5, C.Ember, true } },
	Windmill = { { 0, 0.9, 0, 0.18, 1.8, 0.18, C.Wood } },
	StormSpire = { { 0, 0.15, 0, 0.9, 0.3, 0.9, C.Iron }, { 0, 1, 0, 0.3, 1.6, 0.3, C.Copper }, { 0, 1.35, 0, 0.7, 0.2, 0.7, C.CopperDark }, { 0, 2.05, 0, 0.62, 0.62, 0.62, C.Spark, true } },
	Observatory = { { 0, 0.55, 0, 0.16, 1.1, 0.16, C.Wood }, { 0, 0.08, 0, 0.8, 0.16, 0.8, C.WoodDark }, { 0, 1.25, 0, 0.42, 0.42, 1.3, C.Copper, false, 0.6 }, { 0, 1.62, -0.55, 0.56, 0.56, 0.3, C.Gold, false, 0.6 } },
}
local BESIDE = { Kitchen = { -1, 0 }, Forge = { 1, 0 }, Windmill = { 1, 1 }, StormSpire = { -1, 1 }, Observatory = { 0, 1 } } -- (x half its width and depth)
function RoomModels.Beside(kind, size: Vector3): CFrame?
	local at = BESIDE[kind]
	return at and CFrame.new(at[1] * math.max(size.X / 2 - 0.3, 0.5), -size.Y / 2, at[2] * math.max(size.Z / 2 - 0.3, 0.5))
end
function RoomModels.Token(kind)
	local out = {}
	for i, s in ipairs(TOKENS[kind] or {}) do
		out[i] = { CFrame = CFrame.new(s[1], s[2], s[3]) * CFrame.Angles(s[9] or 0, 0, 0), Size = Vector3.new(s[4], s[5], s[6]), Color = s[7], Glow = s[8] }
	end
	return out
end
-- the pinwheel on its stick (turns about its own Z)
function RoomModels.Pinwheel()
	local out = {}
	for k = 0, 3 do
		local turn = CFrame.Angles(0, 0, k * math.pi / 2)
		out[k + 1] = { CFrame = turn * CFrame.new(0.28, 0.45, 0), Size = Vector3.new(0.5, 0.75, 0.12), Color = k % 2 == 0 and C.Red or C.Cloth }
	end
	return { Frame = CFrame.new(0, 1.75, -0.18), Boxes = out }
end

return RoomModels
