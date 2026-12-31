-- Wobbly Tube Man: never stands still. For a slap an arm swings up, stretches out over the monsters and lands flat on them;
-- the rest of him is thrown the other way.
-- From the act (Services.Acts.TubeMan): Flop(which arm: 1 right, 2 left; where the hand lands; where the arm begins to lie flat;
--   seconds until it lands).
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local DUST = Color3.fromHex("e6dcc6")
local STREAMERS = { Color3.fromHex("ffd23a"), Color3.fromHex("5fa3d6") }
local LONG = { 1, 1, 1, 0.85 } -- the pieces of an arm, as in the model
local LIE, BACK = 0.16, 0.3          -- seconds an arm lies there, and takes to come home
local CLEAR = 6.5                    -- studs out from him where a wall's edge can be in the way

local Show = { On = {} }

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

function Show.On.Flop(s, arm, hand, bend, swing)
	local side = arm == 1 and "R" or "L"
	local first = s:Home(side .. 1).Position
	local far = (hand - first).Magnitude
	local thick = math.clamp(far / 9, 1.1, 1.9) -- (a long arm is a fat one: you see it from far off)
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
	-- it swings up over his head first, then comes down like a whip: the hand last
	local upBend, upHand = UP * 2.6 - flat * 0.5, UP * (4 + far * 0.2) + flat * 2
	s:Sound("TubeFlop")
	s.Lean = { At = s.At, Way = flat }
	local landed
	s:Play(side, swing + LIE + BACK, function(k)
		local t = k * (swing + LIE + BACK)
		local from = s:Home(side .. 1).Position
		if t < swing then
			local u = t / swing
			local rise, a, b = math.min(u * 2.5, 1), u ^ 2, u ^ 3
			local over = UP * (4 * a * (1 - a) * far * 0.35) -- (the elbow goes over the wall's edge, not through it)
			lay(s, side, (from + upBend * rise):Lerp(bend, a) + over, (from + upHand * rise):Lerp(hand, b), 0.4 + 1.2 * a, 1 + (thick - 1) * u)
		elseif t < swing + LIE then
			if not landed then
				landed = true
				s:Sound("TubeSlap", hand)
				s:Dust(hand - lift, 5, DUST, 1.4)
				s:Dust(bend - lift, 3, DUST, 1.1)
				s:Burst(hand, STREAMERS, 4, { Speed = 9, Size = 0.32, Life = 0.5 })
			end
			lay(s, side, bend, hand, 1.6, thick)
		else
			local u = 1 - (1 - (t - swing - LIE) / BACK) ^ 2
			lay(s, side, bend:Lerp(from + UP * 1.6, u) + UP * (4 * u * (1 - u) * far * 0.2), hand:Lerp(from + UP * 2.8 + flat * 0.4, u), 1.6 * (1 - u) + 0.2, thick + (1 - thick) * u)
		end
	end, function() home(s, side) end)
end

function Show.Step(s, _, now)
	local g = s.Groups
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
		g["B" .. i].CF = bend
	end
	g.Face.CF = ANG(rad(10) * sin(now * 4.3), rad(24) * sin(now * 1.7), rad(14) * sin(now * 3.6 + 1))
	for side, x in pairs({ R = 1, L = -1 }) do
		if not s.Plays[side] then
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
