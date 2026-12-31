-- Log Roller: the beaver spins round and smacks the log over the edge with its tail. The log drops, thuds (harder the further it
-- fell), rolls out over the crowd, hops over every head it hits and splits into firewood. Meanwhile it rolls the next log up.
-- From the act (Services.Acts.LogRoller): Kick(number, seconds until it is down, corners of its way, seconds it rolls, the share
--   of its speed it loses on the way, how high it fell 0 to 1); with a pilot (Act.Pilot): Crane(on), Drop(which of the pile, how far off,
--   does it slip), Timber({ as Kick ... }, how high, astray); Bonk(number, monsters it rolled over); Break(number).
local PilotMath = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMath)
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local BARK, BARK2, CORE = Color3.fromHex("7c5230"), Color3.fromHex("6a4427"), Color3.fromHex("e9c48b")
local RINGS, LEAF, DUST = Color3.fromHex("c48f52"), Color3.fromHex("63a83c"), Color3.fromHex("c9b48e")
local PROP = 0.62 -- the prop's radius as built (its length is 3.1: 5.8 at the act's 1.15)
local SMACK = 0.12 -- seconds from the kick to the tail hitting the log
local NEXT = 0.75  -- seconds until the next log lies on the edge
-- piloted: the pile on a deck beside him (in front of him his own back would hide it), the crane over it (the model's studs)
local PILE = { X = -4.7, Y = 1.35, Z = -0.6, Up = 1.12, Hang = 1.9 }
local CRANE = { X = -2.9, Y = 9.6 }
local IRON, YELLOW = Color3.fromHex("5b6474"), Color3.fromHex("ffc93c")

local Show = { On = {}, Props = {} }

function Show.Props.Log(k)
	local d, w = PROP * 2, 3.1
	k:Box(nil, "Bark", 0, 0, 0, w, d, d * 0.56, BARK)
	k:Box(nil, "Bark", 0, 0, 0, w, d * 0.56, d, BARK)
	k:Box(nil, "Bark", 0, 0, 0, w - 0.1, d * 0.84, d * 0.84, BARK2)
	k:Disc(nil, "Core", 0, 0, 0, d * 0.74, w + 0.12, CORE, { axis = "X" })
	k:Disc(nil, "Ring", 0, 0, 0, d * 0.34, w + 0.2, RINGS, { axis = "X" })
	-- a bit of moss and a twig: you see it turn
	k:Box(nil, "Moss", -0.7, 0.55, 0.1, 0.9, 0.24, 0.6, LEAF)
	k:Box(nil, "Twig", 0.85, 0, -0.66, 0.2, 0.2, 0.4, BARK2)
end

-- a post beside the pile, an arm over it, a pulley
function Show.Props.Crane(k)
	local x, h = CRANE.X, CRANE.Y
	k:Box(nil, "Post", x, h / 2 + 0.3, 0, 0.5, h, 0.5, YELLOW)
	k:Box(nil, "Arm", x / 2 + 0.2, h + 0.3, 0, -x + 1.4, 0.46, 0.46, YELLOW)
	k:Box(nil, "Brace", x + 0.75, h - 0.6, 0, 0.3, 2.1, 0.3, IRON, { rz = -45 })
	k:Box(nil, "Deck", 0.1, 0.02, 0, 6.6, 0.34, 2.2, BARK2)
	k:Mirror(function(side) k:Box(nil, "Chock", side * 1.2, 0.36, 0.75, 0.4, 0.4, 0.5, CORE) end)
	k:Disc(nil, "Pulley", 0, h - 0.05, 0, 0.8, 0.3, IRON, { axis = "Z" })
end

local function firewood(at: Vector3, s)
	s:Sound("LogBreak", at)
	s:Dust(at, 7, DUST, 1.6)
	s:Burst(at + UP, { CORE, BARK, CORE, BARK2 }, 12, { Speed = 16, Size = 0.75, Up = 13, Life = 1, Ground = at.Y - s.A.Radius })
end

-- he spins round and smacks it with his tail
local function smack(s)
	local g = s.Groups
	-- round it goes: the tail comes over the front
	s:Play("Smack", 0.55, function(k)
		local u = math.min(k * 0.55 / SMACK, 1)
		local back = math.clamp((k - 0.45) / 0.55, 0, 1)
		local turn = u * (1 - back * back * (3 - 2 * back))
		g.Beaver.CF = CFrame.new(0, 0.7 * s.Scale * sin(math.min(k * 1.7, 1) * math.pi), 0) * ANG(0, rad(180) * turn, 0)
		g.Tail.CF = ANG(rad(70) * turn, 0, 0)
	end, function()
		g.Beaver.CF, g.Tail.CF = CFrame.identity, CFrame.identity
	end)
end

-- a log goes over the edge from `start`, falls, and rolls out
local function roll(s, no, start: Vector3, falls: number, way, time: number, slow: number, high: number)
	s.Logs = s.Logs or {}
	local first = way[2] or way[1]
	local dir = Vector3.new(first.X - way[1].X, 0, first.Z - way[1].Z)
	dir = dir.Magnitude > 0.1 and dir.Unit or -Vector3.zAxis
	local log
	-- out over the edge, then straight down, faster and faster
	local lip = Vector3.new(way[1].X, start.Y + 0.4, way[1].Z)
	log = s:Throw("Log", { start, lip, way[1] }, { 0, 0.26, falls }, { 0, 0.5, math.max(lip.Y - way[1].Y, 0) / 4 }, {
		Radius = PROP, Way = way, Roll = time, Slow = slow, Turn = CFrame.lookAt(Vector3.zero, dir),
		OnLand = function(at)
			s:Sound("LogThud", at, { Speed = 1.25 - 0.4 * high, Volume = 0.6 + 0.7 * high })
			s:Dust(at, 5 + math.floor(6 * high), DUST, 1.2 + high)
			s:Burst(at, { BARK, LEAF }, 2 + math.floor(4 * high), { Speed = 12 + 8 * high, Size = 0.4, Life = 0.7, Ground = at.Y })
			if high > 0.5 then s:Ring(at, 4 + 3 * high, 0.35, DUST, 1.2) end
			s:Hop(log, 0.6 + 1.6 * high, 0.24 + 0.16 * high)
			s:Sound("LogRoll", at)
		end,
		OnEnd = function(at)
			s.Logs[no] = nil
			firewood(at + UP * s.A.Radius, s)
		end,
	})
	s.Logs[no] = log
	s:Grow(log, s.A.Radius)
end

function Show.On.Kick(s, no, falls, way, time, slow, high)
	local g = s.Groups
	smack(s)
	s:Sound("LogKick")
	roll(s, no, s:Point("Log", 0, 1.35, -1.25), falls, way, time, slow, high)
	-- the next one comes rolling up from the pile
	g.Log.Size = 0
	s:Play("Next", NEXT, function(k)
		local u = math.clamp((k - 0.35) / 0.65, 0, 1)
		if u <= 0 then return end
		local e = u * (2 - u)
		g.Log.Size = 0.55 + 0.45 * e
		g.Log.CF = CFrame.new(0, 0.9 * s.Scale * sin(e * math.pi) * 0.7, 1.9 * s.Scale * (1 - e)) * ANG(-rad(300) * (1 - e), 0, 0)
	end, function()
		g.Log.Size, g.Log.CF = 1, CFrame.identity
	end)
end

---------------------------------------------------------------- the pile and the crane, with a pilot on it
-- the middle of the nth log of the pile, so far off the middle
local function place(s, n: number, off: number): CFrame
	return CFrame.new(s:Point("Head", PILE.X + off * s.A.Pilot.Wide, PILE.Y + (n - 1) * PILE.Up, PILE.Z)) * s:Home("Head").Rotation
end

local function clear(s)
	for _, e in ipairs(s.Pile or {}) do s:Free(e.A) end
	s.Pile = {}
end

function Show.On.Crane(s, on)
	clear(s)
	s:Stop("Next")
	s.Groups.Log.Size, s.Groups.Log.CF = on and 0 or 1, CFrame.identity
	if on then
		local c = s.Crane or { A = s:Actor("Crane"), Log = s:Actor("Log") }
		c.N, c.Hung, c.Up = 1, os.clock(), os.clock()
		s.Crane = c
	elseif s.Crane then
		s:Free(s.Crane.A)
		s:Free(s.Crane.Log)
		s:Rope("Cable")
		s.Crane = nil
	end
end

-- it comes off the hook
function Show.On.Drop(s, n, off, slips)
	local c, P = s.Crane, s.A.Pilot
	if not c then return end
	if n <= #s.Pile then clear(s) end -- (a message got lost)
	table.insert(s.Pile, { A = s:Actor("Log"), Off = off, T0 = os.clock(), N = n, Slips = slips })
	c.N, c.Hung = n % P.Logs + 1, os.clock() + P.Next
	if slips or n >= P.Logs then
		c.N, c.Hung = 1, os.clock() + P.Timber + P.Next
		c.Gone = os.clock() + P.Timber + 1.2
	end
	s:Later(0.13, function()
		if not s.Crane then return end
		local at = place(s, n, off).Position
		s:Sound("LogThud", at, { Speed = 1.35 + 0.12 * n, Volume = 0.5 })
		s:Dust(at, 3, DUST, 0.7)
	end)
end

function Show.On.Timber(s, list, high, wild)
	for i, l in ipairs(list) do
		local e = s.Pile and s.Pile[i]
		roll(s, l[1], place(s, i, e and e.Off or 0).Position, l[2], l[3], l[4], l[5], high)
	end
	clear(s)
	smack(s)
	s:Sound("LogKick", nil, { Speed = wild and 0.7 or 0.9 })
	if s.Crane then s.Crane.N, s.Crane.Hung, s.Crane.Gone = 1, os.clock() + s.A.Pilot.Next, nil end
end

local function crane(s)
	local c, P = s.Crane, s.A.Pilot
	local now = os.clock()
	local turn = s:Home("Head").Rotation
	local up = math.min((now - c.Up) / 0.3, 1)
	if c.A then
		c.A.Size = 0.3 + 0.7 * up
		c.A.CF = CFrame.new(s:Point("Head", PILE.X, 0.5 - 2 * (1 - up) ^ 2, PILE.Z)) * turn
	end
	if c.Gone and now > c.Gone then -- (nobody told us that they went)
		c.Gone = nil
		clear(s)
	end
	-- those on the pile: down they come, and it leans to where they lie
	local lean = 0
	for _, e in ipairs(s.Pile) do
		local u = math.min((now - e.T0) / 0.13, 1)
		local cf = place(s, e.N, e.Off)
		local bump = u >= 1 and math.max(0, 1 - (now - e.T0 - 0.13) / 0.16) or 0
		lean += e.Off
		local tilt = -rad(5) * lean
		if e.Slips then tilt -= rad(70) * math.clamp((now - e.T0 - 0.13) / P.Timber, 0, 1) ^ 2 * math.sign(lean) end
		if e.A then
			e.A.CF = cf * ANG(0, 0, tilt) + UP * ((PILE.Hang * (1 - u * u) + 0.25 * bump * bump) * s.Scale)
		end
	end
	-- and the one on the hook
	local since = now - c.Hung
	local wait = since < 0
	local off = wait and (c.N % 2 == 0 and -1 or 1) or PilotMath.Swing(since, P.Swing[1] + (P.Swing[2] - P.Swing[1]) * (c.N - 1) / (P.Logs - 1)) * (c.N % 2 == 0 and -1 or 1)
	local y = PILE.Y + (c.N - 1) * PILE.Up + PILE.Hang
	local low = wait and math.clamp(-since / P.Next, 0, 1) or 0 -- (it is let down from the pulley)
	local at = s:Point("Head", PILE.X + off * P.Wide * (1 - low), y + (CRANE.Y - 1 - y) * low, PILE.Z)
	if c.Log then
		c.Log.CF = CFrame.new(at) * turn * ANG(0, 0, rad(-9) * off)
		c.Log.Size = wait and 1 - 0.7 * low or 1
	end
	s:Rope("Cable", { s:Point("Head", PILE.X, CRANE.Y + 0.4, PILE.Z), at + UP * PROP * s.Scale }, 0.14 * s.Scale, nil, IRON)
end

function Show.Cleanup(s)
	if s.Crane then Show.On.Crane(s, false) end
end

function Show.On.Bonk(s, no, monsters)
	local log = s.Logs and s.Logs[no]
	local at
	for i, m in ipairs(monsters) do
		local p = m and m.Parent and m.PrimaryPart and m.PrimaryPart.Position
		if p and i <= 3 then
			at = p
			s:Burst(p + UP, { CORE, BARK }, 3, { Speed = 11, Size = 0.35, Life = 0.5 })
		end
	end
	if at then s:Sound("LogBonk", at) end
	s:Hop(log, 1, 0.26)
end

function Show.On.Break(s, no)
	s:End(s.Logs and s.Logs[no])
end

function Show.Step(s, _, now)
	local g = s.Groups
	if s.Crane then crane(s) end
	if s.Plays.Smack then
		g.Face.CF, g.ArmL.CF, g.ArmR.CF = CFrame.identity, CFrame.identity, CFrame.identity
		return
	end
	-- between kicks: it gnaws at the log, chips flying, then looks up and slaps its tail
	local gnaw = sin(now * 0.8) > -0.3 and not s.Plays.Next and not s.Crane
	local chew = gnaw and sin(now * 22) or 0
	g.Beaver.CF = gnaw and ANG(rad(-14), 0, 0) or CFrame.identity
	g.Face.CF = gnaw and CFrame.new(0, -0.35 * s.Scale, -0.25 * s.Scale) * ANG(rad(-12) + rad(6) * chew, rad(14) * sin(now * 1.6), 0) or ANG(rad(5) * sin(now * 5), 0, 0)
	g.ArmL.CF = gnaw and ANG(rad(-18), 0, 0) or CFrame.identity
	g.ArmR.CF = g.ArmL.CF
	g.Tail.CF = ANG(rad(gnaw and 8 or 26) * math.abs(sin(now * (gnaw and 2 or 6))), 0, 0)
	if gnaw and now >= (s.Chip or 0) then
		s.Chip = now + 0.35
		s:Cube(s:Point("Log", 0, 2.1, -1.4), 0.22 * s.Scale, CORE, 0.5, { V = Vector3.new(math.random() * 6 - 3, 6, math.random() * 6 - 3), G = 30, Spin = 1 })
	end
end

return Show
