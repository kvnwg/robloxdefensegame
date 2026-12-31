-- The Frog King: a long pink tongue shoots out, comes back with up to three real monsters stuck to it (s:Carry), GULP, he chews with
-- fat cheeks and spits them out one after the other, tumbling. His belly swells with every bite. When he is full a shadow grows on
-- the ground: he leaps off his throne, arms and legs wide, and lands on his belly. Then he hops home, thin again.
-- From the act (Services.Acts.FrogKing): Tongue(where, seconds till it is there); Bite(monsters, where each comes out, seconds till
--   then); Lick(where); Burp(how many died in there); Leap(where to, seconds: gathering, in the air, lying there, back); Flop(where, how
--   wide, hits). State: Fat = 0 to 1.
-- With a pilot also: Lick(where, true) = only mud: he spits it out; Boing(where to, seconds: in the air, lying there, back) = bounces on from
--   where he lies, head over heels.
local Heads = require(script.Parent.Parent.TurretFx.Heads)
local TONGUE, TONGUE2 = Color3.fromHex("ff7fb0"), Color3.fromHex("ff9cc4")
local WATER = { Color3.fromHex("a9e2f7"), Color3.fromHex("5fa3d6"), Color3.fromHex("ffffff") }
local MUD = { Color3.fromHex("8a6a44"), Color3.fromHex("6e4b26"), Color3.fromHex("7fae4a"), Color3.fromHex("5fa3d6") }
local BONE = { Color3.fromHex("fff3df"), Color3.fromHex("ffffff") }
local DUST, INK = Color3.fromHex("d8cfae"), Color3.fromHex("22301a")
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local BACK = 0.17  -- seconds the tongue takes back in
local SPIT = 0.42  -- seconds a monster flies out again
local HOLD = 0.05  -- it waits so long out there for word whether it caught something
local HUGE = 1.85  -- so many times his size he is by the time he lands: as wide as what he hits, or the crowd hides him
local LIMBS = { "Belly", "Top", "Skull", "Crown", "Lids", "ArmL", "ArmR", "LegL", "LegR", "Cape" }

local Show = { On = {}, Props = {} }

function Show.Props.Tip(k)
	k:Lump(nil, "TongueTip", 0, 0, 0, 1.15, { TONGUE, TONGUE2 })
end

-- points at whoever his pilot would get now
function Show.Props.Here(k)
	k:Box(nil, "Here", 0, 1.5, 0, 0.62, 0.7, 0.62, TONGUE)
	k:Box(nil, "Here", 0, 0.85, 0, 0.95, 0.95, 0.95, TONGUE2, { rz = 45 })
end

local function mouth(s) return s:Point("Top", 0, 3.42, -1.35) end

function Show.Setup(s)
	s.Fat, s.Open, s.Wide, s.Swell = 0, 0, 0, 1
end

-- (m = nil: nobody)
function Show.Here(s, m, now)
	if not m or not m.Parent then
		if s.HereIs then s:Free(s.HereIs) end
		s.HereIs = nil
		return
	end
	s.HereIs = s.HereIs or s:Actor("Here", 1)
	local a = s.HereIs
	if not a then return end
	local head, off, wide = Heads.Of(m)
	a.CF = CF((head.CFrame * off).Position + V3(0, 0.25 + 0.3 * math.abs(sin(now * 7)), 0)) * ANG(0, now * 3, 0)
	a.Size = math.clamp(wide * 0.55, 0.8, 2)
end

local function noTongue(s)
	s:Rope("Tongue")
	s:Free(s.Tip)
	s.Tip, s.T = nil, nil
end

local function tongue(s, now)
	local t = s.T
	local from = mouth(s)
	local k
	if t.In then
		k = 1 - (now - t.In) / BACK
	else
		k = math.min((now - t.At) / t.Out, 1)
		if now > t.At + t.Out + HOLD + 0.2 then t.In = now end
	end
	if k <= 0 then
		noTongue(s)
		return
	end
	local to = from:Lerp(t.To, k)
	t.Now = to
	local p = {}
	for i = 0, 6 do -- (it whips a little, and goes out over his belly before it goes down)
		local q = i / 6
		p[i + 1] = from:Lerp(to, q) + V3(0, sin(q * math.pi) * (1.4 + 1.2 * (1 - k) + 0.25 * sin(now * 50 + q * 9)), 0)
	end
	s:Rope("Tongue", p, 0.62 * s.Scale, 0.48 * s.Scale, TONGUE)
	if s.Tip then s.Tip.CF = CF(to) * ANG(now * 9, now * 7, 0) end
end

function Show.On.Tongue(s, at, out)
	noTongue(s)
	s.T = { To = at, At = s.At, Out = out }
	s.Tip = s:Actor("Tip", 0.95)
	s.Wide = 1
	s:Sound("FrogTongue")
end

local function reel(s, at)
	if not s.T then s.T = { To = at, At = s.At - 1, Out = 0.1 } end
	s.T.In = s.At
	s:Later(BACK, function() s.Wide = 0 end)
end

function Show.On.Lick(s, at, mud)
	reel(s, at)
	if not mud then
		s:Burst(at, { TONGUE, TONGUE2 }, 3, { Speed = 7, Size = 0.4 })
		return
	end
	s:Burst(at, MUD, 5, { Speed = 8, Size = 0.45 })
	s:Later(BACK + 0.05, function() -- ptui
		s.Wide = 0.6
		s:Sound("FrogSpit", nil, { Speed = 1.35 })
		s:Burst(mouth(s), MUD, 5, { Speed = 10, Size = 0.4 })
		s:Play("Gulp", 0.3, function(k) s.Gulp = -0.8 * sin(k * math.pi) end, function() s.Gulp = 0 end)
		s:Later(0.14, function() s.Wide = 0 end)
	end)
end

function Show.On.Bite(s, list, lands, seconds)
	reel(s, lands[1])
	local n = #list
	for i, m in ipairs(list) do
		local root = m and m.Parent and m.PrimaryPart
		local start = root and root.Position or lands[i]
		local land = lands[i]
		local late = (n - i) * 0.07 -- (one after the other)
		local turn = i * 2.1
		s:Carry(m, seconds, function(k, t, h)
			if t < BACK then
				local to = mouth(s)
				local e = t / BACK
				return CF(start:Lerp(to, e * e) + V3(sin(turn) * 0.7 * (1 - e), 0.6 * i * (1 - e), 0)) * ANG(e * 5 + turn, turn, 0)
			end
			local left = seconds - t - late
			if left > SPIT then return nil end -- (in there)
			local f = math.clamp(1 - left / SPIT, 0, 1)
			local from, to = mouth(s), land + V3(0, 0.6 * h.Size, 0)
			local p = from:Lerp(to, f) + V3(0, (3 + 0.12 * (to - from).Magnitude) * 4 * f * (1 - f), 0)
			return CF(p) * ANG(f * 11 + turn, turn, 0) * ANG(rad(-90) * f, 0, 0)
		end)
		s:Later(math.max(seconds - late - SPIT, 0), function()
			s.Wide = 0.85
			s:Sound("FrogSpit", nil, { Speed = 0.9 + i * 0.1 })
			s:Burst(mouth(s), WATER, 3, { Speed = 9, Size = 0.32 })
			s:Later(0.13, function() s.Wide = 0 end)
		end)
		s:Later(seconds - late, function() s:Dust(land, 4, DUST, 1.2) end)
	end
	s:Later(BACK, function()
		s:Sound("FrogGulp", nil, { Speed = 1.1 - 0.12 * n })
		s:Play("Gulp", 0.4, function(k) s.Gulp = sin(k * math.pi) * (1 - k * 0.4) end, function() s.Gulp = 0 end)
	end)
	s.ChewTill = s.At + seconds - SPIT
end

function Show.On.Burp(s, n)
	s:Later(0.1, function()
		s.Wide = 1.15
		s:Sound("FrogBurp")
		s:Burst(mouth(s), BONE, 3 + 2 * n, { Speed = 12, Size = 0.4 })
		s:Dust(mouth(s), 3, Color3.fromHex("b9d98a"), 1.4)
		s:Play("Hop", 0.5, function(k) s.Leap = sin(k * math.pi) end, function() s.Leap = 0 end)
		s:Later(0.35, function() s.Wide = 0 end)
	end)
end

-- arms and legs: 0 = sitting, 1 = spread wide; the fatter he is, the farther out they sit
local function spread(s, k, tapL, tapR)
	local g = s.Groups
	local out = 0.95 * s.Fat * s.Scale
	g.ArmL.CF = CF(-out, tapL or 0, -0.6 * out) * ANG(rad(70) * k, 0, rad(-70) * k - rad(14) * s.Fat)
	g.ArmR.CF = CF(out, tapR or 0, -0.6 * out) * ANG(rad(70) * k, 0, rad(70) * k + rad(14) * s.Fat)
	g.LegL.CF = CF(-out, 0, 0) * ANG(rad(-62) * k, 0, rad(-34) * k)
	g.LegR.CF = CF(out, 0, 0) * ANG(rad(-62) * k, 0, rad(34) * k)
	g.Cape.CF = CF(0, 0.3 * out, 0.5 * out) * ANG(rad(75) * k, 0, 0)
end

-- All of him f times as big (the limbs hang on Head: their places grow with them).
local function swell(s, f)
	for _, name in ipairs(LIMBS) do
		local limb = s.Groups[name]
		limb.Size = (name == "Belly" and limb.Size or 1) * f
		if f ~= 1 then limb.CF = CF(limb.Rel.Rotation:Inverse() * limb.Rel.Position * (f - 1) + limb.CF.Position * f) * limb.CF.Rotation end
	end
end

-- lies = he starts from where he lies on his belly (a bounce), not from his throne
local function leap(s, to, crouch, air, lie, back, lies)
	local g = s.Groups
	local high = s.Model:GetAttribute("Piloting") and s.A.Pilot.High or 1
	noTongue(s)
	local all = crouch + air + lie + back
	s.Away = true
	local home, from, flat
	local function start()
		if home then return end
		home = lies and s.Seat or g.Head.World
		from = lies or home
		s.Seat = home
		local d = V3(to.X - from.X, 0, to.Z - from.Z)
		flat = CFrame.lookAt(Vector3.zero, d.Magnitude > 0.5 and d or home.LookVector)
	end
	s:Play("Leap", all, function(k)
		local t = k * all
		local size = s.Scale
		if t < crouch then -- gathers himself: down, and he shakes
			local e = sin(math.min(t / crouch, 1) * math.pi / 2)
			s.Squat = e
			g.Head.CF = CF(0.07 * size * sin(t * 60) * e, 0, 0) * ANG(rad(9) * e, 0, 0)
			return
		end
		start()
		s.Squat = 0
		-- lying on his belly the pivot (between his feet) is behind it
		local down = CF(to + V3(0, 1.6 * HUGE * size, 0)) * flat * CF(0, 0, 1.9 * HUGE * size) * ANG(rad(-84), 0, 0)
		if t < crouch + air then
			local e = (t - crouch) / air
			g.Head.CF = CFrame.identity
			if lies then -- head over heels about his middle
				local mid = CF(0, 1.9 * HUGE * size, 0)
				local p = lies.Position:Lerp(down.Position, e) + V3(0, high * (8 + 0.2 * (to - lies.Position).Magnitude) * 4 * e * (1 - e), 0)
				s:Put("Head", CF(p) * flat * ANG(rad(-84), 0, 0) * mid * ANG(rad(-360) * e, 0, 0) * mid:Inverse())
				spread(s, 1 - 0.7 * sin(e * math.pi))
				s.Swell = HUGE * (1 - 0.18 * sin(e * math.pi))
			else
				local p = home.Position:Lerp(down.Position, e) + V3(0, high * (9 + 0.2 * (to - home.Position).Magnitude) * 4 * e * (1 - e), 0)
				local tip = math.clamp((e - 0.15) / 0.6, 0, 1)
				s:Put("Head", CF(p) * flat * ANG(rad(24 - 108 * tip * tip * (3 - 2 * tip)), 0, 0))
				spread(s, math.min(e * 3, 1))
				s.Swell = 1 + (HUGE - 1) * e
			end
			s:Spot("Shade", to + V3(0, 0.1, 0), s.A.Flop * (0.25 + 0.4 * e), INK, 0.75 - 0.35 * e)
		elseif t < crouch + air + lie then
			local e = (t - crouch - air) / lie
			s:Spot("Shade")
			s.Lies = down
			s:Put("Head", down * CF(0, 0, -0.9 * size * sin(math.min(e * 2.2, 1) * math.pi) * (1 - e)))
			spread(s, 1 + 0.12 * sin(e * 30) * (1 - e))
			s.Swell = HUGE
		else -- and home in one hop
			local e = (t - crouch - air - lie) / back
			local seat = g.Head.Pivot and g.Head.Pivot.CFrame or home
			local p = down.Position:Lerp(seat.Position, e) + V3(0, (7 + 0.1 * (to - home.Position).Magnitude) * 4 * e * (1 - e), 0)
			local up = math.min(e * 2, 1)
			s:Put("Head", CF(p) * (down.Rotation:Lerp(seat.Rotation, up)))
			spread(s, 1 - up)
			s.Swell = 1 + (HUGE - 1) * (1 - up)
		end
	end, function()
		s:Put("Head")
		s:Spot("Shade")
		spread(s, 0)
		s.Away, s.Squat, s.Swell, s.Lies = false, 0, 1, nil
		s:Dust(s:Point(nil, 0, 1, -1), 4, WATER[1], 1.2)
		s:Play("Hop", 0.35, function(k) s.Leap = sin(k * math.pi) * 0.7 end, function() s.Leap = 0 end)
	end)
end

function Show.On.Leap(s, to, crouch, air, lie, back)
	s:Sound("FrogBurp", nil, { Speed = 1.35, Volume = 0.6 })
	leap(s, to, crouch, air, lie, back)
end

function Show.On.Boing(s, to, air, lie, back)
	local from = s.Lies
	if from then
		s:Sound("JackBoing", from.Position, { Speed = 1.1 })
		s:Dust(from.Position, 4, DUST, 2)
	end
	leap(s, to, 0, air, lie, back, from)
end

function Show.On.Flop(s, at, wide)
	s:Burst(at + V3(0, 0.6, 0), MUD, 30, { Speed = 26, Size = 1, Ground = at.Y })
	for i = 1, 8 do s:Dust(at + V3(math.cos(i * 0.785), 0.05, sin(i * 0.785)) * wide * 0.62, 2, DUST, 2.6) end
	s:Ring(at, wide, 0.4, DUST, 1.8)
	s:Ring(at, wide * 0.6, 0.3, WATER[1], 1)
	s:Sound("FrogFlop", at)
	s:Play("Hop", 0.7, function(k) s.Leap = 1.8 * sin(k * math.pi) end, function() s.Leap = 0 end)
end

function Show.Step(s, dt, now)
	local g = s.Groups
	if s.T then tongue(s, now) end
	-- his mouth: open for the tongue, munching while somebody is in there
	local munch = now < (s.ChewTill or 0) and 0.16 + 0.16 * sin(now * 22) or 0
	s.Open += (math.max(s.Wide, munch) - s.Open) * math.min(dt * (s.Wide > s.Open and 40 or 18), 1)
	g.Skull.CF = ANG(rad(34) * s.Open, 0, rad(3) * sin(now * 22) * (munch > 0 and 1 or 0))
	-- how fat he is; a gulp runs down him
	s.Fat += ((s.State.Fat or 0) - s.Fat) * math.min(dt * 7, 1)
	local gulp, squat, hop = s.Gulp or 0, s.Squat or 0, s.Leap or 0
	local fat = 0.92 + 0.4 * s.Fat + 0.012 * sin(now * 2.6)
	g.Belly.Size = fat + 0.1 * gulp - 0.06 * squat
	g.Top.CF = CF(0, (1.95 * (fat - 1) + 0.18 * gulp - 0.5 * squat) * s.Scale, (-0.35 * (fat - 1)) * s.Scale) * ANG(rad(-5) * gulp, rad(5) * sin(now * 0.8), 0)
	g.Crown.CF = CF(0, 1.1 * hop * s.Scale, 0) * ANG(rad(16) * hop * sin(now * 14), 0, rad(5) * sin(now * 1.9) + rad(14) * hop)
	-- he blinks, one eye a little late
	local blink = now % 3.4 < 0.16 and 1 or 0
	g.Lids.CF = CF(0, -0.42 * blink * s.Scale, -0.03)
	if not s.Away then
		g.Head.CF = ANG(0, 0, rad(1.5 + 2 * s.Fat) * sin(now * 1.6))
		local tap = 0.14 * s.Scale * (s.Fat > 0.7 and 1 or 0.25) -- drums his fingers: more, more!
		spread(s, 0, tap * math.max(sin(now * 5), 0), tap * math.max(sin(now * 5 + 2), 0))
	end
	swell(s, s.Swell)
end

function Show.Cleanup(s)
	noTongue(s)
	Show.Here(s)
	s:Spot("Shade")
end

return Show
