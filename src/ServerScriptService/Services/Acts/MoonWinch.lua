-- Moon Winch (Shared.Turrets.MoonWinch): one pull at the chain every Act.Every seconds while somebody is there; with each one Act.Stones
-- stones come off the moon and fall on the crowd. After Act.Pulls of them it hangs over the thickest of it, and falls. What it threw up
-- comes down round it a moment later, while it lies there; then it is off home and the winding starts again. By night (RunState IsNight) it is wider.
-- Shows: Pull(where it will hang, seconds); Stones(where each comes down, seconds); Drop(where, seconds it hangs, seconds it falls, how wide);
--   Land(where, monsters hit). State: Down = how far it is, 0 (over the horizon) to 1 (over the lane); Night = is it wide.
-- Piloted (Pilot) it is dribbled like a ball: it bounces where the pilot points, and the button slams it down. At the very top is the right moment: then the
--   next bounce goes higher, and after three of them the whole moon goes up, and comes down with all that was put aside.
--   Ball(where, seconds until it is there; nothing: it goes home); Drift(where it is now); Slam(where to, seconds, how well);
--   Thud(where, monsters hit, which bounce comes now, how well or nil: nobody touched it, was that the big one?).
local RunState = game:GetService("ReplicatedStorage"):WaitForChild("RunState")
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local ActTurns = require(script.Parent.Parent.ActTurns)
local V3 = Vector3.new
local UP = Vector3.yAxis
local MoonWinch = {}

function MoonWinch.Start(t)
	t.N, t.Since = 0, os.clock()
	t.Night = RunState:GetAttribute("IsNight") == true
	t:Set("Down", 0)
	t:Set("Night", t.Night)
end

local function wide(t)
	return t.A.Radius * (t.Night and t.A.Night or 1)
end

-- stones on n monsters of the crowd round a point (or round the gunner's aim); seconds = what they spend together
local function stones(t, at, r, n, seconds, fly)
	local A = t.A
	local near = t:Near(at + UP, r)
	local list = {}
	for i = 1, n do
		local m = #near > 0 and table.remove(near, t.Rng:NextInteger(1, #near)) or nil
		local p
		if m then
			p = ActAim.Lead(m, fly)
		else
			local a, far = t.Rng:NextNumber(0, math.pi * 2), r * 0.7 * t.Rng:NextNumber() ^ 0.5
			p = at + V3(math.cos(a), 0, math.sin(a)) * far
		end
		list[i] = t:Ground(p.X, p.Z)
	end
	local shot = t:Shot(seconds)
	t:Show("Stones", list, fly)
	t:Later(fly, function()
		for _, p in ipairs(list) do t:Blast(p + UP, A.StoneRadius, shot.Total / n, { Shot = shot, From = p + UP * 30, Kind = "Drop" }) end
		t:Done(shot)
	end)
end

-- never on the castle: it comes down in front of it, its rim at the wall
local function clear(t, aim, r)
	return ActAim.Clear(t, aim, r * 0.86 + 1)
end

local function drop(t, now, m, aim)
	local A = t.A
	local r = wide(t)
	local all = A.Hang + A.Fall
	if m then aim = ActAim.Crowd(t, m, r, all) end
	local at = clear(t, aim, r)
	local shot = t:Shot(t:Budget(math.min((now - t.Since) * t._rate, A.Bank)) * A.LandShare)
	t.N, t.Since, t.Busy = 0, now + all, now + all + A.Lie
	t:Show("Drop", at, A.Hang, A.Fall, r)
	t:Later(all, function()
		t:Show("Land", at, (t:Blast(at + UP, r + 1.5, shot.Total, { Shot = shot, From = at + UP * 40, Kind = "Drop" })))
		t:Done(shot)
		stones(t, at, r + 6, A.After, t:Budget(A.Every) * A.StoneShare, A.Lie)
		t:Set("Down", 0)
	end)
	return all + A.Lie
end

function MoonWinch.Stop(t) ActTurns.Leave(t) end

function MoonWinch.Act(t, now)
	local A = t.A
	local m, aim = t:Pick("Pack", wide(t))
	if not aim then return nil end
	t:Aim(aim)
	local night = RunState:GetAttribute("IsNight") == true
	if night ~= t.Night and t.N < A.Pulls * 0.7 then
		t.Night = night
		t:Set("Night", night)
	end
	if t.N >= A.Pulls then
		return drop(t, now, m, aim)
	end
	-- (one more pull and it hangs over the lane: is somebody else there? Then it stays where it is and they get stones)
	if t.N < A.Pulls - 1 or ActTurns.Ask(t, now, clear(t, aim, wide(t)), wide(t), A.Every + A.Hang + A.Fall + A.Lie) then t.N += 1 end
	t:Set("Down", math.floor(t.N / A.Pulls * 100 + 0.5) / 100)
	t:Show("Pull", clear(t, aim, wide(t)), A.Every)
	stones(t, t:Ground(aim.X, aim.Z), wide(t), A.Stones, t:Budget(A.Every) * A.StoneShare, A.StoneFly)
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
MoonWinch.Pilot = Pilot

function Pilot.Start(t)
	ActTurns.Leave(t)
	t.N = 0
	t:Set("Down", 0)
end

function Pilot.Rest(t)
	if t.Ball then t:Show("Ball") end
	t.Ball, t.N, t.Since = nil, 0, os.clock()
end

-- the most there are in one place for this one
local function most(t, r, full)
	local all = {}
	for _, m in ipairs(t:Seen()) do table.insert(all, m.Ground) end
	local _, n = PilotMoves.Spots(all, r, 1)
	return math.clamp(n, 1, full)
end

local function thud(t, p, B, now)
	local A, P, big, well = t.A, t.A.Pilot, B.N == #t.A.Pilot.Tops, B.Well
	local r = big and wide(t) + 1.5 or P.Radius
	local due = p:Due(t)
	local put = 0
	if big then due += B.Save B.Save = 0 else
		put = math.min(due * P.Save, math.max(P.Most * t._rate - B.Save, 0))
		B.Save += put
	end
	local shot = t:Shot(t:Budget(due - put))
	local best = most(t, r, big and P.FullBig or P.Full)
	local n = t:Blast(B.At + UP, r, shot.Total, { Shot = shot, From = B.At + UP * 40, Kind = "Drop" })
	t:Done(shot)
	if p.Playing then
		p:Score((well or 0) * math.min(n / (best * 0.85), 1), well and (big and P.ScoreBig or P.Score) or P.Fell)
	end
	-- the next one: a good slam sends it higher, a poor one it begins again
	B.N = big and 1 or well == 1 and B.N + 1 or (not well or well > 0.5) and B.N or 1
	if B.N == #P.Tops then ActTurns.Ask(t, now, B.At, wide(t), P.Ups[B.N] * 2 + P.LieBig) end
	t:Show("Thud", B.At, n, B.N, well, big)
	B.T0, B.Up, B.Slam, B.Well = now + (big and P.LieBig or P.Lie), P.Ups[B.N], nil, nil
end

function Pilot.Press(t, p, now, since)
	local B, P = t.Ball, t.A.Pilot
	if not B or B.Slam or now < B.T0 then return end
	local at = now - B.T0
	if since and math.abs(since - at) <= 0.25 then at = since end -- (when it left the ground over there)
	B.Well = PilotMoves.OnTop(at, B.Up, P)
	local big = B.N == #P.Tops
	B.Slam = now + (big and P.SlamBig or P.Slam)
	t:Show("Slam", B.At, B.Slam - now, B.Well)
end

function Pilot.Step(t, p, now, dt)
	local B, P = t.Ball, t.A.Pilot
	local to = p:Spot(t)
	t:Aim(B and B.At or to)
	local x, z = PilotMoves.Clear(t.Foot, to.X, to.Z, B and B.N == #P.Tops and wide(t) * P.NearBig or P.Near)
	if not B then
		if now < (t.Busy or 0) then return end -- (it is lying there from before)
		B = { X = x, Z = z, At = t:Ground(x, z), N = 1, Up = P.Ups[1], T0 = now + P.Come - P.Ups[1], Save = 0, Tell = 0 }
		t.Ball = B
		t.Night = RunState:GetAttribute("IsNight") == true
		t:Set("Night", t.Night)
		t:Show("Ball", B.At, P.Come)
		return
	end
	if B.Slam then
		if now >= B.Slam then thud(t, p, B, now) end
		return
	end
	if now < B.T0 then return end -- (it lies there)
	PilotMoves.Follow(B, x, z, dt, P.Speed, P.Soft)
	B.At = t:Ground(B.X, B.Z)
	if now >= B.T0 + 2 * B.Up then
		thud(t, p, B, now)
	elseif now >= B.Tell then
		B.Tell = now + P.Tell
		t:Show("Drift", B.At)
	end
end

return MoonWinch
