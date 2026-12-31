-- Wobbly Tube Man: never stands still. For a slap an arm swings up, stretches out over the monsters and lands flat on them;
-- the rest of him is thrown the other way.
-- From the act (Services.Acts.TubeMan): Flop(which arm: 1 right, 2 left; where the hand lands; where the arm begins to lie flat;
--   seconds until it lands).
-- With a pilot (Act.Pilot) all of him swings left and right: Swing(side: 1 right, -1 left; hand, bend, seconds, how good the swing is 0-1);
--   Knot(seconds): turned round too soon, his arms wind round him. On the pilot's own screen both come at once, and Show.Retarget lays the
--   arm where the server says a moment later.
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local DUST = Color3.fromHex("e6dcc6")
local STREAMERS = { Color3.fromHex("ffd23a"), Color3.fromHex("5fa3d6") }
local LONG = { 1, 1, 1, 0.85 } -- the pieces of an arm, as in the model
local LIE, BACK = 0.16, 0.3          -- seconds an arm lies there, and takes to come home
local CLEAR = 6.5                    -- studs out from him where a wall's edge can be in the way

local SWAY = 11                      -- degrees each piece of him leans to the side he is swung to

local Show = { On = {} }

function Show.Setup(s)
	s.Arms = {}
end

-- An arm goes from the shoulder up over his head or the wall's edge, down to where it lies flat (bend), and on to the hand:
-- high = how far up it bends, thick = how fat it is. From a wall it goes out over the edge before it drops (s.Edge = how high).
local function lay(s, side, bend, hand, high, thick)
	local from = s:Home(side .. 1).Position
	local way = bend - from
	local elbow = from + way * 0.68 + UP * high * 0.75
	local out = Vector3.new(way.X, 0, way.Z).Magnitude
	if s.Edge and out > 0.1 and bend.Y < s.Edge and out * 0.68 < CLEAR then
		local far = math.max(out * 0.68, math.min(out, 5))
		elbow = Vector3.new(from.X + way.X * far / out, math.max(elbow.Y, s.Edge + 0.6 * thick), from.Z + way.Z * far / out)
	end
	local p = { from + way * 0.2 + UP * high, elbow, bend, hand }
	for i = 1, 4 do
		s:Reach(side .. i, from, p[i], LONG[i])
		s.Groups[side .. i].Size = thick
		from = p[i]
	end
	-- the streamers of its hand
	s:Put(side .. 5, s.Groups[side .. 4].To.Rotation + hand)
	s.Groups[side .. 5].Size = thick * 1.5
end

local function home(s, side)
	for i = 1, 5 do
		local g = s.Groups[side .. i]
		s:Put(side .. i)
		g.Long, g.Size = nil, 1
	end
end

-- where an arm comes down: { Hand, Bend, Thick, Far, Flat }
local function target(s, side, hand, bend, fat)
	local first = s:Home(side .. 1).Position
	local far = (hand - first).Magnitude
	local thick = math.clamp(far / 9, 1.1, 1.9) + fat -- (a long arm is a fat one: you see it from far off)
	local lift = UP * 0.4 * thick
	hand += lift
	bend += lift
	local flat = Vector3.new(hand.X - first.X, 0, hand.Z - first.Z)
	local off = flat.Magnitude
	flat = off > 0.1 and flat.Unit or Vector3.zAxis
	-- up on a wall: less of the arm lies flat when the monster is right under him, or it would lie in the wall
	local foot = s:Point(nil, 0, 0, 0).Y
	s.Edge = foot - hand.Y > 3 and foot or nil
	if s.Edge then
		local lies = Vector3.new(hand.X - bend.X, 0, hand.Z - bend.Z).Magnitude
		bend = hand - flat * math.min(lies, math.max(off - CLEAR, 1.2))
	end
	return { Hand = hand, Bend = bend, Thick = thick, Far = far, Flat = flat, Lift = lift }
end

-- an arm swings up over his head first, then comes down like a whip: the hand last. good: how good a pilot's swing is (nil: by himself)
local function slap(s, side, hand, bend, swing, good)
	local arm = target(s, side, hand, bend, 0.5 * (good or 0))
	s.Arms[side] = arm
	if s.Plays.Knot then
		s:Stop("Knot")
		home(s, "R")
		home(s, "L")
	end
	s:Sound("TubeFlop", nil, good and { Speed = 1 + 0.25 * good } or nil)
	s.Lean = { At = s.At, Way = arm.Flat }
	local landed
	s:Play(side, swing + LIE + BACK, function(k)
		local t = k * (swing + LIE + BACK)
		local from = s:Home(side .. 1).Position
		local far, flat, thick = arm.Far, arm.Flat, arm.Thick
		local handAt, bendAt = arm.Hand, arm.Bend
		if arm.Was then -- (sent somewhere else on its way: over to there in no time)
			local u = math.clamp((s.At - arm.WasAt) / 0.09, 0, 1)
			handAt, bendAt = arm.Was.Hand:Lerp(handAt, u), arm.Was.Bend:Lerp(bendAt, u)
		end
		if t < swing then
			local u = t / swing
			local rise, a, b = math.min(u * 2.5, 1), u ^ 2, u ^ 3
			local over = UP * (4 * a * (1 - a) * far * 0.35) -- (the elbow goes over the wall's edge, not through it)
			local upBend, upHand = UP * 2.6 - flat * 0.5, UP * (4 + far * 0.2) + flat * 2
			lay(s, side, (from + upBend * rise):Lerp(bendAt, a) + over, (from + upHand * rise):Lerp(handAt, b), 0.4 + 1.2 * a, 1 + (thick - 1) * u)
		elseif t < swing + LIE then
			if not landed then
				landed = true
				local much = 1 + (good or 0)
				s:Sound("TubeSlap", handAt, good and { Speed = 1 + 0.3 * good } or nil)
				s:Dust(handAt - arm.Lift, math.floor(5 * much), DUST, 1.4 * much)
				s:Dust(bendAt - arm.Lift, 3, DUST, 1.1)
				s:Burst(handAt, STREAMERS, math.floor(4 * much), { Speed = 9 * much, Size = 0.32, Life = 0.5 })
			end
			lay(s, side, bendAt, handAt, 1.6, thick)
		else
			local u = 1 - (1 - (t - swing - LIE) / BACK) ^ 2
			lay(s, side, bendAt:Lerp(from + UP * 1.6, u) + UP * (4 * u * (1 - u) * far * 0.2), handAt:Lerp(from + UP * 2.8 + flat * 0.4, u), 1.6 * (1 - u) + 0.2, thick + (1 - thick) * u)
		end
	end, function() home(s, side) end)
end

function Show.On.Flop(s, arm, hand, bend, swing)
	slap(s, arm == 1 and "R" or "L", hand, bend, swing)
end

---------------------------------------------------------------- with a pilot
function Show.On.Swing(s, side, hand, bend, swing, good)
	s.Sway = { To = side * (0.7 + 0.5 * good), Till = s.At + 1.1 }
	slap(s, side == 1 and "R" or "L", hand, bend, swing, good)
end

-- the arm of a swing that goes on already comes down there instead
function Show.Retarget(s, side, hand, bend, good)
	side = side == 1 and "R" or "L"
	local arm = s.Arms[side]
	if not arm or not s.Plays[side] then return end
	local new = target(s, side, hand, bend, 0.5 * good)
	new.Was, new.WasAt = { Hand = arm.Hand, Bend = arm.Bend }, s.At
	for key, v in pairs(new) do arm[key] = v end
end

-- both arms wind round him, he squeezes and spins his head, and comes loose again
function Show.On.Knot(s, seconds)
	local g = s.Groups
	s:Stop("R")
	s:Stop("L")
	s.Sway = nil
	s:Sound("TubeFlop", nil, { Speed = 0.7 })
	s:Sound("SnowStick", nil, { Speed = 0.6 })
	local popped
	s:Play("Knot", seconds, function(k)
		local t = k * seconds
		local tight = math.min(t / 0.13, 1)
		tight = 1 - (1 - tight) ^ 3
		local free = math.clamp((t - seconds + 0.16) / 0.16, 0, 1)
		if free > 0 and not popped then
			popped = true
			s:Sound("RevealPop")
			s:Burst(g.B4.World.Position, STREAMERS, 6, { Speed = 13, Size = 0.32, Life = 0.6 })
		end
		local wrap = tight * (1 - free)
		for side, x in pairs({ R = 1, L = -1 }) do
			local from = s:Home(side .. 1).Position
			local mid = g.B3.World
			local at = from
			for i = 1, 4 do
				-- round him, one down in front, the other behind; loose: straight up and out
				local a = x * (rad(20) + i * rad(78)) + rad(6) * sin(t * 40)
				local round = mid * Vector3.new(x * sin(a * x + 1.2) * 1.35 * s.Scale, (1.1 - i * 0.55 + x * 0.12) * s.Scale, -math.cos(a) * 1.35 * s.Scale)
				local out = from + mid:VectorToWorldSpace(Vector3.new(x * i * 0.9, i * 0.8, 0)) * s.Scale
				local to = out:Lerp(round, wrap)
				s:Reach(side .. i, at, to, LONG[i])
				g[side .. i].Size = 0.95
				at = to
			end
			s:Put(side .. 5, g[side .. 4].To.Rotation + at)
			g[side .. 5].Size = 1.1
		end
		s.Squeeze = wrap
	end, function()
		s.Squeeze = nil
		home(s, "R")
		home(s, "L")
	end)
end

function Show.Step(s, _, now)
	local g = s.Groups
	-- with a pilot: all of him over to the side he is swung to, past it and back a little
	local side = s.Sway and now < s.Sway.Till and s.Sway.To or 0
	local dt = math.min(now - (s.Swung or now), 0.05)
	s.Swung = now
	s.SwayV = ((s.SwayV or 0) + (side - (s.SwayAt or 0)) * 320 * dt) * math.exp(-13 * dt)
	s.SwayAt = (s.SwayAt or 0) + s.SwayV * dt
	-- thrown towards the slap, then back past the middle
	local lean, way = 0, nil
	if s.Lean then
		local t = now - s.Lean.At
		if t < 1 then
			lean = sin(math.min(t * 6, 9.4)) * (1 - t) * 24
			way = g.B1.World:VectorToObjectSpace(s.Lean.Way)
		end
	end
	for i = 1, 4 do
		local t = now * 3.1 - i * 0.95
		local bend = ANG(rad(9) * sin(t * 0.8 + 1), rad(7) * sin(t * 0.6), rad(12) * sin(t))
		if way then bend = CFrame.fromAxisAngle(UP:Cross(way).Magnitude > 0.05 and UP:Cross(way).Unit or Vector3.xAxis, rad(lean) * (0.5 + i * 0.12)) * bend end
		g["B" .. i].CF = ANG(0, 0, rad(-SWAY) * s.SwayAt) * bend
	end
	g.Face.CF = ANG(rad(10) * sin(now * 4.3), rad(24) * sin(now * 1.7), rad(14) * sin(now * 3.6 + 1))
	if s.Squeeze then -- in a knot: squeezed, trembling, and dizzy
		for i = 1, 4 do g["B" .. i].CF = ANG(0, 0, rad(5) * sin(now * 55 + i * 2) * s.Squeeze) * CFrame.new(0, -0.12 * s.Scale * s.Squeeze, 0) end
		g.Face.CF = ANG(0, now * 14, rad(16))
	end
	for side, x in pairs({ R = 1, L = -1 }) do
		if not s.Plays[side] and not s.Plays.Knot then
			for i = 1, 4 do
				local t = now * 5.2 - i * 0.9 + x * 0.8
				g[side .. i].CF = ANG(rad(12) * sin(t * 0.7), 0, rad(i == 1 and 26 or 20) * sin(t))
			end
		else
			for i = 1, 5 do g[side .. i].CF = CFrame.identity end
		end
	end
end

return Show
