-- Land Whale (Shared.Turrets.LandWhale): dives when somebody comes and swims under the lane in legs of Act.Every seconds, to and fro through
-- the thickest crowd; its back runs into them, and under them it blows. Every Act.JumpEvery seconds it looks for the strip, any way round, with
-- the most monsters on it, jumps out at one end and falls on the whole of it; a wave runs out round it. Nobody is moved by it (no Grit), only soaked.
-- Shows: Dive(where it comes up, seconds); Swim(from, to, seconds, part of the way after which it blows, deep?); Blow(where, monsters hit); Jump(from, the middle of the strip, which way,
--   seconds under, in the air); Flop(where, which way, monsters hit); Home(from, seconds). State: Away = is it out there.
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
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
	local A = t.A
	local out = unit(flat(c - t.Foot), t.Front)
	local edge = flat(t:Edge(out) - t.Foot).Magnitude
	local far = flat(c - t.Foot).Magnitude
	local need = edge + A.Wide * 0.5 * (1 - math.abs(out:Dot(dir))) + A.Long * 0.5 * math.abs(out:Dot(dir)) - 0.5
	local p = t.Foot + out * math.max(far, need)
	return t:Ground(p.X, p.Z)
end

local function jump(t, now, m, aim)
	local A = t.A
	local wait_ = A.Under + A.Air
	local c = m and ActAim.Crowd(t, m, A.Wide, wait_) or aim
	local out = unit(flat(c - t.Foot), t.Front)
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
	local shot = t:Shot(t:Budget(math.min(now - t.Jumped, A.Bank)) * A.JumpShare)
	t.Jumped = now + wait_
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

function LandWhale.Stop(t) ActTurns.Leave(t) end

function LandWhale.Step(t, now)
	if t.At and now > t.Idle then
		t:Show("Home", t.At, t.A.Out)
		t:Set("Away", false)
		t.At = nil
	end
end

return LandWhale
