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

return PilotMoves
