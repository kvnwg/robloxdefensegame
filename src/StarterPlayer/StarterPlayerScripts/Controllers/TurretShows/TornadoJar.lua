-- Tornado Jar: the tornado goes round in its jar and rattles the lid. When somebody comes the lid flies open, it slips over the edge as
-- a wisp and is as tall as a tower when it is down. It wanders, its head always a little behind its foot, with a scarecrow, a
-- fence, a haystack and a tree flying round in it. In a gust it swells, and monsters go up round and round it, and out. What it takes in
-- shows: it burns, it is a waterspout or a blizzard, or logs whirl along.
-- From the act (Services.Acts.TornadoJar): Out, Go, Gust, Thud, Home; state Mix (listed there).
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
}

local RINGS = 12
local STEP = 1.95                          -- studs from one ring to the next
local TWIST = rad(47)                      -- ...and how much farther each is turned: their streaks make one line winding up it
local function wide(i) return 3 + 0.6 * (i - 1) + 0.075 * (i - 1) ^ 2 end
-- what flies round in it: the ring it is at, studs out, turns a second
local JUNK = { { "Fence", 2.5, 4.8, 0.75 }, { "Hay", 5, 6.6, 0.6 }, { "Tree", 8, 8.4, 0.46 }, { "Crow", 10, 10, 0.52 } }
local LOGS = 3

local Show = { On = {}, OnSet = {}, Props = {} }

function Show.Props.Storm(k) -- (in studs, its foot at 0)
	for i = 1, RINGS do
		local g, w, y = "Ring" .. i, wide(i), 1.1 + (i - 1) * STEP
		k:Group(g, nil, 0, y, 0)
		k:Disc(g, i % 2 == 0 and "WindA" or "WindB", 0, y, 0, w, 1.5, LOOK.None[i % 2 + 1])
		k:Box(g, "Streak", w * 0.44, y, 0, w * 0.15, 0.8, math.min(w * 0.6, 5.5), LOOK.None[3])
		if i == RINGS then -- (from the wall you look into its eye)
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
function Show.Props.Log(k)
	k:Disc(nil, "Log", 0, 0, 0, 1.5, 4.6, k.C.Wood, { axis = "Z" })
	k:Disc(nil, "LogEnd", 0, 0, 0, 1.2, 4.7, k.C.PaleWood, { axis = "Z" })
end

function Show.Setup(s)
	s.Lids, s.Spin, s.Logs = 0, 0, {}
end

---------------------------------------------------------------- colours
local function mixOf(s) return s.State.Mix or "" end

local function look(s)
	local mix = mixOf(s)
	for _, c in ipairs({ "F", "W", "S" }) do if mix:find(c) then return c end end
	return "None"
end

local function paint(s)
	local c = look(s)
	if not s.Storm or s.Painted == c then return end
	s.Painted = c
	local glow = c == "F" and Enum.Material.Neon or Enum.Material.SmoothPlastic
	s:Colour("WindB", LOOK[c][1], s.Storm, glow)
	s:Colour("WindA", LOOK[c][2], s.Storm, glow)
	s:Colour("Streak", LOOK[c][3], s.Storm, glow)
end

function Show.OnSet.Mix(s)
	paint(s)
	if s.Foot and mixOf(s) ~= "" then
		s:Sound("JarTake", s.Foot)
		s:Ring(s.Foot, 14, 0.5, LOOK[look(s)][1], 2.6)
	end
end

---------------------------------------------------------------- where it is
local function gone(s)
	if s.Storm then s:Free(s.Storm) end
	for i, a in pairs(s.Logs) do
		s:Free(a)
		s.Logs[i] = nil
	end
	s.Storm, s.Painted, s.Leg = nil, nil, nil
end

local function open(s)
	if not s.Storm then
		s.Storm = s:Actor("Storm", 1 / s.Scale)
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
	s:Sound("JarBlow", from)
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
	local a, leg = s.Storm, s.Leg
	if not a or not leg then return end
	local k = math.clamp((now - leg.T0) / leg.D, 0, 1)
	local foot, size = nil, 1
	if leg.Kind == "Go" then
		foot = leg.From:Lerp(leg.To, k)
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
	size *= 1 + 0.28 * big + 0.03 * sin(now * 7)
	a.Size = size
	a.CF = CF(foot)
	s.Spin += dt * (1 + 0.8 * big)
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
	if size > 0.5 and now > (s.Puff or 0) then
		s.Puff = now + 0.09
		local c = look(s)
		local turn = s.Spin * 5
		local out = V3(cos(turn), 0, sin(turn))
		s:Dust(foot + out * 3.4 + UP * 0.6, 1, c == "None" and DUST or LOOK[c][3], 3.2)
		local h = math.random()
		local p = foot + shift(h) + UP * (h * 21 + 1) * size + V3(cos(turn * 1.7), 0, sin(turn * 1.7)) * wide(1 + h * 8) * 0.5 * size
		if c == "F" then
			s:Spark(p, 3, LOOK.F[3], 2.4)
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
end

return Show
