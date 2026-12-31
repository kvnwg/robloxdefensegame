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

return PilotMoves
