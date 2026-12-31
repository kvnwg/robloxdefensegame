-- Giant Yo-Yo (Shared.Turrets.GiantYoYo): down the wall, out over the ground to the end of its string (or to the next wall), a
-- moment on the spot, and back the same way. Everybody it meets is hit once on the way out and once on the way back. At those who hover
-- over its own building it goes across the roof.
-- Shows: Cast(corners of its way over the ground, seconds down the wall, out, on the spot, back to the wall, up the wall);
--   Whack(monsters it just hit, at most 12), at most every 0.12 s.
-- Piloted (Act.Pilot) it is a flail (t.Fling): down the wall, round and round on the pilot's ring while they hold, and home when they let go or when
-- it has spun too long.
-- Shows: Fling(where it lands at the wall, seconds until it is there); Swing(where it is, its speed) every Tell seconds; Whack as above;
--   Yank(from where, back to where at the wall, seconds, seconds up the wall, has it run down, how many stand in its way).
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local ActAim = require(game:GetService("ReplicatedStorage").Shared.Util.ActAim)
local PilotMath = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMath)
local V3 = Vector3.new
local GiantYoYo = {}

function GiantYoYo.Act(t, now)
	local A = t.A
	if t.Yo or t.Fling then return nil end
	local high = math.clamp(t.Height / A.HighAt, 0, 1)
	local length = A.String[1] + (A.String[2] - A.String[1]) * high
	local aim, m = ActAim.Thick(t, 6)
	if not aim then return nil end
	if m then -- (where the crowd will be when it gets there)
		local far = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z).Magnitude
		aim = ActAim.Crowd(t, m, A.Throw, 0.22 + t.Height / A.Wall + A.Out * math.min(far / length, 1))
	end
	local muzzle = t:Aim(aim)
	local way = ActAim.Deck(t, aim, length, A.Radius)
	if not way then
		local dir = V3(aim.X - t.Foot.X, 0, aim.Z - t.Foot.Z)
		local from = t:Edge(dir) + (dir.Magnitude > 0.1 and dir.Unit or t.Front) * (A.Radius * 0.7) -- (it runs down clear of the wall)
		from = t:Ground(from.X, from.Z)
		way = t:Path(from, aim - from, length, A.Radius, 0)
	end
	local from = way[1]
	local far, wall = ActPath.Length(way), math.max(muzzle.Y - from.Y, 0)
	local yo = { Way = way, Far = far, New = {}, Tell = 0, Hit = { {}, {}, {} } }
	-- (a wall that cuts its way short makes it no slower)
	local cut = math.max(far / length, 0.25)
	yo.Down, yo.Up = 0.22 + wall / A.Wall, 0.12 + wall / A.Wall
	yo.Out, yo.Back = A.Out * cut, A.Back * cut
	yo.Shot = t:Shot(t:Budget(math.max(A.Every, (yo.Down + yo.Out + A.Sleep + yo.Back + yo.Up) * t._rate))) -- (its way takes as long however fast it earns)
	yo.T1 = now + yo.Down      -- it is on the ground
	yo.T2 = yo.T1 + yo.Out     -- at the end of its string
	yo.T3 = yo.T2 + A.Sleep    -- off it goes
	yo.T4 = yo.T3 + yo.Back    -- back at the wall
	yo.T5 = yo.T4 + yo.Up      -- in the hand
	t.Yo = yo
	t:Show("Cast", way, yo.Down, yo.Out, A.Sleep, yo.Back, yo.Up)
	return A.Every
end

local flail -- (below)

function GiantYoYo.Step(t, now, dt)
	local A, yo = t.A, t.Yo
	if t.Fling then flail(t, t.Fling, now, dt) end
	if not yo or now < yo.T1 then return end
	if now < yo.T4 then
		local leg = now < yo.T2 and 1 or now < yo.T3 and 2 or 3
		local d = leg == 1 and (now - yo.T1) / yo.Out * yo.Far or leg == 2 and yo.Far or (yo.T4 - now) / yo.Back * yo.Far
		local share = leg == 1 and A.Part or leg == 2 and A.Spin or 1 - A.Part - A.Spin
		local at = ActPath.At(yo.Way, d) + V3(0, A.Radius, 0)
		for _, m in ipairs(t:Near(at, leg == 2 and A.Throw or A.Radius)) do
			if not yo.Hit[leg][m] then
				yo.Hit[leg][m] = true
				t:Hurt(m, yo.Shot.Total * share / (m.Data.IsBoss and 1 or A.Full), { Shot = yo.Shot, From = at })
				table.insert(yo.New, m)
			end
		end
	end
	if #yo.New > 0 and now >= yo.Tell then
		yo.Tell = now + 0.12
		t:Show("Whack", yo.New)
		yo.New = {}
	end
	if now >= yo.T5 then
		t:Done(yo.Shot)
		t.Yo = nil
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
GiantYoYo.Pilot = Pilot

local function throw(t, p, now)
	local A, P = t.A, t.A.Pilot
	local to = p:Spot(t)
	local muzzle = t:Aim(to)
	local dir = V3(to.X - t.Foot.X, 0, to.Z - t.Foot.Z)
	local foot = t:Edge(dir) + (dir.Magnitude > 0.1 and dir.Unit or t.Front) * (P.Radius + 0.3)
	foot = t:Ground(foot.X, foot.Z)
	local down = P.Flick + math.max(muzzle.Y - foot.Y, 0) / A.Wall
	t.Fresh = false
	t.Fling = { By = p, Foot = foot, At = foot, X = foot.X, Z = foot.Z, VX = 0, VZ = 0, To = to, From = now + down, Shot = t:Shot(t:Budget(p:Due(t))),
		Hit = {}, New = {}, Whack = 0, Tell = 0, Look = now + down + P.Look, Good = 0 }
	t:Show("Fling", foot, down)
end

-- whom it hits where it is: how fast it goes makes how good that is
local function strike(t, F, from, now, speed, each)
	local P = t.A.Pilot
	local n = 0
	for _, m in ipairs(t:Along(from, F.At, 2 * (P.Radius + P.Reach))) do
		if now >= (F.Hit[m] or 0) then
			F.Hit[m] = now + P.Again
			n += 1
			t:Hurt(m, each or F.Shot.Left * P.Share, { Shot = F.Shot, From = F.At })
			if speed >= P.Fast and not m.Data.IsBoss then
				t:Move(m, m.Ground + V3(F.VX, 0, F.VZ) / speed * P.Knock, 0.8, 0.22)
			end
			if #F.New < 12 then table.insert(F.New, m) end
		end
	end
	if #F.New > 0 and now >= F.Whack then
		F.Whack = now + 0.2
		t:Show("Whack", F.New)
		F.New = {}
	end
	return n
end

local function pull(t, F, now, dead)
	local A, P = t.A, t.A.Pilot
	local back = F.Foot - F.At
	local far = V3(back.X, 0, back.Z).Magnitude
	F.Home, F.Dead, F.Start = now, dead, F.At
	F.Secs = dead and math.min(far / P.Drags, P.Bring) or far / P.Pull
	F.Secs = math.max(F.Secs, 0.06)
	F.Up = 0.12 + math.max(t.Height, 0) / A.Wall
	F.VX, F.VZ = back.X / F.Secs, back.Z / F.Secs
	F.Hit = {}
	F.N = #t:Along(F.At, F.Foot, 2 * (P.Radius + P.Reach))
	F.Each = F.Shot.Left / math.max(F.N, 1)
	t:Show("Yank", F.At, F.Foot, F.Secs, F.Up, dead, F.N)
	local p = F.By
	if p.Playing and (dead or F.N > 0) then p:Score(dead and 0 or F.N / math.clamp(#t:Seen() * P.Enough, 1, P.Full), P.Score * 1.5) end
end

flail = function(t, F, now, dt)
	local P, p = t.A.Pilot, F.By
	if not F.Home then
		t:Feed(F.Shot, dt * t._rate)
		p.PaidAt = now
		if now < F.From then return end
		if p.Playing then F.To = p:Spot(t) end
		local from = F.At
		PilotMath.Whirl(F, F.To.X, F.To.Z, dt, P.Swing, function(x, z, dx, dz, max)
			local at, n = t:Bounce(V3(x, F.At.Y + 1, z), V3(dx, 0, dz), max, P.Radius, true)
			if not at then return nil end
			return math.sqrt((at.X - x) ^ 2 + (at.Z - z) ^ 2), n.X, n.Z
		end)
		F.At = t:Ground(F.X, F.Z)
		local speed = math.sqrt(F.VX * F.VX + F.VZ * F.VZ)
		F.Good += strike(t, F, from, now, speed) * math.min(speed / P.Fast, 1)
		if now >= F.Look then
			F.Look = now + P.Look
			if p.Playing then p:Score(F.Good / math.clamp(#t:Seen() * P.Enough, 1, P.Full), P.Score) end
			F.Good = 0
		end
		local dead = now >= F.From + P.Last
		if dead or not p.Held and now >= F.From + 0.15 then
			pull(t, F, now, dead)
		elseif now >= F.Tell then
			F.Tell = now + P.Tell
			t:Show("Swing", F.At, V3(F.VX, 0, F.VZ))
		end
	elseif now < F.Home + F.Secs + P.Tell then
		local from = F.At
		local at = F.Start:Lerp(F.Foot, math.min((now - F.Home) / F.Secs, 1))
		F.At = t:Ground(at.X, at.Z)
		strike(t, F, from, now, 0, F.Each)
	elseif now >= F.Home + F.Secs + F.Up then
		t:Done(F.Shot)
		t.Fling, t.NextThrow = nil, now + P.Next
	end
end

function Pilot.Start(t, p)
	t.NextThrow = 0
	if t.Fling then t.Fling.By = p end
end

function Pilot.Press(t)
	if t.Yo then -- (it was out by itself: whoever sits down doesn't wait for it)
		t:Done(t.Yo.Shot)
		t.Yo = nil
	end
	t.Fresh = true -- (pressed while it is still on its way home: it goes out again from there)
end

function Pilot.Step(t, p, now)
	local F = t.Fling
	t:Aim(F and F.At or p:Spot(t))
	if t.Fresh and not F and not t.Yo and now >= t.NextThrow then throw(t, p, now) end
end

return GiantYoYo
