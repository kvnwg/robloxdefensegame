-- Instant Replay: its reel eyes turn, it cranks itself and films the fight. Old footage: a viewfinder snaps round a crowd, and out of the
-- light come the same monsters as they were a moment ago, running after themselves till they crash into their own backs. Then a clapperboard
-- as big as a house: the reels whirl backwards, clap! The lights go down, the picture has the holes of a film along its edges, and everything the castle did in
-- the last seconds happens again in light, on the same spots.
-- From the act (Services.Acts.InstantReplay): Echo, Crash, Replay, Flash (listed there). The filming itself: TurretFx.Replay.
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local hex = Color3.fromHex
local UP = Vector3.yAxis
local INK, WHITE, IVORY, RED = hex("1d1a26"), hex("ffffff"), hex("fff1d6"), hex("ff3b3b")
local GOLD, AMBER, LAMP = hex("ffc64d"), hex("d9731a"), hex("cfefff")
local BLUE, PALE = hex("3f7dff"), hex("e2f6ff")
local AGO = 1.7        -- seconds: how old the old footage is
local BOARD = 1.7      -- how big the clapperboard is (1: 14 studs wide)
local FAR = 32         -- studs from the turret the clapperboard hangs, at least
local PINK, CREAM = hex("ff5fa2"), hex("fff8e8")
local TAKE = { { BLUE, PALE }, { PINK, hex("ffe0ee") }, { hex("ff9d1f"), hex("fff0b0") } } -- the light of take 1, 2 and 3 (somebody is behind the camera)
local HIGH, SINK = 15, 1.15 -- studs: how tall a letter of THE END is; seconds it stands there once THE has landed

local Show = { On = {}, Props = {}, Wide = 125 }

function Show.Props.Clapper(k) -- 14 studs wide, its hinge on the left; you see its face from +Z (and the stripes from both sides)
	k:Box(nil, "Slate", 0, -3.6, 0, 14, 7, 0.8, INK)
	k:Box(nil, "Line", 0, -3.4, 0.42, 12.6, 0.3, 0.2, IVORY)
	k:Box(nil, "Line", -2, -5.2, 0.42, 0.3, 3.2, 0.2, IVORY)
	k:Box(nil, "Play", 3.1, -5.2, 0.42, 2, 2, 0.3, RED, { rz = 45, glow = true })
	for i = -1, 1 do k:Box(nil, "Stripe", i * 4.4, -0.9, 0, 2, 1.5, 1, WHITE, { rz = -24 }) end
	k:Group("Stick", nil, -6.8, 0.2, 0)
	k:Box("Stick", "Stick", 0, 0.9, 0, 14, 1.5, 0.9, INK)
	for i = -1, 1 do k:Box("Stick", "Stripe", i * 4.4, 0.9, 0, 2, 1.3, 1.1, WHITE, { rz = 24 }) end
end

-- THE END: its letters, 10 wide and 15 high, standing on 0, their face to +Z. Dark behind, cream in front.
local LETTERS = {
	T = { { 0, 13, 10, 4 }, { 0, 5.6, 4, 11.2 } },
	H = { { -3.3, 7.5, 3.6, 15 }, { 3.3, 7.5, 3.6, 15 }, { 0, 7.5, 4, 3.6 } },
	E = { { -3.3, 7.5, 3.6, 15 }, { 1.2, 13.2, 7.6, 3.6 }, { 0.6, 7.5, 6, 3.2 }, { 1.2, 1.8, 7.6, 3.6 } },
	N = { { -3.5, 7.5, 3.2, 15 }, { 3.5, 7.5, 3.2, 15 }, { 0, 7.5, 3.4, 14.4, 27 } },
	D = { { -3.3, 7.5, 3.6, 15 }, { 0.2, 13.3, 5.6, 3.4 }, { 0.2, 1.7, 5.6, 3.4 }, { 3.5, 7.5, 3.2, 10.4 } },
}
for name, bars in pairs(LETTERS) do
	Show.Props["Letter" .. name] = function(k)
		for _, b in ipairs(bars) do
			k:Box(nil, "Back", b[1], b[2], -0.9, b[3] + 1.4, b[4] + 1.4, 2.6, INK, { rz = b[5] })
			k:Box(nil, "Face", b[1], b[2], 0.9, b[3], b[4], 1.6, CREAM, { rz = b[5], glow = true })
		end
	end
end
function Show.Props.Dot(k) -- over the head of everybody who is on film
	k:Ball(nil, "Ring", 0, 0, 0, 1.7, INK)
	k:Ball(nil, "Red", 0, 0, -0.4, 1.4, RED, { glow = true })
end

local function ease(k) return k * k * (3 - 2 * k) end

function Show.Setup(s)
	s.Reel, s.Speed, s.Mouth = 0, 1, 0
end

---------------------------------------------------------------- the viewfinder
local function finder(s, at, r, seconds)
	if s.Cam and not s.Cam.Till then return end -- (somebody is behind the camera: there is one picture, and it is theirs)
	local d = V3(at.X - s.Hitbox.Position.X, 0, at.Z - s.Hitbox.Position.Z)
	s.Find = { At = at, R = r, Dir = d.Magnitude > 0.5 and d.Unit or V3(0, 0, -1), T0 = s.At, D = seconds }
end

local function corners(s, at, dir, r, wide)
	local side = V3(-dir.Z, 0, dir.X)
	for i = 1, 4 do
		local a, b = i <= 2 and 1 or -1, i % 2 == 0 and 1 or -1
		local c = at + side * (r * a) + dir * (r * 0.9 * b) + UP * 0.5
		s:Rope("Cam" .. i, { c - side * (r * 0.42 * a), c, c - dir * (r * 0.42 * b) }, wide, wide, IVORY, true)
	end
	return side
end

-- somebody is behind the camera: where the picture is, and whether it films
local function drawCam(s, dt, now)
	local c = s.Cam
	if not c then return end
	if c.Till and now > c.Till then
		for i = 1, 4 do s:Rope("Cam" .. i) end
		s:Spot("CamRec")
		s:Beam("CamCone")
		for _, e in pairs(c.Dots) do s:Free(e.A) end
		s.Cam = nil
		return
	end
	c.At = s.Pilot and c.To or c.At:Lerp(c.To, 1 - math.exp(-12 * dt))
	c.Zoom += ((c.Films and 1 or 0) - c.Zoom) * (1 - math.exp(-14 * dt))
	local d = V3(c.At.X - s.Hitbox.Position.X, 0, c.At.Z - s.Hitbox.Position.Z)
	local dir = d.Magnitude > 1 and d.Unit or V3(0, 0, -1)
	local r = s.A.Pilot.Frame * (1.16 - 0.16 * c.Zoom + 0.02 * c.Zoom * sin(now * 9))
	local side = corners(s, c.At, dir, r, s.Pilot and 0.95 or 0.75)
	if c.Films and now % 0.6 < 0.36 then s:Spot("CamRec", c.At + side * (r * 0.84) + dir * (r * 0.72), 1.6, RED, 0) else s:Spot("CamRec") end
	if s.Pilot then s:Beam("CamCone") else
		s:Beam("CamCone", s:Point("Snout", 0, 3.06, -2.2), c.At + UP * 2, 1.6, r * 1.9, LAMP, c.Films and (math.floor(now * 12) % 2 == 0 and 0.72 or 0.78) or 0.9)
	end
	-- the dots (its pilot sees them: TurretPilots.InstantReplay puts them in)
	for m, e in pairs(c.Dots) do
		local root = m.PrimaryPart
		if not root or e.Till and now > e.Till then
			s:Free(e.A)
			c.Dots[m] = nil
		elseif e.A then
			local k = math.min((now - e.T0) / 0.16, 1)
			e.A.Size = e.Size * (k < 1 and 1.5 * k + 0.2 or 1)
			local p = root.Position + UP * (root.Size.Y * 0.5 + 2.4 + 0.25 * sin(now * 6 + e.T0 * 9))
			e.A.CF = CFrame.lookAt(p, p - dir + UP * 0.8)
		end
	end
end
function Show.On.Dot(s, m)
	local a = s.Cam and not s.Cam.Dots[m] and s:Actor("Dot", 0.1)
	if a then s.Cam.Dots[m] = { A = a, T0 = s.At, Size = 0.85 } end
end

local function drawFinder(s, now)
	local f = s.Find
	if not f then return end
	local t = now - f.T0
	if t > f.D then
		for i = 1, 4 do s:Rope("Find" .. i) end
		s:Spot("Rec")
		s:Beam("Cone")
		s.Find = nil
		return
	end
	local inn = ease(math.min(t / 0.22, 1))
	local r = f.R * (1.7 - 0.7 * inn) * (1 + 0.012 * sin(now * 7))
	local side = V3(-f.Dir.Z, 0, f.Dir.X)
	local wide = 0.75 * math.min(1, (f.D - t) / 0.15)
	for i = 1, 4 do
		local a, b = i <= 2 and 1 or -1, i % 2 == 0 and 1 or -1
		local c = f.At + side * (r * 1.3 * a) + f.Dir * (r * b) + UP * 0.5
		s:Rope("Find" .. i, { c - side * (r * 0.42 * a), c, c - f.Dir * (r * 0.42 * b) }, wide, wide, IVORY, true)
	end
	-- the red dot blinks in the corner
	if now % 0.6 < 0.36 then s:Spot("Rec", f.At + side * (r * 1.1) + f.Dir * (r * 0.8), 1.5, RED, 0) else s:Spot("Rec") end
	local lens = s:Point("Snout", 0, 3.06, -2.2)
	s:Beam("Cone", lens, f.At + UP * 2, 1.6, r * 2.1, LAMP, (math.floor(now * 12) % 2 == 0) and 0.7 or 0.76)
end

---------------------------------------------------------------- old footage
function Show.On.Echo(s, list, lead, next)
	local mid, n = Vector3.zero, 0
	for _, m in ipairs(list) do
		if m and m.PrimaryPart then
			mid += m.PrimaryPart.Position
			n += 1
		end
	end
	if n == 0 then return end
	mid = s:Ground(mid.X / n, mid.Z / n)
	finder(s, mid, 11, lead + next * #list + 0.15)
	s.Speed, s.Busy = 5, s.At + lead + next * #list
	s:Sound("ReplayRoll", nil, { Speed = 1.1 })
	for i, m in ipairs(list) do
		if m then
			s:Echo(m, AGO, lead + next * (i - 1), { Dark = BLUE, Light = PALE, Alpha = 0.12, Out = 15, Turn = i * 2.4, Done = function(at)
				if s.Gone then return end
				s:Sound("ReplayBump", at, { Speed = 0.9 + 0.05 * i })
				s:Burst(at, { PALE, BLUE }, 4, { Speed = 17, Up = 1.4, Size = 0.75, Life = 0.6 })
				s:Spark(at, 3, WHITE, 2)
				if i % 2 == 1 then s:Ring(V3(at.X, mid.Y, at.Z), 6, 0.25, PALE, 1.2) end
			end })
		end
	end
end

function Show.On.Crash(s, at)
	at = s:Ground(at.X, at.Z)
	s:Ring(at, s.A.Crash, 0.35, WHITE, 2)
	s:Shake(0.25, 0.2, at)
	s.Bite = s.At
end

---------------------------------------------------------------- the replay
function Show.On.Replay(s, window, clap, plays, mid)
	s:Sound("ReplayRewind", nil, { Speed = 1 })
	s:Lens(clap + plays + 0.45, { Grey = 0.5, Tint = hex("d3dbff"), Contrast = 0.35, Dark = 0.15, Bars = 0.085, Strip = { Back = clap, Speed = 6 } })
	s:Replay(clap, window, plays, { Dark = hex("ff7a00"), Light = hex("ffe27a"), Alpha = 0.06 })
	s.Speed, s.Busy, s.Rewind = 16, s.At + clap + plays, s.At + clap
	s:Free(s.Clapper)
	local d = V3(mid.X - s.Hitbox.Position.X, 0, mid.Z - s.Hitbox.Position.Z)
	local dir = d.Magnitude > 0.5 and d.Unit or V3(0, 0, -1)
	local at = mid + dir * math.max(FAR - d.Magnitude, 0) + UP * 23
	s.Board = { T0 = s.At, Clap = clap, CF = CFrame.lookAt(at, at + dir) }
	s.Clapper = s:Actor("Clapper", BOARD / s.Scale)
	s:Later(clap, function()
		s:Sound("ReplayClap", at)
		s:Shake(0.6, 0.25, mid)
		s:Ring(mid, s.A.Round, 0.4, IVORY, 2.6)
		s:Dust(at - UP * 1, 6, IVORY, 3)
		finder(s, mid, 17, plays)
		s:Sound("ReplayPlay", mid)
	end)
end

function Show.On.Flash(s, at)
	s:Sound("ReplayFlash", at)
	s:Shake(0.7, 0.35, at)
	s:Ring(at, s.A.Round, 0.45, WHITE, 3.4)
	s:Ring(at, s.A.Round * 0.6, 0.55, GOLD, 2)
	s:Burst(at + UP * 2, { WHITE, GOLD, INK }, 15, { Speed = 34, Up = 1.8, Size = 1, Life = 0.9, Ground = at.Y })
	s:Spark(at + UP * 3, 8, WHITE, 4)
	s.Bite = s.At
end

---------------------------------------------------------------- somebody is behind the camera
function Show.On.Frame(s, at, films) -- (nil: nobody is there any more)
	local c = s.Cam
	if not at then
		if c then c.Till = s.At end
		return
	end
	if not c or c.Till then
		if c then for _, e in pairs(c.Dots) do s:Free(e.A) end end
		c = { At = at, Dots = {}, Zoom = 0 }
		s.Cam = c
		if s.Find then s.Find.D = 0 end -- (its own picture goes: this one is yours)
	end
	if films and not c.Films then s:Sound("ReplayRoll", nil, { Speed = 1.25, Volume = 0.6 }) end
	c.To, c.Films = at, films
	s.Speed, s.Busy = films and 9 or 2, s.At + 0.6
end

-- cut: the clapperboard over the picture
function Show.On.Clap(s, at)
	local c = s.Cam
	if c then c.Films = false end
	local d = V3(at.X - s.Hitbox.Position.X, 0, at.Z - s.Hitbox.Position.Z)
	local dir = d.Magnitude > 0.5 and d.Unit or V3(0, 0, -1)
	local p = at + dir * 9 + UP * 15
	s:Free(s.Clapper)
	s.Board = { T0 = s.At, Clap = 0.13, CF = CFrame.lookAt(p, p + dir), Size = 0.95 }
	s.Clapper = s:Actor("Clapper", s.Board.Size / s.Scale)
	s.Bite = s.At + 0.13
	s:Later(0.13, function()
		s:Sound("ReplayClap", at, { Speed = 1.15, Volume = 0.8 })
		s:Ring(at, s.A.Pilot.Frame, 0.3, IVORY, 1.8)
		s:Shake(0.2, 0.15, at)
	end)
end

function Show.On.Take(s, at, kind, n, good, runs, long, lit)
	if not s.Pilot then Show.On.Clap(s, at) end
	local P, look = s.A.Pilot, TAKE[kind == 3 and math.clamp(good, 1, 3) or 1]
	local lead = P.Lead - 0.02
	if s.Cam then
		for _, e in pairs(s.Cam.Dots) do e.Till = e.Till or s.At + lead + 0.1 end
	end
	if n == 0 then return end
	s.Speed, s.Busy = 5, s.At + lead + P.Next * #runs
	for i, m in ipairs(runs) do
		if m then
			s:Echo(m, AGO, lead + P.Next * (i - 1), { Dark = look[1], Light = look[2], Alpha = 0.1, Out = 16, Turn = i * 2.4, Done = function(p)
				if s.Gone then return end
				s:Sound("ReplayBump", p, { Speed = 0.9 + 0.05 * i })
				s:Burst(p, look, 4, { Speed = 18, Up = 1.5, Size = 0.8, Life = 0.6 })
				if i % 2 == 1 then s:Ring(V3(p.X, at.Y, p.Z), 6, 0.25, look[2], 1.2) end
			end })
		end
	end
	s:Later(lead + P.Next * #runs, function()
		s:Ring(at, P.Frame, 0.35, WHITE, 2)
		s:Shake(0.3, 0.2, at)
	end)
	-- and what the castle did meanwhile
	if lit then s:Replay(0.2, math.max(long, 0.8), 1.1, { Dark = hex("ff7a00"), Light = hex("ffe27a"), Alpha = 0.06 }) end
end

function Show.On.End(s, at, dir)
	local E, f = s.A.Pilot.The, 1 / s.Scale
	local side = V3(-dir.Z, 0, dir.X)
	s:Sound("ReplayRewind", nil, { Speed = 1.4 })
	s:Lens(E.Fall + E.Top + SINK, { Grey = 0.75, Tint = hex("fff0d8"), Contrast = 0.3, Dark = 0.05, Bars = 0.085, Strip = { Back = 0, Speed = 6 } })
	if s.Fin then for _, l in ipairs(s.Fin.List) do s:Free(l.A) end end
	local list = {}
	for i, name in ipairs({ "E", "N", "D", "T", "H", "E" }) do
		local row, x = i > 3 and 1 or 0, ((i - 1) % 3 - 1) * E.Wide
		list[i] = { A = s:Actor("Letter" .. name, f), P = at + side * x, Y = row * (HIGH + 0.9), Row = row,
			T = s.At + E.Fall + (row == 0 and E.Next * (i - 1) or E.Top + 0.02 * (i - 4)), Turn = (i % 2 == 0 and 1 or -1) * (3 + i) }
	end
	s.Fin = { List = list, Dir = dir, Till = s.At + E.Fall + E.Top + SINK, At = at }
	for i = 1, 3 do
		s:Later(E.Fall + E.Next * (i - 1), function()
			local p = list[i].P
			s:Sound("ReplayClap", p, { Speed = 0.7 + 0.08 * i, Volume = 0.8 })
			s:Ring(p, E.Radius, 0.35, CREAM, 2.4)
			s:Dust(p, 6, IVORY, 3)
			s:Burst(p + UP * 2, { CREAM, GOLD }, 6, { Speed = 24, Up = 1.9, Size = 0.9, Life = 0.8, Ground = p.Y })
			s:Shake(0.5, 0.2, p)
		end)
	end
	s:Later(E.Fall + E.Top, function()
		s:Sound("ReplayFlash", at)
		s:Ring(at, E.Round, 0.45, WHITE, 3.4)
		s:Ring(at, E.Round * 0.6, 0.55, GOLD, 2)
		s:Burst(at + UP * 4, { CREAM, GOLD, WHITE }, 16, { Speed = 36, Up = 2, Size = 1, Life = 1, Ground = at.Y })
		s:Spark(at + UP * 6, 8, WHITE, 4)
		s:Shake(0.9, 0.35, at)
		s.Bite = s.At
	end)
end

local function letters(s, now)
	local e = s.Fin
	if not e then return end
	local after = now - e.Till
	if after > 0.45 then
		for _, l in ipairs(e.List) do s:Free(l.A) end
		s.Fin = nil
		return
	end
	local top = e.List[4].T
	for i, l in ipairs(e.List) do
		if l.A then
			local t = now - l.T
			local high, squash, turn = 0, 1, 0
			if t < 0 then
				high, turn = 150 * (math.min(-t / s.A.Pilot.The.Fall, 1.4)) ^ 1.5, l.Turn * math.min(-t * 5, 1)
			else
				local hit = l.Row == 0 and now > top and math.min(t, now - top) or t -- (squashed again when the others land on them)
				squash = 1 - 0.34 * math.exp(-9 * hit) * cos(hit * 26)
			end
			local y = l.Y * (l.Row == 1 and t >= 0 and squash or 1)
			if after > 0 then -- (they hop off, one after the other)
				local k = math.max(after - 0.03 * i, 0)
				y += 26 * k - 150 * k * k
				turn += l.Turn * 9 * k
			end
			l.A.CF = CFrame.lookAt(l.P + UP * (y + high), l.P + UP * (y + high) + e.Dir) * ANG(0, 0, rad(turn)) -- (+Z, their face, is towards the turret)
			l.A.Size = 1
			l.A.Stretch = V3(1.5 - 0.5 * squash, squash, 1)
		end
	end
end

local function board(s, now)
	local b, a = s.Board, s.Clapper
	if not b then return end
	local t = now - b.T0
	local after = t - b.Clap
	if after > 0.6 then
		s:Free(a)
		s.Board, s.Clapper = nil, nil
		return
	end
	if not a then return end
	local inn = ease(math.min(t / 0.2, 1))
	local out = math.clamp((after - 0.22) / 0.38, 0, 1) ^ 2
	local big = b.Size or BOARD
	a.Size = big * (0.4 + 0.6 * inn)
	-- it drops in, claps, and swings up out of the picture
	a.CF = b.CF * CF(0, 14 * (1 - inn) - (after > 0 and 0.8 * math.max(1 - after / 0.15, 0) or 0) + 26 * out, 0) * ANG(0, 0, rad(-7 * (1 - inn) + 24 * out))
	local open = after < 0 and 34 * inn * (1 - math.clamp((after + 0.09) / 0.09, 0, 1)) or 0
	a.Groups.Stick.CF = ANG(0, 0, rad(open))
end

---------------------------------------------------------------- every frame
function Show.Step(s, dt, now)
	s:Film()
	drawFinder(s, now)
	drawCam(s, dt, now)
	board(s, now)
	letters(s, now)
	local g, sc = s.Groups, s.Scale
	local busy = s.Busy and now < s.Busy
	local back = s.Rewind and now < s.Rewind
	local want = back and -22 or busy and s.Speed or 1.2
	s.Turn = (s.Turn or 1) + (want - (s.Turn or 1)) * math.min(dt * 12, 1)
	s.Reel += s.Turn * dt
	g.ReelL.CF, g.ReelR.CF = ANG(0, 0, s.Reel), ANG(0, 0, s.Reel * 1.13)
	g.Crank.CF = ANG(-s.Reel * 1.4, 0, 0)
	-- it leans in when there is something to see, and shakes while it winds back
	local shiver = back and 0.05 * sin(now * 70) or 0
	g.Head.CF = CF(shiver * sc, (0.05 * sin(now * 2.3) + (busy and 0.04 * sin(now * 24) or 0)) * sc, 0) * ANG(rad(back and 10 or busy and -5 or 0), 0, rad(2.5) * sin(now * 1.3))
	local look = busy and V3(0, -0.12, 0) or V3(0.16 * sin(now * 0.9), 0.1 * sin(now * 1.4), 0)
	g.Pupils.CF = CF(look * sc)
	g.Pupils.Size = back and 0.6 or busy and 1.14 or 1
	g.Pupils.Long = now % 3.1 < 0.11 and 0.12 or nil
	g.Snout.CF = CF(0, 0, (busy and -0.18 - 0.1 * sin(now * 9) or 0) * sc)
	-- the clapperboard chatters
	local bite = s.Bite and now - s.Bite or 9
	local open = bite < 0.12 and 0 or back and 34 or busy and 9 + 7 * sin(now * 18) or 6 + 5 * sin(now * 2.1)
	g.Clap.CF = ANG(0, 0, rad(open))
	g.Tail.CF = ANG(rad(6 * sin(now * 3) - (busy and 14 or 0)), rad(8 * sin(now * 2.2)), 0)
end

function Show.Cleanup(s)
	s:Free(s.Clapper)
	if s.Cam then for _, e in pairs(s.Cam.Dots) do s:Free(e.A) end end
	if s.Fin then for _, l in ipairs(s.Fin.List) do s:Free(l.A) end end
	s.Clapper, s.Board, s.Find, s.Cam, s.Fin = nil, nil, nil, nil, nil
end

return Show
