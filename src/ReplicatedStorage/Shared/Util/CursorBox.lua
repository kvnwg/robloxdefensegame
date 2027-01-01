-- CursorBox: the box The Cursor's pilot pulls open over the ground (Services.Acts.TheCursor Pilot, Controllers.TurretPilots.TheCursor): from the corner where the
-- button went down to where the pointer is, never wider or deeper than Act.Wide and Act.Deep. `way` is the way it is deep: out from the turret, up on the pilot's screen. The
-- server and the pilot's own client both ask here who is in it. Pure maths.
local V3 = Vector3.new
local CursorBox = {}

-- Which way is up on the screen: the picture only turns when the pointer (x, z from the foot) gets more than `loose` degrees off the middle of it, and the box
-- lies as the picture does. way = as it was -> as it is now
function CursorBox.Turn(way: Vector3, x: number, z: number, loose: number): Vector3
	local d = math.sqrt(x * x + z * z)
	if d < 4 then return way end
	local off = math.atan2(way.X * z - way.Z * x, way.X * x + way.Z * z)
	local over = math.abs(off) - math.rad(loose)
	if over <= 0 then return way end
	local a = math.sign(off) * over
	return V3(way.X * math.cos(a) - way.Z * math.sin(a), 0, way.X * math.sin(a) + way.Z * math.cos(a)).Unit
end

-- corner a, pointer b -> { Mid, Way, Side, W, D (whole width and depth), DX, DZ (from the corner: across, along; signed) }
function CursorBox.Of(a: Vector3, b: Vector3, way: Vector3, A)
	local side = V3(-way.Z, 0, way.X)
	local d = b - a
	local x = math.clamp(d.X * side.X + d.Z * side.Z, -A.Wide, A.Wide)
	local z = math.clamp(d.X * way.X + d.Z * way.Z, -A.Deep, A.Deep)
	return { Mid = a + side * (x / 2) + way * (z / 2), Way = way, Side = side, W = math.abs(x), D = math.abs(z), DX = x, DZ = z }
end

-- those of a list ({ Position, R or Radius }) that stand in it, half in is in
function CursorBox.In(list, box)
	local out = {}
	local mid, way, side = box.Mid, box.Way, box.Side
	for _, m in ipairs(list) do
		local x, z = m.Position.X - mid.X, m.Position.Z - mid.Z
		local r = (m.R or m.Radius) * 0.5
		if math.abs(x * way.X + z * way.Z) <= box.D / 2 + r and math.abs(x * side.X + z * side.Z) <= box.W / 2 + r then table.insert(out, m) end
	end
	return out
end

-- how many the best box there is would hold, as big as it gets (looked for round TRIES of them)
local TRIES = 24
function CursorBox.Best(list, way: Vector3, A): number
	local best = 0
	local box = { Way = way, Side = V3(-way.Z, 0, way.X), W = A.Wide, D = A.Deep }
	local step = math.max(#list // TRIES, 1)
	for i = 1, #list, step do
		box.Mid = list[i].Position
		best = math.max(best, #CursorBox.In(list, box))
	end
	return best
end

return CursorBox
