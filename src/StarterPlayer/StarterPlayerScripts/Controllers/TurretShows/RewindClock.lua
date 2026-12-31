-- Rewind Clock: a pale dial as wide as a field lies over the lane, with gold numerals, and two hands as long as bridges jump on with every
-- tick; the clock on the wall hops from one foot to the other in time. On the hour its doors fly open and the cuckoo shoots out: the
-- dial turns green like old glass, rings run inwards instead of outwards, the hands whirl back, and sparks trail those who walk back.
-- With nobody there the clock's hands hang down at twenty past eight: a moustache.
-- From the act (Services.Acts.RewindClock): Lay, Tick, Rewind, and the state Dial (listed there).
local ANG, CF, V3, rad, sin, cos, pi = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos, math.pi
local UP = Vector3.yAxis
local IVORY, GOLD, INK = Color3.fromHex("fff3d2"), Color3.fromHex("ffc93a"), Color3.fromHex("1c2340")
local MINT, DEEP, WHITE = Color3.fromHex("5dffe0"), Color3.fromHex("0f8f8a"), Color3.fromHex("ffffff")
local R = 28              -- (Act.Dial; the things below are built for it)
local JUMP = 0.15         -- seconds a hand takes to jump
local MOUSTACHE = { 250, 110 } -- where the hands of the clock hang when nothing is going on

local Show = { On = {}, OnSet = {}, Props = {} }

---------------------------------------------------------------- the things (in studs), 12 to -Z
function Show.Props.Numbers(k)
	local function bar(a, x, w, turn) -- one stroke of a numeral at a degrees, x to its right
		local s, c = sin(rad(a)), cos(rad(a))
		local r = R - 5
		k:Box(nil, "Num", s * r + c * x, 0.2, -c * r + s * x, w, 0.5, 5, GOLD, { ry = -a + (turn or 0) })
	end
	local function cross(a, x)
		bar(a, x, 0.9, 24)
		bar(a, x, 0.9, -24)
	end
	cross(0, -1.7) bar(0, 0.9, 0.9) bar(0, 2.5, 0.9)              -- XII
	for i = -1, 1 do bar(90, i * 1.7, 0.9) end                    -- III
	bar(180, -1.6, 0.9, 14) bar(180, -0.3, 0.9, -14) bar(180, 1.6, 0.9) -- VI
	bar(270, -1.9, 0.9) cross(270, 1)                             -- IX
	for i = 1, 11 do
		if i % 3 ~= 0 then
			local a = i * pi / 6
			k:Box(nil, "Num", sin(a) * (R - 3.6), 0.2, -cos(a) * (R - 3.6), 1.7, 0.5, 3.4, GOLD, { ry = -i * 30 })
		end
	end
	k:Disc(nil, "Hub", 0, 0.7, 0, 6, 1.4, INK)
	k:Disc(nil, "Num", 0, 1.9, 0, 3.6, 1.4, GOLD)
end

local function hand(k, long, wide)
	k:Box(nil, "Hand", 0, 1.5, -(long - 7) / 2 + 1.5, wide, 0.9, long - 4, INK)
	k:Box(nil, "Core", 0, 1.98, -(long - 7) / 2, wide * 0.3, 0.12, long - 8, GOLD, { glow = true })
	k:Box(nil, "Hand", 0, 1.5, -(long - 6), wide * 2.1, 0.9, wide * 2.1, INK, { ry = 45 })
	k:Box(nil, "Core", 0, 1.98, -(long - 6), wide * 1.1, 0.12, wide * 1.1, GOLD, { glow = true, ry = 45 })
	k:Box(nil, "Hand", 0, 1.5, -(long - 2), wide * 0.6, 0.8, 4, INK)
end
function Show.Props.Long(k) hand(k, R, 1.9) end
function Show.Props.Short(k) hand(k, R * 0.7, 2.5) end

---------------------------------------------------------------- the dial
local function shut(s)
	for _, a in pairs(s.Set) do s:Free(a) end
	s.Set, s.Dial = {}, nil
	for _, n in ipairs({ "Face", "Rim", "In1", "In2" }) do s:Spot(n) end
	s:Rope("Arc")
	s:Rope("Arc2")
end

local function paint(s, back)
	if s.Painted == back then return end
	s.Painted = back
	if s.Set.Numbers then s:Colour("Num", back and MINT or GOLD, s.Set.Numbers, back and Enum.Material.Neon or Enum.Material.SmoothPlastic) end
	for _, n in ipairs({ "Long", "Short" }) do
		if s.Set[n] then s:Colour("Core", back and MINT or GOLD, s.Set[n]) end
	end
end

local function open(s, cf, seconds)
	shut(s)
	s.Dial, s.OpenAt, s.OpenFor, s.Gone = cf, s.At, seconds, nil
	s.From, s.To, s.TickAt, s.Rewind = 0, 0, -9, nil
	for _, n in ipairs({ "Numbers", "Long", "Short" }) do s.Set[n] = s:Actor(n, 1 / s.Scale) end
	s.Painted = nil
	paint(s, false)
end

function Show.Setup(s)
	s.Set, s.TickAt, s.From, s.To = {}, -9, 0, 0
	if s.State.Dial then open(s, s.State.Dial, 0) end
end

function Show.On.Lay(s, at, dir, seconds)
	open(s, CFrame.lookAt(at, at + dir), seconds)
	s:Sound("ClockLay", at)
end

function Show.OnSet.Dial(s, cf)
	if cf == nil then
		if s.Dial then s.Gone = s.At end
	elseif not s.Dial then
		open(s, cf, 0.5)
	end
end

function Show.On.Tick(s, n, list)
	s.Rewind = nil
	s.From, s.To, s.TickAt, s.N = (n - 1) * s.A.Turn, n * s.A.Turn, s.At, n
	s:Sound(n % 2 == 0 and "ClockTock" or "ClockTick")
	if not s.Dial then return end
	s:Later(JUMP * 0.7, function()
		if not s.Dial then return end
		s:Sound("ClockSwing", s.Dial.Position)
		for i, m in ipairs(list) do
			local root = m.Parent and m.PrimaryPart
			if root then
				s:Spark(root.Position + UP, 4, GOLD, 1.8)
				if i <= 2 then s:Burst(root.Position, { IVORY, GOLD, INK }, 3, { Speed = 16, Up = 2.4, Size = 0.7, Life = 0.4 }) end
			end
		end
	end)
end

function Show.On.Rewind(s, from, list)
	local A = s.A
	s.Rewind = { T0 = s.At, From = from, List = list }
	s:Sound("ClockHour")
	s:Shake(0.5, 0.5)
	for i = 0, 2 do s:Later(0.1 + i * 0.75, function() s:Sound("ClockCuckoo") end) end
	s:Play("Hour", A.Back + 0.3, function() end)
	if s.Dial then s:Sound("ClockBack", s.Dial.Position) end
end

-- the light a hand's tip leaves behind
local function arc(s, name, a, b, r, colour)
	if math.abs(a - b) < 1 then return s:Rope(name) end
	local points = {}
	for i = 0, 5 do
		local at = rad(a + (b - a) * i / 5)
		points[i + 1] = s.Dial * V3(sin(at) * r, 1.6, -cos(at) * r)
	end
	s:Rope(name, points, 0.2, 1.5, colour, true)
end

local function dial(s, now)
	local A = s.A
	local k = s.OpenFor > 0 and math.clamp((now - s.OpenAt) / s.OpenFor, 0, 1) or 1
	k = 1 - (1 - k) ^ 3
	if s.Gone then k = 1 - math.clamp((now - s.Gone) / 0.4, 0, 1) end
	if k <= 0 and s.Gone then return shut(s) end
	local back = s.Rewind
	local at, was
	if back then
		local u = math.clamp((now - back.T0) / A.Back, 0, 1)
		at = back.From - A.BackTicks * A.Turn * u
		was = u < 1 and at + 34 or at
		if u >= 1 then s.Rewind, back, s.From, s.To = nil, nil, 0, 0 end
	else
		local t = now - s.TickAt
		local u = math.clamp(t / JUMP, 0, 1)
		at = s.From + (s.To - s.From) * u * u * (3 - 2 * u)
		if u >= 1 then at += 6 * sin((t - JUMP) * 34) * math.exp(-(t - JUMP) * 11) end
		was = math.max(s.From, math.min(at, s.To) - 60 * math.clamp(1 - (t - JUMP) / 0.14, 0, 1))
	end
	paint(s, back ~= nil)
	local spin = (1 - k) * -200
	local set = s.Set
	if set.Numbers then
		set.Numbers.Size = math.max(k, 0.05)
		set.Numbers.CF = s.Dial * ANG(0, rad(spin), 0)
	end
	if set.Long then
		set.Long.Size = math.max(k, 0.05)
		set.Long.CF = s.Dial * ANG(0, rad(spin - at), 0)
	end
	if set.Short then
		set.Short.Size = math.max(k, 0.05)
		set.Short.CF = s.Dial * ANG(0, rad(spin - at - 180), 0)
	end
	local mid = s.Dial.Position
	s:Spot("Face", mid, (R - 0.6) * k, back and MINT or IVORY, back and 0.5 or 0.4)
	s:Spot("Rim", mid, (R + 0.5) * k, back and DEEP or GOLD, 0.1, (R - 0.6) * k)
	local colour = back and MINT or GOLD
	arc(s, "Arc", was, at, R - 0.5, colour)
	arc(s, "Arc2", was + 180, at + 180, R * A.Short - 0.5, colour)
	if back then
		-- rings that run inwards
		local t = now - back.T0
		for i = 1, 2 do
			local u = 1 - (t * 1.5 + i * 0.5) % 1
			s:Spot("In" .. i, mid + UP * 0.1, R * u, WHITE, 0.25 + 0.5 * (1 - u), math.max(R * u - 1.3, 0))
		end
		if now > (s.Trail or 0) then
			s.Trail = now + 0.09
			for _, m in ipairs(back.List) do
				local root = m.Parent and m.PrimaryPart
				if root then s:Spark(root.Position, 1, MINT, 1.7) end
			end
		end
	else
		s:Spot("In1")
		s:Spot("In2")
	end
end

---------------------------------------------------------------- every frame
function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	if s.Dial then dial(s, now) end
	local t = now - s.TickAt
	local hour = s.Plays.Hour and now - s.Plays.Hour.T0
	local busy = t < 2 or hour ~= nil

	-- its own hands; at rest they are its moustache
	local to = busy and { s.To, s.To + 180 } or MOUSTACHE
	if hour then
		local a = -hour * 900
		to = { a, a / 3 }
	end
	s.Hands = s.Hands or { MOUSTACHE[1], MOUSTACHE[2] }
	for i, n in ipairs({ "HandM", "HandH" }) do
		if hour then s.Hands[i] = to[i] else
			local off = (to[i] - s.Hands[i] + 180) % 360 - 180
			s.Hands[i] += off * math.min(dt * 22, 1)
		end
		g[n].CF = ANG(0, 0, -rad(s.Hands[i]))
	end
	-- the pendulum swings with the ticks, the eyes go after it
	s.Beat = (s.Beat or 0) + dt * pi / (busy and s.A.Every or 1.1) * (hour and -3 or 1)
	local swing = sin(s.Beat)
	g.Bob.CF = ANG(0, 0, rad(17) * swing)
	local pop = hour and math.clamp(hour * 8, 0, 1) * math.clamp((s.A.Back + 0.3 - hour) * 5, 0, 1) or 0
	g.Pupils.CF = CF((hour and 0.08 * cos(hour * 26) or 0.1 * swing) * f, (hour and 0.08 * sin(hour * 26) or -0.07) * f, 0)
	g.Brows.CF = CF(0, 0.26 * pop * f, 0)
	g.Key.CF = ANG(0, 0, s.Beat * 0.5)
	-- the cogs move with the tick, not in between
	local cog = hour and -hour * 9 or (s.N or 0) * rad(30) + rad(30) * (math.min(t / JUMP, 1) - 1)
	g.CogA.CF, g.CogB.CF = ANG(0, 0, cog), ANG(0, 0, -cog * 1.4)
	-- the cuckoo
	local call = hour and math.abs(sin(math.clamp((hour - 0.1) / 0.75, 0, 3) * pi)) or 0
	g.DoorL.CF = ANG(0, rad(125) * pop, 0)
	g.DoorR.CF = ANG(0, rad(-125) * pop, 0)
	g.Cuckoo.CF = CF(0, 0, -(1.1 * pop + 0.75 * call) * f) * ANG(rad(-14) * call, 0, 0)
	-- it hops from one foot to the other with every tick; on the hour it shakes all over
	local lean, up = 0, 0
	if hour then
		local w = math.clamp(1 - hour / s.A.Back, 0, 1)
		lean, up = rad(5) * sin(hour * 38) * w, 0.12 * math.abs(sin(hour * 19)) * w
	elseif t < 0.3 then
		local u = t / 0.3
		lean, up = rad(5) * sin(u * pi) * ((s.N or 0) % 2 == 0 and 1 or -1), 0.16 * sin(u * pi)
	end
	g.Head.CF = CF(0, up * f, 0) * ANG(0, 0, lean)
end

function Show.Cleanup(s)
	shut(s)
end

return Show
