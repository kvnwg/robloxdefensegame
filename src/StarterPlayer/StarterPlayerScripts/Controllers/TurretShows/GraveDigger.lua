-- Grave Digger: whoever comes near: he takes the shovel back, it grows as long as the lane is wide, and round it comes, CLANG, a
-- white swoosh behind it. The others get a gravestone: scooped up, over his head and gone, and it stands crooked in the lane where
-- it came down. The more have died, the higher the hand reaches out of the grave; at ten the earth opens where the last one
-- fell and somebody made of bones climbs out, shakes off the dirt and goes for the monsters.
-- From the act (Services.Acts.GraveDigger): Swing, Whack, Fling, Smash, Rise, Dead, Claw, Rest; state Count (listed there).
-- Piloted he walks about in the lane himself, waddling, and swings the shovel once round, off his feet: Leap, Whirl, Grave, Sunk; state Walk. The pilot's own
-- client moves him itself (s.Man.Own, TurretPilots.GraveDigger).
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local Walkers = require(script.Parent.Parent.TurretFx.Walkers)
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local UP = Vector3.yAxis

local EARTH = { Color3.fromHex("8a5a38"), Color3.fromHex("6b4429"), Color3.fromHex("a8744a") }
local STONE = { Color3.fromHex("aab3c0"), Color3.fromHex("bcc4d0") }
local BONE, GHOST, WHITE = Color3.fromHex("f4f0dc"), Color3.fromHex("6dffa6"), Color3.fromHex("ffffff")

-- the model's own measures (TurretModels.GraveDigger): the shovel's length, where his right hand is on it, his arms
local LONG, HAND = 3.83, 0.62
local ARM = { ArmR = 1.03, ArmL = 1.83 }
local BIG, SCOOP = 2.1, 1.3    -- how big the shovel gets for a swing, and for a scoop
local SWEEP, BACK = 0.3, 0.4   -- seconds the shovel goes on after the hit; seconds back to rest
local TOMB = 1.35              -- how big a flying gravestone is drawn
local GRAVE = 0.85             -- and one that marks a grave you can dig up
local STANDS = 2.2             -- seconds it stands in the lane
local DEAD = 1.5               -- how big the dead are, x the size they had

local Show = { On = {}, Props = {} }

function Show.Props.Tomb(k)
	k:Box(nil, "Tomb", 0, 0, 0, 1.5, 1.9, 0.5, STONE)
	k:Disc(nil, "Tomb", 0, 0.95, 0, 1.5, 0.5, STONE, { axis = "Z" })
	k:Box(nil, "TombMark", 0, 0.75, -0.26, 0.86, 0.22, 0.08, k.C.Ink)
	k:Box(nil, "TombMark", 0, 0.45, -0.26, 0.22, 1.2, 0.08, k.C.Ink)
	k:Box(nil, "TombMoss", -0.4, -0.72, 0, 0.8, 0.5, 0.6, k.C.Moss)
end
function Show.Props.Mound(k) -- the earth that opened
	k:Box(nil, "Mound", 0, 0.12, 0, 2.5, 0.3, 1.9, EARTH)
	k:Mirror(function(s) k:Box(nil, "Mound", s * 1.15, 0.3, 0.2, 0.8, 0.55, 1.5, EARTH, { ry = s * 14, rz = s * -12 }) end)
	k:Box(nil, "Mound", 0.2, 0.3, 1, 1.5, 0.5, 0.7, EARTH, { ry = 8 })
	k:Box(nil, "MoundLight", 0, 0.3, 0, 1.6, 0.06, 1.1, GHOST, { glow = true })
end
function Show.Props.Bones(k) -- 3.4 studs tall, feet at 0
	k:Mirror(function(s)
		local g = k:Group(s > 0 and "LegR" or "LegL", nil, s * 0.32, 1.1, 0)
		k:Box(g, "Bone", s * 0.32, 0.6, 0, 0.24, 1.1, 0.24, BONE)
		k:Box(g, "Bone", s * 0.32, 0.12, -0.14, 0.34, 0.22, 0.6, BONE)
	end)
	k:Group("Torso", nil, 0, 1.1, 0)
	k:Box("Torso", "Bone", 0, 1.15, 0, 0.9, 0.24, 0.4, BONE)
	k:Box("Torso", "Bone", 0, 1.6, 0.06, 0.2, 0.9, 0.2, BONE)
	k:Box("Torso", "Soul", 0, 1.72, -0.06, 0.5, 0.5, 0.56, GHOST, { glow = true })
	for i = 0, 1 do k:Box("Torso", "Bone", 0, 1.55 + i * 0.36, -0.04, 1.02 + i * 0.16, 0.2, 0.54, BONE) end
	k:Mirror(function(s)
		local g = k:Group(s > 0 and "ArmR" or "ArmL", "Torso", s * 0.72, 1.96, 0)
		k:Box(g, "Bone", s * 0.74, 1.4, 0, 0.2, 1.1, 0.2, BONE)
		k:Box(g, "Bone", s * 0.74, 0.8, -0.06, 0.34, 0.3, 0.34, BONE)
	end)
	k:Group("Skull", "Torso", 0, 2.2, 0)
	k:Box("Skull", "Bone", 0, 2.85, 0, 1.4, 0.95, 1.2, BONE)
	k:Box("Skull", "Bone", 0, 2.32, -0.1, 0.9, 0.26, 0.86, BONE)
	k:Mirror(function(s)
		k:Box("Skull", "Bone", s * 0.92, 2.95, 0.05, 0.5, 0.26, 0.22, BONE, { rz = s * 14 })
		k:Box("Skull", "Socket", s * 0.34, 2.82, -0.6, 0.42, 0.44, 0.08, k.C.Ink)
		k:Box("Skull", "Eye", s * 0.34, 2.8, -0.65, 0.2, 0.2, 0.08, GHOST, { glow = true })
	end)
end

---------------------------------------------------------------- the shovel
-- w = { Aim, From (time), W (windup), Near (a swing, else a scoop), Hit (time it came down on them) }
function Show.On.Swing(s, aim, windup)
	local at = s.Hitbox.Position
	local near = V3(aim.X - at.X, 0, aim.Z - at.Z).Magnitude < s.A.Swing
	s.Work = { Aim = aim, From = s.At, W = windup, Near = near }
	if near then
		s:Later(windup * 0.5, function() s:Sound("DigSwing") end)
	else
		s:Later(windup * 0.35, function()
			s:Sound("DigScoop")
			local p = s:Point("Shovel", 1.6, 4.3, -1.1)
			s:Burst(p, EARTH, 6, { Speed = 9, Up = 2.4, Size = 0.5, Life = 0.6 })
		end)
	end
end

function Show.On.Whack(s, aim, n)
	local w = s.Work
	if w then w.Near, w.Hit = true, s.At end
	s:Sound("DigWhack", aim)
	s:Shake(0.9, 0.3)
	local at, f = s.Hitbox.Position, V3(aim.X, 0, aim.Z)
	f = f - V3(at.X, 0, at.Z)
	f = f.Magnitude > 0.1 and f.Unit or V3(0, 0, -1)
	local side = V3(-f.Z, 0, f.X)
	-- earth all along the way it comes, one after another
	for i = 1, 7 do
		s:Later((i - 1) * SWEEP / 9, function()
			local a = rad(52 - (i - 1) * 21)
			local p = at + (f * cos(a) + side * sin(a)) * s.A.Swing * 0.74
			local g = s:Ground(p.X, p.Z)
			s:Burst(g + UP * 0.6, EARTH, 5, { Speed = 13, Up = 2.8, Size = 0.7, Life = 0.65 })
			s:Dust(g + UP * 0.8, 3, EARTH[3], 2.4)
			if i == 4 then s:Ring(g, 9, 0.35, WHITE, 1.6) end
		end)
	end
	if n > 0 then
		local g = s:Ground(aim.X, aim.Z)
		s:Spark(g + UP * 3, 8, WHITE, 2.4)
	end
end

local function crooked(no) return ANG(rad(-10 + no * 7 % 17), rad(no * 53 % 70 - 35), rad(no * 11 % 34 - 17)) end

function Show.On.Fling(s, from, to, air)
	local w = s.Work
	if w then w.Near, w.Hit = false, s.At end
	s:Sound("DigFling")
	s:Shake(0.25, 0.12)
	s.Nth = (s.Nth or 0) + 1
	local start = s:Point("Head", -0.35, 7.4, -1.6)
	local d = to - start
	local turn = CFrame.lookAt(Vector3.zero, V3(d.X, 0, d.Z).Magnitude > 0.1 and V3(d.X, 0, d.Z) or V3(0, 0, -1))
	local high = 5 + 0.13 * d.Magnitude
	local a = s:Actor("Tomb", TOMB)
	if not a then return end
	s:Play("Fly" .. s.Nth, air, function(k)
		local p = start:Lerp(to + UP * 1.2 * TOMB * s.Scale, k) + UP * 4 * high * k * (1 - k)
		a.CF = CF(p) * turn * ANG(rad(-360 * 2 * k), 0, rad(14 * sin(k * 9)))
		if s.At > (a.Trail or 0) then
			a.Trail = s.At + 0.05
			s:Cube(p, 0.45, EARTH[1 + s.Nth % 3], 0.5, { G = 40 })
		end
	end, function()
		-- it stands there for a while, then the earth takes it back
		local no, stand = s.Nth, crooked(s.Nth) * CFrame.identity
		local h = 0.62 * TOMB * s.Scale
		s:Play("Stand" .. no, STANDS, function(k)
			local down = math.max((k - 0.8) / 0.2, 0) ^ 2 * 3.2 * TOMB * s.Scale
			local jolt = math.max(1 - k * 9, 0)
			a.CF = CF(to + UP * (h - down)) * turn * stand * ANG(rad(16) * jolt * sin(k * 70), 0, 0)
		end, function() s:Free(a) end)
	end)
end

function Show.On.Smash(s, at, n)
	s:Sound("DigSmash", at)
	s:Shake(0.7, 0.25, at)
	s:Ring(at, s.A.Blast * 1.15, 0.32, STONE[2], 2)
	s:Burst(at + UP * 0.6, EARTH, 14, { Speed = 15, Up = 2.9, Size = 0.8, Life = 0.75 })
	s:Burst(at + UP, STONE, 4, { Speed = 10, Up = 2, Size = 0.5, Life = 0.6 })
	s:Dust(at + UP * 0.8, 7, EARTH[3], 3.4)
end

-- the shovel's place in the world: its hand end by his chest, along d, flat (1) or on edge (0); big = its size
local function hold(s, chest, d, flat, big)
	local side = d:Cross(math.abs(d.Y) > 0.97 and Vector3.zAxis or UP).Unit
	local up = side:Cross(d)
	local x = up * cos(rad(90 * flat)) + side * sin(rad(90 * flat))
	local at = chest + d * LONG * (HAND - 0.12) * big * s.Scale
	s.Groups.Shovel.Size = big
	s:Put("Shovel", CFrame.fromMatrix(at, x, d))
	for name, long in pairs(ARM) do
		local from = s:Home(name).Position
		s:Reach(name, from, chest + d * (name == "ArmR" and 1.5 or 0.35) * s.Scale, long)
	end
end
local function free(s)
	if not s.Hold then return end
	s.Hold = false
	s.Groups.Shovel.Size = 1
	s:Put("Shovel")
	for name in pairs(ARM) do
		s:Put(name)
		s.Groups[name].Long = nil
	end
	s:Rope("Swoosh")
end

local function smooth(k) k = math.clamp(k, 0, 1) return k * k * (3 - 2 * k) end

local function work(s, now)
	local w = s.Work
	if not w then return end
	local t = now - w.From
	local after = w.Hit and now - w.Hit
	if after and after > SWEEP + BACK or not after and t > w.W + 0.5 then
		s.Work = nil
		free(s)
		return
	end
	s.Hold = true
	local g = s.Groups
	local chest = s:Point("Head", -0.35, 3, -1.15)
	local to = w.Aim - chest
	local f = V3(to.X, 0, to.Z)
	f = f.Magnitude > 0.1 and f.Unit or V3(0, 0, -1)
	local side = V3(-f.Z, 0, f.X) -- (his right)
	local function dir(a, p) return ((f * cos(rad(a)) + side * sin(rad(a))) * cos(rad(p)) + UP * sin(rad(p))).Unit end
	local turn, lean, tilt = 0, 0, 0
	if w.Near then
		local down = -math.clamp(math.deg(math.atan2(-to.Y, s.A.Swing * 0.8)), 6, 42)
		local function angle(u) -- where the shovel points; u = 0 when it comes down on them
			if u < 0 then return 8 + 100 * (1 - (1 + u / 0.14) ^ 2) end
			return 8 - 112 * (1 - (1 - math.min(u / SWEEP, 1)) ^ 2)
		end
		local a, big, p
		if not after and t < w.W - 0.14 then
			local k = smooth(t / (w.W - 0.14))
			a, big, p = 40 + 68 * k, 1 + (BIG - 1) * k, 30 * (1 - k) + down * 0.4 * k
		else
			local u = after or t - w.W
			a, big, p = angle(u), BIG, down
			if after and after > SWEEP then
				local k = smooth((after - SWEEP) / BACK)
				a, big, p = a + 130 * k, BIG + (1 - BIG) * k, down + (50 - down) * k
			end
			-- the swoosh: a white tail along the way the blade came
			if u < SWEEP * 1.25 then
				local points = {}
				for i = 0, 7 do
					local b = angle(math.max(u - 0.012 * i - 0.004 * i * i, -0.14))
					points[8 - i] = chest + dir(b, down) * LONG * 1.18 * BIG * s.Scale * (1 - 0.0016 * math.abs(b - a))
				end
				s:Rope("Swoosh", points, 0.2 * s.Scale, 1.9 * s.Scale * (1 - math.max(u, 0) / (SWEEP * 1.25)) + 0.05, WHITE)
			else
				s:Rope("Swoosh")
			end
		end
		hold(s, chest, dir(a, p), 0, big)
		turn, lean = a * 0.5, -10
	else
		-- into the earth beside him, and over his head
		local k = smooth(t / (w.W * 0.75))
		local a, p, big, flat = 40, 40 - 92 * k, 1 + (SCOOP - 1) * k, k
		lean = -20 * k
		if after or t > w.W then
			local u = math.min((after or t - w.W) / 0.2, 1)
			local o = 1 - (1 - u) ^ 2
			a, p, flat, big = 40 - 40 * o, -52 + 150 * o, 1, SCOOP
			lean = -20 + 34 * o
			if after and after > SWEEP then
				local b = smooth((after - SWEEP) / BACK)
				p, a, flat, big, lean = 98 - 50 * b, 40 * b, 1 - b, SCOOP + (1 - SCOOP) * b, 14 * (1 - b)
			end
		end
		hold(s, chest, dir(a, p), flat, big)
		turn = a * 0.3
		s:Rope("Swoosh")
	end
	g.Bust.CF = ANG(rad(lean), rad(-turn * 0.6), rad(tilt))
end

---------------------------------------------------------------- piloted: he walks about
-- s.Man = { X, Z, VX, VZ, At, Yaw, Way (studs walked), Leap = { From, To (nil: home), T0, D }, Spin (when it began), Own }
local function man(s)
	if not s.Man then
		local home = s:Home("Head")
		s.Man = { X = home.X, Z = home.Z, VX = 0, VZ = 0, At = home.Position, Yaw = math.atan2(-home.LookVector.X, -home.LookVector.Z), Way = 0 }
	end
	return s.Man
end

-- off he jumps, to `to` or home; own: this client moves him from now on
function Show.Leap(s, to, secs, own)
	if not to and not s.Man then return end
	local M = man(s)
	M.Leap, M.Spin = { From = M.At, To = to, T0 = s.At, D = secs }, nil
	M.Own = own
	s.Work = nil
	free(s)
	s:Sound("DigSwing", M.At)
	s:Dust(M.At + UP * 0.5, 4, EARTH[3], 2)
end
function Show.On.Leap(s, to, secs) Show.Leap(s, to, secs) end

function Show.On.Whirl(s, at, n)
	local M = man(s)
	local P = s.A.Pilot
	M.Spin, M.Turn = s.At, M.Yaw
	s:Sound("DigSwing", at)
	s:Later(P.Wind, function()
		local here = s.Man and s.Man.At or at
		local r = P.Radius
		s:Sound(n > 0 and "DigWhack" or "DigScoop", here)
		s:Shake(0.3 + 0.5 * math.min(n / P.Full, 1), 0.25, here)
		s:Ring(here, r * 1.1, 0.3, WHITE, 1.8)
		for i = 1, 8 do
			s:Later((i - 1) * 0.022, function()
				local a = rad(45 * i)
				local g = s:Ground(here.X + cos(a) * r * 0.8, here.Z + sin(a) * r * 0.8)
				s:Burst(g + UP * 0.6, EARTH, n > 0 and 4 or 2, { Speed = 12, Up = 2.6, Size = 0.65, Life = 0.6 })
				if i % 2 == 0 then s:Dust(g + UP * 0.8, 2, EARTH[3], 2.4) end
			end)
		end
		if n > 0 then s:Spark(here + UP * 4, 8, WHITE, 2.4) end
	end)
end

local function sunk(s, no, dug)
	local grave = s.Stones[no]
	if not grave then return end
	if dug then
		s:Sound("DigSmash", grave.At)
		s:Burst(grave.At + UP * 1.5, STONE, 9, { Speed = 17, Up = 3, Size = 0.7, Life = 0.7 })
		s:Ring(grave.At, 7, 0.3, GHOST, 1.4)
	end
	grave.Gone = dug and s.At or s.At + 0.5
end

-- a grave: the stone shoots up out of the earth, and green light comes from under it once it can be dug up
function Show.On.Grave(s, no, at, size, instead)
	if instead then sunk(s, instead) end
	local a = s:Actor("Tomb", GRAVE)
	if not a then return end
	s.Stones[no] = { A = a, At = at, T0 = s.At, Size = size, Turn = crooked(no) }
	s:Sound("DigScoop", at)
	s:Burst(at + UP * 0.6, EARTH, 10, { Speed = 13, Up = 3, Size = 0.7, Life = 0.7 })
	s:Dust(at + UP * 0.7, 3, EARTH[3], 2.4)
end
function Show.On.Sunk(s, no)
	if no then return sunk(s, no) end
	for each in pairs(s.Stones) do sunk(s, each) end
end

local function stones(s, now)
	for no, grave in pairs(s.Stones) do
		local t = now - grave.T0
		if grave.Gone and now >= grave.Gone then
			s:Free(grave.A)
			s:Spot("Grave" .. no)
			s:Beam("Grave" .. no)
			s.Stones[no] = nil
		else
			local up = math.min(t / 0.22, 1)
			up = 1 + 2.7 * (up - 1) ^ 3 + 1.7 * (up - 1) ^ 2 -- (a little too far, and back)
			if grave.Gone then up *= (grave.Gone - now) / 0.5 end
			local ripe = math.clamp((t - s.A.Pilot.Ripe) / 0.3, 0, 1)
			local h = 0.62 * GRAVE * s.Scale
			-- (ripe: something knocks from below)
			local knock = ripe > 0 and math.max(sin(now * 9 + no), 0) ^ 8 or 0
			grave.A.CF = CF(grave.At + UP * (h - (1 - up) * 3 * GRAVE * s.Scale + 0.35 * knock)) * grave.Turn * ANG(0, 0, rad(7) * knock)
			if ripe > 0 then
				local r = (2.6 + 0.25 * sin(now * 5 + no)) * ripe
				s:Spot("Grave" .. no, grave.At, r, GHOST, 0.35)
				s:Beam("Grave" .. no, grave.At, grave.At + UP * 12 * ripe, 2.4 * ripe, 0.4, GHOST, 0.6)
			end
		end
	end
end

local function walk(s, dt, now)
	local M, P, f = s.Man, s.A.Pilot, s.Scale
	local L = M.Leap
	if L then
		local home = s:Home("Head")
		local to = L.To or home.Position
		local k = math.min((now - L.T0) / L.D, 1)
		local flat = V3(to.X - L.From.X, 0, to.Z - L.From.Z)
		local high = 5 + math.max(to.Y - L.From.Y, 0) * 0.2
		M.At = L.From:Lerp(to, k) + UP * 4 * high * k * (1 - k)
		if flat.Magnitude > 1 then M.Yaw = math.atan2(-flat.X, -flat.Z) end
		if not L.To and k > 0.6 then M.Yaw = math.atan2(-home.LookVector.X, -home.LookVector.Z) end
		s:Put("Head", CF(M.At) * ANG(0, M.Yaw, 0) * ANG(rad(-22) * sin(k * math.pi), 0, 0))
		if k >= 1 then
			M.Leap, M.X, M.Z, M.VX, M.VZ = nil, to.X, to.Z, 0, 0
			s:Sound("DigScoop", to)
			s:Shake(0.6, 0.25, to)
			s:Dust(to + UP * 0.6, 7, EARTH[3], 3)
			if L.To then
				s:Ring(to, 7, 0.3, WHITE, 1.4)
				s:Burst(to + UP * 0.5, EARTH, 8, { Speed = 13, Up = 2.4, Size = 0.6, Life = 0.6 })
			else
				s.Man = nil
				s:Put("Head")
			end
		end
		return
	end
	local go
	if M.Own then
		go = math.sqrt(M.VX * M.VX + M.VZ * M.VZ)
	else -- (where the server says he is)
		local to = s.State.Walk
		if typeof(to) == "Vector3" then
			M.VX, M.VZ = PilotMoves.Follow(M, to.X, to.Z, dt, P.Speed * 1.4, 5)
		end
		M.At = s:Ground(M.X, M.Z)
		go = math.sqrt(M.VX * M.VX + M.VZ * M.VZ)
	end
	M.Way += go * dt
	local much = math.min(go / P.Speed, 1)
	M.Much = (M.Much or 0) + (much - (M.Much or 0)) * (1 - math.exp(-10 * dt))
	if go > 2 then
		local want = math.atan2(-M.VX, -M.VZ)
		local off = (want - M.Yaw + math.pi) % (2 * math.pi) - math.pi
		M.Yaw += off * (1 - math.exp(-12 * dt))
	end
	-- he waddles: from one boot to the other
	local step = M.Way * 0.42
	local yaw, bob, roll = M.Yaw, 0.75 * math.abs(sin(step)) * M.Much, rad(11) * sin(step) * M.Much
	local spin = M.Spin and now - M.Spin
	if spin and spin > P.Wind + P.Spin + 0.18 then M.Spin, spin = nil, nil free(s) end
	local u = 0
	if spin then -- a step back, and round with everything he has
		u = (spin - P.Wind) / P.Spin
		local a = u < 0 and -50 * smooth(spin / P.Wind) or u < 1 and -50 + 410 * (1 - (1 - u) ^ 1.8) or 360
		yaw += -rad(a)
		bob = u > 0 and u < 1 and 1.1 * sin(u * math.pi) or 0
		roll = 0
	end
	local cf = CF(M.At + UP * bob * f * 0.6) * ANG(0, yaw, 0) * ANG(rad(-9) * M.Much, 0, roll)
	s:Put("Head", cf)
	if spin then
		s.Hold = true
		s.Groups.Head.World = cf -- (the arms are there in this frame already)
		local chest = cf * V3(0, 2.28 * f, -1.2 * f)
		local big = 1 + (P.Radius / (LONG * 1.18 * f) - 1) * smooth(spin / P.Wind) * (u > 1 and math.max(1 - (u - 1) * 2, 0) or 1)
		local d = (cf.LookVector * V3(1, 0, 1)).Unit
		d = (d - UP * 0.24).Unit
		hold(s, chest, d, 0, big)
		if u > 0 and u < 1 then
			local points = {}
			for i = 0, 9 do
				points[10 - i] = CF(chest) * ANG(0, rad(i * 21 * math.min(u * 2.2, 1)), 0) * (d * P.Radius * 0.98)
			end
			s:Rope("Swoosh", points, 0.15 * f, 2.1 * f * (1 - u ^ 3) + 0.05, WHITE)
		else s:Rope("Swoosh") end
	end
	s.Groups.Bust.CF = ANG(rad(-7) * M.Much, rad(9) * sin(step) * M.Much, 0)
end

---------------------------------------------------------------- the dead
local function limbs(a, legL, legR, armL, armR)
	local g = a.Groups
	g.LegL.CF, g.LegR.CF = ANG(rad(legL), 0, 0), ANG(rad(legR), 0, 0)
	g.ArmL.CF, g.ArmR.CF = ANG(rad(armL), 0, 0), ANG(rad(armR), 0, 0)
end

local function pose(s, w, a, now)
	a.Size = DEAD * (s.Sizes[w.No] or 1)
	s:Spot("Soul" .. w.No, w.At, 1.5 * a.Size, GHOST, 0.55, 1.1 * a.Size) -- (ours: a green ring under it)
	s.Souls[w.No] = now
	local g = a.Groups
	if w.Moving then -- arms out, a stiff-legged run
		local step = w.Way * 1.05 / a.Size
		limbs(a, 48 * sin(step), -48 * sin(step), 84 + 10 * sin(step * 2), 84 - 10 * sin(step * 2))
		g.Torso.CF = ANG(rad(-8), rad(7) * sin(step), rad(6) * sin(step))
		g.Skull.CF = ANG(rad(8), 0, rad(-13) * sin(step))
		return CF(0, 0.2 * math.abs(cos(step)) * a.Size, 0)
	end
	if not w.There then -- (looking for the next)
		limbs(a, 0, 0, 12, 12)
		g.Torso.CF = CFrame.identity
		g.Skull.CF = ANG(0, rad(50) * sin(now * 4 + w.No), 0)
		return nil
	end
	-- claws, left and right in turn
	local beat = (now - w.Since) / s.A.Dead.Hit
	local k = beat % 1
	local hit = k < 0.45 and sin(k / 0.45 * math.pi) or 0
	local left = math.floor(beat) % 2 == 0
	limbs(a, -10, 10, left and 150 - 115 * hit or 60, left and 60 or 150 - 115 * hit)
	g.Torso.CF = ANG(rad(-14) * hit, rad(left and -24 or 24) * hit, 0)
	g.Skull.CF = ANG(rad(-14) * hit, 0, 0)
	return CF(0, 0, -0.35 * hit * a.Size)
end

function Show.Setup(s)
	s.Sizes, s.Souls, s.Stones = {}, {}, {}
	s.Dead = Walkers.New(s, "Bones", { Size = DEAD, Reach = s.A.Dead.Reach, Pose = function(w, a, now) return pose(s, w, a, now) end })
end

local function rests(s, no, at: Vector3?)
	at = s.Dead:Drop(no) or at
	s.Sizes[no] = nil
	if not at then return end
	s:Sound("DigRest", at)
	s:Burst(at + UP * 1.6, { BONE }, 9, { Speed = 7, Up = 1.8, Size = 0.5, Life = 1, Ground = at.Y })
	s:Dust(at + UP * 1.6, 4, GHOST, 2)
end

function Show.On.Rise(s, no, at, seconds, size, grave, lies)
	if grave then sunk(s, grave, true) end
	if lies then rests(s, lies) end
	s.Sizes[no] = size
	s:Sound("DigRise", at)
	s:Shake(0.6, 0.5, at)
	s:Dust(at + UP * 0.5, 6, EARTH[3], 2.6)
	s:Play("Jubel", 0.9, function() end)
	local mound, a = s:Actor("Mound", 1.15 / s.Scale * size), s:Actor("Bones", 1)
	local face = CFrame.lookAt(Vector3.zero, V3(at.X, 0, at.Z) - V3(s.Hitbox.Position.X, 0, s.Hitbox.Position.Z) + V3(0, 0, -0.01))
	local big = DEAD * size
	local tall = (s.Man and s.Man.Own and 9 or 24) * size -- a shaft of green light, so everybody sees who comes (its pilot looks down on it)
	s:Play("Rise" .. no, seconds, function(k)
		if mound then
			mound.CF = CF(at - UP * 0.7 * math.max(1 - k * 8, 0)) * face
		end
		if a then
			-- first a hand, then all of it, in three heaves; out with a hop
			local heave = math.min(k / 0.82, 1)
			heave = (math.floor(heave * 3) + smooth(heave * 3 % 1 * 1.6)) / 3
			heave = math.min(heave, 1)
			local up = (heave - 1) * 3.3 * big + (k > 0.82 and sin((k - 0.82) / 0.18 * math.pi) * 0.9 or 0)
			a.Size = big
			a.CF = CF(at + UP * up) * face * ANG(0, 0, rad(7) * sin(k * 34) * (1 - k))
			limbs(a, 20 * sin(k * 30), -20 * sin(k * 30), 175 - 90 * k, 175 - 90 * math.max(k - 0.2, 0))
			a.Groups.Skull.CF = ANG(rad(24 - 24 * k), rad(18) * sin(k * 26), 0)
		end
		local open = math.min(k * 6, 1) * math.min((1 - k) * 4, 1)
		s:Beam("Shaft" .. no, at, at + UP * tall * (0.5 + 0.5 * open), 3.6 * size * open + 0.05, 5.5 * size * open + 0.05, GHOST, 0.45)
		s:Spot("Shaft" .. no, at, 3.4 * size * open + 0.05, GHOST, 0.4)
		if s.At > (s.Crumb or 0) then
			s.Crumb = s.At + 0.12
			s:Burst(at + UP * 0.6, EARTH, 3, { Speed = 9, Up = 3, Size = 0.5, Life = 0.6 })
			s:Spark(at + UP * 1.5, 2, GHOST, 1.8)
		end
	end, function()
		s:Free(a)
		s:Beam("Shaft" .. no)
		s:Spot("Shaft" .. no)
		s:Ring(at, 5 * size, 0.35, GHOST, 1)
		s:Play("Mound" .. no, 1.6, function(k)
			if mound then mound.CF = CF(at - UP * 0.9 * k * k * size) * face end
		end, function() s:Free(mound) end)
	end)
end
function Show.On.Dead(s, no, from, to, speed, seconds)
	s.Dead:Go(no, from, to, speed, seconds)
end
function Show.On.Claw(s, no, m)
	local root = m and m.Parent and m.PrimaryPart
	if not root then return end
	s:Sound("DigClaw", root.Position)
	s:Spark(root.Position + UP * 0.6, 3, GHOST, 1.4)
	s:Burst(root.Position, { WHITE, GHOST }, 2, { Speed = 8, Up = 1.6, Size = 0.3, Life = 0.35 })
end
function Show.On.Rest(s, no, at) rests(s, no, at) end

---------------------------------------------------------------- every frame
function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	s.Dead:Step(dt, now)
	for no, t in pairs(s.Souls) do
		if now - t > 0.2 then -- (that one is gone)
			s.Souls[no] = nil
			s:Spot("Soul" .. no)
		end
	end
	stones(s, now)
	if not s.Man and typeof(s.State.Walk) == "Vector3" then -- (came to see it later: he is out there already)
		local to = s.State.Walk
		local M = man(s)
		M.X, M.Z, M.At = to.X, to.Z, to
	end
	if s.Man then
		walk(s, dt, now)
	elseif s.Work then
		work(s, now)
	else
		-- he breathes, leans on his shovel, looks left and right
		g.Bust.CF = ANG(rad(2.2) * sin(now * 1.5), rad(5) * sin(now * 0.6), 0)
	end
	local look = sin(now * 0.7) * math.abs(sin(now * 0.37))
	local glad = s.Plays.Jubel and sin((now - s.Plays.Jubel.T0) / s.Plays.Jubel.D * math.pi) or 0
	g.Face.CF = CF(0, 0.05 * f * sin(now * 1.5) + 0.25 * f * glad, 0) * ANG(rad(16) * glad, rad(20) * look, rad(3) * sin(now * 0.9))
	-- the hand in the grave: the more have died, the higher; it feels about, at nine it is wild
	local n = tonumber(s.State.Count) or 0
	s.Up = (s.Up or 0) + (n / 9 - (s.Up or 0)) * math.min(dt * 5, 1)
	local wild = 1 + 1.4 * s.Up
	g.Bone.CF = CF(0, (-0.5 + 0.75 * s.Up - 1.2 * glad) * f, 0) * ANG(rad(9) * sin(now * 2.1 * wild), rad(35) * sin(now * 1.3 * wild), rad(15) * sin(now * 2.7 * wild))
	if now > (s.Wisp or 0) then
		s.Wisp = now + 0.5 - 0.35 * s.Up
		s:Spark(s:Point(nil, 0.95 + 0.4 * sin(now * 7), 1, -1.15), 1, GHOST, 1.2)
	end
	-- the crow: turns its head in jerks, hops, now and then says something
	local beat = math.floor(now * 1.6)
	local turn = ({ 0, 60, 60, -20, -70, -70, 10, 35 })[beat % 8 + 1]
	local hop = beat % 5 == 0 and math.max(sin((now * 1.6 % 1) * math.pi * 2), 0) or 0
	g.Crow.CF = CF(0, 0.35 * f * hop, 0) * ANG(rad(-16) * hop, rad(turn * 0.5), 0)
	if beat % 23 == 0 and s.Caw ~= beat then
		s.Caw = beat
		s:Sound("DigCaw", s:Point("Crow", -1.55, 3.8, 1.3))
	end
end

return Show
