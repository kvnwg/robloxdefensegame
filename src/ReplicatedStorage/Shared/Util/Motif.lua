-- Motif: what a Copycat's pilot can have painted (Services.Acts.Copycat .Pilot and Controllers.TurretPilots.Copycat: the same rule on both sides, so
-- what you point at is what it paints), and a stroke of its brush pulled by hand. Pure.
local Motif = {}

-- a turret that can be played its own way once it is painted (not one that fires its pilot: somebody would have to sit in it). A = the Copycat's Act.
function Motif.Can(item, A): boolean
	local act = item and item.Act
	return act ~= nil and act.Pilot ~= nil and not act.Rider and not A.Never[item.Id]
end

-- which of `list` ({ X, Y, Z } each) is nearest to a place on the ground: its number, nil when there are none. One over the other: the upper one.
function Motif.Near(list, x: number, z: number): number?
	local best, far
	for i, e in ipairs(list) do
		local d = math.sqrt((e.X - x) ^ 2 + (e.Z - z) ^ 2)
		if not best or d < far - 0.75 or d < far + 0.75 and e.Y > list[best].Y + 1 then best, far = i, d end
	end
	return best
end

-- from where you pressed to where you let go: at least P.Short studs, at most P.Long, and a mere click lies across the way from (fx, fz)
function Motif.Stroke(P, ax: number, az: number, bx: number, bz: number, fx: number, fz: number): (number, number, number, number)
	local dx, dz = bx - ax, bz - az
	local far = math.sqrt(dx * dx + dz * dz)
	if far < 2 then
		dx, dz = -(az - fz), ax - fx
		local d = math.max(math.sqrt(dx * dx + dz * dz), 0.1)
		dx, dz = dx / d * P.Short / 2, dz / d * P.Short / 2
		return ax - dx, az - dz, ax + dx, az + dz
	end
	local k = math.clamp(far, P.Short, P.Long) / far
	return ax, az, ax + dx * k, az + dz * k
end

-- how many of `points` ({ X, Z }) a stroke of that width passes over
function Motif.On(points, ax: number, az: number, bx: number, bz: number, wide: number): number
	local dx, dz, n = bx - ax, bz - az, 0
	local len2 = math.max(dx * dx + dz * dz, 1e-6)
	for _, p in ipairs(points) do
		local k = math.clamp(((p.X - ax) * dx + (p.Z - az) * dz) / len2, 0, 1)
		if (ax + dx * k - p.X) ^ 2 + (az + dz * k - p.Z) ^ 2 <= (wide / 2) ^ 2 then n += 1 end
	end
	return n
end

-- the best stroke there is: through the thickest of them (x, z), the way that has most of them on it -> ax, az, bx, bz, how many
function Motif.Best(P, points, x: number, z: number, wide: number): (number, number, number, number, number)
	local best, ax, az, bx, bz = -1, x, z, x, z
	for i = 0, 7 do
		local a = math.pi * i / 8
		local dx, dz = math.sin(a) * P.Long / 2, math.cos(a) * P.Long / 2
		local n = Motif.On(points, x - dx, z - dz, x + dx, z + dz, wide)
		if n > best then best, ax, az, bx, bz = n, x - dx, z - dz, x + dx, z + dz end
	end
	return ax, az, bx, bz, best
end

return Motif
