-- SaucerFlight: how the Flying Saucer flies under its pilot's hand (Services.Acts.FlyingSaucer and Controllers.TurretPilots.FlyingSaucer, with the
-- same numbers: Act.Pilot of Shared.Turrets.FlyingSaucer). It hangs on your pointer as if on a spring: it comes after it, a bit late, and swings past.
-- What it lets go of flies on as fast as it was going itself, comes down and slides on through them like a bowling ball.
local SaucerFlight = {}
local STEP = 1 / 60

-- s = { X, Z, VX, VZ }: on its way to x, z for dt seconds
function SaucerFlight.Fly(s, x: number, z: number, dt: number, P)
	while dt > 1e-4 do
		local d = math.min(dt, STEP)
		dt -= d
		local ax, az = (x - s.X) * P.Pull - s.VX * P.Drag, (z - s.Z) * P.Pull - s.VZ * P.Drag
		local a = math.sqrt(ax * ax + az * az)
		if a > P.Push then ax, az = ax * P.Push / a, az * P.Push / a end
		s.VX, s.VZ = s.VX + ax * d, s.VZ + az * d
		local v = math.sqrt(s.VX * s.VX + s.VZ * s.VZ)
		if v > P.Speed then s.VX, s.VZ = s.VX * P.Speed / v, s.VZ * P.Speed / v end
		s.X, s.Z = s.X + s.VX * d, s.Z + s.VZ * d
	end
end

-- where it lands, let go of now, and where it has slid to after that: on along its way, the faster it was the farther
function SaucerFlight.Lands(s, P): (number, number, number, number)
	local x, z = s.X + s.VX * P.Fall, s.Z + s.VZ * P.Fall
	return x, z, x + s.VX * P.Skid, z + s.VZ * P.Skid
end

-- how far it has slid after t seconds on the ground, 0 to 1 (it brakes)
function SaucerFlight.Slid(t: number, P): number
	local u = math.clamp(t / P.Slide, 0, 1)
	return 1 - (1 - u) * (1 - u)
end
-- ...and when it gets so far
function SaucerFlight.When(k: number, P): number
	return P.Slide * (1 - math.sqrt(1 - math.clamp(k, 0, 1)))
end

-- how wide a load hits: n monsters, and the cow
function SaucerFlight.Wide(P, n: number, cow: boolean): number
	return P.Wide + P.WideEach * n + (cow and P.WideCow or 0)
end

-- how many of a list of { Position, R (or Radius) } it gets, sliding from x, z to x2, z2, r studs to either side; each(m, how far along, 0 to 1)
function SaucerFlight.On(list, x: number, z: number, x2: number, z2: number, r: number, each): number
	local dx, dz, n = x2 - x, z2 - z, 0
	local len2 = math.max(dx * dx + dz * dz, 1e-6)
	for _, m in ipairs(list) do
		local px, pz = m.Position.X - x, m.Position.Z - z
		local k = math.clamp((px * dx + pz * dz) / len2, 0, 1)
		local ox, oz, reach = px - dx * k, pz - dz * k, r + (m.R or m.Radius or 2)
		if ox * ox + oz * oz <= reach * reach then
			n += 1
			if each then each(m, k) end
		end
	end
	return n
end

-- the most of them anybody could get, as fast as it flies, about: tried through a dozen of them, six ways round
function SaucerFlight.Best(list, r: number, P): number
	local best, half = 0, P.Speed * P.Skid * 0.45
	for i = 1, #list, math.max(1, #list // 12) do
		local p = list[i].Position
		for a = 0, 5 do
			local dx, dz = math.cos(a * math.pi / 6) * half, math.sin(a * math.pi / 6) * half
			best = math.max(best, SaucerFlight.On(list, p.X - dx, p.Z - dz, p.X + dx, p.Z + dz, r))
		end
	end
	return best
end

return SaucerFlight
