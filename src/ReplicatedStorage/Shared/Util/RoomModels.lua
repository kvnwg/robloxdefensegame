-- RoomModels: what is loose on a castle's special rooms (Data.CastleRooms): the cook in his hatch, the chimney, the bellows, the
-- sails, the lions' heads. The room itself is a castle part like any other, in any look; these are what one knows it by. Plain
-- boxes, sizes in cubes (0.75 studs) unless a line says studs; each thing is a group of its own with its own frame, so that it can
-- move, and so that its look can be drawn anew without touching anything else. Plain maths, no Instances. Drawn by
-- Controllers.CastleRoomsController (at the castle), Controllers.CastleGhost and Util.CastleSketch users (in your hand, cards).
--
--   Spots(kind, sides, doors, load, n, roofless) -> { { Side, U } }     where its things go on the outside: sides = its own sides that are free
--       (Util.RoomRules Outer), doors = { { side, first cell } }, load = { { x0, y0, z0, x1, y1, z1 } } what hangs there (studs from the middle
--       of the part), n = how many it may have, roofless = something stands on it. U = cubes from the middle of the side. A doorway or a turret
--       in the way: beside it, or on the next side
--   Corner(kind, free, load, last) -> 1..4 or 0    the corner of its roof for its chimney or tank (seen from above: 1 front left, 2 front
--       right, 3 back right, 4 back left), clear of free = { { x0, z0, x1, z1 } } (cells) and of turrets; last = where it was. 0: no room
--   Dress(kind, sides, n, cuts, doors, load, last) -> spots, corner      both for a part of a castle: cuts = its CastleWays Cuts (what of its
--       roof is a hatch or lies under something is taken)
--   Over(room, spots) -> { { side, a, b } } or nil: not a special room      what of its sides they cover (no banner hangs there:
--       Util.CastleShapes ways.Room): cells from that side's left end, looking at it from outside. Both are attributes of its model (Room, RoomSpots)
--   Rect(kind, corner) -> { x0, z0, x1, z1 } or nil           that corner in cells (nobody hangs a turret there)
--   Things(kind, ctx) -> { { Id, K, Frame = CFrame, Boxes = { { CFrame, Size, Color, Glow?, Clear?, Shine? } }, Spin?, With? } }     in the space of
--       the part's cells (Util.CastleBody.Cells), studs. ctx = { Spots, Corner, Serves, Snacks = { snack names on the plates }, Dye }.
--       Spin = it always turns about its own Y, radians a second. With = it moves as the thing with that Id does
--   Dye(style, trim) -> dye       what colour its cloth has (the Kitchen's awning, the sails): the one of the banners it wears
--       (Util.CastleTrim), so they go with the rest of the castle
--   Picture(kind, serves, style, trim) -> ctx     as it is shown on a card and in your hand
--   Boxes(kind, ctx) -> { box }                   all of them in the space of the part
--   Snack(name) -> { box }                        what the cook throws, about its own middle
--   Token(room id) -> { box }                     what stands beside a turret it serves: a bowl, embers, a little pinwheel (studs, foot = 0)
--   Face(kind, side, u) -> CFrame                 the foot of a side of it, looking out (u = cubes from its middle)
--   Hand(kind, ctx) -> Vector3 (in the part's space)      where the cook's snack leaves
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
local PLACE = {
	Kitchen = { Wall = { 14, 4, 15 }, Small = { 8, 7 }, Top = 8 },
	Forge = { Wall = { 16, 0, 14 }, Small = { 8, 7 }, Top = 6 },
	Windmill = { Wall = { 7, 12, 16 }, Back = { 11, 17, 33 } },
	WaterSpout = { Wall = { 11, 4, 15 }, Small = { 5, 5.5 }, Many = true, Top = 8 },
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
		for _, u in ipairs(TRY) do table.insert(tries, { u, wide }) end
		if P.Small then
			table.insert(tries, { -P.Small[2], P.Small[1] })
			table.insert(tries, { P.Small[2], P.Small[1] })
		end
		for _, try in ipairs(tries) do
			local u, wide = try[1], try[2]
			local ok = math.abs(u) + wide / 2 <= math.max(flat / 2 - 1, wide / 2)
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

function RoomModels.Things(kind, ctx)
	local list = {}
	if BUILD[kind] then BUILD[kind](list, ctx) end
	return list
end

function RoomModels.Picture(kind, serves: number?, style: string?, trim: string?)
	local n = serves or 2
	return { Dye = RoomModels.Dye(style, trim), Spots = RoomModels.Spots(kind, { 1, 2, 4, 3 }, {}, {}, n), Corner = PLACE[kind] and PLACE[kind].Top and 3 or 0, Serves = n, Snacks = { "Bun" } }
end

function RoomModels.Boxes(kind, ctx)
	local out = {}
	for _, g in ipairs(RoomModels.Things(kind, ctx)) do
		for _, b in ipairs(g.Boxes) do
			table.insert(out, { Kind = "Solid", CFrame = g.Frame * b.CFrame, Size = b.Size, Color = b.Color, Glow = b.Glow, Clear = b.Clear })
		end
	end
	return out
end

function RoomModels.Hand(kind, ctx): Vector3
	local spot = ctx.Spots[1]
	if not spot then return Vector3.new(0, ROWS / 2 * CUBE + 1, 0) end
	return (face(kind, spot.Side, spot.U) * CFrame.new(1.7 * CUBE, 9.5 * CUBE, -1.6 * CUBE)).Position
end

-- beside the foot of a turret it serves (studs)
local TOKENS = {
	Kitchen = { { 0, 0.3, 0, 1.7, 0.6, 1.7, rgb(214, 74, 62) }, { 0, 0.62, 0, 1.3, 0.2, 1.3, rgb(255, 214, 120) } },
	Forge = { { 0, 0.3, 0, 0.8, 0.6, 0.8, C.Ember, true }, { 0.75, 0.2, 0.2, 0.55, 0.4, 0.55, C.Soot }, { -0.6, 0.2, -0.35, 0.5, 0.4, 0.5, C.Flame, true }, { 0.15, 0.18, -0.75, 0.5, 0.36, 0.5, C.Ember, true } },
	Windmill = { { 0, 0.9, 0, 0.18, 1.8, 0.18, C.Wood } },
}
function RoomModels.Token(kind)
	local out = {}
	for i, s in ipairs(TOKENS[kind] or {}) do
		out[i] = { CFrame = CFrame.new(s[1], s[2], s[3]), Size = Vector3.new(s[4], s[5], s[6]), Color = s[7], Glow = s[8] }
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
