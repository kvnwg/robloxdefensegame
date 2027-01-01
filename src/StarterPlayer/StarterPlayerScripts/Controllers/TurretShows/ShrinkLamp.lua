-- Shrink Lamp: it bends over the lane on its springs and its light runs after the crowd: a cone of green light, and on the ground
-- rings that run inwards, always. Whoever it catches goes down to the size of a mouse with a pop (TurretFx.Tiny scales them) and
-- scurries on; the lamp gives a nod each time. Run over one: squeak, and it is flat for a moment. No monsters: the light goes out and
-- it nods off, and the little one in the jam jar hops anyway.
-- From the act (Services.Acts.ShrinkLamp): states Spot, Wide; Shrink, Squeak, Zap (listed there).
-- Piloted: the light is a ring somebody pulls open round them (state Wide; the pilot's own, s.Hoop = { At, R, Good (0 to 1), Pull (it is being pulled),
-- To (the hand) }, is there at once). It turns gold when it fits, and at the ZAP it snaps shut on them. Nobody in it: the lamp shakes its head.
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local UP = Vector3.yAxis

local LIME, PALE, HOT = Color3.fromHex("7fe84a"), Color3.fromHex("e4ffb0"), Color3.fromHex("fbffe8")
local ACID = Color3.fromHex("c4ff2e")    -- the light itself: it has to show on grass, sand and snow
local YELLOW = Color3.fromHex("ffd23a")
local GOLD = Color3.fromHex("ffcf33")    -- the ring that fits
local DARK = Color3.fromHex("6f8f74")    -- the bulb when it is off
local RINGS, INWARD = 3, 1.3             -- rings on the ground; seconds one takes from the rim to the middle
local SLEEP = -46                        -- degrees the shade hangs when it is off
local SHUT, NO = 0.3, 0.75               -- seconds the ring takes to snap shut; to shake its head

local Show = { On = {}, OnSet = {}, Props = {} }

function Show.Props.Star(k) -- a cartoon star over a squashed one
	local Y = k.C.Yellow
	k:Box(nil, "Star", 0, 0, 0, 1, 1, 0.4, Y)
	k:Box(nil, "Star", 0, 0, 0, 1, 1, 0.42, Y, { rz = 45 })
end

local function light(s, on)
	if s.On == on then return end
	s.On = on
	s:Colour("Bulb", on and HOT or DARK)
	s:Colour("RingA", on and LIME or DARK)
	s:Colour("RingB", on and HOT or DARK)
	s:Sound("ShrinkClick")
end

function Show.Setup(s)
	s.Dim, s.Nod = 0, 0 -- how much it is on; degrees it looks up or down after a jolt
	light(s, s.State.Spot ~= nil)
end
function Show.OnSet.Spot(s, at)
	light(s, at ~= nil)
	if at and s.Dim < 0.1 then s.Lit = at end
end

function Show.On.Shrink(s, list)
	s:Sound("ShrinkZap")
	s:Play("Zap", 0.45, function() end)
	for i, m in ipairs(list) do
		local root = m.Parent and m.PrimaryPart
		if root and i <= 8 then
			local p = root.Position
			s:Later((i - 1) * 0.04, function()
				s:Dust(p, 2, PALE, 1.8)
				s:Spark(p + UP, 4, LIME, 1.5)
				if i <= 3 then s:Sound("ShrinkPop", p, { Speed = 1 + i * 0.12 }) end
			end)
		end
	end
	if #list >= 4 then s:Shake(0.35, 0.2) end
end

-- the pilot lets go: the ring snaps shut on them
function Show.Flat(s, list) -- those that were tiny already
	for i, m in ipairs(list or {}) do
		local root = m.Parent and m.PrimaryPart
		if root then
			local p = s:Ground(root.Position.X, root.Position.Z)
			s:Later(0.1 + (i - 1) * 0.05, function() Show.On.Squeak(s, m, p) end)
		end
	end
end
function Show.On.Zap(s, at, r, n, good, _, list)
	Show.Flat(s, list)
	s.ZapAt, s.ZapR, s.ZapGood, s.ZapN = at, r, good, n
	if n == 0 then
		s:Play("No", NO, function() end)
		s:Sound("ShrinkClick", at, { Speed = 0.7 })
	end
	s:Play("Snap", SHUT, function() end)
	s:Sound("ShrinkZap", at, { Speed = good >= 1 and 0.75 or 0.6 })
	s:Ring(at, r * 1.15, 0.2, good >= 1 and GOLD or HOT, 1)
	local big = n > 0 and good >= 1
	for i = 1, big and 10 or n > 0 and 5 or 2 do
		local a = i * 2.4
		s:Spark(at + V3(math.cos(a), 0, sin(a)) * r * 0.8 + UP, 2, big and GOLD or LIME, 2)
	end
	if big then
		s:Burst(at + UP, { GOLD, PALE, LIME }, 10, { Speed = 16, Up = 1.7, Size = 0.6, Life = 0.7 })
		s:Shake(0.6, 0.25)
	end
end

function Show.On.Squeak(s, m, at)
	s:Sound("ShrinkSqueak", at)
	s:Burst(at + UP * 0.6, { PALE, YELLOW }, 5, { Speed = 8, Up = 1.6, Size = 0.4, Life = 0.4 })
	s:Dust(at + UP * 0.3, 2, HOT, 1.4)
	s:Ring(at, 2.6, 0.22, HOT, 0.6)
	s:Throw("Star", { at + UP * 1.2, at + V3(1.2, 3.4, 0.6) }, { 0, 0.55 }, { 0, 0.8 }, { Radius = 1, Studs = 0.45, Upright = true })
end

function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	local on = s.State.Spot ~= nil
	s.Dim = math.clamp(s.Dim + (on and dt or -dt) / 0.25, 0, 1)
	local lens = s.Hoop or on and s.State.Wide and { At = s.State.Spot, R = s.State.Wide, Good = 0, Pull = s.State.Wide > s.A.Pilot.Dim }
	local snap = s.Plays.Snap
	local shut = snap and (now - snap.T0) / snap.D or 1
	-- the light glides as the server's does
	if lens then
		s.Dim = 1
		s.Lit = s.Hoop and lens.At or s.Lit:Lerp(lens.At, math.min(dt * 14, 1))
		s.Open = s.Hoop and lens.R or (s.Open or lens.R) + (lens.R - (s.Open or lens.R)) * math.min(dt * 14, 1)
	elseif on then
		local d = s.State.Spot - s.Lit
		local far = d.Magnitude
		s.Lit = far < 0.05 and s.State.Spot or s.Lit + d / far * math.min(far, s.A.Fly * 1.15 * dt)
	end
	local zap = s.Plays.Zap
	local z = zap and 1 - (now - zap.T0) / zap.D or 0
	if snap then z = math.max(z, 1 - shut) end
	local jolt = z > 0 and sin((1 - z) * 16) * z or 0

	-- the arms: it breathes on its springs, stretches after a far crowd, ducks when it zaps, sags when it is off
	local far = on and math.clamp((V3(s.Lit.X, 0, s.Lit.Z) - V3(s.Hitbox.Position.X, 0, s.Hitbox.Position.Z)).Magnitude / s.A.Range, 0, 1) or 0
	s.Lean = (s.Lean or 0) + ((on and 16 * far or -10) - (s.Lean or 0)) * math.min(dt * 3, 1)
	local breath = sin(now * 1.7)
	g.Low.CF = ANG(rad(-s.Lean - 5 * jolt + 1.2 * breath), 0, 0)
	g.Up.CF = ANG(rad((on and 0 or -14 * (1 - s.Dim)) + s.Lean * 0.4 + 9 * jolt - 1.8 * breath), 0, 0)
	local home = s:Home("Shade")
	if s.Lit and s.Dim > 0 then
		local look = CFrame.lookAt(home.Position, s.Lit + UP * 1.5) * ANG(rad(6) * jolt, 0, rad(4) * sin(now * 1.1))
		s:Put("Shade", home:Lerp(look, math.min(s.Dim * 1.4, 1)))
	else
		s:Put("Shade", nil)
	end
	local no = s.Plays.No
	local nope = no and 1 - (now - no.T0) / no.D or 0
	g.Shade.CF = ANG(rad(SLEEP * (1 - s.Dim) + 4 * sin(now * 1.2) - 26 * math.min(nope * 3, 1)), rad(34) * sin(now * 22) * math.min(nope * 2, 1), 0)

	-- the little one in the jar
	local hop = math.max(sin(now * 5.2), 0) * (sin(now * 0.9) > -0.3 and 1 or 0)
	g.Jam.CF = CF(0, 0.22 * f * hop, 0) * ANG(0, rad(40) * sin(now * 0.7), 0)

	-- the light
	if lens and s.Lit then
		local bulb = s:Point("Shade", 0.1, 5.95 - 1.55, 0.05 - 1.9)
		local at, r, good = s.Lit, s.Open, lens.Good >= 1
		local colour = good and GOLD or ACID
		if snap then
			at, r, good = s.ZapAt, s.ZapR * (1 - shut) ^ 1.6, s.ZapGood >= 1
			colour = good and GOLD or HOT
		end
		local edge = 0.35 + 0.02 * r + (good and 0.3 or 0)
		s:Beam("Cone", bulb, at + UP * 0.3, 2.6 * f, r * 2, colour, snap and 0.35 or lens.Pull and 0.68 or 0.8)
		s:Beam("Core", bulb, at + UP * 0.3, 1.2 * f, r * (snap and 1.4 or 0.7), HOT, snap and 0.3 or 0.82)
		s:Spot("Light", at, r, colour, snap and 0.15 or lens.Pull and 0.55 or 0.4)
		s:Spot("Zap", at + UP * 0.2, r + edge, good and GOLD or HOT, 0, math.max(r - edge, 0))
		for i = 1, RINGS do
			local u = (now / INWARD + i / RINGS) % 1
			local o = r * u
			if lens.Pull and not snap then -- (it runs outwards while it is pulled open)
				s:Spot("Ring" .. i, at + UP * 0.05 * i, o, PALE, 0.45 + 0.5 * math.abs(u - 0.5) * 2, math.max(o - 0.4, 0))
			else
				s:Spot("Ring" .. i)
			end
		end
	elseif s.Lit and s.Dim > 0 then
		s.Open = nil
		local bulb = s:Point("Shade", 0.1, 5.95 - 1.55, 0.05 - 1.9) -- (its mouth, tipped down as it is built)
		local r = s.A.Light * (0.35 + 0.65 * s.Dim) * (1 - 0.12 * z)
		local t = math.floor((0.7 - 0.25 * z) * 20) / 20
		s:Beam("Cone", bulb, s.Lit + UP * 0.3, 2.6 * f, r * 2, ACID, t)
		s:Beam("Core", bulb, s.Lit + UP * 0.3, 1.5 * f, r, HOT, t + 0.05)
		s:Spot("Light", s.Lit, r, ACID, 0.5 - 0.25 * z)
		if zap then -- a wide ring falls in on them
			local o = r * 1.7 * (1 - (now - zap.T0) / zap.D) ^ 1.5
			s:Spot("Zap", s.Lit + UP * 0.25, o, HOT, 0.1, math.max(o - 1.3, 0))
		else
			s:Spot("Zap")
		end
		for i = 1, RINGS do
			local u = 1 - (now / INWARD + i / RINGS) % 1
			local o = r * u
			s:Spot("Ring" .. i, s.Lit + UP * 0.05 * i, o, PALE, 0.25 + 0.6 * math.abs(u - 0.5) ^ 2 * 2, math.max(o - 0.35 - 0.5 * u, 0))
		end
		if now > (s.Fizz or 0) then
			s.Fizz = now + 0.09
			s.Nth = (s.Nth or 0) + 1
			local a = s.Nth * 2.4
			s:Spark(s.Lit + V3(math.cos(a), 0, sin(a)) * r * (0.2 + (s.Nth * 7 % 8) / 10) + UP * 0.6, 1, PALE, 1.6)
			if s.Nth % 6 == 0 then s:Sound("ShrinkFizz", s.Lit) end
		end
	else
		s:Beam("Cone")
		s:Beam("Core")
		s:Spot("Light")
		s:Spot("Zap")
		for i = 1, RINGS do s:Spot("Ring" .. i) end
	end
end

return Show
