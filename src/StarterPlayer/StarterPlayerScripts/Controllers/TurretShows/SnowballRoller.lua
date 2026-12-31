-- Snowball Roller: the snowman lifts the gate and shoves; the ball rolls down the chute and along the lane, grows as it goes,
-- picks up monsters (legs sticking out) and bursts at the end.
--   Roll(points, times, from, to, blast): the ball's way on the ground (Util.ShowMath.Path, no hops). times[1] = when the gate is
--   up (about 0.3 s); points[1] = the ball's middle on the chute. from, to = its radius in studs at the start and the end;
--   blast = how far it bursts.
--   Pick(n): it has picked up n monsters so far (drawn: at most 6).
local SNOW = { Color3.fromHex("ffffff"), Color3.fromHex("e0ecf9"), Color3.fromHex("c4dcf4") }
local PUFF = Color3.fromHex("f2f8ff")
local ANG, rad = CFrame.Angles, math.rad
local BALL = 0.875 -- the prop's radius at size 1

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

function Show.On.Roll(s, points, times, from, to, blast)
	local gate = times[1]
	local g = s.Groups
	s:Sound("SnowGate")
	s:Play("Shove", gate + 0.55, function(k)
		local t = k * (gate + 0.55)
		local lift = math.min(t / gate, 1) * (1 - math.clamp((t - gate - 0.3) / 0.25, 0, 1))
		g.Gate.CF = ANG(0, 0, rad(-78) * lift)
		-- leans back, then shoves with the whole body
		local lean = t < gate and -(t / gate) or 1.6 * math.max(1 - (t - gate) / 0.5, 0)
		g.Man.CF = ANG(rad(-9) * lean, 0, 0)
		g.Arms.CF = CFrame.new(0, 0, -0.35 * s.Scale * lean)
	end)
	s:Play("Leave", gate, function(k)
		g.Ball.CF = ANG(rad(-14) * k, 0, 0)
	end, function() g.Ball.Size = 0 end)

	local size = BALL * s.Scale
	local crunch = 0
	s.Rolling = s:Throw("Ball", points, times, nil, {
		Radius = BALL, Size = from / size, SizeEnd = to / size,
		OnLeg = function(i, at)
			crunch += 1
			if i > 2 then s:Dust(at, 3, PUFF, 1) end
			if crunch % 2 == 0 then s:Sound("SnowCrunch", at) end
		end,
		OnEnd = function(at)
			s:Burst(at + Vector3.new(0, to, 0), SNOW, 26, { Speed = 22, Size = 0.75, Ground = at.Y })
			s:Dust(at, 12, PUFF, 2.2)
			s:Ring(at, blast or to * 2, 0.35, SNOW[2], 1.4)
			s:Sound("SnowBurst", at)
		end,
	})
	s.Picked = 0
	-- the next ball swells up out of the snow
	s:Later(gate + 0.5, function()
		s:Play("Next", 0.6, function(k)
			local back = 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2
			g.Ball.CF = CFrame.new(0, (back - 1) * 0.8 * s.Scale, 0)
			g.Ball.Size = math.max(0.1 + 0.9 * back, 0.1)
		end, function() g.Ball.Size, g.Ball.CF = 1, CFrame.identity end)
	end)
end

function Show.On.Pick(s, n)
	local w = s.Rolling
	if not w or w.Done then return end
	for i = (s.Picked or 0) + 1, math.min(n, 6) do
		-- all round it, evenly
		local dir = ANG(0, i * 2.4, 0) * ANG(rad(40 + (i * 53) % 70), 0, 0)
		s:Stick(w, "Legs", dir * CFrame.new(0, BALL * 0.82, 0), 1.1)
		s:Sound("SnowStick", w.Last, { Speed = 1 + i * 0.06 })
	end
	s.Picked = math.max(s.Picked or 0, n)
end

function Show.Step(s, _, now)
	if s.Plays.Shove then return end
	local g = s.Groups
	g.Man.CF = ANG(0, rad(10) * math.sin(now * 1.1), rad(3) * math.sin(now * 2.2))
	g.Arms.CF = CFrame.identity
	g.Gate.CF = CFrame.identity
end

return Show
