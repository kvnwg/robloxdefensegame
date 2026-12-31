-- Copycat: alone, the cat flies out over the lane, twice as big, and drags its brush through the crowd: a stroke as wide as a road, pink,
-- then blue, then yellow; then a whole bucket over their heads, and the picture is finished: a splash with its paw in it.
-- Beside another turret it whirls round its foot with the brush, the easel sinks away, and the picture gets up (TurretFx.Copies draws
-- it and plays its show). From then on the cat hovers over its shoulder and dabs at it now and then.
-- From the act (Services.Acts.Copycat): Stroke, Bucket (listed there). From the engine: the attributes Copy and CopyShow of the model.
local ANG, CF, V3, rad, sin, cos, pi = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos, math.pi
local UP = Vector3.yAxis
local hex = Color3.fromHex

local PINK, CYAN, YELLOW, VIOLET, WHITE = hex("ff3f9b"), hex("18b4f2"), hex("ffcb1f"), hex("8a4cf0"), hex("fff6ea")
local LIGHT = { [PINK] = hex("ff8cc4"), [CYAN] = hex("86dcff"), [YELLOW] = hex("fff08a"), [VIOLET] = hex("b78cff") }
local INKS = { PINK, CYAN, YELLOW }
local ALL = { PINK, CYAN, YELLOW, VIOLET }
local PIECES = { "P1", "P2", "P3", "P4", "P5", "P6", "P7", "P8", "P9", "P10" }
local STEP = 4.6          -- studs of a stroke each piece covers
local BRUSH = 3.95        -- from its fist to the end of the bristles, as in the model
local OUT = 2.1           -- how much bigger it is out there
local ABOVE = 14          -- studs it flies over what it paints
local FAR = 9             -- and beyond it, seen from its easel
local BESIDE = 0.62       -- its size beside a picture

local Show = { On = {}, OnSet = {}, Props = {}, Wide = 115 }

-- (in studs, from its beginning along -Z; every piece about its middle on the ground) wet paint, with the bristles' lines in it
function Show.Props.Stroke(k)
	for i, name in ipairs(PIECES) do
		local z = -(i - 0.5) * STEP
		k:Group(name, nil, 0, 0, z)
		if i == 1 or i == #PIECES then -- the ends are bristles
			local out = i == 1 and 1 or -1
			for j = 1, 4 do
				local long = ({ 3.4, 5, 4, 2.6 })[j]
				k:Box(name, j % 2 == 0 and "Paint" or "Streak", (j - 2.5) * 3.5, 0.2, z + out * (long / 2 - STEP / 2), 3.1, 0.36, long, WHITE)
			end
		else
			k:Box(name, "Paint", 0, 0.24, z, 14.2 + (i % 3) * 0.7, 0.46, STEP + 0.15, WHITE)
			k:Box(name, "Streak", i % 2 == 0 and -3.6 or 3.2, 0.42, z, 1.3, 0.3, STEP + 0.25, WHITE)
		end
	end
end
function Show.Props.Bucket(k) -- (in studs) about its middle, open at the top
	k:Disc(nil, "Tin", 0, 0, 0, 7, 6.4, hex("c9d3de"))
	k:Disc(nil, "Ink", 0, -0.2, 0, 7.3, 2.6, VIOLET)
	k:Disc(nil, "Rim", 0, 3.2, 0, 7.6, 0.6, hex("eef3f8"))
	k:Disc(nil, "Ink", 0, 3.4, 0, 6.6, 0.5, VIOLET)
	k:Box(nil, "Handle", 0, 5.4, 0, 6.4, 0.4, 0.4, hex("8b98a8"))
	k:Mirror(function(s) k:Box(nil, "Handle", s * 3.3, 4.4, 0, 0.4, 2.4, 0.4, hex("8b98a8")) end)
end
function Show.Props.Gush(k) -- (in studs) what comes out of it
	k:Box(nil, "Ink", 0, 0, 0, 5, 9, 5, VIOLET)
	k:Box(nil, "Ink", 0, -5, 0, 3.4, 3, 3.4, VIOLET, { ry = 45 })
	k:Box(nil, "InkLight", 1.4, 0.8, -1.6, 1.4, 7, 2, LIGHT[VIOLET])
end
function Show.Props.Splash(k) -- (in studs, for a splash of 21) with the painter's paw in it
	for i = 1, 3 do k:Box(nil, "Ink", 0, 0.3 + i * 0.03, 0, 30 - i * 2, 0.5, 12, VIOLET, { ry = i * 60 + 10 }) end
	for i = 1, 7 do
		local a = i / 7 * 2 * pi + 0.4
		local r, w = 16.4 + (i % 3) * 1.6, 3.2 + (i % 2) * 1.6
		k:Box(nil, "Ink", sin(a) * r, 0.26, cos(a) * r, w, 0.44, w, VIOLET, { ry = i * 25 })
	end
	k:Box(nil, "PawPrint", 0, 0.75, 2.2, 7.4, 0.4, 5.6, WHITE)
	for i, e in ipairs({ { -5.2, -1.6 }, { -1.9, -4.1 }, { 1.9, -4.1 }, { 5.2, -1.6 } }) do
		k:Box(nil, "PawPrint", e[1], 0.75, e[2], 2.6, 0.4, 3.2, WHITE, { ry = (2.5 - i) * 12 })
	end
end

local function flat(v) return V3(v.X, 0, v.Z) end
local function smooth(k) return k * k * (3 - 2 * k) end
-- (what it paints lies between it and the wall: whoever stands there sees the lane, and its face)
local function beyond(s, p, far) return flat(p - s.Hitbox.Position + V3(0, 0, -0.01)).Unit * far end
local function ink(s, c) if s.Ink ~= c then s.Ink = c s:Colour("Wet", c) end end

function Show.Setup(s)
	s.Strokes, s.K, s.Ease, s.Yaw = {}, 1, 1, 0
	s.NextDrip, s.NextDab, s.Dab = 0, 0, nil
	s.P = s:Home("Head").Position
	ink(s, PINK)
end

---------------------------------------------------------------- strokes
local function wash(s, e, seconds) -- a stroke goes: it bursts into cubes, or sinks into the grass
	if e.Gone then return end
	e.Gone = true
	s:Play("Wash" .. e.No, seconds or 0.35, function(k) e.Sink = k end, function()
		s:Free(e.A)
		s.Strokes[e.No] = nil
	end)
end

function Show.On.Stroke(s, n, a, b, lead, sweep)
	local old = s.Strokes[n]
	if old then
		s:Stop("Wash" .. n)
		s:Free(old.A)
	end
	local colour = INKS[(n - 1) % #INKS + 1]
	local actor = s:Actor("Stroke", 1 / s.Scale)
	local dir = flat(b - a).Unit
	if actor then
		s:Colour("Paint", colour, actor)
		s:Colour("Streak", LIGHT[colour], actor)
		local e = { No = n, A = actor, T0 = s.At + lead, For = sweep, High = {}, Colour = colour, From = a, To = b, Till = s.At + 9 }
		for i in ipairs(PIECES) do
			local p = a + dir * (i - 0.5) * STEP
			e.High[i] = s:Ground(p.X, p.Z).Y - a.Y
		end
		s.Strokes[n] = e
	end
	ink(s, colour)
	s.Job = { From = s.P, A = a, B = b, Dir = dir, Down = s.At + lead, Up = s.At + lead + sweep, T0 = s.At, Colour = colour }
	s:Sound("CopycatFly", s.P)
	s:Later(lead, function()
		s:Sound("CopycatStroke", a:Lerp(b, 0.5), { Speed = 0.9 + 0.12 * n })
		s:Shake(0.35, sweep, a:Lerp(b, 0.5))
	end)
end

local function strokes(s, now)
	for _, e in pairs(s.Strokes) do
		local a = e.A
		a.CF = CFrame.lookAt(e.From, V3(e.To.X, e.From.Y, e.To.Z))
		local done = (now - e.T0) / e.For * #PIECES
		for i, name in ipairs(PIECES) do
			-- it comes up as the brush passes, thick and wet, and settles
			local k = math.clamp(done - i + 1, 0, 1)
			local wet = 1 + 1.4 * math.clamp(1 - (done - i) / 5, 0, 1)
			local down = (1 - k) * 4 + (e.Sink or 0) * 1.5
			a.Groups[name].CF = CF(sin(i * 0.9 + e.No) * 0.9, e.High[i] - down + 0.12 * (wet - 1) + 0.14 * e.No, 0) -- (the later one on top)
		end
		if now > e.Till then wash(s, e) end
	end
end

---------------------------------------------------------------- the bucket
function Show.On.Bucket(s, at, fall)
	ink(s, VIOLET)
	local from = s.P
	local over = at + UP * 19
	s.Job = { From = s.P, A = at, B = at, Far = 6, Dir = flat(s.Hitbox.Position - at + V3(0, 0, 0.01)).Unit, Down = s.At + fall * 0.4, Up = s.At + fall, T0 = s.At, Bucket = true, Colour = VIOLET }
	s:Sound("CopycatFly", s.P)
	local bucket = s:Actor("Bucket", 1 / s.Scale)
	local gush = s:Actor("Gush", 1 / s.Scale)
	local turn = ANG(0, s.At % 6, 0)
	local aside = turn * V3(0, 0, 1)
	local pour = 0.45 -- of the time it tips, then it all comes down
	s:Play("Pour", fall + 1.5, function(_, q)
		local t = (q.At - s.Job.T0) / fall
		if bucket then
			if t < 1 then
				local k = smooth(math.clamp(t / pour, 0, 1))
				bucket.Size = 0.3 + 0.7 * k
				bucket.CF = CF(from:Lerp(over, k) + UP * 4 * sin(k * pi)) * turn * ANG(rad(180 * k * k), 0, 0)
			else -- and the bucket after it, on somebody's head; from there it hops away
				local d = math.min((t - 1) * fall / 0.3, 1)
				local h = math.clamp(((t - 1) * fall - 0.3) / 0.55, 0, 1)
				local out = math.clamp((t - 1) * fall / 0.35 - 3.2, 0, 1)
				bucket.Size = 1 - out
				bucket.CF = CF(over:Lerp(at + UP * 5.5, d * d) + aside * h * (s.A.Splash + 4) + UP * (9 * 4 * h * (1 - h) - 2.2 * h)) * turn * ANG(rad(180 + 270 * h), 0, 0)
				if d >= 1 and not s.Clonk then
					s.Clonk = true
					s:Sound("CopycatClonk", at)
					s:Dust(at, 4, LIGHT[VIOLET], 2.4)
				end
			end
		end
		if gush then
			local k = math.clamp((t - pour) / (1 - pour), 0, 1)
			gush.Size = t >= 1 and 0 or math.min(k * 4, 1)
			gush.CF = CF((over - UP * 5):Lerp(at + UP * 3, k * k)) * turn
		end
	end, function()
		s:Free(bucket)
		s:Free(gush)
	end)
	s.Clonk = false
	s:Later(fall, function()
		s:Free(s.Splash)
		s.Splash = s:Actor("Splash", 1 / s.Scale)
		s.SplashAt, s.SplashBig = CFrame.lookAt(at, at + V3(s.Hitbox.Position.X - at.X, 0, s.Hitbox.Position.Z - at.Z + 0.01)) * ANG(0, pi, 0), s.A.Splash / 21
		s.SplashT = s.At
		s:Burst(at + UP * 2, { VIOLET, LIGHT[VIOLET], WHITE }, 34, { Speed = 40, Size = 1.2, Up = 1.5, Life = 1, Ground = at.Y })
		s:Ring(at, s.A.Splash, 0.4, LIGHT[VIOLET], 3)
		s:Shake(0.8, 0.4, at)
		s:Sound("CopycatSplash", at)
		for n, e in pairs(s.Strokes) do -- the picture is finished: it jumps off the ground, one stroke after another (never all their parts at once)
			s:Later(0.05 + 0.2 * (n - 1), function()
				if e.Gone or s.Gone then return end
				for i = 1, 5 do s:Burst(e.From:Lerp(e.To, (i - 0.5) / 5) + UP, { e.Colour, LIGHT[e.Colour] }, 5, { Speed = 20, Size = 0.95, Up = 2, Life = 0.8, Ground = e.From.Y }) end
				wash(s, e, 0.2)
			end)
		end
	end)
end

local function splash(s, now)
	local a = s.Splash
	if not a then return end
	local t = now - s.SplashT
	if t > 2.6 then
		s:Free(a)
		s.Splash = nil
		return
	end
	local k = math.min(t / 0.18, 1)
	a.Size = s.SplashBig * (0.25 + 0.75 * k + 0.12 * sin(k * pi)) / 1
	a.CF = s.SplashAt - UP * 1.1 * math.clamp((t - 2.1) / 0.5, 0, 1)
end

---------------------------------------------------------------- the cat
-- the groups in the big one keep their places in it, however big it is
local function grown(e, k, pose)
	local rel = e.Rel
	e.Size = k
	e.CF = rel:Inverse() * (CF(rel.Position * k) * rel.Rotation) * pose
end

local function become(s, now) -- the picture gets up, or lies down again
	local id = s.Model:GetAttribute("CopyShow")
	if id == s.Copying then return end
	local first = s.Copying == nil and s.Began == nil
	s.Copying, s.Began, s.Job = id, now, nil
	local C = s.A.Copies
	local mid = s:Point(nil, 0, 3, 0)
	if not id then
		if not first then
			s:Burst(mid, ALL, 28, { Speed = 24, Size = 0.9, Up = 1.4 })
			s:Sound("CopycatBecome", mid, { Speed = 0.7 })
		end
		return
	end
	for _, e in pairs(s.Strokes) do wash(s, e) end
	s:Sound("CopycatWhirl", mid)
	s:Later(C.After, function()
		if s.Gone or s.Copying ~= id then return end
		s:Burst(mid, ALL, 44, { Speed = 34, Size = 1.1, Up = 1.5, Life = 1 })
		s:Ring(s:Point(nil, 0, 0.8, 0), 15, 0.45, PINK, 2.4)
		s:Dust(mid, 5, LIGHT[YELLOW], 2.2)
		s:Shake(0.5, 0.3, mid)
		s:Sound("CopycatBecome", mid)
	end)
end

function Show.Step(s, dt, now)
	become(s, now)
	strokes(s, now)
	splash(s, now)
	local C, f = s.A.Copies, s.Scale
	local g = s.Groups
	local home = s:Home("Head")
	local mid = s:Point(nil, 0, 3.2, 0)
	local job = s.Job
	local bob = sin(now * 2.4)

	-- where it is, how big, which way it looks (look: a point), how it leans; tip: where the end of its brush is
	local want, size, look, lean, tip, at = home.Position + UP * 0.12 * f * bob, 1, nil, 0, nil, nil
	if s.Copying then
		local t = now - s.Began
		local whirl = C.After + C.Pop
		if t < whirl then
			local a = 7 * smooth(t / whirl) * pi / 2 + 0.6
			at = mid + V3(cos(a), 0, sin(a)) * 3.3 * f + UP * (1.5 + 3 * t / whirl) * f * 0.8
			look, tip = mid, mid + UP * sin(t * 30) * f
			if now > s.NextDrip then
				s.NextDrip = now + 0.03
				ink(s, ALL[math.random(1, 4)])
				s:Cube(CF(tip:Lerp(at, math.random() * 0.5)) * ANG(a, a, 0), 1.1, ALL[math.random(1, 4)], 0.5, { V = V3(cos(a + 1.6), 0.6, sin(a + 1.6)) * 16, G = 30, Spin = 6 })
			end
		else -- over the shoulder of its work, out of the way of what it does and of who stands behind it
			want, look = s:Point(nil, 2.5, 7.4 + 0.15 * bob, 1.4), mid + UP * 2
			if now > s.NextDab then
				s.NextDab = now + 3.4 + 2 * math.random()
				s.Dab = { T0 = now, At = s:Point(nil, 0.7 * (math.random() - 0.2), 4.6 + 1.6 * math.random(), 0.7) }
				ink(s, ALL[math.random(1, 4)])
				s:Later(0.3, function()
					s:Burst(s.Dab.At, { s.Ink, LIGHT[s.Ink] }, 5, { Speed = 9, Size = 0.4, Up = 1.4, Life = 0.6 })
					s:Sound("CopycatDab", s.Dab.At)
				end)
			end
			local d = s.Dab and (now - s.Dab.T0) / 0.7 or 1
			if d < 1 then tip = s.Dab.At + UP * sin(d * 12) * 0.4 * f end
		end
		size = BESIDE
	elseif job then
		size = OUT
		local p = job.A
		if now < job.Down then
			local k = smooth(math.clamp((now - job.T0) / (job.Down - job.T0), 0, 1))
			at = job.From:Lerp(p + UP * ABOVE + beyond(s, p, FAR + (job.Far or 0)), k) + UP * 5 * sin(k * pi)
			lean = 22 * sin(k * pi)
			if not job.Bucket and k > 0.6 then tip = p + UP * 6 * (1 - k) / 0.4 end
		elseif now < job.Up then
			local k = (now - job.Down) / (job.Up - job.Down)
			p = job.A:Lerp(job.B, k)
			at, lean = p + UP * (ABOVE - 2 * sin(k * pi)) + beyond(s, p, FAR + (job.Far or 0)), 26
			if not job.Bucket then
				tip = p + UP * 0.5
				s:Cube(CF(p + UP + V3(math.random() - 0.5, 0, math.random() - 0.5) * 12) * ANG(now, now, 0), 1.3, math.random() < 0.6 and job.Colour or LIGHT[job.Colour], 0.55,
					{ V = -job.Dir * 6 + V3(math.random() - 0.5, 1.1, math.random() - 0.5) * 22, G = 60, Spin = 7 })
			end
		else -- it looks at what it has done
			want = job.B + UP * (ABOVE + 2 + bob) + beyond(s, job.B, FAR + 5)
			look = job.A:Lerp(job.B, 0.5)
			if now - job.Up > 1.7 then s.Job = nil end
		end
	end
	if at then
		s.P = at
	else
		s.P = s.P:Lerp(want, 1 - math.exp(-dt * (s.Job and 5 or 3.4)))
	end
	-- (big out there, small at home)
	local away = s.Copying and 1 or math.clamp((s.P - home.Position).Magnitude / 22, 0, 1)
	s.K += ((1 + (size - 1) * away) - s.K) * (1 - math.exp(-dt * 9))
	if math.abs(s.K - 1) < 0.02 then s.K = 1 end
	local k = s.K

	local way
	if look then way = flat(look - s.P) elseif job and now < job.Up then way = job.Dir
	else way = flat(g.Head.Pivot and g.Head.Pivot.CFrame.LookVector or home.LookVector) end
	if way.Magnitude < 0.05 then way = V3(0, 0, -1) end
	local yaw = math.atan2(-way.X, -way.Z)
	s.Yaw += ((yaw - s.Yaw + pi) % (2 * pi) - pi) * (1 - math.exp(-dt * (job and 11 or 7)))
	s.Ease += (lean / 22 - s.Ease) * (1 - math.exp(-dt * 10))
	local head = CF(s.P) * ANG(0, s.Yaw, 0) * ANG(rad(-16 * s.Ease + 2 * bob), 0, rad(3 * sin(now * 1.7)))
	s:Put("Head", head)
	g.Head.Size, g.Head.CF = k, CFrame.identity

	-- the tube under it spits paint: that is what keeps it up
	if now > s.NextDrip then
		local flying = (job ~= nil or s.Copying ~= nil)
		s.NextDrip = now + (flying and 0.06 or 0.16)
		s.DripNo = ((s.DripNo or 0) + 1) % 4
		s:Cube(head * CF(V3((math.random() - 0.5) * 0.5, -1.35, 0.2) * f * k), (flying and 0.42 or 0.3) * k * f * 0.6, ALL[s.DripNo + 1], 0.45, { V = V3(math.random() - 0.5, -2.6, math.random() - 0.5) * 7, G = 30, Spin = 5 })
	end

	-- the cat on it
	local paint = tip ~= nil
	grown(g.Cat, k, ANG(rad((paint and -14 or 0) + 2 * bob), 0, 0))
	grown(g.Skull, k, ANG(rad((paint and -16 or 3 * sin(now * 1.3)) + (look and not paint and -8 or 0)), rad(paint and -12 or 12 * sin(now * 0.8)), rad(paint and 0 or 7 * sin(now * 0.9))))
	grown(g.Tail, k, ANG(rad(6), 0, rad(24 * sin(now * (job and 6 or 2.2)))))
	grown(g.Arm, k, ANG(rad(paint and 40 or 6 * sin(now * 2.1)), rad(paint and 20 or 0), 0))
	grown(g.Brush, k, ANG(rad(paint and 0 or -8 + 10 * sin(now * 2.1)), 0, 0))
	g.Brush.Long = nil
	if paint then
		-- (its paw, about; the brush reaches from there to what it paints)
		local paw = head * CF(V3(1.15, 1, -0.9) * f * k)
		s:Reach("Brush", paw.Position, tip, BRUSH)
		g.Brush.CF = CFrame.identity
	else
		s:Put("Brush")
	end

	-- the easel makes room for the picture
	local e = s.Copying and 1 - smooth(math.clamp((now - s.Began) / (C.After * 0.8), 0, 1)) or smooth(math.clamp((now - (s.Began or 0)) / 0.5, 0, 1))
	g.Easel.Size = e
	g.Easel.CF = ANG(0, (1 - e) * 5, 0)
	grown(g.Canvas, e, ANG(0, 0, rad(e == 1 and 1.5 * sin(now * 1.9) or 0)))
end

function Show.Cleanup(s)
	for _, e in pairs(s.Strokes) do s:Free(e.A) end
	s.Strokes, s.Splash = {}, nil
end

return Show
