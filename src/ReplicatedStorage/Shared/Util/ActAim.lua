-- ActAim: where turret acts (Services.Acts) throw things so that they meet somebody when they come down.
--   Lead(m, seconds) -> the spot a monster will be at by then (one that is hitting something stays where it is)
--   Crowd(t, m, radius, seconds) -> the middle of the monsters within radius studs of m, by then. t = the act's.
--   Grab(t, point, radius) -> the monster nearest to a point, or nil (a gunner may point between two).
--   Clear(t, p, r, a?, b?) -> where something big can come down near p without lying on the castle: p moved out, the shortest way, until
--     nothing that is built is within r studs of it (of the whole strip from p + a to p + b, when it is long).
--   Over(t, p) -> is p above the building it stands on? Nothing that lies beside the building reaches who hovers there.
--   Thick(t, radius) -> where the thickest crowd is, for something big that is laid beside the building, or up over it; the monster in it.
--   Floor(t, p) -> the place under p: on top of what is built there (below p), else on the ground; is it built?
--   Roof(t, from, dir, length, r) -> the way (corners, Util.ActPath) of something r wide that rolls over the roofs at from's height: until they
--     end, or something stands higher.
--   Deck(t, p, length, r) -> that way over the roof it stands on, towards who hovers over it; nil: p isn't up there, it goes round by the ground.
--   Wall(t, p) -> studs from p to the nearest wall, and the way straight off it: how something big walks along the castle.
local ActPath = require(script.Parent:WaitForChild("ActPath"))
local ActAim = {}
local V3 = Vector3.new

function ActAim.Lead(m, seconds: number): Vector3
	if m.Target or not m.Facing or m.Held then return m.Position end
	return m.Position + m.Facing * (m.Speed * seconds)
end

function ActAim.Crowd(t, m, radius: number, seconds: number): Vector3
	local sum, n = Vector3.zero, 0
	for _, o in ipairs(t:Near(m.Position, radius)) do
		sum += ActAim.Lead(o, seconds)
		n += 1
	end
	return n > 0 and sum / n or ActAim.Lead(m, seconds)
end

function ActAim.Grab(t, point: Vector3, radius: number)
	local best, bestD
	for _, m in ipairs(t:Near(point, radius)) do
		local d = Vector3.new(m.Position.X - point.X, 0, m.Position.Z - point.Z).Magnitude
		if d < (bestD or math.huge) then best, bestD = m, d end
	end
	return best
end

---------------------------------------------------------------- over its own building
function ActAim.Over(t, p: Vector3): boolean
	local d = V3(p.X - t.Foot.X, 0, p.Z - t.Foot.Z)
	local e = t:Edge(d.Magnitude > 0.1 and d.Unit or t.Front) - t.Foot
	return p.Y > t.Foot.Y and d.Magnitude < V3(e.X, 0, e.Z).Magnitude
end

-- Whoever hovers over the building has all who stand round it for neighbours, so it is them only when more are up there than round it.
-- A gunner says it themselves.
function ActAim.Thick(t, radius: number): (Vector3?, any)
	local m, aim = t:Pick("Pack", radius)
	if not aim or t:Manned() or not ActAim.Over(t, aim) then return aim, m end
	local round, up = {}, 0
	for _, m in ipairs(t:Seen()) do
		if ActAim.Over(t, m.Position) then up += 1 else table.insert(round, m) end
	end
	if up > #round then return aim, m end
	m, aim = t:Pick("Pack", radius, round)
	return aim, m
end

---------------------------------------------------------------- off the castle
-- flat, from a box (a structure's, Util.TurretSight) to a point: studs (below 0: it is inside), and the way out
local function off(b, x: number, z: number): (number, number, number)
	local ox, oz = x - b.X, z - b.Z
	local u, v = ox * b.UX + oz * b.UZ, ox * b.VX + oz * b.VZ
	local su, sv = u < 0 and -1 or 1, v < 0 and -1 or 1
	local du, dv = math.abs(u) - b.HX, math.abs(v) - b.HZ
	if du <= 0 and dv <= 0 then
		if du > dv then return du, b.UX * su, b.UZ * su end
		return dv, b.VX * sv, b.VZ * sv
	end
	du, dv = math.max(du, 0) * su, math.max(dv, 0) * sv
	local d = math.sqrt(du * du + dv * dv)
	return d, (b.UX * du + b.VX * dv) / d, (b.UZ * du + b.VZ * dv) / d
end

local SAME = 0.6 -- roofs that differ by less are one
function ActAim.Floor(t, p: Vector3): (Vector3, boolean)
	local y
	for _, b in ipairs(t._boxes) do
		if b.Y1 <= p.Y and b.Y1 > (y or -math.huge) and off(b, p.X, p.Z) <= 0 then y = b.Y1 end
	end
	return y and V3(p.X, y, p.Z) or t:Ground(p.X, p.Z), y ~= nil
end

function ActAim.Roof(t, from: Vector3, dir: Vector3, length: number, r: number)
	local d = V3(dir.X, 0, dir.Z).Unit
	local far = 0
	for _ = 1, 8 do -- (from one roof onto the next)
		local before = far
		for _, b in ipairs(t._boxes) do
			if math.abs(b.Y1 - from.Y) < SAME then
				local t0, t1 = ActPath.RayBox(b, from.X, from.Z, d.X, d.Z, 0)
				if t0 and t0 <= far + SAME and t1 > far then far = t1 end
			end
		end
		if far == before then break end
	end
	far = math.min(far, length)
	return { from, from + d * (ActPath.Ray(t._boxes, from.X, from.Y + r, from.Z, d.X, d.Z, far, r) or far) }
end

function ActAim.Deck(t, p: Vector3, length: number, r: number)
	local foot = t.Foot
	if p.Y <= foot.Y then return nil end
	local d = V3(p.X - foot.X, 0, p.Z - foot.Z)
	local dir = d.Magnitude > 0.1 and d.Unit or t.Front
	-- (from beside the turret, or from right under them)
	local out = math.min(math.max(t.Obj.Size.X, t.Obj.Size.Z) / 2 + 0.7 * r, d.Magnitude)
	local from, built = ActAim.Floor(t, foot + dir * out + V3(0, SAME, 0))
	if not built or foot.Y - from.Y > SAME then return nil end
	local way = ActAim.Roof(t, from, dir, length, r)
	return out + (way[2] - from).Magnitude + r >= d.Magnitude and way or nil
end

function ActAim.Wall(t, p: Vector3): (number, Vector3)
	-- (the turret itself stands there too)
	local v = V3(p.X - t.Foot.X, 0, p.Z - t.Foot.Z)
	local d, out = v.Magnitude - math.max(t.Obj.Size.X, t.Obj.Size.Z) / 2, v.Magnitude > 0.1 and v.Unit or t.Front
	for _, b in ipairs(t._boxes) do
		local e, x, z = off(b, p.X, p.Z)
		if e < d then d, out = e, V3(x, 0, z) end
	end
	return d, out
end

-- How far, and which way, a strip of circles (r wide, row = where each is from the middle) has to go to be off a box: 0 when it is.
local function push(b, x: number, z: number, row, r: number): (number, number, number)
	local deep, nx, nz, on = 0, 0, 0, false
	local _, gx, gz = off(b, x, z)
	for _, c in ipairs(row) do
		local d, ex, ez = off(b, x + c.X, z + c.Z)
		if d < r then
			on = on or d <= 0 or ex * gx + ez * gz < 0
			if r - d > deep then deep, nx, nz = r - d, ex, ez end
		end
	end
	if not on or #row == 1 then return deep, nx, nz end
	-- (an end of it is on the box, or past it on the other side: all of it goes back to the side its middle is on)
	local ox, oz = x - b.X, z - b.Z
	local u, v = ox * b.UX + oz * b.UZ, ox * b.VX + oz * b.VZ
	local best = math.huge
	local function try(mid, half, ax, az)
		if math.abs(mid) <= half then return end
		local s = mid < 0 and -1 or 1
		local least = math.huge
		for _, c in ipairs(row) do least = math.min(least, s * (mid + c.X * ax + c.Z * az)) end
		if half + r - least < best then best, nx, nz = half + r - least, ax * s, az * s end
	end
	try(u, b.HX, b.UX, b.UZ)
	try(v, b.HZ, b.VX, b.VZ)
	return best < math.huge and best or deep, nx, nz
end

local TRIES = 16
function ActAim.Clear(t, p: Vector3, r: number, a: Vector3?, b: Vector3?): Vector3
	-- (first out of what it stands on, the way it aims, so that it never comes out behind the castle)
	local d = V3(p.X - t.Foot.X, 0, p.Z - t.Foot.Z)
	local dir = d.Magnitude > 0.5 and d.Unit or t.Front
	local e = t:Edge(dir) - t.Foot
	local from = t.Foot + dir * math.max(d.Magnitude, V3(e.X, 0, e.Z).Magnitude)
	a, b = a or Vector3.zero, b or Vector3.zero
	local n = math.ceil((b - a).Magnitude / (0.7 * r)) + 1
	local row = {}
	for i = 1, n do row[i] = n > 1 and a:Lerp(b, (i - 1) / (n - 1)) or a end
	local boxes, reach = {}, 2 * r + math.max(a.Magnitude, b.Magnitude) + 30
	for _, box in ipairs(t._boxes) do
		if off(box, from.X, from.Z) < reach then table.insert(boxes, box) end
	end
	-- (the turret itself, when it stands on the ground)
	local half = math.max(t.Obj.Size.X, t.Obj.Size.Z) / 2
	table.insert(boxes, { X = t.Foot.X, Z = t.Foot.Z, UX = t.Front.X, UZ = t.Front.Z, VX = -t.Front.Z, VZ = t.Front.X, HX = half, HZ = half })
	local x, z = from.X, from.Z
	for _ = 1, TRIES do
		local far, nx, nz = 0.05, 0, 0
		for _, box in ipairs(boxes) do
			local f, ex, ez = push(box, x, z, row, r)
			if f > far then far, nx, nz = f, ex, ez end
		end
		if nx == 0 and nz == 0 then break end
		x, z = x + nx * far, z + nz * far
	end
	return t:Ground(x, z)
end

return ActAim
