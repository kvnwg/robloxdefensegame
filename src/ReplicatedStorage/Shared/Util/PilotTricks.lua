-- PilotTricks: what the turrets of Legendary rank and up do while they are piloted (Util.PilotMath and PilotMoves have what several ways share):
-- the cat after the laser dot, the baby that has to burp, the trail of coins into a mouth. The server and the pilot's own client both run
-- these, so what the pilot sees at once is what the server finds a moment later. Pure maths, studs from the turret's foot; numbers: the turret's Act.Pilot.
local PilotMath = require(script.Parent.PilotMath)
local PilotTricks = {}
local BIT = 1 / 60 -- (longer steps are cut up: the same at 30 and at 60 frames a second)

-- a step of dx, dz; hit as in PilotMath.Roll: along a wall it slides, and what went into the wall is gone from its speed
local function slide(s, dx: number, dz: number, hit)
	for _ = 1, 2 do
		local far = math.sqrt(dx * dx + dz * dz)
		if far < 1e-6 then return end
		local ux, uz = dx / far, dz / far
		local d, nx, nz
		if hit then d, nx, nz = hit(s.X, s.Z, ux, uz, far) end
		if not d then
			s.X += dx
			s.Z += dz
			return
		end
		d = math.clamp(d - 0.02, 0, far)
		s.X += ux * d
		s.Z += uz * d
		local into, back = (ux * nx + uz * nz) * (far - d), s.VX * nx + s.VZ * nz
		dx, dz = ux * (far - d) - nx * into, uz * (far - d) - nz * into
		if back < 0 then s.VX, s.VZ = s.VX - nx * back, s.VZ - nz * back end
	end
end

-- s = { X, Z, VX, VZ, Yaw }: runs after the point x, z as fast as it dares (P.Run studs a second; near it P.Brake for each stud there is left),
-- but its paws only hold so much (P.Grip): it runs past, skids and turns round. s.Skid = 0 to 1, how much it slides.
local function chase(s, x: number, z: number, dt: number, P, hit)
	local dx, dz = x - s.X, z - s.Z
	local far = math.sqrt(dx * dx + dz * dz)
	local go = far > 0.05 and math.min(P.Run, far * P.Brake) / far or 0
	local ax, az = dx * go - s.VX, dz * go - s.VZ
	local want, most = math.sqrt(ax * ax + az * az), P.Grip * dt
	s.Skid += (math.clamp((want - most * 3) / P.Run, 0, 1) - s.Skid) * math.min(dt * 14, 1)
	if want > most then ax, az = ax * most / want, az * most / want end
	s.VX += ax
	s.VZ += az
	slide(s, s.VX * dt, s.VZ * dt, hit)
	-- it looks where it runs, and at the dot when it stands
	local v = s.VX * s.VX + s.VZ * s.VZ
	local look = v > 36 and Vector3.new(s.VX, 0, s.VZ) or far > 1 and Vector3.new(dx, 0, dz) or nil
	if look then s.Yaw = PilotMath.Turn(s.Yaw, PilotMath.Yaw(look), P.Turn * dt) end
end

-- The cat that follows a dot: C = PilotTricks.Cat(x, z, yaw, now, until when it is still jumping down).
-- C.Do = "Down", "Run" (after the dot; C.Tease goes from 0 to 1 the more the dot runs away from it), "Wiggle" (the dot has stood still: it has
-- made up its mind, C.To), "Air", "Lie" (until the dot runs again). C.Till = when that is over.
function PilotTricks.Cat(x: number, z: number, yaw: number, now: number, till: number)
	return { X = x, Z = z, VX = 0, VZ = 0, Yaw = yaw, Skid = 0, Do = "Down", Since = now, Till = till, Tease = 0, Ran = 0, DotX = x, DotZ = z, DotAt = now, WasX = x, WasZ = z }
end

-- Next to a wall she comes down along it, and clear of it: from tx, tz (studs from the foot) and the way she looks -> where and how she lies.
local function room(tx: number, tz: number, yaw: number, P, hit): (number, number, number)
	local near, nx, nz = P.Room, 0, 0
	for i = 0, 7 do
		local a = i * math.pi / 4
		local dx, dz = math.cos(a), math.sin(a)
		local d, ex, ez = hit(tx, tz, dx, dz, near * 1.5)
		if d then
			local off = d * -(dx * ex + dz * ez) -- (straight to it)
			if off < near then near, nx, nz = off, ex, ez end
		end
	end
	if near >= P.Room then return tx, tz, yaw end
	local out = P.Room - near
	out = math.min(out, hit(tx, tz, nx, nz, out) or out)
	local along = Vector3.new(-nz, 0, nx)
	if along:Dot(PilotMath.Dir(yaw)) < 0 then along = -along end
	return tx + nx * out, tz + nz * out, PilotMath.Yaw(along)
end

-- One step; x, z = the dot. Returns what just began: "Run", "Wiggle", "Air", "Lie", or nil.
function PilotTricks.CatStep(C, x: number, z: number, now: number, dt: number, P, hit): string?
	-- how long the dot has stood still (more or less: a hand trembles)
	local mx, mz = x - C.DotX, z - C.DotZ
	if mx * mx + mz * mz > P.Still * P.Still then C.DotX, C.DotZ, C.DotAt = x, z, now end
	local ran = math.sqrt((x - C.WasX) ^ 2 + (z - C.WasZ) ^ 2)
	C.WasX, C.WasZ = x, z
	local function go(what, seconds)
		C.Do, C.Since, C.Till = what, now, now + seconds
		return what
	end
	if C.Do == "Down" then
		return now >= C.Till and go("Run", 0) or nil
	elseif C.Do == "Run" then
		local n = math.max(math.ceil(dt / BIT - 0.01), 1)
		for _ = 1, n do chase(C, x, z, dt / n, P, hit) end
		-- (the dot comes in jumps, 20 a second: what it ran is counted bit by bit)
		C.Ran = math.min(C.Ran + ran, P.Teasing * 0.3)
		local some = math.min(C.Ran, P.Teasing * dt / P.TeaseIn)
		C.Ran -= some
		C.Tease = math.min(C.Tease + some / P.Teasing, 1)
		if C.Tease < P.Least or now - C.DotAt < P.Hold then return nil end
		-- there it is! (it can't jump through a wall)
		local dx, dz = x - C.X, z - C.Z
		local far = math.sqrt(dx * dx + dz * dz)
		if far > 0.1 then
			local d = hit and hit(C.X, C.Z, dx / far, dz / far, far)
			if d then
				local k = math.max(d - 0.05, 0) / far
				dx, dz, far = dx * k, dz * k, far * k
			end
			C.Yaw = PilotMath.Yaw(Vector3.new(x - C.X, 0, z - C.Z))
		end
		C.ToX, C.ToZ, C.ToYaw = C.X + dx, C.Z + dz, C.Yaw
		if hit then C.ToX, C.ToZ, C.ToYaw = room(C.ToX, C.ToZ, C.Yaw, P, hit) end
		C.VX, C.VZ, C.Skid = 0, 0, 0
		C.Fly = math.clamp(far / P.Leap, P.AirLeast, P.AirMost)
		C.Force, C.Tease, C.Ran = C.Tease, 0, 0
		return go("Wiggle", P.Wiggle)
	elseif C.Do == "Wiggle" then
		return now >= C.Till and go("Air", C.Fly) or nil
	elseif C.Do == "Air" then
		if now < C.Till then return nil end
		C.X, C.Z, C.Yaw = C.ToX, C.ToZ, C.ToYaw
		return go("Lie", P.Flat)
	end
	-- lying on them: it gets up when the dot runs again
	if now < C.Till or (x - C.X) ^ 2 + (z - C.Z) ^ 2 < P.Wake * P.Wake then return nil end
	return go("Run", 0)
end

-- studs its belly covers when it lands
function PilotTricks.CatWide(C, P): number
	return P.Land + P.LandMore * (C.Force or 0)
end

---------------------------------------------------------------- the Baby Volcano
-- The air in its tummy: G = PilotTricks.Gas(now). G.Air = 0 to 1; every pat puts some in and it leaks out again, so slow pats come to nothing.
function PilotTricks.Gas(now: number)
	return { Air = 0, Hands = 2, Last = now, At = now, Rest = 0 }
end

-- A pat. false: no hand is that quick (it does nothing).
function PilotTricks.Pat(G, now: number, P): boolean
	if G.Hands < 1 then return false end
	G.Hands -= 1
	G.Last = now
	if now >= G.Rest then G.Air = math.min(G.Air + P.Pat, 1) end -- (not while it still burps)
	return true
end

-- Every step. How much air comes out when it burps now: full, or nobody has patted it for `stop` seconds; else nil.
function PilotTricks.GasStep(G, now: number, P, stop: number): number?
	local dt = now - G.At
	G.At = now
	G.Hands = math.min(G.Hands + dt * P.Quick, 2)
	if G.Air <= 0 then return nil end
	if G.Air >= 1 or now - G.Last >= stop then
		local air = G.Air
		G.Air, G.Rest = 0, now + P.Pause
		return air
	end
	G.Air = math.max(G.Air - P.Leak * dt, P.Pat * 0.5)
	return nil
end

-- studs round the ring's middle where the lumps of so much air come down (and P.Splash more that they hit)
function PilotTricks.GasWide(air: number, P): number
	return P.Around * air
end

---------------------------------------------------------------- the hungry chest
-- What a press does with so many coins lying in the lane and the ring dx, dz from the middle of the mouth. true: it bites; false: one more coin.
function PilotTricks.Bite(coins: number, inside: number, dx: number, dz: number, P): boolean
	return coins >= P.Coins or inside > 0 and dx * dx + dz * dz <= P.Pull * P.Pull
end

-- a mouthful: so many of those who stand round it (within P.Lure.Of)
function PilotTricks.Mouthful(around: number, P): number
	return math.clamp(math.floor(around * P.Share), 1, P.Good)
end

-- how good the moment is, P.Soon to 1: the first one in it has stood there for `wait` seconds (after P.Bored seconds he climbs out again)
function PilotTricks.Ripe(wait: number, P): number
	return P.Soon + (1 - P.Soon) * math.clamp(wait / P.Ripe, 0, 1) ^ 2
end

-- Where somebody at x, z goes: to the nearest coin (or into the mouth M.At) that is no further than P.Lure.R from them and lies nearer to the
-- mouth than they are; nil: they don't care. M.Coins = { { X, Z, Down }, ... }
function PilotTricks.Trail(x: number, z: number, M, now: number, P): (number?, number?)
	local mx, mz = M.At.X, M.At.Z
	local mine = math.sqrt((x - mx) ^ 2 + (z - mz) ^ 2)
	local bx, bz, best = nil, nil, P.Lure.R
	if mine <= best then return mx, mz end
	for _, c in ipairs(M.Coins) do
		local d = math.sqrt((x - c.X) ^ 2 + (z - c.Z) ^ 2)
		if now >= c.Down and d < best and math.sqrt((c.X - mx) ^ 2 + (c.Z - mz) ^ 2) < mine - 1.5 then bx, bz, best = c.X, c.Z, d end
	end
	return bx, bz
end

return PilotTricks
