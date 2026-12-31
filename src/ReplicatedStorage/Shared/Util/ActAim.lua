-- ActAim: where turret acts (Services.Acts) throw things so that they meet somebody when they come down.
--   Lead(m, seconds) -> the spot a monster will be at by then (one that is hitting something stays where it is)
--   Crowd(t, m, radius, seconds) -> the middle of the monsters within radius studs of m, by then. t = the act's.
--   Grab(t, point, radius) -> the monster nearest to a point, or nil (a gunner may point between two).
local ActAim = {}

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

return ActAim
