-- RideMath: a player fired out of a turret (the human cannonball; Services.HumanShot, Controllers.HumanShotFx; numbers in
-- Data.Manning Ride). Pure: the server and every client get the same flight.
--   Spots(point, reach, step) -> the spots to try for a landing: the point, then rings round it, nearest first
--   At(from, to, arc, k)      -> where the body's middle is at k (0..1) of the way; arc = studs over the straight line at the top
--   Pose(from, to, arc, k)    -> that, and how the body lies: head first along its way, then a flip forward onto its feet
local RideMath = {}

local V3 = Vector3.new

function RideMath.Spots(point: Vector3, reach: number, step: number)
	local out = { point }
	for r = step, reach + 1e-6, step do
		local n = math.max(6, math.floor(2 * math.pi * r / step + 0.5))
		for i = 1, n do
			local a = (i + r / step * 0.5) / n * 2 * math.pi
			table.insert(out, point + V3(math.cos(a) * r, 0, math.sin(a) * r))
		end
	end
	return out
end

function RideMath.At(from: Vector3, to: Vector3, arc: number, k: number): Vector3
	return from:Lerp(to, k) + V3(0, 4 * arc * k * (1 - k), 0)
end

-- how far it leans forward (radians): 0 = upright, a quarter turn = lying flat on the air, a whole one = on its feet again
local FLIP = 0.72 -- from here on it turns over
local function lean(flatDist: number, rise: number, arc: number, k: number): number
	return math.pi / 2 - math.atan2(rise + 4 * arc * (1 - 2 * k), math.max(flatDist, 0.1))
end

function RideMath.Pose(from: Vector3, to: Vector3, arc: number, k: number): CFrame
	k = math.clamp(k, 0, 1)
	local d = V3(to.X - from.X, 0, to.Z - from.Z)
	local dist = d.Magnitude
	local ahead = dist > 0.1 and d.Unit or V3(0, 0, -1)
	local a = lean(dist, to.Y - from.Y, arc, math.min(k, FLIP))
	if k > FLIP then
		local e = (k - FLIP) / (1 - FLIP)
		a += (2 * math.pi - a) * (1 - (1 - e) * (1 - e))
	end
	local p = RideMath.At(from, to, arc, k)
	return CFrame.lookAt(p, p + ahead) * CFrame.Angles(-a, 0, 0)
end

return RideMath
