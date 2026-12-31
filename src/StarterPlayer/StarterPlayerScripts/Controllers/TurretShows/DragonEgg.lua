-- The Dragon Egg. The egg rocks on its gold, glows at the seam and spits fountains of sparks all over the lane; something looks out
-- from under the lid. It hatches with the lid for a hat, and with every form the same dragon is bigger: it sits on the nest, looks round,
-- breathes smoke, and sweeps its fire over the crowd; in its last form it circles the castle and dives over the lane.
-- From the act (Services.Acts.DragonEgg): Sparks, Breath; state Form, listed there.
-- Piloted: somebody sits on the egg as it leans (state Lean, message Fell), and rides the dragon, whatever its size (states Ride, Blow; message Swoop). For its
-- own pilot both come from their way at once: s.Mine = { Lean, Warm } or { At, Yaw, Turn, Blow, Air } (Controllers.TurretPilots.DragonEgg). s.Rider = where their
-- feet are (ManningController puts them there on every screen).
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local hex = Color3.fromHex
local UP = Vector3.yAxis
local RED, SHELL = { hex("e2402f"), hex("d63a2b") }, { hex("e2402f"), hex("ffc83d"), hex("b83226") }
local DARKRED, BELLY, WING, CREAM, GOLD, INK = hex("b83226"), hex("ffc45a"), hex("ff8a2b"), hex("fff0d0"), hex("ffc83d"), hex("26222e")
local FIRE = { hex("ffd23a"), hex("ff9a1f"), hex("f4591b"), hex("d93a1a") }
local EGG, HOTEGG = hex("e2402f"), hex("ff9a2b")
local SMOKE, SCORCH = hex("6b6468"), hex("3b2a1c")
local NEST = 1.55       -- where it sits (in the model's units)
local JET = 85          -- studs a second its fire flies
local ORBIT = { Out = 14, Radius = 36, High = 30, Over = 16, Speed = 40 } -- its round when it flies (studs)

local Show = { On = {}, Props = {}, OnSet = {}, Wide = 95 }

---------------------------------------------------------------- the dragon: its feet at 0, looking along -Z
function Show.Props.Dragon(k)
	k:Group("Body", nil, 0, 1.2, 0.3)
	k:Box("Body", "Rump", 0, 1.55, 0.5, 2.2, 1.9, 2, RED)
	k:Box("Body", "Chest", 0, 2.1, -0.55, 1.9, 2, 1.5, RED)
	k:Box("Body", "Belly", 0, 1.55, -0.55, 1.5, 1.7, 1.8, BELLY)
	k:Box("Body", "Spine", 0, 2.95, 0.05, 0.2, 0.62, 0.62, WING, { rx = 45 })
	k:Box("Body", "Spine", 0, 2.4, 1.1, 0.2, 0.7, 0.7, WING, { rx = 45 })
	k:Group("Neck", "Body", 0, 2.7, -0.8)
	k:Box("Neck", "Neck", 0, 3.25, -0.95, 1.1, 1.5, 1.05, RED)
	k:Box("Neck", "Throat", 0, 3.2, -1.42, 0.8, 1.4, 0.2, BELLY)
	k:Box("Neck", "Spine", 0, 3.4, -0.4, 0.2, 0.5, 0.5, WING, { rx = 45 })
	k:Group("Head", "Neck", 0, 3.9, -1)
	k:Box("Head", "Skull", 0, 4.4, -1.15, 1.7, 1.25, 1.6, RED)
	k:Box("Head", "Snout", 0, 4.3, -2.35, 1.25, 0.72, 1.1, RED)
	k:Mirror(function(s)
		k:Box("Head", "Nostril", s * 0.36, 4.66, -2.78, 0.26, 0.2, 0.26, DARKRED)
		k:Box("Head", "Eye", s * 0.7, 4.72, -1.85, 0.5, 0.56, 0.3, CREAM)
		k:Box("Head", "Pupil", s * 0.72, 4.7, -2.02, 0.26, 0.4, 0.08, INK)
		k:Box("Head", "Brow", s * 0.66, 5.05, -1.78, 0.74, 0.2, 0.44, DARKRED, { rz = s * 14 })
		k:Box("Head", "Horn", s * 0.6, 5.2, -0.55, 0.42, 0.9, 0.42, CREAM, { rx = 50, rz = s * -14 })
		k:Box("Head", "Horn", s * 0.74, 5.68, 0.1, 0.28, 0.9, 0.28, CREAM, { rx = 20, rz = s * -14 })
		k:Box("Head", "Fin", s * 1.05, 4.5, -0.6, 0.16, 0.9, 0.9, WING, { rx = 45, ry = s * -20 })
		k:Box("Head", "Fang", s * 0.42, 3.88, -2.7, 0.16, 0.3, 0.16, CREAM)
	end)
	k:Group("Jaw", "Head", 0, 3.95, -1.3)
	k:Box("Jaw", "Jaw", 0, 3.78, -2.15, 1.1, 0.3, 1.35, DARKRED)
	k:Mirror(function(s)
		local w, t = s > 0 and "WingR" or "WingL", s > 0 and "TipR" or "TipL"
		k:Group(w, "Body", s * 0.85, 2.75, 0)
		k:Box(w, "Bone", s * 2.2, 2.8, -0.2, 2.8, 0.3, 0.34, DARKRED)
		k:Box(w, "Skin", s * 2.15, 2.76, 0.95, 2.6, 0.12, 2.1, WING)
		k:Group(t, w, s * 3.55, 2.8, -0.2)
		k:Box(t, "Bone", s * 4.75, 2.8, 0.05, 2.6, 0.26, 0.3, DARKRED, { ry = s * -12 })
		k:Box(t, "Skin", s * 4.45, 2.76, 0.95, 1.9, 0.12, 1.6, WING)
		k:Box(t, "Claw", s * 3.6, 2.95, -0.55, 0.24, 0.24, 0.6, CREAM)
		local l = k:Group(s > 0 and "LegR" or "LegL", "Body", s * 0.95, 1.3, 0.5)
		k:Box(l, "Thigh", s * 1.12, 1, 0.45, 0.72, 1.4, 1.3, RED)
		k:Box(l, "Foot", s * 1.12, 0.22, -0.05, 0.8, 0.44, 1.4, RED)
		k:Box(l, "Claws", s * 1.12, 0.14, -0.82, 0.66, 0.24, 0.24, CREAM)
	end)
	k:Group("Tail", "Body", 0, 1.3, 1.4)
	k:Box("Tail", "Tail", 0, 1.2, 2.1, 1.2, 1, 1.6, RED)
	k:Box("Tail", "Spine", 0, 1.75, 2.1, 0.2, 0.5, 0.5, WING, { rx = 45 })
	k:Group("Tail2", "Tail", 0, 1.15, 2.85)
	k:Box("Tail2", "Tail", 0, 1.1, 3.55, 0.78, 0.66, 1.6, RED)
	k:Group("Tail3", "Tail2", 0, 1.1, 4.3)
	k:Box("Tail3", "Tail", 0, 1.1, 4.95, 0.46, 0.42, 1.5, RED)
	k:Box("Tail3", "TailTip", 0, 1.1, 5.8, 0.95, 0.2, 0.95, WING, { ry = 45 })
end
-- (for whoever flies it: they are over there, point to -Z)
function Show.Props.Way(k)
	for i = 0, 1 do
		for x = -1, 1, 2 do k:Box(nil, "Way", x * 0.62, 0, i * 1.5, 0.62, 0.3, 2.1, hex(i == 0 and "ffb22e" or "ff7a1f"), { glow = true, ry = x * 45 }) end
	end
end
function Show.Props.Ember(k) -- (a red-hot lump, its heart shows at the corners: a plain glowing cube is a flat patch close by)
	k:Box(nil, "Ember", 0, 0, 0, 0.9, 0.9, 0.9, hex("f0641e"), { rx = 30, rz = 30 })
	k:Box(nil, "Heart", 0, 0, 0, 0.8, 0.8, 0.8, hex("ffd34a"), { glow = true, rx = -20, ry = 45 })
end

---------------------------------------------------------------- what it is
local function seat(s) return s:Point(nil, 0, s.Drawn == 1 and 1.9 or NEST, 0) end
local FULL = 5.75        -- the top of the egg (in the model's units)
local BACK = V3(0, 2.62, 0.34) -- where its rider's feet are on the dragon (its feet at 0, size 1)
local function flies(s) return s.Drawn > 0 and s.A.Forms[s.Drawn].Flies end

local function become(s, form)
	local g = s.Groups
	s.Drawn = form
	g.Lid.Size = form <= 1 and 1 or 0
	g.Egg.Size = form <= 1 and 1 or 0
	g.Peek.Size = form == 0 and 1 or 0
	if form == 0 then
		if s.Dragon then s:Free(s.Dragon) end
		s.Dragon = nil
		s:Put("Lid")
		return
	end
	s.Dragon = s.Dragon or s:Actor("Dragon")
	s.Grown = s.A.Forms[form].Size
	if flies(s) and not s.P then s.P, s.V = seat(s), UP * 14 end
end

function Show.Setup(s)
	s.Drawn, s.Grown = 0, 1
	s.NextPop, s.NextSmoke = 0, 0
	s.Yaw, s.Mouth, s.Open = 0, nil, 0
	if s.State.Form == nil then s.State.Form = s.Model:GetAttribute("Act_Form") end
	become(s, s.State.Form or 0)
end

-- it grows before your eyes: a shudder, a bang, there it is
function Show.OnSet.Form(s, form)
	form = form or 0
	if form == s.Drawn then return end
	if form < s.Drawn or s.At < (s.Born or 0) then become(s, form) return end
	local hatch = s.Drawn == 0
	local wait = hatch and 1.5 or 0.6
	s:Sound(hatch and "DragonCrack" or "DragonGrow", s:Point(nil, 0, 3, 0))
	s:Play("Shudder", wait, function(k)
		s.Shiver = k
		if hatch and s.At > s.NextPop then
			s.NextPop = s.At + 0.12
			s:Burst(s:Point("Egg", 0, 3.7, -1.2), SHELL, 3, { Speed = 12, Size = 0.4, Up = 1.4 })
		end
	end, function()
		s.Shiver = nil
		if s.Gone then return end
		become(s, form)
		local at = s:Point(nil, 0, 3.4, 0)
		s:Burst(at, hatch and SHELL or { GOLD, WING, RED[1] }, hatch and 34 or 22, { Speed = 30, Size = 0.9, Up = 1.5, Life = 1.1 })
		s:Ring(at - UP * 4, 16, 0.45, GOLD, 2)
		s:Dust(at, 6, CREAM, 3)
		s:Shake(0.6, 0.35, at)
		s:Sound("DragonRoar", at, { Speed = 1.9 - 0.85 * math.min(s.Grown, 1.4) })
		s.Roar, s.New = s.At, s.At
	end)
end

---------------------------------------------------------------- the egg spits
function Show.On.Sparks(s, points, gap, fly)
	local n = #points
	s:Sound("DragonSpit", s:Point("Lid", 0, 5.4, 0))
	s.Spit, s.SpitFor = s.At, gap * n + 0.2
	for i, p in ipairs(points) do
		s:Later((i - 1) * gap, function()
			if s.Gone then return end
			local from = s:Point("Egg", 0, 4.4, -0.3)
			local far = (p - from).Magnitude
			s:Throw("Ember", { from, p + UP * 0.4 }, { 0, fly }, { 0, 9 + 0.16 * far }, {
				Radius = 0.55, Studs = 0.62 * s.Scale,
				OnEnd = function(q)
					s:Burst(q + UP, { FIRE[2], FIRE[3], FIRE[1] }, 7, { Speed = 17, Up = 1.5, Size = 0.75, Life = 0.55, Ground = q.Y })
					s:Ring(q, s.A.Splash * 0.9, 0.28, FIRE[2], 1.1)
					if i % 3 == 1 then s:Sound("DragonSpark", q) end
				end,
			})
			s:Burst(from, { FIRE[1], FIRE[2] }, 2, { Speed = 12, Up = 2.4, Size = 0.45, Life = 0.5 })
		end)
	end
end

---------------------------------------------------------------- it breathes
function Show.On.Breath(s, a, b, lead, sweep, wide)
	if s.Drawn == 0 then return end
	local T0 = s.At
	s.Fire = { A = a, B = b, From = T0 + lead, To = T0 + lead + sweep, Wide = wide, Next = 0, Way = b - a }
	s.Turn = { Yaw = s.Yaw }
	s:Sound("DragonIn", s.Mouth or a)
	s:Later(lead, function()
		if s.Gone then return end
		s:Sound("DragonFire", s.Mouth or a, { Speed = 1.25 - 0.25 * math.min(s.Grown, 1.75) })
		s:Shake(0.25 + 0.15 * s.Grown, sweep, a:Lerp(b, 0.5))
	end)
	for i = 1, 3 do -- where it has been, the ground is black and burns
		s:Later(lead + sweep * (i - 0.5) / 3, function()
			s:Spot("Burnt" .. i, a:Lerp(b, (i - 0.5) / 3), wide * 0.55, SCORCH, 0.3)
		end)
		s:Later(lead + sweep + 1.35, function() s:Spot("Burnt" .. i) end)
	end
end

-- flames standing on the ground between two shares of the strip
local function flames(s, f, k0, k1, n, big)
	local side = f.Way.Magnitude > 0.1 and f.Way.Unit:Cross(UP) or V3(1, 0, 0)
	for _ = 1, n do
		local k = k0 + (k1 - k0) * math.random()
		local p = f.A:Lerp(f.B, k) + side * (math.random() - 0.5) * f.Wide * 0.9
		local size = big * (0.8 + 0.7 * math.random())
		s:Cube(CF(p + UP * size * 0.3) * ANG(0, math.random() * 3, 0), size, FIRE[math.random(1, 4)], 0.42 + 0.2 * math.random(), { V = UP * (6 + 7 * math.random()), Glow = true })
	end
end

local function fire(s, now)
	local f = s.Fire
	if not f then return end
	if now > f.To + 1.35 then
		s.Fire = nil
		return
	end
	if now < f.Next then return end
	f.Next = now + 0.034
	local big = 0.75 + 0.55 * s.Grown
	if now < f.From or now > f.To then
		if now > f.To and not f.Live then flames(s, f, 0, 1, 2, big * 1.1) end
		return
	end
	local k = f.Live and 1 or (now - f.From) / (f.To - f.From)
	local p = f.A:Lerp(f.B, k)
	local m = s.Mouth
	if not m then return end
	local d = p + UP - m
	local T = d.Magnitude / JET
	-- small and quick out of its mouth, big where it opens out
	for i = 1, 4 do
		local small = i == 1
		local off = V3(math.random() - 0.5, (math.random() - 0.5) * 0.7, math.random() - 0.5) * f.Wide * 0.5
		local from = small and 0.03 or 0.12 + 0.14 * (i - 2) + 0.1 * math.random()
		local life = small and T * 0.4 or T * (1 - from)
		s:Cube(CF(m + d * from + off * from) * ANG(math.random() * 3, math.random() * 3, 0), big * (small and 0.6 or 0.9 + 0.9 * math.random() * from * 3), FIRE[math.random(small and 1 or 2, small and 2 or 4)], life,
			{ V = (d + off) / T, Spin = 1.2, Glow = true, Shrink = false })
	end
	flames(s, f, math.max(k - 0.3, 0), k, 2, big * 1.3)
end

---------------------------------------------------------------- the egg with somebody on it
local function manned(s): boolean return s.Model:GetAttribute("MannedBy") ~= nil end

-- it fell over: rolls on its side and comes up again, and whoever sat on it is up in the air meanwhile
local function tumble(s, side)
	local top = s:Point("Egg", 0, FULL, 0)
	s:Sound("DragonCrack", top, { Speed = 0.6 })
	s:Dust(s:Point(nil, side * 2, 1, 0), 5, CREAM, 2.4)
	s:Burst(s:Point(nil, side * 1.6, 1.2, 0), { GOLD }, 7, { Speed = 16, Size = 0.5, Up = 1.6 })
	s.Fall = { At = s.At, Side = side, For = s.A.Pilot.Egg.Up }
end
Show.Tumble = tumble
function Show.On.Fell(s, side) tumble(s, side) end

-- which way is right for its pilot (they look down the lane), in the world
local function rightOf(s)
	local look = s.Mine and s.Mine.Look or s.Hitbox.CFrame.LookVector
	return V3(-look.Z, 0, look.X).Unit
end

-- the egg and its rider at that lean: where the egg is turned to (in its own space), and s.Rider
local function balance(s, now, dt)
	local M = s.Mine
	if not manned(s) then
		s.Lean, s.Rider, s.Fall = nil, nil, nil
		return nil
	end
	local want = M and M.Lean or s.State.Lean or 0.03 * sin(now * 1.9)
	s.Lean = M and M.Lean or (s.Lean or 0) + (want - (s.Lean or 0)) * (1 - math.exp(-14 * dt))
	local a, hop, spin = s.Lean, 0, 0
	local f = s.Fall
	if f then
		local k = (now - f.At) / f.For
		if k >= 1 then
			s.Fall, s.Lean = nil, 0
			a = 0
		else
			a = f.Side * (k < 0.35 and 0.75 + 0.75 * k / 0.35 or 1.5 * (1 - (k - 0.35) / 0.65) ^ 2 * cos((k - 0.35) * 9))
			hop, spin = 7 * sin(math.pi * k), -f.Side * 2 * math.pi * math.clamp(k * 1.25, 0, 1)
		end
	end
	local right = rightOf(s)
	local look = V3(right.Z, 0, -right.X)
	local axis = s.Hitbox.CFrame:VectorToObjectSpace(look)
	local turn = CFrame.fromAxisAngle(axis, a)
	-- (whoever sits there leans the other way, arms out)
	local pivot = s:Point(nil, 0, 1.2, 0)
	local top = pivot + CFrame.fromAxisAngle(look, a):VectorToWorldSpace(UP * (FULL - 1.2) * s.Scale)
	if f and s.Fall then top = pivot + UP * ((FULL - 1.2) * s.Scale + hop * s.Scale) + right * f.Side * 2.5 * sin(math.pi * (now - f.At) / f.For) end
	s.Rider = CFrame.lookAt(top, top + look) * ANG(0, 0, 0.55 * a + spin) * CF(0, -0.35 * s.Scale, 0)
	return turn
end

---------------------------------------------------------------- the dragon, every frame
-- at = where its feet are and which way it looks (upright); see = the point it looks at; wings: 0 folded .. 1 open, beat = where in its beat
local function pose(s, d, at, see, wings, beat, now, air)
	local q = d.Groups
	local breath = sin(now * 2.2)
	local body = at * CF(0, 1.2 * d.Size, 0)
	q.Body.CF = ANG(rad(air and 0 or 2 * breath), 0, 0)
	-- neck and head share the way to what it looks at
	local v = body:PointToObjectSpace(see) - V3(0, 2.4 * d.Size, 0)
	local yaw = math.clamp(math.atan2(-v.X, -v.Z), -1.5, 1.5)
	local pitch = math.clamp(math.atan2(v.Y, math.max(V3(v.X, 0, v.Z).Magnitude, 1)), -1.1, 0.5)
	local f = s.Fire
	local inhale = f and now < f.From and math.clamp(1 - (f.From - now) / s.A.Lead, 0, 1) or 0
	local spit = f and now >= f.From and now < f.To
	local back = 28 * inhale - (spit and 16 or 0)
	if air then
		q.Neck.CF = ANG(rad(-46), 0, 0) * ANG(pitch * 0.3 + rad(back * 0.6), yaw * 0.45, 0)
		q.Head.CF = ANG(rad(38), 0, 0) * ANG(pitch * 0.7 + rad(spit and 2 * sin(now * 50) or 0), yaw * 0.55, 0)
	else
		q.Neck.CF = ANG(pitch * 0.35 + rad(back + 3 * breath), yaw * 0.5, 0)
		q.Head.CF = ANG(pitch * 0.65 - rad(back * 0.5) + rad(spit and 2 * sin(now * 50) or 0), yaw * 0.5, rad(spit and 0 or 5 * sin(now * 0.9)))
	end
	local roar = s.Roar and now - s.Roar < 1 and 1 - (now - s.Roar) or 0
	s.Open += ((spit and 1 or math.max(roar, inhale * 0.35)) - s.Open) * 0.35
	q.Jaw.CF = ANG(rad(-34 * s.Open), 0, 0)
	-- wings: folded back along the body, or open and beating
	wings = math.max(wings, roar, spit and 0.55 or 0)
	local flap = air and 34 * sin(beat) or 10 * roar * sin(now * 16)
	for side, names in pairs({ [1] = { "WingR", "TipR" }, [-1] = { "WingL", "TipL" } }) do
		q[names[1]].CF = ANG(0, rad(-side * 66 * (1 - wings)), 0) * ANG(0, 0, rad(side * (wings * (air and 6 or 26) + flap + (1 - wings) * (46 + 2 * breath))))
		q[names[2]].CF = ANG(0, rad(-side * 58 * (1 - wings)), 0) * ANG(0, 0, rad(side * ((air and 30 * sin(beat - 0.9) or -14 * wings))))
	end
	for side, name in pairs({ [1] = "LegR", [-1] = "LegL" }) do
		q[name].CF = air and ANG(rad(-62 + 5 * sin(now * 3 + side)), 0, 0) or CFrame.identity
	end
	local sway = sin(now * (air and 3 or 1.5))
	q.Tail.CF = ANG(rad(air and 4 or -10), rad(sway * 13), 0)
	q.Tail2.CF = ANG(rad(air and 0 or 4), rad(sin(now * (air and 3 or 1.5) - 0.8) * 20), 0)
	q.Tail3.CF = ANG(rad(air and 0 or 14), rad(sin(now * (air and 3 or 1.5) - 1.6) * 26), 0)
	d.CF = at
	-- where its fire comes from (the groups' places are of the last frame: near enough)
	local head = body * q.Body.CF * CF(0, 1.5 * d.Size, -1.1 * d.Size) * q.Neck.CF * CF(0, 1.2 * d.Size, -0.2 * d.Size) * q.Head.CF
	s.Mouth = head * V3(0, 0.1 * d.Size, -1.9 * d.Size)
end

local function sits(s, d, now, dt)
	local f = s.Fire
	local at = seat(s)
	local see
	if f then
		local k = math.clamp((now - f.From) / (f.To - f.From), 0, 1)
		see = f.A:Lerp(f.B, k) + UP
	else -- looks round
		local front = s.Hitbox.CFrame.LookVector
		local a = 0.7 * sin(now * 0.55) + 0.35 * sin(now * 1.7)
		see = at + (CFrame.Angles(0, a, 0) * V3(front.X, 0, front.Z)) * 40 + UP * (3 * s.Grown * s.Scale + 6 * sin(now * 0.8))
	end
	local mid = f and f.A:Lerp(f.B, 0.5) or see
	local want = math.atan2(-(mid.X - at.X), -(mid.Z - at.Z))
	s.Yaw += ((want - s.Yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(dt * (f and 7 or 1.6), 1)
	local grow = s.New and math.clamp((now - s.New) / 0.35, 0, 1) or 1
	d.Size = s.Grown * s.Scale * (0.7 + 0.3 * grow + 0.25 * sin(grow * math.pi)) * (1 + 0.12 * (s.Shiver or 0) * sin(now * 40))
	local hop = s.New and now - s.New < 0.6 and 4 * sin((now - s.New) / 0.6 * math.pi) or 0
	pose(s, d, CF(at + UP * hop) * ANG(0, s.Yaw, 0), see, 0, 0, now, false)
end

local function soars(s, d, now, dt)
	local f, foot = s.Fire, seat(s)
	local front = s.Hitbox.CFrame.LookVector
	front = V3(front.X, 0, front.Z).Unit
	local ground = s:Ground(foot.X + front.X * 20, foot.Z + front.Z * 20).Y
	s.Round = (s.Round or 0) + ORBIT.Speed / ORBIT.Radius * dt
	local high = math.max(ground + ORBIT.High, foot.Y + ORBIT.Over)
	local c = foot + front * ORBIT.Out
	local want = V3(c.X + cos(s.Round) * ORBIT.Radius, high + 3 * sin(now * 0.9), c.Z + sin(s.Round) * ORBIT.Radius)
	local see = nil
	local dive = f and now < f.To + 0.15
	if dive then -- over the lane, behind its own fire
		local k = (now - f.From) / (f.To - f.From)
		local way = V3(f.Way.X, 0, f.Way.Z).Unit
		see = f.A:Lerp(f.B, math.clamp(k, 0, 1)) + UP
		want = f.A + f.Way * k - way * 20 + UP * 21
		s.Round = math.atan2(s.P.Z - c.Z, s.P.X - c.X) + 0.25
	end
	local w = dive and 5.5 or 2.2
	local step = math.min(dt, 0.05)
	s.V += ((want - s.P) * w * w - s.V * 2 * w * 0.8) * step
	if s.V.Magnitude > 95 then s.V = s.V.Unit * 95 end
	s.P += s.V * step
	local flat = V3(s.V.X, 0, s.V.Z)
	local before = s.Yaw
	if flat.Magnitude > 3 then
		local to = math.atan2(-flat.X, -flat.Z)
		s.Yaw += ((to - s.Yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(dt * 6, 1)
	end
	local turn = ((s.Yaw - before + math.pi) % (2 * math.pi) - math.pi) / math.max(dt, 1e-3)
	s.Bank = (s.Bank or 0) + (math.clamp(turn * 0.42, -0.8, 0.8) - (s.Bank or 0)) * math.min(dt * 5, 1)
	local climb = math.clamp(s.V.Y / 60, -0.5, 0.5)
	s.Beat = (s.Beat or 0) + dt * (dive and 5 or 7.5 + 5 * math.max(climb, 0))
	d.Size = s.Grown * s.Scale
	pose(s, d, CF(s.P) * ANG(0, s.Yaw, 0) * ANG(climb, 0, 0) * ANG(0, 0, s.Bank), see or s.P + s.V + UP * -4, 1, s.Beat, now, true)
end

-- its pilot rides it. On their own screen it is where they have it, on the others where the server says, a moment later
local function rides(s, d, now, dt)
	local M, R = s.Mine, s.A.Pilot.Ride
	local size = s.Grown
	local at = M and M.At or s.State.Ride
	local low = M and M.Blow or not M and s.State.Blow == true
	local first = not s.P
	s.P, s.V, s.Rode = s.P or seat(s), s.V or Vector3.zero, true
	local before, was = s.P, s.Yaw
	if first then s.Lift, s.Floor = s.P.Y - at.Y, at.Y end
	s.Floor = (s.Floor or at.Y) + (at.Y - (s.Floor or at.Y)) * math.min(dt * 5, 1)
	-- low while it breathes; over the nest and what that stands on always high enough
	local foot = seat(s)
	local off = V3(at.X - foot.X, 0, at.Z - foot.Z).Magnitude
	local high = low and R.Low[1] + R.Low[2] * size or R.High[1] + R.High[2] * size
	high = math.max(high, (foot.Y + 5 * size - s.Floor) * math.clamp((30 - off) / 14, 0, 1))
	s.Lift = (s.Lift or high) + (high - (s.Lift or high)) * (1 - math.exp(-(low and 5.5 or 3) * dt))
	local x, z = at.X, at.Z
	if not M then
		local k = 1 - math.exp(-8 * dt)
		x, z = s.P.X + (at.X - s.P.X) * k, s.P.Z + (at.Z - s.P.Z) * k
	end
	s.P = V3(x, s.Floor + s.Lift + 0.6 * size * sin(now * 2.6), z)
	local v = (s.P - before) / math.max(dt, 1e-3)
	s.V = s.V:Lerp(v.Magnitude > 95 and v.Unit * 95 or v, math.min(dt * 8, 1))
	local turn
	if M then
		s.Yaw, turn = M.Yaw, M.Turn
	else
		local flat = V3(s.V.X, 0, s.V.Z)
		if flat.Magnitude > 4 then s.Yaw += ((math.atan2(-flat.X, -flat.Z) - s.Yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(dt * 7, 1) end
		turn = ((s.Yaw - was + math.pi) % (2 * math.pi) - math.pi) / math.max(dt, 1e-3)
	end
	s.Bank = (s.Bank or 0) + (math.clamp(turn * 0.32, -0.85, 0.85) - (s.Bank or 0)) * math.min(dt * 6, 1)
	local climb = math.clamp(s.V.Y / 50, -0.5, 0.5)
	s.Beat = (s.Beat or 0) + dt * (low and 5 or 9 - 1.5 * size + 5 * math.max(climb, 0))
	local dir = V3(-sin(s.Yaw), 0, -cos(s.Yaw))
	-- its fire goes ahead of it, down to the ground
	s.Dive = s.Dive or {}
	local reach = PilotMoves.Dive(s.Dive, low == true, size, dt, R)
	local to = s:Ground(s.P.X + dir.X * reach, s.P.Z + dir.Z * reach)
	s.Hot = s.Hot or {}
	local f = s.Fire
	if low then
		if not (f and f.Live and now < f.To) then
			f = { Live = true, From = now, To = math.huge, Wide = s.A.Forms[s.Drawn].Wide, Next = 0 }
			s.Fire, s.HotAt = f, nil
			s:Sound("DragonFire", s.P, { Speed = 1.25 - 0.25 * math.min(size, 1.75) })
		end
		f.A, f.B, f.Way = to, to, dir
		if not s.HotAt or (s.HotAt - to).Magnitude > f.Wide * 0.42 then
			s.HotAt, s.HotNo = to, (s.HotNo or 0) % 8 + 1
			s.Hot[s.HotNo] = { P = to, Till = now + 2, Wide = f.Wide }
			s:Spot("Burnt" .. s.HotNo, to, f.Wide * 0.55, SCORCH, 0.3)
			s:Ring(to, f.Wide * 0.6, 0.3, FIRE[2], 1.4)
		end
	elseif f and f.Live and f.To > now then
		f.To = now
	end
	d.Size = size * s.Scale
	pose(s, d, CF(s.P) * ANG(0, s.Yaw, 0) * ANG(climb, 0, 0) * ANG(0, 0, s.Bank), low and to + UP or s.P + dir * 30 - UP * 14, 1, s.Beat, now, true)
	-- how much breath there is glows in its throat
	if M and now >= (s.NextBelly or 0) then
		s.NextBelly = now + 0.08
		local c = hex("8a5a3a"):Lerp(FIRE[1], M.Air)
		s:Colour("Throat", c, d)
		s:Colour("Belly", c, d)
		s.Bellied = true
	end
end

-- the ground it has breathed on
local function embers(s, now)
	local hot = s.Hot
	if not hot then return end
	local more = false
	local go = now >= (s.NextHot or 0)
	if go then s.NextHot = now + 0.05 end
	for i, h in pairs(hot) do
		if now > h.Till then
			hot[i] = nil
			s:Spot("Burnt" .. i)
		else
			more = true
			if go and math.random() < 0.55 then
				local size = (0.7 + 0.45 * s.Grown) * (0.8 + 0.7 * math.random())
				local r = h.Wide * 0.45
				s:Cube(CF(h.P + V3((math.random() - 0.5) * 2 * r, size * 0.3, (math.random() - 0.5) * 2 * r)) * ANG(0, math.random() * 3, 0), size, FIRE[math.random(1, 4)],
					0.42 + 0.2 * math.random(), { V = UP * (6 + 7 * math.random()), Glow = true })
			end
		end
	end
	if not more then s.Hot = nil end
end

-- they got off out there: it flies home to its nest
local function home(s, d, now, dt)
	local to = seat(s)
	local v = to - s.P
	local far = v.Magnitude
	if far < 1.2 then
		s.P, s.Rode, s.Bank = nil, nil, nil
		return sits(s, d, now, dt)
	end
	local go = math.min(far, math.max(46 * math.min(far / 14, 1), 6) * dt)
	local flat = V3(v.X, 0, v.Z)
	s.P += v / far * go + UP * (flat.Magnitude > 12 and 6 * dt or 0)
	if flat.Magnitude > 2 then s.Yaw += ((math.atan2(-flat.X, -flat.Z) - s.Yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(dt * 5, 1) end
	s.Bank = (s.Bank or 0) * math.exp(-4 * dt)
	s.Beat = (s.Beat or 0) + dt * 9
	d.Size = s.Grown * s.Scale
	pose(s, d, CF(s.P) * ANG(0, s.Yaw, 0) * ANG(0, 0, s.Bank), to, 1, s.Beat, now, true)
end

function Show.On.Swoop() end -- (its pilot's way says how it went)

function Show.Step(s, dt, now)
	local g = s.Groups
	local lit = 0.5 + 0.5 * sin(now * 3.1)
	s.Born = s.Born or now + 1 -- (what it is when you come to it is not news)
	local d = s.Dragon
	if s.Drawn <= 1 then
		-- the egg: rocks, shivers; the lid lifts as it spits and something looks out
		local shiver = s.Shiver or 0
		local spit = s.Spit and now - s.Spit < s.SpitFor and 1 or 0
		local sat = s.Drawn == 0 and balance(s, now, dt)
		s.Up = (s.Up or 0) + ((spit > 0 and (sat and 0.35 or 1) or (now % 5.2 < 1.1 and (sat and 0.2 or 0.55) or 0)) - (s.Up or 0)) * math.min(dt * 10, 1)
		local rock = s.Drawn == 0 and 3.5 * sin(now * 1.9) + (spit + shiver * 2) * 2.4 * sin(now * 31) or 1.5 * sin(now * 1.9)
		local bump = s.Bump and now - s.Bump < 0.25 and 0.09 * s.Scale * sin((now - s.Bump) / 0.25 * math.pi) or 0
		if sat then
			g.Egg.CF = CF(0, bump, 0) * sat * ANG(0, 0, rad((spit + shiver * 2) * 1.6 * sin(now * 31)))
			if s.Mine then lit = 0.15 + 0.85 * s.Mine.Warm end
		else
			g.Egg.CF = ANG(rad(rock * 0.5 * cos(now * 1.3)), 0, rad(rock))
		end
		if s.State.Toasty then lit = math.max(lit, 0.8) end
		g.Peek.CF = CF(0.12 * s.Scale * sin(now * 1.6), 0.3 * s.Scale * s.Up, 0)
		if s.Drawn == 0 then g.Lid.CF = CF(0, 0.12 * s.Scale * s.Up, 0) * ANG(rad(24 * s.Up + 3 * spit * sin(now * 26)), 0, 0) end
		if now > (s.NextGlow or 0) then
			s.NextGlow = now + 0.1
			local c = FIRE[3]:Lerp(FIRE[1], math.max(lit, spit, shiver))
			s:Colour("Seam", c)
			s:Colour("Crack", c)
			-- (kept nicely in the middle, all of it gets hot)
			local warm = math.floor((s.State.Toasty and 0.75 or 0) * 10 + 0.5)
			if sat and s.Mine then warm = math.max(warm, math.floor(s.Mine.Warm * 10 + 0.5)) end
			if warm ~= (s.Warmed or 0) then
				s.Warmed = warm
				s:Colour("Shell", EGG:Lerp(HOTEGG, warm / 10))
			end
		end
		if now > s.NextPop and s.Drawn == 0 then
			s.NextPop = now + 0.35
			s:Burst(s:Point("Egg", 0, 3.8, -0.8), { FIRE[1], FIRE[2] }, 1, { Speed = 8, Up = 2.5, Size = 0.35, Life = 0.7 })
		end
	end
	if not d then return end
	if s.Drawn > 0 and (s.Mine and s.Mine.At or not s.Mine and s.State.Ride) then
		rides(s, d, now, dt)
	else
		if s.Bellied then
			s.Bellied = nil
			s:Colour("Throat", BELLY, d)
			s:Colour("Belly", BELLY, d)
		end
		if s.Fire and s.Fire.Live and s.Fire.To > now then s.Fire.To = now end
		if flies(s) then
			soars(s, d, now, dt)
		elseif s.Rode and s.P then
			home(s, d, now, dt)
		else
			sits(s, d, now, dt)
		end
	end
	-- its pilot has lost them: this way (s.Mine.Over)
	local over = s.Mine and s.Mine.Over
	if over and s.P then
		s.Way = s.Way or s:Actor("Way", s.Grown)
		if s.Way then
			local a = s.Yaw + math.clamp((over - s.Yaw + math.pi) % (2 * math.pi) - math.pi, -0.8, 0.8)
			local out = (8.4 + 0.7 * math.abs(sin(now * 6))) * d.Size
			s.Way.CF = CF(s.P + V3(-sin(a), 0, -cos(a)) * out + UP * d.Size) * ANG(0, a, 0) * ANG(0.35, 0, 0)
		end
	elseif s.Way then
		s:Free(s.Way)
		s.Way = nil
	end
	-- whoever is on it rides along, whatever it does
	s.Rider = manned(s) and d.CF * CF(0, 1.2 * d.Size, 0) * d.Groups.Body.CF * CF((BACK - UP * 1.2) * d.Size) or nil
	if s.Drawn == 1 then -- half the egg is its hat
		s:Put("Lid", d.CF * CF(0, 1.2 * d.Size, 0) * d.Groups.Body.CF * CF(0, 1.5 * d.Size, -1.1 * d.Size) * d.Groups.Neck.CF * CF(0, 1.2 * d.Size, -0.2 * d.Size)
			* d.Groups.Head.CF * CF(0, 1.05 * d.Size, 0.55 * d.Size) * ANG(rad(-8), 0, rad(9)))
		g.Lid.CF = CFrame.identity
		g.Lid.Size = 0.56
	end
	fire(s, now)
	embers(s, now)
	if now > s.NextSmoke and s.Mouth and not s.Fire then -- it smokes a little
		s.NextSmoke = now + (flies(s) and 0.5 or 1.7)
		s:Dust(s.Mouth, 2, SMOKE, 0.8 + s.Grown)
	end
end

function Show.Cleanup(s)
	if s.Dragon then s:Free(s.Dragon) end
	s.Dragon = nil
end

return Show
