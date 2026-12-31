-- HelperMath: how the helpers of new turrets walk (chickens, gnomes, ...): the same few lines on the server (Services.TurretHelpers,
-- who really walks and hits) and on clients (TurretFx.Walkers, who only draw it), so nothing has to be sent while they walk.
local HelperMath = {}

-- One step over the ground from x, z towards tx, tz, `studs` long, stopping `stop` studs before it.
-- Returns where it is then, whether it has arrived, and the way it looks (flat, 1 long).
function HelperMath.Walk(x: number, z: number, tx: number, tz: number, stop: number, studs: number): (number, number, boolean, number, number)
	local dx, dz = tx - x, tz - z
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 1e-3 then return x, z, true, 0, -1 end
	dx, dz = dx / d, dz / d
	local go = d - stop
	if go <= 1e-3 then return x, z, true, dx, dz end
	local s = math.min(go, studs)
	return x + dx * s, z + dz * s, s >= go, dx, dz
end

return HelperMath
