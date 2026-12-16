-- LaunchPadMath: where a launch pad (Data.Gadgets.LaunchPad) throws a player and the arc they fly, and where it throws a
-- monster. Pure functions: the callers hand in the surfaces, the ground and the "is something in the way" tests, so the
-- flight (Controllers.LaunchPadController), the dotted arc previews and the tests all get the same answer.
--
-- Players: Plan(pad, surfaces, env) picks the nearest free roof or deck in the pad's arrow cone and reach (rooms'
-- roofs, fortress rooms' roofs, platform decks), lands on its centre or the nearest free spot on it, and raises the arc
-- (Lift + Retry) until nothing is in the way; with no roof it lands on the ground ahead (GroundFrac x Range, shorter if
-- that spot is taken). The flight is a true arc under the pad's own Gravity: Arc / At / VelocityAt.
-- Monsters: FlingLanding(from, dir, dist, o) finds a safe landing spot back along dir (shorter and turned if needed);
-- FlingHeight gives the throw's height at k (0..1) of the way.

local LaunchPadMath = {}

local V3 = Vector3.new

local function flat(v: Vector3): Vector3
	return V3(v.X, 0, v.Z)
end

---------------------------------------------------------------- arcs

-- The arc from p0 to p1 under gravity g (studs/s^2) whose top is lift studs above the higher end.
-- Returns { P0, P1, V0, G, T, Top }: position at t = P0 + V0 t - (0, g t^2 / 2, 0); it reaches P1 at T.
function LaunchPadMath.Arc(p0: Vector3, p1: Vector3, g: number, lift: number)
	local top = math.max(p0.Y, p1.Y) + math.max(lift, 0.5)
	local vy = math.sqrt(2 * g * (top - p0.Y))
	local t = vy / g + math.sqrt(2 * (top - p1.Y) / g)
	local v0 = V3((p1.X - p0.X) / t, vy, (p1.Z - p0.Z) / t)
	return { P0 = p0, P1 = p1, V0 = v0, G = g, T = t, Top = top }
end

function LaunchPadMath.At(arc, t: number): Vector3
	return arc.P0 + arc.V0 * t - V3(0, 0.5 * arc.G * t * t, 0)
end

function LaunchPadMath.VelocityAt(arc, t: number): Vector3
	return arc.V0 - V3(0, arc.G * t, 0)
end

-- true when a piece of the arc hits something: blocked(a, b) -> boolean for each of n pieces
function LaunchPadMath.ArcBlocked(arc, n: number, blocked): boolean
	local prev = arc.P0
	for i = 1, n do
		local p = LaunchPadMath.At(arc, arc.T * i / n)
		if blocked(prev, p) then return true end
		prev = p
	end
	return false
end

-- the lift for a throw this far (flat studs): L = { Base, PerStud, Min, Max }
function LaunchPadMath.Lift(L, dist: number): number
	return math.clamp(L.Base + L.PerStud * dist, L.Min, L.Max)
end

---------------------------------------------------------------- where a player lands

-- spots tried on a surface, in order (fractions of its half sizes once the edge margin is taken off)
local SPOTS = { { 0, 0 }, { 0.5, 0.5 }, { -0.5, 0.5 }, { 0.5, -0.5 }, { -0.5, -0.5 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

-- Landing spots on roofs and decks in the pad's reach, nearest first (one per surface: the first free spot of SPOTS).
-- pad = { CF = the pad's top centre (LookVector = where its arrows point), Range, MaxRise, MinRange, MaxDrop, ConeDeg,
--         EdgeMargin }
-- surfaces = { { CF = the walkable top's centre (upright), HX, HZ = its half sizes, ... } }
-- spotOk(point, surface) -> boolean (optional): the spot is free (nothing on it or above it)
-- Returns { { Point, Surface, Dist, Rise } }.
function LaunchPadMath.Candidates(pad, surfaces, spotOk)
	local origin = pad.CF.Position
	local fwd = flat(pad.CF.LookVector)
	fwd = fwd.Magnitude > 1e-3 and fwd.Unit or V3(0, 0, -1)
	local cosCone = math.cos(math.rad(pad.ConeDeg or 40))
	local edge = pad.EdgeMargin or 1.5
	local out = {}
	for _, s in ipairs(surfaces) do
		local hx, hz = s.HX - edge, s.HZ - edge
		local rise = s.CF.Y - origin.Y
		if hx > 0.25 and hz > 0.25 and rise <= pad.MaxRise and rise >= -(pad.MaxDrop or 6) then
			for _, o in ipairs(SPOTS) do
				local p = s.CF:PointToWorldSpace(V3(o[1] * hx, 0, o[2] * hz))
				local d = flat(p - origin)
				local dist = d.Magnitude
				if dist >= (pad.MinRange or 6) and dist <= pad.Range and d.Unit:Dot(fwd) >= cosCone
					and (not spotOk or spotOk(p, s)) then
					table.insert(out, { Point = p, Surface = s, Dist = dist, Rise = rise })
					break
				end
			end
		end
	end
	table.sort(out, function(a, b)
		if math.abs(a.Dist - b.Dist) > 0.5 then return a.Dist < b.Dist end
		return a.Rise > b.Rise
	end)
	return out
end

-- an arc from p0 to p1 that nothing is in the way of (the lift goes up by Retry, Tries times), or nil;
-- surface = the roof it lands on (nil: the ground), handed to env.Blocked
local function clearArc(pad, p0, p1, env, surface)
	local L = pad.Lift
	local lift = LaunchPadMath.Lift(L, flat(p1 - p0).Magnitude)
	local blocked = env.Blocked and function(a, b) return env.Blocked(a, b, surface) end
	for _ = 1, L.Tries or 1 do
		local arc = LaunchPadMath.Arc(p0, p1, pad.Gravity, lift)
		if not blocked or not LaunchPadMath.ArcBlocked(arc, pad.Samples or 14, blocked) then return arc end
		lift += L.Retry or 8
	end
	return nil
end

-- The flight for a player on the pad.
-- pad: as Candidates, plus Gravity, Lift = { Base, PerStud, Min, Max, Retry, Tries }, Samples, GroundFrac, MaxTargets?
--      (roofs tried at most, nearest first: a crowded base can't make one launch cost hundreds of casts).
-- env = { Start = the root's position now, RootHeight = the root above the feet, Blocked(a, b, surface?)? (a piece of
--         the root's path hits something; surface = the roof it lands on, nil for the ground), SpotOk(point, surface)?,
--         Ground(x, z) -> y? (nil: no open ground there) }
-- Returns the arc with .Kind "Roof" (and .Target = the candidate) or "Ground", or nil (nowhere to go).
function LaunchPadMath.Plan(pad, surfaces, env)
	local start = env.Start
	local up = V3(0, env.RootHeight or 3, 0)
	for k, c in ipairs(LaunchPadMath.Candidates(pad, surfaces, env.SpotOk)) do
		if k > (pad.MaxTargets or math.huge) then break end
		local arc = clearArc(pad, start, c.Point + up, env, c.Surface)
		if arc then
			arc.Kind, arc.Target = "Roof", c
			return arc
		end
	end
	if env.Ground then
		local origin = pad.CF.Position
		local fwd = flat(pad.CF.LookVector)
		fwd = fwd.Magnitude > 1e-3 and fwd.Unit or V3(0, 0, -1)
		for _, f in ipairs({ 1, 0.8, 0.6, 0.4, 0.25 }) do
			local d = pad.Range * (pad.GroundFrac or 0.6) * f
			if d >= (pad.MinRange or 6) then
				local x, z = origin.X + fwd.X * d, origin.Z + fwd.Z * d
				local gy = env.Ground(x, z)
				if gy and gy - origin.Y <= pad.MaxRise then
					local arc = clearArc(pad, start, V3(x, gy, z) + up, env)
					if arc then
						arc.Kind = "Ground"
						return arc
					end
				end
			end
		end
	end
	return nil
end

---------------------------------------------------------------- where a monster lands

-- is (x, z) inside solid b grown by r? b = { CF, X, Z, HX, HZ, Reach, Round? } (EnemyService:Solids)
function LaunchPadMath.InSolid(b, x: number, z: number, r: number): boolean
	local dx, dz = x - b.X, z - b.Z
	local reach = b.Reach + r
	if dx * dx + dz * dz >= reach * reach then return false end
	if b.Round then return true end
	local lp = b.CF:PointToObjectSpace(V3(x, b.CF.Y, z))
	return math.abs(lp.X) < b.HX + r and math.abs(lp.Z) < b.HZ + r
end

-- The stretch k0..k1 (0..1) of the flat path from (x0, z0) to (x1, z1) that runs inside solid b grown by r (the same
-- shape as InSolid: its box grown by r, within Reach + r of its middle), or nil if it misses it.
function LaunchPadMath.PathInSolid(b, x0: number, z0: number, x1: number, z1: number, r: number): (number?, number?)
	local lo, hi = 0, 1
	local dx, dz = x1 - x0, z1 - z0
	local fx, fz = x0 - b.X, z0 - b.Z
	local reach = b.Reach + r
	local A = dx * dx + dz * dz
	local B = 2 * (fx * dx + fz * dz)
	local C = fx * fx + fz * fz - reach * reach
	if A < 1e-9 then
		if C >= 0 then return nil end
	else
		local disc = B * B - 4 * A * C
		if disc <= 0 then return nil end
		local sq = math.sqrt(disc)
		lo, hi = math.max(lo, (-B - sq) / (2 * A)), math.min(hi, (-B + sq) / (2 * A))
		if lo >= hi then return nil end
	end
	if not b.Round then -- clip to the grown box, one axis at a time, in its own frame
		local p0 = b.CF:PointToObjectSpace(V3(x0, b.CF.Y, z0))
		local p1 = b.CF:PointToObjectSpace(V3(x1, b.CF.Y, z1))
		for axis = 1, 2 do
			local a, c = (axis == 1 and p0.X or p0.Z), (axis == 1 and p1.X or p1.Z)
			local h = (axis == 1 and b.HX or b.HZ) + r
			local d = c - a
			if math.abs(d) < 1e-9 then
				if math.abs(a) >= h then return nil end
			else
				local t0, t1 = (-h - a) / d, (h - a) / d
				if t0 > t1 then t0, t1 = t1, t0 end
				lo, hi = math.max(lo, t0), math.min(hi, t1)
				if lo >= hi then return nil end
			end
		end
	end
	return lo, hi
end

-- the throw's top above the straight line, for a throw this long: o = { ArcFrac, ArcMin, ArcMax }
function LaunchPadMath.FlingArc(dist: number, o): number
	return math.clamp(dist * (o.ArcFrac or 0.45), o.ArcMin or 4, o.ArcMax or 18)
end

-- height of a throw from `from` to `to` (arc studs at its top) at k (0..1) of the way
function LaunchPadMath.FlingHeight(from: Vector3, to: Vector3, arc: number, k: number): number
	return from.Y + (to.Y - from.Y) * k + 4 * arc * k * (1 - k)
end

local TURNS = { 0, 20, -20, 40, -40 }

-- Where a monster thrown from `from` along `dir` (flat, unit) for `dist` studs lands: the full throw, else shorter (x0.8
-- steps down to MinDist), each straight back and turned 20 and 40 degrees either way. A landing is safe when it is
-- within MaxRadius of the map centre, within MaxClimb of from's height, outside every solid (grown by the monster's
-- radius + 0.5) and the arc clears every solid it passes over (exactly: over the stretch of the path above a solid the
-- arc is lowest at the stretch's ends, so those two heights are checked against its top).
-- o = { MinDist, Radius, MaxRadius, MaxClimb, Solids = { { CF, X, Z, HX, HZ, Reach, Round?, Top } }, GroundY(x, z),
--       ArcFrac, ArcMin, ArcMax }
-- Returns to (on the ground), its length, the arc height; or nil.
function LaunchPadMath.FlingLanding(from: Vector3, dir: Vector3, dist: number, o)
	local solids = o.Solids or {}
	local r = o.Radius or 2
	local minDist = o.MinDist or 6
	local d = dist
	while d >= minDist - 1e-6 do
		for _, deg in ipairs(TURNS) do
			local a = math.rad(deg)
			local c, s = math.cos(a), math.sin(a)
			local u = V3(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c)
			local x, z = from.X + u.X * d, from.Z + u.Z * d
			local ok = x * x + z * z <= (o.MaxRadius or math.huge) ^ 2
			local gy = ok and o.GroundY(x, z)
			ok = ok and gy ~= nil and gy == gy and math.abs(gy - from.Y) <= (o.MaxClimb or 12)
			if ok then
				for _, b in ipairs(solids) do
					if LaunchPadMath.InSolid(b, x, z, r + 0.5) then ok = false break end
				end
			end
			if ok then
				local to = V3(x, gy, z)
				local arc = LaunchPadMath.FlingArc(d, o)
				-- the body's bottom clears the top of everything it flies over
				for _, b in ipairs(solids) do
					local k0, k1 = LaunchPadMath.PathInSolid(b, from.X, from.Z, x, z, r)
					if k0 then
						local top = (b.Top or math.huge) + 0.5
						if LaunchPadMath.FlingHeight(from, to, arc, k0) < top or LaunchPadMath.FlingHeight(from, to, arc, k1) < top then
							ok = false
							break
						end
					end
				end
				if ok then return to, d, arc end
			end
		end
		d *= 0.8
	end
	return nil
end

return LaunchPadMath
