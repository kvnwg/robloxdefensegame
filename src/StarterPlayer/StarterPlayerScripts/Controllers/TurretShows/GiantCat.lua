-- The Giant Cat: lifts a paw, it grows as it goes out over the lane and sweeps across it, claws first. Bored after five of them its eyes
-- fall shut, Zs rise, and one paw goes on by itself. Then its eyes open wide, it wiggles its behind, jumps, swells in the air and
-- lies down on the crowd, purring, before it goes back to its cushion.
-- From the act (Services.Acts.GiantCat): Swat(where, seconds till it hits, is it asleep, which paw (1 or -1)); Jump(where to, seconds:
--   wiggling, in the air, lying there, going home). State Asleep.
-- Piloted she is down in the lane, on four legs, after the dot of a laser: Out, Track, Bat, Pounce, Home (TurretFx.CatRun).
local CatRun = require(script.Parent.Parent.TurretFx.CatRun)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local CLAW, DUST, EARTH, GRASS = hex("fffbe8"), hex("e3d9b8"), hex("8f6236"), hex("7fae4a")
local FUR, FUR2, CREAM, PAD = hex("f0983f"), hex("c9682a"), hex("fff0d6"), hex("ff93a5")
local FLUFF, HEART, ZED, INK = hex("f2b06a"), hex("ff8fa8"), hex("5b78c9"), hex("22301a")
local BACK = 0.34 -- seconds the paw takes home
local HUGE = 2.3  -- so many times its size it is when it lands: it has to cover a crowd
local LIMBS = { "Body", "Skull", "EarL", "EarR", "Lids", "Pupils", "ArmL", "ArmR", "PawL", "PawR", "Tail", "Tail2" }

local Show = { On = {}, Props = { Runner = CatRun.Build, Dot = CatRun.Dot, Pen = CatRun.Pen } }

function Show.Props.Zed(k)
	k:Box(nil, "Z", 0, 0.55, 0, 1.2, 0.3, 0.3, ZED)
	k:Box(nil, "Z", 0, 0, 0, 1.25, 0.3, 0.28, ZED, { rz = 42 })
	k:Box(nil, "Z", 0, -0.55, 0, 1.2, 0.3, 0.3, ZED)
end

-- the paw it swats with: toes, pads and claws (the small one on the cushion is put away meanwhile)
function Show.Props.Swat(k)
	k:Box(nil, "Paw", 0, 0, 0, 1.3, 0.8, 1.15, CREAM)
	k:Box(nil, "Cuff", 0, 0.04, 0.72, 1.06, 0.86, 0.5, FUR)
	k:Box(nil, "Pad", 0, -0.42, 0.05, 0.7, 0.08, 0.6, PAD)
	for i = -1, 1 do
		local z = -0.72 + 0.1 * math.abs(i)
		k:Box(nil, "Toe", i * 0.44, -0.04, z, 0.4, 0.62, 0.46, CREAM)
		k:Box(nil, "ToePad", i * 0.44, -0.36, z, 0.24, 0.06, 0.26, PAD)
		k:Box(nil, "Claw", i * 0.44, -0.2, z - 0.38, 0.13, 0.15, 0.36, CLAW, { rx = -28 })
	end
end

function Show.Setup(s) s.Shut, s.Size, s.Zeds, s.NextZ = 0, 1, {}, 0 end

function Show.On.Swat(s, at, wind, asleep, side)
	s.Paw = { Side = side > 0 and "R" or "L", S = side, At = at, T0 = s.At, Hit = s.At + wind, Wind = wind, Lazy = asleep, Wide = asleep and s.A.Limp or s.A.Paw, Trail = {} }
	s:Sound("CatSwat", at, { Speed = asleep and 0.8 or 1, Volume = asleep and 0.6 or 1 })
end

local function noPaw(s)
	s:Free(s.Swat)
	s.Swat = nil
	s:Rope("Leg")
	for i = 1, 3 do
		s:Rope("Claw" .. i)
		s:Rope("Band" .. i)
	end
end

-- its leg: a long furry bow from the shoulder to the paw, with its stripes
local function reach(s, from, to, size)
	local d, sc = to - from, s.Scale
	local high = 0.16 * d.Magnitude
	local function at(q) return from:Lerp(to, q) + V3(0, high * 4 * q * (1 - q), 0) end
	local pts = {}
	for i = 0, 7 do pts[i + 1] = at(i / 7) end
	local w0, w1 = 0.85 * sc, 0.8 * size * sc
	s:Rope("Leg", pts, w0, w1, FUR)
	local half = math.min(0.22 * size * sc / math.max(d.Magnitude, 1), 0.1)
	for i = 1, 3 do
		local q = 0.22 + 0.2 * i
		local w = (w0 + (w1 - w0) * q) * 1.12
		s:Rope("Band" .. i, { at(q - half), at(q + half) }, w, w, FUR2)
	end
end

-- the paw on its way: up and out to one side, across the lane, home
local function swat(s, p, now)
	local g, sc = s.Groups, s.Scale
	local arm, paw = "Arm" .. p.Side, "Paw" .. p.Side
	local shoulder, rest = s:Home(arm).Position, s:Home(paw)
	local d = V3(p.At.X - shoulder.X, 0, p.At.Z - shoulder.Z)
	local out = d.Magnitude > 0.5 and d.Unit or V3(0, 0, -1)
	local across = V3(-out.Z, 0, out.X) * p.S -- (to its own side)
	local big = p.Lazy and 2.5 or 3.3
	s.Swat = s.Swat or s:Actor("Swat", 1)
	local low = 0.45 * big * sc
	local from = p.At + across * p.Wide + V3(0, p.Lazy and 5 or 8, 0) * sc / 1.5
	local on, off = p.At + V3(0, low, 0), p.At - across * p.Wide * 0.95 + V3(0, low + 1.5, 0)
	local pos, size
	local lift = p.Wind * 0.55
	local t = now - p.T0
	if t < lift then
		local e = t / lift
		e = e * e * (3 - 2 * e)
		pos, size = rest.Position:Lerp(from, e), 1 + (big - 1) * e
	elseif t < p.Wind then
		local e = (t - lift) / (p.Wind - lift)
		pos, size = from:Lerp(on, e * e), big
	else
		if not p.Done then
			p.Done = true
			s:Sound("CatHit", p.At, { Speed = p.Lazy and 1.3 or 1, Volume = p.Lazy and 0.6 or 1 })
			s:Ring(p.At, p.Wide, 0.3, DUST, p.Lazy and 0.8 or 1.5)
			s:Burst(on, { EARTH, GRASS }, p.Lazy and 6 or 13, { Speed = p.Lazy and 12 or 22, Size = p.Lazy and 0.5 or 0.8, Ground = p.At.Y })
			s:Dust(on, p.Lazy and 3 or 7, DUST, 2.4)
		end
		local e = (t - p.Wind) / 0.16
		if e < 1 then pos, size = on:Lerp(off, 1 - (1 - e) ^ 2), big else
			e = (t - p.Wind - 0.16) / BACK
			if e >= 1 then
				g[arm].Size, g[paw].Size = 1, 1
				noPaw(s)
				s.Paw = nil
				return
			end
			e = e * e * (3 - 2 * e)
			pos, size = off:Lerp(rest.Position, e) + V3(0, 5 * 4 * e * (1 - e), 0), big + (1 - big) * e
		end
	end
	g[arm].Size, g[paw].Size = 0, 0
	local cf = CFrame.lookAt(pos, pos + out) * ANG(rad(t < lift and 30 or -12), 0, rad(-24) * p.S * math.min(size - 1, 1))
	if s.Swat then s.Swat.CF, s.Swat.Size = cf, size * sc end
	reach(s, shoulder, cf * V3(0, 0.05 * size * sc, 0.85 * size * sc), size)
	-- three white scratches behind the claws
	if not p.Lazy and t > lift * 0.8 then
		table.insert(p.Trail, 1, pos + out * 0.5 * size * sc)
		p.Trail[8] = nil
		if #p.Trail >= 2 then
			local fade = math.clamp(1 - (t - p.Wind - 0.05) / 0.3, 0, 1)
			for i = 1, 3 do
				local pts = {}
				for j, q in ipairs(p.Trail) do pts[j] = q + out * (i - 2) * 1.9 + V3(0, 0.3, 0) end
				s:Rope("Claw" .. i, pts, 0.55 * fade + 0.02, 0.05, CLAW)
			end
		end
	end
end

-- a front leg turned forward from the shoulder (degrees), its paw goes with it
local function leg(s, side, deg, off)
	local g = s.Groups
	local turn = ANG(rad(deg), 0, 0)
	g["Arm" .. side].CF = CF(g["Arm" .. side].Rel.Rotation:Inverse() * off) * turn
	local rel = V3(0, -1.95, -0.3) * s.Scale
	g["Paw" .. side].CF = CF(off + turn * rel - rel) * ANG(rad(deg) * 0.6, 0, 0)
end

-- all of it f times as big (its limbs hang on Head: their places grow with them)
local function swell(s, f)
	for _, name in ipairs(LIMBS) do
		local limb = s.Groups[name]
		if limb.Size > 0 then
			limb.Size = f
			if limb.Long then limb.Long *= f end
			if f ~= 1 then limb.CF = CF(limb.Rel.Rotation:Inverse() * limb.Rel.Position * (f - 1) + limb.CF.Position * f) * limb.CF.Rotation end
		end
	end
end

function Show.On.Jump(s, to, wiggle, air, lie, back)
	local g, sc = s.Groups, s.Scale
	local all = wiggle + air + lie + back
	s.Leap = { Pose = 0, Flat = 0, Wiggle = 0 }
	local L = s.Leap
	local home, flat
	s:Play("Jump", all, function(k)
		local t = k * all
		if t < wiggle then -- head down, behind up, and wiggle
			local e = math.min(t / 0.25, 1)
			L.Wiggle = e
			g.Head.CF = ANG(rad(-9) * e, rad(9) * e * sin(t * 26), 0)
			s:Spot("Shade", to, s.A.Land * 0.25, INK, 0.8)
			return
		end
		if not home then
			home = g.Head.Pivot and g.Head.Pivot.CFrame or g.Head.World
			local d = V3(to.X - home.X, 0, to.Z - home.Z)
			flat = CFrame.lookAt(Vector3.zero, d.Magnitude > 0.5 and d or home.LookVector)
			g.Head.CF = CFrame.identity
			L.Wiggle = 0
			s:Sound("CatPounce")
			s:Dust(home.Position, 5, FLUFF, 1.8)
		end
		local down = CF(to) * flat
		if t < wiggle + air then
			local e = (t - wiggle) / air
			local p = home.Position:Lerp(to, e) + V3(0, (12 + 0.22 * (to - home.Position).Magnitude) * 4 * e * (1 - e), 0)
			s:Put("Head", CF(p) * home.Rotation:Lerp(flat, math.min(e * 3, 1)) * ANG(rad(34 - 62 * e), 0, 0))
			L.Pose, L.Flat = math.min(e * 4, 1), 0
			s.Size = 1 + (HUGE - 1) * e
			s:Spot("Shade", to, s.A.Land * (0.3 + 0.55 * e), INK, 0.8 - 0.35 * e)
		elseif t < wiggle + air + lie then
			local e = (t - wiggle - air) / lie
			if not L.Down then
				L.Down, L.Tick = true, 0
				s:Spot("Shade")
				s:Sound("CatLand", to)
				s:Burst(to + V3(0, 1, 0), { EARTH, GRASS, FLUFF }, 45, { Speed = 32, Size = 1.15, Up = 0.9, Ground = to.Y })
				for i = 1, 8 do s:Dust(to + V3(math.cos(i * 0.785), 0.05, sin(i * 0.785)) * s.A.Land * 0.7, 2, DUST, 3.2) end
				s:Ring(to, s.A.Land, 0.42, DUST, 2.2)
				s:Ring(to, s.A.Land * 0.65, 0.32, CLAW, 1.2)
			end
			-- purring: it shakes, and hearts come out
			local n = math.floor(e * (s.A.Purrs + 1))
			if n > L.Tick then
				L.Tick = n
				s:Sound("CatPurr", to)
				s:Ring(to, s.A.Land * 0.8, 0.4, HEART, 0.8)
				s:Burst(to + V3(0, 6 * sc, 0), { HEART }, 4, { Speed = 9, Size = 0.7, Up = 1.4 })
			end
			L.Purr, L.Flat, L.Pose = true, math.min((t - wiggle - air) / 0.16, 1), 1
			s:Put("Head", down * CF(0.05 * sin(t * 70) * sc, 0, 0))
			s.Size = HUGE
		else
			local e = (t - wiggle - air - lie) / back
			local seat = g.Head.Pivot and g.Head.Pivot.CFrame or home
			local p = to:Lerp(seat.Position, e) + V3(0, (8 + 0.12 * (to - home.Position).Magnitude) * 4 * e * (1 - e), 0)
			L.Purr, L.Flat, L.Pose = false, math.max(1 - e * 5, 0), 1 - e
			s:Put("Head", CF(p) * (flat * ANG(0, math.pi * math.max(1 - e * 1.6, 0) * math.min(e * 8, 1), 0)):Lerp(seat.Rotation, math.clamp(e * 2 - 1, 0, 1)))
			s.Size = 1 + (HUGE - 1) * (1 - math.min(e * 1.3, 1))
		end
	end, function()
		s:Put("Head")
		s:Spot("Shade")
		s.Leap, s.Size = nil, 1
		s:Dust(s:Point(nil, 0, 1.4, 0), 4, FLUFF, 1.6)
	end)
end

---------------------------------------------------------------- piloted: her cushion is empty
function Show.On.Out(s, at, yaw, seconds)
	-- (whatever she was at)
	s:Stop("Jump")
	s:Put("Head")
	s:Spot("Shade")
	noPaw(s)
	s.Leap, s.Paw, s.Size = nil, nil, 1
	s.Groups.Head.CF = CFrame.identity
	for _, z in ipairs(s.Zeds) do s:Free(z.A) end
	table.clear(s.Zeds)
	CatRun.Out(s, at, yaw, seconds)
	if s.Cat then for _, name in ipairs(LIMBS) do s.Groups[name].Size = 0 end end
end
Show.On.Track, Show.On.Pounce, Show.On.Bat, Show.On.Home = CatRun.Track, CatRun.Pounce, CatRun.Bat, CatRun.Home

function Show.Step(s, dt, now)
	local g, sc = s.Groups, s.Scale
	if s.Cat then
		if CatRun.Step(s, dt, now) then return end
		for _, name in ipairs(LIMBS) do g[name].Size = 1 end
		s.Big = nil
	end
	local L, asleep = s.Leap, s.State.Asleep and not s.Leap
	local shut = (asleep or L and L.Purr) and 1 or L and -0.6 or now % 4.1 < 0.14 and 1 or 0
	s.Shut += (shut - s.Shut) * math.min(dt * 12, 1)
	g.Lids.CF = CFrame.identity
	g.Lids.Long = 1 + 1.4 * s.Shut
	local flatten, pose = L and L.Flat or 0, L and L.Pose or 0
	local breath = sin(now * (asleep and 1.7 or 2.6))
	g.Body.CF = CF(0, (-0.95 * flatten + 0.05 * breath) * sc, 0)
	g.Skull.CF = CF(0, (-1.75 * flatten + 0.07 * breath - 0.25 * math.max(s.Shut, 0) * (asleep and 1 or 0)) * sc, -0.4 * flatten * sc)
		* ANG(rad(asleep and -11 + 3 * breath or 4 * sin(now * 0.7)) * (1 - pose), rad(5) * sin(now * 0.9) * (asleep and 0.3 or 1), rad(asleep and 9 or 3) * sin(now * 0.8))
	g.Pupils.CF = CF(0.1 * sin(now * 0.9) * sc, 0, 0)
	-- ears twitch, one now, one then
	local tw = now % 2.7
	g.EarL.CF = ANG(0, 0, tw < 0.3 and rad(16) * sin(tw * 40) or 0)
	g.EarR.CF = ANG(0, 0, (tw > 1.6 and tw < 1.9) and rad(16) * sin(tw * 40) or 0)
	local lash = L and 9 or asleep and 1.4 or 3.2
	s.Lash = (s.Lash or 0) + dt * lash
	g.Tail.CF = ANG(0, rad(14) * sin(s.Lash), 0)
	g.Tail2.CF = ANG(0, 0, rad(-8 + 22 * sin(s.Lash - 0.8)))
	local off = V3(0, -2.05 * flatten, 0) * sc
	if not (s.Paw and s.Paw.Side == "L") then leg(s, "L", 78 * pose, off) end
	if not (s.Paw and s.Paw.Side == "R") then leg(s, "R", 78 * pose, off) end
	if s.Paw then swat(s, s.Paw, now) end
	swell(s, s.Size)
	if not L then g.Head.CF = ANG(0, 0, rad(1.2) * breath) end
	-- Z z z
	if asleep and now >= s.NextZ then
		s.NextZ = now + 0.75
		local a = s:Actor("Zed", 0)
		if a then table.insert(s.Zeds, { A = a, T0 = now, At = s:Point("Skull", 1.6, 7.6, -0.6) }) end
	end
	for i = #s.Zeds, 1, -1 do
		local z = s.Zeds[i]
		local k = (now - z.T0) / 1.9
		if k >= 1 then
			s:Free(z.A)
			table.remove(s.Zeds, i)
		else
			local pos = z.At + V3((0.8 * k + 0.5 * sin(now * 3 + i)) * sc, 5 * k * sc, 0)
			local cam = workspace.CurrentCamera.CFrame.Position
			z.A.CF = CFrame.lookAt(pos, V3(cam.X, pos.Y, cam.Z)) * ANG(0, math.pi, rad(12) * sin(now * 2 + i))
			z.A.Size = (0.6 + 0.9 * k) * math.min((1 - k) * 5, 1) * sc
		end
	end
end

function Show.Cleanup(s)
	noPaw(s)
	s:Spot("Shade")
end

return Show
