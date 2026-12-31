-- Spring Glove (Shared.Turrets.SpringGlove): pulls back, shoots out along a straight line (a wall stops it) and hits the monster
-- it went for; that one flies back and knocks into those behind it, who take the rest of the punch when it lands. It punches ahead of whoever
-- walks, by how fast they really get on: in a crowd that is hardly at all.
-- Piloted (Act.Pilot): the pilot turns it and punches. The first monster on that line gets it (Util.PilotMath First), and it flies off to the side it
-- wasn't hit on, like a ball on a pool table (Carom): into the thickest of the others, when it is well aimed.
-- Shows: Punch(where to, seconds it pulls back, seconds it shoots out); Pow(where the glove hit, or false: nobody);
--   Crash(where the monster landed, how many it knocked into).
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local PilotMath = require(RS.Shared.Util.PilotMath)
local V3 = Vector3.new
local SpringGlove = {}

-- way: where it flies (nil: away from here); done(n): how many it hit in all
local function hit(t, shot, target, at, way: Vector3?, done)
	local A = t.A
	-- whoever is at the glove: the one it went for, else the nearest there
	local near = t:Near(at, A.Wide)
	local m = target and table.find(near, target) and target or near[1]
	if not m then
		t:Done(shot)
		t:Show("Pow", false)
		if done then done(0) end
		return
	end
	local where = m.Position
	t:Hurt(m, shot.Total * (way and A.Pilot.Fist or m.Data.IsBoss and 1 or A.Fist), { Shot = shot, Single = true })
	t:Show("Pow", where)
	local away = way or V3(where.X - t.Foot.X, 0, where.Z - t.Foot.Z)
	away = way or away.Magnitude > 0.5 and away.Unit or t.Front
	local far, wide = way and A.Pilot.Throw or A.Throw, way and A.Pilot.Crash or A.Crash
	local function crash(spot)
		local n = t:Blast(spot, wide, shot.Left, { Shot = shot })
		t:Done(shot)
		if n > 0 then t:Show("Crash", spot, n) end
		if done then done(math.max(n, 1)) end
	end
	if way and (m.Radius or 0) >= A.Pilot.Heavy then
		-- a big one stays where it is, and the blow shakes everybody round it (once more itself)
		crash(m.Ground)
		return
	end
	local short = false
	local studs = m.Health > 0 and t:Move(m, m.Ground + away * far, A.Arc, A.Air, { Flip = true, OnLand = function(s)
		if not short then crash(s.Ground) end
	end }) or 0
	if way and studs < far * 0.6 then
		-- a pilot was shown a ring: too heavy, down, or thrown about enough already, the blow goes on to there without it
		short = true
		local spot = where + away * far
		crash(t:Ground(spot.X, spot.Z))
		return
	end
	if studs > 0 then return end
	crash(where) -- (too heavy, or down: the ones round it take the rest)
end

function SpringGlove.Start(t)
	t.Was, t.Look = {}, 0
end

-- where everybody was a moment ago
function SpringGlove.Step(t, now)
	if now < t.Look then return end
	t.Look = now + t.A.Watch / 2
	local was = {}
	for _, m in ipairs(t:Seen()) do
		local w = t.Was[m]
		-- (the last look but one: a step is short against how they push each other about)
		was[m] = { At = m.Position, T = now, Before = w and { At = w.At, T = w.T } or nil }
	end
	t.Was = was
end

-- where a monster will be in so many seconds
local function ahead(t, m, seconds): Vector3
	if m.Target or not m.Facing then return m.Position end
	local w = t.Was[m]
	w = w and (w.Before or w)
	local since = w and os.clock() - w.T or 0
	local pace = m.Facing * m.Speed
	if since > 0.05 then
		local d = (m.Position - w.At) / since
		pace = V3(d.X, 0, d.Z)
		if pace.Magnitude > m.Speed then pace = pace.Unit * m.Speed end
	end
	return m.Position + pace * seconds
end

function SpringGlove.Act(t)
	local A = t.A
	local target, aim = t:Pick("First")
	if not aim then return nil end
	if not target then -- (its gunner points at the ground: whoever is nearest there)
		target = ActAim.Grab(t, aim, A.Grab)
		aim = target and target.Position or aim
	end
	t:Aim(aim)
	local fly = math.max((aim - t.Pos).Magnitude / A.Speed, 0.05)
	aim = t:Stop(target and ahead(t, target, A.Windup + fly) or aim)
	t:Show("Punch", aim, A.Windup, fly)
	t:Later(A.Windup + fly, function() hit(t, t:Shot(t:Budget(A.Every)), target, aim) end)
	return A.Every
end

---------------------------------------------------------------- piloted
local Pilot = {}
SpringGlove.Pilot = Pilot

local function punch(t, p, now)
	local A, P = t.A, t.A.Pilot
	local dir = PilotMath.Dir(p.X)
	local m, side = PilotMath.First(t:Seen(), t.Foot.X, t.Foot.Z, dir, t.Range, P.Slack)
	local aim = m and m.Position or t:Ground(t.Foot.X + dir.X * t.Range * 0.8, t.Foot.Z + dir.Z * t.Range * 0.8) + V3(0, 1.5, 0)
	local fly = math.max((aim - t.Pos).Magnitude / A.Speed, 0.05)
	aim = t:Stop(m and ahead(t, m, P.Windup + fly) or aim)
	t:Aim(t.Foot + dir * 30)
	t.Ready, t.Want = now + P.Next, nil
	local least = m and (m.Radius or 0) >= P.Heavy and P.Score.Heavy or 0
	local there = math.clamp(#t:Seen() * 0.6, 1, P.Full)
	t:Show("Punch", aim, P.Windup, fly)
	t:Later(P.Windup + fly, function()
		hit(t, t:Shot(t:Budget(p:Due(t))), m, aim, PilotMath.Carom(dir, side, P.Side), function(n)
			if p.Playing then p:Score(n > 0 and math.max((n - 1) / there, least) or 0, n > 0 and P.Score.Hit or P.Score.Miss) end
		end)
	end)
end

function Pilot.Start(t)
	t.Ready, t.Want = 0, nil
end

function Pilot.Press(t, _, now)
	t.Want = now
end

function Pilot.Step(t, p, now)
	t:Aim(t.Foot + PilotMath.Dir(p.X) * 30)
	if t.Want and now >= t.Ready then punch(t, p, now) end
end

return SpringGlove
