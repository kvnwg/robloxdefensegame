-- Genie Lamp: the genie never stands still, and over his head floats what this wave's wish is: a fist, an anvil or a little
-- golden you. He raises an arm and a fist of smoke as wide as the lane comes down out of the sky; or he snaps his fingers and it
-- rains anvils; or three golden players run out and whirl their swords while he claps over the heads of the rest.
-- Piloted he is a tiny thing in his lamp until it is rubbed; with every stroke he shoots up, at the end bigger than ever, and three wishes hang
-- in front of him (the last one sleeps, in a nightcap). His pilot's client sets RubTo, Pick and Rag itself (Controllers.TurretPilots.GenieLamp).
-- From the act (Services.Acts.GenieLamp): state Wish; Fist, Hit, Anvil, Clang, You, Whirl, Poof, Clap (listed there).
local Walkers = require(script.Parent.Parent.TurretFx.Walkers)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local UP = Vector3.yAxis

local ROSE, BLUSH, PALE = Color3.fromHex("f0569c"), Color3.fromHex("ff8dc0"), Color3.fromHex("ffd3e6")
local GOLD, GOLD2 = Color3.fromHex("ffd35f"), Color3.fromHex("f0bd4a")
local SHADE, IRON, EARTH = Color3.fromHex("5a2348"), Color3.fromHex("59616f"), Color3.fromHex("a5834f")
local FIST = 1.35      -- how big the fist is drawn (its prop is 10 studs wide)
local SKY = 34         -- studs up in the air where it forms
local STAY = 0.3       -- seconds the fist stays down
local ANVIL = 1.5      -- of the anvil (its prop is 4.6 long)
local LIE = 1          -- seconds an anvil lies there
local ARM = { { 0.1, 11, 6.4, 5, -3, 0 }, { 0.7, 15, 5.3, 4.6, -10, 0 }, { 1.9, 18.8, 4.2, 4.6, -20, 0.2 }, { 3.8, 22.2, 3, 4.4, -32, 0.45 }, { 6.3, 24.9, 1.8, 3.8, -46, 0.65 } }
	-- the arm of the fist, from the cuff up: x, y, how thick, how long, its tilt, how see-through
local PLUM = Color3.fromHex("a8336f")
local MINE = { Fist = 0.17, Anvils = 0.44, You = 0.5 }  -- how big the wish over his head is
local PROP = { Fist = "Fist", Anvils = "Anvil", You = "You" }
local ARMS = { { "ArmL", "ForeL", -1 }, { "ArmR", "ForeR", 1 } }

local Show = { On = {}, OnSet = {}, Props = {} }

local function fist(k) -- a punch straight down: knuckles below, the fingers curled up in front, a cuff
	k:Box(nil, "Palm", 0, 3.4, -0.3, 9, 4.8, 5.4, PLUM) -- (dark, between the fingers: that makes it a hand from every side)
	k:Box(nil, "FistBack", 0, 5.1, 1.7, 9.8, 4, 3.8, ROSE)
	for i = 0, 3 do
		local x, h = -3.75 + i * 2.5, i % 3 == 0 and 4.6 or 5.4
		k:Box(nil, "Knuckle", x, 1.75 - h * 0.12, -0.1, 2.05, 2.7, 8, BLUSH)
		k:Box(nil, "Finger", x, h / 2 + 0.6, -3.4, 2.2, h, 2.2, i % 2 == 0 and ROSE or BLUSH)
	end
	k:Box(nil, "Thumb", 1.2, 5.9, -4.7, 6.8, 2.1, 2, BLUSH, { rz = -14 })
	k:Box(nil, "Cuff", 0, 7.9, 0.6, 8.8, 1.9, 6.6, GOLD)
	k:Box(nil, "Stone", 0, 7.9, 4, 1.7, 1.7, 0.8, k.C.Red, { rz = 45 })
end
Show.Props.Knuckles = fist
function Show.Props.Fist(k) -- and a wrist of smoke
	fist(k)
	for i, a in ipairs(ARM) do -- (it bends one way only and gets thinner and thinner: an arm, not a pile)
		k:Box(nil, "Arm", a[1], a[2], 0.6, a[3], a[4], a[3] * 0.85, ROSE:Lerp(PALE, (i - 1) / 4), { rz = a[5], transp = a[6] })
	end
end
function Show.Props.Anvil(k)
	k:Box(nil, "Iron", 0, 0.4, 0, 3, 0.8, 2.1, k.C.DarkIron)
	k:Box(nil, "Iron", 0, 1.15, 0, 1.7, 0.8, 1.3, k.C.Iron[1])
	k:Box(nil, "Iron", 0.1, 2.15, 0, 3.5, 1.25, 2, k.C.DarkIron)
	k:Box(nil, "Face", 0.1, 2.85, 0, 3.6, 0.22, 2.1, k.C.Steel[2])
	k:Wedge(nil, "Horn", -2.35, 2.2, 0, 1.7, 0.95, 1.5, k.C.Iron[2], { ry = -90, rx = 180 })
end
function Show.Props.You(k) -- a golden player with two crooked swords
	for i, s in ipairs({ -1, 1 }) do
		k:Group("Leg" .. i, nil, s * 0.42, 1.7, 0)
		k:Box("Leg" .. i, "Leg", s * 0.42, 0.86, 0, 0.74, 1.72, 0.8, GOLD2)
	end
	k:Box(nil, "Body", 0, 2.55, 0, 1.7, 1.7, 0.9, GOLD)
	k:Box(nil, "Sash", 0, 1.86, 0, 1.8, 0.4, 1, k.C.Red)
	k:Box(nil, "Skull", 0, 4, 0, 1.2, 1.1, 1.1, Color3.fromHex("ffe28a"))
	for _, s in ipairs({ -1, 1 }) do k:Box(nil, "Eye", s * 0.26, 4.08, -0.56, 0.18, 0.3, 0.06, k.C.Ink) end
	k:Box(nil, "Turban", 0, 4.62, 0, 1.44, 0.46, 1.34, k.C.Red)
	for i, s in ipairs({ -1, 1 }) do
		k:Group("Arm" .. i, nil, s * 1.1, 3.1, 0)
		k:Box("Arm" .. i, "Arm", s * 1.5, 3.1, 0, 1.3, 0.62, 0.66, GOLD2)
		k:Box("Arm" .. i, "Blade", s * 3, 3.1, -0.1, 2, 0.2, 0.62, k.C.Steel[1])
		k:Box("Arm" .. i, "Blade", s * 4.15, 3.1, -0.42, 0.95, 0.2, 0.62, k.C.Steel[1], { ry = s * 38 })
	end
end
function Show.Props.Palm(k) -- an open hand of smoke, its palm to +X, its fingers up
	k:Box(nil, "Palm", -0.5, 2, 0, 1, 2.6, 3, ROSE)
	for i = 0, 3 do k:Box(nil, "Finger", -0.5, 4.2, -1.14 + i * 0.76, 0.8, 2.1 - (i % 3 == 0 and 0.5 or 0), 0.66, i % 2 == 0 and BLUSH or ROSE) end
	k:Box(nil, "Thumb", -0.36, 2.7, -1.9, 0.8, 0.8, 1.3, BLUSH, { rx = 30 })
	k:Box(nil, "Cuff", -0.5, 0.5, 0, 1.5, 0.7, 3.4, GOLD)
	k:Box(nil, "Smoke", -0.55, -0.4, 0, 1.3, 1.2, 2.2, PALE)
end

function Show.Props.Rag(k) -- what the lamp is polished with
	k:Box(nil, "Cloth", 0, 0, 0, 2, 1.1, 0.34, Color3.fromHex("eef3ff"))
	k:Box(nil, "Stripe", 0.55, 0, 0, 0.3, 1.12, 0.36, Color3.fromHex("3f8fe0"))
	k:Box(nil, "Stripe", -0.55, 0, 0, 0.3, 1.12, 0.36, Color3.fromHex("3f8fe0"))
	k:Box(nil, "Cloth", 0.2, -0.7, 0.1, 1.5, 0.5, 0.3, Color3.fromHex("d6e0f5"), { rx = 20 })
end
function Show.Props.Nightcap(k)
	local BLUE, BLUE2 = Color3.fromHex("3a6fd0"), Color3.fromHex("5a8fea")
	k:Box(nil, "Hem", 0, 0.2, 0, 2.3, 0.5, 2.3, k.C.White)
	k:Box(nil, "Cap", 0, 0.9, 0, 1.9, 1, 1.9, BLUE)
	k:Box(nil, "Cap", 0.45, 1.6, 0, 1.3, 0.9, 1.3, BLUE2, { rz = -28 })
	k:Box(nil, "Cap", 1.2, 1.75, 0, 1, 0.6, 0.8, BLUE, { rz = -70 })
	k:Ball(nil, "Bobble", 1.65, 1.15, 0, 0.8, k.C.White)
end

local function puff(s, at, n, size)
	s:Dust(at, n, BLUSH, size)
	s:Dust(at, math.ceil(n / 2), PALE, size * 0.8)
end

---------------------------------------------------------------- the wish over his head
local function hold(s, wish)
	s:Free(s.Mine)
	s.Mine, s.MineIs, s.MineAt = s:Actor(PROP[wish], MINE[wish]), wish, s.At
end

function Show.Setup(s)
	s.Falling = {}
	s.Two = Walkers.New(s, "You", { Size = 0.84, Reach = s.A.You.Reach, Pose = function(w, a, now)
		local limb = a.Groups
		local step = w.Moving and sin(w.Way * 1.5) or 0
		limb.Leg1.CF, limb.Leg2.CF = ANG(rad(46) * step, 0, 0), ANG(rad(-46) * step, 0, 0)
		local t = now - (w.Swung or -9)
		if t < 0.6 then -- round and round, both swords out
			limb.Arm1.CF, limb.Arm2.CF = CFrame.identity, CFrame.identity
			return CF(0, 0.4 + 0.3 * sin(t * 20), 0) * ANG(rad(8), 0, 0) * ANG(0, -now * 21 % (math.pi * 2), 0)
		end
		-- running: both swords over his head
		limb.Arm1.CF, limb.Arm2.CF = ANG(0, 0, rad(-62 + 10 * step)), ANG(0, 0, rad(62 + 10 * step))
		return CF(0, 0.3 * math.abs(step), 0) * ANG(rad(-9), 0, 0)
	end })
	if s.State.Wish then hold(s, s.State.Wish) end
end

---------------------------------------------------------------- piloted: out of the lamp, and three wishes
local TINY, HUGE = 0.22, 1.25          -- how big he is in his lamp, and out of it
local THREE = { "Fist", "Anvils", "You" }
local OFFER = { Fist = 0.23, Anvils = 0.52, You = 0.54 } -- how big they hang there
local WIDE, HIGH, FRONT, ASIDE = 4.8, 4.6, 6, 7.8 -- where: apart, up, in front of him, to his right (model units)

function Show.OnSet.Rub(s, v)
	if s.Pilot and v ~= nil then return end -- (they know it sooner)
	if v and v > (s.RubTo or 0) then s.RubAt = s.At end
	s.RubTo = v
end
function Show.On.Offer(s, asleep) s.Sleeps = asleep end

-- the pilot has wished (or he picked one himself): it flies up into the sky
function Show.On.Granted(s, i)
	local a = s.Three and s.Three[i]
	s:Play("Snap", 0.4, function() end)
	s:Sound("GenieWish")
	if not a or not a.CF then return end
	s.Three[i] = false
	local from, size = a.CF, a.Size
	s:Spark(from.Position, 10, GOLD, 2)
	s:Play("Off" .. i, 0.35, function(k)
		a.CF = CF(UP * 30 * k * k) * from * ANG(0, k * 14, 0)
		a.Size = size * (1 + 0.5 * k)
	end, function(st) st:Free(a) end)
end

-- three golden ones leap out of the lamp, land and whirl round
function Show.On.Trio(s, spots, fly)
	local P = s.A.Pilot
	local from = s:Point("Head", 0, 3, -1)
	puff(s, from, 6, 2.4)
	s:Sound("GeniePoof", from)
	local all = P.Whirls * P.Whirl
	s.Trio = (s.Trio or 0) % 2 + 1
	for i, at in ipairs(spots) do
		local a = s:Actor("You", 1.15 / s.Scale)
		if a then
			s.Falling[a] = true
			local dir = V3(at.X - from.X, 0, at.Z - from.Z)
			local face = CFrame.lookAt(Vector3.zero, dir.Magnitude > 0.1 and dir or V3(0, 0, -1))
			local hits = 0
			s:Play("Trio" .. s.Trio .. i, fly + all + 0.25, function(k, st)
				local t = k * (fly + all + 0.25)
				local u = math.min(t / fly, 1)
				a.Size = 1.15 * (0.4 + 0.6 * u)
				if t < fly then
					a.CF = CF(from:Lerp(at, u) + UP * 11 * sin(u * math.pi)) * face * ANG(-u * math.pi * 2, 0, 0)
				elseif t < fly + all then
					local v = t - fly
					a.CF = CF(at + UP * (0.4 + 0.5 * math.abs(sin(v * 9)))) * ANG(rad(9), 0, 0) * ANG(0, -v * 24 % (math.pi * 2), 0)
					local n = math.floor(v / P.Whirl) + 1
					if n > hits then
						hits = n
						st:Ring(at + UP * 1.9, P.Wishes[3].Radius * 1.05, 0.32, GOLD, 3)
						st:Burst(at + UP * 1.5, { GOLD, PALE }, 6, { Speed = 14, Up = 1.8, Size = 0.6, Life = 0.45, Spread = 3 })
						if i == 1 or n == 1 then st:Sound("GenieWhirl", at) end
						st:Shake(0.25, 0.12, at)
					end
				else
					a.Size = 1.15 * math.max(1 - (t - fly - all) / 0.25, 0.03)
				end
			end, function(st)
				st:Free(a)
				st.Falling[a] = nil
				puff(st, at + UP * 2, 5, 2.2)
			end)
		end
	end
end

-- a limb of his, as big as the rest and still where it belongs
local function limb(group, size: number, pose: CFrame)
	local rel = group.Rel
	group.Size = size
	group.CF = CF(rel:VectorToObjectSpace(rel.Position * (size - 1))) * pose
end

local function offer(s, dt, now)
	local f, open = s.Scale, (s.RubTo or 0) >= 1
	s.Open = math.clamp((s.Open or 0) + (open and dt / 0.22 or -dt / 0.12), 0, 1)
	if s.Open <= 0 then
		if s.Three then
			for _, a in ipairs(s.Three) do if a then s:Free(a) end end
			s:Free(s.Cap)
			s.Three, s.Cap = nil, nil
		end
		return
	end
	if not s.Three then
		s.Three = {}
		for i, key in ipairs(THREE) do s.Three[i] = s:Actor(key == "Fist" and "Knuckles" or PROP[key], 1) or false end
		s.Cap, s.Sizes = s:Actor("Nightcap", 1), { 1, 1, 1 }
	end
	local front = s.Groups.Head.World
	local back = 1 + 0.4 * sin(s.Open * math.pi)
	for i, key in ipairs(THREE) do
		local a = s.Three[i]
		local asleep = i == s.Sleeps
		local want = asleep and 0.62 or i == s.Pick and 1.4 or 0.95
		s.Sizes[i] += (want - s.Sizes[i]) * math.min(dt * 16, 1)
		local size = s.Sizes[i] * s.Open * back
		local bob = asleep and 0.15 * sin(now * 1.6) or 0.3 * sin(now * 3 + i)
		local at = front * V3(((i - 2) * WIDE + ASIDE) * f * s.Open, (HIGH - (i == 2 and 0 or 0.9) - (asleep and 1 or 0) + bob) * f, -FRONT * f)
		local turn = front.Rotation
		if a then
			a.Size = math.max(OFFER[key] * f * size, 0.02)
			a.CF = CF(at) * turn * (asleep and ANG(rad(10) * sin(now * 1.6), 0, rad(24)) or ANG(0, i == s.Pick and now * 3 or 0.5 * sin(now * 1.4 + i), rad(6) * sin(now * 2 + i)))
		end
		if asleep and s.Cap then
			s.Cap.Size = math.max(0.62 * f * size, 0.02)
			s.Cap.CF = CF(at) * turn * ANG(0, 0, rad(24)) * CF(0, (key == "You" and 3.6 or 2.5) * f * size, 0)
		end
	end
	if not (s.Sleeps and s.Sleeps > 0) and s.Cap then s.Cap.CF = nil end
end

function Show.OnSet.Wish(s, wish)
	if not PROP[wish] or s.MineIs == wish then return end
	hold(s, wish)
	s:Sound("GenieWish")
	s:Play("Snap", 0.6, function() end)
	local at = s:Point("Genie", 0, 9, -0.3)
	puff(s, at, 6, 1.6)
	s:Spark(at, 8, GOLD, 1.6)
end

---------------------------------------------------------------- the fist
function Show.On.Fist(s, at, warn, hand)
	s.Hand = hand > 0 and 2 or 1
	s:Play("Raise", warn, function() end)
	s:Sound("GenieRise")
	-- (its fingers to the castle: that is where people watch from)
	local turn = ANG(0, math.atan2(at.X - s.Hitbox.Position.X, at.Z - s.Hitbox.Position.Z) + hand * 0.3, 0)
	local a = s:Actor("Fist", FIST / s.Scale)
	if not a then return end
	s.Falling[a] = true
	puff(s, at + UP * SKY, 6, 5)
	s:Play("Fist" .. hand, warn + STAY + 0.28, function(k, st)
		local t = k * (warn + STAY + 0.28)
		if t < warn then
			local u = t / warn
			st:Spot("Fist" .. hand, at, 2 + (st.A.Fist.Radius - 2) * u, SHADE, 0.45)
			a.Size = FIST * (0.55 + 0.45 * math.min(u * 2.2, 1))
			a.CF = CF(at + UP * SKY * (1 - u ^ 2.6)) * turn * ANG(rad(-16) * (1 - u), 0, rad(10) * hand * (1 - u))
		elseif t < warn + STAY then
			st:Spot("Fist" .. hand)
			local u = (t - warn) / STAY
			a.Size = FIST
			a.CF = CF(at - UP * 1.1 * sin(math.min(u * 2.5, 1) * math.pi) + V3(0.35 * sin(t * 90) * (1 - u), 0, 0)) * turn
		else -- it was only smoke
			local u = (t - warn - STAY) / 0.28
			a.Size = FIST * math.max(1 - u, 0.03)
			a.CF = CF(at + UP * 9 * u) * turn * ANG(0, u * 1.6 * hand, 0)
		end
	end, function(st)
		st:Free(a)
		st.Falling[a] = nil
		st:Spot("Fist" .. hand)
		puff(st, at + UP * 9, 7, 4)
	end)
end

function Show.On.Hit(s, at, wide, n)
	s:Sound("GenieFist", at)
	s:Ring(at, wide * 1.35, 0.42, PALE, 3)
	s:Ring(at, wide, 0.3, GOLD, 1.8)
	s:Burst(at + UP, { ROSE, GOLD, EARTH }, 22, { Speed = 15, Up = 2.6, Size = 1.1, Life = 0.8, Spread = wide * 0.6 })
	for i = 0, 5 do s:Dust(at + ANG(0, i * math.pi / 3, 0) * V3(0, 0.8, wide * 0.8), 2, PALE, 3) end
	s:Shake(1, 0.3, at)
	if n > 0 then s:Play("Laugh", 0.6, function() end) end
end

---------------------------------------------------------------- the anvils
function Show.On.Anvil(s, at, fall)
	s.No = (s.No or 0) % 12 + 1
	local name = "Anvil" .. s.No
	s:Play("Snap", 0.3, function() end)
	local a = s:Actor("Anvil", ANVIL / s.Scale)
	if not a then return end
	s.Falling[a] = true
	local yaw = ANG(0, s.No * 2.4, 0)
	local lean = s.No % 2 == 0 and 1 or -1
	puff(s, at + UP * SKY, 3, 2.4)
	s:Play(name, fall + LIE, function(k, st)
		local t = k * (fall + LIE)
		if t < fall then
			local u = t / fall
			st:Spot(name, at, 0.8 + (st.A.Anvils.Radius - 0.8) * u, SHADE, 0.45)
			a.CF = CF(at + UP * SKY * (1 - u ^ 2)) * yaw * ANG(0, 0, rad(26) * lean * (1 - u))
		else -- clang, one hop, and it lies there
			st:Spot(name)
			local u = math.min((t - fall) / 0.34, 1)
			a.CF = CF(at + UP * (1.9 * sin(u * math.pi) - 0.35 * u)) * yaw * ANG(rad(7) * u, 0, rad(-12) * lean * sin(u * math.pi) + rad(6) * lean * u)
		end
	end, function(st)
		st:Free(a)
		st.Falling[a] = nil
		puff(st, at + UP * 2, 3, 2)
	end)
end

function Show.On.Clang(s, at)
	s:Sound("GenieClang", at)
	s:Ring(at, s.A.Anvils.Radius * 1.25, 0.28, GOLD, 1.8)
	s:Spark(at + UP * 1.2, 9, GOLD, 2.2)
	s:Burst(at + UP * 0.8, { EARTH, IRON }, 7, { Speed = 12, Up = 2.4, Size = 0.75, Life = 0.6 })
	s:Dust(at + UP * 0.6, 4, PALE, 2.4)
	s:Shake(0.5, 0.14, at)
end

---------------------------------------------------------------- three of you
function Show.On.You(s, no, from, to, speed, seconds)
	if not s.Two.List[no] then
		s:Sound("GeniePoof", from)
		puff(s, from + UP * 2, 6, 2.4)
		s:Spark(from + UP * 2, 10, GOLD, 2)
		s:Play("Snap", 0.5, function() end)
	end
	s.Two:Go(no, from, to, speed, seconds)
end
function Show.On.Whirl(s, no, at, n)
	local w = s.Two.List[no]
	if w then w.Swung = s.At end
	s:Ring(at + UP * 1.9, s.A.You.Radius * 1.1, 0.3, GOLD, 2.6)
	if n > 0 then
		s:Sound("GenieWhirl", at)
		s:Burst(at + UP * 1.5, { GOLD, PALE }, 5, { Speed = 13, Up = 1.8, Size = 0.5, Life = 0.4, Spread = 3 })
		s:Spark(at + UP * 1.6, 6, GOLD, 2)
	end
end
function Show.On.Poof(s, no, at)
	local was = s.Two:Drop(no)
	if not was then return end
	s:Sound("GeniePoof", at)
	puff(s, was + UP * 2, 6, 2.4)
	s:Burst(was + UP * 2, { GOLD, GOLD2 }, 6, { Speed = 9, Up = 2, Size = 0.5 })
end

function Show.On.Clap(s, m, at)
	s:Play("Clap", 0.5, function() end)
	s.Side = -(s.Side or 1)
	local l, r = s:Actor("Palm", 1), s:Actor("Palm", 1)
	local floor = s:Ground(at.X, at.Z)
	local face = CFrame.lookAt(floor, V3(s.Hitbox.Position.X, floor.Y, s.Hitbox.Position.Z) + V3(0, 0, 1e-3))
	local done = false
	s:Play("Palms", 0.42, function(k, st)
		local u = math.min(k / 0.36, 1)
		local gap = 0.35 + 7 * (1 - u * u)
		if u >= 1 and not done then
			done = true
			st:Sound("GenieClap", at)
			st:Ring(floor, st.A.You.Clap, 0.25, PALE, 1.6)
			st:Spark(floor + UP * 4, 8, GOLD, 2)
			puff(st, floor + UP * 3, 4, 2)
			st:Shake(0.3, 0.1, at)
		end
		local size = st.Scale * (k > 0.8 and math.max((1 - k) / 0.2, 0.03) or 1)
		local up = UP * (0.6 + 2.5 * math.max(k - 0.7, 0))
		if l then l.Size, l.CF = size, face * CF(up) * CF(-gap, 0, 0) * ANG(0, 0, rad(18) * (1 - u)) end
		if r then r.Size, r.CF = size, face * CF(up) * CF(gap, 0, 0) * ANG(0, math.pi, 0) * ANG(0, 0, rad(18) * (1 - u)) end
	end, function(st)
		st:Free(l)
		st:Free(r)
	end)
end

---------------------------------------------------------------- every frame
local function since(s, name, now)
	local p = s.Plays[name]
	return p and math.clamp((now - p.T0) / p.D, 0, 1) or nil
end

function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	s.Two:Step(dt, now)
	-- he hangs over his lamp like a balloon on a string
	local laugh = since(s, "Laugh", now)
	local shake = laugh and sin(now * 34) * (1 - laugh) or 0
	-- (piloted: how far he is out of his lamp; he shoots up a bit too far with every stroke)
	local big = s.RubTo and TINY + (HUGE - TINY) * s.RubTo or 1
	s.Tall = s.Tall or 1
	if s.RubTo or math.abs(s.Tall - 1) > 0.01 then
		s.Grew = ((s.Grew or 0) + (big - s.Tall) * 260 * dt) * math.exp(-14 * dt)
		if big < s.Tall and s.RubTo == 0 then s.Grew = -4.5 end
		s.Tall = math.clamp(s.Tall + s.Grew * math.min(dt, 0.04), TINY * 0.8, HUGE * 1.2)
		if s.RubTo == 0 and s.Tall < TINY then s.Tall, s.Grew = TINY, 0 end
	else
		s.Tall, s.Grew = 1, 0
	end
	local tall = s.Tall
	offer(s, dt, now)
	g.Genie.Size, g.Tail.Size = tall, 0.5 + 0.5 * tall
	g.Genie.CF = CF(0.16 * f * sin(now * 1.3), (0.2 * sin(now * 2.1) + 0.1 * shake) * f, 0) * ANG(rad(4) * sin(now * 2.1 + 1) + rad(laugh and 9 * (1 - laugh) or 0), rad(5) * sin(now * 0.9), rad(3) * sin(now * 1.3))
	g.Tail.CF = ANG(rad(4) * sin(now * 2.1), rad(10) * sin(now * 1.7), rad(6) * sin(now * 1.3 + 0.6))
	limb(g.Face, tall, ANG(rad(laugh and 16 * sin(math.min(laugh * 3, 1) * math.pi / 2) * (1 - laugh) or 3 * sin(now * 1.9)), rad(7) * sin(now * 0.7), rad(3) * sin(now * 1.6)))
	-- the lid dances on what is left in the lamp
	local rattle = sin(now * 1.1) > 0.55 and 1 or 0
	g.Lid.CF = CF(0, (0.05 + 0.05 * sin(now * 31)) * rattle * f, 0) * ANG(rad(4) * rattle * sin(now * 27), 0, rad(4) * rattle * sin(now * 23))

	-- his arms: crossed, or one up and down with the fist, or snapping his fingers, or clapping
	local raise, snap, clap = since(s, "Raise", now), since(s, "Snap", now), since(s, "Clap", now)
	local after = s.Plays["Fist1"] or s.Plays["Fist-1"]
	for i, arm in ipairs(ARMS) do
		local side = arm[3]
		local up, open, wide = 0, 0, 0
		if clap then
			up, open = 88, 1
			wide = clap < 0.3 and 46 - 72 * (clap / 0.3) ^ 2 or -26 -- (the hands meet)
		elseif i == s.Hand and (raise or after) and s.State.Wish == "Fist" then
			open = 1
			up = raise and (raise < 0.75 and 175 or 175 - 118 * ((raise - 0.75) / 0.25)) or 57
		elseif snap and i == 1 then
			up, open = 150 + 14 * sin(snap * math.pi), 1
		elseif (s.RubTo or 0) >= 1 then -- there they are: take your pick
			up, open, wide = 62 + 8 * sin(now * 3 + i), 1, 48
		end
		local p = s["Arm" .. i] or { 0, 0, 0 }
		s["Arm" .. i] = p
		local ease = math.min(dt * (raise and raise > 0.7 and 40 or 16), 1)
		p[1] += (up - p[1]) * ease
		p[2] += (open - p[2]) * ease
		p[3] += (wide - p[3]) * math.min(dt * 40, 1)
		limb(g[arm[1]], tall, ANG(rad(p[1]), 0, 0) * ANG(0, 0, rad(p[3]) * side))
		limb(g[arm[2]], tall, ANG(0, 0, rad(84) * p[2] * side))
	end

	-- the cloth on the lamp
	if s.RubTo and s.RubTo < 1 then
		s.Cloth = s.Cloth or s:Actor("Rag", 1)
		local x = s.Rag or (now - (s.RubAt or 0) < 0.4 and sin(now * 24) or 0)
		if s.Cloth then
			s.Cloth.Size = f
			s.Cloth.CF = CFrame.new(s:Point("Head", 0.2 + x * 1.3, 1.9, 2 - 0.35 * x * x)) * s.Groups.Head.World.Rotation * ANG(rad(-12), rad(-24) * x, rad(-14) * x)
		end
	elseif s.Cloth then
		s:Free(s.Cloth)
		s.Cloth = nil
	end

	-- what the wish is
	local a = s.Mine
	if a and s.RubTo then
		a.CF = nil
	elseif a then
		local k = math.clamp((now - s.MineAt) / 0.3, 0, 1)
		local size = MINE[s.MineIs] * f * k * (1 + 0.5 * sin(k * math.pi))
		a.Size = math.max(size, 0.02)
		a.CF = CF(s:Point("Genie", 0, 8.1, -0.3) + UP * 0.25 * f * sin(now * 2.7)) * ANG(0, now * 1.8, rad(8) * sin(now * 2))
	end
end

function Show.Cleanup(s)
	s:Free(s.Mine)
	s:Free(s.Cloth)
	s:Free(s.Cap)
	for _, a in ipairs(s.Three or {}) do if a then s:Free(a) end end
	for a in pairs(s.Falling) do s:Free(a) end
end

return Show
