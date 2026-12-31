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

-- How long a way is (its corners on the ground).
function ShowMath.Length(way): number
	local n = 0
	for i = 2, #way do n += (way[i] - way[i - 1]).Magnitude end
	return n
end

-- The points and times of something that leaves `from`, is on the ground at way[1] after `air` seconds and then goes along the
-- corners of its way (the act's t:Path) in `seconds`, at one speed.
function ShowMath.Follow(from: Vector3, air: number, way, seconds: number)
	local points, times, length = { from, way[1] }, { 0, air }, ShowMath.Length(way)
	local at = air
	for i = 2, #way do
		at += seconds * (way[i] - way[i - 1]).Magnitude / math.max(length, 1e-3)
		table.insert(points, way[i])
		table.insert(times, at)
	end
	return points, times
end

-- The shared beat: how many beats since the server started, whole and rest (0-1).
function ShowMath.Beat(now: number, perSecond: number): (number, number)
	local b = now * perSecond
	return math.floor(b), b % 1
end

return ShowMath
