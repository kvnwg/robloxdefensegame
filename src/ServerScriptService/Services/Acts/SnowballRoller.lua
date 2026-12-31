-- Snowball Roller (Shared.Turrets.SnowballRoller): lets a ball drop to the ground in front of the building and roll at the
-- crowd. A monster it meets is hurt a little and makes it bigger; small ones are really in the ball from then on (t:Take), big
-- ones are only shoved along. At the end of its way, at a wall, on a boss or when nobody is left ahead it bursts: whoever is in
-- it falls out there, as far along as its Grit lets it come, and everything around gets what the ball has left. At those who hover over
-- its own building it rolls across the roof.
-- At a castle's Forge (t:Served, only with GameConfig.Combos) it melts on its way and bursts as warm water: whoever it hits is wet, not frosted.
-- Shows: Roll(ball number, from, seconds it falls, corners of its way (Util.ActPath), studs a second); Pick(ball number, the
-- monsters it picked up (at most 12), its radius now), at most every 0.2 s; Burst(ball number, where, how wide, monsters hit).
-- Piloted (Act.Pilot): one ball at a time, that goes where the pilot steers it, slides along walls and grows as it rolls (its DPS goes into it
-- meanwhile). It bursts when the pilot says so, on a boss, at the end of the turret's range or after Last seconds. The more it
-- catches, the better the pilot.
-- Shows: Steer(ball number, from, seconds it falls, where it lands, yaw, speed); Track(ball number, where, yaw, radius, monsters in it) every
-- Tell seconds; Burst as above.
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local ActPath = require(RS.Shared.Util.ActPath)
local PilotMath = require(RS.Shared.Util.PilotMath)
local V3 = Vector3.new
local SnowballRoller = {}

function SnowballRoller.Start(t)
	t.Balls, t.Made = {}, 0
end

function SnowballRoller.Act(t, now)
	local A = t.A
	if #t.Balls >= A.Balls then return nil end
	local aim = ActAim.Thick(t, 8)
	if not aim then return nil end
	local muzzle = t:Aim(aim)
	local way = ActAim.Deck(t, aim, A.Length, A.Radius)
	local from = way and way[1] or t:Edge(aim - t.Foot)
	way = way or t:Path(from, aim - from, A.Length, A.Radius, 0)
	local falls = 0.25 + math.sqrt(math.max(muzzle.Y - from.Y, 0) / 60)
	t.Made += 1
	table.insert(t.Balls, { No = t.Made, Shot = t:Shot(t:Budget(A.Every)), Way = way, Length = ActPath.Length(way), From = now + falls,
		At = from, R = A.Radius, Picked = 0, In = {}, Hit = {}, New = {}, Tell = 0, Look = 0 })
	t:Show("Roll", t.Made, muzzle, falls, way, A.Speed)
	return A.Every
end

local function burst(t, ball, at)
	local A = t.A
	local wide = A.Burst + A.BurstGrow * ball.Picked
	for i, m in ipairs(ball.In) do -- all round, the first ones next to the middle
		local a = i * 2.4
		t:Back(m, at + V3(math.cos(a), 0, math.sin(a)) * (1 + 0.6 * i))
	end
	local n = t:Blast(at, wide, ball.Shot.Left, { Shot = ball.Shot, Kind = t:Served("Forge") and "Water" or "Snow" })
	t:Done(ball.Shot)
	t:Show("Burst", ball.No, at, wide, n)
	return n
end

-- What the ball rolls into gets stuck in it. Returns true when that is a boss: it bursts there. most, seconds: how many small ones roll along at once
-- and for how long; max: how big it gets.
local function pickUp(t, ball, at, dir, most, seconds, max): boolean
	local A, boss = t.A, false
	for _, m in ipairs(t:Near(at, ball.R)) do
		if not ball.Hit[m] then
			ball.Hit[m] = true
			ball.Picked += 1
			ball.R = math.min(ball.R + A.Wider, max)
			t:Hurt(m, ball.Shot.Total * A.Pick, { Shot = ball.Shot, Kind = t:Served("Forge") and "Water" or "Snow", From = at })
			if m.Data.IsBoss then
				boss = true
			elseif m.Health > 0 and ball.Picked <= most then
				-- (a function: it falls out where the ball is, should it still roll when the time is over)
				if m.Radius <= A.CarrySize and t:Take(m, "Rolled", seconds, { To = function() return ball.At end }) > 0 then
					table.insert(ball.In, m)
				else
					t:Move(m, m.Ground + dir * A.Carry, 0, A.Carry / A.Speed)
				end
			end
			table.insert(ball.New, m)
		end
	end
	return boss
end

local steered -- (below)

function SnowballRoller.Step(t, now, dt)
	local A = t.A
	if t.Steered then steered(t, t.Steered, now, dt) end
	for i = #t.Balls, 1, -1 do
		local ball = t.Balls[i]
		if now >= ball.From then
			local d = (now - ball.From) * A.Speed
			local at, dir = ActPath.At(ball.Way, d)
			ball.At = at
			at += V3(0, ball.R, 0)
			local stop = pickUp(t, ball, at, dir, A.CarryMost, 2, A.RadiusMax) or d >= ball.Length
			if #ball.New > 0 and now >= ball.Tell then
				ball.Tell = now + 0.2
				t:Show("Pick", ball.No, ball.New, ball.R)
				ball.New = {}
			end
			if ball.Picked > 0 and now >= ball.Look and not stop then
				ball.Look = now + 0.2
				stop = true
				for _, m in ipairs(t:Along(at, at + dir * A.Ahead, 2 * A.Burst)) do
					if not ball.Hit[m] then
						stop = false
						break
					end
				end
			end
			if stop then
				table.remove(t.Balls, i)
				burst(t, ball, at)
			end
		end
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
SnowballRoller.Pilot = Pilot

function Pilot.Start(t, p)
	t.NextBall = 0
	if t.Steered then t.Steered.By = p end -- (back at it while the last one still rolls)
end

local function roll(t, p, now)
	local P = t.A.Pilot
	local yaw = p.X
	local dir = PilotMath.Dir(yaw)
	local muzzle = t:Aim(t.Foot + dir * 30)
	local from = t:Edge(dir)
	local falls = 0.25 + math.sqrt(math.max(muzzle.Y - from.Y, 0) / 60)
	t.Made += 1
	t.Steered = { No = t.Made, Shot = t:Shot(t:Budget(p:Due(t))), By = p, X = from.X, Z = from.Z, Yaw = yaw, From = now + falls, At = from,
		R = t.A.Radius, Picked = 0, In = {}, Hit = {}, New = {}, Tell = 0 }
	t:Show("Steer", t.Made, muzzle, falls, from, yaw, P.Speed)
end

-- (its pilot got off or does nothing: it rolls straight on and bursts by itself)
steered = function(t, ball, now, dt)
	local A, P, p = t.A, t.A.Pilot, ball.By
	-- its DPS goes into the ball from the moment it leaves the hand, also on its way down a high wall
	if ball.Shot.Total < P.Most * t._rate then t:Feed(ball.Shot, dt * t._rate) end
	p.PaidAt = now
	if now < ball.From then return end
	PilotMath.Roll(ball, p.Playing and p.X or ball.Yaw, dt, P.Speed, P.Turn, function(x, z, dx, dz, max)
		local at, n = t:Bounce(V3(x, ball.At.Y + 1, z), V3(dx, 0, dz), max, A.Radius, true)
		if not at then return nil end
		return math.sqrt((at.X - x) ^ 2 + (at.Z - z) ^ 2), n.X, n.Z
	end)
	ball.At = t:Ground(ball.X, ball.Z)
	ball.R = math.min(ball.R + P.Swell * dt, P.RadiusMax)
	local out = V3(ball.X - t.Foot.X, 0, ball.Z - t.Foot.Z).Magnitude
	local boss = pickUp(t, ball, ball.At + V3(0, ball.R, 0), PilotMath.Dir(ball.Yaw), P.CarryMost, P.Carry, P.RadiusMax)
	if boss or ball.Burst or out >= t.Range or now - ball.From >= P.Last then
		local there = #t:Seen()
		t.Steered, t.NextBall = nil, now + P.Next
		local n = burst(t, ball, ball.At + V3(0, ball.R, 0))
		if p.Playing then p:Score(boss and 1 or n / math.clamp(there, 1, P.Full), n > 0 and P.Score or P.Score * 0.5) end
	elseif now >= ball.Tell then
		ball.Tell = now + P.Tell
		t:Show("Track", ball.No, ball.At, ball.Yaw, ball.R, ball.Picked)
	end
end

function Pilot.Press(t, _, now)
	local ball = t.Steered
	if ball and now >= ball.From then ball.Burst = true end
end

function Pilot.Step(t, p, now)
	if not t.Steered and now >= t.NextBall then roll(t, p, now) end
end

return SnowballRoller
