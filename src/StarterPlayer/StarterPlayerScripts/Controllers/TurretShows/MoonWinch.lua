-- Moon Winch: the moon stands over the horizon, asleep, with a chain round its belly. The rabbit runs, the wheel turns, and with every pull
-- it comes nearer over the lane; it wakes up, sees where this is going, and loses stones and dust. Over the crowd the wheel runs away
-- with the rabbit and the moon comes down. It lies there seeing stars, then floats home and goes back to sleep.
-- From the act (Services.Acts.MoonWinch): Pull, Stones, Drop, Land, and the states Down and Night (listed there).
-- Piloted it is a ball that bounces (s.Ball): smaller, until it has bounced high enough to be the whole moon again.
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local UP = Vector3.yAxis

local MOON, PIT = Color3.fromHex("fbf0c4"), Color3.fromHex("dccb95")
local STONE = { Color3.fromHex("efe3b8"), Color3.fromHex("d8c994"), Color3.fromHex("c2b27e") }
-- its parts by day, and by night, when it shines
local SKIN = { MoonBall = { MOON, Color3.fromHex("e9dca6") }, MoonPit = { PIT, Color3.fromHex("c9b981") }, MoonLid = { PIT, Color3.fromHex("c9b981") },
	MoonEye = { Color3.fromHex("fbf6ea"), Color3.fromHex("fbf6ea") }, MoonCheek = { Color3.fromHex("ffb3a0"), Color3.fromHex("e08f7e") } }
local GOLD, IRON = Color3.fromHex("f0bd4a"), { Color3.fromHex("59616f"), Color3.fromHex("8b95a6") }
local SOIL, SHADE = Color3.fromHex("7a6b48"), Color3.fromHex("2a3550")

local BUILT = 17                -- the prop's radius
local AWAY, HIGH = 225, 34      -- studs from the turret and over the ground at which it stands when it is all the way up
local OVER = 15                 -- studs of air under it when it hangs over the lane
local SINKS = 0.3               -- of its radius it goes into the ground
local HOME = 2.6                -- seconds it takes home
local LINK, LINKS = 5, 6        -- studs a link, links in one piece of the chain
local HIDE = CF(0, 0, 9)        -- (a face's part that isn't wanted sits inside the moon)
local PRINT = 6                 -- seconds its print stays

local Show = { On = {}, Props = {} }

---------------------------------------------------------------- the props (in studs)
-- a flat round thing on the ball, looking out where the angles say (degrees: right, up; 0, 0 is the middle of its face)
local function on(k, group, name, right, up, across, thick, colour)
	local a, b = rad(right), rad(up)
	local n = V3(sin(a) * cos(b), sin(b), -cos(a) * cos(b))
	local p = n * (BUILT - thick * 0.5 + 0.12)
	return k:Disc(group, name, p.X, p.Y, p.Z, across, thick, colour, { rx = math.deg(math.atan2(n.Z, n.Y)), rz = -math.deg(math.asin(n.X)) })
end

function Show.Props.Moon(k) -- it looks to -Z
	local C = k.C
	k:Ball(nil, "MoonBall", 0, 0, 0, BUILT * 2, MOON)
	for i, c in ipairs({ { -52, 38, 8 }, { 62, 20, 6.5 }, { 26, 58, 6 }, { -70, -12, 5 }, { 130, 25, 9 }, { -140, 10, 8 }, { 178, -20, 7 }, { 48, -34, 5 } }) do
		on(k, nil, "MoonPit", c[1], c[2], c[3], 1.6 + i * 0.02, PIT)
	end
	k:Mirror(function(s)
		k:Ball(nil, "MoonEye", s * 5.4, 2.6, -13.2, 7.4, C.White)
		on(k, nil, "MoonCheek", s * 38, -14, 5, 1.5, Color3.fromHex("ffb3a0"))
	end)
	k:Group("Pupils", nil, 0, 2.6, -16)
	k:Mirror(function(s) k:Ball("Pupils", "MoonPupil", s * 5.1, 2.3, -15.6, 3.6, C.Ink) end)
	k:Group("Lids", nil, 0, 2.6, -13)
	k:Mirror(function(s) k:Ball("Lids", "MoonLid", s * 5.4, 4.4, -13.35, 7.7, PIT) end)
	k:Mirror(function(s)
		local g = s > 0 and "BrowL" or "BrowR"
		k:Group(g, nil, s * 5.6, 8, -15.4)
		k:Box(g, "MoonBrow", s * 5.6, 8, -15.4, 5.6, 1.3, 1.5, SOIL)
	end)
	k:Group("Smile", nil, 0, -5, -15.6)
	k:Box("Smile", "MoonLips", 0, -5.4, -16.2, 4.6, 0.95, 1.2, SOIL)
	k:Mirror(function(s) k:Box("Smile", "MoonLips", s * 2.8, -4.9, -16, 1.6, 0.9, 1.1, SOIL, { rz = s * 38 }) end)
	k:Group("Oh", nil, 0, -5.6, -15.6)
	k:Disc("Oh", "MoonOh", 0, -5.6, -15.8, 5.4, 1.4, Color3.fromHex("5a2a2e"), { axis = "Z" })
	k:Box("Oh", "MoonTongue", 0, -7.1, -16.3, 2.6, 1.3, 0.8, Color3.fromHex("ff7f86"))
	k:Group("Dizzy", nil, 0, 2.6, -16)
	k:Mirror(function(s)
		for _, r in ipairs({ 45, -45 }) do k:Box("Dizzy", "MoonCross", s * 5.3, 2.6, -17.1 - r * 0.001, 6, 1.2, 0.8, C.Ink, { rz = r }) end
	end)
	-- the belt the chain is on
	k:Disc(nil, "MoonBelt", 0, -9.6, 0, 28.9, 2, IRON[1])
	k:Box(nil, "MoonBuckle", 0, -9.6, -14.6, 3.4, 3.4, 1.4, GOLD)
end
function Show.Props.Stars(k) -- what it sees when it has landed: five, round and round
	k:Round(5, 11, function(_, a, x, z)
		for i = 0, 1 do k:Box(nil, "MoonStar", x, i * 0.02, z, 3 - i * 0.02, 3 - i * 0.02, 0.8 + i * 0.02, Color3.fromHex("ffd23a"), { ry = a, rz = i * 45 }) end
	end)
end
function Show.Props.Chain(k) -- it runs from 0 to -Z
	for i = 1, LINKS do
		local flat = i % 2 == 0
		k:Box(nil, "MoonLink", 0, 0, -(i - 0.5) * LINK, flat and 1.9 or 0.6, flat and 0.6 or 1.9, LINK + 1, IRON[i % 2 + 1])
	end
end
function Show.Props.Stone(k) -- 1.5 studs from its middle
	k:Box(nil, "MoonStone", 0, 0, 0, 2.7, 1.7, 1.75, STONE)
	k:Box(nil, "MoonStone", 0, 0, 0, 1.7, 2.6, 1.8, STONE)
	k:Box(nil, "MoonStone", 0, 0, 0, 1.75, 1.75, 2.65, STONE)
end

---------------------------------------------------------------- where the moon is
function Show.Setup(s)
	s.Links = {}
	s.K, s.Turned, s.Speed, s.Whirl = s.State.Down or 0, 0, 0, 0
	s.R = s.A.Radius * (s.State.Night and s.A.Night or 1)
	s.Hangs = s:Floor(0, 55)
end

-- its middle while it is being wound, at k = 0 to 1 of the way
local function wound(s, k)
	local foot = s.Hitbox.Position
	local d = V3(s.Hangs.X - foot.X, 0, s.Hangs.Z - foot.Z)
	d = d.Magnitude > 1 and d.Unit or s.Hitbox.CFrame.LookVector
	local far = V3(foot.X, s.Hangs.Y + HIGH, foot.Z) + d * AWAY
	return far:Lerp(s.Hangs + UP * (s.R + OVER), k)
end

local function drops(s, d, now) -- its middle and how far it leans, from the moment the chain gives
	local t = now - d.T0
	local top, low = d.At + UP * (s.R + OVER), d.At + UP * s.R * (1 - SINKS)
	if t < d.Hang then
		local k = t / d.Hang
		return d.From:Lerp(top, math.min(k * 1.6, 1)) + V3(sin(now * 47), sin(now * 39), 0) * 0.5 * k, 0
	end
	local k = (t - d.Hang) / d.Fall
	if k < 1 then return top:Lerp(low, k * k), 0 end
	t -= d.Hang + d.Fall
	local out = math.exp(-t * 5)
	return low + UP * math.abs(sin(t * 9)) * 2.4 * out, rad(16) * (1 - out) + rad(4) * sin(t * 6) * out
end

-- the ball: B = { At (the ground under it), To (where the others think it goes), Where = fn (its pilot's: where it is), Eye = fn (and where that one looks from), N, T0 (it leaves the ground), Up, Top,
-- From, Born, For (on its way here), Slam = { T0, For, High, Well }, Hit (when it came down), Big }
local function bounces(s, B, now, dt)
	local P = s.A.Pilot
	if B.Where then B.At = B.Where() elseif B.To then B.At += (B.To - B.At) * (1 - math.exp(-9 * dt)) end
	local big = B.N == #P.Tops
	local t = now - B.T0
	-- (on the ground it is still what it was; in the air it grows, or is small again)
	local want = B.Big and t < 0 and s.R or big and s.A.Radius * (s.State.Night and s.A.Night or 1) or P.Size
	s.R += (want - s.R) * (1 - math.exp(-(big and 3.5 or 8) * dt))
	local low = s:Ground(B.At.X, B.At.Z).Y + s.R * (1 - SINKS * 0.6)
	if B.Slam then
		local k = math.clamp((now - B.Slam.T0) / B.Slam.For, 0, 1)
		B.High = B.Slam.High * (1 - k * k)
	else
		B.High = t < 0 and 0 or B.Top * PilotMoves.High(t, B.Up)
	end
	local at = V3(B.At.X, low + B.High, B.At.Z)
	if B.From then
		local k = (now - B.Born) / B.For
		if k >= 1 then B.From = nil else at = B.From:Lerp(at, k * k * (3 - 2 * k)) end
	end
	B.Pos = at
	return at, t < 0 and B.Big and rad(14) or 0
end

local function place(s, now, dt)
	if s.Ball then return bounces(s, s.Ball, now, dt) end
	local d = s.Dropped
	if d then
		local all = d.Hang + d.Fall + s.A.Lie
		if now - d.T0 < all then
			d.Last, d.Lean = drops(s, d, now)
			return d.Last, d.Lean
		end
		-- home, in a high arc
		local k = (now - d.T0 - all) / HOME
		if k < 1 then
			local e = k * k * (3 - 2 * k)
			return (d.Last or d.At):Lerp(wound(s, s.K), e) + UP * 26 * sin(e * math.pi), (d.Lean or 0) * (1 - e)
		end
		s.Dropped = nil
	end
	return wound(s, s.K) + UP * 0.9 * sin(now * 1.3), 0
end

---------------------------------------------------------------- from the act
function Show.On.Pull(s, at, seconds)
	s.Aim = at
	s.PullT, s.PullFor = s.At, seconds
	s:Sound("MoonPull")
end
function Show.On.Stones(s, list, seconds)
	local moon = s.Moon and s.Moon.CF and s.Moon.CF.Position or s.Hangs + UP * 40
	local lies = s.Dropped and s.At - s.Dropped.T0 > s.Dropped.Hang + s.Dropped.Fall * 0.6
	for i, to in ipairs(list) do
		local d = moon - to
		local a = i * 2.4 + s.At
		local from = to + d * math.min(1, 95 / math.max(d.Magnitude, 1)) + V3(cos(a), 0, sin(a)) * s.R * 0.5 -- (from far off it only counts from where one can see it)
		s:Throw("Stone", { from, to }, { 0, seconds * (0.86 + 0.14 * i / #list) }, { 0, lies and 34 or 3 }, { Radius = 1.5, Studs = 1.5 * (0.8 + 0.5 * ((i * 0.618) % 1)), OnEnd = function(p)
			s:Sound("MoonStone", p)
			s:Burst(p + UP * 0.6, STONE, 6, { Speed = 13, Up = 1.8, Size = 0.75, Life = 0.6, Ground = p.Y })
			s:Dust(p + UP, 3, MOON, 3)
			s:Ring(p, s.A.StoneRadius, 0.28, MOON, 1)
		end })
	end
end
function Show.On.Drop(s, at, hang, fall, r)
	s.R = r
	s.Dropped = { At = at, T0 = s.At, Hang = hang, Fall = fall, From = s.Moon and s.Moon.CF and s.Moon.CF.Position or at + UP * (r + OVER) }
	s:Sound("MoonHang")
end
function Show.On.Land(s, at, n)
	local r = s.R
	s:Sound("MoonLand", at)
	s:Shake(1, 0.7, at)
	s:Ring(at, r * 2.1, 0.55, MOON, 4)
	s:Ring(at, r * 1.4, 0.4, Color3.new(1, 1, 1), 2)
	for i = 1, 12 do
		local a = i * math.pi / 6
		local p = at + V3(cos(a), 0, sin(a)) * r * 0.95
		s:Burst(p + UP, { STONE[1], SOIL }, 8, { Speed = 27, Up = 2.1, Size = 1.7, Life = 1, Ground = at.Y })
		s:Dust(p + UP * 1.5, 2, i % 2 == 0 and MOON or STONE[2], 7)
	end
	s.Print = { At = at, R = r, T = s.At }
	s.K = 0
	if not s.Ball then s:Later(s.A.Lie, function() s:Sound("MoonHome", at) end) end
end

-- piloted
function Show.Bounce(s, n, wait)
	local B, P = s.Ball, s.A.Pilot
	B.N, B.Up, B.Top, B.T0, B.Slam = n, P.Ups[n], P.Tops[n], s.At + wait, nil
end
function Show.On.Ball(s, at, seconds)
	if not at then
		local B = s.Ball
		s.Ball = nil
		if B then -- home, as after it has landed
			local all = s.A.Pilot.LieBig
			s.K = 0
			s.Dropped = { At = B.At, Hang = 0, Fall = 0, T0 = s.At - s.A.Lie, Last = B.Pos or B.At + UP * 20, Lean = 0, Gone = all }
			s:Sound("MoonHome", B.At)
		end
		return
	end
	s.Dropped, s.K = nil, 0
	s.Ball = { At = at, To = at, N = 1, Born = s.At, For = seconds, From = s.Moon and s.Moon.CF and s.Moon.CF.Position or at + UP * 90 }
	Show.Bounce(s, 1, seconds - s.A.Pilot.Ups[1])
	s:Sound("MoonPull")
end
function Show.On.Drift(s, at)
	if s.Ball then s.Ball.To = at end
end
function Show.On.Slam(s, at, seconds, well)
	local B = s.Ball
	if not B then return end
	B.To, B.Well = at, well
	B.Slam = { T0 = s.At, For = seconds, High = B.High or B.Top, Well = well }
	s:Sound("MoonHang", nil, { Speed = B.N == #s.A.Pilot.Tops and 1.1 or 1.9, Volume = 0.6 })
end
function Show.On.Thud(s, at, n, next, well, big)
	local B, P = s.Ball, s.A.Pilot
	if not B then return end
	B.At, B.To, B.Big, B.Hit, B.Well = at, at, big, s.At, well
	if big then
		Show.On.Land(s, at, n)
		s.K = 0
	else
		local r, good = P.Radius, well == 1
		s:Sound("MoonLand", at, { Speed = good and 1.35 or 1.8, Volume = good and 0.8 or 0.5 })
		s:Shake(good and 0.45 or 0.2, 0.25, at)
		s:Ring(at, r * (good and 1.5 or 1.1), 0.35, good and GOLD or MOON, good and 2.4 or 1.4)
		for i = 1, good and 8 or 4 do
			local a = i * math.pi / (good and 4 or 2) + B.N
			local p = at + V3(cos(a), 0, sin(a)) * P.Size * 0.8
			s:Burst(p + UP * 0.6, { STONE[1], SOIL }, good and 5 or 3, { Speed = good and 19 or 11, Up = 1.8, Size = 1.1, Life = 0.6, Ground = at.Y })
			if i % 2 == 0 then s:Dust(p + UP, 2, MOON, good and 4.5 or 3) end
		end
	end
	Show.Bounce(s, next, big and P.LieBig or P.Lie)
end

---------------------------------------------------------------- the face
-- mood: 0 asleep, 1 awake and worried, 2 it knows, 3 seeing stars, 4 cross about it
local function face(a, mood, now)
	local G = a.Groups
	local lid = mood == 0 and -1.7 or mood == 4 and 0.2 or mood == 1 and 2 or nil
	G.Lids.CF = lid and CF(0, lid, lid > 1 and lid * 0.7 or -0.1) or HIDE
	G.Pupils.CF = mood == 3 and HIDE or CF(sin(now * 0.7) * 0.5, mood == 0 and -1 or mood == 4 and 0.2 or -0.9, 0.25)
	G.Dizzy.CF = mood == 3 and ANG(0, 0, rad(8) * sin(now * 9)) or HIDE
	G.Oh.CF = (mood == 2 or mood == 0 and sin(now * 1.6) > 0) and (mood == 0 and CF(0, 0, 0.75) or CF(0, 0, -0.1)) or HIDE
	G.Smile.CF = (mood == 1 or mood == 4) and ANG(0, 0, math.pi) or (mood == 2 or mood == 0 and sin(now * 1.6) > 0) and HIDE or CFrame.identity
	local tilt, up = 0, 0
	if mood == 1 then tilt, up = rad(-16), 1 elseif mood == 2 then tilt, up = rad(-24), 2.4 elseif mood == 3 then tilt, up = rad(-10), 1.6 elseif mood == 4 then tilt, up = rad(22), -0.5 end
	G.BrowL.CF, G.BrowR.CF = CF(0, up, 0) * ANG(0, 0, tilt), CF(0, up, 0) * ANG(0, 0, -tilt)
end

---------------------------------------------------------------- every frame
local function chain(s, from, to)
	local d = to - from
	local long = d.Magnitude
	local n = 0
	-- (a short end, or one that hangs down over the wall, is a plain line: the pieces are longer than that)
	local short = long < LINK * LINKS or d.Y < -0.35 * long
	s:Rope("Chain", short and { from, to } or nil, 1, 1, IRON[1])
	if not short then
		local dir = d / long
		local phase = long % (LINK * 2) - LINK * 2 -- (the links come in as it comes down)
		n = math.ceil((long - phase) / (LINK * LINKS))
		for i = 1, n do
			local a = s.Links[i]
			if not a then
				a = s:Actor("Chain", 1 / s.Scale)
				if not a then n = i - 1 break end
				s.Links[i] = a
			end
			local p = from + dir * (phase + (i - 1) * LINK * LINKS)
			a.CF = CFrame.lookAt(p, p + dir)
		end
	end
	for i = #s.Links, n + 1, -1 do
		s:Free(s.Links[i])
		s.Links[i] = nil
	end
end

local function rabbit(s, now, dt, runs, falls)
	local G, f = s.Groups, s.Scale
	-- the wheel: with him, or, when the moon falls, with him in it
	local want = falls and 15 or runs and -4.2 or 0
	s.Speed += (want - s.Speed) * math.min(dt * (falls and 9 or 6), 1)
	s.Turned = (s.Turned + s.Speed * dt) % (math.pi * 2)
	G.Wheel.CF = ANG(0, 0, s.Turned)
	if falls then
		s.Whirl += s.Speed * dt
	elseif s.Whirl > 0 then -- (round to the next full turn, and he sits)
		local full = math.ceil(s.Whirl / (math.pi * 2) - 0.05) * math.pi * 2
		s.Whirl += (full - s.Whirl) * math.min(dt * 5, 1)
		if full - s.Whirl < 0.03 then s.Whirl = 0 end
	end
	G.Rabbit.CF = ANG(0, 0, s.Whirl)
	local step = now * 17
	local go = math.clamp(math.abs(s.Speed) / 4.2, 0, 1)
	local breath = sin(now * 6)
	G.Hop.CF = CF(0, (0.12 * math.abs(sin(step)) * go + 0.03 * breath * (1 - go)) * f, 0) * ANG(0, 0, rad(7) * sin(step) * go)
	G.LegsF.CF = ANG(0, 0, rad(52) * sin(step + 0.6) * go)
	G.LegsB.CF = ANG(0, 0, rad(-58) * sin(step) * go)
	G.Ears.CF = ANG(0, 0, rad(26) * go + rad(9) * sin(step + 1) * go + rad(5) * sin(now * 2.1))
	G.Scarf.CF = ANG(rad(16) * sin(now * 9) * (0.3 + go), 0, rad(-34) * (1 - go) + rad(12) * sin(now * 12) * go)
	G.Pulley.CF = ANG(s.Turned * 2, 0, 0)
end

function Show.Step(s, dt, now)
	local r = s.A.Radius * (s.State.Night and s.A.Night or 1)
	local d, B = s.Dropped, s.Ball
	if not d and not B then s.R += (r - s.R) * math.min(dt * 2, 1) end
	if s.Aim then s.Hangs += (s.Aim - s.Hangs) * math.min(dt * 1.5, 1) end
	local pulls = s.PullT and now - s.PullT < s.PullFor + 0.25
	s.K += math.clamp((s.State.Down or 0) - s.K, 0, 1) * math.min(dt * 4, 1)

	local t = d and now - d.T0
	local falls = d and t > d.Hang * 0.75 and t < d.Hang + d.Fall + 0.3 or B and B.Slam ~= nil
	if B then pulls = not B.Slam and now > B.T0 and now < B.T0 + B.Up end
	local at, lean = place(s, now, dt)
	d = s.Dropped
	if not s.Moon then s.Moon = s:Actor("Moon", 1 / s.Scale) end
	local a = s.Moon
	if a and not a.Clear then a.Clear = { At = V3(0, 0, 0), R = BUILT + 15 } end -- (for whoever stands in the lane when it lands)
	local tip = s:Point("Head", 0, 6.1, -2.9)
	if a then
		local shines = s.State.Night == true or B ~= nil and B.N == #s.A.Pilot.Tops -- (and before the big one)
		if a.Lit ~= shines then
			a.Lit = shines
			for name, c in pairs(SKIN) do s:Colour(name, c[shines and 2 or 1], a, shines and Enum.Material.Neon or Enum.Material.SmoothPlastic) end
		end
		local look = V3(tip.X - at.X, 0, tip.Z - at.Z)
		if look.Magnitude < 1 then look = V3(0, 0, 1) end
		local eye = B and B.Eye and B.Eye()
		if eye then look = look.Unit + ((eye - at) * V3(1, 0, 1)).Unit * 1.3 end
		local down = B and rad(-16) or d and 0 or rad(-10) * s.K
		local jerk = pulls and not B and rad(3.5) * sin((now - s.PullT) * 9) * math.exp(-(now - s.PullT) * 4) or 0
		a.Size = s.R / BUILT
		-- (far off, the moon and its chain take turns: half as many parts to move in a frame, and nobody sees it)
		s.Odd = not s.Odd
		local far = look.Magnitude > 80
		if not far or s.Odd or not a.CF then a.CF = CFrame.lookAt(at, at + look) * ANG(down - lean + jerk, 0, lean * 0.7 + rad(2.5) * sin(now * 0.9)) end
		local mood = 0
		if B then
			local lies = now < B.T0
			mood = lies and (B.Big or B.Well ~= 1) and 3 or (B.Slam or now > B.T0 + B.Up * 0.75) and 2 or B.Well and B.Well < 1 and 4 or 1
		elseif d then
			mood = t < d.Hang + d.Fall and 2 or t < d.Hang + d.Fall + s.A.Lie + 0.3 and 3 or 4
		elseif s.K > 0.42 then
			mood = s.K > 0.93 and 2 or 1
		end
		face(a, mood, now)
		local stars = mood == 3 and (not B or B.Big)
		if stars and not s.Stars then s.Stars = s:Actor("Stars", 1 / s.Scale) end
		if s.Stars then
			if stars then
				s.Stars.Size = s.R / BUILT
				s.Stars.CF = CF(at + UP * (s.R + 3 + 0.8 * sin(now * 7))) * ANG(rad(9), -now * 5, rad(6))
			else
				s:Free(s.Stars)
				s.Stars = nil
			end
		end
		if not far or not s.Odd then chain(s, tip, a.CF * V3(0, -9.6 * a.Size, -14.6 * a.Size)) end
		s.Big = { At = at, R = s.R + 10 }
		-- dust comes off it all the time it is near, and its shadow lies on them
		if B then
			s:Spot("Shade", s:Ground(B.At.X, B.At.Z), s.R * 0.95, SHADE, 0.55 + 0.3 * math.min((B.High or 0) / 40, 1))
		elseif not d and s.K > 0.35 then
			if now > (s.NextDust or 0) then
				s.NextDust = now + (s.Low and 0.3 or 0.12)
				s.No = (s.No or 0) + 1
				local b = s.No * 2.4
				local p = at + V3(cos(b) * s.R * 0.6, -s.R * 0.8, sin(b) * s.R * 0.6)
				s:Cube(p, 0.45 + 0.4 * ((s.No * 0.37) % 1), STONE[s.No % 3 + 1], 1.1, { V = UP * -9, G = 24, Spin = 1 })
			end
			s:Spot("Shade", s:Ground(at.X, at.Z), s.R * (0.5 + 0.5 * s.K), SHADE, 0.95 - 0.3 * s.K)
		elseif d and t < d.Hang + d.Fall then
			s:Spot("Shade", d.At, s.R, SHADE, 0.6 - 0.2 * math.min(t / d.Hang, 1))
		else
			s:Spot("Shade")
		end
	end

	local print = s.Print
	if print then
		local k = (now - print.T) / PRINT
		if k >= 1 then
			s.Print = nil
			s:Spot("Print")
			s:Spot("Edge")
		else
			s:Spot("Print", print.At, print.R * 0.8, SOIL, 0.35 + 0.65 * k * k)
			s:Spot("Edge", print.At, print.R * 0.95, MOON, 0.3 + 0.7 * k * k, print.R * 0.78)
		end
	end
	rabbit(s, now, dt, pulls, falls)
end

function Show.Cleanup(s)
	s:Free(s.Moon)
	s:Free(s.Stars)
	for _, a in ipairs(s.Links) do s:Free(a) end
	s.Moon, s.Stars, s.Links = nil, nil, {}
end

return Show
