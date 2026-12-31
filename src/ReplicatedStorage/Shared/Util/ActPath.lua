-- ActPath: paths over the ground for what turrets roll, throw and slide (boulders, snowballs, logs, bananas): straight
-- pieces that bounce off or stop at the sight boxes of structures (Util.TurretSight). The server works a path out once,
-- sends its corners in a show message, and both sides ask At for the same spot at the same time. Pure maths.
--   Ray(boxes, x, y, z, dx, dz, max, r?, skip?) -> distance, nx, nz   the first box something r wide meets at height y, moving
--        flat along (dx, dz) (a unit vector), or nil. A box it starts inside, and those in skip (by box Key), don't count.
--   Make(boxes, from, dir, length, o) -> { Vector3 }   corners of a path `length` studs long; o = { R, Bounces, Skip, Lift,
--        GroundY(x, z) }: at most Bounces bounces, then it ends at the wall. Points lie on the ground.
--   Length(points) -> studs     At(points, d) -> the point d studs along it, its flat direction, the piece it is on
local ActPath = {}
local V3 = Vector3.new

-- a flat ray against one upright box, turned like the structure (TurretSight box fields); r widens the box
local function rayBox(b, x, z, dx, dz, r)
	local ox, oz = x - b.X, z - b.Z
	local pu, pv = ox * b.UX + oz * b.UZ, ox * b.VX + oz * b.VZ
	local du, dv = dx * b.UX + dz * b.UZ, dx * b.VX + dz * b.VZ
	local t0, t1, side, axis = -math.huge, math.huge, 0, 0
	for k = 1, 2 do
		local p, d, h
		if k == 1 then p, d, h = pu, du, b.HX + r else p, d, h = pv, dv, b.HZ + r end
		if math.abs(d) < 1e-9 then
			if math.abs(p) > h then return nil end
		else
			local a, c = (-h - p) / d, (h - p) / d
			if a > c then a, c = c, a end
			if a > t0 then t0, axis, side = a, k, d > 0 and -1 or 1 end
			if c < t1 then t1 = c end
		end
	end
	if t0 > t1 or t1 < 0 then return nil end
	if axis == 1 then return t0, t1, b.UX * side, b.UZ * side end
	return t0, t1, b.VX * side, b.VZ * side
end
ActPath.RayBox = rayBox

function ActPath.Ray(boxes, x: number, y: number, z: number, dx: number, dz: number, max: number, r: number?, skip): (number?, number?, number?)
	local best, nx, nz = max, nil, nil
	r = r or 0
	for _, b in ipairs(boxes) do
		if y <= b.Y1 and y >= b.Y0 - r and not (skip and skip[b.Key]) then
			local a, _, ax, az = rayBox(b, x, z, dx, dz, r)
			if a and a >= 0 and a < best then best, nx, nz = a, ax, az end
		end
	end
	if not nx then return nil end
	return best, nx, nz
end

function ActPath.Make(boxes, from: Vector3, dir: Vector3, length: number, o)
	local groundY = o.GroundY
	local function on(x, z) return V3(x, groundY(x, z), z) end
	local x, z = from.X, from.Z
	local m = math.sqrt(dir.X * dir.X + dir.Z * dir.Z)
	local dx, dz = 0, -1
	if m > 1e-6 then dx, dz = dir.X / m, dir.Z / m end
	local points, left, bounces = { on(x, z) }, length, o.Bounces or 0
	local r = o.R or 1
	while left > 0.05 and #points < 12 do
		local d, nx, nz = ActPath.Ray(boxes, x, points[#points].Y + (o.Lift or r), z, dx, dz, left, r, o.Skip)
		if not d then
			table.insert(points, on(x + dx * left, z + dz * left))
			break
		end
		d = math.max(d - 0.05, 0)
		x, z, left = x + dx * d, z + dz * d, left - d
		table.insert(points, on(x, z))
		if bounces <= 0 then break end
		bounces -= 1
		local k = 2 * (dx * nx + dz * nz)
		dx, dz = dx - nx * k, dz - nz * k
	end
	if #points == 1 then points[2] = points[1] end
	return points
end

function ActPath.Length(points): number
	local n = 0
	for i = 2, #points do n += (points[i] - points[i - 1]).Magnitude end
	return n
end

function ActPath.At(points, d: number): (Vector3, Vector3, number)
	local last = #points
	for i = 2, last do
		local v = points[i] - points[i - 1]
		local m = v.Magnitude
		if d <= m or i == last then
			local k = m > 1e-6 and math.clamp(d / m, 0, 1) or 1
			local f = math.sqrt(v.X * v.X + v.Z * v.Z)
			return points[i - 1] + v * k, f > 1e-6 and V3(v.X / f, 0, v.Z / f) or V3(0, 0, -1), i - 1
		end
		d -= m
	end
	return points[1], V3(0, 0, -1), 1
end

return ActPath
