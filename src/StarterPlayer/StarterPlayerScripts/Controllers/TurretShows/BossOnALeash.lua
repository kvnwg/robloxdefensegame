-- Boss on a Leash: the last boss you beat, its real model, sits like a dog on the roof of its doghouse and wags. SIC! It leaps down and
-- gallops through the crowd (one that walks on two legs runs on all fours) until the chain is out: CLANG, the doghouse is jerked along, the
-- boss turns head over heels and lands on its back. Up again, and round it runs at the end of the chain, which mows through all of them.
-- Every third time it remembers what it was: it grows, and grows, and grows, its name drops into the picture on a bone, a roar, the slam;
-- then the air goes out of it, and it trots home for its bowl.
-- From the act (Services.Acts.BossOnALeash): Sic, Clang, Round, Home, Big, Roar, Slam, Shake; state Boss (listed there).
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local hex = Color3.fromHex
local PilotMoves = require(game:GetService("ReplicatedStorage").Shared.Util.PilotMoves)
local UP, PI = Vector3.yAxis, math.pi
local GOLD, STEEL, WHITE, HOT = hex("f0b545"), hex("8c96ab"), hex("ffffff"), hex("ffd65c")
local TAUT = hex("ffb52e")
local DUST, EARTH, BLUE, COLLAR = hex("e6d7b4"), hex("8a6a45"), hex("5f86ff"), hex("3f63d9")
local OUT = 1.5       -- how big it is out there (1 on its roof)
local STRIDE = 15     -- studs a stride
local LINK = 3        -- studs a link of the chain
local BALL = 4.6      -- studs its ball is wide
local RED, CREAM = hex("ff4438"), hex("fff4dc")
local BACK = 0.5      -- seconds it runs home, and
local UPON = 0.32     -- it is in the air up to its roof

local Show = { On = {}, OnSet = {}, Props = {}, Wide = 110 }

function Show.Props.Collar(k) -- (for a neck 1 stud round its middle)
	k:Round(8, 1.06, function(i, a, x, z)
		local turn = math.deg(math.atan2(x, z))
		k:Box(nil, "Band", x, 0, z, 0.92, 0.36, 0.2, COLLAR, { ry = turn })
		if i % 2 == 0 then k:Box(nil, "Stud", x * 1.12, 0, z * 1.12, 0.24, 0.24, 0.3, GOLD, { ry = turn, rz = 45 }) end
	end, 22.5)
	k:Disc(nil, "Tag", 0, -0.34, -1.2, 0.5, 0.14, GOLD, { axis = "Z" })
end

function Show.Props.Ball(k) -- (1 stud wide)
	k:Ball(nil, "Ball", 0, 0, 0, 1, RED)
	k:Disc(nil, "Band", 0, 0, 0, 1.03, 0.2, CREAM, { axis = "X" })
	k:Disc(nil, "Dot", 0, 0, 0, 0.4, 1.04, BLUE, { axis = "X" })
end

local function ease(k) return k * k * (3 - 2 * k) end
local function pop(k) k = math.min(k, 1) - 1 return 1 + 2.7 * k * k * k + 1.7 * k * k end
local function flat(v) return V3(v.X, 0, v.Z) end
local function dirOf(deg) return V3(sin(rad(deg)), 0, cos(rad(deg))) end
local function facing(at, d) return CFrame.lookAt(at, at + d) end

-- its place on the cushion
local function seat(s): CFrame
	local at = s:Point("Head", 0, 3.86, 0.3)
	local d = flat(s.Groups.Head.World.LookVector)
	return facing(at, d.Magnitude > 0.1 and d.Unit or V3(0, 0, -1))
end

local function setPet(s)
	local id = s.State.Boss
	if s.P or not id then return end
	s.P = s:Pet(id)
	if not s.P then return end
	s.Collar = s:Actor("Collar", 1 / s.Scale)
	s.Groups.Eyes.Size = 0
end

function Show.Setup(s)
	s.Do = { Kind = "Home", T0 = s.At - 9 }
	setPet(s)
end

-- another boss fell: this one goes, and there sits the new one
function Show.OnSet.Boss(s)
	if s.P then
		s:FreePet(s.P)
		s:Free(s.Collar)
		s.P, s.Collar = nil, nil
		s.Groups.Eyes.Size = 1
		local at = seat(s).Position + UP * 4
		s:Dust(at, 8, WHITE, 3.5)
		s:Burst(at, { GOLD, BLUE, WHITE }, 12, { Speed = 20, Up = 1.4, Size = 0.6, Life = 0.7 })
		s:Sound("PetNew", at)
	end
	setPet(s)
end

---------------------------------------------------------------- what it does
local function go(s, kind: string, o)
	o.Kind, o.T0 = kind, s.At
	if s.Dog and kind ~= "Free" then return o end -- (somebody is it now: what it was about to do goes on without it)
	o.From = s.Where and s.Where.Position or seat(s).Position
	s.Do = o
	return o
end

function Show.On.Sic(s, stop)
	local foot = s:Floor(0, 0)
	local way = flat(stop - foot).Unit
	local start = foot + way * s.A.Lands
	local o = go(s, "Sic", { Stop = stop, Start = s:Ground(start.X, start.Z), Way = way })
	s:Sound("PetBark", s:Point("Head", 0, 5, 0))
	s:Sound("PetRattle", s:Point(nil, -1.42, 1.4, -1.4))
	s:Later(s.A.Go, function()
		s:Dust(o.Start + UP, 5, DUST, 3)
		s:Ring(o.Start, 9, 0.3, DUST, 1.4)
	end)
end

function Show.On.Clang(s)
	local o = s.Do
	if o.Kind ~= "Sic" then return end
	s.Clang = s.At
	local at = o.Stop
	s:Sound("PetClang", at)
	s:Shake(0.55, 0.25, at)
	s:Spark(s.Neck or at + UP * 5, 10, HOT, 3)
	s:Burst(s.Neck or at + UP * 5, { HOT, WHITE }, 8, { Speed = 26, Up = 1, Size = 0.45, Life = 0.5 })
	s:Dust(s:Point(nil, 0, 1, -1.8), 4, DUST, 2.4)
	s:Later(s.A.Yank * 0.72, function()
		s:Sound("PetThud", at)
		s:Shake(0.7, 0.3, at)
		s:Ring(at, s.A.Flop, 0.35, DUST, 2.4)
		s:Ring(at, s.A.Flop * 0.6, 0.4, WHITE, 1.4)
		s:Dust(at + UP, 8, DUST, 4)
		s:Burst(at + UP, { EARTH, hex("6fb552") }, 12, { Speed = 24, Up = 1.8, Size = 0.9, Life = 0.9, Ground = at.Y })
	end)
end

function Show.On.Round(s, a0, a1, a2)
	local o = go(s, "Round", { A = { a0, a1, a2 }, Foot = s:Floor(0, 0) })
	local A = s.A
	s:Sound("PetWhoosh", o.From)
	s:Later(A.TurnFor[1], function() s:Sound("PetSweep", s.Where and s.Where.Position or o.From) end)
end

-- as big as it was in its wave, and a bit (it is the end of somebody's wave now)
local function trueSize(p): number
	if not p then return 2.5 end
	return p:SizeFor(math.min(math.clamp(p.Real * 1.25, 22, 28), 40 * p.Extent.Y / p.Extent.X))
end

function Show.On.Big(s, at, wait)
	local A = s.A
	local foot = s:Floor(0, 0)
	local way = flat(at - foot).Unit
	local start = foot + way * A.Lands
	local o = go(s, "Big", { At = at, Start = s:Ground(start.X, start.Z), Way = way, Wait = wait, Size = trueSize(s.P) })
	s:Sound("PetBark", o.From, { Speed = 0.8 })
	s:Later(A.Go + A.BigRun, function()
		s:Lens(3 * A.Pump + A.Roar + 0.75, { Grey = -0.1, Tint = hex("bdb4ff"), Contrast = 0.2, Dark = 0.05,
			Tag = { Name = string.upper(s.P and s.P.Name or "BOSS"), Sub = "GOOD BOSS", Of = at } })
	end)
	for i = 1, 3 do
		s:Later(A.Go + A.BigRun + (i - 1) * A.Pump, function()
			s:Sound("PetGrow", at, { Speed = 1.25 - 0.2 * i })
			s:Shake(0.25 + 0.12 * i, 0.2, at)
			s:Ring(at, 9 + 4 * i, 0.3, i == 3 and HOT or DUST, 1.6)
			s:Dust(at + UP, 4, DUST, 3 + i)
		end)
	end
end

function Show.On.Roar(s)
	local at = s.Do.At
	if not at then return end
	s:Sound("PetRoar", at + UP * 14)
	s:Shake(0.6, s.A.Roar, at)
	for i = 0, 2 do s:Later(0.1 * i, function() s:Ring(at, 34 + 8 * i, 0.4, i == 1 and GOLD or WHITE, 1.2) end) end
end

-- the ground jumps, ring by ring
local function quake(s, at, rings)
	s:Sound("PetSlam", at)
	s:Shake(1, 0.5, at)
	for i, r in ipairs(rings) do
		s:Later(s.A.RingFor * (i - 1), function()
			s:Ring(at, r, 0.32, ({ WHITE, HOT, GOLD })[i], 3.6 - 0.6 * i)
			-- the ground jumps, ring by ring
			for n = 0, 5 do
				local a = n * PI / 3 + i * 0.5
				local p = at + V3(sin(a), 0, cos(a)) * r * 0.8
				s:Burst(p + UP, { EARTH, hex("6fb552"), HOT }, 5, { Speed = 17, Up = 2.4, Size = 1, Life = 0.8, Ground = at.Y })
			end
		end)
	end
	for i = 1, 8 do
		local a = i * PI / 4
		s:Dust(at + V3(sin(a) * 13, 1.5, cos(a) * 13), 1, DUST, 5.5)
	end
	s:Burst(at + UP, { EARTH, hex("6fb552") }, 10, { Speed = 30, Up = 2.6, Size = 2, Life = 1, Ground = at.Y })
end

function Show.On.Slam(s, at)
	if not s.Dog then s.Do.Slam = s.At end
	quake(s, at, s.A.Slam)
	s:Later(0.4, function() s:Sound("PetShrink", at) end)
end

function Show.On.Home(s) go(s, "Back", {}) end

---------------------------------------------------------------- somebody is it
-- s.Dog = { X, Z, VX, VZ, At, Yaw, Far (studs run), Size, Row (catches), Own (this client moves it: TurretPilots.BossOnALeash), Out = { From, T0, D },
--   Ball = { From, To, T0, D }, Jump = { T0, D, High }, Big = { T0, Size, Slam }, Lost = { T0, At }, A = its ball }
local function drop(s)
	local D = s.Dog
	if not D then return end
	s:Free(D.A)
	s:Spot("Land")
	s:Spot("Shade")
	s.Dog = nil
end

-- down from its roof to `at`, or home (nil)
function Show.Out(s, at, secs, own)
	if not at then
		if not s.Dog then return end
		drop(s)
		go(s, "Back", {})
		return
	end
	drop(s)
	local from = s.Where and s.Where.Position or seat(s).Position
	local d = flat(at - from)
	s.Dog = { X = at.X, Z = at.Z, VX = 0, VZ = 0, At = at, Yaw = d.Magnitude > 0.5 and math.atan2(-d.X, -d.Z) or 0, Far = 0, Size = OUT, Row = 0, Own = own, Rest = 0,
		Out = { From = from, T0 = s.At, D = math.max(secs or 0, 0.01) }, A = s:Actor("Ball", BALL / s.Scale) }
	go(s, "Free", {})
	s:Sound("PetBark", from)
	s:Sound("PetRattle", s:Point(nil, -1.42, 1.4, -1.4))
	local D = s.Dog
	s:Later(D.Out.D, function()
		if s.Dog ~= D then return end
		s:Sound("PetThud", at, { Volume = 0.5 })
		s:Dust(at + UP, 6, DUST, 3)
		s:Ring(at, 10, 0.3, DUST, 1.6)
		s:Shake(0.4, 0.2, at)
	end)
end
function Show.On.Out(s, at, secs) Show.Out(s, at, secs) end

function Show.On.Throw(s, to, secs)
	local D = s.Dog
	if not D then return end
	D.Ball, D.Lost, D.Toss = { From = D.Mouth or D.At + UP * 8, To = to, T0 = s.At, D = secs }, nil, s.At
	s:Sound("PetWhoosh", D.At, { Speed = 1.3 })
end

-- it jumps for the ball: it has it after `up` seconds, and is down again after `d`
local function jump(s, high, up, d)
	local D = s.Dog
	D.Jump = { T0 = s.At, Up = up, D = d, High = high }
	s:Sound("PetWhoosh", D.At)
	s:Dust(D.At + UP, 3, DUST, 2.4)
end

function Show.On.Catch(s, at, kind)
	local D, P = s.Dog, s.A.Pilot
	if not D then return end
	D.Ball, D.Lost = nil, nil
	s:Sound("TubSqueak", D.Mouth or at, { Speed = 1.5 })
	s:Spark(D.Mouth or at + UP * 9, 5, HOT, 2)
	if kind < P.Row then
		if not D.Jump then jump(s, 5, 0.02, P.Bound) end
		D.Row = math.max(D.Row, kind)
		return
	end
	-- up it goes, as big as it ever was
	local W = P.True.Wait
	D.Row = 0
	D.Jump = { T0 = s.At - 0.06, Up = W * 0.45, D = W + 0.06, High = 24 }
	D.Big = { T0 = s.At, Size = trueSize(s.P) }
	s:Sound("PetGrow", at, { Speed = 0.8 })
	s:Sound("PetRoar", at + UP * 14)
	s:Shake(0.5, W, at)
	s:Ring(at, 14, 0.3, HOT, 2)
	s:Lens(W + P.True.After + 0.5, { Grey = -0.1, Tint = hex("bdb4ff"), Contrast = 0.2, Dark = 0.05,
		Tag = { Name = string.upper(s.P and s.P.Name or "BOSS"), Sub = "GOOD BOSS", Of = at } })
end

function Show.On.Thump(s, at, kind, n)
	local D, P = s.Dog, s.A.Pilot
	if kind >= P.Row then
		if D and D.Big then D.Big.Slam = s.At end
		quake(s, at, P.True.Rings)
		return
	end
	local r = P.Slam[kind + 1]
	s:Sound("PetThud", at, { Speed = 1.15 - 0.15 * kind })
	s:Shake(0.35 + 0.2 * kind, 0.25, at)
	s:Ring(at, r, 0.32, n > 0 and HOT or DUST, 2.4)
	s:Ring(at, r * 0.6, 0.38, WHITE, 1.4)
	s:Dust(at + UP, 5 + 2 * kind, DUST, 3.5)
	s:Burst(at + UP, { EARTH, hex("6fb552"), HOT }, 7 + 4 * kind, { Speed = 22 + 3 * kind, Up = 1.9, Size = 0.9, Life = 0.8, Ground = at.Y })
end

function Show.On.Miss(s, at)
	local D = s.Dog
	if not D then return end
	D.Ball, D.Lost = nil, { T0 = s.At, At = at }
	s:Sound("TubSqueak", at, { Speed = 0.9 })
	s:Ring(at, 6, 0.3, CREAM, 1.2)
	s:Dust(at + UP, 2, DUST, 2)
	s:Later(0.3, function() s:Sound("TubSqueak", at, { Speed = 1.15, Volume = 0.4 }) end)
end

-- where its ball is: in its mouth, in the air, or hopping home
local function ball(s, p, head, now)
	local D, P, a = s.Dog, s.A.Pilot, s.Dog.A
	local look = flat(s.Where.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or V3(0, 0, -1)
	local g = p.Girth
	D.Mouth = head.Position + look * (g * (p.Belly and 1.05 or 1.5) + BALL * 0.45) + UP * (p.Belly and g * 0.6 or g * 0.35)
	if not a then return end
	local B, L = D.Ball, D.Lost
	local at, turn = D.Mouth, 0
	if B then
		local k = (now - B.T0) / B.D
		local top = B.To + UP * (9 + 2 * D.Row)
		local long = flat(B.To - B.From).Magnitude
		at = B.From:Lerp(top, math.min(k, 1)) + UP * (4 * (8 + 0.12 * long) * k * (1 - k)) -- (never out of its pilot's picture)
		if k > 1 then at = V3(top.X, math.max(at.Y, B.To.Y + BALL / 2), top.Z) end
		turn = now * 13
		-- the ring closes on where it comes down: gold once it will be there
		local r = P.Catch + 7 * math.max(1 - k, 0)
		local there = flat(D.At - B.To).Magnitude <= P.Catch
		s:Spot("Land", B.To, r, there and HOT or WHITE, 0.1, r - 1.1)
		s:Spot("Shade", B.To, 1.4 + 1.6 * math.clamp(k, 0, 1), RED, 0.25)
		if not D.Jump and now >= B.T0 + B.D - 0.17 and there then jump(s, 7, 0.17, 0.17 + P.Bound) end
	else
		s:Spot("Land")
		s:Spot("Shade")
		if L then
			-- two small hops, and one right back into its mouth
			local t = (now - L.T0) / P.Back
			if t >= 1 then D.Lost = nil
			elseif t < 0.4 then at = L.At + UP * (BALL / 2 + 5 * math.abs(sin(t / 0.4 * PI)))
			else
				local k = (t - 0.4) / 0.6
				at = (L.At + UP * BALL / 2):Lerp(D.Mouth, k) + UP * 9 * 4 * k * (1 - k)
			end
			turn = now * 9
		end
	end
	a.CF, a.Size = facing(at, look) * ANG(-turn, 0, 0), BALL * (1 + 0.1 * (p.Size - OUT))
end


-- the dust out of its fur, as a wet dog does it
function Show.On.Shake(s)
	if s.Do.Kind ~= "Home" then return end
	s.Shook = s.At
	local at = seat(s).Position + UP * 4
	s:Sound("PetShake", at)
	for i = 0, 3 do
		s:Later(0.14 * i, function()
			s:Dust(at, 2, DUST, 2.4)
			s:Burst(at, { EARTH, DUST, hex("6fb552") }, 6, { Speed = 22, Up = 1.2, Size = 0.5, Life = 0.6 })
		end)
	end
end

---------------------------------------------------------------- where it is
-- a gallop: how far it has come -> strides, a bound up and down, nose up and down
local function bound(p, far: number): CFrame
	p.Run, p.Go = far / STRIDE, 1
	local a = 2 * PI * p.Run
	return CF(0, 1.5 * math.abs(sin(a / 2)), 0) * ANG(rad(9) * cos(a / 2 + 0.6), 0, 0)
end

-- turned head over heels by a degrees, about its own middle
local function roll(p, deg: number): CFrame
	local h = (p.Tall or 8) * 0.45
	return CF(0, h, 0) * ANG(rad(deg), 0, 0) * CF(0, -h, 0)
end

local POSE = {}

function POSE.Home(s, p, o, t)
	-- it lands, and the cushion gives
	p.Size, p.Go, p.Limp, p.Paws = 1, 0, 0, 0
	p.Sit = math.min(t / 0.25, 1)
	p.Wag = 0.35 + 0.3 * sin(t * 0.8) ^ 2
	p.Nod = 0.06 * sin(t * 11) + 0.05
	p.Turn = 0.45 * sin(t * 0.7) * math.min(t, 1)
	s.Tight = 0
	local shake = s.Shook and math.max(1 - (s.At - s.Shook) / 0.7, 0) or 0
	p.Wag = math.max(p.Wag, shake)
	return seat(s) * ANG(0, 0, rad(22) * math.min(shake * 2, 1) * sin(s.At * 46))
end

local function leap(p, from, to, d, k, high: number): CFrame
	p.Sit, p.Go, p.Run, p.Paws, p.Wag = math.max(1 - 5 * k, 0), math.min(4 * k, 1) * 0.9, 0.24, 0, 0
	return facing(from:Lerp(to, k) + UP * high * 4 * k * (1 - k), d) * ANG(rad(24 - 52 * k), 0, 0)
end

function POSE.Sic(s, p, o, t)
	local A = s.A
	p.Limp, p.Turn, p.Nod = 0, 0, 0
	s.Tight = 0
	if t < A.Go then
		local k = t / A.Go
		p.Size = 1 + (OUT - 1) * ease(k)
		return leap(p, o.From, o.Start, o.Way, k, 5)
	end
	p.Size, p.Sit = OUT, 0
	local run = (o.Stop - o.Start).Magnitude
	if t < A.Go + A.Run then
		local k = (t - A.Go) / A.Run
		local at = o.Start:Lerp(o.Stop, k)
		s.Tight = math.max(k * 5 - 4, 0)
		return facing(s:Ground(at.X, at.Z), o.Way) * bound(p, k * run)
	end
	-- the end of the chain: its feet run on without it
	s.Tight = 1
	local k = math.min((t - A.Go - A.Run) / A.Yank, 1)
	local ground = facing(o.Stop, o.Way)
	p.Go, p.Limp, p.Nod = 0, 1, 0
	if k < 0.72 then
		local f = k / 0.72
		return ground * CF(0, 9 * 4 * f * (1 - f) + 1.2 * f, -3 * sin(PI * f)) * roll(p, 176 * f)
	elseif k < 0.86 then
		return ground * CF(0, 1.2 - (k - 0.72) * 4, 0) * roll(p, 176)
	end
	local f = (k - 0.86) / 0.14
	p.Limp = 1 - f
	return ground * CF(0, 3 * 4 * f * (1 - f) + 0.6 * (1 - f), 0) * roll(p, 176 + 184 * f)
end

function POSE.Round(s, p, o, t)
	local A = s.A
	local F, a = A.TurnFor, o.A
	local first = t < F[1]
	local k = first and t / F[1] or math.min((t - F[1]) / F[2], 1)
	local from, to = first and a[1] or a[2], first and a[2] or a[3]
	local deg = from + (to - from) * k
	local side = to > from and 1 or -1
	local r = A.Chain - 1
	local d = dirOf(deg)
	local at = o.Foot + d * r
	p.Size, p.Limp, p.Sit, p.Wag = OUT, 0, 0, 0.5
	s.Tight, s.Lag, s.Deg = 1, -side * math.min(k * 5, 1) * 7, deg
	-- along the circle, leaning in; at the turn it throws itself round
	local along = V3(d.Z, 0, -d.X) * side
	local turning = first and 0 or math.max(1 - k * 7, 0)
	if turning > 0 then along = (along:Lerp(d, math.min(turning, 0.98))).Unit end
	return facing(s:Ground(at.X, at.Z), along) * ANG(0, 0, rad(16) * side) * bound(p, rad(math.abs(to - from)) * r * k)
end

function POSE.Big(s, p, o, t)
	local A = s.A
	p.Limp, p.Turn, p.Wag, s.Tight = 0, 0, 0, 0
	if t < A.Go then
		local k = t / A.Go
		p.Size = 1 + (OUT - 1) * ease(k)
		return leap(p, o.From, o.Start, o.Way, k, 5)
	end
	p.Sit = 0
	local ground = facing(o.At, o.Way)
	if t < A.Go + A.BigRun then
		local k = (t - A.Go) / A.BigRun
		local at = o.Start:Lerp(o.At, k)
		p.Size = OUT
		return facing(s:Ground(at.X, at.Z), o.Way) * bound(p, k * (o.At - o.Start).Magnitude)
	end
	local u = t - A.Go - A.BigRun
	p.Go = 0
	if u < 3 * A.Pump then
		-- bigger, bigger, BIGGER
		local i = math.floor(u / A.Pump)
		local f = pop((u - i * A.Pump) / (A.Pump * 0.75))
		p.Size = OUT + (o.Size - OUT) * (i + f) / 3
		p.Paws, p.Nod = 0.25 * f, 0.12 * f
		return ground * ANG(0, 0, rad(3) * sin(u * 40) * (1 - (u - i * A.Pump) / A.Pump))
	end
	p.Size = o.Size
	local r = t - (o.Wait - A.Roar)
	if not o.Slam then
		-- up on its hind legs
		local k = math.clamp(r / A.Roar, 0, 1)
		local f = ease(math.min(k * 1.8, 1)) - ease(math.clamp((k - 0.8) / 0.2, 0, 1)) * 1.15
		p.Paws, p.Nod = 0.25 + 1.5 * f, 0.55 * f
		return ground * CF(0, 1.5 * f, 0) * ANG(rad(24) * f, 0, rad(2) * sin(t * 50) * f)
	end
	local a = s.At - o.Slam
	p.Paws, p.Nod = math.max(0.4 - 3 * a, 0), -0.25 * math.max(1 - 3 * a, 0)
	if a < 0.4 then return ground * CF(0, -0.6 * math.max(1 - 4 * a, 0), 0) end
	-- and the air goes out of it: round and round, smaller and smaller
	local k = math.min((a - 0.4) / 0.55, 1)
	p.Size = o.Size + (OUT - o.Size) * k
	p.Go, p.Run = 0.5, a * 4
	return ground * CF(sin(k * 9) * 5 * (1 - k) * k * 4, 4 * sin(PI * k), 0) * ANG(0, rad(540) * k, rad(20) * sin(k * 20) * (1 - k))
end

-- somebody is it: where they (or the server) say
function POSE.Free(s, p, o, t)
	local D, P, dt, now = s.Dog, s.A.Pilot, s.Dt or 0, s.At
	p.Limp, p.Sit, p.Paws, p.Turn, p.Wag, s.Lag = 0, 0, 0, 0, 0.5, 0
	local L = D.Out
	if L then
		local k = math.min((now - L.T0) / L.D, 1)
		p.Size = 1 + (OUT - 1) * ease(k)
		p.Go, p.Run, p.Nod = 0.9 * math.min(4 * k, 1), 0.24, 0
		s.Tight = 0
		if k >= 1 then D.Out = nil end
		return CF(L.From:Lerp(D.At, k) + UP * 24 * k * (1 - k)) * ANG(0, D.Yaw, 0) * ANG(rad(24 - 52 * k), 0, 0)
	end
	if not D.Own then
		local to = s.State.Dog
		if typeof(to) == "Vector3" then D.VX, D.VZ = PilotMoves.Follow(D, to.X, to.Z, dt, P.Speed * 1.4, 7) end
		D.At = s:Ground(D.X, D.Z)
	end
	local fast = math.sqrt(D.VX * D.VX + D.VZ * D.VZ)
	D.Far += fast * dt
	if fast > 3 then
		local off = (math.atan2(-D.VX, -D.VZ) - D.Yaw + PI) % (2 * PI) - PI
		D.Yaw += off * (1 - math.exp(-11 * dt))
		D.Lean = (D.Lean or 0) + (math.clamp(off * 0.6, -0.35, 0.35) - (D.Lean or 0)) * (1 - math.exp(-9 * dt))
		D.Rest = 0
	else
		D.Rest += dt
		D.Lean = (D.Lean or 0) * math.exp(-9 * dt)
	end
	-- how big: every catch a good bit, and the last one all the way
	local want = P.Size[D.Row + 1] or OUT
	local B = D.Big
	if B then
		local after = B.Slam and now - B.Slam or 0
		want = B.Size
		if after > P.True.After or now - B.T0 > 2 then
			D.Big, B = nil, nil
			s:Sound("PetShrink", D.At)
			s:Dust(D.At + UP * 6, 5, WHITE, 3)
		end
	end
	D.Size += (want - D.Size) * (1 - math.exp(-(B and 12 or 8) * dt))
	p.Size = D.Size
	local cf = CF(D.At) * ANG(0, D.Yaw, 0) * ANG(0, 0, D.Lean or 0)
	local J = D.Jump
	s.Tight = math.clamp((flat(D.At - s:Floor(0, 0)).Magnitude - s.A.Chain + 9) / 5, 0, 1)
	p.Nod = D.Toss and now - D.Toss < 0.3 and 0.7 * sin((now - D.Toss) / 0.3 * PI) or 0.06
	if J then
		local k = now - J.T0
		if k >= J.D then
			D.Jump = nil
			D.Squash = now
		else
			-- up to the ball, and down on its belly
			local up = k < J.Up and sin(k / J.Up * PI / 2) or 1 - ((k - J.Up) / (J.D - J.Up)) ^ 2
			p.Go, p.Run, p.Paws, p.Nod = 0.9, 0.24, 0.5, k < J.Up and 0.45 or -0.1
			return cf * CF(0, J.High * up, 0) * ANG(rad(k < J.Up and 22 or -8), 0, 0)
		end
	end
	if fast > 2 then
		cf = cf * bound(p, D.Far)
		p.Go = math.min(fast / 26, 1)
		-- it ploughs the grass up
		if fast > 20 and now >= (s.Plough or 0) then
			s.Plough = now + 0.1
			s:Dust(D.At + UP, 1, DUST, 2.6)
			s:Burst(D.At + UP, { EARTH, hex("6fb552") }, 2, { Speed = 13, Up = 2, Size = 0.6, Life = 0.5, Ground = D.At.Y })
		end
	else
		p.Go = 0
		p.Sit = math.clamp((D.Rest - 0.5) / 0.25, 0, 1)
		p.Wag = 1
	end
	local q = D.Squash and now - D.Squash or 9
	if q < 0.25 then cf = cf * CF(0, -0.8 * (1 - q / 0.25), 0) end
	return cf
end

function POSE.Back(s, p, o, t)
	local home = seat(s)
	local d = flat(o.From - home.Position)
	local far = math.max(d.Magnitude, 1)
	local way = d / far
	local edge = home.Position + way * math.min(18, far)
	edge = s:Ground(edge.X, edge.Z)
	p.Limp, p.Paws, p.Nod, p.Wag, s.Tight = 0, 0, 0, 0.6, 0
	if t < BACK then
		local k = t / BACK
		local at = o.From:Lerp(edge, k)
		p.Size, p.Sit = OUT, 0
		return facing(s:Ground(at.X, at.Z), -way) * bound(p, k * (far - 18))
	end
	local k = math.min((t - BACK) / UPON, 1)
	p.Size = OUT + (1 - OUT) * ease(k)
	local cf = leap(p, edge, home.Position, -way, k, 6)
	p.Sit = 0
	if k >= 1 then
		go(s, "Home", {})
		s:Sound("PetHome", home.Position)
		s:Dust(home.Position, 3, DUST, 2)
		s.Landed = s.At
	end
	-- (it turns round in the air, and lands the way it always sits)
	return cf:Lerp(home, math.clamp((k - 0.55) / 0.45, 0, 1))
end

---------------------------------------------------------------- the chain
-- from its ring on the doghouse to the collar. Near: a sagging bit of chain. Far: down to the ground in front of the castle and along it,
-- so that it runs through the monsters' legs; loose it snakes behind the boss, tight it is a line that lags a little in a turn.
local function chain(s, from, to, now)
	local d = flat(to - from)
	local far = d.Magnitude
	local pts = {}
	local floor = s:Ground(to.X, to.Z).Y
	if far < 24 then
		local n = math.max(3, math.round((to - from).Magnitude * 1.15 / LINK))
		for i = 0, n do
			local k = i / n
			local p = from:Lerp(to, k) - UP * 2.4 * 4 * k * (1 - k)
			pts[i + 1] = p
		end
		return pts
	end
	local n = math.min(math.round(far / LINK), 28)
	local way = d / far
	local side = V3(-way.Z, 0, way.X)
	local low = floor + 2.3
	local tight = s.Tight or 0
	for i = 0, n do
		local k = i / n
		local r = far * k
		local bow = sin(PI * k)
		local p = from + way * r + side * (far * sin(rad(s.Lag or 0)) * bow + 2.2 * (1 - tight) * bow * sin(k * 14 - now * 22))
		local down = math.clamp(r / 22, 0, 1)
		local y = from.Y + (low - from.Y) * (1 - (1 - down) ^ 2)
		if r > far - 14 then y += (to.Y - low) * ((r - far + 14) / 14) ^ 2 end
		pts[i + 1] = V3(p.X, y - (1 - tight) * 1.2 * bow, p.Z)
	end
	return pts
end

function Show.Step(s, dt, now)
	setPet(s)
	s.Dt = dt
	if not s.Dog and typeof(s.State.Dog) == "Vector3" then Show.Out(s, s.State.Dog, 0.01) end -- (came to see it later: it is out there already)
	local p = s.P
	-- the doghouse is jerked along when the chain is out
	local j = s.Clang and now - s.Clang or 9
	local house = s.Groups.House
	if j < 0.6 then
		local k = math.exp(-7 * j)
		local way = s.Hitbox.CFrame:VectorToObjectSpace(s.Do.Way or V3(0, 0, -1))
		house.CF = CF(way * 1.3 * k) * ANG(way.Z * rad(9) * k * cos(j * 26), 0, -way.X * rad(9) * k * cos(j * 26))
	else
		house.CF = CFrame.identity
	end
	s.Groups.Head.CF = j < 0.6 and house.CF or CFrame.identity
	if not p then return end
	local o = s.Do
	s.Lag = 0
	local cf = POSE[o.Kind](s, p, o, now - o.T0)
	p.CF, s.Where = cf, cf
	local neck, head = p:Solve()
	local g = p.Girth
	if s.Dog then ball(s, p, head, now) end
	-- the collar: round a neck that goes forward, or up
	local collar = neck * ((p.Upright or not p.Hip) and CF(0, (p.Belly and 0 or p.Hip and -0.05 or -0.45) * g, 0) or ANG(rad(-62), 0, 0) * CF(0, 0.1 * g, 0))
	s.Collar.CF, s.Collar.Size = collar, g
	s.Neck = collar * V3(0, 0, g * 1.05)
	local ring = s:Point(nil, -1.42, 1.42, -1.4)
	local tight = (s.Tight or 0) > 0.9
	s:Rope("Chain", chain(s, ring, s.Neck, now), 1.7, 1.7, tight and TAUT or STEEL, tight and (o.Kind == "Round" or j < 0.12), true)
	-- behind the end of the chain, an arc of light
	if o.Kind == "Round" and s.Deg then
		local trail = s.Trail or {}
		s.Trail = trail
		table.insert(trail, 1, s.Where.Position + UP * 2.6)
		if #trail > 9 then table.remove(trail) end
		-- it ploughs the grass up
		if now >= (s.Plough or 0) then
			s.Plough = now + 0.09
			local a = o.Foot + dirOf(s.Deg) * (22 + (s.A.Chain - 30) * math.random())
			local at = s:Ground(a.X, a.Z) + UP
			s:Dust(at, 1, DUST, 3)
			s:Burst(at, { EARTH, hex("6fb552"), TAUT }, 3, { Speed = 15, Up = 2, Size = 0.7, Life = 0.6, Ground = at.Y - 1 })
		end
		if #trail > 1 then s:Rope("Arc", trail, 1.5, 0.2, GOLD, true) end
	elseif s.Trail then
		s.Trail = nil
		s:Rope("Arc")
	end
end

function Show.Cleanup(s) s.Trail, s.Dog = nil, nil end

return Show
