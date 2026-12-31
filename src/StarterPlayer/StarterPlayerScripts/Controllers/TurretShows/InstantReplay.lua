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

local function ease(k) return k * k * (3 - 2 * k) end

function Show.Setup(s)
	s.Reel, s.Speed, s.Mouth = 0, 1, 0
end

---------------------------------------------------------------- the viewfinder
local function finder(s, at, r, seconds)
	local d = V3(at.X - s.Hitbox.Position.X, 0, at.Z - s.Hitbox.Position.Z)
	s.Find = { At = at, R = r, Dir = d.Magnitude > 0.5 and d.Unit or V3(0, 0, -1), T0 = s.At, D = seconds }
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
	a.Size = BOARD * (0.4 + 0.6 * inn)
	-- it drops in, claps, and swings up out of the picture
	a.CF = b.CF * CF(0, 14 * (1 - inn) - (after > 0 and 0.8 * math.max(1 - after / 0.15, 0) or 0) + 26 * out, 0) * ANG(0, 0, rad(-7 * (1 - inn) + 24 * out))
	local open = after < 0 and 34 * inn * (1 - math.clamp((after + 0.09) / 0.09, 0, 1)) or 0
	a.Groups.Stick.CF = ANG(0, 0, rad(open))
end

---------------------------------------------------------------- every frame
function Show.Step(s, dt, now)
	s:Film()
	drawFinder(s, now)
	board(s, now)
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
	s.Clapper, s.Board, s.Find = nil, nil, nil
end

return Show
