-- The Two Doors: the red one on your castle, the blue one in the lane. One flies open, its carpet shoots out over the grass under
-- the monsters' feet and rolls up again with them on it; SLAM, both doors chew with bulging cheeks, and the other one throws up: monsters and
-- whatever else was in there (a sofa, a bath tub, a grand piano). In between they look about, peek out, lick their lips and gossip.
-- From the act (Services.Acts.TwoDoors): Lick, Spit; state Door (where the blue one stands), listed there.
local RS = game:GetService("ReplicatedStorage")
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local UP = Vector3.yAxis
local CREAM, GOLD, RED, BLUE, DUST = hex("fbf1dc"), hex("f0bd4a"), hex("e84848"), hex("3f8fe8"), hex("efe6d2")
local WOOD, DARKWOOD, TEAL, INK, WHITE = hex("b87a45"), hex("7a4a28"), hex("35a89a"), hex("26222e"), hex("fffdf6")
local MAT = 0.9        -- as in the model
local HOLD, ROLL = 0.06, 0.4 -- seconds the carpet lies there; it rolls up again
local FLY = 0.62       -- seconds through the air
local MATS = { "Mat1", "Mat2", "Mat3" }
local HEAP = { "Sofa", "Tub", "Piano" }

local Show = { On = {}, Props = {}, OnSet = {}, Wide = 75 }

function Show.Props.Door(k) require(RS.Shared.TurretModels.TwoDoors)(k, true) end
function Show.Props.Roll(k)
	k:Disc(nil, "Roll", 0, 0, 0, 1, 2.1, hex("b81f3b"), { axis = "X" })
	k:Disc(nil, "Roll", 0, 0, 0, 0.6, 2.4, GOLD, { axis = "X" })
end
function Show.Props.Sofa(k)
	k:Box(nil, "Seat", 0, -0.35, 0, 2.6, 0.6, 1.2, TEAL)
	k:Box(nil, "Rest", 0, 0.3, 0.5, 2.6, 1.3, 0.4, TEAL)
	k:Mirror(function(s) k:Box(nil, "Arm", s * 1.3, 0, 0, 0.45, 1, 1.3, hex("2b8f83")) end)
	k:Box(nil, "Cushion", -0.5, 0.15, 0, 0.7, 0.6, 0.35, GOLD, { rz = 12, rx = -18 })
end
function Show.Props.Tub(k)
	k:Box(nil, "Tub", 0, 0, 0, 2.7, 1, 1.4, WHITE)
	k:Box(nil, "Water", 0, 0.46, 0, 2.3, 0.2, 1, hex("8fdcff"))
	k:Box(nil, "Rim", 0, 0.5, 0, 2.9, 0.14, 1.6, CREAM)
	k:Mirror(function(s) k:Box(nil, "Foot", s * 1, -0.65, 0, 0.3, 0.4, 1.1, GOLD) end)
	k:Box(nil, "Tap", 1.3, 0.9, 0, 0.2, 0.8, 0.2, GOLD)
	k:Box(nil, "Duck", -0.5, 0.75, 0.1, 0.45, 0.4, 0.4, hex("ffd43b"))
end
function Show.Props.Piano(k)
	k:Box(nil, "Piano", 0, 0, 0.1, 2.6, 0.6, 2, INK)
	k:Box(nil, "Lid", 0.1, 0.95, 0.4, 2.5, 0.12, 1.6, INK, { rz = -34 })
	k:Box(nil, "Keys", 0, 0.1, -1.05, 2.3, 0.16, 0.5, WHITE)
	for i = -1, 1 do k:Box(nil, "BlackKey", i * 0.7, 0.2, -0.98, 0.28, 0.12, 0.3, INK) end
	k:Mirror(function(s) k:Box(nil, "Leg", s * 1, -0.7, -0.6, 0.26, 0.9, 0.26, DARKWOOD) end)
end

---------------------------------------------------------------- the two doors
function Show.Setup(s)
	s.Red = { Open = 0, Want = 0, Seed = 0 }
	s.Blue = { Open = 0, Want = 0, Seed = 1.7 }
	s.Turn = 0
	s.Next = 1
end

-- where a door's mouth is, a little over its sill
local function mouth(s, blue)
	local sc = s.Scale
	if blue then return (s.Blue.CF or CF(s.State.Door or V3())) * V3(0, 2.4 * sc, -1.2 * sc) end
	return s:Point("Head", 0, 3, -1.2)
end
local function look(s, d, at)
	d.At, d.AtTill = at, s.At + 1.4
end

function Show.On.Lick(s, blue, way, out)
	local d, other = blue and s.Blue or s.Red, blue and s.Red or s.Blue
	d.Want, d.Quick = 1, 34
	other.Want, other.Quick = 0, 30
	look(s, d, way[#way])
	look(s, other, way[#way])
	s:Sound("DoorOpen", way[1])
	s:Sound("DoorCarpet", way[1])
	local sill = blue and (s.State.Door or way[1]) + UP * 0.6 or s:Point("Head", 0, 0.95, -1.1)
	local p = table.clone(way)
	p[1] = sill
	if blue then -- (it turns round on its step to them)
		local to = way[2] - way[1]
		s.Face = math.atan2(-to.X, -to.Z)
	end
	local long, sum = {}, 0
	for i = 2, #p do
		long[i] = (p[i] - p[i - 1]).Magnitude
		sum += long[i]
	end
	s.Mat = { P = p, Long = long, Sum = sum, T0 = s.At, Out = out, Blue = blue }
	if not s.RollA then s.RollA = s:Actor("Roll", 1) end
end

-- the point `far` studs along the carpet, and which piece that is
local function along(c, far)
	for i = 2, #c.P do
		if far <= c.Long[i] or i == #c.P then return c.P[i - 1]:Lerp(c.P[i], math.clamp(far / math.max(c.Long[i], 0.01), 0, 1)), i end
		far -= c.Long[i]
	end
end

local function carpet(s, now)
	local c, g = s.Mat, s.Groups
	if not c then
		if s.RollA then s.RollA.CF = nil end
		return
	end
	local t = now - c.T0
	local far
	if t < c.Out then far = c.Sum * (1 - (1 - t / c.Out) ^ 1.7)
	elseif t < c.Out + HOLD then far = c.Sum
	else far = c.Sum * (1 - ((t - c.Out - HOLD) / ROLL) ^ 1.4) end
	if t >= c.Out + HOLD + ROLL or far ~= far then
		s.Mat = nil
		for i = 1, #MATS do
			s:Put(MATS[i])
			g[MATS[i]].Size, g[MATS[i]].Long = 1, nil
		end
		if s.RollA then s.RollA.CF = nil end
		return
	end
	local tip, piece = along(c, far)
	local whole = c.P[#c.P] - c.P[1]
	local side = V3(whole.X, 0, whole.Z).Unit:Cross(UP) -- (its red side stays out, down the wall too)
	for i = 1, #MATS do
		local a = c.P[i]
		if a and i + 1 <= piece then
			local b = i + 1 == piece and tip or c.P[i + 1]
			local d = b - a
			local m = g[MATS[i]]
			s:Put(MATS[i], CFrame.fromMatrix(a + UP * 0.18, side, d.Magnitude > 0.05 and d.Unit or -UP))
			m.Size, m.Long = 1.55, math.max(d.Magnitude, 0.05) / (MAT * s.Scale)
		else
			g[MATS[i]].Size = 0
		end
	end
	if s.RollA then
		local r = (1.6 - 0.9 * far / c.Sum) * s.Scale
		local d = c.P[piece] - c.P[piece - 1]
		local flat = V3(d.X, 0, d.Z)
		if flat.Magnitude > 0.1 then c.Dir = flat.Unit end
		s.RollA.Size = r
		s.RollA.CF = CFrame.lookAt(tip + UP * r * 0.5, tip + UP * r * 0.5 + (c.Dir or V3(0, 0, -1))) * ANG(-far / math.max(r * 0.5, 0.2), 0, 0)
	end
	if now > (s.Puff or 0) and t < c.Out then
		s.Puff = now + 0.05
		s:Dust(tip + UP * 0.5, 1, DUST, 1.5)
	end
end

function Show.On.Spit(s, blue, list, lands, stay, to)
	local d, other = blue and s.Blue or s.Red, blue and s.Red or s.Blue
	local from = mouth(s, blue)
	local c = s.Mat
	s:Sound("DoorBite", from)
	if c then s:Burst(c.P[#c.P] + UP, { RED, GOLD, CREAM }, 8, { Speed = 12, Up = 2, Size = 0.6, Ground = to.Y }) end
	local inside = HOLD + ROLL
	-- SLAM, and it chews
	s:Later(inside, function()
		if s.Gone then return end
		d.Want, d.Quick = 0, 60
		d.Chew = s.At + stay - inside - FLY
		other.Chew = d.Chew
		s:Sound("DoorSlam", mouth(s, blue))
		s:Burst(mouth(s, blue), { CREAM, GOLD }, 8, { Speed = 10, Size = 0.5 })
		s:Shake(0.4, 0.2, mouth(s, blue))
	end)
	-- BLEURGH
	local heap = HEAP[s.Next]
	s.Next = s.Next % #HEAP + 1
	s:Later(stay - FLY, function()
		if s.Gone then return end
		other.Want, other.Quick = 1, 60
		look(s, other, to)
		other.Kick = s.At
		local at = mouth(s, not blue)
		s:Sound("DoorSpit", at)
		s:Burst(at, { hex("ff7d9c"), CREAM, GOLD }, 14, { Speed = 18, Size = 0.6, Up = 1 })
		s:Shake(0.45, 0.25, at)
		s:Throw(heap, { at, to + UP }, { 0, FLY }, { 0, 7 + 0.16 * (to - at).Magnitude }, {
			Radius = 1.3, Studs = 1.3 * s.Scale * 1.5,
			OnEnd = function(p)
				s:Sound("DoorHeap", p)
				if heap == "Piano" then s:Sound("DoorPiano", p) end
				s:Shake(0.55, 0.3, p)
				s:Ring(p, s.A.Splash, 0.35, CREAM, 1.8)
				s:Dust(p + UP, 6, DUST, 3)
				local wood = heap == "Sofa" and { TEAL, GOLD, WOOD } or heap == "Tub" and { WHITE, hex("8fdcff"), GOLD } or { INK, WHITE, DARKWOOD }
				s:Burst(p + UP, wood, 18, { Speed = 24, Up = 2.4, Size = 0.9, Life = 0.9, Ground = p.Y, Spread = 2 })
			end,
		})
	end)
	s:Later(stay + 0.25, function() other.Want, other.Quick = 0, 14 end)
	-- those who are in it
	for i, m in ipairs(list) do
		local root = m.PrimaryPart
		local start, land, turn = root and root.Position or to, lands[i], i * 2.2
		local late = 0.05 * (i - 1)
		s:Carry(m, stay, function(_, t, h)
			if t < inside then
				local k = math.clamp((t - HOLD) / ROLL, 0, 1) ^ 1.4
				local over = c and along(c, c.Sum * (1 - k)) or start
				-- with the end of the carpet as soon as it reaches them
				local p = k <= 0 and start or start:Lerp(mouth(s, blue), k)
				if c and k > 0 then p = V3(start.X, 0, start.Z):Lerp(V3(over.X, 0, over.Z), math.min(k * 2.5, 1)) + UP * (over.Y + h.Mid + 0.8 + 1.2 * math.abs(sin(t * 22 + turn))) end
				return CF(p) * ANG(rad(-90) * math.min(k * 4, 1), turn, 0)
			end
			local f = (t - (stay - FLY) - late) / (FLY - late)
			if f < 0 then return nil end
			f = math.min(f, 1)
			local at, last = mouth(s, not blue), land + UP * 0.6 * h.Size
			local p = at:Lerp(last, f) + UP * (6 + 0.15 * (last - at).Magnitude) * 4 * f * (1 - f) + V3(sin(turn), 0, math.cos(turn)) * 2 * sin(f * math.pi)
			return CF(p) * ANG(0, turn, 0) * ANG(rad(400) * f * (i % 2 == 0 and 1 or -1), 0, rad(90) * f)
		end)
	end
end

---------------------------------------------------------------- every frame
-- on = the groups of the red door (the model's) or the blue one (an actor's); f = studs to one of the kit's
local function pose(s, d, on, f, now, dt)
	-- the leaf swings on a spring
	d.V = (d.V or 0) + ((d.Want - d.Open) * (d.Quick or 14) ^ 2 * 0.25 - (d.V or 0) * (d.Quick or 14) * 0.62) * math.min(dt, 0.03)
	d.Open = math.clamp(d.Open + d.V * math.min(dt, 0.03), -0.02, 1.25)
	local chew = d.Chew and now < d.Chew
	local peek = 0
	local idle = d.Want == 0 and not chew
	if idle and not s.Mat then
		local k = (now + d.Seed * 2.3) % 4.6
		if k < 1.1 then peek = 0.16 * sin(k / 1.1 * math.pi) ^ 0.5 end
	end
	local rattle = chew and 0.05 * math.abs(sin(now * 20)) or 0
	on.Door.CF = ANG(0, rad(125) * (d.Open + peek + rattle), 0)
	-- eyes
	local see = V3(0.26 * sin(now * 0.8 + d.Seed), 0.06 * sin(now * 1.3), 0)
	if d.At and now < d.AtTill and d.Frame then
		local v = d.Frame:PointToObjectSpace(d.At)
		local flat = math.max(math.abs(v.Z), 1)
		see = V3(math.clamp(v.X / flat, -1, 1) * 0.28, math.clamp((v.Y - 8) / flat, -1, 0.5) * 0.16, 0)
	elseif chew then
		see = V3(0, 0.12, 0)
	end
	d.See = (d.See or see):Lerp(see, math.min(dt * 14, 1))
	on.EyeL.CF, on.EyeR.CF = CF(d.See * f), CF(d.See * f)
	local blink = (now + d.Seed) % 3.3 < 0.13
	local wide = d.Open > 0.3 and 0.24 or 0
	local low = blink and -0.5 or chew and -0.22 or wide
	local angry = d.Open > 0.3 and 8 or chew and -14 or 0
	on.BrowL.CF = CF(0, low * f, 0) * ANG(0, 0, rad(-angry))
	on.BrowR.CF = CF(0, low * f, 0) * ANG(0, 0, rad(angry))
	on.Uvula.CF = ANG(rad(14 * sin(now * 5 + d.Seed) + 26 * d.Open * sin(now * 24)), 0, rad(8 * sin(now * 3)))
	-- how the whole house leans: forward out of its frame as it licks, back as it holds it in, a kick as it spits
	local lean = -6 * d.Open + (chew and 3 + 4 * sin(now * 20) or 0)
	local kick = d.Kick and now - d.Kick or 9
	if kick < 0.5 then lean += 16 * (1 - kick / 0.5) * math.cos(kick * 14) end
	local side = chew and 4 * sin(now * 10) or idle and 1.5 * sin(now * 1.6 + d.Seed * 2) or 0
	return ANG(rad(lean), 0, rad(side))
end

function Show.Step(s, dt, now)
	local g = s.Groups
	carpet(s, now)
	s.Red.Frame = g.Head.World
	g.Head.CF = pose(s, s.Red, g, s.Scale, now, dt)

	local at = s.State.Door
	if not at then return end
	local d = s.Blue
	if d.Stood ~= at then -- it comes down where you want it
		d.Stood, d.Land = at, now
		local away = V3(at.X - s.Hitbox.Position.X, 0, at.Z - s.Hitbox.Position.Z)
		s.Face = math.atan2(-away.X, -away.Z)
		s.Turn = s.Face
	end
	s.BlueA = s.BlueA or s:Actor("Door")
	if not s.BlueA then return end
	local fall = math.clamp((now - d.Land) / 0.35, 0, 1)
	if fall >= 1 and not d.Thud then
		s:Sound("DoorSlam", at)
		s:Dust(at + UP, 6, DUST, 3)
		s:Ring(at, 7, 0.3, CREAM, 1.4)
	end
	d.Thud = fall >= 1
	local off = (s.Face - s.Turn + math.pi) % (2 * math.pi) - math.pi
	s.Turn += off * math.min(dt * 16, 1)
	local hop = math.min(math.abs(off), 1) * 1.4
	s.BlueA.Size = s.Scale
	local lean = pose(s, d, s.BlueA.Groups, s.Scale, now, dt)
	d.CF = CF(at + UP * (16 * (1 - fall * fall) + hop)) * ANG(0, s.Turn, 0)
	d.Frame = d.CF
	s.BlueA.CF = d.CF
	s.BlueA.Groups.Head.CF = lean
end

function Show.Cleanup(s)
	if s.BlueA then s:Free(s.BlueA) end
	if s.RollA then s:Free(s.RollA) end
	s.BlueA, s.RollA, s.Mat = nil, nil, nil
end

return Show
