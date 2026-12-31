-- MountMath: where a turret sits when it hangs on the side of a structure or stands on its top (user request 2026-12-31,
-- "make sure u add palces to actually put the turrets, let turrets stick to sides of walls"). Numbers only, no
-- Instances: PlacementRules (MountAt, MountPlacement) reads the placed things and asks this module, the same on the
-- server and in the build preview. Tuning: GameConfig.Placement.Mounts. Tests: tools/castle/mount_tests.luau.
--
-- A mount = { Face, U, V } in the structure's own space, whichever way the structure is turned:
--   Face  "+X", "-X", "+Z", "-Z": that side of the hitbox (a room's door is in "-Z"); "Top": its flat top
--   U     studs along the side from its middle (sides "+X" / "-X": along Z, sides "+Z" / "-Z": along X; Top: along X)
--   V     sides: how high the turret's floor is above the structure's floor; Top: studs along Z from the middle
--   Both sit on the grid (Mounts.Grid), counted from the middle of the side (of the room, on a fortress).
-- A host = what the turret hangs on: { X, Y, Z (its size), Mode = "All" | "Top", Inset (Mounts.TopInset),
--   Door = { W, H }? (the way in through "-Z", H = the opening's top above the floor),
--   Cells = a fortress's rooms { { Index, X, Z, Half, H (how high it stands now), Down, Face (degrees its door is turned
--   from "-Z"), Door, Parapet (true: one sticks out under its roof) } }? }
--   A castle part (Util.CastleBody.Host) has instead Doors = { { Face, U (its middle), W, H } }, as many as it has;
--   Keep = { { x0, z0, x1, z1 } }: places on its top that stay free (in front of a door, over a ladder); Flat = how much of
--   the middle of a side is flat enough to hang something on (a round tower)
-- foot = the turret's width, tall = its height.
--
--   Clean(m) -> a mount with nothing else in it, or nil (what a client sends or a checkpoint holds)
--   Yaw(face) -> degrees the turret is turned from the structure, so its back is to the wall
--   Fit(host, foot, m) -> the nearest mount a turret this wide can have there, its room (fortress) | nil, reason
--   Same(a, b) -> true if they are the same place
--   Spot(host, m, foot, tall) -> x, floorY, z: the turret's floor middle in the structure's space, y from its floor;
--     and how far its back stands off the wall (a tower's parapet)
--   CellOf(host, m) -> the fortress room it is on (standing or not) | nil
--   OverDoor(host, m, foot) -> true if the turret or its bracket would hang in front of a door
--   At(host, foot, x, y, z, nx, ny, nz) -> the mount for a point on the structure (y from its floor) and the way the
--     surface there faces | nil
--   Hit(host, ox, oy, oz, dx, dy, dz) -> t, nx, ny, nz: where a ray first meets the structure (room by room on a
--     fortress: its hitbox is as high as its highest tower) | nil
--   Drop(foot) -> how far the bracket reaches down under the turret's floor, the shelf's part of it

local M = require(script.Parent.Parent:WaitForChild("Data"):WaitForChild("GameConfig")).Placement.Mounts

local MountMath = {}

-- each side: the way out (x, z) and the turret's yaw (as the wall slots: the turret looks away from the wall)
local SIDES = {
	["+X"] = { X = 1, Z = 0, Yaw = -90 },
	["-X"] = { X = -1, Z = 0, Yaw = 90 },
	["+Z"] = { X = 0, Z = 1, Yaw = 180 },
	["-Z"] = { X = 0, Z = -1, Yaw = 0 },
}
local BIG = 1e4 -- no structure is anywhere near this wide: a bigger number is junk
local EPS = 0.02

local function number(v): boolean
	return type(v) == "number" and v == v and math.abs(v) < BIG
end

function MountMath.Clean(m)
	if type(m) ~= "table" then return nil end
	local face, u, v = m.Face, m.U, m.V
	if type(face) ~= "string" or not (SIDES[face] or face == "Top") or not number(u) or not number(v) then return nil end
	return { Face = face, U = u, V = v }
end

function MountMath.Yaw(face: string): number
	return SIDES[face] and SIDES[face].Yaw or 0
end

function MountMath.IsSide(face: string): boolean
	return SIDES[face] ~= nil
end

function MountMath.Same(a, b): boolean
	return a ~= nil and b ~= nil and a.Face == b.Face and math.abs(a.U - b.U) <= EPS and math.abs(a.V - b.V) <= EPS
end

-- v on the grid counted from c, at most room studs from it (room < 0: only c fits)
local function snap(v: number, c: number, room: number): number
	local g = M.Grid or 1
	local steps = math.floor(math.max(room, 0) / g + 1e-6)
	return c + math.clamp(math.floor((v - c) / g + 0.5), -steps, steps) * g
end

-- the fortress room a point of a side (along = U) or of the top (x, z) belongs to: the nearest one
local function cellFor(host, side, x: number, z: number)
	local best, bestD
	for _, c in ipairs(host.Cells) do
		-- a side belongs to the row of rooms along it
		local outer = not side or math.abs(c.X * side.X + c.Z * side.Z + c.Half - (side.X ~= 0 and host.X or host.Z) / 2) < 0.1
		if outer then
			local dx = (side and side.X ~= 0) and 0 or math.max(math.abs(x - c.X) - c.Half, 0)
			local dz = (side and side.Z ~= 0) and 0 or math.max(math.abs(z - c.Z) - c.Half, 0)
			local d = dx * dx + dz * dz
			if not bestD or d < bestD - 1e-6 then best, bestD = c, d end
		end
	end
	return best
end

function MountMath.Fit(host, foot: number, m)
	if not host or not m or not M.Enabled then return nil, "Turrets can't go there" end
	local side = SIDES[m.Face]
	if side and host.Mode ~= "All" then return nil, "Turrets only go on top of this" end
	local x, z, w, d, h = 0, 0, host.X, host.Z, host.Y
	local cell
	if host.Cells then
		cell = cellFor(host, side, m.U, side and m.U or m.V)
		if not cell then return nil, "Turrets can't go there" end
		if cell.Down then return nil, "That room has fallen" end
		x, z, w, d, h = cell.X, cell.Z, 2 * cell.Half, 2 * cell.Half, cell.H
	end
	if not side then
		local inset = host.Inset or 0
		return { Face = "Top", U = snap(m.U, x, (w - foot) / 2 - inset), V = snap(m.V, z, (d - foot) / 2 - inset) }, cell
	end
	local along, wide = x, w
	if side.X ~= 0 then along, wide = z, d end
	if host.Flat then wide = math.min(wide, host.Flat) end
	local g = M.Grid or 1
	local v = math.clamp(math.floor(m.V / g + 0.5) * g, math.min(M.MinHeight, h), h)
	return { Face = m.Face, U = snap(m.U, along, (wide - foot) / 2), V = v }, cell
end

function MountMath.Drop(foot: number): (number, number)
	local B = M.Bracket
	local shelf = math.clamp(foot * B.Shelf, B.ShelfMin, B.ShelfMax)
	return shelf + math.clamp(foot * B.Corbel, B.CorbelMin, B.CorbelMax), shelf
end

-- the room of a mount that Fit made (nil: not a fortress)
function MountMath.CellOf(host, m)
	if not host.Cells then return nil end
	return cellFor(host, SIDES[m.Face], m.U, SIDES[m.Face] and m.U or m.V)
end
local cellOf = MountMath.CellOf

function MountMath.Spot(host, m, foot: number, tall: number)
	local side = SIDES[m.Face]
	local cell = cellOf(host, m)
	if not side then return m.U, cell and cell.H or host.Y, m.V, 0 end
	local off = 0
	local P = M.Parapet
	if cell and cell.Parapet and P and m.V + tall > cell.H - P.From then off = P.Out end
	local out = off + foot / 2
	if side.X ~= 0 then return side.X * (host.X / 2 + out), m.V, m.U, off end
	return m.U, m.V, side.Z * (host.Z / 2 + out), off
end

function MountMath.OverDoor(host, m, foot: number): boolean
	local side = SIDES[m.Face]
	if not side then
		for _, k in ipairs(host.Keep or {}) do
			local r = foot / 2
			if m.U + r > k[1] and m.U - r < k[3] and m.V + r > k[2] and m.V - r < k[4] then return true end
		end
		return false
	end
	for _, o in ipairs(host.Doors or {}) do
		if o.Face == m.Face and math.abs(m.U - o.U) < foot / 2 + o.W / 2 + M.DoorMargin and m.V - MountMath.Drop(foot) < o.H then return true end
	end
	local door, at, yaw = host.Door, 0, 0 -- a plain room's door is in "-Z"
	if host.Cells then
		local cell = cellOf(host, m)
		if not cell then return false end
		door, yaw = cell.Door, cell.Face or 0
		at = side.X ~= 0 and cell.Z or cell.X
	end
	if not door then return false end
	-- the way a door turned by yaw faces (yaw 0: -Z)
	local r = math.rad(yaw)
	if -math.sin(r) * side.X - math.cos(r) * side.Z < 0.5 then return false end
	return math.abs(m.U - at) < foot / 2 + door.W / 2 + M.DoorMargin and m.V - MountMath.Drop(foot) < door.H
end

function MountMath.At(host, foot: number, x: number, y: number, z: number, nx: number, ny: number, nz: number)
	if not host then return nil end
	local face
	if math.abs(ny) > 0.7 then
		if ny < 0 then return nil end -- (looking up at the underside)
		face = "Top"
	elseif math.abs(nx) >= math.abs(nz) then
		face = nx >= 0 and "+X" or "-X"
	else
		face = nz >= 0 and "+Z" or "-Z"
	end
	if face == "Top" then
		return MountMath.Fit(host, foot, { Face = face, U = x, V = z })
	end
	-- a wall between a fortress's rooms (a low room beside a tower) is not one of its sides
	local s = SIDES[face]
	local depth = s.X ~= 0 and host.X / 2 - x * s.X or host.Z / 2 - z * s.Z
	if depth > 1 then return nil, "Turrets go on the outside of a wall or on top" end
	return MountMath.Fit(host, foot, { Face = face, U = s.X ~= 0 and z or x, V = y })
end

-- a ray against one box standing on y = 0: the entry distance and the side it comes in by
local function rayBox(cx, cz, hx, h, hz, ox, oy, oz, dx, dy, dz)
	local t0, t1 = 0, math.huge
	local nx, ny, nz = 0, 0, 0
	for i = 1, 3 do
		local o = i == 1 and ox - cx or i == 2 and oy - h / 2 or oz - cz
		local d = i == 1 and dx or i == 2 and dy or dz
		local half = i == 1 and hx or i == 2 and h / 2 or hz
		if math.abs(d) < 1e-9 then
			if math.abs(o) > half then return nil end
		else
			local a, b = (-half - o) / d, (half - o) / d
			if a > b then a, b = b, a end
			if a > t0 then
				t0 = a
				local s = d > 0 and -1 or 1
				nx, ny, nz = i == 1 and s or 0, i == 2 and s or 0, i == 3 and s or 0
			end
			t1 = math.min(t1, b)
			if t0 > t1 then return nil end
		end
	end
	if nx == 0 and ny == 0 and nz == 0 then return nil end -- the ray starts inside
	return t0, nx, ny, nz
end

function MountMath.Hit(host, ox, oy, oz, dx, dy, dz)
	if not host.Cells then return rayBox(0, 0, host.X / 2, host.Y, host.Z / 2, ox, oy, oz, dx, dy, dz) end
	local bt, bx, by, bz
	for _, c in ipairs(host.Cells) do
		if not c.Down then
			local t, nx, ny, nz = rayBox(c.X, c.Z, c.Half, c.H, c.Half, ox, oy, oz, dx, dy, dz)
			if t and (not bt or t < bt) then bt, bx, by, bz = t, nx, ny, nz end
		end
	end
	return bt, bx, by, bz
end

return MountMath
