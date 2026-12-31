-- TurretFx CatRun: the Giant Cat off her cushion, on four legs (TurretShows.GiantCat, while somebody pilots her): she gallops after the dot of a
-- laser, skids, swats, wiggles her behind, jumps and lies flat on the crowd. Build = what she is made of (a thing of show.Props), Pose =
-- how she stands. The laser is here as well: Laser(s, dot).
-- s.Cat = R, how she is now (above Pose). Out, Pounce, Bat, Home = what happens to her (the act's messages); Track = where she was a moment
-- ago, for everybody but her pilot (s.Mine: that client runs her itself, TurretPilots.GiantCat); Step = every frame.
local Players = game:GetService("Players")
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local FUR, FUR2 = { hex("f29b45"), hex("ec923c") }, hex("c9682a")
local CREAM, PINK, EYE, CLAW = hex("fff0d6"), hex("ff93a5"), hex("c5e84f"), hex("fffbe8")
local DUST, EARTH, GRASS = hex("e3d9b8"), hex("8f6236"), hex("7fae4a")
local RED, GLOW = hex("ff2436"), hex("ff5a4a")
local CatRun = {}
CatRun.Size = 1.12 -- so many times as big as on her cushion

function CatRun.Build(k)
	local C = k.C
	k:Group("Spine", nil, 0, 2.9, 0.2)
	-- the front half
	k:Group("Fore", "Spine", 0, 2.9, 0.2)
	k:Box("Fore", "Chest", 0, 2.95, -1.2, 2.8, 2.4, 3, FUR)
	k:Box("Fore", "Chest", 0, 3.02, -1.15, 2.2, 2.85, 2.7, FUR)
	k:Box("Fore", "Bib", 0, 2.75, -2.68, 1.7, 1.9, 0.3, CREAM)
	k:Box("Fore", "Stripe", 0, 3.3, -0.45, 2.9, 1.9, 0.44, FUR2)
	k:Box("Fore", "Stripe", 0, 3.42, -1.5, 2.88, 1.7, 0.4, FUR2)
	k:Box("Fore", "Collar", 0, 3.75, -2.55, 2.3, 1.7, 0.4, C.Gold)
	k:Group("Skull", "Fore", 0, 4, -2.5)
	k:Box("Skull", "Skull", 0, 4.9, -3.35, 3.2, 2.3, 2.2, FUR)
	k:Box("Skull", "Cheeks", 0, 4.45, -3.45, 3.7, 1.25, 1.8, FUR)
	k:Box("Skull", "Muzzle", 0, 4.25, -4.5, 1.7, 0.85, 0.6, CREAM)
	k:Box("Skull", "Nose", 0, 4.63, -4.82, 0.5, 0.3, 0.16, PINK)
	k:Box("Skull", "Mouth", 0, 4.19, -4.82, 0.12, 0.36, 0.06, C.Ink)
	for i = -1, 1 do k:Box("Skull", "Stripe", i * 0.5, 5.87 - math.abs(i) * 0.06, -4.2, 0.24, 0.62, 0.5, FUR2) end
	k:Ball("Skull", "Bell", 0, 3.45, -4.2, 0.8, C.Gold)
	k:Mirror(function(s)
		local e = k:Group(s > 0 and "EarR" or "EarL", "Skull", s * 1.05, 5.85, -3.2)
		k:Box(e, "Ear", s * 1.08, 6.05, -3.2, 1.15, 1.15, 0.6, FUR, { rz = 45 })
		k:Box(e, "EarInner", s * 1.08, 6.13, -3.48, 0.66, 0.66, 0.12, PINK, { rz = 45 })
		k:Box("Skull", "Eye", s * 0.85, 5.05, -4.46, 0.86, 0.86, 0.12, EYE)
		k:Box("Skull", "Whisker", s * 1.7, 4.35, -4.5, 1.5, 0.08, 0.08, C.White, { rz = s * 6 })
		k:Box("Skull", "Whisker", s * 1.7, 4.1, -4.5, 1.4, 0.08, 0.08, C.White, { rz = s * -8 })
	end)
	-- her eyes: slits, or (she has seen something) big and round, or shut; those that aren't wanted stay inside her head
	for name, w in pairs({ Slit = 0.24, Wide = 0.66 }) do
		k:Group(name, "Skull", 0, 5.05, -4.55)
		k:Mirror(function(s) k:Box(name, "Pupil", s * 0.82, 5.05, -4.55, w, 0.74, 0.08, C.Ink) end)
	end
	k:Mirror(function(s) k:Box("Wide", "Shine", s * 0.82 - 0.16, 5.24, -4.6, 0.2, 0.2, 0.06, C.White) end)
	k:Group("Shut", "Skull", 0, 5.05, -4.55)
	k:Mirror(function(s)
		k:Box("Shut", "Lid", s * 0.85, 5.05, -4.5, 0.98, 0.98, 0.18, FUR[1])
		k:Box("Shut", "Lash", s * 0.85, 4.95, -4.62, 0.9, 0.14, 0.08, C.Ink, { rz = s * -8 })
	end)
	-- the back half
	k:Group("Hind", "Spine", 0, 2.9, 0.2)
	k:Box("Hind", "Rump", 0, 2.95, 1.35, 2.9, 2.5, 2.7, FUR)
	k:Box("Hind", "Rump", 0, 3.05, 1.35, 2.3, 2.9, 2.4, FUR)
	k:Box("Hind", "Stripe", 0, 3.32, 0.62, 3, 1.95, 0.44, FUR2)
	k:Box("Hind", "Stripe", 0, 3.4, 1.65, 3, 1.9, 0.44, FUR2)
	k:Group("Tail", "Hind", 0, 3.7, 2.6)
	k:Box("Tail", "Tail", 0, 4.6, 3, 0.66, 2.3, 0.66, FUR, { rx = 22 })
	k:Group("Tail2", "Tail", 0, 5.55, 3.4)
	k:Box("Tail2", "Tail", 0, 6.2, 3.35, 0.62, 1.7, 0.62, FUR, { rx = -10 })
	k:Box("Tail2", "Stripe", 0, 6.05, 3.38, 0.7, 0.36, 0.7, FUR2, { rx = -10 })
	k:Box("Tail2", "TailTip", 0, 7.15, 3.18, 0.72, 0.75, 0.72, CREAM, { rx = -10 })
	-- four legs
	k:Mirror(function(s)
		local f = k:Group(s > 0 and "FR" or "FL", "Fore", s * 0.88, 2.7, -1.9)
		k:Box(f, "Leg", s * 0.9, 1.75, -1.9, 0.92, 2.1, 0.96, FUR)
		k:Box(f, "Paw", s * 0.9, 0.42, -2.12, 1.14, 0.84, 1.36, CREAM)
		k:Box(f, "Claws", s * 0.9, 0.24, -2.84, 0.84, 0.2, 0.16, PINK)
		local b = k:Group(s > 0 and "BR" or "BL", "Hind", s * 1, 2.7, 1.7)
		k:Box(b, "Thigh", s * 1.12, 2.35, 1.65, 1, 1.7, 1.8, FUR)
		k:Box(b, "Leg", s * 1.02, 1.3, 2.05, 0.82, 1.5, 0.84, FUR)
		k:Box(b, "Paw", s * 1.02, 0.41, 1.85, 1.1, 0.8, 1.4, CREAM)
	end)
end

-- the laser's dot, and the thing in its owner's hand
function CatRun.Dot(k)
	k:Ball(nil, "Dot", 0, 0, 0, 1, RED, { mat = Enum.Material.Neon })
end
function CatRun.Pen(k)
	k:Box(nil, "Pen", 0, 0, 0, 0.26, 0.26, 1.1, hex("3a3f4c"))
	k:Box(nil, "Clip", 0, 0.14, 0.1, 0.12, 0.08, 0.6, k.C.Gold)
	k:Box(nil, "Lamp", 0, 0, -0.6, 0.18, 0.18, 0.14, RED, { mat = Enum.Material.Neon })
end

---------------------------------------------------------------- how she stands
-- a = her actor, R = { At, Yaw, Speed, Do ("Run", "Wiggle", "Air", "Lie", "Leap" = down or home), K (0 to 1: how far that is), T (seconds of it),
-- Tease, Face (radians from her nose to the dot), Skid, Bat (a paw: { Side, T }), High (studs over the ground), Big }
local IN = CF(0, 0, 1.2) -- (into her head)
function CatRun.Pose(a, R, scale: number, now: number, dt: number)
	local g = a.Groups
	local what = R.Do
	local run = (what == "Run") and math.clamp(R.Speed / 22, 0, 1) or 0
	R.Step = (R.Step or 0) + R.Speed * dt / (8.5 * scale)
	local u = R.Step * math.pi * 2
	local s1 = sin(u)
	-- 0 to 1: what of each pose there is, gliding from one to the next
	R.Mix = R.Mix or { Crouch = 0, Stretch = 0, Flat = 0, Run = 0 }
	local M, soft = R.Mix, 1 - math.exp(-16 * dt)
	local function mix(name, to) M[name] += (to - M[name]) * soft end
	mix("Run", run)
	mix("Crouch", what == "Wiggle" and 1 or what == "Run" and (1 - run) * (0.25 + 0.5 * R.Tease) or 0)
	mix("Stretch", (what == "Air" or what == "Leap") and 1 or 0)
	mix("Flat", what == "Lie" and 1 or 0)
	if what == "Lie" then M.Flat = math.max(M.Flat, math.min(R.T / 0.09, 1)) end -- (splat)
	local gallop, crouch, stretch, flat = M.Run, M.Crouch, M.Stretch, M.Flat
	local wag = what == "Wiggle" and sin(R.T * 34) or 0
	local purr = what == "Lie" and 0.06 * sin(now * 70) or 0
	-- her back bends as she runs: stretched in the air, bunched up on the ground
	g.Spine.CF = CF(purr, (0.75 * math.max(s1, 0) + 0.1) * gallop - 0.85 * crouch - 1.55 * flat, 0)
		* ANG(rad(6) * math.cos(u) * gallop + rad(-13) * crouch, 0, rad(-22) * R.Lean * gallop)
	g.Fore.CF = ANG(rad(15) * s1 * gallop + rad(8) * stretch, 0, 0)
	g.Hind.CF = ANG(rad(-19) * s1 * gallop + rad(-8) * stretch + rad(-6) * crouch, rad(20) * wag, rad(12) * wag)
	local function leg(name, side, run2, crouched, flying, flatX, flatZ)
		g[name].CF = ANG(rad(run2 * gallop + crouched * crouch + flying * stretch + flatX * flat), 0, rad(flatZ * side * flat))
	end
	local a1, a2 = sin(u + 0.35), sin(u - 0.35)
	leg("FL", -1, 58 * a1 + 6, 52, 72, 82, 30)
	leg("FR", 1, 58 * a2 + 6, 52, 72, 82, 30)
	leg("BL", -1, -52 * a2, 16, -66, -80, 34)
	leg("BR", 1, -52 * a1, 16, -66, -80, 34)
	-- the skid: all four in front of her
	if R.Skid > 0.25 and what == "Run" then
		local k = math.clamp((R.Skid - 0.25) * 2, 0, 1)
		for _, name in ipairs({ "FL", "FR" }) do g[name].CF = g[name].CF:Lerp(ANG(rad(52), 0, 0), k) end
		for _, name in ipairs({ "BL", "BR" }) do g[name].CF = g[name].CF:Lerp(ANG(rad(38), 0, 0), k) end
		g.Spine.CF *= CF(0, -0.5 * k, 0) * ANG(rad(9) * k, 0, 0)
	end
	-- a swat: up beside her, across and down
	local bat = R.Bat
	if bat then
		bat.T += dt
		local k = bat.T / 0.24
		if k >= 1 then R.Bat = nil else
			local up = k < 0.35 and k / 0.35 or 1 - (k - 0.35) / 0.65
			g[bat.Side > 0 and "FR" or "FL"].CF = ANG(rad(118 * up), rad(bat.Side * (50 - 120 * k)), 0)
		end
	end
	-- her head stays on the dot
	local face = math.clamp(R.Face, -1.1, 1.1) * (1 - flat)
	g.Skull.CF = CF(0, -0.5 * flat + 0.2 * crouch, -0.3 * flat) * ANG(rad(-6) * s1 * gallop + rad(12) * crouch + rad(-10) * stretch + rad(-6) * flat, face, rad(6) * flat)
	local shut, wide = what == "Lie" and R.T > 0.12, R.Tease > 0.35 or what == "Wiggle" or what == "Air"
	g.Shut.CF = shut and CFrame.identity or IN
	g.Wide.CF = not shut and wide and CFrame.identity or IN
	g.Slit.CF = not shut and not wide and CFrame.identity or IN
	local back = rad(34) * math.max(crouch * R.Tease, stretch, what == "Wiggle" and 1 or 0) -- (ears back)
	g.EarL.CF, g.EarR.CF = ANG(back, 0, back * 0.6), ANG(back, 0, -back * 0.6)
	R.Lash = (R.Lash or 0) + dt * (what == "Lie" and 2 or 4 + 9 * R.Tease)
	g.Tail.CF = ANG(rad(-34) * gallop + rad(-60) * stretch + rad(-58) * flat, rad(14) * sin(R.Lash), rad(26) * sin(R.Lash))
	g.Tail2.CF = ANG(rad(24) * gallop, 0, rad(30) * sin(R.Lash - 0.9))
	-- (she jumps nose up and comes down nose first)
	local pitch = (what == "Air" or what == "Leap") and rad(34 - 62 * R.K) or 0
	a.Size = scale * R.Big
	a.CF = CF(R.At + V3(0, R.High, 0)) * ANG(0, R.Yaw, 0) * CF(0, 2.5 * a.Size, 0) * ANG(pitch, 0, 0) * CF(0, -2.5 * a.Size, 0)
end

---------------------------------------------------------------- the laser
-- s.Dot = where it was last. dot nil: off. In its pilot's hand is a pen, and a thin red line goes from it to the dot.
function CatRun.Laser(s, dot: Vector3?, now: number)
	if not dot then
		s:Free(s.DotA)
		s:Free(s.PenA)
		s.DotA, s.PenA = nil, nil
		s:Rope("Laser")
		s:Spot("Dot")
		return
	end
	local id, hand = s.Model:GetAttribute("MannedBy"), nil
	for _, who in ipairs(id and Players:GetPlayers() or {}) do
		local root = who.UserId == id and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		if root then hand = root.CFrame * V3(1.5, 0.4, -1.4) end
	end
	if not hand then -- (this client hasn't got them: where they must be)
		local seat, hb = s.A.Pilot.Seat, s.Hitbox
		local d = V3(dot.X - hb.Position.X, 0, dot.Z - hb.Position.Z)
		hand = CFrame.lookAt(hb.Position - V3(0, hb.Size.Y / 2, 0), hb.Position - V3(0, hb.Size.Y / 2, 0) + d) * CF(seat.X * s.Scale, 0, seat.Z * s.Scale) * V3(1.5, 3.4, -1.4)
	end
	s.DotA = s.DotA or s:Actor("Dot", 1)
	s.PenA = s.PenA or s:Actor("Pen", 1)
	local throb = 1 + 0.12 * sin(now * 22)
	if s.DotA then s.DotA.CF, s.DotA.Size = CF(dot + V3(0, 0.45, 0)), 1.25 * throb end
	if s.PenA then s.PenA.CF, s.PenA.Size = CFrame.lookAt(hand, dot), 1.1 end
	s:Rope("Laser", { hand + (dot - hand).Unit * 0.7, dot + V3(0, 0.4, 0) }, 0.13, 0.13, RED, true)
	s:Spot("Dot", dot, 1.9 * throb, GLOW, 0.45, 0)
end

---------------------------------------------------------------- what flies about
function CatRun.Feet(s, R, scale: number)
	-- a puff at every stride, a cloud when she skids
	local n = math.floor((R.Step or 0) * 2)
	if n ~= R.Puff and R.Do == "Run" and R.Speed > 14 then
		R.Puff = n
		s:Dust(R.At - CFrame.Angles(0, R.Yaw, 0).LookVector * 1.8 * scale + V3(0, 0.3, 0), R.Skid > 0.3 and 4 or 1, DUST, R.Skid > 0.3 and 2.2 or 1.4)
	end
end

function CatRun.Hit(s, at: Vector3, side: number, yaw: number, reach: number)
	s:Sound("CatHit", at, { Volume = 0.7, Speed = 1.15 })
	s:Ring(at, reach, 0.24, DUST, 0.9)
	s:Burst(at + V3(0, 1.5, 0), { EARTH, GRASS }, 5, { Speed = 17, Size = 0.55, Ground = at.Y })
	-- three scratches across
	local cf = CF(at) * ANG(0, yaw, 0)
	s:Play("Scratch", 0.24, function(k)
		for i = 1, 3 do
			local pts = {}
			for j = 0, 5 do
				local q = math.clamp(k * 2.2 - 0.09 * (5 - j), 0, 1)
				local w = (q * 2 - 1) * side
				pts[j + 1] = cf * V3(w * -reach * 0.8, 2.6 - 1.6 * q, -(1.6 - w * w) * 2.2 - (i - 2) * 1.5)
			end
			s:Rope("Scratch" .. i, k < 1 and pts or nil, 0.05, 0.42 * (1 - k) + 0.02, CLAW)
		end
	end)
end

---------------------------------------------------------------- what happens to her
local function wrap(a: number): number return (a + math.pi) % (2 * math.pi) - math.pi end
local function yawOf(d: Vector3): number return math.atan2(-d.X, -d.Z) end
local HEART = hex("ff8fa8")
local INK = hex("22301a")

local function seat(s): Vector3 return s:Point(nil, 0, 1.4, 0) end

local function begin(R, what: string, now: number, seconds: number)
	R.Do, R.T0, R.For, R.T, R.K = what, now, seconds, 0, 0
end

-- off her cushion and down to `at`
function CatRun.Out(s, at: Vector3, yaw: number, seconds: number)
	local R = s.Cat
	if not R then
		local a = s:Actor("Runner", CatRun.Size)
		if not a then return end
		R = { A = a, At = seat(s), Yaw = yaw, Speed = 0, Tease = 0, Face = 0, Skid = 0, Lean = 0, High = 0, Big = 1 / CatRun.Size }
		s.Cat = R
	end
	R.From, R.To, R.Home, R.Goal = R.At + V3(0, R.High, 0), at, nil, nil
	begin(R, "Leap", s.At, seconds)
	R.YawTo = yaw
	s:Sound("CatPounce", R.At, { Volume = 0.6, Speed = 1.15 })
	s:Dust(R.From + V3(0, 1, 0), 4, DUST, 1.8)
end

function CatRun.Track(s, at: Vector3, dot: Vector3)
	local R = s.Cat
	if not R then return end
	R.Goal, R.DotGoal = at, dot
	if R.Do == "Lie" then begin(R, "Run", s.At, 0) end
end

function CatRun.Pounce(s, from: Vector3, to: Vector3, wiggle: number, air: number, wide: number, yaw: number)
	local R = s.Cat
	if not R then return end
	if not s.Mine then R.At = R.At:Lerp(from, 0.5) end
	R.From, R.To, R.Air, R.Wide = R.At, to, air, wide
	R.Speed, R.Skid, R.High = 0, 0, 0
	local d = V3(to.X - R.At.X, 0, to.Z - R.At.Z)
	if d.Magnitude > 1 then R.Yaw = yawOf(d) end
	R.YawTo = yaw
	begin(R, "Wiggle", s.At, wiggle)
end

function CatRun.Bat(s, at: Vector3, side: number)
	local R = s.Cat
	if not R or R.Do ~= "Run" then return end
	R.Bat = { Side = side, T = 0 }
	CatRun.Hit(s, at, side, R.Yaw, s.A.Pilot.Reach)
end

function CatRun.Home(s, seconds: number)
	local R = s.Cat
	if not R then return end
	R.From, R.To, R.Home, R.Bat = R.At + V3(0, R.High, 0), seat(s), true, nil
	R.YawTo = yawOf(-s.Hitbox.CFrame.LookVector) + math.pi
	begin(R, "Leap", s.At, seconds)
	CatRun.Laser(s, nil, s.At)
	s:Spot("Shade")
end

local function land(s, R, now: number)
	local at, wide = R.At, R.Wide
	s:Spot("Shade")
	s:Sound("CatLand", at)
	s:Burst(at + V3(0, 1, 0), { EARTH, GRASS, hex("f2b06a") }, 34, { Speed = 26 + wide, Size = 1, Up = 0.9, Ground = at.Y })
	for i = 1, 8 do s:Dust(at + V3(math.cos(i * 0.785), 0.05, sin(i * 0.785)) * wide * 0.7, 2, DUST, 2.8) end
	s:Ring(at, wide, 0.4, DUST, 2)
	s:Ring(at, wide * 0.65, 0.3, CLAW, 1.1)
	s:Shake(0.25 + wide * 0.02, 0.25, at)
	begin(R, "Lie", now, 0)
	R.Purr = 0.35
end

-- every frame; false: she is back on her cushion
function CatRun.Step(s, dt: number, now: number): boolean
	local R = s.Cat
	local scale = CatRun.Size * s.Scale
	local yaw = R.Yaw
	if R.Do == "Leap" then
		local k = math.clamp((now - R.T0) / R.For, 0, 1)
		R.K = k
		local d = R.To - R.From
		R.At, R.High = R.From + d * k, 0
		R.At += V3(0, (3 + 0.12 * d.Magnitude) * 4 * k * (1 - k), 0)
		R.Yaw += wrap(R.YawTo - R.Yaw) * math.min(dt * 12, 1)
		R.Tease, R.Speed = 0, 0
		R.Big = R.Home and 1 + (1 / CatRun.Size - 1) * k or 1 / CatRun.Size + (1 - 1 / CatRun.Size) * k
		if k >= 1 then
			if R.Home then
				s:Free(R.A)
				s.Cat = nil
				s:Dust(R.To, 4, hex("f2b06a"), 1.6)
				return false
			end
			begin(R, "Run", now, 0)
			s:Dust(R.To, 5, DUST, 2)
		end
	elseif R.Do == "Wiggle" then
		R.T = now - R.T0
		s:Spot("Shade", R.To, R.Wide * 0.3, INK, 0.75)
		if R.T >= R.For then
			begin(R, "Air", R.T0 + R.For, R.Air)
			s:Sound("CatPounce", R.At)
			s:Dust(R.At, 5, DUST, 2)
		end
	elseif R.Do == "Air" then
		local k = math.clamp((now - R.T0) / R.For, 0, 1)
		R.K = k
		R.At = R.From:Lerp(R.To, k)
		R.Yaw += wrap(R.YawTo - R.Yaw) * math.clamp(dt / math.max(R.For * (1 - k), dt), 0, 1) -- (cats turn in the air)
		R.High = (6 + 0.2 * (R.To - R.From).Magnitude) * 4 * k * (1 - k)
		R.Big = 1 + (R.Wide / 11 - 0.45) * k -- (as wide as what she hits)
		s:Spot("Shade", R.To, R.Wide * (0.3 + 0.6 * k), INK, 0.75 - 0.3 * k)
		if k >= 1 then land(s, R, now) end
	elseif R.Do == "Lie" then
		R.T, R.Tease, R.High = now - R.T0, 0, 0
		if R.T >= R.Purr then -- (purring, and hearts)
			R.Purr = R.T + s.A.Pilot.Purr
			s:Sound("CatPurr", R.At)
			s:Ring(R.At, s.A.Pilot.Land, 0.4, HEART, 0.8)
			s:Burst(R.At + V3(0, 5 * scale, 0), { HEART }, 4, { Speed = 9, Size = 0.7, Up = 1.4 })
		end
	else
		R.Big += (1 - R.Big) * math.min(dt * 9, 1)
		if not s.Mine and R.Goal then -- (where the others say she is: she glides there)
			local was = R.At
			R.At = was:Lerp(R.Goal, 1 - math.exp(-9 * dt))
			local d = V3(R.At.X - was.X, 0, R.At.Z - was.Z)
			local v = d.Magnitude / math.max(dt, 1e-3)
			R.Speed += (v - R.Speed) * math.min(dt * 12, 1)
			if v > 5 then R.Yaw += wrap(yawOf(d) - R.Yaw) * math.min(dt * 11, 1) end
			R.Tease = math.min(R.Tease + v * dt / s.A.Pilot.Teasing, 1)
			R.Dot = R.Dot and R.Dot:Lerp(R.DotGoal, 1 - math.exp(-16 * dt)) or R.DotGoal
		end
	end
	local turn = wrap(R.Yaw - yaw) / math.max(dt, 1e-3)
	R.Lean += (math.clamp(-turn / 9, -1, 1) - R.Lean) * math.min(dt * 9, 1)
	local dot = R.Dot
	if dot and R.Do ~= "Leap" then
		local d = dot - R.At
		R.Face = math.abs(d.X) + math.abs(d.Z) > 2 and wrap(yawOf(d) - R.Yaw) or 0
	else
		R.Face = 0
	end
	if not s.Mine and not R.Home then CatRun.Laser(s, dot, now) end
	CatRun.Pose(R.A, R, scale, now, dt)
	CatRun.Feet(s, R, scale)
	s.Big = { At = R.At, R = 16 * s.Scale }
	return true
end

return CatRun
