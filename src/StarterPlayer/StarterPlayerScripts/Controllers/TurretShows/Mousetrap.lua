-- Giant Mousetrap: the mouse yanks its lever, the trap somersaults off the building, lands on its back with its bar wide open, and
-- SNAP. The bar cranks itself back up and off it leaps again. With nobody left it hops home behind the mouse.
-- From the act (Services.Acts.Mousetrap): Leap(where it lands, seconds in the air, its reach); Snap(where, monsters it
--   caught, its reach).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local WOOD, STEEL = Color3.fromHex("c99a62"), Color3.fromHex("cfd8e6")
local STAR, DUST = Color3.fromHex("ffd23a"), Color3.fromHex("cbbf9f")
local OPEN = rad(112)         -- how far the bar stands open
local SHUT, HELD, CRANK = 0.07, 0.4, 0.75 -- seconds: it slams, stays shut, cranks itself open again
local BIG = 1.3               -- how much bigger the trap is out there than behind the mouse
local HOME = 2.8              -- seconds without a leap before it goes home
local HINGE = Vector3.new(0, -1.75, -0.35) -- of the bar on the board, as in the model

local Show = { On = {} }

-- how big it is out there (a pilot's is bigger: the reach the act sends)
local function big(s, reach: number?): number
	return BIG * (reach or s.A.Radius) / s.A.Radius
end

-- the board and its bar: where, how big, how far open
local function lay(s, cf: CFrame?, size: number, open: number)
	local trap, bar = s.Groups.Trap, s.Groups.Bar
	s:Put("Trap", cf)
	trap.Size, bar.Size = size, size
	bar.CF = CFrame.new(HINGE * (size - 1) * s.Scale) * ANG(-open, 0, 0)
end

-- flat on its back at a point, its far end away from the turret
local function flat(s, at: Vector3): CFrame
	local p = s.Hitbox.Position
	local away = Vector3.new(at.X - p.X, 0, at.Z - p.Z)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.zAxis
	return CFrame.fromMatrix(at + UP * 0.24 * (s.TrapWide or BIG) * s.Scale, away:Cross(-UP), away, -UP)
end

local function leap(s, to: CFrame?, seconds: number, size: number, turns: number, done)
	local from = s.Trap or s:Home("Trap")
	local size0, open0 = s.TrapSize or 1, s.Open or 0
	s:Play("Trap", seconds, function(k)
		local goal = to or s:Home("Trap")
		local way = goal.Position - from.Position
		local high = 4 + way.Magnitude * 0.14
		-- about the axis across its way, over and over
		local across = UP:Cross(Vector3.new(way.X, 0, way.Z))
		across = across.Magnitude > 0.1 and across.Unit or Vector3.xAxis
		local at = from.Position:Lerp(goal.Position, k) + UP * high * 4 * k * (1 - k)
		local e = k * k * (3 - 2 * k)
		local cf = CFrame.new(at) * CFrame.fromAxisAngle(across, turns * 2 * math.pi * e) * from.Rotation:Lerp(goal.Rotation, e)
		s.Trap, s.TrapSize = cf, size0 + (size - size0) * k
		s.Open = open0 + ((to and OPEN or 0) - open0) * k
		lay(s, cf, s.TrapSize, s.Open)
	end, done)
end

function Show.On.Leap(s, to, fly, reach)
	local g = s.Groups
	s.TrapWide = big(s, reach)
	s.Last = s.At
	s:Sound("TrapLever")
	s:Play("Lever", 0.45, function(k)
		local u = sin(math.min(k * 1.6, 1) * math.pi)
		g.Lever.CF = ANG(rad(75) * u, 0, 0)
		g.Mouse.CF = ANG(rad(-16) * u, 0, 0)
	end)
	s:Dust((s.Trap or s:Home("Trap")).Position, 4, DUST, 1)
	leap(s, flat(s, to), fly, s.TrapWide, 1, function()
		s:Sound("TrapLand", to)
		s:Dust(to, 6, DUST, 1.2)
	end)
end

function Show.On.Snap(s, at, caught, reach)
	s.Last = s.At
	s.TrapWide = big(s, reach)
	s:Stop("Trap")
	local cf = flat(s, at)
	s.Trap, s.TrapSize = cf, s.TrapWide
	local open0 = OPEN
	local cracked, cranked
	s:Play("Trap", SHUT + HELD + CRANK, function(k)
		local t = k * (SHUT + HELD + CRANK)
		local kick = 0
		if t < SHUT then
			s.Open = open0 * (1 - (t / SHUT) ^ 2)
		else
			if not cracked then
				cracked = true
				s:Sound("TrapSnap", at)
				s:Dust(at, caught > 0 and 8 or 4, DUST, 1.4)
				if caught > 0 then s:Burst(at + UP, { STAR, STEEL }, math.min(3 + caught * 2, 9), { Speed = 15, Size = 0.45, Up = 14, Life = 0.7, Ground = at.Y }) end
			end
			-- the whole trap jumps from its own blow
			local u = (t - SHUT) / 0.28
			if u < 1 then kick = 1.5 * 4 * u * (1 - u) end
			local w = math.clamp((t - SHUT - HELD) / CRANK, 0, 1)
			if w > 0 and not cranked then
				cranked = true
				s:Sound("TrapCrank", at)
			end
			s.Open = OPEN * math.floor(w * 7) / 7 -- (in clicks)
		end
		s.Trap = cf + UP * kick
		lay(s, s.Trap, s.TrapWide, s.Open)
	end)
	-- the mouse is delighted
	if caught > 0 then
		local mouse = s.Groups.Mouse
		s:Play("Cheer", 0.7, function(k)
			mouse.CF = CFrame.new(0, 0.9 * s.Scale * math.abs(sin(k * 6.28)), 0) * ANG(0, 6.28 * k, 0)
		end)
	end
end

function Show.Step(s, _, now)
	local g = s.Groups
	if s.Trap and s.Last and now - s.Last > HOME and not s.Plays.Trap then
		s.Last = nil
		leap(s, nil, 0.6, 1, -1, function()
			s.Trap, s.TrapSize, s.Open = nil, nil, nil
			lay(s, nil, 1, 0)
			s:Sound("TrapLand")
		end)
	end
	if not (s.Plays.Lever or s.Plays.Cheer) then
		-- sniffing at its cheese
		g.Mouse.CF = ANG(rad(5) * sin(now * 7) * math.max(sin(now * 0.9), 0), rad(26) * math.clamp(sin(now * 0.7) * 3, -1, 1), 0)
		g.Lever.CF = CFrame.identity
	end
end

return Show
