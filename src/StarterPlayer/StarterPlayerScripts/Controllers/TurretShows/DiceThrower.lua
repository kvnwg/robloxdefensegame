-- Dice Thrower: the cup rattles, tips over and throws a die as big as a monster, painted like its owner's own. It tumbles over
-- its edges and lies still with a number on top; that many explosions go off round it, a dot lights up for each. A 1 is one sad
-- puff. A pawn on the board walks as many fields as were thrown.
-- From the act (Services.Acts.DiceThrower): Rattle(where, seconds); Die(no, from, seconds in the air, way, seconds it tumbles,
--   top number); Land(no, hits); Boom(no, where, which, hits). State: Die = the Id of the owner's die.
--   Piloted (TurretFx.BigDie, Util.DieRoll): Shake(on or off); Toss(no, x, z, top, far side) a bigger one that rolls over; Tip(no, side) a big hand
--   pushes it onto another side; Go(no, top) it counts, and jumps; then Boom.
local RS = game:GetService("ReplicatedStorage")
local ActPath = require(RS.Shared.Util.ActPath)
local Looks = require(RS.Shared.Data.DiceLooks)
local Dice = require(RS.Shared.Data.Dice)
local DieRoll = require(RS.Shared.Util.DieRoll)
local BigDie = require(script.Parent.Parent.TurretFx.BigDie)
local ANG, rad, sin, cos = CFrame.Angles, math.rad, math.sin, math.cos
local PI, UP, V3 = math.pi, Vector3.yAxis, Vector3.new

local HOT, FIRE = Color3.fromHex("fff3b0"), { Color3.fromHex("ffb02e"), Color3.fromHex("ff6a1f"), Color3.fromHex("ffe07a"), Color3.fromHex("5b4a52") }
local SMOKE, DUST, GOLD = Color3.fromHex("6d6872"), Color3.fromHex("e2d8c0"), Color3.fromHex("ffd35f")
local SAD = { Color3.fromHex("a9a5b0"), Color3.fromHex("8c8794") } -- the cloud a 1 makes
local LIT = Color3.fromHex("ff7a1a")  -- a dot whose explosion went off
local REST = 0.55      -- seconds the die lies there after its last explosion
local ROLLS = 3        -- quarter turns it tumbles over the ground
local TURNS = 2.25     -- turns in the air
local FIELDS = { { -1.28, 1.28 }, { -1.28, 0.43 }, { -1.28, -0.43 }, { -1.28, -1.28 }, { -0.43, -1.28 }, { 0.43, -1.28 }, { 1.28, -1.28 },
	{ 1.28, -0.43 }, { 1.28, 0.43 }, { 1.28, 1.28 }, { 0.43, 1.28 }, { -0.43, 1.28 } } -- the path round the board
local START = { 4, 6, 8 } -- the field each pawn stands on in the model

local Show = { On = {}, Props = {} }

-- where the dots of a number are on a face, and how the die is turned to have that number on top
local PIPS = {
	{ { 0, 0 } }, { { -1, -1 }, { 1, 1 } }, { { -1, -1 }, { 0, 0 }, { 1, 1 } }, { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } },
	{ { -1, -1 }, { 1, -1 }, { 0, 0 }, { -1, 1 }, { 1, 1 } }, { { -1, -1 }, { -1, 0 }, { -1, 1 }, { 1, -1 }, { 1, 0 }, { 1, 1 } },
}
local TOP = { CFrame.identity, ANG(PI / 2, 0, 0), ANG(0, 0, PI / 2), ANG(0, 0, -PI / 2), ANG(-PI / 2, 0, 0), ANG(PI, 0, 0) }

BigDie.Props(Show.Props, PIPS)
function Show.Props.Die(k) -- 1 stud wide; opposite sides make seven
	for _, size in ipairs({ { 1, 0.84, 0.84 }, { 0.84, 1, 0.84 }, { 0.84, 0.84, 1 } }) do
		k:Box(nil, "Skin", 0, 0, 0, size[1], size[2], size[3], k.C.Steel[1])
	end
	for n, list in ipairs(PIPS) do
		local face = TOP[n]:Inverse() -- (this number up: where its side is while the die stands as built)
		for _, p in ipairs(list) do
			local w = n == 1 and 0.27 or 0.19
			local at = face * V3(p[1] * 0.26, 0.49, p[2] * 0.26)
			local size = face * V3(w, 0.06, w)
			k:Box(nil, "Pip" .. n, at.X, at.Y, at.Z, math.abs(size.X), math.abs(size.Y), math.abs(size.Z), k.C.Ink)
		end
	end
end
local BLOBS = { { 0, 0.05, 0, 1.15, 3 }, { 0.55, 0.15, 0.2, 0.8, 1 }, { -0.5, 0, 0.35, 0.85, 2 }, { 0.1, -0.2, -0.6, 0.85, 1 }, { -0.35, 0.5, -0.3, 0.7, 3 },
	{ 0.4, 0.6, -0.25, 0.6, 2 }, { 0.05, 0.75, 0.3, 0.62, 1 }, { -0.75, -0.3, -0.25, 0.55, 1 }, { 0.8, -0.35, -0.35, 0.5, 2 }, { -0.1, 1.15, -0.05, 0.42, 4 },
	{ 0.7, 0.85, 0.35, 0.34, 4 }, { -0.75, 0.75, 0.3, 0.36, 4 } }
function Show.Props.Bang(k) -- a ball of fire made of cubes, about 1 in radius, its smoke on top
	for i, b in ipairs(BLOBS) do
		k:Box(nil, "Fire", b[1], b[2], b[3], b[4], b[4], b[4], FIRE[b[5]], { glow = b[5] < 4, ry = i * 37, rx = i * 21 })
	end
end

local function look(s)
	return Looks[s.State.Die or ""] or Looks[Dice.Start]
end
local function paint(s, actor)
	local l = look(s)
	local mat = l.Mat or Enum.Material.SmoothPlastic
	local dots = l.Glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	if not actor then
		s:Colour("DieSkin", l.Skin, nil, mat)
		s:Colour("DiePip", l.Pip, nil, dots)
		return
	end
	s:Colour("Skin", l.Skin, actor, mat)
	for n = 1, 6 do s:Colour("Pip" .. n, l.Pip, actor, dots) end
end

function Show.Setup(s)
	s.Dice, s.At3, s.Turn3 = {}, { START[1], START[2], START[3] }, 0
	paint(s)
end
Show.OnSet = { Die = function(s) paint(s) end }

function Show.On.Rattle(s, _, seconds)
	s:Sound("DiceRattle")
	s.Rattled = s.At + seconds
	s:Play("Rattle", seconds, function(k, st)
		local t = st.At * 34
		local f = math.min(k * 5, 1)
		st.Groups.Cup.CF = CFrame.new(0, 0.12 * st.Scale * math.abs(sin(t * 0.7)) * f, 0) * ANG(rad(16) * k + rad(5) * sin(t) * f, 0, rad(7) * cos(t * 0.83) * f)
		st.Groups.Die.CF = CFrame.new(0, 0.5 * st.Scale * math.abs(sin(t * 0.5)) * f, 0) * ANG(0, t * 0.1, rad(14) * sin(t * 0.6))
	end)
end

-- one pawn walks as many fields as were thrown
local function walk(s, n)
	s.Turn3 = s.Turn3 % 3 + 1
	local i = s.Turn3
	local from = s.At3[i]
	s.At3[i] = (from + n - 1) % #FIELDS + 1
	local home = FIELDS[START[i]]
	s:Play("Pawn" .. i, n * 0.17, function(k, st)
		local u = k * n
		local a = math.min(math.floor(u), n - 1)
		local p, q = FIELDS[(from + a - 1) % #FIELDS + 1], FIELDS[(from + a) % #FIELDS + 1]
		local e = u - a
		st.Groups["P" .. i].CF = CFrame.new((p[1] + (q[1] - p[1]) * e - home[1]) * st.Scale, 1.1 * e * (1 - e) * 4 * 0.5 * st.Scale, (p[2] + (q[2] - p[2]) * e - home[2]) * st.Scale)
	end)
end

-- the cup throws: back a little, over the front, and slowly up again; the next die pops up out of the bottom
local function tipCup(s)
	local g = s.Groups
	s:Sound("DiceThrow")
	s:Stop("Rattle")
	g.Die.Size = 0
	s:Play("Throw", 0.62, function(k)
		local e = k < 0.14 and k / 0.14 * 0.15 or k < 0.3 and 0.15 - (k - 0.14) / 0.16 * 1.15 or -math.cos((k - 0.3) / 0.7 * PI / 2)
		g.Cup.CF = ANG(rad(62) * e, 0, 0)
	end)
	s:Later(0.75, function()
		s:Play("Next", 0.4, function(k)
			g.Die.Size = math.min(k * 1.4, 1)
			g.Die.CF = CFrame.new(0, (-1.3 * (1 - k) + 1.6 * sin(k * PI) * k) * s.Scale, 0) * ANG(0, k * PI * 2, 0)
		end, function() g.Die.Size = 1 end)
	end)
end

function Show.On.Die(s, no, from, air, way, tumble, top)
	tipCup(s)
	walk(s, top)
	local a = s:Actor("Die", s.A.Size)
	if not a then return end
	paint(s, a)
	a.CF = nil
	local flat = way[1] - from
	flat = V3(flat.X, 0, flat.Z)
	flat = flat.Magnitude > 0.1 and flat.Unit or V3(0, 0, -1)
	s.Dice[no] = { A = a, From = from, Air = air, Way = way, Tumble = tumble, Top = top, T0 = s.At, Long = ActPath.Length(way), Half = s.A.Size * s.Scale / 2,
		Full = a.Size, Axis = UP:Cross(flat).Unit, Rest = CFrame.lookAt(Vector3.zero, flat) * ANG(0, (no * 2.3) % 0.7 - 0.35, 0) * TOP[top], High = 5 + (way[1] - from).Magnitude * 0.14 }
end

---------------------------------------------------------------- piloted
function Show.On.Shake(s, on)
	if not on then
		s:Stop("Rattle")
		s.Shaken = nil
		return
	end
	s.Shaken = 0
	s:Play("Rattle", 60, function(_, st)
		-- (up and down in the cup, and every knock can be heard)
		local t = (st.At - (st.ShakeAt or st.At)) * 21
		local n = math.floor(t / PI)
		if n > (st.Shaken or 0) then
			st.Shaken = n
			st:Sound("DiceRattle", nil, { Speed = 0.92 + 0.05 * (n % 4) })
		end
		st.Groups.Cup.CF = CFrame.new(0, 0.34 * st.Scale * sin(t), 0) * ANG(rad(17) + rad(6) * cos(t * 0.5), 0, rad(9) * sin(t * 0.5))
		st.Groups.Die.CF = CFrame.new(0, 0.7 * st.Scale * math.max(-cos(t), 0), 0) * ANG(0, t * 0.2, rad(16) * sin(t * 0.7))
	end)
	s.ShakeAt = s.At
	s:Sound("DiceShake")
end

-- how the pilot's next die will come down: the numbers on top and on its far side
function Show.Next(s)
	local roll = tonumber(s.State.Roll) or 12
	return math.floor(roll / 10), roll % 10
end

function Show.On.Toss(s, no, x, z, top, north, L)
	local P = s.A.Pilot
	L = type(L) == "table" and L or DieRoll.New(P, x, z, top, north, s.At, s.A.Size * s.Scale * P.Big)
	tipCup(s)
	local a = s:Actor("Die", 1)
	if not a then return end
	paint(s, a)
	a.CF = nil
	local hb = s.Hitbox
	local lies = s:Ground(hb.Position.X + L.X, hb.Position.Z + L.Z)
	local d = BigDie.Toss(s, L, a, V3(hb.Position.X, lies.Y, hb.Position.Z))
	-- (its dots have to be read from where the pilot sits: a dark die is painted lighter)
	local skin = look(s).Skin
	s:Colour("Skin", skin:Lerp(Color3.new(1, 1, 1), 0.62), a)
	s.Dice[no] = d
	return d
end

-- (for the others: the pilot's own hand is there all the time)
function Show.On.Tip(s, no, side)
	local d = s.Dice[no]
	if not d or not d.L then return end
	local tip = DieRoll.Add(d.L, side, s.At, s.A.Pilot.Tip)
	d.Push, d.Side = tip.At, side
end

local function light(s, d) -- the number on top glows
	for _, e in ipairs(d.A.Parts) do
		if e.Part.Name == "Pip" .. d.Top then
			e.Part.Color = d.Top == 1 and SMOKE or GOLD
			e.Part.Material = Enum.Material.Neon
		end
	end
end
function Show.On.Go(s, no, top)
	local d = s.Dice[no]
	if not d or not d.L or d.Gone then return end
	d.Gone = s.At
	local last = d.L.Tips[#d.L.Tips]
	if last and last.Top ~= top then -- (a push of the pilot's got lost on the way here)
		last.Top, last.North = top, top % 6 + 1 ~= 7 - top and top % 6 + 1 or (top + 1) % 6 + 1
	end
	d.Top = top
	light(s, d)
	walk(s, top)
	if top == 6 then s:Spark(d.At + UP * 5, 16, GOLD, 2.2) end
end

local function boomAt(s, at, i, top)
	local floor = s:Ground(at.X, at.Z)
	if top == 1 then -- one sad puff
		s:Sound("DicePuff", at)
		for n = 0, 8 do -- (a little grey cloud: up it goes, stops, and sinks)
			local out = CFrame.Angles(0, n * 2.4, 0) * Vector3.new(n < 3 and 0.7 or 2.1, 0, 0)
			s:Cube(floor + UP * (n < 3 and 5 or 4) + out, n < 3 and 2.4 or 1.8, SAD[1 + n % 2], 1.3, { V = out * 0.3 + UP * 6, G = 7, Spin = 0.2, Shrink = true })
		end
		s:Dust(floor + UP * 2, 4, SMOKE, 2)
		return
	end
	s:Sound("DiceBang", at, { Speed = 0.86 + 0.07 * i })
	local b = s:Actor("Bang", 0.3)
	if b then
		b.CF = CFrame.new(floor + UP * 2) * ANG(0, i * 1.3, 0)
		local big = s.A.Boom * 0.72
		s:Play("Bang" .. (i + top * 7), 0.34, function(k)
			b.Size = big * (k < 0.35 and 0.35 + k / 0.35 * 0.65 or 1 - (k - 0.35) / 0.65 * 0.9)
			b.CF = CFrame.new(floor + UP * (2 + 3.5 * k)) * ANG(k, i * 1.3 + k * 2, 0)
		end, function() s:Free(b) end)
	end
	s:Ring(floor, s.A.Boom, 0.35, GOLD, 2)
	s:Burst(floor + UP * 1.2, FIRE, 11, { Speed = 14, Up = 2, Size = 0.85, Life = 0.7, Ground = floor.Y })
	s:Dust(floor + UP * 3, 3, SMOKE, 2.4)
	s:Shake(0.35 + 0.1 * i, 0.22, at)
end

function Show.On.Land(s, no, _)
	local d = s.Dice[no]
	local at = d and d.Way[1]
	if not at then return end
	s:Sound("DiceLand", at)
	s:Ring(at, s.A.Squash, 0.4, DUST, 2.4)
	s:Dust(at + UP, 7, DUST, 2.4)
	s:Burst(at + UP * 0.5, { DUST, Color3.fromHex("7fae4a") }, 8, { Speed = 12, Up = 3, Size = 0.6, Life = 0.6, Ground = at.Y })
	s:Shake(0.6, 0.25, at)
end

function Show.On.Boom(s, no, at, i, _)
	local d = s.Dice[no]
	local top = d and d.Top or 2
	boomAt(s, at, i, top)
	if not d then return end
	d.Shot = i
	d.Kick = s.At
	if i >= top then d.Ends = s.At + REST end
	local n = 0
	for _, e in ipairs(d.A.Parts) do -- one more dot of the number burns
		if e.Part.Name == "Pip" .. top then
			n += 1
			if n == i then
				e.Part.Color = top == 1 and SMOKE or LIT
				e.Part.Material = Enum.Material.Neon
			end
		end
	end
	if i == 6 then s:Sound("DiceAgain") s:Spark(d.At + UP * 3, 14, GOLD, 2) end
end

-- where a die is t seconds after it was thrown: the arc, then over its edges along the way
local function place(d, t)
	local h = d.Half
	local quarter = PI / 2
	if t < d.Air then
		local k = t / d.Air
		local left = ROLLS * quarter + (1 - k) * TURNS * 2 * PI
		local grow = math.min(0.45 + k * 2.2, 1)
		return d.From:Lerp(d.Way[1] + UP * h * 1.2, k) + UP * (4 * d.High * k * (1 - k)), left, grow
	end
	local k = math.min((t - d.Air) / d.Tumble, 1)
	local e = 1 - (1 - k) ^ 2
	local left = ROLLS * quarter * (1 - e)
	local a = left % quarter
	local at = ActPath.At(d.Way, d.Long * e)
	return at + UP * (h * (sin(a) + cos(a)) + 2.2 * (1 - e) * math.abs(sin(left))), left, 1
end

function Show.Step(s, _, now)
	local g = s.Groups
	local hand = nil
	for no, d in pairs(s.Dice) do
		local t = now - d.T0
		local at, left, grow, turned
		if d.L then
			turned, grow = BigDie.Pose(s, d, now)
			at = turned.Position
			if d.Gone and not d.Kick then -- it crouches before it goes off
				at -= UP * 0.5 * sin(math.min((now - d.Gone) / 0.2, 1) * PI)
			end
			if d.Push and now - d.Push < 0.32 then hand = d end
		else at, left, grow = place(d, t) end
		d.At = at
		local size = grow
		if d.Kick then -- it jumps with every explosion; a 1 sinks its head
			local u = (now - d.Kick) / 0.16
			if u < 1 and d.Top > 1 then at += UP * (d.L and 1.8 or 1.1) * sin(u * PI) end
		end
		if d.Ends and now > d.Ends then
			size = 1 - (now - d.Ends) / 0.22
		end
		if size <= 0 or t > (d.L and 9 or d.Air + d.Tumble + 4) then
			s:Dust(at, 5, look(s).Skin, 1.8)
			s:Free(d.A)
			s.Dice[no] = nil
		else
			d.A.Size = d.Full * size
			d.A.CF = turned and turned.Rotation + at or CFrame.new(at) * CFrame.fromAxisAngle(d.Axis, -left) * d.Rest
		end
	end
	if not s.Mine then BigDie.Hand(s, hand, hand and hand.Side, now, hand and hand.Push) end -- (the pilot's own screen moves it itself)
	-- between throws the cup swings and its die can't sit still
	if not s.Plays.Rattle and not s.Plays.Throw then g.Cup.CF = ANG(rad(4) * sin(now * 1.9), 0, rad(2.5) * sin(now * 1.3)) end
	if not s.Plays.Rattle and not s.Plays.Next and g.Die.Size > 0 then
		local hop = math.max(sin(now * 2.6), 0)
		g.Die.CF = CFrame.new(0, 0.28 * s.Scale * hop, 0) * ANG(0, 0.25 * sin(now * 1.3), rad(6) * sin(now * 2.6))
	end
end

function Show.Cleanup(s)
	for _, d in pairs(s.Dice) do s:Free(d.A) end
	s.Dice = {}
	BigDie.Hand(s)
	BigDie.Card(s)
end

return Show
