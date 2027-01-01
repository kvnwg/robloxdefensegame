-- Tornado Jar: the tornado goes round in its jar and rattles the lid. When somebody comes the lid flies open, it slips over the edge as
-- a wisp and is as tall as a tower when it is down. It wanders, its head always a little behind its foot, with a scarecrow, a
-- fence, a haystack and a tree flying round in it. In a gust it swells, and monsters go up round and round it, and out. What it takes in
-- shows: it burns, it is a waterspout or a blizzard, or logs whirl along.
-- Piloted, things lie about on the lane (a campfire, a heap of snow, logs, a cow). It takes them along, and with three of them in it it glows gold and is a
-- size bigger, until everything flies out.
-- From the act (Services.Acts.TornadoJar): Out, Go, Gust, Thud, Home, Thing, Pick, Burst; state Mix, Load (listed there). From its pilot
-- (Controllers.TurretPilots.TornadoJar): s.Mine = where it is, here and now.
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local UP = Vector3.yAxis

local function hex(h) return Color3.fromHex(h) end
local EARTH = { hex("a88a5e"), hex("c8ad7c"), hex("8a6a44") }
local DUST = hex("e2d6b8")
-- the colours of its two kinds of rings, and of what flies off it
local LOOK = {
	None = { hex("c3d6e0"), hex("8caabc"), hex("ffffff") },
	F = { hex("ffb02e"), hex("ff5a1f"), hex("ffd23a") },
	W = { hex("4fb4f2"), hex("2f78cc"), hex("bfe8ff") },
	S = { hex("ffffff"), hex("bfe3f7"), hex("ffffff") },
	Full = { hex("ffe27a"), hex("f7b733"), hex("ffffff") }, -- (three of them in it)
}

local RINGS = 12
local STEP = 1.95                          -- studs from one ring to the next
local TWIST = rad(47)                      -- ...and how much farther each is turned: their streaks make one line winding up it
local function wide(i) return 3 + 0.6 * (i - 1) + 0.075 * (i - 1) ^ 2 end
-- what flies round in it: the ring it is at, studs out, turns a second
local JUNK = { { "Fence", 2.5, 4.8, 0.75 }, { "Hay", 5, 6.6, 0.6 }, { "Tree", 8, 8.4, 0.46 }, { "Crow", 10, 10, 0.52 } }
local LOGS = 3

local Show = { On = {}, OnSet = {}, Props = {} }

-- (in studs, its foot at 0; thin: for its pilot, who has to see what is behind it)
local function build(k, thin: boolean?)
	for i = 1, RINGS do
		local g, w, y = "Ring" .. i, wide(i), 1.1 + (i - 1) * STEP
		local through = thin and i > 3 and { transp = math.min(0.16 + 0.06 * (i - 3), 0.6) } or nil
		k:Group(g, nil, 0, y, 0)
		k:Disc(g, i % 2 == 0 and "WindA" or "WindB", 0, y, 0, w, 1.5, LOOK.None[i % 2 + 1], through)
		k:Box(g, "Streak", w * 0.44, y, 0, w * 0.15, 0.8, math.min(w * 0.6, 5.5), LOOK.None[3])
		if i == RINGS and not thin then -- (from the wall you look into its eye)
			k:Disc(g, "WindB", 0, y + 0.7, 0, w * 0.72, 0.4, LOOK.None[1])
			k:Disc(g, "WindA", w * 0.05, y + 0.9, 0, w * 0.42, 0.3, LOOK.None[2])
			for n = 0, 2 do
				local r, t = w * (0.42 - n * 0.09), n * 2.1
				k:Box(g, "Streak", cos(t) * r, y + 0.8 + n * 0.08, sin(t) * r, 0.7, 0.4, r * 0.9, LOOK.None[3], { ry = -math.deg(t) })
			end
		end
	end
	local function at(n) -- (each about the storm's middle; the show turns it)
		local j = JUNK[n]
		k:Group(j[1], nil, 0, 1.1 + (j[2] - 1) * STEP, 0)
		return j[1], j[3], 1.1 + (j[2] - 1) * STEP
	end
	local g, x, y = at(1)
	for i = -1, 1, 2 do k:Box(g, "Fence", x, y, i * 0.9, 0.3, 2.2, 0.5, k.C.PaleWood) end
	k:Box(g, "Fence", x + 0.1, y + 0.3, 0, 0.24, 0.5, 2.9, k.C.PaleWood)
	g, x, y = at(2)
	k:Box(g, "Hay", x, y, 0, 1.9, 1.5, 2.3, k.C.Yellow, { rx = 20 })
	k:Box(g, "HayBand", x, y, 0, 2, 1.6, 0.3, k.C.Red, { rx = 20 })
	g, x, y = at(3)
	k:Box(g, "Trunk", x, y - 1.2, 0, 0.8, 2.4, 0.8, k.C.DarkWood, { rz = 30 })
	k:Box(g, "Leaves", x - 0.8, y + 0.8, 0, 2.6, 2.2, 2.6, k.C.Green, { rz = 30 })
	g, x, y = at(4)
	k:Box(g, "Crow", x, y, 0, 0.36, 3.4, 0.36, k.C.DarkWood, { rx = 26 })
	k:Box(g, "Crow", x, y + 0.5, 0.3, 0.7, 1.2, 3, k.C.Orange, { rx = 26 })
	k:Box(g, "Crow", x, y + 1.7, 0.8, 1, 1, 1, k.C.Cream, { rx = 26 })
	k:Box(g, "Crow", x, y + 2.3, 1.1, 1.6, 0.3, 1.6, k.C.DarkWood, { rx = 26 })
end
function Show.Props.Storm(k) build(k) end
function Show.Props.Thin(k) build(k, true) end
function Show.Props.Log(k)
	k:Disc(nil, "Log", 0, 0, 0, 1.5, 4.6, k.C.Wood, { axis = "Z" })
	k:Disc(nil, "LogEnd", 0, 0, 0, 1.2, 4.7, k.C.PaleWood, { axis = "Z" })
end

-- what lies about for its pilot, each as big as a cart (in studs, its foot at 0)
local AIM = hex("ffab14")
local STONE, COW, PINK = hex("8d8f98"), { hex("ffffff"), hex("fff6e6") }, hex("ff9db0")
function Show.Props.Thing_F(k)
	for i = 0, 6 do k:Box(nil, "Stone", cos(i * 0.9) * 2.4, 0.5, sin(i * 0.9) * 2.4, 1.3, 1, 1.1, STONE, { ry = i * 51 }) end
	for i = 0, 2 do k:Box(nil, "Wood", 0, 0.9, 0, 0.8, 0.8, 4, k.C.DarkWood, { ry = i * 60, rx = 12 }) end
	k:Group("Flame", nil, 0, 1, 0)
	k:Box("Flame", "FlameA", 0, 2.2, 0, 2.1, 2.6, 2.1, LOOK.F[2], { glow = true, ry = 20 })
	k:Box("Flame", "FlameB", 0.2, 3.7, 0.1, 1.4, 2, 1.4, LOOK.F[1], { glow = true, ry = 50 })
	k:Box("Flame", "FlameC", 0, 5, 0, 0.8, 1.4, 0.8, LOOK.F[3], { glow = true, ry = 10 })
end
function Show.Props.Thing_S(k)
	k:Ball(nil, "Snow", 0, 1.2, 0, 4.6, LOOK.S[1])
	k:Ball(nil, "Snow", 1.7, 0.9, 0.9, 3, LOOK.S[2])
	k:Ball(nil, "Snow", -1.6, 1, 0.6, 3.2, LOOK.S[1])
	k:Ball(nil, "Snow", 0.2, 3.3, 0, 2.6, LOOK.S[1])
	k:Box(nil, "Shovel", 1.5, 3.4, -0.6, 0.3, 4, 0.3, k.C.Wood, { rz = -24 })
	k:Box(nil, "Shovel", 2.35, 5.2, -0.6, 1.2, 0.3, 0.3, k.C.Red, { rz = -24 })
end
function Show.Props.Thing_L(k)
	for i = -1, 1 do
		k:Disc(nil, "Log", i * 1.55, 0.8, 0, 1.5, 5.4, k.C.Wood, { axis = "Z" })
		k:Disc(nil, "LogEnd", i * 1.55, 0.8, 0, 1.15, 5.5, k.C.PaleWood, { axis = "Z" })
	end
	k:Disc(nil, "Log", 0, 2.2, 0, 1.6, 5, k.C.Wood, { axis = "Z" })
	k:Disc(nil, "LogEnd", 0, 2.2, 0, 1.2, 5.1, k.C.PaleWood, { axis = "Z" })
	k:Box(nil, "Axe", 0.3, 4, 0.4, 0.26, 2.6, 0.26, k.C.PaleWood, { rz = 20 })
	k:Box(nil, "Axe", 0, 3.1, 0.4, 1, 0.9, 0.24, k.C.Steel, { rz = 20 })
end
function Show.Props.Thing_C(k) -- (she looks to -Z)
	k:Box(nil, "Cow", 0, 2.7, 0.3, 2.5, 2.3, 4.2, COW)
	k:Box(nil, "Patch", 0.7, 3.2, 1.1, 1.2, 1.4, 1.6, k.C.Ink)
	k:Box(nil, "Patch", -0.8, 2.6, -0.4, 1, 1.3, 1.4, k.C.Ink)
	for x = -1, 1, 2 do for z = -1, 1, 2 do k:Box(nil, "Leg", x * 0.8, 0.8, 0.3 + z * 1.5, 0.66, 1.6, 0.66, COW) end end
	k:Box(nil, "Udder", 0, 1.5, 1.1, 1, 0.5, 1, PINK)
	k:Group("Face", nil, 0, 3.6, -1.7)
	k:Box("Face", "Cow", 0, 4, -2.4, 1.6, 1.6, 1.5, COW)
	k:Box("Face", "Muzzle", 0, 3.6, -3.3, 1.7, 0.9, 0.7, PINK)
	for x = -1, 1, 2 do
		k:Box("Face", "Eye", x * 0.52, 4.3, -3.18, 0.46, 0.6, 0.1, k.C.Ink)
		k:Box("Face", "Ear", x * 1.15, 4.5, -2.1, 0.8, 0.4, 0.3, k.C.Ink, { rz = x * -16 })
		k:Box("Face", "Horn", x * 0.6, 5.1, -2.2, 0.3, 0.7, 0.3, k.C.PaleWood)
	end
	k:Box("Face", "Bell", 0, 2.9, -2, 0.7, 0.7, 0.6, LOOK.Full[2])
end
-- (over the one to fetch, for its pilot only)
function Show.Props.Arrow(k)
	for x = -1, 1, 2 do k:Box(nil, "Arrow", x * 1.1, 1.1, 0, 1, 3.4, 1, AIM, { rz = x * -45, glow = true }) end
	k:Box(nil, "Arrow", 0, 2.8, 0, 1, 4.4, 1, AIM, { glow = true })
end

function Show.Setup(s)
	s.Lids, s.Spin, s.Logs, s.Loads, s.Out = 0, 0, {}, {}, {}
end

---------------------------------------------------------------- colours
local function mixOf(s) return s.State.Mix or "" end
local function loadOf(s) return s.State.Load or "" end
local FULL = 3

local function look(s)
	local mix = mixOf(s) .. loadOf(s)
	if #loadOf(s) >= FULL then return "Full" end
	for _, c in ipairs({ "F", "W", "S" }) do if mix:find(c) then return c end end
	return "None"
end

local function paint(s)
	local c = look(s)
	if not s.Storm or s.Painted == c then return end
	s.Painted = c
	local glow = (c == "F" or c == "Full") and Enum.Material.Neon or Enum.Material.SmoothPlastic
	s:Colour("WindB", LOOK[c][1], s.Storm, glow)
	s:Colour("WindA", LOOK[c][2], s.Storm, glow)
	s:Colour("Streak", LOOK[c][3], s.Storm, glow)
end

function Show.OnSet.Load(s)
	paint(s)
	if #loadOf(s) >= FULL and s.Foot then
		s:Sound("RevealPop", s.Foot, { Speed = 0.9 })
		s:Ring(s.Foot, 18, 0.5, LOOK.Full[1], 3.4)
	end
end
function Show.OnSet.Mix(s)
	paint(s)
	if s.Foot and mixOf(s) ~= "" then
		s:Sound("JarTake", s.Foot)
		s:Ring(s.Foot, 14, 0.5, LOOK[look(s)][1], 2.6)
	end
end

---------------------------------------------------------------- what its pilot puts into it
local function unlay(s, puff: boolean?)
	local t = s.Thing
	if not t then return end
	if puff then s:Dust(t.At + UP * 2, 5, DUST, 3) end
	if t.A then s:Free(t.A) end
	if t.Arrow then s:Free(t.Arrow) end
	s:Spot("Thing")
	s.Thing = nil
end

function Show.On.Thing(s, kind, at)
	unlay(s, true)
	if not kind then return end
	s.Thing = { Kind = kind, At = at, T0 = s.At, A = s:Actor("Thing_" .. kind, 1 / s.Scale), Yaw = math.random() * 6.28 }
	s:Dust(at + UP, 4, DUST, 2.6)
	if kind == "C" then s:Sound("JarCow", at) end
end

-- it is in the storm (the pilot sees that before the server says so)
function Show.Fetch(s)
	local t = s.Thing
	if not t or t.Taken or not s.Foot then return end
	t.Taken = s.At
	if t.Arrow then
		s:Free(t.Arrow)
		t.Arrow = nil
	end
	s:Spot("Thing")
	s:Sound("JarTake", t.At)
	if t.Kind == "C" then s:Sound("JarCow", t.At, { Speed = 1.35 }) end
	s:Ring(t.At, 13, 0.4, LOOK[t.Kind] and LOOK[t.Kind][1] or DUST, 2.6)
	s:Burst(t.At + UP, EARTH, 8, { Speed = 18, Up = 2, Size = 0.8, Life = 0.6, Spread = 3 })
end

function Show.On.Pick(s, kind)
	local t = s.Thing
	Show.Fetch(s)
	local a
	if t and t.Kind == kind then
		a, t.A = t.A, nil
		if s.Loads[kind] then s:Free(s.Loads[kind].A) end
		s.Loads[kind] = { A = a, From = t.At, T0 = t.Taken or s.At, No = #loadOf(s) }
	end
	unlay(s)
end

-- everything that was in it flies out and comes down round it
function Show.On.Burst(s, at, _)
	local foot = s.Foot or at
	s:Sound("JarGust", foot)
	s:Sound("RevealPop", foot, { Speed = 0.7 })
	s:Shake(1, 0.6, foot)
	s:Ring(foot, s.A.Pilot.Burst, 0.45, LOOK.Full[1], 4.5)
	s:Ring(foot, s.A.Pilot.Burst + 7, 0.6, LOOK.None[3], 2.4)
	s:Burst(foot + UP * 3, { LOOK.Full[1], LOOK.F[2], LOOK.S[2], EARTH[1] }, 24, { Speed = 34, Up = 1.6, Size = 1.1, Life = 0.9, Spread = 5 })
	s:Play("Swell", 0.9, function() end)
	local i, turn = 0, math.random() * 6.28
	for kind, l in pairs(s.Loads) do
		i += 1
		local a = turn + i * 2.1
		local to = foot + V3(cos(a), 0, sin(a)) * (kind == "C" and 15 or 11)
		if l.A then table.insert(s.Out, { A = l.A, Kind = kind, From = l.A.CF and l.A.CF.Position or foot + UP * 10, To = s:Ground(to.X, to.Z), T0 = s.At, D = kind == "C" and 1.15 or 0.75, Yaw = a }) end
		s.Loads[kind] = nil
	end
end

local function lying(s, now: number)
	local t = s.Thing
	if t and t.A then
		local a = t.A
		if t.Taken and now - t.Taken > 0.9 then t.Taken = nil end -- (the server didn't see it that way: there it is again)
		local up = math.min((now - t.T0) / 0.35, 1)
		up = up * (1 + 0.5 * (1 - up)) -- (it pops up out of the ground)
		local lift = t.Taken and math.min((now - t.Taken) / 0.3, 1) or 0
		a.Size = up
		a.CF = CF(t.At + UP * (lift * 5 + math.abs(sin(now * 6)) * (t.Kind == "C" and 0.35 or 0))) * ANG(0, t.Yaw + lift * 2, lift * 0.6)
		if a.Groups.Flame then a.Groups.Flame.CF = ANG(0.12 * sin(now * 9), now * 2, 0.12 * cos(now * 7)) end
		if a.Groups.Face then a.Groups.Face.CF = ANG(0.12 * sin(now * 3), 0.5 * sin(now * 1.7), 0) end
		if s.Mine and not t.Taken then
			t.Arrow = t.Arrow or s:Actor("Arrow", 1 / s.Scale)
			if t.Arrow then t.Arrow.CF = CF(t.At + UP * (8.5 + 1.2 * math.abs(sin(now * 5)))) * ANG(0, now * 2.4, 0) end
			s:Spot("Thing", t.At, s.A.Pilot.Pick, AIM, 0.2 + 0.15 * sin(now * 7), s.A.Pilot.Pick - 1, true)
		end
	end
	for i = #s.Out, 1, -1 do
		local o = s.Out[i]
		local u = (now - o.T0) / o.D
		if u < 1 then
			o.A.Size = 1.15
			o.A.CF = CF(o.From:Lerp(o.To, u) + UP * (4 * u * (1 - u) * 9)) * ANG(u * 9, o.Yaw, u * 6)
		elseif not o.Down then
			o.Down = now
			s:Sound(o.Kind == "C" and "JarCow" or "JarThud", o.To)
			s:Ring(o.To, 6, 0.3, LOOK[o.Kind] and LOOK[o.Kind][1] or DUST, 2)
			s:Burst(o.To + UP * 0.5, o.Kind == "F" and { LOOK.F[1], LOOK.F[2] } or o.Kind == "S" and { LOOK.S[1], LOOK.S[2] } or EARTH, 10, { Speed = 17, Up = 2, Size = 0.8, Life = 0.6 })
			if o.Kind ~= "C" then
				s:Free(o.A)
				table.remove(s.Out, i)
			end
		else -- (the cow lands on her feet, looks round, and is gone in a cloud of dust)
			local w = now - o.Down
			o.A.Size = 1.15 * (1 - 0.25 * math.exp(-w * 9) * cos(w * 26))
			o.A.CF = CF(o.To) * ANG(0, o.Yaw, 0)
			o.A.Groups.Face.CF = ANG(0, 0.9 * sin(w * 5), 0)
			if w > 1.3 then
				s:Dust(o.To + UP * 2, 6, DUST, 3)
				s:Free(o.A)
				table.remove(s.Out, i)
			end
		end
	end
end

-- what whirls along in it; h = how high, turn = studs out (called by the storm)
local function whirling(s, foot, size, now, shift)
	local i = 0
	for kind, l in pairs(s.Loads) do
		i += 1
		if not loadOf(s):find(kind) and now - l.T0 > 1 then -- (its pilot got off)
			s:Free(l.A)
			s.Loads[kind] = nil
		elseif l.A then
			local h = 0.2 + 0.24 * (l.No or i)
			local u = math.min((now - l.T0) / 0.6, 1)
			local a = s.Spin * (4.6 - 0.5 * (l.No or i)) + (l.No or i) * 2.1
			local r = (7.2 + 2 * (l.No or i)) * size
			local p = foot + shift(h) + V3(cos(a) * r, 2 + h * 19 * size, sin(a) * r)
			l.A.Size = 1.15
			l.A.CF = CF(l.From:Lerp(p, u * u * (3 - 2 * u))) * ANG(now * 3 + i, -a, sin(now * 2 + i))
			if l.A.Groups.Flame then l.A.Groups.Flame.CF = ANG(0, now * 4, 0) end
		end
	end
end

---------------------------------------------------------------- where it is
local function gone(s)
	for kind, l in pairs(s.Loads) do
		s:Free(l.A)
		s.Loads[kind] = nil
	end
	if s.Storm then s:Free(s.Storm) end
	for i, a in pairs(s.Logs) do
		s:Free(a)
		s.Logs[i] = nil
	end
	s.Storm, s.Painted, s.Leg = nil, nil, nil
end

local function open(s)
	if s.Storm and s.Thin ~= (s.Mine ~= nil) then -- (its pilot got on or off)
		s:Free(s.Storm)
		s.Storm, s.Painted = nil, nil
	end
	if not s.Storm then
		s.Thin = s.Mine ~= nil
		s.Storm = s:Actor(s.Thin and "Thin" or "Storm", 1 / s.Scale)
		s.Top = nil
		paint(s)
	end
end

local function mouth(s) return s:Point("Head", 0, 6.3, 0) end

function Show.On.Out(s, to, seconds)
	open(s)
	s.Leg = { Kind = "Out", To = to, T0 = s.At, D = seconds }
	s:Sound("JarOpen")
	s:Shake(0.4, 0.4)
	s:Dust(mouth(s), 6, LOOK.None[1], 2.6)
	s:Later(seconds, function()
		s:Ring(to, 12, 0.45, DUST, 3)
		s:Burst(to + UP, EARTH, 12, { Speed = 20, Up = 2.2, Size = 0.9, Life = 0.8, Spread = 3 })
	end)
end
function Show.On.Go(s, from, to, seconds)
	open(s)
	s.Leg = { Kind = "Go", From = from, To = to, T0 = s.At, D = seconds }
	if s.At >= (s.Blow or 0) then
		s.Blow = s.At + 0.9
		s:Sound("JarBlow", from)
	end
end
function Show.On.Home(s, from, seconds)
	open(s)
	s.Leg = { Kind = "Home", From = from, T0 = s.At, D = seconds }
	s:Sound("JarWind", from)
	s:Later(seconds, function()
		if s.Leg and s.Leg.Kind == "Home" then
			gone(s)
			s:Sound("JarShut")
			s.Slam = s.At
		end
	end)
end

function Show.On.Gust(s, list, lands, times, r)
	local foot = s.Foot
	if not foot then return end
	s:Sound("JarGust", foot)
	s:Shake(0.8, 0.8, foot)
	s:Ring(foot, r + 5, 0.5, LOOK[look(s)][1], 3.4)
	s:Burst(foot + UP, EARTH, 14, { Speed = 24, Up = 2, Size = 1, Life = 0.8, Spread = 6 })
	s:Play("Swell", 1.7, function() end)
	for i, m in ipairs(list) do
		local land, seconds = lands[i], times[i]
		local start = m and m.Parent and m.PrimaryPart and m.PrimaryPart.Position
		if start and land then
			local d = V3(start.X - foot.X, 0, start.Z - foot.Z)
			local a0, r0 = math.atan2(d.Z, d.X), d.Magnitude
			local off, top = 0.66, 9 + (i % 3) * 3.4 -- (when it is thrown out, how high)
			local last
			s:Carry(m, seconds, function(k, t, h)
				local f = s.Foot or foot
				if k < off then
					local u = k / off
					local a = a0 + t * (3 + 6 * u) -- (the way it turns)
					local out = r0 + (5 + top * 0.32 - r0) * math.min(u * 2, 1)
					last = V3(f.X + cos(a) * out, f.Y + h.Mid + top * u * (2 - u), f.Z + sin(a) * out)
					return CFrame.lookAt(last, V3(f.X, last.Y, f.Z)) * ANG(rad(40) * u, 0, rad(70) * u + t * 2)
				end
				last = last or start
				local u = (k - off) / (1 - off)
				local p = last:Lerp(land + UP * h.Mid, u) + UP * (4 * u * (1 - u) * 3)
				return CF(p) * ANG(t * 11, i, 0)
			end)
		end
	end
end
function Show.On.Thud(s, p, n)
	s:Sound("JarThud", p)
	s:Burst(p + UP * 0.4, EARTH, 4, { Speed = 13, Up = 2, Size = 0.6, Life = 0.45 })
	s:Dust(p + UP * 0.5, 3, DUST, 2)
	s:Ring(p, s.A.LandRadius, 0.25, DUST, 1.4)
	if n > 1 then s:Shake(0.25, 0.15, p) end
end

---------------------------------------------------------------- every frame
local function storm(s, dt, now)
	if s.Storm then open(s) end
	local a, leg = s.Storm, s.Leg
	if not a or not leg then return end
	local k = math.clamp((now - leg.T0) / leg.D, 0, 1)
	local foot, size = nil, 1
	if leg.Kind == "Go" then
		foot = s.Mine or leg.From:Lerp(leg.To, k)
		if s.Mine then leg.T0 = now end
		if now > leg.T0 + leg.D + 6 then return gone(s) end -- (its Home got lost)
	else
		-- over the edge of the jar and down, a wisp that grows (or the other way round)
		local u = leg.Kind == "Out" and k or 1 - k
		local top, down = mouth(s), leg.To or leg.From
		local v = 1 - u
		local over = top + (down - top) * V3(0.7, 0, 0.7) + UP * 5
		foot = top * v * v + over * (2 * u * v) + down * u * u
		size = 0.1 + 0.9 * u ^ 1.6
	end
	-- a small shiver of its own, the head follows the foot
	foot += V3(sin(now * 5.1), 0, cos(now * 4.3)) * 0.5 * size
	s.Foot = foot
	local lag = s.Top or foot
	lag = lag:Lerp(foot, 1 - math.exp(-dt * 1.8))
	s.Top = lag
	local bend = (lag - foot) * V3(1, 0, 1)
	if bend.Magnitude > 9 then bend = bend.Unit * 9 end
	local swell = s.Plays.Swell and (now - s.Plays.Swell.T0) / s.Plays.Swell.D
	local big = swell and sin(math.min(swell * 1.15, 1) * math.pi) or 0
	s.Big = (s.Big or 0) + ((#loadOf(s) >= FULL and 1 or 0) - (s.Big or 0)) * math.min(dt * 7, 1)
	size *= (1 + 0.28 * big + 0.03 * sin(now * 7) + 0.22 * s.Big) * (s.Thin and 0.84 or 1)
	a.Size = size
	a.CF = CF(foot)
	s.Spin += dt * (1 + 0.8 * big + 0.5 * s.Big)
	local function shift(h) -- how far its middle is off at that height (0 to 1)
		return (bend * h * h + V3(sin(now * 2.7 - h * 7), 0, cos(now * 2.3 - h * 7)) * (0.5 + 1.8 * h)) * size
	end
	for i = 1, RINGS do
		local h = (i - 1) / (RINGS - 1)
		a.Groups["Ring" .. i].CF = CF(shift(h)) * ANG(rad(7) * sin(now * 3.3 - i * 0.8), -s.Spin * 9 + i * TWIST, rad(7) * cos(now * 3.3 - i * 0.8))
	end
	for _, j in ipairs(JUNK) do
		local h = (j[2] - 1) / (RINGS - 1)
		a.Groups[j[1]].CF = CF(shift(h) + UP * 0.9 * sin(now * 2 + j[2])) * ANG(0, -s.Spin * j[4] * 6 + j[2] * 2, 0)
	end
	-- the logs it took in
	local logs = mixOf(s):find("L") ~= nil
	for i = 1, LOGS do
		local l = s.Logs[i]
		if logs and l == nil and leg.Kind == "Go" then
			l = s:Actor("Log", 1 / s.Scale) or false
			s.Logs[i] = l
		elseif l ~= nil and not logs then
			if l then s:Free(l) end
			s.Logs[i], l = nil, nil
		end
		if l then
			local h = 0.12 + i * 0.16
			local turn = s.Spin * (5.4 - i * 0.6) + i * 2.1
			l.Size = size
			l.CF = CF(foot + shift(h) + UP * (1.5 + h * 20 * size)) * ANG(0, turn, 0) * CF((6 + i * 1.4) * size, 0, 0) * ANG(now * 5 + i, 0, rad(20))
		end
	end
	whirling(s, foot, size, now, shift)
	if size > 0.5 and now > (s.Puff or 0) then
		s.Puff = now + 0.09
		local c = look(s)
		local turn = s.Spin * 5
		local out = V3(cos(turn), 0, sin(turn))
		s:Dust(foot + out * 3.4 + UP * 0.6, 1, c == "None" and DUST or LOOK[c][3], 3.2)
		local h = math.random()
		local p = foot + shift(h) + UP * (h * 21 + 1) * size + V3(cos(turn * 1.7), 0, sin(turn * 1.7)) * wide(1 + h * 8) * 0.5 * size
		if c == "F" or c == "Full" then
			s:Spark(p, 3, LOOK[c][3], 2.4)
			s:Dust(p, 1, hex("5a4a44"), 2.6)
		elseif c ~= "None" then
			s:Spark(p, 3, LOOK[c][3], 2)
		elseif math.random() < 0.4 then
			s:Cube(foot + out * 2.6 + UP, 0.7, EARTH[math.random(1, 3)], 0.7, { V = out:Cross(UP) * -16 + UP * 14, G = 26, Spin = 9 })
		end
	end
end

function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	storm(s, dt, now)
	lying(s, now)
	if not s.Storm then s.Foot = nil end
	local out = s.Storm ~= nil
	-- the lid: it rattles while the tornado is in there, flies open, falls shut
	s.Lids += ((out and 1 or 0) - s.Lids) * math.min(dt * (out and 16 or 9), 1)
	local jolt = not out and math.max(sin(now * 3.1), 0) ^ 6 * (0.6 + 0.4 * sin(now * 31)) or 0
	g.Lid.CF = ANG(rad(118 * s.Lids + 9 * jolt), 0, 0)
	g.Clasp.CF = ANG(rad(-120 * s.Lids - 14 * jolt), 0, 0)
	-- what is in the jar: the whole of it, or a breath that stayed behind
	local home = 1 - 0.62 * s.Lids
	s.Twirl = (s.Twirl or 0) + dt * (out and 3 or 7)
	for i = 1, 5 do
		local t = g["Twist" .. i]
		t.Size = home
		t.CF = CF(V3(sin(s.Twirl * 0.6 + i), -(i - 1) * 0.76 * 0.55 * s.Lids, cos(s.Twirl * 0.7 + i)) * V3(0.1, 1, 0.1) * f) * ANG(0, s.Twirl * (1.7 - i * 0.16) + i, 0)
	end
	g.House.CF = CF(0, (out and -0.6 * s.Lids or 0.5 * sin(now * 1.6) + 0.5) * f, 0) * ANG(0, s.Twirl * 0.55, 0)
	local shake = s.Slam and math.max(1 - (now - s.Slam) * 2.5, 0) or 0
	g.Head.CF = ANG(rad(1.2 * jolt + 3 * shake * sin(now * 40)), 0, rad((1.6 * sin(now * 2.3) + 1.4 * jolt) * (1 - s.Lids)))
	-- the vane points at it, or goes round like mad
	if s.Foot then
		local pole = g.Vane.World and g.Vane.World.Position or s.Hitbox.Position
		local d = s:Home("Vane"):VectorToObjectSpace(V3(s.Foot.X - pole.X, 0, s.Foot.Z - pole.Z))
		s.Points = math.atan2(-d.X, -d.Z)
		g.Vane.CF = ANG(0, s.Points + 0.3 * sin(now * 9), 0)
	else
		g.Vane.CF = ANG(0, now * 9 % (2 * math.pi) + sin(now * 2), 0)
	end
end

function Show.Cleanup(s)
	gone(s)
	unlay(s)
	for _, o in ipairs(s.Out) do s:Free(o.A) end
	table.clear(s.Out)
end

return Show
