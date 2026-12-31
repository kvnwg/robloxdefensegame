-- The Castle Giant: the arm swings its fist up and back and drives it into the ground at the foot of the wall, up to the elbow. The
-- blow runs off under the grass: a ridge of stone and earth rears up and falls again, from crowd to crowd, and at each one a giant
-- fist of stone bursts out. Then the arm pulls itself out again. With nothing to do it flexes, beckons ("come on, then") and
-- waves at you between waves; the robin on its shoulder flies up at every punch and comes back.
-- Two arms on one tower: stones push out of the wall and are a face, that wakes, looks down the lane, blinks, roars; and two
-- hands as big as houses come out of the ground and CLAP.
-- From the act (Services.Acts.CastleGiant): Punch, Dive, Clap; states Awake, Face, FaceDir, FaceWide, Rest (listed there).
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local UP = Vector3.yAxis
local STONE, STONE2, PALE, DARK = hex("e6dcc8"), hex("d3c7b0"), hex("fbf6ea"), hex("978b76")
local GOLD, RED, EARTH, DUST = hex("f0bd4a"), hex("d23a2e"), hex("8a6238"), hex("e3d9c0")
local EYE, INK, WHITE = hex("8ff4ff"), hex("2b2a33"), hex("fbf6ea")
local NEON = Enum.Material.Neon

-- the arm at rest, as in its model: lengths, and how far each part leans to the front (degrees, 0 = straight up)
local L1, L2, FIST = 2.2, 2.28, 1.9
local A1, A2 = -58, 14
local SIDE = 70       -- degrees it is turned out to the side at rest
local UP1, UP2, UPH = -28, -34, -44 -- ...and raised to strike
local RIDGE = 5.2     -- studs from one piece of the ridge to the next
local UPFOR = 0.62    -- seconds a fist stands
local SINK = 0.34

local Show = { On = {}, Props = {}, OnSet = {} }

---------------------------------------------------------------- what comes out of the ground
local function rubble(k, r, n, high)
	k:Round(n, r, function(i, a, x, z)
		k:Box(nil, "Rubble", x, high * (0.35 + 0.2 * (i % 2)), z, 1.1 + 0.3 * (i % 3), high * (1 + 0.4 * (i % 2)), 1, i % 3 == 0 and EARTH or i % 2 == 0 and STONE2 or DARK, { rx = -18, ry = a, rz = i * 7 % 20 - 10 })
	end)
end
function Show.Props.Fist(k) -- 7 studs tall at size 1, its knuckles to -Z
	k:Box(nil, "Arm", 0, 1.3, 0.1, 1.8, 3, 1.7, STONE)
	k:Box(nil, "Bracer", 0, 2.7, 0.1, 2.3, 0.9, 2.2, GOLD)
	k:Box(nil, "Cloth", 0, 2.7, 0.1, 2.42, 0.36, 2.32, RED)
	k:Box(nil, "Palm", 0, 4.5, 0.3, 3, 2, 1.7, STONE2)
	for i = 0, 3 do
		local x, c = -1.14 + i * 0.76, i % 2 == 0 and PALE or STONE
		k:Box(nil, "Finger", x, 5.2, -0.75, 0.7, 0.95, 1.2, c)
		k:Box(nil, "Tip", x, 4.25, -1.05, 0.68, 1.3, 0.7, c)
	end
	k:Box(nil, "Crest", 0, 4.6, 1.2, 1.5, 1.5, 0.2, GOLD, { rz = 45 })
	k:Box(nil, "Crest", 0, 4.6, 1.28, 0.95, 0.95, 0.2, RED, { rz = 45 })
	k:Box(nil, "Knuckles", 0, 5.72, -0.7, 2.9, 0.2, 0.6, GOLD)
	k:Box(nil, "Thumb", 0.7, 3.65, -1.25, 1.8, 0.7, 0.7, PALE, { rz = 7 })
	rubble(k, 1.75, 5, 1.1)
end
function Show.Props.Palm(k) -- an open hand, its palm to -Z
	k:Box(nil, "Arm", 0, 1.1, 0.2, 1.9, 2.6, 1.5, STONE)
	k:Box(nil, "Bracer", 0, 2.3, 0.2, 2.4, 0.9, 2, GOLD)
	k:Box(nil, "Cloth", 0, 2.3, 0.2, 2.52, 0.36, 2.12, RED)
	k:Box(nil, "Palm", 0, 4.2, 0.1, 3.1, 2.8, 1.1, STONE)
	k:Box(nil, "Pad", 0, 4.1, -0.5, 2.5, 2, 0.24, PALE)
	for i = 0, 3 do
		local x, high = -1.18 + i * 0.79, (i == 0 or i == 3) and 2 or 2.5
		k:Box(nil, "Finger", x, 5.6 + high / 2, 0.05, 0.7, high, 0.85, i % 2 == 0 and PALE or STONE2, { rz = (i - 1.5) * -5 })
	end
	k:Box(nil, "Thumb", 1.95, 4.4, 0, 0.75, 2, 0.85, PALE, { rz = -38 })
	rubble(k, 1.7, 5, 0.9)
end
function Show.Props.Ridge(k) -- in studs
	k:Box(nil, "Slab", -1.1, 0.2, 0, 2.6, 2.6, 2.2, STONE2, { rx = 32, ry = 18, rz = 14 })
	k:Box(nil, "Slab", 1.2, 0.1, 0.4, 2.2, 2.2, 2.4, EARTH, { rx = 40, ry = -24, rz = -10 })
	k:Box(nil, "Slab", 0.2, 0.7, -0.6, 1.6, 2, 1.6, DARK, { rx = 24, ry = 40 })
end
-- 10 wide, 9 high, its back at z 0, looking to -Z
function Show.Props.Face(k)
	k:Group("BrowL", nil, -2.4, 2.1, -0.6)
	k:Group("BrowR", nil, 2.4, 2.1, -0.6)
	k:Group("Jaw", nil, 0, -1.9, -0.4)
	k:Mirror(function(s)
		local b, e = s > 0 and "BrowR" or "BrowL", s > 0 and "EyeR" or "EyeL"
		k:Box(b, "Brow", s * 2.35, 2.35, -0.8, 3.7, 1, 1.6, DARK, { rz = s * 13 })
		k:Box(b, "BrowTop", s * 2.5, 3, -0.6, 3, 0.5, 1.1, STONE2, { rz = s * 13 })
		k:Box(nil, "Socket", s * 2.35, 0.95, -0.12, 2.9, 2.1, 0.24, INK)
		k:Group(e, nil, s * 2.35, 0.95, -0.3)
		k:Box(e, "Eye", s * 2.35, 0.95, -0.32, 2.2, 1.6, 0.24, EYE, { mat = NEON })
		k:Box(e, "Pupil", s * 2.2, 0.85, -0.46, 0.8, 1, 0.16, INK)
		k:Box(nil, "Cheek", s * 3.3, -0.85, -0.5, 1.9, 1.1, 1, STONE, { rz = s * -8 })
	end)
	k:Box(nil, "Nose", 0, 0.35, -0.9, 1.3, 2.4, 1.6, PALE)
	k:Box(nil, "NoseTip", 0, -0.5, -1.3, 1.9, 1, 1.5, STONE)
	k:Box(nil, "Lip", 0, -1.55, -0.57, 5.4, 0.7, 1.06, DARK)
	k:Box(nil, "Throat", 0, -2.7, -0.1, 4.4, 2.2, 0.2, INK)
	for i = 0, 3 do k:Box(nil, "Tooth", -1.65 + i * 1.1, -2.1, -0.55, 0.9, 0.7, 0.6, WHITE) end
	for i = 0, 2 do k:Box("Jaw", "Tooth", -1.1 + i * 1.1, -2.55, -0.65, 0.85, 0.6, 0.6, WHITE) end
	k:Box("Jaw", "JawBone", 0, -3.2, -0.6, 5, 1, 1.4, STONE)
	k:Box("Jaw", "Chin", 0, -3.8, -0.52, 2.8, 0.7, 1.16, STONE2)
end

---------------------------------------------------------------- the arm
local function ease(k) return k * k * (3 - 2 * k) end

-- a1, a2, ah: how far the upper arm, the forearm and the fist lean to the front; f1, f2 = how much longer than they are; w = 0 (out
-- to the side, showing off) to 1 (straight to the front)
local function arm(s, a1, a2, ah, f1, f2, w)
	local g, sc = s.Groups, s.Scale
	g.Swivel.CF = ANG(0, rad(-SIDE * w), 0)
	g.Upper.CF, g.Upper.Long = ANG(-rad(a1 - A1), 0, 0), f1 ~= 1 and f1 or nil
	g.Elbow.CF = CF(g.Elbow.Rel.Rotation:Inverse() * V3(0, (f1 - 1) * L1 * sc, 0)) * ANG(-rad((a2 - A2) - (a1 - A1)), 0, 0)
	g.Fore.Long = f2 ~= 1 and f2 or nil
	g.Hand.CF = CF(g.Hand.Rel.Rotation:Inverse() * V3(0, (f2 - 1) * L2 * sc, 0)) * ANG(0, rad(SIDE * w), 0) * ANG(-rad(ah - (a2 - A2)), 0, 0)
end
local function fingers(s, open)
	local g = s.Groups
	g.Fingers.CF, g.Tips.CF = ANG(rad(84) * open, 0, 0), ANG(rad(82) * open, 0, 0)
	g.Thumb.CF = ANG(0, rad(-62) * open, rad(-24) * open)
end

-- The arm in the ground: its elbow out over the edge of the wall, the forearm straight down. How far the upper arm leans, how long both are
local function toward(s, p)
	local from, sc = s:Home("Upper").Position, s.Scale
	local d = math.max(V3(p.X - from.X, 0, p.Z - from.Z).Magnitude, 0.5)
	local over = 0.9 * sc
	return 90 - math.deg(math.atan2(over, d)), math.sqrt(d * d + over * over) / (L1 * sc), math.max((from.Y + over - p.Y) / sc - FIST * 0.55, 0.6) / L2
end

local function dive(s, at, wind, stay)
	s.Dive = { At = at, T0 = s.At, Wind = wind, Out = s.At + wind + stay }
	s:Sound("GiantSwing")
end

local function ridge(s, way, starts, now)
	table.insert(s.Ridges, { Way = way, T = starts, T0 = now, List = {} })
end

function Show.On.Punch(s, from, wind, spots, times)
	dive(s, from, wind, times[#times] - wind + 0.35)
	-- the ridge: a piece every few studs from the wall to the last fist
	local way, starts = {}, {}
	local a, ta = from, wind
	for i, b in ipairs(spots) do
		local d = (b - a).Magnitude
		for q = 1, math.floor(d / RIDGE) do
			local k = q * RIDGE / d
			table.insert(way, { a:Lerp(b, k), (b - a).Unit })
			table.insert(starts, ta + (times[i] - ta) * k)
		end
		a, ta = b, times[i]
	end
	ridge(s, way, starts, s.At)
	local eye = s.Hitbox.Position
	for i, p in ipairs(spots) do
		local to = V3(eye.X - p.X, 0, eye.Z - p.Z)
		s:Later(times[i] - 0.05, function()
			local f = s:Actor("Fist", 0.5)
			local at = s:Ground(p.X, p.Z)
			s:Sound("GiantFist", at, { Speed = 1.1 - 0.12 * i })
			s:Shake(0.55 + 0.15 * i, 0.3, at)
			s:Burst(at + UP * 1.5, { STONE, EARTH, DARK }, 8, { Speed = 26, Up = 3, Size = 1.2, Life = 0.85, Ground = at.Y, Spread = 4 })
			s:Dust(at + UP, 7, DUST, 3.6)
			s:Ring(at, s.A.Radius, 0.32, PALE, 1.6)
			if f then
				local turn = to.Magnitude > 0.1 and CFrame.lookAt(V3(), to) or CFrame.identity
				table.insert(s.Up, { A = f, At = at, Turn = turn * ANG(0, rad((i * 47 % 50) - 25), 0), T0 = s.At, Big = 0.92 + 0.12 * i })
			end
		end)
	end
end

function Show.On.Dive(s, from, wind) dive(s, from, wind, 0.75) end

function Show.On.Clap(s, at, warn, side)
	s:Sound("GiantRoar", s.State.Face or at)
	s.Roar = s.At + warn
	local wide = s.A.ClapRadius + 5
	s.Clap = { At = at, Side = side, T0 = s.At + 0.25, Hit = s.At + warn, Wide = wide, A = { s:Actor("Palm"), s:Actor("Palm") } }
	s:Later(0.25, function()
		for i = -1, 1, 2 do
			local p = s:Ground(at.X + side.X * i * wide, at.Z + side.Z * i * wide)
			s:Burst(p + UP, { STONE, EARTH }, 10, { Speed = 18, Up = 3, Size = 0.9, Ground = p.Y, Spread = 4 })
			s:Dust(p + UP, 5, DUST, 3)
			s:Sound("GiantRise", p)
		end
		s:Shake(0.4, 0.3, at)
	end)
end

---------------------------------------------------------------- the face
local function crumble(s)
	if s.FaceA then
		s:Free(s.FaceA)
		s.FaceA = nil
	end
end
function Show.OnSet.Awake(s, v)
	if v then
		s.WokeAt = s.At
	elseif s.FaceA and s.FaceCF then
		s:Burst(s.FaceCF.Position, { STONE, DARK, STONE2 }, 16, { Speed = 12, Size = 1.1, Life = 1.1, Spread = 5 })
		s:Sound("GiantRise", s.FaceCF.Position, { Speed = 0.8 })
		crumble(s)
	end
end

local function face(s, now)
	local at, dir = s.State.Face, s.State.FaceDir
	if not s.State.Awake or not at or not dir then
		if s.FaceA then crumble(s) end
		return
	end
	if s.FaceOn ~= at then -- (awake, or it looks the other way from now on)
		s.FaceOn, s.FaceT = at, now
		s:Sound("GiantWake", at)
		s:Burst(at + dir * 2, { STONE, DARK, DUST }, 16, { Speed = 14, Size = 0.9, Life = 1, Spread = 6 })
		s:Dust(at + dir * 2, 6, DUST, 4)
		s:Shake(0.6, 0.7, at)
	end
	s.FaceA = s.FaceA or s:Actor("Face")
	local a = s.FaceA
	if not a then return end
	local big = math.clamp((s.State.FaceWide or 20) * 0.5, 6.5, 13) / 10
	local out = math.clamp((now - s.FaceT) / 0.7, 0, 1)
	out = 1 - (1 - out) ^ 3 * math.cos(out * 9)
	local roar = s.Roar and math.clamp((s.Roar - now) / s.A.ClapWarn, 0, 1) or 0
	local open = roar > 0 and sin(math.min(roar * 1.25, 1) * math.pi) ^ 0.5 or 0
	local shut = s.State.Rest and 1 or 0
	s.Shut = (s.Shut or 0) + (shut - (s.Shut or 0)) * 0.12
	a.Size = big
	s.FaceCF = CFrame.lookAt(at, at + dir) * CF(0, 0.12 * sin(now * 1.4), (1 - out) * 2.2 * big - 0.1) * ANG(rad(2) * open, 0, rad(1.2) * sin(now * 40) * open)
	a.CF = s.FaceCF
	local on = a.Groups
	-- it looks where its arms strike, blinks, and frowns when it roars
	local see = V3(0, 0, 0)
	local d = s.Dive and s.FaceCF:PointToObjectSpace(s.Dive.At)
	if d and d.Z < 0 then see = V3(math.clamp(d.X / 20, -1, 1) * 0.45, -0.25, 0) else see = V3(0.45 * sin(now * 0.7), 0.1 * sin(now * 1.1), 0) end
	s.See = (s.See or see):Lerp(see, 0.1)
	local blink = (now % 3.7) < 0.16 and 1 or 0
	local lid = math.max(blink, s.Shut * 0.86)
	on.EyeL.CF, on.EyeR.CF = CF(s.See * big), CF(s.See * big)
	local low = -1.5 * lid - 0.55 * open
	on.BrowL.CF = CF(0, low * big, 0) * ANG(0, 0, rad(-11) * open + rad(11) * s.Shut)
	on.BrowR.CF = CF(0, low * big, 0) * ANG(0, 0, rad(11) * open - rad(11) * s.Shut)
	on.Jaw.CF = CF(0, (-1.3 * open - 0.12 * (1 + sin(now * 1.4)) * (1 - open)) * big, 0)
	if open > 0.6 and now > (s.Breath or 0) then
		s.Breath = now + 0.09
		s:Dust(s.FaceCF * V3(0, -2.6 * big, -2.5), 1, WHITE, 3)
	end
end

---------------------------------------------------------------- every frame
function Show.Setup(s) s.Ridges, s.Up, s.Open = {}, {}, 0 end

local function ridges(s, now)
	for i = #s.Ridges, 1, -1 do
		local r = s.Ridges[i]
		local left = false
		for j, w in ipairs(r.Way) do
			local k = (now - r.T0 - r.T[j]) / 0.5
			local a = r.List[j]
			if k < 1 then left = true end
			if k >= 0 and k < 1 and a == nil then
				a = s:Actor("Ridge", 1 / s.Scale) or false
				r.List[j] = a
				local p = s:Ground(w[1].X, w[1].Z)
				s:Burst(p + UP, { EARTH, STONE2 }, 2, { Speed = 13, Up = 3, Size = 0.75, Life = 0.6, Ground = p.Y })
				if j % 2 == 0 then
					s:Dust(p + UP, 1, DUST, 2.6)
					s:Sound("GiantQuake", p)
				end
			end
			if a then
				if k >= 1 then
					s:Free(a)
					r.List[j] = false
				else
					local up = sin(math.min(k * 1.15, 1) * math.pi) ^ 0.6
					local p = s:Ground(w[1].X, w[1].Z)
					a.CF = CFrame.lookAt(p, p + w[2]) * CF(0, -2.4 + 2.5 * up, 0) * ANG(rad(-22) * (1 - up), rad(j * 71 % 40 - 20), 0)
				end
			end
		end
		if not left then table.remove(s.Ridges, i) end
	end
end

local function fists(s, now)
	for i = #s.Up, 1, -1 do
		local e = s.Up[i]
		local t = now - e.T0
		if t >= UPFOR + SINK then
			s:Free(e.A)
			table.remove(s.Up, i)
		else
			local up = t < 0.13 and 1 - (1 - t / 0.13) ^ 2 or t < UPFOR and 1 + 0.07 * sin((t - 0.13) * 22) * math.exp(-(t - 0.13) * 7) or 1 - ((t - UPFOR) / SINK) ^ 2
			local size = e.Big * s.Scale
			e.A.Size = size
			e.A.CF = CF(e.At) * e.Turn * CF(0, (up - 1) * 6.6 * size, 0) * ANG(rad(-7) * up, 0, rad(5) * sin(t * 26) * math.exp(-t * 6))
		end
	end
	local c = s.Clap
	if not c then return end
	local after = now - c.Hit
	if after >= 0 and not c.Done then
		c.Done = true
		local p = c.At + UP * 5
		s:Sound("GiantClap", p)
		s:Shake(1, 0.45, p)
		s:Ring(c.At, s.A.ClapRadius * 1.3, 0.4, WHITE, 2.4)
		s:Burst(p, { STONE, PALE, GOLD }, 18, { Speed = 30, Up = 1.6, Size = 0.9, Life = 0.9, Spread = 5 })
		s:Dust(p, 12, DUST, 4.6)
	end
	for i = 1, 2 do
		local a, side = c.A[i], i == 1 and -1 or 1
		if a then
			local t = now - c.T0
			local up = t < 0 and 0 or t < 0.2 and ease(t / 0.2) or after > 0.5 and 1 - ease(math.min((after - 0.5) / 0.4, 1)) or 1
			-- they draw back a little, then snap together
			local k = math.clamp((now - (c.Hit - 0.17)) / 0.17, 0, 1)
			local back = math.clamp((t - 0.2) / math.max(c.Hit - 0.17 - c.T0 - 0.2, 0.05), 0, 1)
			local d = (c.Wide + 2.5 * ease(back)) * (1 - k * k) + 1.1 * s.Scale * 0.9 * k * k
			if after > 0 then d += 2.2 * math.min(after * 3, 1) * sin(math.min(after * 3, 1) * math.pi) end
			local p = c.At + c.Side * d * side
			local size = 1.25 * s.Scale
			a.Size = size
			a.CF = up <= 0 and nil or CFrame.lookAt(p, p - c.Side * side) * CF(0, (up - 1) * 8.4 * size, 0) * ANG(rad(14 * back * (1 - k) - 6 * k), 0, 0)
		end
	end
	if after > 0.95 then
		s:Free(c.A[1])
		s:Free(c.A[2])
		s.Clap = nil
	end
end

function Show.Step(s, dt, now)
	local g = s.Groups
	ridges(s, now)
	fists(s, now)
	face(s, now)

	local d = s.Dive
	local fly = 0
	if d then
		local t = now - d.T0
		local lean, f1, f2 = toward(s, d.At)
		if t < d.Wind * 0.66 then -- up and back
			local k = ease(t / (d.Wind * 0.66))
			arm(s, A1 + (UP1 - A1) * k, A2 + (UP2 - A2) * k, UPH * k, 1 + 0.08 * k, 1 + 0.08 * k, k)
			fly = k
		elseif t < d.Wind then -- and down
			local k = ((t - d.Wind * 0.66) / (d.Wind * 0.34)) ^ 2
			arm(s, UP1 + (lean - UP1) * k, UP2 + (180 - UP2) * k, UPH + (180 - UPH) * k, 1.08 + (f1 - 1.08) * k, 1.08 + (f2 - 1.08) * k * k, 1)
			fly = 1
		else
			if not d.In then
				d.In = true
				s:Sound("GiantPunch", d.At)
				s:Shake(0.7, 0.3, d.At)
				s:Burst(d.At + UP, { STONE, EARTH, DARK }, 8, { Speed = 20, Up = 3, Size = 1.1, Ground = d.At.Y, Spread = 3 })
				s:Dust(d.At + UP, 6, DUST, 3)
				s:Ring(d.At, 8, 0.3, PALE, 1.6)
			end
			local k = math.clamp((now - d.Out) / 0.42, 0, 1)
			local e = ease(k)
			local shiver = k == 0 and 0.8 * sin(now * 60) or 0
			arm(s, lean + (A1 - lean) * e, 180 + (A2 - 180) * e + shiver, 180 * (1 - e), f1 + (1 - f1) * e, f2 + (1 - f2) * e, 1 - e)
			fly = 1 - k
			if k >= 1 then s.Dive, s.Idle = nil, now end
		end
		s.Open = s.Open * 0.8
		fingers(s, s.Open)
		g.Head.CF = CFrame.identity
	else
		-- nothing to hit just now
		local t = now - (s.Idle or 0)
		local open, a1, a2, ah, turn, wide = 0, A1, A2, 0, 0, 0
		if s.State.Rest then -- hello up there
			open, turn = 1, 16 * sin(now * 4)
			a2 += 6 * sin(now * 4)
		else
			local what = math.floor(t / 2.4) % 3
			local k = (t % 2.4) / 2.4
			local on = sin(math.min(k * 1.2, 1) * math.pi)
			if what == 0 then -- look at this
				a1, a2 = A1 - 16 * on, A2 + 22 * on + 3 * on * sin(now * 14)
			elseif what == 1 then -- come on, then
				a2, ah, wide = A2 + 24 * on, 40 * on, on
				open = on * (0.55 + 0.45 * sin(now * 9))
			else -- a fist shaken at them
				a2, wide = A2 + 14 * on + 9 * on * sin(now * 16), 0.8 * on
				ah = 14 * on
			end
		end
		s.Open += (open - s.Open) * math.min(dt * 12, 1)
		arm(s, a1, a2 + 1.5 * sin(now * 1.6), ah, 1, 1, wide)
		fingers(s, s.Open)
		g.Hand.CF *= ANG(0, 0, rad(turn))
	end
	-- the robin: hops about, up in the air at every punch
	s.Fly = (s.Fly or 0) + (math.min(fly * 1.4, 1) - (s.Fly or 0)) * math.min(dt * 7, 1)
	local f, sc = s.Fly, s.Scale
	local hop = math.max(sin(now * 5), 0) * ((now % 3) < 1 and 0.18 or 0)
	g.Bird.CF = CF((0.5 * f * sin(now * 7)) * sc, (hop + 2.2 * f + 0.25 * f * sin(now * 13)) * sc, (0.5 * f) * sc)
		* ANG(0, rad(35) * sin(math.floor(now * 1.3) * 2.1) + f * now * 5, rad(20) * f * sin(now * 30))
end

function Show.Cleanup(s)
	crumble(s)
	for _, r in ipairs(s.Ridges) do for _, a in pairs(r.List) do if a then s:Free(a) end end end
	for _, e in ipairs(s.Up) do s:Free(e.A) end
	if s.Clap then
		s:Free(s.Clap.A[1])
		s:Free(s.Clap.A[2])
	end
	s.Ridges, s.Up, s.Clap = {}, {}, nil
end

return Show
