-- The Human Cannonball: the fuse burns, the dummy ducks, bang: confetti, and off it flies on two ribbons of smoke, head first, turns over
-- and slams down on its feet, bounces on, lands on its back and puts up a thumb. The next one climbs up out of the cannon.
-- When a player climbed in (attribute ManTilt), there is no dummy in it; the flight of the player is drawn by Controllers.HumanShotFx.
-- From the act (Services.Acts.HumanCannonball): Fire(where it comes down, where it bounces to or false, seconds in the air, studs
--   high, is it a player, seconds to the next shot).
local RideMath = require(game:GetService("ReplicatedStorage").Shared.Util.RideMath)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local SKIN, SKIN2, RED, WHITE, INK, GLASS = hex("ffce3a"), hex("eeb520"), hex("e0453a"), hex("fbf6ea"), hex("2b2a33"), hex("a9e2f7")
local BLUE, GOLD, SMOKE, EARTH, GRASS, SPARK = hex("3466d6"), hex("ffd66b"), hex("f3efe6"), hex("8f6236"), hex("7fae4a"), hex("ff8a2b")
local LIE = rad(40) -- how the barrel lies (TurretModels.HumanCannonball)
local IN = V3(0, -sin(LIE), math.cos(LIE)) -- into it
local SIZE = 1.15 -- of the dummy that flies

local Show = { On = {}, Props = {} }

-- the whole dummy, its middle at 0, looking to -Z
function Show.Props.Dummy(k)
	k:Box(nil, "Chest", 0, 0.1, 0, 1.3, 1.3, 0.8, SKIN)
	k:Box(nil, "Mark", 0, 0.25, -0.42, 0.55, 0.55, 0.06, INK)
	k:Box(nil, "Belt", 0, -0.55, 0, 1.34, 0.24, 0.84, INK)
	k:Box(nil, "Skull", 0, 1.35, 0, 1.15, 1.1, 1.1, SKIN)
	k:Box(nil, "Helmet", 0, 1.72, 0.05, 1.4, 0.65, 1.4, WHITE)
	k:Box(nil, "Stripe", 0, 1.74, 0.05, 0.4, 0.72, 1.46, RED)
	k:Box(nil, "Goggles", 0, 1.35, -0.58, 1.2, 0.42, 0.12, INK)
	k:Mirror(function(s)
		k:Box(nil, "Glass", s * 0.3, 1.35, -0.65, 0.42, 0.28, 0.08, GLASS)
		local a = k:Group(s > 0 and "ArmR" or "ArmL", nil, s * 0.8, 0.6, 0)
		k:Box(a, "Arm", s * 0.88, 0.1, 0, 0.4, 1.1, 0.42, SKIN2)
		k:Box(a, "Glove", s * 0.88, -0.6, 0, 0.55, 0.5, 0.55, RED)
		local l = k:Group(s > 0 and "LegR" or "LegL", nil, s * 0.35, -0.6, 0)
		k:Box(l, "Leg", s * 0.36, -1.15, 0, 0.46, 1.1, 0.5, SKIN2)
		k:Box(l, "Boot", s * 0.36, -1.8, -0.12, 0.56, 0.36, 0.82, RED)
	end)
	k:Group("Cape", nil, 0, 0.7, 0.45)
	k:Box("Cape", "Cape", 0, -0.35, 0.52, 1.25, 2, 0.12, RED)
end

function Show.Setup(s) s.Out, s.Ready = {}, 0 end

local function slam(s, at, r, big)
	s:Sound("DummySlam", at, { Speed = big and 0.9 or 1.15, Volume = big and 1 or 0.7 })
	s:Ring(at, r, 0.36, WHITE, 1.3)
	s:Ring(at, r * 0.7, 0.28, GOLD, 0.8)
	s:Burst(at + V3(0, 0.6, 0), { EARTH, GRASS }, big and 18 or 8, { Speed = big and 24 or 15, Size = big and 1 or 0.6, Up = 1.2, Ground = at.Y })
	s:Dust(at + V3(0, 0.5, 0), big and 9 or 5, SMOKE, big and 2.6 or 1.8)
end

function Show.On.Fire(s, at, on, fly, high, you, every)
	local g = s.Groups
	local mouth = s:Point("Barrel", 0, 5.3, -2.5)
	s:Sound("DummyShot")
	s:Dust(mouth, 11, SMOKE, 2.4)
	s:Burst(mouth, { RED, WHITE, BLUE, GOLD }, 16, { Speed = 24, Size = 0.4, Up = 0.7, Life = 1.1 }) -- confetti
	s:Play("Kick", 0.6, function(k)
		local e = (1 - k) ^ 2 * math.cos(k * 11)
		g.Barrel.CF = CF(IN * (1.1 * e * s.Scale)) * ANG(rad(-7) * e, 0, 0)
		g.Barrel.Size = 1 + 0.07 * math.max(1 - k * 4, 0)
	end)
	s.Ready, s.Next = s.At + 0.55, s.At + every -- (the next one is up by then)
	if you then
		s:Later(fly, function() slam(s, at, s.A.You, true) end)
		return
	end
	local a = s:Actor("Dummy", SIZE)
	if a then
		table.insert(s.Out, { A = a, From = s:Point("Barrel", 0, 5.1, -2.3), At = at, On = on or at, T0 = s.At, T1 = s.At + fly, T2 = s.At + fly + s.A.Hop, High = high, Puff = 0, N = 0 })
	end
end

local GONE = 1.1 -- seconds it lies there
local function flying(s, d, now)
	local a, sc = d.A, s.Scale
	local up = V3(0, 2 * SIZE * sc, 0) -- its middle over its soles
	local g = a.Groups
	if now < d.T1 then
		local k = (now - d.T0) / (d.T1 - d.T0)
		a.CF = RideMath.Pose(d.From, d.At + up, d.High, k)
		-- arms ahead like a hero, then rowing when it sees the ground
		local row = k > 0.6 and now * 26 or nil
		g.ArmL.CF, g.ArmR.CF = ANG(row and row or rad(172), 0, 0), ANG(row and row + 2 or rad(172), 0, 0)
		g.LegL.CF, g.LegR.CF = ANG(rad(18) * sin(now * 22), 0, 0), ANG(rad(-18) * sin(now * 22), 0, 0)
		g.Cape.CF = ANG(rad(-24 - 14 * sin(now * 30)), 0, 0)
		if now >= d.Puff then
			d.Puff = now + 0.045
			d.N += 1
			s:Cube(a.CF * CF((d.N % 2 == 0 and 0.45 or -0.45) * sc, -1.8 * sc, 0), 0.75 * sc, d.N % 2 == 0 and RED or WHITE, 0.55)
		end
	elseif now < d.T2 then
		if not d.Down then
			d.Down = true
			slam(s, d.At, s.A.Slam, true)
		end
		local k = (now - d.T1) / (d.T2 - d.T1)
		local way = V3(d.On.X - d.At.X, 0, d.On.Z - d.At.Z)
		local pos = d.At:Lerp(d.On, k) + up * (1 - 0.7 * k) + V3(0, 16 * k * (1 - k), 0)
		local face = way.Magnitude > 0.3 and CFrame.lookAt(pos, pos - way) or CF(pos)
		d.Rest = face
		a.CF = face * ANG(rad(450 * k), 0, 0) -- heels over head, onto its back
		g.ArmL.CF, g.ArmR.CF = ANG(0, 0, rad(-120)), ANG(0, 0, rad(120))
		g.LegL.CF, g.LegR.CF = ANG(rad(40), 0, 0), ANG(rad(-30), 0, 0)
	else
		if not d.Flat then
			d.Flat = true
			slam(s, d.On, s.A.Bump, false)
		end
		local k = (now - d.T2) / GONE
		if k >= 1 then
			s:Burst(a.CF.Position, { SKIN, RED, WHITE }, 6, { Speed = 10, Size = 0.45, Life = 0.6 })
			return true
		end
		local lie = CF(d.On + V3(0, 0.55 * SIZE * sc, 0)) * (d.Rest or CF()).Rotation
		a.CF = lie * ANG(rad(90), 0, 0)
		-- flat on its back, and up goes the thumb
		local e = math.clamp((k - 0.15) / 0.2, 0, 1)
		g.ArmR.CF = ANG(rad(92) * e, 0, rad(70) * (1 - e))
		g.ArmL.CF = ANG(0, 0, rad(-70))
		g.LegL.CF, g.LegR.CF = ANG(0, 0, rad(-14)), ANG(0, 0, rad(14))
		g.Cape.CF = CFrame.identity
	end
	a.Size = SIZE * sc
	return false
end

function Show.Step(s, dt, now)
	local g, sc = s.Groups, s.Scale
	-- the one in the barrel: climbs up, looks about, ducks when the fuse is nearly out
	local manned = s.Model:GetAttribute("ManTilt") ~= nil
	local k = math.clamp((now - s.Ready) / 0.4, 0, 1)
	if manned or k <= 0 then g.Dummy.Size = 0 else
		local left = (s.Next or now + 9) - now
		local duck = left > 0 and left < 0.35 and 0.75 or 0
		s.Duck = (s.Duck or 0) + (duck - (s.Duck or 0)) * math.min(dt * 14, 1)
		local deep = (1 - k) * (1 - k) * 2.6 + s.Duck
		g.Dummy.Size = 1
		g.Dummy.CF = CF(IN * (deep * sc)) * ANG(0, 0, 0) * ANG(rad(3) * sin(now * 2.1), rad(16) * sin(now * 0.9), 0)
		local wave = sin(now * 0.7) > 0.6 and s.Duck < 0.1
		g.ArmR.CF = wave and ANG(rad(120 + 18 * sin(now * 14)), 0, rad(18)) or ANG(rad(4) * sin(now * 3), 0, 0)
		g.ArmL.CF = ANG(rad(4) * sin(now * 3 + 1), 0, 0)
	end
	g.Fuse.CF = ANG(rad(8) * sin(now * 23), 0, rad(10) * sin(now * 31))
	if s.Next and now < s.Next + 0.1 and now >= (s.Fizz or 0) then
		s.Fizz = now + 0.12
		s:Cube(s:Point("Fuse", 0, 2.72, 1.92), 0.26 * sc, SPARK, 0.25)
	end
	for i = #s.Out, 1, -1 do
		local d = s.Out[i]
		if flying(s, d, now) then
			s:Free(d.A)
			table.remove(s.Out, i)
		end
	end
end

return Show
