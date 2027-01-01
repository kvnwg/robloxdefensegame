-- Weather Jar: the jar its player chose turns to the front, its cork jumps, and a cloud as wide as the lane climbs out. It has a face,
-- and the weather's temper: Hail grins and spits ice, Snow wears a bobble hat and lets it all fall, Wind blows up its cheeks and turns
-- round to blow, Thunder frowns and throws lightning. Between waves it shrinks and dozes over the umbrella.
-- From the act (Services.Acts.WeatherJar): Hail, Snow, Ice, Wind, Thunder; states Weather, Rest (listed there).
-- Piloted: Over, Puddle, Zap, Gust, Dry; state Pour. The cloud hangs over s.Mine (its own pilot's hand, Controllers.TurretPilots.WeatherJar; s.Pours, s.Water
-- and s.Charge = when the button went down are theirs too) or where the server says; the fuller it is, the fatter.
local ANG, CF, V3, rad, sin, cos, pi = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos, math.pi
local UP = Vector3.yAxis
local hex = Color3.fromHex

local WHITE, ICE, BOLT = hex("ffffff"), hex("9fe4ff"), hex("ffe23d")
local LEAVES = { hex("3f9a1f"), hex("ffffff"), hex("e8a23a"), hex("6cc832"), hex("c9f7e2") }
-- the four tempers: jar (1 to 4), the cloud's colours from the top down, its eyes
local KINDS = {
	Hail    = { No = 1, Top = hex("d9f3ff"), Mid = hex("8fd0f2"), Low = hex("4f9fd4"), Smoke = hex("bfe9ff") },
	Snow    = { No = 2, Top = hex("ffffff"), Mid = hex("e3e9ff"), Low = hex("a9b8ee"), Smoke = hex("ffffff") },
	Wind    = { No = 3, Top = hex("e2fff1"), Mid = hex("9fe6c6"), Low = hex("4fb892"), Smoke = hex("c9f7e2") },
	Thunder = { No = 4, Top = hex("7d6bc4"), Mid = hex("54449c"), Low = hex("352a6e"), Smoke = hex("6b5ab0") },
}
local JARS = { "Cork1", "Cork2", "Cork3", "Cork4" }
local STUFF = { "Stuff1", "Stuff2", "Stuff3", "Stuff4" }
local HIGH = 28           -- studs its middle hangs over the lane (never lower than where it dozes)
local HOME = 7.6          -- while it dozes it lies over the umbrella (studs of the model over its foot)
local DOZE = 0.32         -- how big it is then
local CHANGE = 0.5        -- seconds it takes to turn into another weather
local ZIG = 3             -- pieces of a bolt
local ZIGS, RIBBONS = { "Bolt1", "Bolt2", "Bolt3", "Fork" }, { "Air1", "Air2", "Air3", "Air4" }
local PIECES = 12         -- of a ribbon of wind
-- piloted
local LOW, SMALL = 12, 0.58 -- studs up and how big for its own pilot: the crowd under it has to be seen (others: HIGH, 1)
local THIN = 0.6          -- how big it is when there is nothing left in it, of that
local WATER, DEEP, HOT = hex("58c4f5"), hex("2f9fe0"), hex("fff3a0")
local WETS, CRACKS = {}, {}
for i = 1, 6 do WETS[i], CRACKS[i] = "Wet" .. i, "Crack" .. i end

local Show = { On = {}, OnSet = {}, Props = {}, Wide = 95 }

-- (in studs, about its middle, its face to -Z) blocks on blocks, like the castle: no other cloud in the game is built like this
function Show.Props.Cloud(k)
	k:Box(nil, "CloudMid", 0, 0, 0, 24, 6.4, 11, WHITE)
	k:Box(nil, "CloudTop", -3.4, 4.2, 0.6, 12, 4.4, 8.4, WHITE)
	k:Box(nil, "CloudTop", 5.6, 3.4, 0.2, 8, 3.4, 7.4, WHITE)
	k:Box(nil, "CloudTop", -2.6, 7, 0.9, 6, 2.4, 5.4, WHITE)
	k:Box(nil, "CloudLow", 0, -3.6, 0.3, 20, 2.2, 9, WHITE)
	k:Mirror(function(s)
		k:Box(nil, "CloudMid", s * 13.4, -0.5, 0.4, 5, 4.4, 8, WHITE)
		k:Box(nil, "CloudLow", s * 12.4, -2.8, 0.4, 5, 1.6, 6.4, WHITE)
	end)
	k:Group("Face", nil, 0, 0, -5.5)
	k:Mirror(function(s)
		local eye = k:Group(s < 0 and "EyeL" or "EyeR", "Face", s * 4.4, 0.9, -5.6)
		k:Box("Face", "Shut", s * 4.4, 0.3, -5.66, 2.6, 0.5, 0.4, k.C.Ink) -- (under the eye: what is left when it shuts)
		k:Box(eye, "Eye", s * 4.4, 0.9, -5.7, 2.3, 3.2, 0.5, k.C.Ink)
		k:Box(eye, "Glint", s * 4.4 - 0.45, 1.8, -5.98, 0.8, 0.9, 0.2, WHITE)
		local brow = k:Group(s < 0 and "BrowL" or "BrowR", "Face", s * 4.4, 3.4, -5.8)
		k:Box(brow, "Brow", s * 4.4, 3.4, -5.9, 4, 0.9, 0.8, k.C.Ink)
		local cheek = k:Group(s < 0 and "CheekL" or "CheekR", "Face", s * 7.4, -1.2, -5.6)
		k:Box(cheek, "Cheek", s * 7.4, -1.2, -5.2, 2.8, 1.7, 1.6, hex("ff8fb0"))
	end)
	k:Group("Mouth", "Face", 0, -1.7, -5.6)
	k:Box("Mouth", "Lips", 0, -1.7, -5.7, 4.4, 1.9, 0.5, k.C.Ink)
	k:Group("Teeth", "Mouth", 0, -1.7, -5.9)
	for i = -1, 1 do k:Box("Teeth", "Tooth", i * 1.35, -1.25, -6, 1.1, 0.95, 0.3, WHITE) end
	k:Group("Hat", nil, -2.6, 8.2, 0.9)
	k:Box("Hat", "HatBrim", -2.6, 8.8, 0.9, 7.4, 1.8, 6.8, WHITE)
	k:Box("Hat", "HatTop", -2.6, 11, 0.9, 6, 2.8, 5.4, hex("e8332a"))
	k:Box("Hat", "HatBobble", -2.6, 13.3, 0.9, 2.4, 2.4, 2.4, WHITE)
end
function Show.Props.Stone(k) -- (in studs) a lump of ice
	k:Box(nil, "Ice", 0, 0, 0, 2.6, 2.6, 2.6, ICE)
	k:Box(nil, "Ice", 0.2, 0.15, 0.1, 2.3, 2.3, 2.3, WHITE, { rx = 45, ry = 35 })
end
function Show.Props.Block(k) -- (in studs, from the ground up) what a frozen monster stands in
	k:Box(nil, "Block", 0, 2.9, 0, 5, 5.8, 5, ICE, { transp = 0.45 })
	k:Box(nil, "BlockCap", 0, 6, 0, 4.2, 0.6, 4.2, WHITE)
	k:Box(nil, "BlockEdge", 1.5, 3.6, -2.55, 0.5, 2.6, 0.12, WHITE, { rz = -18 })
end

local function flat(v) return V3(v.X, 0, v.Z) end
local function smooth(k) return k * k * (3 - 2 * k) end

---------------------------------------------------------------- the cloud
local function paint(s, id)
	local c, kind = s.Cloud, KINDS[id]
	if not c then return end
	s:Colour("CloudTop", kind.Top, c)
	s:Colour("CloudMid", kind.Mid, c)
	s:Colour("CloudLow", kind.Low, c)
	s:Colour("Eye", id == "Thunder" and BOLT or hex("1d2140"), c, id == "Thunder" and Enum.Material.Neon or Enum.Material.SmoothPlastic)
	s.Worn = id
end
function Show.Setup(s)
	s.Kind = s.State.Weather or "Hail"
	s.Cloud = s:Actor("Cloud", 1 / s.Scale)
	s.Blocks, s.White = {}, {}
	s.TurnTo = (KINDS[s.Kind].No - 1) * 90
	s.Turned = s.TurnTo
	s.CloudSize = DOZE
	paint(s, s.Kind)
end
-- where it dozes: over the umbrella
local function home(s) return s:Point(nil, 0, HOME, 0) end

function Show.OnSet.Weather(s, v)
	if not KINDS[v] or v == s.Kind then return end
	s.Kind = v
	-- the shorter way round
	local want = (KINDS[v].No - 1) * 90
	s.TurnTo = s.Turned + ((want - s.Turned + 180) % 360 - 180)
	s:Sound("WeatherTurn")
	s.ChangeAt = s.At
	s.Painted = false
end

-- another temper at once (piloted: three of them in two seconds)
local function wear(s, id)
	if s.Kind == id and s.Worn == id then return end
	s.Kind, s.ChangeAt, s.Painted = id, nil, true
	s.TurnTo = s.Turned + (((KINDS[id].No - 1) * 90 - s.Turned + 180) % 360 - 180)
	s.Lit = nil
	paint(s, id)
end

local function hop(s, no) -- a cork jumps and the jar smokes
	s.CorkNo = no
	s:Play("Cork", 0.6, function() end)
	s:Sound("WeatherCork")
	s:Dust(s:Point("Tray", 0, 3.4, -1), 3, KINDS[s.Kind].Smoke, 1.2)
end

-- It goes over `at` and does its thing `lead` seconds from now, for `seconds`. out = true: with its back to the castle.
local function go(s, at, lead, seconds, out)
	s.Job = { From = s.Pos, At = V3(at.X, math.max(at.Y + HIGH, home(s).Y), at.Z), T0 = s.At, Lead = lead, Till = s.At + lead + seconds, Out = out }
	hop(s, KINDS[s.Kind].No)
end
local function middle(points)
	local sum = V3(0, 0, 0)
	for _, p in ipairs(points) do sum += p end
	return sum / #points
end
-- a point under the cloud, spread over it by i
local function under(s, i, wide)
	local a = i * 2.4
	return s.Pos + V3(cos(a) * wide, -5, sin(a) * wide * 0.4)
end

---------------------------------------------------------------- hail
function Show.On.Hail(s, points, lead, gap, fall)
	go(s, middle(points), lead, gap * #points + fall)
	for i, p in ipairs(points) do
		s:Later(lead + (i - 1) * gap, function()
			s.Spat = s.At
			local from = under(s, i, 9)
			s:Throw("Stone", { from, p + UP * 1.2 }, { 0, fall }, { 0, 0 }, { Studs = 2.1, Radius = 1.3, OnEnd = function()
				s:Sound("WeatherHail", p)
				s:Shake(0.3, 0.1, p)
				s:Ring(p, s.A.StoneSplash, 0.25, ICE, 1.6)
				s:Burst(p + UP * 0.8, { WHITE, ICE }, 8, { Speed = 21, Up = 2, Size = 1.15, Life = 0.55 })
			end })
		end)
	end
end

---------------------------------------------------------------- snow
function Show.On.Snow(s, at, lead, seconds, radius)
	go(s, at, lead, seconds)
	s.Fall = { At = at, From = s.At + lead - 0.25, Till = s.At + lead + seconds, R = radius, Next = 0, N = 0 }
	s:Later(lead, function() s:Sound("WeatherSnow", at) end)
	s.WhiteNo = (s.WhiteNo or 0) % 3 + 1
	s.White[s.WhiteNo] = { At = at, R = radius, T0 = s.At + lead, Till = s.At + lead + seconds + 1.6 }
end
local function snowing(s, now)
	local f = s.Fall
	if not f then return end
	if now > f.Till then s.Fall = nil return end
	while f.Next < now do
		f.Next = math.max(f.Next + 0.014, now - 0.05)
		if now >= f.From then
			f.N += 1
			local a, r = f.N * 2.4, f.R * ((f.N * 0.618) % 1) ^ 0.5
			local to = f.At + V3(cos(a), 0, sin(a)) * r
			local from = V3(to.X + 2.5, s.Pos.Y - 5, to.Z)
			local time = 0.62
			s:Cube(from, 0.75 + 0.75 * ((f.N * 0.37) % 1), f.N % 4 == 0 and ICE or WHITE, time, { V = (to - from) / time, Spin = 0.8, Shrink = false })
		end
	end
end
function Show.On.Ice(s, monsters, seconds)
	s:Sound("WeatherFreeze")
	for _, m in ipairs(monsters) do
		local root = m.PrimaryPart
		if root and #s.Blocks < 10 then
			local at = s:Ground(root.Position.X, root.Position.Z)
			local a = s:Actor("Block", 1 / s.Scale)
			if a then
				a.CF = CF(at) * ANG(0, (#s.Blocks * 1.3) % 0.8 - 0.4, 0)
				a.Size = 0.1
				table.insert(s.Blocks, { A = a, T0 = s.At, Till = s.At + seconds, F = math.clamp(root.Size.Y / 2.6, 0.9, 2.4) })
			end
		end
	end
end
local function blocks(s, now)
	for i = #s.Blocks, 1, -1 do
		local b = s.Blocks[i]
		if now > b.Till then
			local at = b.A.CF.Position
			s:Sound("WeatherThaw", at)
			s:Burst(at + UP * 3 * b.F, { WHITE, ICE }, 9, { Speed = 17, Up = 1.3, Size = 1, Life = 0.55 })
			s:Free(b.A)
			table.remove(s.Blocks, i)
		else
			b.A.Size = b.F * math.min((now - b.T0) / 0.12, 1)
		end
	end
	for i, w in pairs(s.White) do
		local n = "White" .. i
		if now > w.Till then
			s:Spot(n)
			s.White[i] = nil
		elseif now > w.T0 then
			local k = math.clamp((w.Till - now) / 1.6, 0, 1)
			s:Spot(n, w.At, w.R * math.min(0.25 + (now - w.T0) * 0.9, 1), WHITE, 1 - 0.68 * k)
		end
	end
end

---------------------------------------------------------------- wind
-- A ribbon of air as a pen draws it: down from the mouth, along the lane, and a curl at its end. k 0 to 1 = how far along.
local CURL = 0.62 -- (from here on it curls)
local function ribbon(w, i, mouth, k)
	local side = ((i - 0.5) / #RIBBONS - 0.5) * w.Wide * 0.86
	local long = 0.55 + 0.45 * ((i * 0.618) % 1)
	local high = 3 + (i % 2) * 3.2
	local function lane(u) return w.A:Lerp(w.B, u * long) + w.Side * (side + 1.3 * sin(u * 9 + i)) + UP * high end
	if k < 0.25 then -- (a bow, not a stick)
		local u, over = k / 0.25, w.A + w.Side * side * 0.6 + UP * (high + 1)
		return mouth:Lerp(over, u):Lerp(over:Lerp(lane(0.25), u), u)
	end
	if k < CURL then return lane(k) end
	local r = 3.6 * (1 - 0.6 * (k - CURL) / (1 - CURL))
	local a = (k - CURL) / (1 - CURL) * 1.3 * 2 * pi
	return lane(CURL) + UP * r * (1 - cos(a)) + w.Dir * r * sin(a) * 1.25
end

function Show.On.Wind(s, a, b, lead, seconds, wide)
	local dir = flat(b - a).Unit
	local side = V3(-dir.Z, 0, dir.X)
	s.WindSide = -(s.WindSide or -1)
	-- it blows from beside the lane, so the wall it blows from still sees the lane, and its cheeks
	local from = a + side * s.WindSide * (wide * 0.5 + 9) - dir * 2
	go(s, from, lead, seconds, (dir - side * s.WindSide).Unit)
	s:Sound("WeatherBreath")
	s.Gust = { A = a, B = b, Dir = dir, Side = side, T0 = s.At + lead, D = seconds, Wide = wide, Next = 0, N = 0 }
	s:Later(lead, function()
		s:Sound("WeatherWind", (a + b) / 2)
		s:Shake(0.5, 0.5, a)
	end)
end
local function blowing(s, now)
	local w = s.Gust
	if not w then return end
	local t = now - w.T0
	if t > w.D + 0.25 then
		for _, n in ipairs(RIBBONS) do s:Rope(n) end
		s.Gust = nil
		return
	end
	if t < 0 then return end
	local c = s.Cloud
	local mouth = c and c.CF and (c.CF * CF(0, -1.7 * c.Size, -7 * c.Size)).Position or s.Pos
	for i, n in ipairs(RIBBONS) do
		local k = (t - (i * 5 % 4) * 0.13) / (w.D * 0.72) * 1.45 -- the head; the tail comes 0.45 behind it
		local from, to = math.clamp(k - 0.45, 0, 1), math.clamp(k, 0, 1)
		if to - from > 0.02 then
			local list = {}
			for j = 0, PIECES do list[j + 1] = ribbon(w, i, mouth, from + (to - from) * j / PIECES) end
			s:Rope(n, list, 0.5, 1.35, i % 2 == 1 and WHITE or KINDS.Wind.Smoke)
		else
			s:Rope(n)
		end
	end
	while w.Next < now and t < w.D do
		w.Next = math.max(w.Next + 0.019, now - 0.06)
		w.N += 1
		local side = (((w.N * 0.618) % 1) - 0.5) * w.Wide
		local from = w.A:Lerp(w.B, 0.7 * ((w.N * 0.37) % 1)) + w.Side * side + UP * (0.6 + 3 * ((w.N * 0.23) % 1))
		-- what lies on the lane flies along: grass, leaves
		s:Cube(from, 0.8 + 0.7 * ((w.N * 0.71) % 1), LEAVES[w.N % #LEAVES + 1], 0.55, { V = w.Dir * 34 + UP * 9, G = 12, Spin = 2.4 })
	end
end

---------------------------------------------------------------- thunder
function Show.On.Thunder(s, points, lead, gap)
	go(s, middle(points), lead, gap * #points + 0.2)
	for i, p in ipairs(points) do
		s:Later(lead + (i - 1) * gap, function()
			s.Flash = s.At
			local from = under(s, i, 8)
			local list, side = { from }, V3(sin(i * 2.1), 0, cos(i * 2.1))
			for n = 1, ZIG - 1 do list[n + 1] = from:Lerp(p, n / ZIG) + side * (n % 2 == 1 and 3.4 or -3) end
			list[ZIG + 1] = p
			s.Bolt = { P = list, T0 = s.At, Fork = list[2] + side * 6 - UP * 7 }
			s:Sound("WeatherBolt", p)
			s:Shake(0.55, 0.14, p)
			s:Ring(p, s.A.BoltSplash, 0.28, BOLT, 2)
			s:Burst(p + UP * 0.6, { BOLT, hex("c49bff"), WHITE }, 9, { Speed = 23, Up = 2, Size = 0.8, Life = 0.45 })
			s:Spot("Burn" .. (i % 3), p, 3.4, hex("3a2f5c"), 0.35)
			s:Later(0.9, function() if not s.Gone then s:Spot("Burn" .. (i % 3)) end end)
		end)
	end
end
local function lightning(s, now)
	local b = s.Bolt
	if not b then return end
	local t = now - b.T0
	if t > 0.17 then
		for _, n in ipairs(ZIGS) do s:Beam(n) end
		s.Bolt = nil
		return
	end
	local w = t < 0.09 and 1 or 0.55
	for n = 1, ZIG do s:Beam(ZIGS[n], b.P[n], b.P[n + 1], 2 * w, 2 * w, BOLT, 0) end
	s:Beam("Fork", b.P[2], b.Fork, 1.5 * w, 0.3, BOLT, 0)
end

---------------------------------------------------------------- piloted
function Show.On.Over(s, from, to, time)
	s.Trip = { A = from, B = to, T0 = s.At, D = time, Till = s.At + 4 }
	s.Job = nil
end

function Show.On.Puddle(s, no, at)
	s.Wet = s.Wet or {}
	s.Wet[no] = { At = at, T0 = s.At, Till = s.At + s.A.Pilot.Puddle.Lasts + 1 }
end
function Show.On.Dry(s)
	for _, w in pairs(s.Wet or {}) do w.Till = math.min(w.Till, s.At + 0.5) end
	s.Trip = nil
end

-- one great bolt, and through the puddles it runs on along the ground
function Show.On.Zap(s, at, points, mobs)
	s.Flash, s.ZapAt = s.At, s.At
	local from = (s.Pos or home(s)) - UP * 3
	s.N = (s.N or 0) + 1
	local side = V3(sin(s.N * 2.1), 0, cos(s.N * 2.1))
	local list = { from }
	for n = 1, ZIG - 1 do list[n + 1] = from:Lerp(at, n / ZIG) + side * (n % 2 == 1 and 2.6 or -2.2) end
	list[ZIG + 1] = at
	s.Bolt = { P = list, T0 = s.At, Fork = list[2] + side * 5 - UP * 5 }
	s:Sound("WeatherBolt", at)
	s:Shake(#points > 0 and 0.9 or 0.45, 0.18, at)
	s:Ring(at, s.A.Pilot.Strikes, 0.28, BOLT, 2)
	s:Burst(at + UP * 0.6, { BOLT, hex("c49bff"), WHITE }, 10, { Speed = 24, Up = 2, Size = 0.9, Life = 0.45 })
	hop(s, KINDS.Thunder.No)
	if #points == 0 then return end
	-- the nearest puddle first, then always the next one
	local left, way, here = table.clone(points), { at }, at
	while #left > 0 do
		local best = 1
		for i, q in ipairs(left) do if (q - here).Magnitude < (left[best] - here).Magnitude then best = i end end
		here = table.remove(left, best)
		table.insert(way, here)
	end
	s.Crack = { Way = way, T0 = s.At }
	for _, w in pairs(s.Wet or {}) do w.Hot, w.Till = s.At, math.min(w.Till, s.At + 0.55) end
	for i, q in ipairs(way) do if i > 1 and i <= 5 then s:Ring(q + UP * 0.2, s.A.Pilot.Puddle.R, 0.3, BOLT, 1.8) end end
	for i, m in ipairs(mobs) do
		local root = i <= 12 and m.PrimaryPart
		if root then s:Later(0.02 * i, function() s:Burst(root.Position + UP, { BOLT, WHITE }, 3, { Speed = 15, Up = 2.4, Size = 0.75, Life = 0.4 }) end) end
	end
end

function Show.On.Gust(s, a, b)
	local dir = flat(b - a)
	dir = dir.Magnitude > 0.1 and dir.Unit or V3(0, 0, -1)
	s.BlewAt, s.BlewTo = s.At, dir
	s:Sound("WeatherWind", (a + b) / 2)
	s:Shake(0.4, 0.3, a)
	s.Gust = { A = a, B = b, Dir = dir, Side = V3(-dir.Z, 0, dir.X), T0 = s.At, D = 0.55, Wide = s.A.Pilot.Gust.Wide, Next = 0, N = 0 }
	hop(s, KINDS.Wind.No)
end

-- what falls out of it: a drizzle always, hail while it pours
local function falls(s, now, at, pours)
	local wide = s.A.Pilot.Wide
	while (s.NextDrop or 0) < now do
		s.NextDrop = math.max((s.NextDrop or 0) + (pours and 0.05 or 0.09), now - 0.05)
		s.Drops = (s.Drops or 0) + 1
		local a, r = s.Drops * 2.4, wide * ((s.Drops * 0.618) % 1) ^ 0.5
		local to = at + V3(cos(a), 0, sin(a)) * r
		local from = V3(s.Pos.X + cos(a) * r * 0.55, s.Pos.Y - 2, s.Pos.Z + sin(a) * r * 0.4)
		s:Cube(from, 0.5, s.Drops % 3 == 0 and WHITE or WATER, 0.34, { V = (to - from) / 0.34, Shrink = false })
	end
	if not pours then return end
	while (s.NextStone or 0) < now do
		s.NextStone = math.max((s.NextStone or 0) + 0.075, now - 0.05)
		s.Stones = (s.Stones or 0) + 1
		local no = s.Stones
		local a, r = no * 2.4, wide * ((no * 0.37) % 1) ^ 0.5
		local to = s:Ground(at.X + cos(a) * r, at.Z + sin(a) * r)
		local from = V3(s.Pos.X + cos(a) * r * 0.5, s.Pos.Y - 2.5, s.Pos.Z + sin(a) * r * 0.4)
		s.Spat = now
		s:Throw("Stone", { from, to + UP }, { 0, 0.3 }, { 0, 0 }, { Studs = s.Pilot and 0.75 or 1.3, Radius = 1, OnEnd = function()
			if no % 2 == 0 then s:Sound("WeatherHail", to) end
			s:Burst(to + UP * 0.6, { WHITE, ICE, WATER }, 3, { Speed = 15, Up = 2, Size = 0.9, Life = 0.4 })
		end })
	end
end

local function puddles(s, now)
	for i, n in ipairs(WETS) do
		local w = s.Wet and s.Wet[i]
		if w and now > w.Till then
			s.Wet[i], w = nil, nil
			s:Spot(n)
		end
		if w then
			local k = math.min(0.35 + (now - w.T0) * 1.6, 1) * math.clamp((w.Till - now) / 0.5, 0, 1)
			local hot = w.Hot and now - w.Hot < 0.3
			s:Spot(n, w.At + UP * 0.02 * i, s.A.Pilot.Puddle.R * k, hot and (now * 24 % 2 < 1 and HOT or BOLT) or i % 2 == 0 and WATER or DEEP:Lerp(WATER, 0.7), hot and 0 or 0.28)
			if w.Hot and not w.Steamed then
				w.Steamed = true
				s:Dust(w.At + UP * 2, 3, WHITE, 2.2)
			end
		end
	end
	local c = s.Crack
	if not c then return end
	local t = now - c.T0
	if t > 0.34 then
		for _, n in ipairs(CRACKS) do s:Beam(n) end
		s.Crack = nil
		return
	end
	-- (first out of the cloud into every puddle at once, then from puddle to puddle)
	local fan = t < 0.14
	local w = fan and 1.15 or t < 0.24 and 1 or 0.5
	for i, n in ipairs(CRACKS) do
		local a, b = c.Way[i], c.Way[i + 1]
		if b and fan then
			s:Beam(n, s.Pos - UP * 2, b + UP, 1.1, 2.6, BOLT, 0)
		elseif b then
			local jag = V3(sin(now * 70 + i), 0, cos(now * 90 + i)) * 1.6
			s:Beam(n, a + UP * 1.4 + jag * (i > 1 and 1 or 0), b + UP * 1.4 - jag, 2.2 * w, 1.6 * w, BOLT, 0)
		else
			s:Beam(n)
		end
	end
end

-- where its pilot has it: the ground under it, or nil
local function flown(s, now)
	if s.Mine then return s.Mine end
	local t = s.Trip
	if not t or not s.Model:GetAttribute("Piloting") and now > t.Till then return nil end
	return t.A:Lerp(t.B, math.clamp((now - t.T0) / t.D, 0, 1))
end

---------------------------------------------------------------- every frame
-- It hangs over the crowd, leans the way it goes, and is as fat as there is hail in it.
local function led(s, dt, now, at)
	local mine, P = s.Mine ~= nil, s.A.Pilot
	local pours = s.Pours
	if not mine then
		pours = s.State.Pour == true
		s.Water = s.BlewAt and now - s.BlewAt < 0.1 and 1 or math.clamp((s.Water or 1) + (pours and -dt / P.Pours or dt / P.Fills), 0, 1)
	end
	local blew = s.BlewAt and now - s.BlewAt < 0.5
	wear(s, blew and "Wind" or (s.Charge or s.ZapAt and now - s.ZapAt < 0.45) and not pours and "Thunder" or "Hail")
	falls(s, now, at, pours)
	local h = home(s)
	local over = math.clamp(1.6 - flat(at - h).Magnitude / (6 * s.Scale), 0, 1) -- (never into its own umbrella)
	local to = V3(at.X, at.Y + (s.Pilot and LOW or HIGH), at.Z)
	to = V3(to.X, to.Y + math.max(h.Y + 5 - to.Y, 0) * over, to.Z)
	local was = s.Pos
	s.Pos = s.Pos:Lerp(to, 1 - math.exp(-(mine and 22 or 9) * dt))
	local v = (s.Pos - was) / math.max(dt, 1e-3)
	s.Lean = (s.Lean or Vector3.zero):Lerp(V3(math.clamp(v.X, -40, 40), 0, math.clamp(v.Z, -40, 40)), 1 - math.exp(-8 * dt))
	return (s.Pilot and SMALL or 1) * (THIN + (1 - THIN) * s.Water), pours, blew
end

local function cloud(s, dt, now)
	local h = home(s)
	s.Pos = s.Pos or h
	local at = flown(s, now)
	local fat, pours, blew
	if at then
		s.Job = nil
		fat, pours, blew = led(s, dt, now, at)
	elseif s.Led then
		s.Lean, s.Charge = nil, nil
		wear(s, KINDS[s.State.Weather] and s.State.Weather or "Hail")
	end
	s.Led = at ~= nil
	local kind, job = KINDS[s.Kind], s.Job
	if job and now > job.Till + 2.2 then job, s.Job = nil, nil end -- (nobody left: it goes home)
	local want, size, face = h, DOZE, s.Face or -flat(s.Hitbox.CFrame.LookVector) -- (it looks at whoever stands behind the wall)
	if job then
		local k = math.clamp((now - job.T0) / job.Lead, 0, 1)
		want = (job.From or h):Lerp(job.At, smooth(k))
		size = 1
		s.Pos = want
		local back = flat(h - job.At)
		face = job.Out or (back.Magnitude > 1 and back.Unit or face)
	elseif at then
		size = fat
		local back = flat(h - s.Pos)
		face = blew and s.BlewTo or back.Magnitude > 1 and back.Unit or face
	else
		s.Pos = s.Pos:Lerp(h, math.min(dt * 2.4, 1))
	end
	s.Face = face
	-- another weather: it shrinks to a puff and comes out in the new colours
	local puff = 1
	if s.ChangeAt then
		local k = (now - s.ChangeAt) / CHANGE
		puff = math.max(math.abs(1 - 2 * k), 0.12)
		if k >= 0.5 and not s.Painted then
			s.Painted = true
			paint(s, s.Kind)
			s:Dust(s.Pos, 5, kind.Smoke, 2.2)
			hop(s, kind.No)
		end
		if k >= 1 then s.ChangeAt = nil puff = 1 end
	end
	s.CloudSize += (size - s.CloudSize) * math.min(dt * (job and 7 or at and 9 or 2.6), 1)
	local a = s.Cloud
	if not a then return end
	local busy = pours or job and now > job.T0 + job.Lead and now < job.Till
	local breath = 1
	if job and s.Kind == "Wind" then -- it breathes in, then blows itself thin
		local k = (now - job.T0) / job.Lead
		breath = k < 1 and 1 + 0.22 * smooth(math.max(k, 0)) or math.max(1.22 - 0.3 * (k - 1) * job.Lead / 0.6, 0.92)
	end
	if s.Charge then breath = 1 - 0.16 * math.min((now - s.Charge) / 0.1, 1) elseif blew then breath = 1.3 - 0.6 * (now - s.BlewAt) end
	a.Size = s.CloudSize * puff * breath
	local kick = s.Spat and math.max(1 - (now - s.Spat) / 0.12, 0) or 0
	local boom = s.Flash and math.max(1 - (now - s.Flash) / 0.14, 0) or 0
	local yaw = math.atan2(-face.X, -face.Z)
	s.Yaw = s.Yaw or yaw
	s.Yaw += ((yaw - s.Yaw + pi) % (2 * pi) - pi) * math.min(dt * 8, 1)
	a.CF = CF(s.Pos + UP * (0.9 * sin(now * 1.3) * s.CloudSize + kick * 1.1 + boom * 0.8)) * ANG(0, s.Yaw, 0)
		* ANG(rad(job and (job.Out and -24 or -14) or at and -8 or 0), 0, rad(2.5) * sin(now * 1.1) + (busy and s.Kind == "Thunder" and rad(2) * sin(now * 60) * boom or 0))
	if s.Lean and s.Lean.Magnitude > 1 then
		local axis = UP:Cross(s.Lean.Unit)
		a.CF = CFrame.fromAxisAngle(axis, rad(0.55) * s.Lean.Magnitude) * (a.CF - a.CF.Position) + a.CF.Position
	end
	-- (lit from inside as it strikes)
	local lit = boom > 0.35
	if s.Kind == "Thunder" and s.Lit ~= lit and s.Worn == "Thunder" then
		s.Lit = lit
		s:Colour("CloudLow", lit and hex("f3e9ff") or kind.Low, a)
		s:Colour("CloudMid", lit and hex("a08ce8") or kind.Mid, a)
	end
	-- its face
	local G = a.Groups
	local worn, doze = s.Worn, not job and not at
	local shut = doze or (now * 0.31) % 1 < 0.04 or at and s.Water < 0.06 -- (nothing left in it: it squeezes its eyes shut)
	local f = a.Size
	G.EyeL.CF = shut and CF(0, 0, 3 * f) or CFrame.identity -- (into the cloud)
	G.EyeR.CF = G.EyeL.CF
	local cross = worn == "Thunder" and rad(24) or worn == "Hail" and rad(9) or worn == "Wind" and rad(-6) or rad(-14)
	local browY = (worn == "Thunder" and -0.9 or worn == "Snow" and 0.6 or 0) + (doze and -1.2 or 0)
	G.BrowL.CF = CF(0, browY * f, 0) * ANG(0, 0, -cross)
	G.BrowR.CF = CF(0, browY * f, 0) * ANG(0, 0, cross)
	local blow = worn == "Wind" and (job or at) and 1 or 0
	G.CheekL.CF = CF(-3 * f * blow, 0, -1.6 * f * blow) * ANG(0, 0.5 * blow, 0)
	G.CheekR.CF = CF(3 * f * blow, 0, -1.6 * f * blow) * ANG(0, -0.5 * blow, 0)
	G.Mouth.CF = CF(0, (kick * -0.5 + (busy and 0.25 * sin(now * 40) or 0)) * f, -0.5 * f * blow) * ANG(0, 0, blow * pi / 2)
	G.Teeth.CF = (worn == "Hail" or worn == "Thunder") and CFrame.identity or CF(0, 0, 3 * f)
	G.Hat.CF = worn == "Snow" and CF(0, 0.2 * f * sin(now * 5), 0) * ANG(0, 0, rad(4) * sin(now * 2.2)) or CF(2.6 * f, -11 * f, 0) -- (inside the cloud)
	if job or at then s:Spot("Shade", V3(s.Pos.X, s:Ground(s.Pos.X, s.Pos.Z).Y, s.Pos.Z), 11 * s.CloudSize, hex("24304a"), 0.72) else s:Spot("Shade") end
end

function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	cloud(s, dt, now)
	snowing(s, now)
	blowing(s, now)
	lightning(s, now)
	puddles(s, now)
	blocks(s, now)

	-- the tray turns to its jar, the umbrella sways and spins when it changes
	s.Turned += (s.TurnTo - s.Turned) * math.min(dt * 9, 1)
	g.Tray.CF = ANG(0, rad(s.Turned), 0)
	s.Spin = (s.Spin or 0) + dt * (s.ChangeAt and 9 or s.Job and 1.6 or 0.5)
	local gust = s.Gust and 1 or 0
	g.Umbrella.CF = ANG(rad(3) * sin(now * 1.7) + rad(9) * gust * sin(now * 11), s.Spin, rad(3) * cos(now * 1.4))
	local no = KINDS[s.Kind].No
	local cork = s.Plays.Cork and sin((now - s.Plays.Cork.T0) / s.Plays.Cork.D * pi) or 0
	for i = 1, 4 do
		local on = i == no
		g[JARS[i]].CF = CF(0, (on and 0.2 + 0.07 * sin(now * 7) or 0) * f + (s.CorkNo == i and 1.5 * f * cork or 0), 0) * ANG(rad(on and 10 or 0), s.CorkNo == i and cork * 6 or 0, 0)
		local fast = on and 3 or 1
		local st = g[STUFF[i]]
		if i == 1 then st.CF = CF(0, (on and 0.16 or 0.04) * f * math.abs(sin(now * 5 * fast)), 0) * ANG(0, now * 0.8 * fast, 0)
		elseif i == 4 then st.CF = CF(0.05 * f * sin(now * 31) * fast * ((now * 1.1) % 1 < 0.3 and 1 or 0), 0, 0) * ANG(0, now * 0.5, 0)
		else st.CF = CF(0, 0.06 * f * sin(now * 2 + i), 0) * ANG(0, now * (i == 3 and 5 or 0.9) * fast, 0) end
	end
	if s.State.Rest and now > (s.NextPuff or 0) then
		s.NextPuff = now + 1.1
		s:Dust(s:Point("Tray", 0, 3.6, -1), 1, KINDS[s.Kind].Smoke, 1.4)
	end
end

function Show.Cleanup(s)
	for _, b in ipairs(s.Blocks) do s:Free(b.A) end
	table.clear(s.Blocks)
end

return Show
