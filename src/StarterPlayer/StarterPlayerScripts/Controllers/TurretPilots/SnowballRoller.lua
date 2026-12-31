-- Piloting the Snowball Roller (Controllers.PilotKit; docs/design-review/piloting/PLAN.md): you roll with the ball, from close behind it, and
-- burst it where it hurts. Katamari: heavy, it only turns so fast, and the more it has picked up the further back you ride.
-- The ball rolls here with the maths the server rolls it with (Util.PilotMath), at once; where the server says it was (Track) pulls it over
-- a little all the time. Its burst is shown the moment you press.
local RS = game:GetService("ReplicatedStorage")
local PilotMath = require(RS.Shared.Util.PilotMath)
local UIKit = require(script.Parent.Parent.UIKit)
local C = UIKit.T.Color
local WHITE = Color3.fromHex("ffffff")
local PULL = 5      -- of the difference to the server's track, a second
local ROUND = 2.4   -- radians beside its way it is told to go at most: which way round is never a toss-up (here left and there right: 14 studs apart)
local FAR = 9       -- studs apart: something went wrong, over there at once
local GOOD = 6      -- monsters in reach: the ring turns gold

local Way = { On = {} }

function Way.Start(k)
	k.Ball = nil
	k.Behind = k.Yaw
	k.At = k.Foot
end

local function wide(k, ball): number
	return k.A.Burst + k.A.BurstGrow * ball.Picked
end

-- how many a burst would catch now
local function count(k, ball): number
	local r = wide(k, ball)
	local n = 0
	for _, m in ipairs(k:Monsters()) do
		local dx, dz = m.Position.X - ball.X, m.Position.Z - ball.Z
		if dx * dx + dz * dz <= (r + m.R) ^ 2 then n += 1 end
	end
	return n
end

-- it bursts here and now: bigger is louder, and nobody there is a sad little puff
local function burst(k, ball, n: number)
	ball.Gone = true
	k.Ball = nil
	k.Hold = { At = k.Now, From = k.At }
	k.S:Spot("Reach")
	local much = math.clamp(n / k.P.Full, 0, 1)
	k.S.At = k.Now
	if ball.Show then
		ball.Show.Wide = wide(k, ball)
		k.S:End(ball.Show.Throw)
	end
	if n == 0 then
		k:Word("PFFT", C.TextDim)
		k:Sound("TubeFlop", { Speed = 0.7, Volume = 0.8 })
		k:Kick(1.5)
		return
	end
	k:Kick(-2 - 4 * much, (math.random() - 0.5) * 5 * much, 0.6 + 1.6 * much)
	k:Punch(5 + 13 * much)
	k:Buzz(much > 0.6 and "Burst" or "PlaceLockSmall")
	if n >= k.P.Full then
		k:Word("AVALANCHE!", C.Gold, true)
		k:Sound("RevealPop", { Speed = 0.8 })
	elseif n >= GOOD then
		k:Word("BIG ONE!", C.Gold)
	end
end

---------------------------------------------------------------- what the server says
function Way.On.Steer(k, no, from, falls, first, yaw, speed)
	local s = k.S
	local ball = { No = no, X = first.X, Z = first.Z, Y = first.Y, Yaw = yaw, R = k.A.Radius, Picked = 0, From = s.At + falls, Falls = falls, Off = from, Lands = first, Speed = speed, Was = {} }
	ball.Show = k.Show.Launch(s, no, from, falls, first, { Steer = function()
		return not ball.Gone and Vector3.new(ball.X, ball.Y, ball.Z) or nil
	end })
	if k.Ball then k.Ball.Gone = true end
	k.Ball = ball
	if k.Hold then -- (from where the last one went off, back in one go)
		k.Hold, k.Behind = nil, yaw
		k:Cut(0.36)
	end
	return true
end

-- (never into a wall: whoever is inside one doesn't meet it any more and comes out on the other side)
local function pull(k, ball, share: number)
	local dx, dz = (ball.Dx or 0) * share, (ball.Dz or 0) * share
	local far = math.sqrt(dx * dx + dz * dz)
	if far < 1e-4 then return end
	local d = share < 1 and k:Wall(ball.X, ball.Y + 1, ball.Z, dx / far, dz / far, far, k.A.Radius)
	if d then dx, dz = dx * math.max(d - 0.02, 0) / far, dz * math.max(d - 0.02, 0) / far end
	ball.X, ball.Z, ball.Dx, ball.Dz = ball.X + dx, ball.Z + dz, ball.Dx - dx, ball.Dz - dz
	for _, w in ipairs(ball.Was) do w.X, w.Z = w.X + dx, w.Z + dz end
end

function Way.On.Track(k, no, at, _, radius, picked)
	local ball = k.Ball
	if not ball or ball.No ~= no then return true end
	-- where was mine when the server's was there?
	local when, best = k.S.At, nil
	for _, w in ipairs(ball.Was) do
		if not best or math.abs(w.Time - when) < math.abs(best.Time - when) then best = w end
	end
	if best then
		local dx, dz = at.X - best.X, at.Z - best.Z
		ball.Dx, ball.Dz = dx, dz
		if dx * dx + dz * dz > FAR * FAR then pull(k, ball, 1) end
	end
	ball.R = math.max(ball.R, radius)
	if picked > ball.Picked then
		local more = picked - ball.Picked
		ball.Picked = picked
		k:Kick(-0.5 * math.min(more, 3), 0, 0.12 * math.min(more, 3))
		k:Buzz("PlaceTick")
	end
	if ball.Show then k.Show.Swell(k.S, ball.Show, picked, radius) end
	return true
end

function Way.On.Burst(k, no, _, reach, n)
	local ball = k.Ball
	if ball and ball.No == no then -- (on a boss, at the end of its range, or too long on its way: the server's word)
		if ball.Show then ball.Show.Wide = reach end
		burst(k, ball, n)
	end
	return true
end

function Way.Press(k)
	local ball = k.Ball
	if ball and k.Now >= ball.From then
		burst(k, ball, count(k, ball) + ball.Picked)
	else
		k:Kick(0.8)
	end
end

---------------------------------------------------------------- every frame
function Way.Step(k, dt)
	local P, CAM = k.P, k.P.Camera
	local ball = k.Ball
	local r = k.A.Radius
	local falls = ball ~= nil and k.Now < ball.From
	local look
	if ball then
		if not falls then
			if not ball.Rolls then -- (down there: after it)
				ball.Rolls = true
				k:Cut(0.3)
				k:Kick(-1.2)
			end
			-- it goes round the way your hand went round, all the way if you like
			ball.Hand = ball.Hand and math.clamp(ball.Hand + PilotMath.Wrap(k.Yaw - ball.HandYaw), -5, 5) or PilotMath.Wrap(k.Yaw - ball.Yaw)
			ball.HandYaw = k.Yaw
			k.X = PilotMath.Wrap(ball.Yaw + math.clamp(ball.Hand, -ROUND, ROUND))
			local was = ball.Yaw
			PilotMath.Roll(ball, k.Playing and k.X or ball.Yaw, dt, P.Speed, P.Turn, function(x, z, dx, dz, max)
				return k:Wall(x, ball.Y + 1, z, dx, dz, max, k.A.Radius)
			end)
			ball.Hand -= PilotMath.Wrap(ball.Yaw - was)
			pull(k, ball, 1 - math.exp(-PULL * dt))
			ball.Y = k.S:Ground(ball.X, ball.Z).Y
			ball.R = math.min(ball.R + P.Swell * dt, P.RadiusMax)
			if ball.Show then k.S:Grow(ball.Show.Throw, ball.R) end
			table.insert(ball.Was, { Time = k.Now, X = ball.X, Z = ball.Z })
			if #ball.Was > 60 then table.remove(ball.Was, 1) end
			-- whom it would catch: a ring round it, gold when it is worth it
			local n = count(k, ball)
			local on = n >= GOOD
			if on and not ball.Gold then
				k:Sound("AssembleTick", { Volume = 0.8, Speed = 1.2 })
				k:Buzz("Light")
			end
			ball.Gold = on
			local reach = wide(k, ball)
			k.S:Spot("Reach", Vector3.new(ball.X, ball.Y, ball.Z), reach, on and C.Gold or WHITE, on and 0.25 or 0.6, reach - (on and 0.55 or 0.3))
		end
		r = ball.R
		k.At = Vector3.new(ball.X, ball.Y, ball.Z)
		if falls then -- it drops off the roof: from behind the snowman, looking down after it
			local t = 1 - math.clamp((ball.From - k.Now) / math.max(ball.Falls, 0.05), 0, 1)
			look = k.At:Lerp(ball.Off, 1 - t * t)
			k.At = k.Foot + Vector3.new(0, 1.5 * k.Scale, 0)
		end
		k.Behind += PilotMath.Wrap(ball.Yaw - k.Behind) * (1 - math.exp(-CAM.Follow * dt))
	else
		k.S:Spot("Reach")
		if k.Hold and k.Now - k.Hold.At > 1.2 then -- (no new one came: the turret goes on by itself)
			k.Hold = nil
			k:Cut(0.5)
		end
		if not k.Hold then
			-- nothing rolls: behind the snowman, looking where he will send it
			k.Behind, k.At = k.Yaw, k.Foot + Vector3.new(0, 1.5 * k.Scale, 0)
		end
	end
	k:Aim(ball and Vector3.new(ball.X, ball.Y, ball.Z) or k.Foot + PilotMath.Dir(k.Yaw) * 30) -- (the snowman looks after his ball)
	local dir = PilotMath.Dir(k.Behind)
	local big = r - k.A.Radius
	local back, up = CAM.Back + CAM.BackGrow * big, CAM.Up + CAM.UpGrow * big
	local held = k.Hold and math.min((k.Now - k.Hold.At) / 0.4, 1) or 0
	local at = k.At + dir * -(back + 3 * held) + Vector3.new(0, up + 10 * held, 0) -- (up out of the crowd, to see it go off)
	local to = k.At + dir * CAM.Ahead + Vector3.new(0, 1, 0)
	local cf = CFrame.lookAt(at, look and to:Lerp(look, 0.5) or to)
	return cf, CAM.Fov + CAM.FovGrow * big, k.At + Vector3.new(0, r + 1, 0)
end

function Way.Stop(k)
	k.S:Spot("Reach")
	-- (a ball that still rolls goes on by itself: the server bursts it. Here it is left to its show)
	local ball = k.Ball
	if ball and ball.Show and not ball.Gone then
		ball.Gone = true
	end
end

return Way
