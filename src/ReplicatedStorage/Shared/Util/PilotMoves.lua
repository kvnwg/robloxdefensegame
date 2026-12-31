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

-- how far a point is from the way from (ax, az) to (bx, bz)
function PilotMoves.Off(x: number, z: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local l2 = dx * dx + dz * dz
	local k = l2 > 1e-9 and math.clamp(((x - ax) * dx + (z - az) * dz) / l2, 0, 1) or 0
	return math.sqrt((x - ax - dx * k) ^ 2 + (z - az - dz * k) ^ 2)
end

return PilotMoves
