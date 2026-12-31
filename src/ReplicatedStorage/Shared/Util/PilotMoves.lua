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

-- how far a point is from the way from (ax, az) to (bx, bz)
function PilotMoves.Off(x: number, z: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local l2 = dx * dx + dz * dz
	local k = l2 > 1e-9 and math.clamp(((x - ax) * dx + (z - az) * dz) / l2, 0, 1) or 0
	return math.sqrt((x - ax - dx * k) ^ 2 + (z - az - dz * k) ^ 2)
end

return PilotMoves
