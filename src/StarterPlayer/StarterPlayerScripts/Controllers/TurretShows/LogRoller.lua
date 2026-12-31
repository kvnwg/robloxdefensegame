-- Log Roller: the beaver spins round and smacks the log over the edge with its tail. The log drops, thuds (harder the further it
-- fell), rolls out over the crowd, hops over every head it hits and splits into firewood. Meanwhile it rolls the next log up.
-- From the act (Services.Acts.LogRoller): Kick(number, seconds until it is down, corners of its way, seconds it rolls, the share
--   of its speed it loses on the way, how high it fell 0 to 1); Bonk(number, monsters it rolled over); Break(number).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local BARK, BARK2, CORE = Color3.fromHex("7c5230"), Color3.fromHex("6a4427"), Color3.fromHex("e9c48b")
local RINGS, LEAF, DUST = Color3.fromHex("c48f52"), Color3.fromHex("63a83c"), Color3.fromHex("c9b48e")
local PROP = 0.62 -- the prop's radius as built (its length is 3.1: 5.8 at the act's 1.15)
local SMACK = 0.12 -- seconds from the kick to the tail hitting the log
local NEXT = 0.75  -- seconds until the next log lies on the edge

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

local function firewood(at: Vector3, s)
	s:Sound("LogBreak", at)
	s:Dust(at, 7, DUST, 1.6)
	s:Burst(at + UP, { CORE, BARK, CORE, BARK2 }, 12, { Speed = 16, Size = 0.75, Up = 13, Life = 1, Ground = at.Y - s.A.Radius })
end

function Show.On.Kick(s, no, falls, way, roll, slow, high)
	local g = s.Groups
	s.Logs = s.Logs or {}
	local start = s:Point("Log", 0, 1.35, -1.25)
	local first = way[2] or way[1]
	local dir = Vector3.new(first.X - way[1].X, 0, first.Z - way[1].Z)
	dir = dir.Magnitude > 0.1 and dir.Unit or -Vector3.zAxis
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
	s:Sound("LogKick")
	local log
	-- out over the edge, then straight down, faster and faster
	local lip = Vector3.new(way[1].X, start.Y + 0.4, way[1].Z)
	log = s:Throw("Log", { start, lip, way[1] }, { 0, 0.26, falls }, { 0, 0.5, math.max(lip.Y - way[1].Y, 0) / 4 }, {
		Radius = PROP, Way = way, Roll = roll, Slow = slow, Turn = CFrame.lookAt(Vector3.zero, dir),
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
	if s.Plays.Smack then
		g.Face.CF, g.ArmL.CF, g.ArmR.CF = CFrame.identity, CFrame.identity, CFrame.identity
		return
	end
	-- between kicks: it gnaws at the log, chips flying, then looks up and slaps its tail
	local gnaw = sin(now * 0.8) > -0.3 and not s.Plays.Next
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
