-- Banana Monkey: swings its arm and lets a banana fly; every third one it eats first, cheeks bouncing, and throws the peel over
-- its shoulder. A peel lies where it splatted; who steps on it shoots off, crashes into the next one, and the peel flies up.
-- Piloted (Act.Pilot) it jumps onto a banana and surfs from one to the next (s.Surf: where the monkey is), monsters flying out of its way.
-- From the act (Services.Acts.BananaMonkey): Leap(seconds, where), Dot(where, seconds), Slide(how many, corners, seconds, does it run out), Hits(monsters),
--   Home(seconds it sits there, seconds of the jump, how many, wall); Toss(peel, seconds until it leaves the hand, seconds in the air, where, ate it first);
--   Slip(peel, monster, where it slides to, seconds); Gone(peel).
local ActPath = require(game:GetService("ReplicatedStorage").Shared.Util.ActPath)
local ANG, rad, sin = CFrame.Angles, math.rad, math.sin
local UP = Vector3.yAxis
local BANANA, PULP, TIP = Color3.fromHex("ffd83d"), Color3.fromHex("fff0b8"), Color3.fromHex("7a5a1e")
local STAR, DUST = Color3.fromHex("ffe36b"), Color3.fromHex("d9cba6")

local Show = { On = {}, Props = {} }

function Show.Props.Banana(k) -- 1 in radius
	k:Box(nil, "Mid", 0, 0, 0, 0.62, 1, 0.62, BANANA)
	k:Box(nil, "Top", 0.22, 0.7, 0, 0.52, 0.8, 0.54, BANANA, { rz = -30 })
	k:Box(nil, "Low", 0.22, -0.7, 0, 0.52, 0.8, 0.54, BANANA, { rz = 30 })
	k:Box(nil, "Tip", 0.48, 1.12, 0, 0.28, 0.3, 0.3, TIP, { rz = -30 })
	k:Box(nil, "Tip", 0.45, -1.08, 0, 0.24, 0.2, 0.26, TIP, { rz = 30 })
end

-- four flaps and the stub, 1 in radius
local function peel(k, y: number)
	for i = 0, 3 do
		local a = i * 90 + 20
		local x, z = math.sin(rad(a)), math.cos(rad(a))
		k:Box(nil, "Flap", x * 0.62, y, z * 0.62, 0.52, 0.16, 1, BANANA, { ry = a, rx = 12 })
		k:Box(nil, "In", x * 0.55, y + 0.1, z * 0.55, 0.34, 0.12, 0.8, PULP, { ry = a, rx = 12 })
	end
	k:Box(nil, "Stub", 0, y + 0.32, 0, 0.42, 0.6, 0.42, BANANA, { rz = 8 })
	k:Box(nil, "Tip", 0.06, y + 0.7, 0, 0.24, 0.24, 0.24, TIP, { rz = 8 })
end
function Show.Props.Peel(k) peel(k, 0) end -- in the air
function Show.Props.Lying(k) peel(k, -0.82) end -- flat on the ground

local function lie(s, no, at)
	s.Peels = s.Peels or {}
	s.Peels[no] = s:Throw("Lying", { at + UP, at, at }, { 0, 0.01, s.A.Lie }, { 0, 0, 0 }, {
		Radius = 1, Studs = 1.35, Turn = CFrame.Angles(0, math.random() * 6.28, 0),
		OnEnd = function() s.Peels[no] = nil end,
	})
	s:Hop(s.Peels[no], 1.1, 0.25)
end

function Show.On.Toss(s, no, wait, air, at, ate)
	local g = s.Groups
	if ate then
		s:Play("Eat", wait, function(k)
			-- the hand goes to the mouth, the banana gets shorter with every bite
			local u = math.min(k * 4, 1)
			g.ArmR.CF = ANG(rad(-38) * u, 0, rad(-28) * u)
			g.Banana.Size = math.max(1 - math.floor(k * 4) * 0.27, 0.2)
			g.Face.CF = CFrame.new(0, 0.12 * s.Scale * sin(k * 38), 0) * ANG(rad(-8) + rad(9) * sin(k * 38), 0, 0)
			local bite = math.floor(k * 3.99)
			if bite ~= s.Bite then
				s.Bite = bite
				s:Sound("MonkeyMunch")
				s:Burst(s:Point("Face", -0.25, 3.3, -1.1), { PULP }, 2, { Speed = 6, Size = 0.25, Life = 0.4 })
			end
		end, function() s.Bite = nil end)
	end
	s:Later(wait - 0.12, function()
		s:Play("Swing", 0.5, function(k)
			-- back a little, then right over and round
			local u = k < 0.2 and -k / 0.2 * 0.3 or k < 0.45 and -0.3 + (k - 0.2) / 0.25 * 1.3 or 1 - ((k - 0.45) / 0.55) ^ 2
			g.ArmR.CF = ANG(rad(-120) * u, 0, 0)
			g.Monkey.CF = CFrame.new(0, 0.3 * s.Scale * sin(k * math.pi), 0) * ANG(rad(-14) * u, 0, 0)
			g.Face.CF = CFrame.identity
			if k >= 0.24 then g.Banana.Size = math.clamp((k - 0.6) / 0.4, 0, 1) end
		end, function()
			g.Banana.Size = 1
		end)
	end)
	s:Later(wait, function()
		s:Sound("MonkeyThrow")
		local from = s:Point(nil, -1, 4.6, -1.2)
		s:Throw(ate and "Peel" or "Banana", { from, at }, { 0, air }, { 0, 2 + (at - from).Magnitude * 0.1 }, {
			Radius = 1, Studs = ate and 1.1 or 1,
			OnEnd = function(p)
				s:Sound("BananaSplat", p)
				s:Burst(p + UP * 0.5, { PULP, BANANA }, ate and 4 or 8, { Speed = 9, Size = 0.45, Up = 3, Life = 0.6, Ground = p.Y })
				s:Dust(p, 3, PULP, 1.1)
				lie(s, no, p)
			end,
		})
	end)
end

function Show.On.Slip(s, no, monster, to, seconds)
	local peel = s.Peels and s.Peels[no]
	local at = peel and peel.Ground or to
	s:End(peel)
	s:Sound("BananaSlip", at)
	-- the peel shoots up behind it
	local away = Vector3.new(at.X - to.X, 0, at.Z - to.Z)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.zAxis
	s:Throw("Peel", { at + UP * 0.5, at + away * 4 }, { 0, 0.8 }, { 0, 6 }, { Radius = 1, Studs = 1.1, OnEnd = function(p) s:Dust(p, 2, PULP, 0.8) end })
	s:Dust(at, 4, DUST, 1.1)
	s:Later(math.max(seconds, 0.12), function()
		s:Sound("BananaCrash", to)
		s:Dust(to, 6, DUST, 1.5)
		s:Burst(to + UP * 1.6, { STAR }, 5, { Speed = 9, Size = 0.4, Up = 4, Life = 0.7, Ground = to.Y })
	end)
end

---------------------------------------------------------------- the monkey surfs
-- its board: half a banana as long as it is tall, along Z, its ends up; 1 stud thick
function Show.Props.Board(k)
	k:Box(nil, "Deck", 0, 0, 0, 1.7, 0.4, 3, PULP)
	k:Box(nil, "Skin", 0, -0.22, 0, 2, 0.4, 3.1, BANANA)
	for i = -1, 1, 2 do
		k:Box(nil, "Skin", 0, 0.02, i * 2.1, 1.8, 0.42, 1.5, BANANA, { rx = i * -18 })
		k:Box(nil, "Skin", 0, 0.42, i * 3.15, 1.3, 0.42, 1, BANANA, { rx = i * -34 })
		k:Box(nil, "Tip", 0, 0.8, i * 3.7, 0.6, 0.5, 0.5, TIP, { rx = i * -34 })
	end
end

local BIG = 1.6 -- how much bigger it is out there: you look at it from far away

-- where it is now, and how it lies there; nil: at home
local function surf(s, now)
	local S = s.Surf
	if not S then return nil end
	local k = math.clamp((now - S.T0) / S.Secs, 0, 1)
	local at, dir, high = S.To, S.Dir, 0
	if S.Kind == "Leap" or S.Kind == "Home" then
		at = S.From:Lerp(S.To, k)
		high = 4 * k * (1 - k) * S.High
	elseif S.Way then
		at, dir = ActPath.At(S.Way, S.Far * (S.Out and k * (2 - k) or k))
		S.Dir = dir
	end
	local off = S.Off * math.exp(-10 * (now - S.T0))
	return at + off + UP * high, S.Dir, k
end

-- from where it is shown to something new, without a jump
local function change(s, new)
	local now = os.clock()
	local at, dir = surf(s, now)
	new.T0, new.Dir = now, new.Dir or dir or -Vector3.zAxis
	new.Off = Vector3.zero
	local last = s.Surf
	s.Surf = new
	if at then
		if new.From then
			new.From = at
		else
			new.Off = at - surf(s, now)
			if new.Off.Magnitude > 14 then new.Off = Vector3.zero end
		end
	end
	new.Lean = last and last.Lean or 0
end

local function flat(d: Vector3): Vector3
	d = Vector3.new(d.X, 0, d.Z)
	return d.Magnitude > 0.1 and d.Unit or -Vector3.zAxis
end

-- the banana that lies there: k = keep it that long
local function dot(s, at: Vector3, air: number, from: Vector3)
	s.Dots = s.Dots or {}
	local d = { At = at }
	d.Throw = s:Throw("Banana", { from, at }, { 0, air }, { 0, 1.5 }, { Radius = 1, Studs = 1.2, OnEnd = function(p)
		if d.Gone then return end
		s:Sound("BananaSplat", p, { Volume = 0.6 })
		s:Dust(p, 2, PULP, 0.9)
		d.Throw = s:Throw("Lying", { p + UP, p, p }, { 0, 0.01, 4 }, { 0, 0, 0 }, { Radius = 1, Studs = 1.7 })
		s:Hop(d.Throw, 1.1, 0.25)
	end })
	table.insert(s.Dots, d)
end

local function eaten(s, at: Vector3?)
	for i = #(s.Dots or {}), 1, -1 do
		local d = s.Dots[i]
		if not at or (d.At - at).Magnitude < 2.5 then
			table.remove(s.Dots, i)
			d.Gone = true
			s:End(d.Throw)
		end
	end
end

function Show.On.Leap(s, air, at)
	s.Hidden = nil
	local from = s:Home("Monkey").Position
	change(s, { Kind = "Leap", From = from, To = at, Secs = air, High = 6, Dir = flat(at - from) })
	s:Sound("MonkeyThrow", nil, { Speed = 0.8 })
	s:Dust(from, 4, DUST, 1.2)
	s.Board = s.Board or s:Actor("Board", BIG)
	dot(s, at, air * 0.6, from + UP * 2)
	s:Later(air, function()
		eaten(s, at)
		s:Sound("BananaSlip", at)
		s:Sound("BananaSplat", at)
		s:Ring(at, s.A.Pilot.Splat, 0.3, STAR, 1)
		s:Burst(at + UP, { PULP, BANANA }, 8, { Speed = 12, Size = 0.5, Up = 6, Life = 0.6, Ground = at.Y })
		s:Dust(at, 5, DUST, 1.4)
	end)
end

function Show.On.Dot(s, at, air)
	local from = surf(s, os.clock()) or s:Point(nil, -1, 4.6, -1.2)
	s:Sound("MonkeyThrow", from, { Volume = 0.7, Speed = 1.25 })
	dot(s, at, air, from + UP * 3)
end

function Show.On.Slide(s, n, way, secs, out)
	secs = math.max(secs, 0.05)
	local to = way[#way]
	change(s, { Way = way, Far = ActPath.Length(way), Secs = secs, Out = out, Dir = flat(to - way[1]) })
	if out then return end
	s.Surf.Push = os.clock()
	s:Sound("BananaSlip", way[1], { Volume = 0.8, Speed = 0.95 + 0.07 * math.min(n, 8) })
	s:Burst(way[1] + UP * 0.6, { BANANA, PULP }, 5, { Speed = 11, Size = 0.4, Up = 6, Life = 0.5, Ground = way[1].Y })
	s:Later(secs, function() eaten(s, to) end)
end

function Show.On.Hits(s, monsters)
	local at
	for i, m in ipairs(monsters) do
		local p = m and m.Parent and m.PrimaryPart and m.PrimaryPart.Position
		if p and i <= 4 then
			at = p
			s:Burst(p + UP, { STAR, BANANA }, 3, { Speed = 12, Size = 0.4, Up = 6, Life = 0.5 })
		end
	end
	if at then s:Sound("BananaCrash", at, { Volume = 0.75, Speed = 1.15 }) end
end

function Show.On.Home(s, sits, secs, _, wall)
	local at = surf(s, os.clock())
	eaten(s)
	if not at then return end
	if wall then
		s:Sound("BananaCrash", at)
		s:Dust(at + UP * 2, 6, DUST, 1.5)
	end
	change(s, { Kind = "Sits", To = at, Secs = sits })
	s:Later(sits, function()
		if not s.Surf or s.Surf.Kind ~= "Sits" then return end
		local to = s:Home("Monkey").Position
		change(s, { Kind = "Home", From = at, To = to, Secs = secs, High = 7, Dir = flat(to - at) })
		s:Later(secs, function()
			if s.Surf and s.Surf.Kind == "Home" then
				s.Surf = nil
				s:Free(s.Board)
				s.Board = nil
				s:Beam("Wake")
				s:Put("Monkey", nil)
				for _, name in ipairs({ "Monkey", "Face", "ArmR", "ArmL", "Tail" }) do s.Groups[name].Size = 1 end
				s:Dust(to, 3, DUST, 1)
			end
		end)
	end)
end

-- a limb of it, as big as the rest and still where it belongs
local function limb(group, size: number, pose: CFrame)
	local rel = group.Rel
	group.Size = size
	group.CF = CFrame.new(rel:VectorToObjectSpace(rel.Position * (size - 1))) * pose
end

local function ride(s, now)
	local g, S = s.Groups, s.Surf
	local at, dir, k = surf(s, now)
	local size = S.Kind == "Home" and BIG + (1 - BIG) * k or S.Kind == "Leap" and 1 + (BIG - 1) * k or BIG
	local up, turn, pose = 0.9 * s.Scale * size, 0, CFrame.identity
	local wild = S.Out and k * k or 0
	local lean = rad(7) * sin(now * 7) + rad(28) * wild * sin(now * 17)
	if S.Kind == "Leap" then
		turn = k
		pose = ANG(-rad(360) * k * k * (3 - 2 * k), 0, 0)
	elseif S.Kind == "Home" then
		pose = ANG(rad(360) * k, 0, 0)
	elseif S.Kind == "Sits" then -- dizzy
		up = 0.3 * s.Scale
		pose = ANG(0, now * 5, 0) * ANG(rad(8) * sin(now * 13), 0, rad(8) * sin(now * 11))
	else -- sideways on its board, knees and arms out
		local push = S.Push and math.max(0, 1 - (now - S.Push) / 0.25) or 0
		turn = 1
		up += 0.5 * s.Scale * push
		pose = ANG(0, 0, rad(-14) - rad(22) * push) * ANG(lean, 0, 0)
		if now >= (s.Splash or 0) then
			s.Splash = now + 0.05
			s:Dust(at - dir * 3, 1, S.Out and DUST or PULP, 1.2)
		end
	end
	g.Monkey.Size = size
	local face = CFrame.lookAt(Vector3.zero, dir)
	s:Put("Monkey", face * ANG(0, rad(-72) * turn, 0) * pose + at + UP * up)
	if s.Board then
		local flip = S.Kind == "Sits" and rad(170) or 0
		s.Board.Size = S.Kind == "Home" and 1 - k or 1
		s.Board.CF = face * ANG(S.Way and rad(6) or 0, 0, lean + flip) + (S.Kind == "Home" and S.From or at) + UP * (0.5 + (S.Kind == "Sits" and 0.5 or 0)) * s.Scale
	end
	if S.Way then
		s:Beam("Wake", at + UP * 0.3 - dir * 1.5, at + UP * 0.3 - dir * 11, 3.4, 0.4, BANANA, S.Out and 0.6 or 0.25)
	else
		s:Beam("Wake")
	end
	limb(g.ArmR, size, ANG(rad(10) * sin(now * 9), 0, rad(-62 + 14 * sin(now * 15)) * turn))
	limb(g.ArmL, size, ANG(rad(-20) * turn, 0, rad(98 + 14 * sin(now * 14)) * turn))
	limb(g.Face, size, ANG(0, rad(55) * turn, 0))
	limb(g.Tail, size, ANG(0, rad(16) * sin(now * 9), 0))
	g.Banana.Size = 0
end

function Show.On.Gone(s, no)
	s:End(s.Peels and s.Peels[no])
end

-- it is gone: so are its peels
function Show.Cleanup(s)
	for _, w in pairs(s.Peels or {}) do s:End(w) end
	eaten(s)
	s:Beam("Wake")
end

function Show.Step(s, _, now)
	local g = s.Groups
	g.Palm.CF = ANG(rad(3) * sin(now * 1.3), 0, rad(4) * sin(now * 1.7))
	g.Tail.CF = ANG(0, rad(16) * sin(now * 2.3), rad(8) * sin(now * 3.1))
	if s.Surf then return ride(s, now) end
	if s.Plays.Eat or s.Plays.Swing then return end
	g.Banana.Size = 1
	-- bopping to a tune only it hears
	g.Monkey.CF = ANG(0, 0, rad(5) * sin(now * 4.2))
	g.Face.CF = CFrame.new(0, 0.1 * s.Scale * math.abs(sin(now * 4.2)), 0) * ANG(0, 0, rad(-9) * sin(now * 4.2))
	g.ArmR.CF = ANG(rad(-10) * math.abs(sin(now * 4.2)), 0, 0)
	g.ArmL.CF = ANG(rad(12) * math.abs(sin(now * 4.2)), 0, 0)
end

return Show
