-- ShowMath: the simple maths both sides of a new turret share, so the server hits where the client draws without sending
-- anything every frame (docs/design-review/castle/TURRET-BUILD.md, "Writing a model and a show"). No state, no Instances.
local ShowMath = {}

-- Something thrown or rolled along points: it is at points[i] at times[i] (seconds after the message was sent; points[1] is
-- where it leaves). arcs[i] = how high it hops on its way to points[i]; 0 = it rolls. points[2] on are where it touches.
-- Returns where it is after t seconds, the leg it is on (the index of the point it goes to), how far along that leg (0-1), and
-- true once it is past the last point.
function ShowMath.Path(points, times, arcs, t: number)
	local n = #points
	if t <= times[1] then return points[1], 2, 0, false end
	for i = 2, n do
		local a, b = times[i - 1], times[i]
		if t < b then
			local k = (t - a) / math.max(b - a, 1e-3)
			local h = arcs and arcs[i] or 0
			return points[i - 1]:Lerp(points[i], k) + Vector3.new(0, 4 * h * k * (1 - k), 0), i, k, false
		end
	end
	return points[n], n, 1, true
end

-- How long a hop of height h takes, up and down over level ground (studs, one gravity for every toy: heavy but quick).
ShowMath.Gravity = 90
function ShowMath.HopSeconds(h: number): number
	return 2 * math.sqrt(2 * math.max(h, 0) / ShowMath.Gravity)
end

-- The spots of light a disco ball sweeps over the ground: spot i of n at server time now, in studs (X, Z) from the middle of
-- its floor. They run on two circles, one inside the other, that turn against each other; spread = the floor's radius.
function ShowMath.Spot(i: number, n: number, now: number, spread: number): (number, number)
	local inner = i % 2 == 0
	local a = now * (inner and -0.9 or 0.7) + i / n * math.pi * 2
	local r = spread * (inner and 0.4 or 0.85)
	return math.cos(a) * r, math.sin(a) * r
end

-- The shared beat: how many beats since the server started, whole and rest (0-1).
function ShowMath.Beat(now: number, perSecond: number): (number, number)
	local b = now * perSecond
	return math.floor(b), b % 1
end

return ShowMath
