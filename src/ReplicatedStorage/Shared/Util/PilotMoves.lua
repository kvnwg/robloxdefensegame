-- PilotMoves: things a pilot moves over the ground (Util.PilotMath has the snowball's rolling). The server and the pilot's own client both run
-- these, so what the pilot sees at once is what the server finds a moment later. Pure maths.
local PilotMoves = {}

-- s = { X, Z } goes after the point x, z at `speed` studs a second at most, softly over the last bit (within `soft` studs of it), never more
-- than `reach` studs from s.Ox, s.Oz (no reach: anywhere). Returns how fast it went (studs a second, x and z).
function PilotMoves.Follow(s, x: number, z: number, dt: number, speed: number, soft: number?, reach: number?): (number, number)
	if reach then
		local dx, dz = x - s.Ox, z - s.Oz
		local far = math.sqrt(dx * dx + dz * dz)
		if far > reach then x, z = s.Ox + dx * reach / far, s.Oz + dz * reach / far end
	end
	local dx, dz = x - s.X, z - s.Z
	local far = math.sqrt(dx * dx + dz * dz)
	if far < 1e-3 or dt <= 0 then return 0, 0 end
	-- (near it: the speed that goes down with what is left, the same at 30 and at 60 frames a second)
	local go = speed * dt
	if soft and far < soft then go = far * (1 - math.exp(-speed / soft * dt)) end
	local k = math.min(go / far, 1)
	s.X += dx * k
	s.Z += dz * k
	return dx * k / dt, dz * k / dt
end

-- Somebody on foot, s = { X, Z, VX, VZ }: goes after the point x, z, never harder than its legs allow (P.Speed, Quick = how soon it has that speed, Soft =
-- studs before the point where it slows down), along walls: hit(x, z, dx, dz, max) -> studs to the next one and which way that looks (or nil).
function PilotMoves.Walk(s, x: number, z: number, dt: number, P, hit)
	local dx, dz = x - s.X, z - s.Z
	local far = math.sqrt(dx * dx + dz * dz)
	local go = far > 0.05 and math.min(P.Speed, far * P.Speed / P.Soft) / far or 0
	local k = 1 - math.exp(-P.Quick * dt)
	s.VX += (dx * go - s.VX) * k
	s.VZ += (dz * go - s.VZ) * k
	local mx, mz = s.VX * dt, s.VZ * dt
	for _ = 1, 2 do
		local left = math.sqrt(mx * mx + mz * mz)
		if left < 1e-4 then return end
		local d, nx, nz
		if hit then d, nx, nz = hit(s.X, s.Z, mx / left, mz / left, left) end
		if not d then
			s.X += mx
			s.Z += mz
			return
		end
		d = math.max(d - 0.02, 0) / left
		s.X += mx * d
		s.Z += mz * d
		-- what is left of the way, along the wall
		mx, mz = mx * (1 - d), mz * (1 - d)
		local into = mx * nx + mz * nz
		mx -= nx * into
		mz -= nz * into
	end
end

-- For two hands left and right of a point: G = { X, Z }, seen from the turret's foot. Beside: so many studs right of it (left: less than 0); Clear: never
-- nearer to the foot than so much.
function PilotMoves.Beside(foot, G, off: number): Vector3
	local dx, dz = G.X - foot.X, G.Z - foot.Z
	local d = math.max(math.sqrt(dx * dx + dz * dz), 1e-3)
	return Vector3.new(G.X - dz / d * off, 0, G.Z + dx / d * off)
end
function PilotMoves.Clear(foot, x: number, z: number, near: number): (number, number)
	local dx, dz = x - foot.X, z - foot.Z
	local d = math.sqrt(dx * dx + dz * dz)
	if d >= near then return x, z end
	if d < 0.1 then dx, dz, d = 0, -1, 1 end
	return foot.X + dx * near / d, foot.Z + dz * near / d
end

-- A handle that is only ever turned on: `x` runs round and round from -LAP / 2 to LAP / 2 (it goes over the line as a place on the ground, and
-- a message may get lost). How far it came since `was`.
PilotMoves.Lap = 40
function PilotMoves.Round(x: number): number
	return (x + PilotMoves.Lap / 2) % PilotMoves.Lap - PilotMoves.Lap / 2
end
function PilotMoves.Since(x: number, was: number): number
	local d = (x - was) % PilotMoves.Lap
	return d > PilotMoves.Lap - 1 and 0 or d -- (a hair back: rounding)
end

-- Rubbing: x goes to and fro; true each time the hand has turned round and come `least` back. s = { } keeps where it was.
function PilotMoves.Stroke(s, x: number, least: number): boolean
	if not s.Low then s.Low, s.High, s.Dir = x, x, 0 end
	if s.Dir ~= 1 and x - s.Low >= least then
		s.Dir, s.Low, s.High = 1, x, x
		return true
	elseif s.Dir ~= -1 and s.High - x >= least then
		s.Dir, s.Low, s.High = -1, x, x
		return true
	end
	s.Low, s.High = math.min(s.Low, x), math.max(s.High, x)
	return false
end

-- Shaking, whichever way: true each time the hand has turned round and come `least` studs back (and the first time it goes that far). s = { } keeps
-- where it turned round last (A) and how far it has got from there (B); s.X, s.Z = the way of the last one.
function PilotMoves.Shake(s, x: number, z: number, least: number): boolean
	if not s.Ax then s.Ax, s.Az, s.Bx, s.Bz, s.X, s.Z = x, z, x, z, 0, 0 end
	local far = (s.Bx - s.Ax) ^ 2 + (s.Bz - s.Az) ^ 2
	local out = (x - s.Ax) ^ 2 + (z - s.Az) ^ 2
	local dx, dz = x - s.Bx, z - s.Bz
	local back = dx * dx + dz * dz
	if s.Off and out <= far and back >= least * least then
		s.Ax, s.Az, s.Bx, s.Bz = s.Bx, s.Bz, x, z
	elseif not s.Off and out >= least * least then
		s.Off, s.Bx, s.Bz, dx, dz = true, x, z, x - s.Ax, z - s.Az
	else
		if out > far then s.Bx, s.Bz = x, z end
		return false
	end
	local d = math.sqrt(dx * dx + dz * dz)
	s.X, s.Z = dx / d, dz / d
	return true
end

-- Where `count` rounds of radius r catch the most: the thickest spot, then the thickest of those that are left, and so on. points = a list of
-- { X, Z }. Returns the spots { { X, Z, N } } and how many they catch in all.
function PilotMoves.Spots(points, r: number, count: number): ({ any }, number)
	local spots, sum, caught = {}, 0, table.create(#points, false)
	local r2 = r * r
	for _ = 1, count do
		local best, bx, bz = 0, 0, 0
		for i = 1, #points, math.max(1, #points // 40) do
			if not caught[i] then
				local a, n, x, z = points[i], 0, 0, 0
				for j, b in ipairs(points) do
					if not caught[j] and (b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2 <= r2 then n, x, z = n + 1, x + b.X, z + b.Z end
				end
				if n > best then best, bx, bz = n, x / n, z / n end
			end
		end
		if best == 0 then break end
		local n = 0
		for j, b in ipairs(points) do
			if not caught[j] and (b.X - bx) ^ 2 + (b.Z - bz) ^ 2 <= r2 then caught[j], n = true, n + 1 end
		end
		if n == 0 then break end -- (a ring of them with nobody in its middle)
		sum += n
		table.insert(spots, { X = bx, Z = bz, N = n })
	end
	return spots, sum
end

-- A wave on its way (Giant Bathtub; A = its Act): after the share k of its time it is how many of its `far` studs out, and how wide. It slows down
-- evenly, to half its speed over A.Long studs.
function PilotMoves.Wave(A, far: number, k: number): (number, number)
	local slow = 0.5 * far / A.Long
	local s = far * k * (1 - slow * k / 2) / (1 - slow / 2)
	return s, A.Wide[1] + (A.Wide[2] - A.Wide[1]) * s / A.Long
end
-- How far to its right somebody rides on it whose place is x (-1: the left end, 1: the right one)
function PilotMoves.Crest(x: number, wide: number): number
	return x * (wide / 2 - 2.5)
end

-- Where you look (a flat direction) moves you along it: x goes to where P.Steer degrees off its way dir are its ends, at most P.Slide a second.
function PilotMoves.Slide(x: number, look: Vector3, dir: Vector3, P, dt: number): number
	local off = look.X * -dir.Z + look.Z * dir.X
	local to = math.clamp(off / math.sin(math.rad(P.Steer)), -1, 1)
	return x + math.clamp(to - x, -P.Slide * dt, P.Slide * dt)
end

-- A ring drawn round a crowd (points { X, Z }): how many are in it, and how well it fits, 0 to 1: as many as there are to have (at most P.Full), and
-- as little empty grass as can be (each fills P.Each square studs).
local function fits(n: number, r: number, all: number, P): number
	if n == 0 then return 0 end
	local caught, full = math.min(n / math.min(all, P.Full), 1), math.min(n * P.Each / (math.pi * r * r), 1)
	return 2 * caught * full / (caught + full)
end
function PilotMoves.Hoop(points, x: number, z: number, r: number, P): (number, number)
	local n, r2 = 0, r * r
	for _, p in ipairs(points) do if (p.X - x) ^ 2 + (p.Z - z) ^ 2 <= r2 then n += 1 end end
	return n, fits(n, r, #points, P)
end
-- The best there is, from P.Least to P.Wide studs: how well it fits, its middle and its radius (nobody there: 0)
local STEPS = 8
function PilotMoves.BestHoop(points, P): (number, number, number, number)
	local best, bx, bz, br = 0, 0, 0, P.Least
	local grow = (P.Wide - P.Least) / STEPS
	for i = 1, #points, math.max(1, #points // 30) do
		local a, bins = points[i], table.create(STEPS + 1, 0)
		for _, b in ipairs(points) do
			local d = math.sqrt((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2)
			local k = math.max(math.ceil((d - P.Least) / grow - 1e-6), 0) + 1
			if k <= STEPS + 1 then bins[k] += 1 end
		end
		local n = 0
		for k = 1, STEPS + 1 do
			n += bins[k]
			local r = P.Least + grow * (k - 1)
			local f = fits(n, r, #points, P)
			if f > best then best, bx, bz, br = f, a.X, a.Z, r end
		end
	end
	return best, bx, bz, br
end

-- A train on a track that is laid as it goes: S = { At (where its nose is), Yaw, V (studs a second), Trail (the points it came by, about P.Lay studs
-- apart, the last one the newest), Gone (studs in all), Mark (from this point of the trail on its track counts for a loop) }.
function PilotMoves.Rails(at: Vector3, yaw: number, P)
	return { At = at, Yaw = yaw, V = P.Speed, Trail = { at }, Gone = 0, Mark = 1 }
end
-- it is here now: true when that is another point of the trail
function PilotMoves.Lay(S, at: Vector3, P): boolean
	local last = S.Trail[#S.Trail]
	S.Gone += (at - S.At).Magnitude
	S.At = at
	if (at - last).Magnitude < P.Lay then return false end
	table.insert(S.Trail, at)
	if #S.Trail * P.Lay > P.Track then
		table.remove(S.Trail, 1)
		S.Mark = math.max(S.Mark - 1, 1)
	end
	return true
end
-- Drives on for dt seconds: turns towards `want` (yaw), wider the faster it goes. At the end of its reach (limit studs round fx, fz) it goes round
-- along the edge while your hand pulls it out, and never turns back over it.
local function short(d: number): number return (d + math.pi) % (2 * math.pi) - math.pi end
function PilotMoves.Drive(S, want: number, speed: number, dt: number, P, fx: number, fz: number, limit: number): (number, number)
	S.V += math.clamp(speed - S.V, -P.Brake * dt, P.Steam * dt)
	local x, z = S.At.X - fx, S.At.Z - fz
	local far = math.max(math.sqrt(x * x + z * z), 1e-3)
	local rx, rz = x / far, z / far
	local dx, dz = -math.sin(want), -math.cos(want)
	local over = (far - (limit - P.Bend)) / P.Bend
	if over > 0 and dx * rx + dz * rz > 0 then
		if not S.Side then -- (the way round it leans already, or your hand does)
			local hx, hz = -math.sin(S.Yaw), -math.cos(S.Yaw)
			S.Side = (hz + 1.5 * dz) * rx - (hx + 1.5 * dx) * rz >= 0 and 1 or -1
		end
		want = math.atan2(rz * S.Side + rx * over, rz * over - rx * S.Side)
	else
		S.Side = nil
	end
	local d = short(want - S.Yaw)
	if over > 0 and math.abs(d) > 2 then
		local home = short(math.atan2(rx, rz) - S.Yaw)
		if d * home < 0 then d += home > 0 and 2 * math.pi or -2 * math.pi end
	end
	local most = S.V / (P.Tight * math.max(S.V / P.Speed, 0.6)) * dt
	S.Yaw += math.clamp(d, -most, most)
	return S.At.X - math.sin(S.Yaw) * S.V * dt, S.At.Z - math.cos(S.Yaw) * S.V * dt
end
-- Does its newest point close a loop: within `near` studs of the track it laid before (not the last P.Skip studs)? -> the first point of it, or nil
function PilotMoves.Loop(S, near: number, P): number?
	local T = S.Trail
	local at = T[#T]
	for i = #T - math.ceil(P.Skip / P.Lay), S.Mark + 1, -1 do
		if PilotMoves.Off(at.X, at.Z, T[i - 1].X, T[i - 1].Z, T[i].X, T[i].Z) <= near then return i end
	end
	return nil
end
-- the land inside: the middle, square studs, and studs from the middle to the furthest point of the track
function PilotMoves.Land(S, first: number): (number, number, number, number)
	local T = S.Trail
	local n, x, z, area = #T, 0, 0, 0
	for i = first, n do
		local a, b = T[i], T[i < n and i + 1 or first]
		area += a.X * b.Z - b.X * a.Z
		x, z = x + a.X, z + a.Z
	end
	local c = n - first + 1
	x, z = x / c, z / c
	local r = 0
	for i = first, n do r = math.max(r, math.sqrt((T[i].X - x) ^ 2 + (T[i].Z - z) ^ 2)) end
	return x, z, math.abs(area) / 2, r
end
function PilotMoves.Inside(S, first: number, x: number, z: number): boolean
	local T, inside = S.Trail, false
	local j = #T
	for i = first, #T do
		local a, b = T[i], T[j]
		if (a.Z > z) ~= (b.Z > z) and x < (b.X - a.X) * (z - a.Z) / (b.Z - a.Z) + a.X then inside = not inside end
		j = i
	end
	return inside
end

-- A ball that is dribbled, t seconds after it left the ground, when it is at its top after `up`: how high it is (0 to 1, slow up there); and how well
-- somebody who hits it then has timed it, 1 within P.Gold seconds of the top, 0 from P.Off on.
function PilotMoves.High(t: number, up: number): number
	return math.max(1 - (1 - t / up) ^ 2, 0)
end
function PilotMoves.OnTop(t: number, up: number, P): number
	return math.clamp(1 - (math.abs(t - up) - P.Gold) / (P.Off - P.Gold), 0, 1)
end

-- where each note of a tune { pitch, length } begins, and where the last one ends
function PilotMoves.Beats(tune): { number }
	local at, list = 0, {}
	for i, note in ipairs(tune) do
		list[i] = at
		at += note[2]
	end
	list[#tune + 1] = at
	return list
end

-- a beat that goes on for ever, `perSecond` of them: how many seconds `at` is after the nearest one (below 0: before it), and the number of that one
function PilotMoves.OffBeat(at: number, perSecond: number): (number, number)
	local n = math.floor(at * perSecond + 0.5)
	return at - n / perSecond, n
end

-- how far a point is from the way from (ax, az) to (bx, bz)
function PilotMoves.Off(x: number, z: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local l2 = dx * dx + dz * dz
	local k = l2 > 1e-9 and math.clamp(((x - ax) * dx + (z - az) * dz) / l2, 0, 1) or 0
	return math.sqrt((x - ax - dx * k) ^ 2 + (z - az - dz * k) ^ 2)
end

-- n things thrown at one place: where the i-th comes down, studs from it, spread evenly over r studs round it
function PilotMoves.Scatter(i: number, n: number, r: number): (number, number)
	local a, d = i * 2.399963, r * math.sqrt((i - 0.5) / math.max(n, 1))
	return math.cos(a) * d, math.sin(a) * d
end

-- something whirled round, faster and faster: how many times it has been round `t` seconds after it began, when it is round once after `once` seconds
-- and twice after `twice`
function PilotMoves.Turns(t: number, once: number, twice: number): number
	local b = (2 / twice - 1 / once) / (twice - once)
	return math.max(t, 0) * (1 / once - b * once + b * math.max(t, 0))
end

-- the thickest place (r studs round it) among those in a list of { Position } that stand within `half` radians of the way `yaw` goes from fx, fz, at
-- most `range` studs out -> x, z, how many are there; nil: nobody stands that way
function PilotMoves.Thickest(list, fx: number, fz: number, yaw: number, half: number, range: number, r: number): (number?, number?, number)
	local dx, dz, cos = -math.sin(yaw), -math.cos(yaw), math.cos(half)
	local near = {}
	for _, m in ipairs(list) do
		local x, z = m.Position.X - fx, m.Position.Z - fz
		local d = math.sqrt(x * x + z * z)
		if d <= range and x * dx + z * dz >= d * cos then table.insert(near, m.Position) end
	end
	local best, bx, bz = 0, nil, nil
	for i = 1, #near, math.max(1, #near // 14) do
		local n, x, z = 0, 0, 0
		for _, p in ipairs(near) do
			if (p.X - near[i].X) ^ 2 + (p.Z - near[i].Z) ^ 2 <= r * r then n, x, z = n + 1, x + p.X, z + p.Z end
		end
		if n > best then best, bx, bz = n, x / n, z / n end
	end
	return bx, bz, best
end

-- Keys that lie one behind the other down the lane: edges = where each begins, and where the last one ends (studs out). Which one a place `far` studs out
-- is on (1 = the nearest; nearer or farther than all of them: the first, the last).
function PilotMoves.Key(edges, far: number): number
	local i = 1
	while i < #edges - 1 and far >= edges[i + 1] do i += 1 end
	return i
end

-- those of a list of { Position, R or Radius } that stand on a slab across the way `yaw` from fx, fz: from `from` to `to` studs out, `half` to each side
function PilotMoves.OnSlab(list, fx: number, fz: number, yaw: number, from: number, to: number, half: number)
	local dx, dz, out = -math.sin(yaw), -math.cos(yaw), {}
	for _, m in ipairs(list) do
		local x, z, r = m.Position.X - fx, m.Position.Z - fz, (m.R or m.Radius or 2) * 0.6
		local on = x * dx + z * dz
		if on >= from - r and on <= to + r and math.abs(x * -dz + z * dx) <= half + r then table.insert(out, m) end
	end
	return out
end

-- Something heavy goes after the point x, z: s = { X, Z, Vx, Vz }. It needs `gain` seconds to come up to `speed` (and as long to turn round), and is
-- slower over the last `soft` studs, so it swings past and comes back. The same at 30 and at 60 frames a second.
function PilotMoves.Drift(s, x: number, z: number, dt: number, speed: number, gain: number, soft: number)
	while dt > 1e-6 do
		local d = math.min(dt, 1 / 60)
		dt -= d
		local dx, dz = x - s.X, z - s.Z
		local far = math.sqrt(dx * dx + dz * dz)
		local want = far > 1e-3 and speed * math.min(far / soft, 1) / far or 0
		local k = 1 - math.exp(-d / gain)
		s.Vx += (dx * want - s.Vx) * k
		s.Vz += (dz * want - s.Vz) * k
		s.X += s.Vx * d
		s.Z += s.Vz * d
	end
end

-- Something round that somebody sits on: s = { A (radians it leans to the right), V }. The way it leans it goes on falling, unless you lean against it:
-- hand = radians your hand went to the right. W = { Fall, Drag, Hand }
function PilotMoves.Balance(s, hand: number, dt: number, W)
	s.V += hand * W.Hand
	while dt > 1e-6 do
		local d = math.min(dt, 1 / 60)
		dt -= d
		s.V += (s.A * W.Fall - s.V * W.Drag) * d
		s.A += s.V * d
	end
end

-- Something flies and never stands still: s = { X, Z, Yaw, Turn }. It comes round to `want` (yaw), softly in and out, W.Turn radians a second at most.
-- W.Edge studs before the end of its reach (studs from 0, 0) it comes home by itself, the more the farther out (not when it flies back in anyway), and
-- round the way they are turning already. Returns how much of that it did, 0 to 1.
local function wrap(a: number): number return (a + math.pi) % (2 * math.pi) - math.pi end
function PilotMoves.Fly(s, want: number, dt: number, speed: number, W, reach: number): number
	local near = 0
	while dt > 1e-6 do
		local d = math.min(dt, 1 / 60)
		dt -= d
		local out = math.sqrt(s.X * s.X + s.Z * s.Z)
		near = math.clamp((out - reach + W.Edge) / W.Edge, 0, 1)
		if near > 0 then near *= math.clamp(0.5 - 1.5 * (math.sin(s.Yaw) * s.X + math.cos(s.Yaw) * s.Z) / out, 0, 1) end
		local hand, home = wrap(want - s.Yaw), wrap(math.atan2(s.X, s.Z) - s.Yaw)
		if hand * home < 0 and math.abs(hand) > 0.25 and math.abs(home) > 1 then home += hand > 0 and 2 * math.pi or -2 * math.pi end
		local off = hand * (1 - near) + home * near
		s.Turn += (math.clamp(off * W.Sharp, -W.Turn, W.Turn) - s.Turn) * (1 - math.exp(-W.Soft * d))
		s.Yaw = wrap(s.Yaw + s.Turn * d)
		s.X -= math.sin(s.Yaw) * speed * d
		s.Z -= math.cos(s.Yaw) * speed * d
	end
	local out = math.sqrt(s.X * s.X + s.Z * s.Z)
	if out > reach then s.X, s.Z = s.X * reach / out, s.Z * reach / out end
	return near
end

-- how far ahead its fire comes down: s.Low = 0 (up high: W.Ahead) to 1 (down low: W.Near), each { studs, more studs for each size }
function PilotMoves.Dive(s, low: boolean, size: number, dt: number, W): number
	s.Low = (s.Low or 0) + ((low and 1 or 0) - (s.Low or 0)) * (1 - math.exp(-W.Dive * dt))
	local far, near = W.Ahead[1] + W.Ahead[2] * size, W.Near[1] + W.Near[2] * size
	return far + (near - far) * s.Low
end

-- A swipe: the point x, z went W.Far studs or more within W.In seconds. s = { } keeps where it was. Returns where it began and which way it went; then
-- the next one begins from here.
function PilotMoves.Swipe(s, x: number, z: number, now: number, W, sure: number?): (number?, number?, number?, number?)
	table.insert(s, { now, x, z })
	while #s > 1 and now - s[1][1] > W.In do table.remove(s, 1) end
	local a = s[1]
	local dx, dz = x - a[2], z - a[3]
	local far = math.sqrt(dx * dx + dz * dz)
	if far < W.Far * (sure or 1) then return nil end
	table.clear(s)
	return a[2], a[3], dx / far, dz / far
end

-- The long hand of a clock as big as a field: s = { A = where it is, V, To = where your hand wants it, Zero } in degrees, clockwise, round after round. It is
-- heavy, and never farther behind your hand than W.Ahead: W.Speed degrees a second at most, back W.Back. What lies between Zero and it is time that can be
-- turned back, one round at most; at Zero it stands still (your hand pulls in vain, W.Strain degrees).
function PilotMoves.Clock(s, to: number, dt: number, W)
	s.To = math.clamp(s.A + (to - s.A + 180) % 360 - 180, math.max(s.A - W.Ahead, s.Zero - W.Strain), s.A + W.Ahead)
	while dt > 1e-6 do
		local d = math.min(dt, 1 / 60)
		dt -= d
		local want = math.clamp((math.max(s.To, s.Zero) - s.A) * W.Sharp, -W.Back, W.Speed)
		s.V += (want - s.V) * (1 - math.exp(-W.Soft * d))
		s.A += s.V * d
		if s.A < s.Zero then s.A, s.V = s.Zero, 0 end
	end
	s.Zero = math.max(s.Zero, s.A - 360)
end

-- Letters as tall as houses, standing one behind the other like dominoes (the Pop-Up Book's word; u = studs to the right, v = studs away from you). Where n of
-- them stand, the first one farthest off: in a winding row through points = { { u, v } }, with a sharp corner at letter `corner` (nil: none).
-- W: Gap = studs from one to the next (Tight: where they stand close together), From and To = v of the nearest and the farthest at most, Side = u at most, Least and Step = studs each stands to one
-- side of the last, Corner = and there.
function PilotMoves.Letters(n: number, points, W, corner: number?): { { number } }
	local vs, count = {}, #points
	for i, p in ipairs(points) do vs[i] = p[2] end
	table.sort(vs)
	local near, off = vs[1 + count // 10] or W.From, vs[count - count // 10] or W.To -- (but for the first and the last few)
	local gap = math.min(math.clamp((off - near) / (n - 1), W.Tight, W.Gap), (W.To - W.From) / (n - 1))
	local long = gap * (n - 1)
	local far = math.clamp((near + off + long) / 2, W.From + long, W.To)
	local out, was, way, head = {}, 0, 1, nil
	local small, soft = gap / W.Gap, math.rad(W.Bend - 6)
	for i = 1, n do
		local v = far - (i - 1) * gap
		local u, some = 0, 0
		for _, p in ipairs(points) do
			if math.abs(p[2] - v) < gap * 1.2 then u, some = u + p[1], some + 1 end
		end
		u = some > 0 and u / some or was
		if i > 1 then
			-- (never straight behind the last one, or you couldn't read it; and but for the corner no turn is too sharp for a letter to hit the next)
			local d = math.clamp(u - was, -W.Step * small, W.Step * small)
			if corner and (i == corner or i == corner + 1) then
				if i == corner then way = d < 0 and -1 or 1 else way = -way end
				d = way * W.Corner * small
			elseif math.abs(d) < W.Least * small then
				way = -way
				d = way * W.Least * small
			else
				way = d < 0 and -1 or 1
			end
			local a = math.atan2(d, gap)
			if head and i ~= (corner or 0) + 1 then a = math.clamp(a, head - soft, head + soft) end
			head = a
			u = was + math.tan(a) * gap
		end
		if math.abs(u) > W.Side then u = math.sign(u) * W.Side end
		was = u
		out[i] = { u, v }
	end
	return out
end

-- Your finger went on to x, z: which standing letter did it run into, and which way does that push it? list = { { X, Z, Down } }; s keeps where the finger was and
-- which letters it already touches (one that stood up under it has to be left first). W.Touch = studs round a letter.
function PilotMoves.Poke(list, s, x: number, z: number, W): (number?, number?, number?)
	local ax, az = s.PX or x, s.PZ or z
	s.PX, s.PZ = x, z
	local touch = s.Touch
	if s.Of ~= list then
		s.Of, touch = list, {}
		s.Touch = touch
		for i, l in ipairs(list) do touch[i] = (l.X - x) ^ 2 + (l.Z - z) ^ 2 < W.Touch ^ 2 end
	end
	local dx, dz = x - ax, z - az
	local len = math.sqrt(dx * dx + dz * dz)
	-- which way it has been going over the last few studs
	if len > 1e-3 then
		local k = math.min(len / 3, 1)
		s.VX, s.VZ = (s.VX or 0) * (1 - k) + dx / len * k, (s.VZ or 0) * (1 - k) + dz / len * k
	end
	local best, first
	for i, l in ipairs(list) do
		local k = len > 1e-3 and math.clamp(((l.X - ax) * dx + (l.Z - az) * dz) / (len * len), 0, 1) or 1
		local on = (l.X - ax - dx * k) ^ 2 + (l.Z - az - dz * k) ^ 2 < W.Touch ^ 2
		if on and not touch[i] and not l.Down and len > 1e-3 and (not first or k < first) then best, first = i, k end
		touch[i] = on and (l.X - x) ^ 2 + (l.Z - z) ^ 2 < W.Touch ^ 2
	end
	if not best then return nil end
	-- half where the finger was going, half from it to the middle of the letter
	local l = list[best]
	local ex, ez = l.X - ax, l.Z - az
	local e = math.max(math.sqrt(ex * ex + ez * ez), 1e-3)
	dx, dz = s.VX + ex / e, s.VZ + ez / e
	len = math.sqrt(dx * dx + dz * dz)
	if len < 0.1 then return best, ex / e, ez / e end
	return best, dx / len, dz / len
end

-- Letter i is pushed over that way: onto the next one, if one stands there (no more than W.Bend degrees off, W.Tall studs away), which knocks over the next, and
-- so on. Returns { { i, dx, dz }, ... }: those that fall, one after the other, and which way.
function PilotMoves.Topple(list, i: number?, dx: number, dz: number, W): { { number } }
	local out, gone, bend = {}, {}, math.cos(math.rad(W.Bend))
	while i do
		gone[i] = true
		local a, best, near, bx, bz = list[i], nil, W.Tall, dx, dz
		for j, b in ipairs(list) do
			if not b.Down and not gone[j] then
				local x, z = b.X - a.X, b.Z - a.Z
				local far = math.sqrt(x * x + z * z)
				if far <= near and x * dx + z * dz >= bend * far then best, near, bx, bz = j, far, x / far, z / far end
			end
		end
		dx, dz = bx, bz
		table.insert(out, { i, dx, dz })
		i = best
	end
	return out
end

return PilotMoves
