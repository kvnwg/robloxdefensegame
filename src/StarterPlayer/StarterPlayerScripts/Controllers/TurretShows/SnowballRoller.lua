-- Snowball Roller: the snowman lifts the gate and shoves; the ball drops off the chute and rolls along the ground, swells with
-- every monster it meets (legs stick out of it) and bursts at the end.
-- From the act (Services.Acts.SnowballRoller): Roll(ball number, from, seconds it falls, corners of its way, studs a second);
--   Pick(ball number, monsters it picked up, its radius now); Burst(ball number, where, how wide, monsters hit). A ball bursts
--   at the end of its way by itself: Burst only says so earlier.
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local SNOW = { Color3.fromHex("ffffff"), Color3.fromHex("e0ecf9"), Color3.fromHex("c4dcf4") }
local PUFF = Color3.fromHex("f2f8ff")
local ANG, rad = CFrame.Angles, math.rad
local BALL = 0.875 -- the prop's radius at size 1
local LEGS = 6     -- pairs of legs drawn on one ball at most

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

function Show.On.Roll(s, no, from, falls, way, speed)
	shove(s)
	local A = s.A
	local rest = s:Point("Ball", 0, 3.35, -0.55) -- (it starts where the resting one lies, not at the muzzle)
	local ball = { Picked = 0, Radius = A.Radius }
	local puffs = 0
	-- down the chute, on out past the wall's edge, then straight down, faster and faster
	local lip = Vector3.new(way[1].X, from.Y, way[1].Z)
	ball.Throw = s:Throw("Ball", { rest, from, lip, way[1] }, { 0, falls * 0.3, falls * 0.42, falls }, { 0, 0, 0, math.max(from.Y - way[1].Y, 0) / 4 }, {
		Radius = BALL, Studs = math.min(BALL * s.Scale, A.Radius), Way = way, Roll = ActPath.Length(way) / speed, Hops = { 3, 0.5 },
		OnHop = function(at) s:Dust(at, 3, PUFF, 1) end,
		OnLand = function(at)
			s:Dust(at, 5, PUFF, 1.2)
			s:Sound("SnowCrunch", at)
			ball.Down = true
			s:Grow(ball.Throw, ball.Radius) -- (as big as the resting one so far: it fits the chute and clears the wall)
		end,
		OnEnd = function(at)
			local r = ball.Radius
			s.Balls[no] = nil
			s:Burst(at + Vector3.new(0, r, 0), SNOW, 26, { Speed = 13 + 3 * r, Size = 0.75, Ground = at.Y })
			s:Dust(at, 12, PUFF, 2.2)
			s:Ring(at, ball.Wide or (A.Burst + A.BurstGrow * ball.Picked), 0.35, SNOW[2], 1.4)
			s:Sound("SnowBurst", at)
		end,
	})
	if not ball.Throw then return end
	s.Balls[no] = ball
	-- a trail of snow while it rolls
	local function trail()
		if ball.Throw.Done then return end
		if ball.Down then
			puffs += 1
			s:Dust(ball.Throw.Ground, 2, PUFF, 0.6 + 0.3 * ball.Radius)
			if puffs % 3 == 0 then s:Sound("SnowCrunch", ball.Throw.Ground) end
		end
		s:Later(0.16, trail)
	end
	s:Later(0.16, trail)
end

function Show.On.Pick(s, no, _, radius)
	local ball = s.Balls[no]
	if not ball or ball.Throw.Done then return end
	local was = ball.Picked
	-- (counted by how wide it is: right also when a message got lost)
	ball.Picked = math.max(was + 1, math.floor((radius - s.A.Radius) / s.A.Wider + 0.5))
	ball.Radius = radius
	s:Grow(ball.Throw, radius)
	s:Sound("SnowStick", ball.Throw.Last, { Speed = 0.95 + math.min(ball.Picked, 8) * 0.06 })
	for i = was + 1, math.min(ball.Picked, LEGS) do
		local dir = ANG(0, i * 2.4, 0) * ANG(rad(40 + (i * 53) % 70), 0, 0) -- (all round it, evenly)
		local up = dir.UpVector
		local skin = math.min(1 / math.max(math.abs(up.X), math.abs(up.Y), math.abs(up.Z)), 1.25) -- (the ball is a stepped cube)
		s:Stick(ball.Throw, "Legs", dir * CFrame.new(0, BALL * skin * 0.86, 0), 1.35)
	end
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
