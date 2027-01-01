-- Land Whale: it takes a breath and goes down through the floor of its tub; only the tail stays there and wags. Out in the lane a
-- captain's cap comes gliding through the crowd with a whale under it, up to its eyes in the lawn; when it blows, the cap goes up with it.
-- Then the ground swells, and forty studs of whale come out of it, sail over them, and land. Turf flies like water.
-- From the act (Services.Acts.LandWhale): Dive, Swim, Blow, Jump, Flop, Home, and the state Away (listed there); piloted: Steer, Track, Bump, Leap, Gulp, Fall.
-- s.Whale = { A = the actor, Pos, Face, Leg or Jump (what the act sent), Free = { At, Yaw, T } (piloted: where it swam last), Leap = { Hole, Dir, Yaw, T0 (out),
--   Under, Fall = { T0, D, Mid, From } }, Mine = { X, Z, Yaw } (the pilot's own screen: where they have it) }
local WhaleDive = require(game:GetService("ReplicatedStorage").Shared.Util.WhaleDive)
local WhaleSea = require(script.Parent.Parent.TurretFx.WhaleSea)
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local UP = Vector3.yAxis

local BLUE, BACK = Color3.fromHex("3f74bd"), Color3.fromHex("5b93d8")
local BELLY, GROOVE, NAVY = Color3.fromHex("f6ecd8"), Color3.fromHex("d3c4a6"), Color3.fromHex("24365e")
local WATER, FOAM = Color3.fromHex("4db4e6"), Color3.fromHex("d8f3ff")
local TURF, SOIL = Color3.fromHex("6fae3e"), Color3.fromHex("8a6a42")
local GOLD = Color3.fromHex("f0bd4a")
local MAW, TONGUE = Color3.fromHex("7d2436"), Color3.fromHex("ff8fa6")
local SPLASH = { WATER, TURF, FOAM, SOIL }

local SHOWS, SUNK, DEEP = -1.7, -5.6, -13 -- where its middle is under the ground: when it blows, on its way, and when it goes under a wall
local HIGH = 23                 -- studs its middle rises over the lane when it jumps
local LIES = 3.4                -- and where it lies when it has landed
local RUN = 25                  -- studs before the middle of the strip it comes out

local Show = { On = {}, Props = {} }
WhaleSea.Props(Show.Props) -- (only its pilot sees that)

---------------------------------------------------------------- the props (in studs)
function Show.Props.Whale(k) -- it looks to -Z; its middle is between its flippers
	local C = k.C
	k:Box(nil, "Body", 0, 0, 0, 14, 10, 15, BLUE)
	k:Box(nil, "WBack", 0, 5.5, 0.4, 11, 1.4, 14, BACK)
	k:Box(nil, "WBelly", 0, -5.1, 0, 12, 2.2, 15.4, BELLY)
	k:Wedge(nil, "WBack", 0, 7.4, 4, 1.3, 3.2, 4.6, BLUE, { ry = 180 })
	k:Group("Front", nil, 0, 0, -6.5)
	k:Box("Front", "Body", 0, 0.7, -12.6, 13, 9.2, 13, BLUE)
	k:Box("Front", "WBack", 0, 5.7, -12.4, 10, 1.4, 11, BACK)
	k:Box("Front", "Body", 0, 0.3, -20, 10.6, 7.2, 2.4, BLUE)
	k:Group("Jaw", "Front", 0, -3, -6.4) -- (it opens when somebody stands where it comes out)
	k:Box("Jaw", "WBelly", 0, -4.2, -13.2, 12.2, 2.8, 14.6, BELLY)
	for i = -1, 1 do k:Box("Jaw", "Groove", i * 3.4, -5.6, -13, 0.7, 0.4, 13, GROOVE) end
	k:Box("Jaw", "WLips", 0, -2.5, -13.85, 13.3, 0.7, 15.7, NAVY)
	k:Box("Jaw", "Tongue", 0, -2.35, -12.6, 6.4, 0.9, 11, TONGUE)
	k:Box("Front", "Maw", 0, -2.2, -13.4, 11.4, 1.1, 14, MAW)
	for i = -2, 2 do k:Box("Front", "Comb", i * 2.3, -2.9, -19.2, 1.5, 1.6, 0.6, BELLY) end
	k:Mirror(function(s)
		k:Box("Front", "WLips", s * 6.55, -1.5, -5.6, 0.5, 0.7, 3.2, NAVY, { rx = -42 })
		k:Ball("Front", "EyeBall", s * 5.5, 2.4, -18.4, 4.4, C.White)
		k:Ball("Front", "Pupil", s * 5.9, 2.4, -19.7, 2.3, C.Ink)
		k:Disc("Front", "Cheek", s * 6.5, -0.9, -13.6, 2, 0.5, C.Pink, { axis = "X" })
		local g = s > 0 and "FlipR" or "FlipL"
		k:Group(g, nil, s * 6.4, -3, -3)
		k:Box(g, "Flipper", s * 11, -3.6, -1.6, 10, 1.2, 4.8, BACK, { ry = s * -18 })
	end)
	k:Group("Cap", "Front", 0, 6.3, -13.4)
	k:Box("Cap", "CapBand", 0, 7, -13.6, 6, 1.4, 5.6, NAVY)
	k:Box("Cap", "CapTop", 0, 8.6, -13.5, 7.6, 2.1, 6.9, C.White)
	k:Box("Cap", "CapPeak", 0, 6.7, -17.2, 5.6, 0.6, 2.4, C.Ink, { rx = 8 })
	k:Box("Cap", "CapBadge", 0, 7.8, -16.7, 1.7, 2, 0.9, GOLD)
	k:Group("Back", nil, 0, 0, 7)
	k:Box("Back", "Body", 0, 0.3, 12, 10.6, 7.8, 10.6, BLUE)
	k:Box("Back", "WBack", 0, 4.5, 11.6, 8, 1.1, 9.4, BACK)
	k:Box("Back", "WBelly", 0, -3.7, 11.6, 8.8, 1.4, 10, BELLY)
	k:Group("Tail", "Back", 0, 0.6, 16.6)
	k:Box("Tail", "Body", 0, 0.8, 20.4, 6, 4.4, 8, BLUE)
	k:Group("Fluke", "Tail", 0, 1, 23.6)
	k:Mirror(function(s)
		k:Box("Fluke", "WBack", s * 4.9, 1.1, 26, 9.8, 1.3, 5, BACK, { ry = s * -24 })
		k:Box("Fluke", "Body", s * 9.6, 1.1, 28.6, 4.2, 1.1, 3.4, BLUE, { ry = s * -44 })
	end)
end
function Show.Props.Geyser(k) -- from the ground up
	k:Box(nil, "Jet", 0, 5, 0, 2, 10, 2, WATER)
	k:Box(nil, "Jet", 0, 1.2, 0, 3.4, 2.4, 3.4, FOAM)
	k:Round(3, 2.5, function(_, a, x, z) k:Box(nil, "Jet", x, 10, z, 1.7, 1.5, 4.4, FOAM, { ry = a, rx = 26 }) end)
end

function Show.Props.Shade(k) -- its shadow on the lane, as long and wide as what it falls on
	local o = { transp = 0.35, shadow = false }
	k:Box(nil, "Shade", 0, 0.3, -2, 13, 0.12, 27, NAVY, o)
	k:Box(nil, "Shade", 0, 0.3, -17.2, 10, 0.12, 3.4, NAVY, o)
	k:Box(nil, "Shade", 0, 0.3, 14.5, 7.4, 0.12, 6, NAVY, o)
	k:Mirror(function(e)
		k:Box(nil, "Shade", e * 10.4, 0.3, -5.6, 7.8, 0.12, 4.6, NAVY, { transp = 0.35, shadow = false, ry = e * -18 })
		k:Box(nil, "Shade", e * 5.2, 0.3, 20, 9.2, 0.12, 4.4, NAVY, { transp = 0.35, shadow = false, ry = e * -24 })
	end)
end

---------------------------------------------------------------- where it is
function Show.Setup(s)
	s.Geysers = {}
	s.In = s.State.Away and 0 or 1 -- its front: 1 in the tub, 0 out in the lane
	s.Wag, s.Slap = 0, 0
end

local function flatUnit(v, or_)
	v = V3(v.X, 0, v.Z)
	return v.Magnitude > 0.1 and v.Unit or or_
end

local function whale(s)
	local w = s.Whale
	if not w then
		w = { A = s:Actor("Whale", 1 / s.Scale), Y = DEEP, Face = V3(0, 0, -1), NextRing = 0, NextTurf = 0 }
		if w.A then w.A.Clear = { At = V3(0, 0, 0), R = 30 } end -- (it lands on whoever stands in the lane)
		s.Whale = w
	end
	return w
end

local function splash(s, at, n, size, speed)
	s:Burst(at + UP * 0.8, SPLASH, n, { Speed = speed or 18, Up = 2, Size = size or 1, Life = 0.85, Ground = at.Y })
end

local function leg(s, from, to, seconds, k, deep)
	local w = whale(s)
	w.Leg = { From = from, To = to, T0 = s.At, D = seconds, K = k or 0.5, Deep = deep }
	w.Jump, w.Free, w.Leap = nil, nil, nil
end

---------------------------------------------------------------- from the act
function Show.On.Dive(s, to, seconds)
	s:Sound("WhaleDive")
	s:Sound("WhaleSong")
	local rim = s:Point(nil, -0.32, 2, -0.6)
	s:Later(0.3, function() splash(s, rim, 8, 0.7, 12) end)
	leg(s, s:Floor(0, 6), to, seconds, 1, true)
end
function Show.On.Swim(s, from, to, seconds, k, deep)
	leg(s, from, to, seconds, k, deep == true)
end
function Show.On.Blow(s, at, n)
	s:Sound("WhaleBlow", at)
	s.Cap = s.At
	s:Ring(at, s.A.BlowRadius * 1.15, 0.35, FOAM, 1.6)
	splash(s, at, n > 0 and 14 or 8, 0.8, 16)
	table.insert(s.Geysers, { A = s:Actor("Geyser", 1 / s.Scale), At = at, T0 = s.At })
end
function Show.On.Jump(s, from, mid, dir, under, air)
	local w = whale(s)
	local start = mid - dir * RUN
	start = s:Ground(start.X, start.Z)
	w.Leg, w.Free, w.Leap = nil, nil, nil
	w.Jump = { From = V3(w.Pos and w.Pos.X or from.X, start.Y + DEEP, w.Pos and w.Pos.Z or from.Z), Start = start, Mid = mid, Dir = dir, T0 = s.At, Under = under, Air = air }
	s:Sound("WhaleRumble", start)
	s:Shake(0.3, under)
	s:Later(under, function()
		s:Sound("WhaleLeap", start)
		s:Shake(0.6, 0.35, start)
		s:Ring(start, 17, 0.45, FOAM, 3)
		for i = 1, 5 do
			local a = i * 1.257
			splash(s, start + V3(cos(a), 0, sin(a)) * 6, 9, 1.4, 25)
			s:Dust(start + V3(cos(a), 0.3, sin(a)) * 6, 1, FOAM, 5)
		end
	end)
end
function Show.On.Flop(s, at, dir, _)
	s:Sound("WhaleFlop", at)
	s:Shake(1, 0.6, at)
	s.Slap = s.At
	local side = V3(-dir.Z, 0, dir.X)
	for i = -3, 3 do
		for _, e in ipairs({ -1, 1 }) do
			local p = at + dir * i * 7 + side * e * 8.5
			p = s:Ground(p.X, p.Z)
			splash(s, p, 7, 1.5, 24)
			s:Dust(p + UP * 1.5, 1, i % 2 == 0 and FOAM or WATER, 6.5)
		end
	end
	s:Ring(at, s.A.SplashRadius, 0.55, WATER, 5)
	s:Ring(at, s.A.SplashRadius * 0.85, 0.65, FOAM, 2.5)
end
-- piloted
function Show.On.Steer(s, at, yaw)
	local w = whale(s)
	w.Leg, w.Jump, w.Leap = nil, nil, nil
	w.Free = { At = at, Yaw = yaw, T = s.At }
	s:Sound("WhaleSong")
end
function Show.On.Track(s, at, yaw)
	local w = whale(s)
	if w.Leap and s.At < w.Leap.T0 then return end
	if w.Leap then w.Turned = nil end
	w.Leg, w.Jump, w.Leap = nil, nil, nil
	w.Free = { At = at, Yaw = yaw, T = s.At }
end
function Show.On.Bump(s, at, n)
	for i = 1, math.min(n, 4) do
		local a = i * 2.4 + at.X
		splash(s, at + V3(cos(a), 0, sin(a)) * 3.5, 4, 0.7, 13)
	end
end
function Show.On.Leap(s, hole, yaw, under, lands)
	local w = whale(s)
	local dir = V3(-sin(yaw), 0, -cos(yaw))
	w.Leg, w.Jump, w.Free = nil, nil, nil
	w.Leap = { Hole = hole, Dir = dir, Yaw = yaw, T0 = s.At + under, Under = under, From = w.Pos or hole + UP * SUNK, Lands = lands }
	s:Sound("WhaleRumble", hole)
	s:Shake(0.3, under)
	s:Later(under, function()
		s:Sound("WhaleLeap", hole)
		s:Shake(0.6, 0.35, hole)
		s:Ring(hole, 17, 0.45, FOAM, 3)
		for i = 1, 5 do
			local a = i * 1.257
			splash(s, hole + V3(cos(a), 0, sin(a)) * 6, 9, 1.4, 25)
			s:Dust(hole + V3(cos(a), 0.3, sin(a)) * 6, 1, FOAM, 5)
		end
	end)
end
-- into the mouth, and out of the hole in its back
local MOUTH = 0.34 -- of the time
function Show.On.Gulp(s, models, lands, times)
	local w = whale(s)
	local L = w.Leap
	if L then L.Full = #models end
	for i, m in ipairs(models) do
		local land, secs, out = lands[i], times[i], nil
		s:Carry(m, secs, function(k, t, h)
			local a = w.A
			if not a or not a.CF then return nil end
			if k < MOUTH then
				local e = math.min(t / 0.12, 1)
				return e < 1 and a.CF * CF((i % 3 - 1) * 2.4, -1.5, -20 + 8 * e) * ANG(t * 20, 0, 0) or nil
			end
			out = out or a.CF * V3(0, 6, -2)
			local u = (k - MOUTH) / (1 - MOUTH)
			local to = land + UP * (h.Mid or 1.2)
			return CF(out:Lerp(to, u) + UP * (4 * 13 * u * (1 - u))) * ANG(t * (9 + i), i, 0)
		end)
	end
	s:Later(times[1] * MOUTH, function()
		s:Sound("WhaleBlow")
		s.Cap = s.At
		if w.A and w.A.CF then splash(s, w.A.CF * V3(0, 7, -2), 12, 0.9, 20) end
	end)
end
function Show.On.Fall(s, mid, yaw, seconds)
	local w = whale(s)
	local L = w.Leap
	if not L then
		Show.On.Leap(s, mid, yaw, 0)
		L = w.Leap
	end
	L.Fall = { T0 = s.At, D = seconds, Mid = mid, From = w.Pos or mid + UP * HIGH, Pitch = L.Pitch or 0 }
	s:Sound("WhaleSong", nil, { Speed = 1.5, Volume = 0.6 })
end
function Show.On.Home(s, from, seconds)
	leg(s, from, s:Floor(0, 6), seconds, 0.02, true)
	s:Sound("WhaleSong")
end

---------------------------------------------------------------- every frame
local function put(a, at, face, pitch, roll) a.CF = CFrame.lookAt(at, at + face) * ANG(pitch, 0, roll or 0) end

local function bend(a, front, back, tail, flap, now)
	local G = a.Groups
	G.Front.CF = ANG(rad(front), 0, 0)
	G.Back.CF = ANG(rad(back), 0, 0)
	G.Tail.CF = ANG(rad(tail), 0, 0)
	G.Fluke.CF = ANG(rad(tail * 0.8), 0, 0)
	local f = sin(now * 8) * rad(flap)
	G.FlipR.CF, G.FlipL.CF = ANG(0, 0, f - rad(10)), ANG(0, 0, rad(10) - f)
end

local function swims(s, w, now)
	local l, a = w.Leg, w.A
	local u = math.clamp((now - l.T0) / l.D, 0, 1)
	local d = l.To - l.From
	local e = u * u * (3 - 2 * u) * 0.5 + u * 0.5
	local p = l.From + d * e
	-- it turns while it is under, comes up to blow, and goes under again
	local dive = math.max(0, 1 - u / 0.2, (u - 0.82) / 0.18)
	local up = l.Deep and 0 or math.exp(-((u - l.K) / 0.2) ^ 2)
	local y = (l.Deep and DEEP or SUNK + (SHOWS - SUNK) * up) - 5 * dive * (l.Deep and 0 or 1)
	w.Y += (y - w.Y) * 0.25
	if u < 0.25 or not w.Turned then w.Face = flatUnit(d, w.Face) end
	w.Turned = true
	local low = s:Ground(p.X, p.Z)
	w.Pos = V3(p.X, low.Y + w.Y, p.Z)
	put(a, w.Pos, w.Face, rad(9) * cos(now * 5) * (0.4 + up), rad(3) * sin(now * 3))
	bend(a, 5 * sin(now * 5 + 1), 9 * sin(now * 5 - 0.8), 20 * sin(now * 5 - 1.6), 22, now)
	-- the lawn runs off it
	local nose = low + w.Face * 15
	s:Spot("Pool", low + w.Face * 2, 12, WATER, 0.45 + (l.Deep and 0.35 or 0.1 * dive))
	s:Spot("Foam", low + w.Face * 2, 13.4 + 0.5 * sin(now * 9), FOAM, 0.45 + (l.Deep and 0.4 or 0), 11.8)
	if now > w.NextRing then
		w.NextRing = now + 0.24
		s:Ring(low - w.Face * 6, 15, 0.7, TURF, 1.1)
	end
	if not l.Deep and now > w.NextTurf then
		w.NextTurf = now + 0.07
		w.No = (w.No or 0) + 1
		local e_ = w.No % 2 == 0 and 1 or -1
		local side = V3(-w.Face.Z, 0, w.Face.X) * e_
		s:Cube(nose + side * 5 + UP * 0.5, 0.7 + 0.5 * ((w.No * 0.37) % 1), SPLASH[w.No % 4 + 1], 0.6, { V = side * 12 + UP * 11 + w.Face * 5, G = 48, Spin = 2 })
	end
end

local function jumps(s, w, now)
	local j, a = w.Jump, w.A
	local t = now - j.T0
	local dir = j.Dir
	w.Face = dir
	if t < j.Under then
		-- the ground swells where it is going to come out
		local k = t / j.Under
		w.Pos = j.From:Lerp(j.Start + UP * -20, k * k * (3 - 2 * k))
		put(a, w.Pos, dir, rad(58) * k)
		bend(a, 0, 4, 6, 10, now)
		s:Spot("Pool", j.Start + dir * 5, 5 + 9 * k, WATER, 0.5 - 0.2 * k)
		s:Spot("Foam", j.Start + dir * 5, 6 + 10 * k + sin(now * 30), FOAM, 0.35, 5 + 9 * k)
		if now > w.NextTurf then
			w.NextTurf = now + 0.03
			w.No = (w.No or 0) + 1
			local b, r = w.No * 2.4, 12 * k * ((w.No * 0.618) % 1)
			s:Cube(j.Start + dir * 5 + V3(cos(b) * r, 0.4, sin(b) * r), 0.8, SPLASH[w.No % 4 + 1], 0.5, { V = UP * (9 + 16 * k), G = 60, Spin = 1 })
		end
		return
	end
	local u = (t - j.Under) / j.Air
	if u < 1 then
		local from, to = j.Start + UP * -20, j.Mid + UP * LIES
		w.Pos = from:Lerp(to, u) + UP * 4 * HIGH * u * (1 - u) * (1 + 0.2 * (1 - u))
		-- up like a rocket, over, and flat as a board
		local pitch = 60 * (1 - u) ^ 1.25 - 12 * sin(math.min(u * 1.25, 1) * math.pi)
		put(a, w.Pos, dir, rad(pitch), rad(24) * sin(u * math.pi) * sin(u * 5))
		bend(a, -10 * sin(u * math.pi) + 10 * u, 16 * sin(u * math.pi) - 10 * u, 22 * sin(u * math.pi) - 14 * u, 30, now)
		for i = -1, 1 do
			s:Spot("Shade" .. i, j.Mid + dir * i * 14 + UP * 0.02 * i, 8.5 * (0.35 + 0.65 * u), NAVY, 0.75 - 0.25 * u)
		end
		s:Spot("Pool", j.Start + dir * 5, 14 * (1 - 0.6 * u), WATER, 0.35 + 0.5 * u)
		s:Spot("Foam", j.Start + dir * 5, 16 + 6 * u, FOAM, 0.4 + 0.55 * u, 14 + 7 * u)
		if now > w.NextTurf then
			w.NextTurf = now + 0.035
			w.No = (w.No or 0) + 1
			local z = -18 + 40 * ((w.No * 0.618) % 1)
			s:Cube(a.CF * V3((w.No % 3 - 1) * 5, -5, z), 0.8 + 0.6 * ((w.No * 0.37) % 1), w.No % 3 == 0 and FOAM or WATER, 0.7, { V = UP * 2, G = 55, Spin = 1 })
		end
		return
	end
	-- it lies there, shakes, and goes under head first
	for i = -1, 1 do s:Spot("Shade" .. i) end
	local v = t - j.Under - j.Air
	local lie = s.A.Lie
	local out = math.exp(-v * 7)
	local k = math.clamp((v - lie * 0.4) / (lie * 0.6), 0, 1)
	w.Pos = j.Mid + UP * (LIES + 1.6 * sin(v * 24) * out - 19 * k * k) + dir * 13 * k
	w.Y = DEEP
	put(a, w.Pos, dir, rad(-26) * k, rad(4) * sin(v * 20) * out)
	bend(a, 9 * out - 12 * k, -14 * out - 16 * k, -20 * out - 24 * k + 14 * sin(now * 12) * k, 40 * out + 8, now)
	s:Spot("Pool", j.Mid, 19, WATER, math.min(0.35 + 0.5 * v / lie, 0.9))
	s:Spot("Foam", j.Mid, 20 + 5 * v, FOAM, math.min(0.4 + 0.6 * v / lie, 0.95), 18.5 + 5 * v)
end

-- piloted: the cap glides where they steer it; on the pilot's own screen it is all of it, deep down (Mine)
local function swimsFree(s, w, now, dt)
	local f, m, a = w.Free, w.Mine, w.A
	local x, z, yaw, want
	if m then
		x, z, yaw, want = m.X, m.Z, m.Yaw, -s.A.Pilot.Deep
	else
		local dir = V3(-sin(f.Yaw), 0, -cos(f.Yaw))
		local at = f.At + dir * s.A.Pilot.Speed * math.min(now - f.T, 0.5)
		local was = w.Pos or at
		local k = 1 - math.exp(-9 * dt)
		x, z, yaw, want = was.X + (at.X - was.X) * k, was.Z + (at.Z - was.Z) * k, f.Yaw, SUNK
	end
	local dir = V3(-sin(yaw), 0, -cos(yaw))
	local old = w.Face
	w.Face = m and dir or flatUnit(old:Lerp(dir, 1 - math.exp(-8 * dt)), dir)
	local turn = math.clamp((old.X * dir.Z - old.Z * dir.X) / math.max(dt, 1e-3), -3, 3)
	w.Bank = (w.Bank or 0) + (turn - (w.Bank or 0)) * (1 - math.exp(-6 * dt))
	w.Y += (want - w.Y) * (1 - math.exp(-5 * dt))
	local low = s:Ground(x, z)
	w.Pos = V3(x, low.Y + w.Y, z)
	put(a, w.Pos, w.Face, rad(7) * cos(now * 5), -rad(9) * w.Bank)
	bend(a, 5 * sin(now * 5 + 1), 9 * sin(now * 5 - 0.8), 20 * sin(now * 5 - 1.6), 22, now)
	if m then return end
	s:Spot("Pool", low + w.Face * 2, 12, WATER, 0.45)
	s:Spot("Foam", low + w.Face * 2, 13.4 + 0.5 * sin(now * 9), FOAM, 0.45, 11.8)
	if now > w.NextRing then
		w.NextRing = now + 0.24
		s:Ring(low - w.Face * 6, 15, 0.7, TURF, 1.1)
	end
	if now > w.NextTurf then
		w.NextTurf = now + 0.07
		w.No = (w.No or 0) + 1
		local side = V3(-w.Face.Z, 0, w.Face.X) * (w.No % 2 == 0 and 1 or -1)
		s:Cube(low + w.Face * 15 + side * 5 + UP * 0.5, 0.7 + 0.5 * ((w.No * 0.37) % 1), SPLASH[w.No % 4 + 1], 0.6, { V = side * 12 + UP * 11 + w.Face * 5, G = 48, Spin = 2 })
	end
end

-- its shadow, as big as what it falls on
local function shade(s, w, at, dir, size, colour)
	local e = w.Shade
	if not at then
		if e then s:Free(e) end
		w.Shade, w.ShadeIs = nil, nil
		return
	end
	if not e then
		e = s:Actor("Shade", 1 / s.Scale)
		w.Shade = e
		if not e then return end
	end
	if w.ShadeIs ~= colour then
		w.ShadeIs = colour
		s:Colour("Shade", colour, e)
	end
	e.Size, e.CF = size, CFrame.lookAt(at, at + dir)
end

local function leaps(s, w, now)
	local L, a, P = w.Leap, w.A, s.A.Pilot
	local dir, u = L.Dir, now - L.T0
	w.Face = dir
	if u < 0 then
		-- up it comes: the ground swells
		local k = math.clamp(1 + u / math.max(L.Under, 0.01), 0, 1)
		w.Pos = L.From:Lerp(L.Hole + UP * -20 - dir * 6, k * k * (3 - 2 * k))
		put(a, w.Pos, dir, rad(62) * k)
		bend(a, 0, 4, 6, 10, now)
		s:Spot("Pool", L.Hole, 5 + 9 * k, WATER, 0.5 - 0.2 * k)
		s:Spot("Foam", L.Hole, 6 + 10 * k + sin(now * 30), FOAM, 0.35, 5 + 9 * k)
		return
	end
	local F = L.Fall
	local v = F and now - F.T0 - F.D or -1
	if v < 0 then
		local at = L.Hole + dir * WhaleDive.Far(P, u)
		local k = math.min(u / P.Air, 1)
		if F then -- (flat as a board, all of it at once)
			local e = math.clamp((now - F.T0) / F.D, 0, 1)
			w.Pos = F.From:Lerp(F.Mid + UP * LIES, 1 - (1 - e) * (1 + 0.9 * e))
			w.Pos = V3(w.Pos.X, F.From.Y + (F.Mid.Y + LIES - F.From.Y) * e * e, w.Pos.Z)
			put(a, w.Pos, dir, F.Pitch * (1 - e))
			bend(a, 14 * (1 - e), -10 * (1 - e), -20 * (1 - e), 46, now)
			at = F.Mid
		else
			if L.Lands then -- (the castle in the way: it drifts over to where it will lie, over its shadow)
				local lie = WhaleDive.At(P, L.Lands, u) - L.Hole - dir * WhaleDive.Lands(P, u)
				L.Aside = (L.Aside or V3()):Lerp(V3(lie.X, 0, lie.Z), 1 - math.exp(-5 * math.min(now - (L.AsideAt or now), 0.1)))
				L.AsideAt = now
				at += L.Aside
			end
			w.Pos = V3(at.X, L.Hole.Y + WhaleDive.High(P, u), at.Z) - dir * 12 * math.max(1 - u / 0.4, 0)
			L.Pitch = rad(62 * math.max(1 - u / 0.7, 0) ^ 1.2 - 10 * math.sin(math.min(k * 1.3, 1) * math.pi) * k)
			put(a, w.Pos, dir, L.Pitch, rad(7) * sin(u * 5))
			bend(a, -8 * sin(k * math.pi) + 8 * k, 15 * sin(k * math.pi), 22 * sin(u * 6), 34, now)
		end
		local jaw = L.Full and u < 0.3 and 1 - (u / 0.3) ^ 3 or not L.Full and u < 0.12 and 0.5 or 0
		a.Groups.Jaw.CF = ANG(rad(-34) * jaw, 0, 0)
		shade(s, w, L.Shade or s:Ground(at.X, at.Z), dir, math.clamp(0.5 + u * 1.4, 0.5, 1), w.Gold and GOLD or NAVY)
		s:Spot("Pool", L.Hole, 14 * math.max(1 - 0.5 * u, 0.1), WATER, math.min(0.35 + 0.4 * u, 0.95))
		s:Spot("Foam", L.Hole, 16 + 6 * u, FOAM, math.min(0.4 + 0.5 * u, 0.98), 14 + 7 * u)
		if now > w.NextTurf then
			w.NextTurf = now + 0.035
			w.No = (w.No or 0) + 1
			s:Cube(a.CF * V3((w.No % 3 - 1) * 5, -5, -18 + 40 * ((w.No * 0.618) % 1)), 0.8 + 0.6 * ((w.No * 0.37) % 1), w.No % 3 == 0 and FOAM or WATER, 0.7, { V = UP * 2, G = 55, Spin = 1 })
		end
		return
	end
	-- it lies there, shakes, and goes under head first
	shade(s, w)
	local lie, out = P.Lie, math.exp(-v * 9)
	local k = math.clamp((v - lie * 0.25) / (lie * 0.75), 0, 1.6)
	w.Pos = F.Mid + UP * (LIES + 1.8 * sin(v * 26) * out - 17 * math.min(k, 1) ^ 2) + dir * P.Past * math.min(k, 1)
	w.Y = w.Pos.Y - F.Mid.Y
	put(a, w.Pos, dir, rad(-26) * math.sin(math.min(k, 1) * math.pi * 0.8), rad(4) * sin(v * 20) * out)
	bend(a, 9 * out - 12 * k, -14 * out - 16 * k, -20 * out - 24 * k + 14 * sin(now * 12) * k, 40 * out + 8, now)
	s:Spot("Pool", F.Mid, 19, WATER, math.min(0.35 + 0.5 * v / lie, 0.9))
	s:Spot("Foam", F.Mid, 20 + 5 * v, FOAM, math.min(0.4 + 0.6 * v / lie, 0.95), 18.5 + 5 * v)
end

local function free(s)
	local w = s.Whale
	if not w then return end
	if w.Shade then s:Free(w.Shade) end
	s:Free(w.A)
	s.Whale = nil
	for _, n in ipairs({ "Pool", "Foam", "Shade-1", "Shade0", "Shade1" }) do s:Spot(n) end
end

function Show.Step(s, dt, now)
	local away = s.State.Away == true
	local w = s.Whale
	if w then
		if not away and not w.Mine and (not w.Leg or now - w.Leg.T0 > w.Leg.D) or away and w.Leg and now - w.Leg.T0 > w.Leg.D + 4 then
			free(s)
			w = nil
		elseif w.A then
			if not w.Leap or w.Leap.Fall then w.A.Groups.Jaw.CF = CFrame.identity end
			if not w.Leap and w.Shade then shade(s, w) end
			if w.Leap then leaps(s, w, now) elseif w.Mine or w.Free then swimsFree(s, w, now, dt) elseif w.Jump then jumps(s, w, now) elseif w.Leg then swims(s, w, now) end
			-- the cap goes up with what it blows
			local c = s.Cap and now - s.Cap or 9
			w.A.Groups.Cap.CF = c < 0.7 and CF(0, 9 * sin(c / 0.7 * math.pi), 2) * ANG(0, c * 7, rad(14) * sin(c * 14)) or ANG(rad(2) * sin(now * 5), 0, rad(3) * sin(now * 4))
			if w.Pos then s.Big = { At = w.Pos, R = 30 } end
		end
	else
		s.Big = nil
	end
	for i = #s.Geysers, 1, -1 do
		local e = s.Geysers[i]
		local t = now - e.T0
		if not e.A or t > 0.75 then
			s:Free(e.A)
			table.remove(s.Geysers, i)
		else
			local k = math.min(t / 0.14, 1)
			e.A.Size = 0.35 + 0.65 * k
			e.A.CF = CF(e.At + UP * (-11 * (1 - k) - 13 * math.max(0, (t - 0.42) / 0.33) ^ 2 + 0.4 * sin(now * 40))) * ANG(0, t * 3, 0)
		end
	end

	-- the tub: its front goes down and comes up again; the tail stays
	local G, f = s.Groups, s.Scale
	local was = s.In
	s.In += math.clamp((away and 0 or 1) - s.In, -dt * 2.2, dt * 2.2)
	if was < 0.5 and s.In >= 0.5 then
		s:Sound("WhaleDive")
		splash(s, s:Point(nil, -0.32, 2, -0.6), 8, 0.7, 12)
	end
	local e = s.In * s.In * (3 - 2 * s.In)
	local breath = sin(now * 1.7)
	G.Up.Size = e < 0.03 and 0 or 0.4 + 0.6 * e
	G.Up.CF = CF(0, (-1.7 * (1 - e) + 0.07 * breath) * f, 0) * ANG(rad(3) * breath + rad(-24) * (1 - e), rad(5) * sin(now * 0.6), rad(3) * sin(now * 1.1))
	G.FlipL.CF, G.FlipR.CF = ANG(0, 0, rad(7) * sin(now * 2.3)), ANG(0, 0, rad(-12) * math.max(0, sin(now * 0.9)) * sin(now * 9))
	for _, n in ipairs({ "FlipL", "FlipR", "Cap" }) do G[n].Size = G.Up.Size end
	G.Cap.CF = CF(0, 0.05 * f * math.abs(breath), 0)
	-- it blows a little every few seconds, so that you know it is alive
	local b = (now * 0.4) % 1
	G.Spout.Size = e > 0.95 and (b < 0.45 and 0.35 + 0.65 * sin(b / 0.45 * math.pi) or 0.3) or 0
	-- (it wags as it swims, stands up straight when it jumps, and slaps the rim when it lands)
	local hits = s.Slap and math.max(0, 1 - (now - s.Slap) / 0.5) or 0
	local up = w and w.Jump and now - w.Jump.T0 > w.Jump.Under and now - w.Jump.T0 < w.Jump.Under + w.Jump.Air
		or w and w.Leap and now > w.Leap.T0 and not w.Leap.Fall
	s.Wag += dt * (away and 9 or 2.4)
	s.Rise = (s.Rise or 0) + ((up and 1 or 0) - (s.Rise or 0)) * math.min(dt * 8, 1)
	G.Fluke.CF = ANG(rad(away and 9 or 4) * sin(s.Wag), 0, rad(away and 15 or 6) * sin(s.Wag * 0.5) + rad(14) * s.Rise - rad(46) * hits * hits)
	G.Fin.CF = ANG(rad(away and 30 or 12) * sin(s.Wag - 1), 0, rad(5) * sin(s.Wag * 0.5 + 1))
	G.Foam.CF = CF(0, 0.03 * f * sin(now * 5), 0)
	if away and now > (s.NextDrip or 0) then
		s.NextDrip = now + 0.3
		s:Cube(s:Point("Foam", 0.9 * sin(now * 7), 1.9, 0.9 * cos(now * 5)), 0.35, FOAM, 0.4, { V = UP * 9, G = 45, Spin = 1 })
	end
end

function Show.Cleanup(s)
	free(s)
	WhaleSea.Free(s)
	for _, e in ipairs(s.Geysers) do s:Free(e.A) end
	table.clear(s.Geysers)
end

return Show
