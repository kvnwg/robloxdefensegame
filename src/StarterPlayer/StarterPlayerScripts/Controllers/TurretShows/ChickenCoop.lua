-- Chicken Coop: the hatch bangs open, a furious chicken hops out in a cloud of feathers, runs at a monster and pecks it. Trodden
-- down it goes up in feathers and leaves an egg with a fuse, which swells and bursts: yolk everywhere. The hen on the roof bosses them on.
-- From the act (Services.Acts.ChickenCoop): Hop(no, from, to, seconds); Run(no, from, a monster or its home, speed, seconds);
--   Egg(no, where, seconds till it goes off); Bang(where, how wide, monsters hit).
local Walkers = require(script.Parent.Parent.TurretFx.Walkers)
local FEATHER = { Color3.fromHex("fdf8ec"), Color3.fromHex("e6dcc8"), Color3.fromHex("ffffff") }
local YOLK = { Color3.fromHex("ffc62e"), Color3.fromHex("fff3df"), Color3.fromHex("ff9a1f") }
local HAY = Color3.fromHex("e9d79a")
local ANG, CF, rad, sin = CFrame.Angles, CFrame.new, math.rad, math.sin
local SIZE = 1.15 -- of a chicken
local EGG = 1.6

local Show = { On = {}, Props = {} }

function Show.Props.Hen(k)
	local WHITE, SHADE, BEAK, COMB = FEATHER[1], FEATHER[2], Color3.fromHex("ffb02e"), Color3.fromHex("e8392f")
	k:Box(nil, "HenBody", 0, 1, 0.1, 0.95, 0.85, 1.15, WHITE)
	k:Box(nil, "HenTail", 0, 1.5, 0.72, 0.6, 0.65, 0.28, SHADE, { rx = 28 })
	k:Mirror(function(s)
		local w = k:Group(s > 0 and "WingR" or "WingL", nil, s * 0.48, 1.25, 0.1)
		k:Box(w, "HenWing", s * 0.56, 1, 0.15, 0.16, 0.55, 0.8, SHADE)
		local l = k:Group(s > 0 and "LegR" or "LegL", nil, s * 0.24, 0.65, 0.1)
		k:Box(l, "HenLeg", s * 0.24, 0.35, 0.1, 0.15, 0.6, 0.15, BEAK)
		k:Box(l, "HenFoot", s * 0.24, 0.07, -0.08, 0.34, 0.14, 0.5, BEAK)
	end)
	k:Group("Neck", nil, 0, 1.3, -0.35)
	k:Box("Neck", "HenHead", 0, 1.75, -0.45, 0.7, 0.85, 0.66, WHITE)
	k:Box("Neck", "HenBeak", 0, 1.75, -0.92, 0.32, 0.26, 0.36, BEAK)
	k:Box("Neck", "HenComb", 0, 2.28, -0.45, 0.2, 0.36, 0.56, COMB)
	k:Mirror(function(s)
		k:Box("Neck", "HenEye", s * 0.2, 1.95, -0.8, 0.16, 0.16, 0.04, k.C.Ink)
		k:Box("Neck", "HenBrow", s * 0.2, 2.08, -0.81, 0.32, 0.09, 0.08, k.C.Ink, { rz = s * 26 })
	end)
end

function Show.Props.Egg(k)
	k:Lump(nil, "BombEgg", 0, 0, 0, 1.1, FEATHER)
	k:Box(nil, "BombBand", 0, 0, 0, 1.16, 0.22, 1.16, Color3.fromHex("ff8a2b"))
	k:Box(nil, "BombFuse", 0.05, 0.7, 0, 0.12, 0.4, 0.12, k.C.Ink, { rz = -14 })
end

local function hop(t, hz, high) return math.abs(sin(t * hz * math.pi)) * high end

-- a chicken: runs like mad with its wings out, or pecks
local function pose(s, w, a, now)
	local g = a.Groups
	if w.Moving then
		local step = w.Way * 1.5
		g.LegL.CF, g.LegR.CF = ANG(rad(55) * sin(step), 0, 0), ANG(rad(-55) * sin(step), 0, 0)
		local flap = rad(62 + 24 * sin(now * 34))
		g.WingL.CF, g.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
		g.Neck.CF = ANG(rad(-16 + 9 * sin(step * 2)), 0, 0)
		return CF(0, 0.22 * math.abs(sin(step)) * a.Size, 0) * ANG(rad(-13), 0, rad(7) * sin(step))
	end
	g.LegL.CF, g.LegR.CF = CFrame.identity, CFrame.identity
	if not w.There then -- (its monster died: it looks for the next)
		g.Neck.CF = ANG(0, rad(35) * sin(now * 9), 0)
		return nil
	end
	-- one peck every PeckEvery seconds, from when it got there
	local k = (now - w.Since) / s.A.PeckEvery % 1
	local down = k < 0.3 and sin(k / 0.3 * math.pi) or 0
	if down > 0.7 and not w.Pecking then
		w.Pecking = true
		local at = w.At + w.Dir * 1.2 * a.Size + Vector3.new(0, 1.7 * a.Size, 0)
		s:Burst(at, FEATHER, 1, { Speed = 5, Size = 0.22, Life = 0.5 })
		s:Sound("HenPeck", at)
	elseif down == 0 then
		w.Pecking = false
	end
	g.Neck.CF = ANG(rad(-58) * down, 0, 0) * CF(0, 0.12 * down, 0)
	local flap = rad(14 + 60 * down)
	g.WingL.CF, g.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
	return CF(0, hop(k, 1, 0.5) * a.Size, -0.35 * down * a.Size) * ANG(rad(-20) * down, 0, 0)
end

function Show.Setup(s)
	s.Hens = Walkers.New(s, "Hen", { Size = SIZE, Reach = s.A.Reach, Pose = function(w, a, now) return pose(s, w, a, now) end,
		OnHome = function(w) s:Dust(w.At, 3, HAY, 0.8) end })
	s.Hops = {}
end

function Show.On.Hop(s, no, from, to, seconds)
	local g = s.Groups
	s:Sound("HenAngry", from, { Speed = 0.95 + no % 4 * 0.06 })
	s:Play("Door", 0.7, function(k) g.Door.CF = ANG(rad(-115) * math.min(k / 0.1, 1) * (1 - math.clamp((k - 0.6) / 0.4, 0, 1)), 0, 0) end)
	s:Play("Crow", 0.6, function(k)
		local up = sin(k * math.pi)
		g.Neck.CF = CF(0, 0.12 * up * s.Scale, 0) * ANG(rad(24) * up, 0, 0)
		local flap = rad(70) * up * (0.75 + 0.25 * sin(k * 40))
		g.WingL.CF, g.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
	end)
	s:Burst(from, FEATHER, 3, { Speed = 6, Size = 0.3 })
	-- it flutters down
	local a = s:Actor("Hen", SIZE)
	if not a then return end
	s.Hops[a] = true
	local high = 2.2 + 0.1 * (from - to).Magnitude
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local look = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	s:Play("Hop" .. no, seconds, function(k)
		local p = from:Lerp(to, k)
		p = Vector3.new(p.X, from.Y + (to.Y - from.Y) * k * k + 4 * high * k * (1 - k) * (1 - k), p.Z)
		local t = k * seconds
		a.CF = CFrame.lookAt(p, p + look) * ANG(rad(20) * sin(t * 9), 0, rad(10) * sin(t * 13))
		a.Size = SIZE * s.Scale * math.min(0.55 + k * 2, 1)
		local flap = rad(60 + 45 * sin(t * 42))
		a.Groups.WingL.CF, a.Groups.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
		a.Groups.LegL.CF, a.Groups.LegR.CF = ANG(rad(40) * sin(t * 30), 0, 0), ANG(rad(-40) * sin(t * 30), 0, 0)
	end, function()
		s.Hops[a] = nil
		s:Free(a)
		s:Dust(to, 3, HAY, 0.9)
	end)
end

function Show.On.Run(s, no, from, to, speed, seconds)
	s.Hens:Go(no, from, to, speed, seconds)
end

function Show.On.Egg(s, no, at, fuse)
	s.Hens:Drop(no)
	local up = Vector3.new(0, 0.55 * EGG * s.Scale, 0)
	s:Burst(at + up * 2, FEATHER, 7, { Speed = 8, Size = 0.34, Ground = at.Y })
	s:Dust(at, 3, FEATHER[1], 1)
	s:Sound("HenDown", at)
	local a = s:Actor("Egg", EGG)
	if not a then return end
	s:Play("Egg" .. no, fuse, function(k)
		local t = k * fuse
		local wild = 0.35 + k * 0.65
		a.CF = CF(at + up) * ANG(rad(16) * wild * sin(t * 34), 0, rad(20) * wild * sin(t * 27))
		a.Size = EGG * s.Scale * (1 + 0.42 * k * k + 0.08 * sin(t * 40) * k)
	end, function() s:Free(a) end)
	for i = 0, 2 do
		s:Later(i * fuse / 3, function() s:Spark(at + up * 2.4, 2, YOLK[3], 0.6) end)
	end
end

function Show.On.Bang(s, at, wide, _)
	s:Burst(at + Vector3.new(0, 0.8, 0), YOLK, 13, { Speed = 15, Size = 0.72, Ground = at.Y })
	s:Dust(at + Vector3.new(0, 1, 0), 8, YOLK[1], 2.2)
	s:Dust(at, 5, YOLK[2], 1.4)
	s:Ring(at, wide, 0.3, YOLK[1], 1)
	s:Sound("EggBang", at)
end

function Show.Step(s, dt, now)
	s.Hens:Step(dt, now)
	if s.Plays.Crow then return end
	-- she glares left and right, in jerks, and shifts from foot to foot
	local g = s.Groups
	local n = math.floor(now * 1.4)
	local k = math.min((now * 1.4 - n) * 7, 1)
	local function look(i) return rad(({ 0, 32, 14, -30, -8, 24, -26 })[i % 7 + 1]) end
	g.Neck.CF = ANG(0, look(n) + (look(n + 1) - look(n)) * k, 0)
	g.Head.CF = ANG(0, 0, rad(2.5) * sin(now * 3))
	g.WingL.CF, g.WingR.CF = ANG(0, 0, rad(-4 - 3 * sin(now * 5))), ANG(0, 0, rad(4 + 3 * sin(now * 5)))
end

return Show
