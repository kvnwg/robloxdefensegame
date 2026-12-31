-- The Pinball Cannon: the plunger is pulled, the flippers slap, and the steel ball is out. It pings from monster to monster, off walls
-- and off bumpers that pop up out of the ground like toadstools. With every bounce the ding climbs, its tail turns from white to
-- orange to red-hot and one bulb more lights up on the back board. At full speed the board flashes. Then it flies home and rolls about
-- on its own table, off its own two little bumpers: it never stops.
-- From the act (Services.Acts.PinballCannon): Run(seconds till it starts, where from, points, when (seconds from its start), what off (one
--   letter each: M, W, B), the monsters of the M's, bounces before it, fresh out of the cannon); Home(where from, seconds).
-- Piloted the lane is the table (TurretFx.PinLane): Table(where, yaw, how wide), Table() = gone; Flap(side); Pin(which ball, seconds till it starts, where
--   from, points, when, what off, monsters, flips in a row, how it comes down).
local PinLane = require(script.Parent.Parent.TurretFx.PinLane)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local RED, BLUE, CREAM, GOLD, STEEL = hex("e63a3a"), hex("4a90e2"), hex("fff3df"), hex("ffc93a"), hex("dfe7f2")
local HEAT = { hex("f4f8ff"), hex("ffe066"), hex("ff9a2b"), hex("ff4a26") } -- its tail, colder to hotter
local BULB, LIT = CREAM, { hex("ffe066"), hex("ffc233"), hex("ff9a2b"), hex("ff6a2b"), hex("ff4a26") }
local STARS = { hex("fffbe8"), GOLD }
local FULL = 15    -- bounces until it is as fast as it gets (Act.Faster ^ 15 = 2)
local STAY = 1.6   -- seconds a bumper stays up after its last kick
local TAIL = 5     -- pieces of its tail

local Show = { On = {}, Props = {} }
PinLane.Props(Show.Props)

function Show.Props.Ball(k) -- 2 across
	k:Ball(nil, "Steel", 0, 0, 0, 2, STEEL, { refl = 0.35 })
	k:Box(nil, "Shine", -0.36, 0.5, -0.72, 0.4, 0.4, 0.16, hex("ffffff"), { rx = 34, rz = 45 })
	k:Box(nil, "Shine", 0.02, 0.24, -0.93, 0.18, 0.18, 0.12, hex("ffffff"), { rx = 16, rz = 45 })
end
local function bumper(k, colour)
	k:Disc(nil, "Base", 0, 0.3, 0, 4.4, 0.6, CREAM)
	k:Disc(nil, "Stem", 0, 1.1, 0, 2.8, 1.4, colour)
	k:Group("Cap", nil, 0, 1.9, 0)
	k:Disc("Cap", "Rim", 0, 1.95, 0, 4.2, 0.5, colour)
	k:Disc("Cap", "Top", 0, 2.3, 0, 3.5, 0.4, GOLD)
	for i = 0, 1 do k:Box("Cap", "Star", 0, 2.5, 0, 1.3, 0.16, 1.3, CREAM, { ry = i * 45 }) end
end
function Show.Props.Red(k) bumper(k, RED) end
function Show.Props.Blue(k) bumper(k, BLUE) end

function Show.Setup(s)
	s.Track, s.Bumps, s.Tail, s.Heat, s.Lit, s.Slap = {}, {}, {}, 0, 0, 0
end

local function heat(k) -- 0-1 -> colour
	local x = math.clamp(k, 0, 1) * (#HEAT - 1)
	local i = math.min(math.floor(x) + 1, #HEAT - 1)
	return HEAT[i]:Lerp(HEAT[i + 1], x - i + 1)
end

-- a bumper at a spot: the one that is up there already, or a new one that comes up in time for the ball
local function pop(s, at, when)
	for _, b in ipairs(s.Bumps) do
		if (b.At - at).Magnitude < 3 then
			b.Till = math.max(b.Till, when + STAY)
			return b
		end
	end
	s.Turn = not s.Turn
	local a = s:Actor(s.Turn and "Red" or "Blue", 0)
	if not a then return nil end
	local floor = s:Ground(at.X, at.Z)
	local b = { A = a, At = at, Floor = floor, Up = when - 0.22, Till = when + STAY, Kick = -9 }
	table.insert(s.Bumps, b)
	return b
end

local function shoot(s)
	s.Slap = s.At
	s:Sound("PinShot")
	s:Play("Kick", 0.4, function(k)
		s.Groups.Barrel.CF = CF(0, 0, 0.7 * (1 - k) ^ 2 * s.Scale)
		s.Groups.Plunger.CF = CF(0, 0, 0.3 * sin(k * 20) * (1 - k) * s.Scale)
	end, function() s.Groups.Barrel.CF, s.Groups.Plunger.CF = CFrame.identity, CFrame.identity end)
	local from = s:Point("Barrel", 0, 4.5, -3)
	s:Dust(from, 3, CREAM, 1.6)
	s:Spark(from, 5, GOLD, 1.3)
end

function Show.On.Run(s, wait, from, points, when, kinds, mobs, n, fresh)
	local t0 = s.At + wait
	if fresh then
		s:Sound("PinPull")
		s:Play("Pull", wait, function(k) s.Groups.Plunger.CF = CF(0, 0, 0.75 * k * s.Scale) end)
		s:Later(wait, shoot)
		s.Track, s.HomeT = {}, nil
	end
	local seen = 0
	local last = s.Track[#s.Track]
	if last and last.T > t0 + 0.02 then t0 = last.T end
	table.insert(s.Track, { T = t0, P = from, Start = fresh })
	for i, p in ipairs(points) do
		local kind = string.sub(kinds, i, i)
		local hop = { T = t0 + when[i], P = p, Kind = kind, N = n + i }
		if kind == "M" then
			seen += 1
			hop.M = mobs[seen] or nil
		elseif kind == "B" then
			hop.Bump = pop(s, p, hop.T)
		end
		table.insert(s.Track, hop)
	end
end

function Show.On.Home(s, from, seconds)
	s.HomeT, s.HomeS, s.HomeFrom = s.At, seconds, s.Pos or from
	s.Track = {}
end

local function whereIs(hop)
	local m = hop.M
	local b = m and m.Parent and m.PrimaryPart
	if b then hop.P = V3(b.Position.X, hop.P.Y, b.Position.Z) end
	return hop.P
end

local function bang(s, hop, now)
	local p = hop.P
	local k = math.clamp(hop.N / FULL, 0, 1)
	s.Heat = hop.N
	local floor = s:Ground(p.X, p.Z)
	local ring = s.A.Ring[1] + (s.A.Ring[2] - s.A.Ring[1]) * k
	local colour = heat(k)
	if hop.Kind == "B" then
		s:Sound("PinBumper", p, { Speed = 1 + 0.4 * k })
		if hop.Bump then hop.Bump.Kick = now end
		s:Ring(floor, ring, 0.25, GOLD, 0.8)
		s:Spark(p + V3(0, 1, 0), 4, GOLD, 1.2)
	elseif hop.Kind == "W" then
		s:Sound("PinWall", p)
		s:Burst(p, { STEEL, STARS[1], GOLD }, 6, { Speed = 14, Size = 0.45, Life = 0.4 })
	else
		s:Sound("PinHit", p, { Speed = 0.8 + 0.055 * math.min(hop.N, FULL) })
		s:Burst(p + V3(0, 0.8, 0), { STARS[1], GOLD, colour }, 5 + math.floor(3 * k), { Speed = 13 + 7 * k, Size = 0.5 + 0.15 * k, Up = 1.2, Life = 0.42 })
		s:Ring(floor, ring, 0.22, colour, 0.8 + 0.5 * k)
	end
	if hop.N == FULL then
		s:Sound("PinFull")
		s.Party = now + 1.2
	end
end

local TOOLS = { Bang = bang, Pop = pop, Heat = heat }

function Show.On.Table(s, at, yaw, wide)
	PinLane.Lay(s, at, yaw, wide)
	s.Track, s.HomeT, s.Heat = {}, nil, 0
end
function Show.On.Flap(s, side) PinLane.Flap(s, side) end
function Show.On.Pin(s, id, wait, from, points, when, kinds, mobs, row, drop)
	if row == 0 and wait >= 0 then s:Later(wait, shoot) end
	PinLane.Pin(s, TOOLS, id, wait, from, points, when, kinds, mobs, row, drop)
end

local function bulbs(s, now)
	local lit = math.clamp(math.floor(s.Heat / FULL * 5 + 0.01), 0, 5)
	local dark = now < (s.Party or 0) and now * 8 % 2 < 1 or false
	for i = 1, 5 do
		local on = i <= lit and not dark
		local key = "L" .. i
		if s[key] ~= on then
			s[key] = on
			s:Colour("Bulb" .. i, on and LIT[i] or BULB)
		end
	end
end

function Show.Step(s, dt, now)
	local g, sc = s.Groups, s.Scale
	-- where the ball is
	local pos
	while #s.Track >= 2 and now >= s.Track[2].T do
		table.remove(s.Track, 1)
		local hop = s.Track[1]
		whereIs(hop)
		if hop.Kind and now - hop.T < 0.4 then bang(s, hop, now) end
	end
	local a, b = s.Track[1], s.Track[2]
	if a and now >= a.T then
		if a.Start and not a.Left then
			a.Left = true
			a.P = s:Point("Barrel", 0, 4.5, -3)
		end
		if b then
			local k = math.clamp((now - a.T) / math.max(b.T - a.T, 0.01), 0, 1)
			pos = a.P:Lerp(whereIs(b), k)
			if not a.Start then pos += V3(0, math.min(1 + 0.16 * (b.P - a.P).Magnitude, 4) * 4 * k * (1 - k), 0) end -- (over their heads)
		elseif now - a.T < 1 then
			pos = a.P -- (the next run is on its way)
		else
			s.Track = {}
		end
	elseif s.HomeT then
		local k = (now - s.HomeT) / s.HomeS
		if k < 1 then
			local to = s:Point("Head", 0, 3, -1.2)
			pos = s.HomeFrom:Lerp(to, k) + V3(0, (4 + 0.12 * (to - s.HomeFrom).Magnitude) * 4 * k * (1 - k), 0)
		else
			s.HomeT, s.Heat, s.Slap = nil, 0, now
			s:Sound("PinHit")
		end
	end
	PinLane.Step(s, TOOLS, now)
	local out = pos ~= nil or #s.Track > 0 or s.Lane ~= nil
	if pos and not s.Ball then s.Ball = s:Actor("Ball", s.A.Radius) end
	if s.Ball and not pos then
		s:Free(s.Ball)
		s.Ball = nil
		s:Rope("Tail")
		table.clear(s.Tail)
	end
	local k = math.clamp(s.Heat / FULL, 0, 1)
	if pos and s.Ball then
		local eye = workspace.CurrentCamera.CFrame.Position
		s.Ball.CF = (eye - pos).Magnitude > 1 and CFrame.lookAt(pos, eye) or CF(pos) -- (its shine is always on your side)
		s.Ball.Size = s.A.Radius
		-- its tail
		if now >= (s.NextTail or 0) or #s.Tail == 0 then
			s.NextTail = now + 0.03
			table.insert(s.Tail, 1, pos)
			s.Tail[TAIL + 1] = nil
		end
		if #s.Tail >= 2 then
			local line = table.clone(s.Tail)
			line[1] = pos
			s:Rope("Tail", line, 1 + 0.6 * k, 0.12, heat(k))
		end
	end
	s.Pos = pos
	-- the bumpers in the lane
	for i = #s.Bumps, 1, -1 do
		local bu = s.Bumps[i]
		if now > bu.Till + 0.25 then
			s:Free(bu.A)
			table.remove(s.Bumps, i)
		elseif now >= bu.Up then
			if not bu.Out then
				bu.Out = true
				s:Dust(bu.Floor + V3(0, 0.5, 0), 3, hex("d8cfae"), 1.6)
			end
			local up = math.clamp((now - bu.Up) / 0.18, 0, 1)
			if now > bu.Till then up = 1 - (now - bu.Till) / 0.25 end
			local pop3 = 1 + 0.25 * sin(up * math.pi)
			local kick = math.clamp(1 - (now - bu.Kick) / 0.22, 0, 1)
			bu.A.CF = CF(bu.Floor + V3(0, -2.8 * (1 - up) * 1, 0))
			bu.A.Size = up <= 0.02 and 0 or pop3 * (1 + 0.14 * kick)
			bu.A.Groups.Cap.CF = CF(0, -0.75 * kick, 0)
		end
	end
	-- the turret itself: the ball rolls about on its own table while it is home
	if out then
		g.Ball.Size = 0
	else
		g.Ball.Size = 1
		local t = now * 1.7
		local x = 2 * math.abs(t % 2 - 1) - 1 -- from side to side, off its bumpers
		g.Ball.CF = CF(1.05 * x * sc, 0.12 * math.abs(sin(t * math.pi)) * sc, (0.15 + 0.35 * sin(t * 0.77)) * sc) * ANG(0, 0, -x * 2)
		local side = math.floor(t) % 2 == 0 and "L" or "R"
		if side ~= s.Side then
			s.Side = side
			s["Cap" .. side] = now
		end
	end
	for _, side in ipairs({ "L", "R" }) do
		local c = math.clamp(1 - (now - (s["Cap" .. side] or -9)) / 0.25, 0, 1)
		g["Cap" .. side].CF = CF(0, -0.22 * c * sc, 0)
		local slap = math.clamp(1 - (now - s.Slap) / 0.3, 0, 1)
		slap = math.max(slap, not out and c * 0.5 or 0)
		g["Flip" .. side].CF = ANG(0, rad(46) * slap * (side == "R" and -1 or 1), 0)
	end
	g.Star.CF = ANG(0, 0, now * (0.4 + 5 * k * (out and 1 or 0)))
	g.Star.Size = 1 + 0.1 * math.clamp(1 - (now - s.Slap) / 0.3, 0, 1)
	bulbs(s, now)
end

function Show.Cleanup(s)
	PinLane.Cleanup(s)
	if s.Ball then s:Free(s.Ball) end
	for _, b in ipairs(s.Bumps) do s:Free(b.A) end
	s:Rope("Tail")
end

return Show
