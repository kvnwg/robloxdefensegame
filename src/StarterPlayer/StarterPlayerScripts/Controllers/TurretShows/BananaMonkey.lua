-- Banana Monkey: swings its arm and lets a banana fly; every third one it eats first, cheeks bouncing, and throws the peel over
-- its shoulder. A peel lies where it splatted; who steps on it shoots off, crashes into the next one, and the peel flies up.
-- From the act (Services.Acts.BananaMonkey): Toss(peel, seconds until it leaves the hand, seconds in the air, where, ate it first);
--   Slip(peel, monster, where it slides to, seconds); Gone(peel).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local BANANA, PULP, TIP = Color3.fromHex("ffd83d"), Color3.fromHex("fff0b8"), Color3.fromHex("7a5a1e")
local STAR, DUST = Color3.fromHex("ffe36b"), Color3.fromHex("d9cba6")

local Show = { On = {}, Props = {} }

function Show.Props.Banana(k) -- 1 in radius
	k:Box(nil, "Mid", 0, 0, 0, 0.62, 1, 0.62, BANANA)
	k:Box(nil, "Top", 0.22, 0.7, 0, 0.52, 0.8, 0.54, BANANA, { rz = -30 })
	k:Box(nil, "Low", 0.22, -0.7, 0, 0.52, 0.8, 0.54, BANANA, { rz = 30 })
	k:Box(nil, "Tip", 0.48, 1.12, 0, 0.28, 0.3, 0.3, TIP, { rz = -30 })
	k:Box(nil, "Tip", 0.45, -1.08, 0, 0.24, 0.2, 0.26, TIP, { rz = 30 })
end

-- four flaps and the stub, 1 in radius
local function peel(k, y: number)
	for i = 0, 3 do
		local a = i * 90 + 20
		local x, z = math.sin(rad(a)), math.cos(rad(a))
		k:Box(nil, "Flap", x * 0.62, y, z * 0.62, 0.52, 0.16, 1, BANANA, { ry = a, rx = 12 })
		k:Box(nil, "In", x * 0.55, y + 0.1, z * 0.55, 0.34, 0.12, 0.8, PULP, { ry = a, rx = 12 })
	end
	k:Box(nil, "Stub", 0, y + 0.32, 0, 0.42, 0.6, 0.42, BANANA, { rz = 8 })
	k:Box(nil, "Tip", 0.06, y + 0.7, 0, 0.24, 0.24, 0.24, TIP, { rz = 8 })
end
function Show.Props.Peel(k) peel(k, 0) end -- in the air
function Show.Props.Lying(k) peel(k, -0.82) end -- flat on the ground

local function lie(s, no, at)
	s.Peels = s.Peels or {}
	s.Peels[no] = s:Throw("Lying", { at + UP, at, at }, { 0, 0.01, s.A.Lie }, { 0, 0, 0 }, {
		Radius = 1, Studs = 1.35, Turn = CFrame.Angles(0, math.random() * 6.28, 0),
		OnEnd = function() s.Peels[no] = nil end,
	})
	s:Hop(s.Peels[no], 1.1, 0.25)
end

function Show.On.Toss(s, no, wait, air, at, ate)
	local g = s.Groups
	if ate then
		s:Play("Eat", wait, function(k)
			-- the hand goes to the mouth, the banana gets shorter with every bite
			local u = math.min(k * 4, 1)
			g.ArmR.CF = ANG(rad(-38) * u, 0, rad(-28) * u)
			g.Banana.Size = math.max(1 - math.floor(k * 4) * 0.27, 0.2)
			g.Face.CF = CFrame.new(0, 0.12 * s.Scale * sin(k * 38), 0) * ANG(rad(-8) + rad(9) * sin(k * 38), 0, 0)
			local bite = math.floor(k * 3.99)
			if bite ~= s.Bite then
				s.Bite = bite
				s:Sound("MonkeyMunch")
				s:Burst(s:Point("Face", -0.25, 3.3, -1.1), { PULP }, 2, { Speed = 6, Size = 0.25, Life = 0.4 })
			end
		end, function() s.Bite = nil end)
	end
	s:Later(wait - 0.12, function()
		s:Play("Swing", 0.5, function(k)
			-- back a little, then right over and round
			local u = k < 0.2 and -k / 0.2 * 0.3 or k < 0.45 and -0.3 + (k - 0.2) / 0.25 * 1.3 or 1 - ((k - 0.45) / 0.55) ^ 2
			g.ArmR.CF = ANG(rad(-120) * u, 0, 0)
			g.Monkey.CF = CFrame.new(0, 0.3 * s.Scale * sin(k * math.pi), 0) * ANG(rad(-14) * u, 0, 0)
			g.Face.CF = CFrame.identity
			if k >= 0.24 then g.Banana.Size = math.clamp((k - 0.6) / 0.4, 0, 1) end
		end, function()
			g.Banana.Size = 1
		end)
	end)
	s:Later(wait, function()
		s:Sound("MonkeyThrow")
		local from = s:Point(nil, -1, 4.6, -1.2)
		s:Throw(ate and "Peel" or "Banana", { from, at }, { 0, air }, { 0, 2 + (at - from).Magnitude * 0.1 }, {
			Radius = 1, Studs = ate and 1.1 or 1,
			OnEnd = function(p)
				s:Sound("BananaSplat", p)
				s:Burst(p + UP * 0.5, { PULP, BANANA }, ate and 4 or 8, { Speed = 9, Size = 0.45, Up = 3, Life = 0.6, Ground = p.Y })
				s:Dust(p, 3, PULP, 1.1)
				lie(s, no, p)
			end,
		})
	end)
end

function Show.On.Slip(s, no, monster, to, seconds)
	local peel = s.Peels and s.Peels[no]
	local at = peel and peel.Ground or to
	s:End(peel)
	s:Sound("BananaSlip", at)
	-- the peel shoots up behind it
	local away = Vector3.new(at.X - to.X, 0, at.Z - to.Z)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.zAxis
	s:Throw("Peel", { at + UP * 0.5, at + away * 4 }, { 0, 0.8 }, { 0, 6 }, { Radius = 1, Studs = 1.1, OnEnd = function(p) s:Dust(p, 2, PULP, 0.8) end })
	s:Dust(at, 4, DUST, 1.1)
	s:Later(math.max(seconds, 0.12), function()
		s:Sound("BananaCrash", to)
		s:Dust(to, 6, DUST, 1.5)
		s:Burst(to + UP * 1.6, { STAR }, 5, { Speed = 9, Size = 0.4, Up = 4, Life = 0.7, Ground = to.Y })
	end)
end

function Show.On.Gone(s, no)
	s:End(s.Peels and s.Peels[no])
end

-- it is gone: so are its peels
function Show.Cleanup(s)
	for _, w in pairs(s.Peels or {}) do s:End(w) end
end

function Show.Step(s, _, now)
	local g = s.Groups
	g.Palm.CF = ANG(rad(3) * sin(now * 1.3), 0, rad(4) * sin(now * 1.7))
	g.Tail.CF = ANG(0, rad(16) * sin(now * 2.3), rad(8) * sin(now * 3.1))
	if s.Plays.Eat or s.Plays.Swing then return end
	-- bopping to a tune only it hears
	g.Monkey.CF = ANG(0, 0, rad(5) * sin(now * 4.2))
	g.Face.CF = CFrame.new(0, 0.1 * s.Scale * math.abs(sin(now * 4.2)), 0) * ANG(0, 0, rad(-9) * sin(now * 4.2))
	g.ArmR.CF = ANG(rad(-10) * math.abs(sin(now * 4.2)), 0, 0)
	g.ArmL.CF = ANG(rad(12) * math.abs(sin(now * 4.2)), 0, 0)
end

return Show
