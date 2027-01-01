-- Ghost Train: the minute hand goes round once from train to train. At twelve the horn sounds, the signal drops to green, and a track
-- of light lays itself out of the tunnel's mouth, down the wall and along the whole lane, piece by piece. Then the train: it
-- squeezes out of the mouth, grows as it comes, and thunders down the track with a long tail of steam; at the end it runs into
-- nothing, wagon by wagon. Meanwhile passengers who couldn't wait fly out and say BOO.
-- From the act (Services.Acts.GhostTrain): Ghosts, Boo, Horn, Hit, Depart, Loop, states Nose and Cars (listed there).
-- Piloted: s.Snake = the train somebody drives (Util.PilotMoves.Rails; Own: this client drives it, or it follows state Nose), on a track of short pieces
-- that lie behind it; the track of a loop turns to gold and sinks, and ghosts rise out of the middle.
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local PilotMoves = require(RS.Shared.Util.PilotMoves)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local UP = Vector3.yAxis

local PALE, MIST, NIGHT = Color3.fromHex("d8f6ff"), Color3.fromHex("a9dcf2"), Color3.fromHex("5546a8")
local GLOW, TEAL, WHITE = Color3.fromHex("a8fff0"), Color3.fromHex("5fe8cf"), Color3.fromHex("ffffff")
local GREEN, RED = Color3.fromHex("6dff7c"), Color3.fromHex("ff5a48")

local PIECE = 9              -- studs of track in one piece
local WAGONS = 3
local GAP = { 6, 10.2 }      -- studs from the nose of the train to the middle of the engine; from one wagon to the next
local AXLE = 3.4             -- studs from the middle of a wagon to its wheels, in front and behind (it bends over a crest)
local GROW = 13              -- studs out of the tunnel in which a wagon grows to its size
local SMALL = 0.5            -- how big it comes out of the mouth
local SHORT = 6              -- studs of track in one piece of a track that is driven
local GOLD = Color3.fromHex("ffcf33")

local Show = { On = {}, Props = {} }

function Show.Props.Track(k) -- (in studs)
	k:Mirror(function(s) k:Box(nil, "Rail", s * 2.3, 0.42, 0, 0.42, 0.42, PIECE + 0.3, GLOW, { glow = true }) end)
	for i = 0, 2 do k:Box(nil, "Sleeper", 0, 0.16, (i - 1) * 3, 6.6, 0.3, 1.1, NIGHT) end
end
function Show.Props.Short(k)
	k:Mirror(function(s) k:Box(nil, "Rail", s * 2, 0.36, 0, 0.42, 0.36, SHORT + 0.7, GLOW, { glow = true }) end)
	for i = 0, 1 do k:Box(nil, "Sleeper", 0, 0.14, (i - 0.5) * 3, 5.6, 0.26, 1.1, NIGHT) end
end
function Show.Props.Engine(k)
	k:Disc(nil, "Boiler", 0, 2.25, -0.7, 2.5, 3.7, PALE, { axis = "Z" })
	k:Disc(nil, "Band", 0, 2.25, -1.4, 2.66, 0.3, k.C.Gold, { axis = "Z" })
	k:Disc(nil, "Face", 0, 2.25, -2.62, 2.7, 0.34, WHITE, { axis = "Z" })
	k:Box(nil, "Mouth", 0, 1.72, -2.82, 1.15, 0.72, 0.1, k.C.Ink)
	k:Mirror(function(s)
		k:Box(nil, "Socket", s * 0.58, 2.72, -2.82, 0.62, 0.8, 0.1, k.C.Ink, { rz = s * -12 })
		k:Box(nil, "Eye", s * 0.54, 2.62, -2.88, 0.3, 0.34, 0.1, TEAL, { glow = true })
		k:Wedge(nil, "Teeth", s * 0.72, 0.72, -2.95, 1.4, 0.8, 1.1, NIGHT, { ry = s * -14 })
	end)
	k:Disc(nil, "Chimney", 0, 3.9, -1.75, 0.8, 1.2, NIGHT, { axis = "Y" })
	k:Disc(nil, "Chimney", 0, 4.6, -1.75, 1.25, 0.4, k.C.Gold, { axis = "Y" })
	k:Ball(nil, "Dome", 0, 3.45, -0.35, 1.05, k.C.Gold)
	k:Box(nil, "Frame", 0, 0.95, 0, 2.7, 0.5, 5.2, NIGHT)
	k:Box(nil, "Cab", 0, 2.6, 1.78, 3, 2.9, 1.7, MIST)
	k:Box(nil, "CabGlow", 0, 3.1, 1.6, 3.12, 0.95, 0.9, GLOW, { glow = true })
	k:Box(nil, "CabRoof", 0, 4.2, 1.75, 3.5, 0.34, 2.3, NIGHT)
	k:Mirror(function(s)
		for i = 0, 1 do k:Disc(nil, "Wheel", s * 1.42, 0.85, -1.3 + i * 1.9, 1.6, 0.3, NIGHT, { axis = "X" }) end
		local g = k:Group(s > 0 and "RodR" or "RodL", nil, s * 1.68, 0.85, 0)
		k:Box(g, "Rod", s * 1.68, 0.85, -0.35, 0.18, 0.3, 2.7, k.C.Gold)
	end)
end
function Show.Props.Wagon(k)
	k:Box(nil, "Frame", 0, 0.95, 0, 2.6, 0.5, 5.2, NIGHT)
	k:Box(nil, "Body", 0, 2.1, 0, 3, 1.9, 5, PALE)
	k:Box(nil, "Stripe", 0, 1.5, 0, 3.12, 0.3, 5.1, k.C.Gold)
	for i = -1, 1 do k:Box(nil, "Window", 0, 2.45, i * 1.55, 3.12, 0.85, 1, GLOW, { glow = true }) end
	k:Box(nil, "Roof", 0, 3.25, 0, 3.4, 0.36, 5.4, NIGHT)
	k:Box(nil, "Roof", 0, 3.55, 0, 2.2, 0.34, 4.6, MIST)
	k:Mirror(function(s)
		for i = 0, 1 do k:Disc(nil, "Wheel", s * 1.3, 0.6, -1.6 + i * 3.2, 1.1, 0.3, NIGHT, { axis = "X" }) end
		-- somebody waves
		local g = k:Group(s > 0 and "ArmR" or "ArmL", nil, s * 1.5, 2.5, s * 1.55)
		k:Box(g, "Arm", s * 1.95, 2.75, s * 1.55, 1, 0.26, 0.26, WHITE, { rz = s * 30 })
	end)
end
function Show.Props.Ghost(k) -- a passenger, 2.6 studs tall, flying to -Z
	k:Ball(nil, "GhostHead", 0, 1.75, 0, 1.6, WHITE)
	k:Box(nil, "GhostBody", 0, 1.1, 0.12, 1.5, 1.1, 1.2, WHITE)
	k:Group("Tail", nil, 0, 0.7, 0.2)
	for i = -1, 1 do k:Box("Tail", "GhostTail", i * 0.5, 0.35, 0.3, 0.42, 0.7 + 0.25 * (1 - math.abs(i)), 0.9, i == 0 and WHITE or MIST, { rx = -24 }) end
	k:Box(nil, "Mouth", 0, 1.3, -0.72, 0.5, 0.62, 0.2, k.C.Ink)
	k:Mirror(function(s)
		k:Box(nil, "Eye", s * 0.34, 1.95, -0.72, 0.3, 0.44, 0.14, k.C.Ink)
		local g = k:Group(s > 0 and "ArmR" or "ArmL", nil, s * 0.7, 1.35, 0)
		k:Box(g, "Arm", s * 1.05, 1.4, -0.2, 0.9, 0.32, 0.36, MIST, { ry = s * 24 })
	end)
	k:Box(nil, "Hat", 0.12, 2.6, 0.1, 0.8, 0.36, 0.74, NIGHT, { rz = -10 })
	k:Box(nil, "Hat", 0.1, 2.43, -0.3, 0.78, 0.12, 0.6, k.C.Gold, { rz = -10 })
end

---------------------------------------------------------------- the way: d = studs along it, 0 where it reaches the ground
-- Before that it swings down from the tunnel's mouth in one curve, after its end it goes straight on.
local function mouth(s) return s:Point("Head", 0, 0.7, -1.4) end

local function at(s, r, d)
	if d >= 0 then
		local p, dir = ActPath.At(r.Way, math.min(d, r.Far))
		if d > r.Far then p += dir * (d - r.Far) end
		return V3(p.X, s:Ground(p.X, p.Z).Y, p.Z)
	end
	local a, b = r.Mouth, r.Way[1]
	local u = 1 + d / r.Down
	if u < 0 then return a + r.Dir * (d + r.Down) end
	local h = V3(b.X - a.X, 0, b.Z - a.Z).Magnitude * 0.55
	local p, q, v = a + r.Dir * h, b - r.Dir * h, 1 - u
	return a * v ^ 3 + p * (3 * v * v * u) + q * (3 * v * u * u) + b * u ^ 3
end

local function frame(s, r, d, half)
	local a, b = at(s, r, d - half), at(s, r, d + half)
	return CFrame.lookAt((a + b) / 2, b)
end

local function clear(s)
	for _, a in pairs(s.Track) do s:Free(a) end
	for _, c in pairs(s.Cars) do s:Free(c) end
	table.clear(s.Track)
	table.clear(s.Cars)
	s:Beam("Light")
	s:Spot("Light")
	if s.Run then
		s.Run = nil
		s:Colour("SignalLamp", RED)
	end
end

function Show.Setup(s)
	s.Track, s.Cars, s.Ghosts, s.Rising = {}, {}, {}, {}
	s.Last = s.At
end

function Show.On.Horn(s, horn, way, down, along)
	clear(s)
	s:Sound("TrainHorn")
	s:Later(horn * 0.45, function() s:Sound("TrainHorn") end)
	s:Shake(0.3, 0.3)
	s:Play("Twelve", horn, function() end)
	s:Colour("SignalLamp", GREEN)
	s.Last = s.At
	local _, dir = ActPath.At(way, 0)
	s.Run = { Way = way, Far = ActPath.Length(way), Down = math.max(down * s.A.Speed, 1), Dir = dir, Laid = s.At, Horn = horn, From = s.At + horn + down,
		Mouth = mouth(s), Speed = s.A.Speed, Gone = 0, Puff = 0, Chuff = 0, Step = 0 }
end

function Show.On.Hit(s, list)
	for i, m in ipairs(list) do
		local root = i <= 6 and m.Parent and m.PrimaryPart
		if root then
			local p = root.Position
			s:Burst(p + UP, { WHITE, TEAL }, 5, { Speed = 15, Up = 2.6, Size = 0.6, Life = 0.55 })
			s:Spark(p + UP, 4, GLOW, 2)
			if i <= 2 then s:Sound("TrainHit", p) end
		end
	end
end

local function track(s, r, now, tail)
	local n = math.ceil((r.Far + r.Down) / PIECE)
	for i = 1, n do
		local d = (i - 0.5) * PIECE - r.Down
		local a = s.Track[i]
		local k = (now - r.Laid - 0.1 - (r.Horn - 0.45) * i / n) / 0.22
		if a == nil and k > 0 and tail < d then
			a = s:Actor("Track", 1 / s.Scale) or false
			s.Track[i] = a
			if i % 2 == 1 then s:Sound("TrainTrack", at(s, r, d), { Speed = 1.6 + 0.9 * i / n }) end
		end
		if a then
			local gone = math.clamp((tail - d) / 8, 0, 1)
			if gone >= 1 then
				s:Free(a)
				s.Track[i] = false
			else
				k = math.clamp(k, 0, 1)
				a.Size = (0.3 + 0.7 * k) * (1 - gone)
				-- each piece swings down into its place, and hums while the train is on it
				a.CF = frame(s, r, d, PIECE / 2) * CF(0, 5 * (1 - k) ^ 2 - 0.4 * gone, 0) * ANG(rad(70) * (1 - k), 0, 0)
			end
		end
	end
end

local function train(s, r, now)
	local head = (now - r.From) * r.Speed
	local f = s.Scale
	local long = GAP[1] + WAGONS * GAP[2]
	local tail = head - long - 6
	track(s, r, now, tail)
	if now < r.Laid + r.Horn then
		-- the light in the tunnel comes nearer
		local k = math.clamp((now - r.Laid) / r.Horn, 0, 1)
		local a = s:Point("Head", 0, 2.6, -0.4)
		s:Beam("Light", a, a + (r.Dir - UP * 0.15) * (4 + 26 * k * k), 0.4 + 2.6 * k, 1 + 9 * k, GLOW, math.floor(8 - 5 * k) / 10)
		return
	end
	if not r.Out then
		r.Out = true
		s:Sound("TrainOut")
		s:Shake(1, 0.45)
		s:Dust(s:Point("Head", 0, 2, -1.6), 8, WHITE, 3.4)
		s:Play("Kick", 0.9, function() end)
		s.Cars[1] = s:Actor("Engine")
		for i = 1, WAGONS do s.Cars[1 + i] = s:Actor("Wagon") end
	end
	for i = 1, 1 + WAGONS do
		local a = s.Cars[i]
		local d = head - GAP[1] - (i - 1) * GAP[2]
		local out = math.clamp((d + r.Down) / GROW, 0, 1)
		local over = math.clamp((d - r.Far + 5) / 5, 0, 1)
		if a then
			if over >= 1 or d + r.Down < 0 then
				a.CF = nil
				if over >= 1 and r.Gone < i then
					r.Gone = i
					local p = at(s, r, r.Far)
					s:Burst(p + UP * 4, { WHITE, TEAL }, i == 1 and 14 or 7, { Speed = 16, Up = 2.6, Size = 0.8, Life = 0.7, Spread = 4 })
					s:Dust(p + UP * 4, 5, PALE, 4)
					s:Ring(p, i == 1 and 14 or 9, 0.4, GLOW, 2)
					if i == 1 then
						s:Sound("TrainGone", p)
						s:Shake(0.5, 0.3, p)
					end
				end
			else
				local size = (SMALL + (1 - SMALL) * out * (2 - out)) * (1 - over * over * 0.8)
				a.Size = f * size
				local sway = sin(now * 13 + i * 2)
				a.CF = frame(s, r, d, AXLE * size) * CF(0, 0.45 + 0.12 * math.abs(sway), 0) * ANG(rad(1.2) * sin(now * 21 + i), rad(1.5) * sway, rad(2.4) * sway)
				local g = a.Groups
				if i == 1 then
					local turn = now * 26
					local rod = CF(0, 0.4 * a.Size * sin(turn), 0.4 * a.Size * math.cos(turn))
					g.RodL.CF, g.RodR.CF = rod, rod
				else
					g.ArmL.CF, g.ArmR.CF = ANG(0, 0, rad(30) * sin(now * 14 + i)), ANG(0, 0, rad(30) * sin(now * 12 + i * 2))
				end
			end
		end
	end
	local e = s.Cars[1]
	if e and e.CF then
		local cf, size = e.CF, e.Size
		local nose = cf * V3(0, 2.4 * size, -3 * size)
		s:Beam("Light", nose, nose + cf.LookVector * 26 - UP * 3, 1.6 * size, 7 * size, GLOW, 0.4)
		local ahead = nose + cf.LookVector * 17
		s:Spot("Light", s:Ground(ahead.X, ahead.Z), 8, GLOW, 0.62)
		if now > r.Puff then
			r.Puff = now + 0.05
			s:Dust(cf * V3(0, 5.2 * size, -1.75 * size), 1, (math.floor(now * 20) % 2 == 0) and WHITE or PALE, 3.2)
			local side = math.floor(now * 40) % 2 == 0 and 1 or -1
			s:Spark(cf * V3(side * 1.6 * size, 0.4, 1 * size), 1, GLOW, 1.8)
		end
		if now > r.Chuff then
			r.Chuff = now + 0.15
			s:Sound("TrainChuff", cf.Position)
			s:Shake(0.35, 0.16, cf.Position)
		end
	elseif s.Beams.Light then
		s:Beam("Light")
		s:Spot("Light")
	end
	if tail > r.Far + 10 then clear(s) end
end

---------------------------------------------------------------- the one somebody drives
-- off it goes: down from the tunnel to `to` and on
function Show.Depart(s, to, yaw, own)
	Show.Off(s, true)
	local a = mouth(s)
	local dir = V3(-sin(yaw), 0, -math.cos(yaw))
	local S = PilotMoves.Rails(a, yaw, s.A.Pilot)
	local h = V3(to.X - a.X, 0, to.Z - a.Z).Magnitude * 0.55 + 1
	local long = (to - a).Magnitude
	for i = 1, math.max(math.ceil(long / 1.5), 2) do
		local u = math.min(i / math.max(math.ceil(long / 1.5), 2), 1)
		local v = 1 - u
		local p = a * v ^ 3 + (a + dir * h) * (3 * v * v * u) + (to - dir * h) * (3 * v * u * u) + to * u ^ 3
		PilotMoves.Lay(S, p, s.A.Pilot)
	end
	S.Mark = #S.Trail
	S.Own, S.Born, S.Cars, S.Bits, S.Next = own, s.At, {}, {}, 0
	s.Snake = S
	s:Sound("TrainHorn")
	s:Sound("TrainOut")
	s:Colour("SignalLamp", GREEN)
	s:Shake(0.8, 0.4)
	s:Dust(a, 8, WHITE, 3.4)
	s:Play("Kick", 0.9, function() end)
end
function Show.On.Depart(s, to, yaw) Show.Depart(s, to, yaw, false) end

-- it is gone, wagon by wagon
function Show.Off(s, now)
	local S = s.Snake
	if not S or S.Ends and not now then return end
	S.Ends = s.At
	if not now then return end
	for _, a in pairs(S.Cars) do s:Free(a) end
	for _, b in ipairs(S.Bits) do s:Free(b.A) end
	s:Beam("Light")
	s:Spot("Light")
	s:Colour("SignalLamp", RED)
	s.Snake = nil
end

function Show.On.Loop(s, at, wide, n, good)
	local S = s.Snake
	s:Sound("TrainHorn", nil, { Speed = n > 0 and 2.1 or 1.3, Volume = 0.4 })
	if S then
		for _, b in ipairs(S.Bits) do
			if not b.Gone and V3(b.At.X - at.X, 0, b.At.Z - at.Z).Magnitude < wide + 3 then
				b.Gone = s.At + 0.55
				if n > 0 then s:Colour("Rail", GOLD, b.A) end
			end
		end
	end
	s:Spot("Haunt", at, 0.1, n > 0 and GLOW or MIST, 0.3)
	s.Haunt = { At = at, R = wide, T0 = s.At, N = n }
	if n == 0 then return end
	s:Sound("GhostBoo", at)
	s:Ring(at, wide, 0.35, GOLD, 1.6)
	s:Burst(at + UP * 2, { WHITE, TEAL, GOLD }, 8 + math.min(n, 12), { Speed = 18, Up = 2.8, Size = 0.7, Life = 0.7, Spread = wide * 0.6 })
	s:Dust(at + UP * 2, 6, PALE, 3)
	s:Shake(0.4 + 0.5 * good, 0.3, at)
	for i = 1, math.min(1 + n // 4, 4) do
		local a = s:Actor("Ghost", 0.9)
		local w = i * 1.7
		if a then table.insert(s.Rising, { A = a, At = at + V3(math.cos(w), 0, sin(w)) * wide * 0.45, T0 = s.At + (i - 1) * 0.08, No = i }) end
	end
end

-- d studs behind its nose (S.Gone = how far it came)
local function behind(S, d)
	local T = S.Trail
	local i, to = #T, S.At
	while i >= 1 do
		local p = T[i]
		local l = (to - p).Magnitude
		if l >= d then return to:Lerp(p, l > 0 and d / l or 0) end
		d -= l
		to = p
		i -= 1
	end
	return to
end

local function drive(s, S, dt, now)
	local P, f = s.A.Pilot, s.Scale
	local off = S.Ends and now - S.Ends or 0
	if not S.Own and not S.Ends then -- (somebody else's: after its nose, as fast as it gets away)
		local nose = s.State.Nose
		if nose then
			local d = nose - S.At
			local far = d.Magnitude
			if far > 0.05 then PilotMoves.Lay(S, S.At + d / far * math.min(far, math.max(P.Speed, far * 6) * dt), P) end
		elseif now - S.Born > 1 then Show.Off(s) end
	end
	-- the track: a piece every SHORT studs, it goes when the last wagon is well past
	local small, short = P.Size, SHORT * P.Size
	while S.Gone >= S.Next do
		local a, b = behind(S, S.Gone - S.Next), behind(S, math.max(S.Gone - S.Next - 1, 0))
		local actor = (b - a).Magnitude > 0.1 and s:Actor("Short", 1 / f)
		if actor then
			table.insert(S.Bits, { A = actor, At = a, CF = CFrame.lookAt(a, b), T0 = now, D = S.Next })
			if #S.Bits % 2 == 0 then s:Sound("TrainTrack", a, { Volume = 0.6 }) end
		elseif (b - a).Magnitude <= 0.1 then break end
		S.Next += short
	end
	for i = #S.Bits, 1, -1 do
		local b = S.Bits[i]
		local k = math.clamp((now - b.T0) / 0.18, 0, 1)
		local gone = b.Gone and math.clamp((now - b.Gone) / 0.35, 0, 1) or math.max(math.clamp((S.Gone - b.D - P.Track) / 8, 0, 1), math.clamp(off / 0.6, 0, 1))
		if gone >= 1 then
			s:Free(b.A)
			table.remove(S.Bits, i)
		else
			b.A.Size = small * (0.4 + 0.6 * k) * (1 - gone)
			b.A.CF = b.CF * CF(0, 2.5 * (1 - k) ^ 2 - 0.5 * gone, 0)
		end
	end
	-- engine and wagons
	local cars = 1 + (s.State.Cars or P.Wagons[1])
	for i = 1, cars do
		local d = (GAP[1] - 3 + (i - 1) * GAP[2]) * small
		local from = S.Gone - d -- studs from the mouth
		local a = S.Cars[i]
		local over = math.clamp((off - (i - 1) * 0.07) / 0.25, 0, 1)
		if a == nil and from > 0 and over == 0 then
			a = s:Actor(i == 1 and "Engine" or "Wagon") or false
			S.Cars[i] = a
			if a and from > GROW then -- (a new one)
				S.NewAt, S.NewCar = now, i
				s:Burst(behind(S, d) + UP * 2, { WHITE, GOLD }, 6, { Speed = 10, Up = 2, Size = 0.5, Life = 0.4 })
				s:Sound("TrainTrack", nil, { Speed = 2.4, Volume = 1 })
			end
		end
		if a then
			if over >= 1 or from < 0 then
				if a.CF and over >= 1 then
					s:Dust(a.CF.Position + UP * 2, 4, PALE, 3.4)
					s:Burst(a.CF.Position + UP * 2, { WHITE, TEAL }, 5, { Speed = 12, Up = 2, Size = 0.6, Life = 0.5 })
				end
				a.CF = nil
			else
				local out = math.clamp(from / GROW, 0, 1)
				local pop = S.NewCar == i and math.clamp((now - S.NewAt) / 0.25, 0, 1) or 1
				local size = small * (SMALL + (1 - SMALL) * out * (2 - out)) * (1 - over) * (0.3 + 0.7 * pop)
				a.Size = f * size
				local p, q = behind(S, math.max(d + AXLE * size, 0)), behind(S, math.max(d - AXLE * size, 0))
				local sway = sin(now * 13 + i * 2)
				if (q - p).Magnitude > 0.05 then
					a.CF = CFrame.lookAt((p + q) / 2, q) * CF(0, 0.4 + 0.12 * math.abs(sway), 0) * ANG(rad(1.2) * sin(now * 21 + i), rad(1.5) * sway, rad(3) * sway)
				end
				local g = a.Groups
				if i == 1 then
					local turn = S.Gone * 0.75
					local rod = CF(0, 0.4 * a.Size * sin(turn), 0.4 * a.Size * math.cos(turn))
					g.RodL.CF, g.RodR.CF = rod, rod
				else
					g.ArmL.CF, g.ArmR.CF = ANG(0, 0, rad(30) * sin(now * 14 + i)), ANG(0, 0, rad(30) * sin(now * 12 + i * 2))
				end
			end
		end
	end
	local e = S.Cars[1]
	if e and e.CF and not S.Ends then
		local cf, size = e.CF, e.Size
		local nose = cf * V3(0, 2.4 * size, -3 * size)
		s:Beam("Light", nose, nose + cf.LookVector * 15 - UP * 2, 1.4 * size, 5 * size, GLOW, 0.55)
		if now > (S.Puff or 0) then
			S.Puff = now + (S.V > P.Speed + 4 and 0.035 or 0.07)
			s:Dust(cf * V3(0, 5.2 * size, -1.75 * size), 1, S.V > P.Speed + 4 and WHITE or PALE, 2.6)
		end
		if now > (S.Chuff or 0) and S.V > 2 then
			S.Chuff = now + 5 / math.max(S.V, 8)
			s:Sound("TrainChuff", cf.Position, { Speed = 0.45 + S.V / 200 })
		end
	else
		s:Beam("Light")
	end
	if S.Ends and off > 1.2 then Show.Off(s, true) end
end

local function haunt(s, now)
	local h = s.Haunt
	if h then
		local k = (now - h.T0) / 0.5
		if k >= 1 then
			s.Haunt = nil
			s:Spot("Haunt")
		else
			s:Spot("Haunt", h.At + UP * 0.2, h.R * math.min(k * 3, 1), h.N > 0 and GLOW or MIST, 0.35 + 0.65 * k)
		end
	end
	for i = #s.Rising, 1, -1 do
		local e = s.Rising[i]
		local k = (now - e.T0) / 0.9
		if k >= 1 then
			s:Free(e.A)
			table.remove(s.Rising, i)
		elseif k > 0 then
			e.A.Size = s.Scale * 0.9 * math.min(k * 5, 1) * (1 - math.max(k - 0.75, 0) * 4)
			e.A.CF = CF(e.At + UP * (1 + 13 * k * (2 - k)) + V3(sin(now * 6 + e.No), 0, 0)) * ANG(rad(-14), now * 5 + e.No * 1.6, 0)
			local g = e.A.Groups
			g.Tail.CF = ANG(rad(-18) + rad(16) * sin(now * 15 + e.No), 0, 0)
			g.ArmR.CF, g.ArmL.CF = ANG(0, 0, rad(70)), ANG(0, 0, rad(-70))
		end
	end
end

---------------------------------------------------------------- the passengers
function Show.On.Ghosts(s, list, times)
	s:Sound("GhostOut")
	for i, t in ipairs(times) do
		local a = s:Actor("Ghost", 0.75)
		local m = list[i]
		if a then
			local from = s:Point("Head", (i - 2) * 0.7, 2.6, -0.8)
			local root = m and m.Parent and m.PrimaryPart
			table.insert(s.Ghosts, { A = a, M = m, To = root and root.Position or from, From = from, T0 = s.At + (i - 1) * 0.12, Ends = s.At + t, Side = (i - 2) * 1.0 + 0.3, No = i })
		end
	end
end
function Show.On.Boo(s, p, n)
	s:Sound("GhostBoo", p)
	s:Burst(p + UP, { WHITE, MIST }, 7, { Speed = 12, Up = 2.2, Size = 0.55, Life = 0.5 })
	s:Dust(p + UP, 3, PALE, 1.9)
	s:Ring(s:Ground(p.X, p.Z), s.A.GhostRadius, 0.26, WHITE, 1.4)
	if n > 0 then s:Spark(p + UP * 2, 4, TEAL, 1.8) end
end

local function ghosts(s, now)
	for i = #s.Ghosts, 1, -1 do
		local e = s.Ghosts[i]
		local a = e.A
		local root = e.M and e.M.Parent and e.M.PrimaryPart
		if root then e.To = root.Position end
		local k = (now - e.T0) / math.max(e.Ends - e.T0, 0.05)
		if k >= 1 then
			s:Free(a)
			table.remove(s.Ghosts, i)
		elseif k > 0 then
			local d = e.To - e.From
			local side = V3(-d.Z, 0, d.X)
			side = side.Magnitude > 0.1 and side.Unit or V3(1, 0, 0)
			local function on(u)
				return e.From + d * u + UP * (5 * sin(u * math.pi) + 1.2 * sin(u * 9 + e.No)) + side * e.Side * (6 * sin(u * math.pi) + 1.4 * sin(u * 11))
			end
			local p, q = on(k), on(k + 0.04)
			local scare = math.clamp((k - 0.8) / 0.2, 0, 1)
			a.Size = s.Scale * 0.75 * (0.35 + 0.65 * math.min(k * 5, 1)) * (1 + 0.55 * scare)
			a.CF = CFrame.lookAt(p, q) * ANG(rad(-22) * (1 - scare) + rad(20) * scare, 0, rad(14) * sin(now * 7 + e.No))
			local g = a.Groups
			g.Tail.CF = ANG(rad(-18) + rad(16) * sin(now * 15 + e.No), 0, 0)
			local arm = rad(25 + 55 * scare) + rad(14) * sin(now * 17)
			g.ArmR.CF, g.ArmL.CF = ANG(0, 0, arm), ANG(0, 0, -arm)
			if now > (e.Mist or 0) then
				e.Mist = now + 0.07
				s:Spark(p, 1, GLOW, 1.3)
			end
		end
	end
end

---------------------------------------------------------------- every frame
function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	if s.Run then train(s, s.Run, now) end
	ghosts(s, now)
	-- (somebody who only comes near now hasn't seen it leave)
	s.Missed = not s.Snake and s.State.Nose and (s.Missed or now) or nil
	if s.Missed and now - s.Missed > 1 then Show.Depart(s, s.State.Nose, 0, false) end
	if s.Snake then drive(s, s.Snake, dt, now) end
	if s.Haunt or #s.Rising > 0 then haunt(s, now) end

	-- the clock: once round from train to train
	local lap = math.min((now - s.Last) / s.A.TrainEvery, 1)
	local tick = math.floor(lap * 60) / 60
	g.HandM.CF = ANG(0, 0, rad(-360) * tick)
	g.HandH.CF = ANG(0, 0, rad(-360) * (math.floor(now / 3) % 12) / 12)
	local twelve = s.Plays.Twelve and (now - s.Plays.Twelve.T0) / s.Plays.Twelve.D
	g.Clock.CF = twelve and ANG(0, 0, rad(16) * sin(now * 26) * (1 - twelve)) * CF(0, 0.25 * f * math.abs(sin(now * 13)) * (1 - twelve), 0) or CFrame.identity
	-- the signal drops
	s.Arm = (s.Arm or 0) + (((s.Run or s.Snake) and 1 or 0) - (s.Arm or 0)) * math.min(dt * 9, 1)
	g.Signal.CF = ANG(0, 0, rad(48) * s.Arm)
	-- the station: draws breath while the horn sounds, is thrown back when the train leaves it; brows, and the thing down its throat
	local kick = s.Plays.Kick and (now - s.Plays.Kick.T0) / s.Plays.Kick.D
	local lean = twelve and 5 * twelve + 0.8 * sin(now * 40) * twelve or kick and -7 * sin(kick * 14) * (1 - kick) or 0
	g.Head.CF = ANG(rad(lean), 0, rad(0.6) * sin(now * 1.3))
	local up = twelve and 1 or 0
	s.Brow = (s.Brow or 0) + (up - (s.Brow or 0)) * math.min(dt * 12, 1)
	local frown = 0.05 * sin(now * 1.7)
	g.BrowL.CF = CF(0, (0.3 * s.Brow + frown) * f, 0) * ANG(0, 0, rad(26) * s.Brow)
	g.BrowR.CF = CF(0, (0.3 * s.Brow + frown) * f, 0) * ANG(0, 0, rad(-26) * s.Brow)
	s.Turn = (s.Turn or 0) + dt * (70 + 700 * (twelve or 0))
	g.Swirl.CF = ANG(0, 0, rad(s.Turn % 360))
	if now > (s.Breath or 0) then
		s.Breath = now + 0.4
		s:Dust(s:Point("Head", 0.8 * sin(now * 5), 1.2, -1), 1, PALE, 1.4)
	end
end

function Show.Cleanup(s)
	clear(s)
	Show.Off(s, true)
	for _, e in ipairs(s.Rising) do s:Free(e.A) end
	table.clear(s.Rising)
	for _, e in ipairs(s.Ghosts) do s:Free(e.A) end
	table.clear(s.Ghosts)
end

return Show
