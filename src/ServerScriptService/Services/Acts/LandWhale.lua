-- Land Whale (Shared.Turrets.LandWhale): dives when somebody comes and swims under the lane in legs of Act.Every seconds, to and fro through
-- the thickest crowd; its back runs into them, and under them it blows. Every Act.JumpEvery seconds it looks for the strip, any way round, with
-- the most monsters on it, jumps out at one end and falls on the whole of it; a wave runs out round it. Nobody is moved by it (no Grit), only soaked.
-- Shows: Dive(where it comes up, seconds); Swim(from, to, seconds, part of the way after which it blows, deep?); Blow(where, monsters hit); Jump(from, the middle of the strip, which way,
--   seconds under, in the air); Flop(where, which way, monsters hit, how good: 0 to 1, or nil); Home(from, seconds). State: Away = is it out there.
-- Piloted (Act.Pilot): the pilot swims (Util.WhaleDive), taps, and it leaps out of the ground; taps again, and it drops. Whoever stands where it comes out
-- is in its mouth for a moment (t:Take). Shows: Steer(where, yaw) it is theirs from now on; Track(where, yaw, the most it could lie on) every Tell seconds; Bump(where, how many);
--   Leap(the hole, yaw, seconds until it is out, where it would lie after each moment in the air: Util.WhaleDive.At); Gulp(the monsters, where each lands, seconds for each); Fall(where it will lie, yaw, seconds); Flop.
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMath = require(RS.Shared.Util.PilotMath)
local WhaleDive = require(RS.Shared.Util.WhaleDive)
local ActTurns = require(script.Parent.Parent.ActTurns)
local V3 = Vector3.new
local UP = Vector3.yAxis
local LandWhale = {}

local function flat(v) return V3(v.X, 0, v.Z) end
local function unit(v, or_) return v.Magnitude > 0.1 and v.Unit or or_ end

function LandWhale.Start(t)
	t.Idle, t.Jumped, t.Side = 0, os.clock(), 1
	t:Set("Away", false)
end

---------------------------------------------------------------- the jump
-- Pushes a strip out until all of it lies in front of the castle.
local function clear(t, c, dir)
	local half = dir * (t.A.Long - t.A.Wide) * 0.5
	return ActAim.Clear(t, c, t.A.Wide * 0.5 + 0.5, -half, half)
end

local function jump(t, now, m, aim)
	local A = t.A
	local wait_ = A.Under + A.Air
	local c = m and ActAim.Crowd(t, m, A.Wide, wait_) or aim
	local _, out = ActAim.Wall(t, c)
	-- across the lane when enough of them are there (from the wall you see all of it), else the way with the most of them, and then
	-- towards the castle: it comes out far away, and you see its face
	local best, bestN, mid
	for i = 0, 3 do
		local dir = CFrame.Angles(0, math.pi / 2 + i * math.pi / 4, 0) * out
		if dir:Dot(out) > 0.1 then dir = -dir end
		local at = clear(t, c, dir)
		local half = dir * (A.Long - A.Wide) * 0.5
		local n = math.min(#t:Along(at - half + UP, at + half + UP, A.Wide), A.Enough) + (i == 0 and A.Enough * 0.5 or 0)
		if not bestN or n > bestN then best, bestN, mid = dir, n, at end
	end
	if math.abs(best:Dot(out)) < 0.1 then
		t.Side = -t.Side
		best *= t.Side
	end
	local shot = t:Shot(t:Budget(math.min(now - t.Jumped, A.Bank) * t._rate) * A.JumpShare)
	t.Jumped, t.Busy = now + wait_, now + wait_ + A.Lie
	t:Aim(mid)
	t:Show("Jump", t.At, mid, best, A.Under, A.Air)
	t:Later(wait_, function()
		local half = best * (A.Long - A.Wide) * 0.5
		local all = shot.Total
		local n = t:Line(mid - half + UP, mid + half + UP, A.Wide, all * (1 - A.SplashPart), { Shot = shot, From = mid + UP * 20, Kind = "Water" })
		t:Show("Flop", mid, best, n)
		t:Later(0.3, function()
			local near = t:Near(mid + UP, A.SplashRadius)
			t:Share(near, all * A.SplashPart, { Shot = shot, From = mid, Kind = "Water" })
			for _, o in ipairs(near) do t:Soak(o, A.Soaks) end
			t:Done(shot)
		end)
	end)
	local on = mid + best * A.Long * 0.35
	t.At = t:Ground(on.X, on.Z)
	return wait_ + A.Lie
end

---------------------------------------------------------------- swimming
local function swim(t, m, aim)
	local A = t.A
	local from = t.At
	local goal = m and ActAim.Crowd(t, m, A.BlowRadius, A.Every * 0.7) or aim
	local d = flat(goal - from)
	-- through them and out on the other side
	local dir = unit(d, t.Front)
	local far = math.clamp(d.Magnitude + 9, 16, A.Speed * A.Every)
	local k = math.clamp(d.Magnitude / far, 0.3, 0.85) -- (it blows when it is under them)
	-- (a wall is nothing to it: it goes deep and comes up on the other side)
	local way = t:Path(from, dir, far, 5, 0)
	local free = flat(way[#way] - from).Magnitude > far - 1
	local to = from + dir * far
	to = t:Ground(to.X, to.Z)
	t.At = to
	t:Show("Swim", from, to, A.Every, k, not free)
	local shot = t:Shot(t:Budget(A.Every) * A.SwimShare)
	local mid = from:Lerp(to, k)
	t:Later(A.Every * k, function()
		local n = t:Blast(mid + UP, A.BlowRadius, shot.Total * A.BlowPart, { Shot = shot, Kind = "Water" })
		t:Show("Blow", mid, n)
		for _, o in ipairs(t:Near(mid + UP, A.BlowRadius)) do t:Soak(o, A.Soaks) end
	end)
	t:Later(A.Every * 0.95, function()
		t:Line(from + UP, to + UP, A.Wake, shot.Left, { Shot = shot })
		t:Done(shot)
	end)
	return A.Every
end

function LandWhale.Act(t, now)
	local A = t.A
	if t.Dive then return 0.2 end -- (its pilot got off in the middle of a jump)
	local m, aim = t:Pick("Pack", A.BlowRadius * 1.6)
	if not aim then return nil end
	t.Idle = now + A.Stay
	t:Aim(aim)
	if not t.At then
		local dir = unit(flat(aim - t.Foot), t.Front)
		local way = t:Path(t:Edge(dir), dir, math.clamp(flat(aim - t.Foot).Magnitude * 0.6, 6, 30), 3, 0)
		t.At = way[#way]
		t:Set("Away", true)
		t:Show("Dive", t.At, A.Out)
		return A.Out
	end
	if now - t.Jumped >= A.JumpEvery - 0.1 and ActTurns.Ask(t, now, aim, A.Long / 2, A.Under + A.Air + A.Lie) then return jump(t, now, m, aim) end
	return swim(t, m, aim)
end

---------------------------------------------------------------- piloted
local Pilot = {}
LandWhale.Pilot = Pilot
local TELL = 0.2
local dive -- (below)

-- t.Dive = { By = the pilot, From (it is theirs then), On, X, Z, Yaw, Since (under), Want = when they tapped too soon, Tell, Bump (when next), Was (where it
--   was at the last bump), L = the leap: { Lands (WhaleDive.At), Yaw, T0 (it is out), Fall (seconds in the air when it dropped), Mid, Down (when it lies there) } }
function Pilot.Start(t, p)
	local now = os.clock()
	if t.Dive then
		t.Dive.By = p
		return
	end
	t.Dive = { By = p, From = math.max(now, t.Busy or 0), Tell = 0, Bump = 0 }
end

function Pilot.Press(t, _, now, since)
	local D = t.Dive
	if not D or not D.On then return end
	local L = D.L
	if not L then
		D.Want = now
	elseif not L.Fall then
		local u = now - L.T0
		-- (where the shadow was for them: they saw it a moment ago)
		if since and math.abs(since - u) < 0.35 then u = since end
		L.Want = u
	end
end

local function begin(t, D, now)
	D.On, D.Since = true, now
	local dir = PilotMath.Dir(D.By.X)
	if not t.At then
		local e = t:Edge(dir)
		t.At = t:Ground(e.X + dir.X * 4, e.Z + dir.Z * 4)
		t:Set("Away", true)
	end
	D.X, D.Z, D.Yaw, D.Was = t.At.X, t.At.Z, D.By.X, t.At
	t:Show("Steer", t.At, D.Yaw)
end

-- Where it would lie, out of a hole at x, z that way round, for WhaleDive.At: as far as its jump takes it, but never on the castle: along a wall it
-- slides off it, and its nose stops at one (that near, it falls back again) until it is far enough to come down behind it. Always the spot that is
-- the least out of its way. (The robots of tools/turrets look at this too, as a player sees it.)
local STEP = 3
function Pilot.Lands(t, x, z, yaw)
	local P, dir = t.A.Pilot, PilotMath.Dir(yaw)
	local spots, lands = {}, {}
	for far = -5 * STEP, WhaleDive.Lands(P, P.Air - P.Drop) + 4 * STEP, STEP do
		local at = V3(x + dir.X * far, t.Foot.Y, z + dir.Z * far)
		local free = clear(t, at, dir)
		local off = flat(free - at).Magnitude
		table.insert(spots, { Far = far, At = free, Off = off < 0.6 and 0 or off })
	end
	for i = 1, WhaleDive.LANDS do
		local far, best, bestS = WhaleDive.Lands(P, WhaleDive.Moment(P, i)), nil, math.huge
		for _, e in ipairs(spots) do
			local s = math.abs(e.Far - far) + e.Off
			if s < bestS then best, bestS = e, s end
		end
		local more = best.Off == 0 and math.clamp(far - best.Far, -STEP / 2, STEP / 2) or 0
		lands[i] = t:Ground(best.At.X + dir.X * more, best.At.Z + dir.Z * more)
	end
	return lands
end

-- The most of them it could lie on just now, not on the castle.
function Pilot.Best(t): number
	return WhaleDive.Best(t:Seen(), t.A.Long / 2, t.A.Wide / 2, function(c, way) return clear(t, c, way) end)
end

-- Out it comes. Who stands there goes with it for a moment.
local function leap(t, D, now)
	local P = t.A.Pilot
	local dir = PilotMath.Dir(D.Yaw)
	local hole = t:Ground(D.X + dir.X * P.Run, D.Z + dir.Z * P.Run)
	D.L, D.Want = { Yaw = D.Yaw, T0 = now + P.Under, Lands = Pilot.Lands(t, hole.X, hole.Z, D.Yaw) }, nil
	t:Show("Leap", hole, D.Yaw, P.Under, D.L.Lands)
	local G = P.Gulp
	t:Later(P.Under, function()
		local near = t:Near(hole + UP, G.Radius)
		table.sort(near, function(a, b) return flat(a.Position - hole).Magnitude < flat(b.Position - hole).Magnitude end)
		local models, lands, times = {}, {}, {}
		local side = V3(-dir.Z, 0, dir.X)
		for i, m in ipairs(near) do
			if #models >= G.Most then break end
			if not m.Data.IsBoss and m.Radius <= G.Size then
				local to = hole + dir * (G.Far + 2.5 * i) + side * ((i % 3 - 1) * 4.5)
				if flat(to - t.Foot).Magnitude < flat(hole - t.Foot).Magnitude then to = nil end -- (never towards the castle: it comes out where it was)
				local s, land = t:Take(m, "Swallowed", G.Seconds, { To = to, Over = true, Arc = G.Arc })
				if s > 0 then
					table.insert(models, m)
					table.insert(lands, land or hole)
					table.insert(times, s)
				end
			end
		end
		if #models > 0 then t:Show("Gulp", models, lands, times) end
	end)
end

local function drop(t, L, now, u)
	local A, P = t.A, t.A.Pilot
	local at = WhaleDive.At(P, L.Lands, u)
	L.Mid = t:Ground(at.X, at.Z)
	L.Fall, L.Down = u, now + P.Drop
	L.Best = Pilot.Best(t)
	t:Aim(L.Mid)
	t:Show("Fall", L.Mid, L.Yaw, P.Drop)
end

local function flop(t, D, L, now)
	local A, P, p = t.A, t.A.Pilot, D.By
	local dir = PilotMath.Dir(L.Yaw)
	local half = dir * (A.Long - A.Wide) * 0.5
	-- (what a leap into nothing left in the purse comes with the next one: Budget alone would keep half of it back)
	local shot = t:Shot(math.min(math.max(t:Budget(p:Due(t)), t._purse * t._rate * P.Spend), P.Most * t._rate))
	local all = shot.Total
	local mid = L.Mid
	local n = t:Line(mid - half + UP, mid + half + UP, A.Wide, all * (1 - A.SplashPart), { Shot = shot, From = mid + UP * 20, Kind = "Water" })
	local well = L.Best > 0 and math.clamp(n / (P.Good * math.min(L.Best, P.Full)), 0, 1) ^ 2 or 0
	if L.Best > 0 and p.Playing then p:Score(well, 0.5 * math.min(L.Best / 6, 1)) end -- (one or two left: missing them is no shame)
	t:Show("Flop", mid, dir, n, well)
	t:Later(0.3, function()
		local near = t:Near(mid + UP, A.SplashRadius)
		t:Share(near, all * A.SplashPart, { Shot = shot, From = mid, Kind = "Water" })
		for _, o in ipairs(near) do t:Soak(o, A.Soaks) end
		t:Done(shot)
	end)
	L.Up = now + P.Lie
end

-- its back runs into those over it
local function bump(t, D, now)
	local A, P = t.A, t.A.Pilot
	D.Bump = now + P.Bump
	local at = t:Ground(D.X, D.Z)
	local shot = t:Shot(P.Bump * t._rate * P.BumpShare)
	local n = t:Line(D.Was + UP, at + UP, A.Wake, shot.Left, { Shot = shot })
	t:Done(shot)
	D.Was = at
	if n > 0 then t:Show("Bump", at, n) end
end

dive = function(t, D, now, dt)
	local P, p = t.A.Pilot, D.By
	if not D.On then
		if not p.Playing then t.Dive = nil elseif now >= D.From then begin(t, D, now) end
		return
	end
	t.Idle = now + t.A.Stay
	local L = D.L
	if not L then
		if not p.Playing then -- (it goes on by itself from here)
			t.Dive, t.Jumped = nil, now
			return
		end
		WhaleDive.Swim(D, p.X, dt, P, now - D.Since, t.Foot.X, t.Foot.Z, t.Range)
		t.At = t:Ground(D.X, D.Z)
		if now >= D.Tell then
			D.Tell = now + TELL
			t:Show("Track", t.At, D.Yaw, Pilot.Best(t))
		end
		if now >= D.Bump then bump(t, D, now) end
		local under = now - D.Since
		if under >= P.Breath or D.Want and under >= P.Ready then
			if D.Want then p:Score(p.Skill, 0) end -- (nothing changes, but they are at it)
			leap(t, D, now)
		elseif D.Want and now - D.Want > P.Early then
			D.Want = nil
		end
		return
	end
	local u = now - L.T0
	if not L.Fall then
		if L.Want and u >= P.Soonest then drop(t, L, now, math.clamp(L.Want, P.Soonest, P.Air - P.Drop))
		elseif u >= P.Air - P.Drop then drop(t, L, now, P.Air - P.Drop) end
	elseif not L.Up then
		if now >= L.Down then flop(t, D, L, now) end
	elseif now >= L.Up then
		local dir = PilotMath.Dir(L.Yaw)
		D.L, D.X, D.Z, D.Since, D.Tell = nil, L.Mid.X + dir.X * P.Past, L.Mid.Z + dir.Z * P.Past, now, 0
		t.At = t:Ground(D.X, D.Z)
		D.Was = t.At
	end
end

---------------------------------------------------------------- always
function LandWhale.Stop(t) ActTurns.Leave(t) end

function LandWhale.Step(t, now, dt)
	if t.Dive then dive(t, t.Dive, now, dt) end
	if t.At and now > t.Idle and not t.Dive then
		t:Show("Home", t.At, t.A.Out)
		t:Set("Away", false)
		t.At = nil
	end
end

return LandWhale
