-- WhaleDive: the Land Whale with a pilot (Services.Acts.LandWhale, Controllers.TurretPilots.LandWhale): how it swims under the lane, and where it is on
-- its way through the air. The server and the pilot's own client both run these, so what the pilot sees at once is what the server finds a moment
-- later. Pure maths. P = Act.Pilot of Shared.Turrets.LandWhale.
local PilotMath = require(script.Parent.PilotMath)
local WhaleDive = {}

-- s = { X, Z, Yaw } swims on for dt seconds and turns towards `want`. It never stops: it is a whale. Just under again (`under` seconds) it whips round, or
-- half of the time would go into turning back. At the end of the turret's range (`range` studs from fx, fz) it turns along it.
function WhaleDive.Swim(s, want: number, dt: number, P, under: number, fx: number, fz: number, range: number)
	local x, z = s.X - fx, s.Z - fz
	local out = math.sqrt(x * x + z * z)
	local turn = P.Turn * (1 + P.Whip * math.max(1 - under / P.WhipFor, 0))
	if out > range - P.Rim then
		x, z = x / out, z / out
		local d = PilotMath.Dir(want)
		local k = d.X * x + d.Z * z
		if k > 0 then
			local tx, tz = d.X - x * k, d.Z - z * k
			if tx * tx + tz * tz < 0.04 then -- (straight out: on round the way it is turned already)
				local h = PilotMath.Dir(s.Yaw)
				local side = h.X * -z + h.Z * x < 0 and -1 or 1
				tx, tz = -z * side, x * side
			end
			want = math.atan2(-(tx - 0.35 * x), -(tz - 0.35 * z))
			turn *= 1.7
		end
	end
	s.Yaw = PilotMath.Turn(s.Yaw, want, turn * dt)
	local d = PilotMath.Dir(s.Yaw)
	s.X += d.X * P.Speed * dt
	s.Z += d.Z * P.Speed * dt
	x, z = s.X - fx, s.Z - fz
	out = math.sqrt(x * x + z * z)
	if out > range then s.X, s.Z = fx + x * range / out, fz + z * range / out end
end

-- In the air for u seconds: studs from the hole it came out of to the middle of its shadow; how high its middle is over the ground.
function WhaleDive.Far(P, u: number): number
	return P.First + P.Fly * u
end
function WhaleDive.High(P, u: number): number
	local k = math.clamp(u / P.Air, 0, 1)
	local up = 1 - (1 - math.min(k / 0.42, 1)) ^ 2
	return -20 + (P.Peak + 20) * up - P.Peak * 0.55 * math.max((k - 0.5) / 0.5, 0) ^ 2
end

-- Dropped after u seconds, it lies so many studs from the hole.
function WhaleDive.Lands(P, u: number): number
	return WhaleDive.Far(P, u) + P.Fly * P.Drop * 0.5
end

-- The castle is in the way of some of that, so the server says where it would lie (Services.Acts.LandWhale) after each of LANDS moments in the air, from
-- the first it can drop at to the last; in between it is in between, unless one is before the castle and the next one behind it. lands = { Vector3 }; before the server's word, or without: nil.
WhaleDive.LANDS = 9
function WhaleDive.Moment(P, i: number): number
	return P.Soonest + (P.Air - P.Drop - P.Soonest) * (i - 1) / (WhaleDive.LANDS - 1)
end
function WhaleDive.At(P, lands, u: number): Vector3
	local k = math.clamp((u - P.Soonest) / (P.Air - P.Drop - P.Soonest), 0, 1) * (#lands - 1)
	local i = math.min(math.floor(k) + 1, #lands - 1)
	local a, b = lands[i], lands[i + 1]
	if (a - b).Magnitude > 12 then return k - i + 1 < 0.5 and a or b end
	return a:Lerp(b, k - i + 1)
end

-- how many of a list of { Position } are on a strip: its middle x, z, the way dx, dz it lies, half its length and width
function WhaleDive.On(list, x: number, z: number, dx: number, dz: number, long: number, wide: number): number
	local n = 0
	for _, m in ipairs(list) do
		local ox, oz = m.Position.X - x, m.Position.Z - z
		if math.abs(ox * dx + oz * dz) <= long and math.abs(oz * dx - ox * dz) <= wide then n += 1 end
	end
	return n
end

-- the most of them that any strip like that could lie on, about (tried through a dozen of them, four ways round). free(middle, way) -> the nearest middle
-- that isn't on the castle (only the server knows)
function WhaleDive.Best(list, long: number, wide: number, free): number
	local best = 0
	for i = 1, #list, math.max(1, #list // 12) do
		local p = list[i].Position
		for a = 0, 3 do
			local dx, dz = math.cos(a * math.pi / 4), math.sin(a * math.pi / 4)
			local mid = free and free(p, Vector3.new(dx, 0, dz)) or p
			best = math.max(best, WhaleDive.On(list, mid.X, mid.Z, dx, dz, long, wide))
		end
	end
	return best
end

return WhaleDive
