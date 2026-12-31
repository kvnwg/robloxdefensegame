-- RideMath: a player fired out of a turret (the human cannonball; Services.HumanShot, Controllers.HumanShotFx; numbers in
-- Data.Manning Ride). Pure: the server and every client get the same flight.
--   Spots(point, reach, step) -> the spots to try for a landing: the point, then rings round it, nearest first
--   At(from, to, arc, k)      -> where the body's middle is at k (0..1) of the way; arc = studs over the straight line at the top
--   Pose(from, to, arc, k)    -> that, and how the body lies: head first along its way, then a flip forward onto its feet
-- A pilot's round trip (HumanShot.Trip): out with as many somersaults as they like, down on their feet or their belly, back on a rope:
--   Lasts(far, reach, times)  -> seconds in the air to a place `far` studs off; times = { next to it, at the end of its reach }
--   Turn(flips, s, now)       -> radians turned over by now; flips = when each one began, s = seconds one takes
--   Clean(flips, s, at)       -> is the last one finished at that time?
--   Trip(from, to, arc, k, turn), Belly(to, up), Home(from, seat, arc, k) -> how the body lies on the way, after a belly flop, on the rope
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

---------------------------------------------------------------- the round trip of a pilot
local TAU = 2 * math.pi
local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

function RideMath.Lasts(far: number, reach: number, times: { number }): number
	return times[1] + (times[2] - times[1]) * math.clamp(far / math.max(reach, 1), 0, 1)
end

function RideMath.Turn(flips: { number }, s: number, now: number): number
	local turn = 0
	for _, at in ipairs(flips) do
		local k = math.clamp((now - at) / s, 0, 1)
		turn += TAU * (k + smooth(k)) / 2
	end
	return turn
end

function RideMath.Clean(flips: { number }, s: number, at: number): boolean
	local last = flips[#flips]
	return last == nil or at - last >= s * 0.92 -- (nearly round is round: the feet are down)
end

-- head first out of the barrel, upright before the top; the somersaults come on top of that
function RideMath.Trip(from: Vector3, to: Vector3, arc: number, k: number, turn: number): CFrame
	k = math.clamp(k, 0, 1)
	local d = V3(to.X - from.X, 0, to.Z - from.Z)
	local dist = d.Magnitude
	local ahead = dist > 0.1 and d.Unit or V3(0, 0, -1)
	local a = lean(dist, to.Y - from.Y, arc, math.min(k, 0.5)) * (1 - smooth((k - 0.08) / 0.34))
	local p = RideMath.At(from, to, arc, k)
	return CFrame.lookAt(p, p + ahead) * CFrame.Angles(-a - turn, 0, 0)
end

-- flat on the belly; `to` = how it would stand there, up = how far its middle is over its soles then
function RideMath.Belly(to: CFrame, up: number): CFrame
	return CFrame.new(0, 0.7 - up, 0) * to * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- pulled back by the belt: slowly as the rope gets tight, then quicker and quicker, legs and arms behind; into the seat
function RideMath.Home(from: CFrame, seat: CFrame, arc: number, k: number): CFrame
	k = math.clamp(k, 0, 1)
	local e = k * k * (1.6 - 0.6 * k)
	local p = RideMath.At(from.Position, seat.Position, arc, e)
	local look = V3(from.Position.X - seat.Position.X, 0, from.Position.Z - seat.Position.Z)
	look = look.Magnitude > 0.1 and look.Unit or V3(0, 0, -1) -- (facing where it was, folded up over the belt)
	local hang = CFrame.lookAt(V3(0, 0, 0), look) * CFrame.Angles(math.rad(35), 0, 0)
	local turned = from.Rotation:Lerp(hang, smooth(k / 0.3)):Lerp(seat.Rotation, smooth((k - 0.62) / 0.38))
	return turned + p
end

return RideMath
