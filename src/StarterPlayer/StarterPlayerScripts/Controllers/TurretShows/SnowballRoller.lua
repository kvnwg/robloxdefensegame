-- Snowball Roller: the snowman lifts the gate and shoves; the ball drops off the chute and rolls along the ground, swells with
-- every monster it meets (legs stick out of it) and bursts at the end.
-- From the act (Services.Acts.SnowballRoller): Roll(ball number, from, seconds it falls, corners of its way, studs a second);
--   Pick(ball number, monsters it picked up, its radius now); Burst(ball number, where, how wide, monsters hit). A ball bursts
--   at the end of its way by itself: Burst only says so earlier.
-- A ball somebody steers (Act.Pilot): Steer(ball number, from, seconds it falls, where it lands, yaw, speed); Track(ball number, where, yaw,
--   radius, monsters in it) about 8 times a second; Burst. Between two tracks it rolls on the way it went. On the pilot's own screen it is
--   where they steer it: Controllers.TurretPilots.SnowballRoller calls Show.Launch and Show.Swell itself.
-- At a castle's Forge (s:Served) the ball melts as it rolls: it drips, steams and bursts as warm water.
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local PilotMath = require(RS.Shared.Util.PilotMath)
local SNOW = { Color3.fromHex("ffffff"), Color3.fromHex("e0ecf9"), Color3.fromHex("c4dcf4") }
local PUFF = Color3.fromHex("f2f8ff")
local WATER = { Color3.fromHex("5cacfa"), Color3.fromHex("9ad2ff"), Color3.fromHex("3f8be6") }
local ANG, rad = CFrame.Angles, math.rad
local BALL = 0.875 -- the prop's radius at size 1
local LEGS = 6     -- pairs of legs drawn on one ball at most
local LOST = 0.7   -- seconds without a track: its burst got lost, it ends by itself

local Show = { On = {}, Props = {} }

function Show.Props.Ball(k)
	k:Lump(nil, "Snowball", 0, 0, 0, BALL * 2, k.C.Snow)
end

-- a goblin's legs sticking out (its feet at +Y)
function Show.Props.Legs(k)
	k:Box(nil, "Seat", 0, 0.1, 0, 0.7, 0.5, 0.5, Color3.fromHex("7a4f2c"))
	k:Mirror(function(s)
		k:Box(nil, "Leg", s * 0.2, 0.6, 0, 0.26, 0.6, 0.28, Color3.fromHex("6fae3c"), { rz = s * -14 })
		k:Box(nil, "Boot", s * 0.28, 0.95, -0.08, 0.32, 0.24, 0.46, Color3.fromHex("4b3524"), { rz = s * -14 })
	end)
end

function Show.Setup(s)
	s.Balls = {}
end

-- the gate swings up at once and falls shut, the snowman throws himself behind the ball
local function shove(s)
	local g = s.Groups
	s:Sound("SnowGate")
	s:Play("Shove", 0.8, function(k)
		local t = k * 0.8
		g.Gate.CF = ANG(0, 0, rad(-78) * math.min(t / 0.08, 1) * (1 - math.clamp((t - 0.45) / 0.25, 0, 1)))
		local lean = t < 0.14 and t / 0.14 or 1 - (t - 0.14) / 0.66
		g.Man.CF = ANG(rad(-15) * lean, 0, 0)
		g.Arms.CF = CFrame.new(0, 0, -0.5 * s.Scale * lean)
	end)
	g.Ball.Size = 0
	-- the next ball swells up out of the snow
	s:Later(0.5, function()
		s:Play("Next", 0.6, function(k)
			local back = 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2
			g.Ball.CF = CFrame.new(0, (back - 1) * 0.8 * s.Scale, 0)
			g.Ball.Size = math.max(0.1 + 0.9 * back, 0.1)
		end, function() g.Ball.Size, g.Ball.CF = 1, CFrame.identity end)
	end)
end

-- A ball drops off the chute: from the muzzle in `falls` seconds to `first` on the ground. o: how it goes on from there (Pools.Throw:
-- Way and Roll, or Steer). Returns the ball, nil when there are too many things in the air.
function Show.Launch(s, no, from, falls, first, o)
	shove(s)
	local A = s.A
	local rest = s:Point("Ball", 0, 3.35, -0.55) -- (it starts where the resting one lies, not at the muzzle)
	local ball = { Picked = 0, Radius = A.Radius }
	local puffs = 0
	local melts = s:Served("Forge")
	o.Hot = false
	-- down the chute, on out past the wall's edge, then straight down, faster and faster
	local lip = Vector3.new(first.X, from.Y, first.Z)
	o.Radius, o.Studs = BALL, math.min(BALL * s.Scale, A.Radius)
	function o.OnLand(at)
		s:Dust(at, 5, PUFF, 1.2)
		s:Sound("SnowCrunch", at)
		ball.Down = true
		s:Grow(ball.Throw, ball.Radius) -- (as big as the resting one so far: it fits the chute and clears the wall)
	end
	function o.OnEnd(at)
		local r = ball.Radius
		s.Balls[no] = nil
		s:Burst(at + Vector3.new(0, r, 0), melts and WATER or SNOW, 26, { Speed = 13 + 3 * r, Size = 0.75, Ground = at.Y })
		s:Dust(at, 12, PUFF, melts and 1.4 or 2.2)
		s:Ring(at, ball.Wide or (A.Burst + A.BurstGrow * ball.Picked), 0.35, melts and WATER[1] or SNOW[2], 1.4)
		s:Sound("SnowBurst", at)
	end
	ball.Throw = s:Throw("Ball", { rest, from, lip, first }, { 0, falls * 0.3, falls * 0.42, falls }, { 0, 0, 0, math.max(from.Y - first.Y, 0) / 4 }, o)
	if not ball.Throw then return nil end
	s.Balls[no] = ball
	-- a trail of snow while it rolls
	local function trail()
		if ball.Throw.Done then return end
		if ball.Down then
			puffs += 1
			s:Dust(ball.Throw.Ground, 2, PUFF, 0.6 + 0.3 * ball.Radius)
			for _ = 1, melts and 2 or 0 do -- it runs off it
				local a, r = math.random() * 6.28, ball.Radius
				s:Cube(ball.Throw.Ground + Vector3.new(math.cos(a) * r, r * (0.8 + math.random()), math.sin(a) * r), 0.3 + 0.1 * r, WATER[math.random(#WATER)], 0.45,
					{ V = Vector3.new(math.cos(a), 0.4, math.sin(a)) * 3, G = 34, Box = Vector3.new(0.7, 1.5, 0.7) })
			end
			if puffs % 3 == 0 then s:Sound("SnowCrunch", ball.Throw.Ground) end
		end
		s:Later(0.16, trail)
	end
	s:Later(0.16, trail)
	return ball
end

-- It has so many monsters in it now, and is so wide.
function Show.Swell(s, ball, picked, radius)
	if ball.Throw.Done then return end
	local was = ball.Picked
	ball.Radius = radius
	s:Grow(ball.Throw, radius)
	if picked <= was then return end
	ball.Picked = picked
	s:Sound("SnowStick", ball.Throw.Last, { Speed = 0.95 + math.min(picked, 8) * 0.06 })
	for i = was + 1, math.min(picked, LEGS) do
		local dir = ANG(0, i * 2.4, 0) * ANG(rad(40 + (i * 53) % 70), 0, 0) -- (all round it, evenly)
		local up = dir.UpVector
		local skin = math.min(1 / math.max(math.abs(up.X), math.abs(up.Y), math.abs(up.Z)), 1.25) -- (the ball is a stepped cube)
		s:Stick(ball.Throw, "Legs", dir * CFrame.new(0, BALL * skin * 0.86, 0), 1.35)
	end
end

function Show.On.Roll(s, no, from, falls, way, speed)
	Show.Launch(s, no, from, falls, way[1], {
		Way = way, Roll = ActPath.Length(way) / speed, Hops = { 3, 0.5 }, OnHop = function(at) s:Dust(at, 3, PUFF, 1) end,
	})
end

function Show.On.Pick(s, no, _, radius)
	local ball = s.Balls[no]
	-- (counted by how wide it is: right also when a message got lost)
	if ball then Show.Swell(s, ball, math.max(ball.Picked + 1, math.floor((radius - s.A.Radius) / s.A.Wider + 0.5)), radius) end
end

-- somebody else steers it: it goes on the way it went last and is drawn over to every track that comes
function Show.On.Steer(s, no, from, falls, first, yaw, speed)
	local at = first
	local ball
	ball = Show.Launch(s, no, from, falls, first, { Steer = function(now, dt)
		local track = ball.Track
		local old = now - track.Time
		if old > LOST then return nil end
		local dir = PilotMath.Dir(track.Yaw)
		at = (at + dir * (speed * dt)):Lerp(track.At + dir * (speed * old), 1 - math.exp(-10 * dt))
		at = s:Ground(at.X, at.Z)
		return at
	end })
	if ball then ball.Track = { At = first, Yaw = yaw, Time = s.At + falls } end
end

function Show.On.Track(s, no, at, yaw, radius, picked)
	local ball = s.Balls[no]
	if not ball or not ball.Track then return end
	ball.Track = { At = at, Yaw = yaw, Time = s.At }
	Show.Swell(s, ball, picked, radius)
end

function Show.On.Burst(s, no, _, wide)
	local ball = s.Balls[no]
	if not ball then return end
	ball.Wide = wide
	s:End(ball.Throw)
end

function Show.Step(s, _, now)
	if s.Plays.Shove then return end
	local g = s.Groups
	g.Man.CF = ANG(0, rad(10) * math.sin(now * 1.1), rad(3) * math.sin(now * 2.2))
	g.Arms.CF = CFrame.identity
	g.Gate.CF = CFrame.identity
end

return Show
