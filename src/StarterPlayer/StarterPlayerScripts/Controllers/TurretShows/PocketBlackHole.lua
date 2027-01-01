-- Pocket Black Hole: it wriggles in its pocket and looks for something to eat. Hop, out over the crowd it goes, growing, and turns round to you.
-- The ground bends: lines of light run up into it. Monsters are pulled long like spaghetti and slurped up, one pop after the other. Then it is
-- quiet; its cheeks are full, its eyes go wide ... BURP. Monsters fly out of its mouth, and a golden star that bursts in the crowd.
-- It gets fatter from meal to meal and the pocket sags; after the third, when all the colour goes out of the world, it is slim again.
-- From the act (Services.Acts.PocketBlackHole): Hop, Eat, Squeeze, Burp, Star (listed there).
-- Piloted it stays out there, low over the ground, and watches the star that lies in an elastic beside it; the star draws a flower of light round it and
-- goes down with everybody near. Three good ones, and it swells up, goes white ... THE BIG BANG. (Sling, Pull, Fling, Gulp, Belch, Away, Swell, Bang, Pack.)
local RS = game:GetService("ReplicatedStorage")
local StarOrbit = require(RS.Shared.Util.StarOrbit)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local hex = Color3.fromHex
local UP = Vector3.yAxis
local VIOLET, SKY, NIGHT, DEEP = hex("8d5bff"), hex("5fd8ff"), hex("24103f"), hex("3b1c80")
local GOLD, GOLD2, HOT, WHITE, GREEN = hex("ffb52e"), hex("ffe58a"), hex("ffd65c"), hex("ffffff"), hex("9be35a")
local DUST = hex("d9cdf2")
local BUILT = 5        -- studs of radius the big one is built with
local LINES = 7        -- lines of the ground that run up into it
local FAR = 34         -- studs from its pocket, at least
local HOME = 0.55      -- seconds it takes home
-- piloted
local LIES = 4         -- studs over the ground the star lies, and flies
local PEG = 5          -- studs from its middle each end of the elastic is
local TRACK = 34       -- corners its trail has at most
local DOTS = 30        -- dots of the way it would go

local Show = { On = {}, Props = {}, Wide = 115 }

function Show.Props.Big(k) require(RS.Shared.TurretModels.PocketBlackHole)(k, true) end
function Show.Props.Star(k) -- a real one: white hot, rays all round it, 3 studs of radius with them
	k:Lump(nil, "Star", 0, 0, 0, 2.6, WHITE, { glow = true, shadow = false })
	for i = 0, 3 do k:Box(nil, "Ray", 0, 0, 0, i % 2 == 0 and 6.4 or 4.6, 0.5, 0.5, HOT, { rz = i * 45, glow = true, shadow = false }) end
	k:Box(nil, "Ray", 0, 0, 0, 0.5, 0.5, 5.6, HOT, { glow = true, shadow = false })
	k:Box(nil, "Shell", 0, 0, 0, 3.3, 3.3, 3.3, GOLD, { glow = true, transp = 0.55, shadow = false, rx = 45, rz = 35 })
end

function Show.Props.Peg(k) -- a copper rivet on a post of denim: what holds the elastic
	k:Group("Top", nil, 0, 4, 0)
	k:Box(nil, "Post", 0, 1.9, 0, 0.9, 3.8, 0.9, hex("3b66b5"))
	k:Box(nil, "Stitch", 0, 1.9, -0.47, 0.16, 3.4, 0.1, hex("ffb02e"))
	k:Disc("Top", "Rivet", 0, 4, 0, 1.9, 0.5, hex("e08a4a"), { axis = "Y" })
	k:Disc("Top", "Rivet", 0, 4.35, 0, 1, 0.4, hex("ffc07a"), { axis = "Y" })
end
function Show.Props.Moon(k) -- a small one, asleep, and a hoop of light
	k:Lump(nil, "Moon", 0, 0, 0, 4, hex("cfd6f2"))
	k:Box(nil, "Crater", 0.8, 1.05, -1.7, 0.9, 0.7, 0.4, hex("98a4d0"))
	k:Box(nil, "Crater", 0.3, 2, 0.4, 1.1, 0.2, 1, hex("98a4d0"))
	k:Mirror(function(e)
		k:Box(nil, "Lid", e * 0.66, 0.1, -2.02, 0.85, 0.2, 0.2, hex("3d4575"))
		k:Box(nil, "Blush", e * 1.1, -0.5, -1.95, 0.5, 0.26, 0.2, hex("ffa3c4"))
	end)
	k:Group("Hoop", nil, 0, 0, 0)
	k:Round(10, 3.1, function(_, a, hx, hz) k:Box("Hoop", "Hoop", hx, 0, hz, 2, 0.22, 0.22, SKY, { ry = a, glow = true, shadow = false }) end)
end
function Show.Props.Dots(k) -- the way it would go
	for i = 1, DOTS do
		k:Group("D" .. i, nil, 0, 0, 0)
		k:Box("D" .. i, "Dot", 0, 0, 0, 1, 1, 1, WHITE, { glow = true, shadow = false })
	end
end

function Show.Setup(s)
	s.Fat, s.Belly, s.Noodles, s.Stars = 0, 0, {}, {}
end

local function ease(k) return k * k * (3 - 2 * k) end
local function pop(k) k = math.min(k, 1) - 1 return 1 + 2.7 * k * k * k + 1.7 * k * k end

-- the colour a monster is drawn out in: that of its biggest part
local function colourOf(m)
	local best, c = 0, GREEN
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.5 then
			local v = p.Size.X * p.Size.Y * p.Size.Z
			if v > best then best, c = v, p.Color end
		end
	end
	return c
end

---------------------------------------------------------------- out it goes
function Show.On.Hop(s, at, meal, go)
	s:Free(s.Hole)
	s.Hole = s:Actor("Big")
	local d = V3(s.Hitbox.Position.X - at.X, 0, s.Hitbox.Position.Z - at.Z)
	local size = s.A.Size[meal]
	if s.Hole then s.Hole.Clear = { At = V3(0, 0, 0), R = size + 6 } end -- (whoever stands in the lane under it still sees the fight)
	-- it hangs high over them, and never nearer than FAR to the castle: from your wall you see them under it
	local out = d.Magnitude > 0.5 and -d.Unit or V3(0, 0, -1)
	local over = at + UP * (size + 9) + out * math.max(FAR - d.Magnitude, 0)
	s.Trip = { At = at, Over = over, T0 = s.At, Go = go, Size = size, Meal = meal, R = s.A.Radius[meal],
		Face = d.Magnitude > 0.5 and CFrame.lookAt(V3(), d) * ANG(0, rad(18), 0) or CFrame.identity }
	s:Sound("HoleHop", s:Point("Hole", 0, 4.35, 0))
	s:Burst(s:Point("Hole", 0, 5, 0), { hex("6d97de"), VIOLET }, 6, { Speed = 14, Up = 1.6, Size = 0.5, Life = 0.6 })
end

function Show.On.Eat(s, list, lands, gone, eat)
	local o = s.Trip
	if not o then return end
	o.Eat, o.Till, o.Full = s.At, s.At + eat, #list
	s:Sound("HoleSuck", o.At, { Speed = 1 })
	if o.Meal == 3 then s:Lens(eat + s.A.Quiet + 0.25, { Grey = 0.8, Tint = hex("ebe3ff"), Contrast = 0.1 }) end
	s:Later(eat + 0.1, function() s:Sound("HoleGulp", o.Over) end)
	s.Noodles = {}
	local n = #list
	for i, m in ipairs(list) do
		local root = m.PrimaryPart
		local start = root and root.Position or o.At
		local d = start - o.At
		local r0, a0 = math.max(V3(d.X, 0, d.Z).Magnitude, 3), math.atan2(d.Z, d.X)
		local wait = 0.05 + 0.02 * i
		local slurp = 0.42 + (eat - 0.5) * i / math.max(n, 1) -- when it goes in: one after the other
		local noodle = { Colour = colourOf(m):Lerp(WHITE, 0.12), Name = "Noodle" .. i, Big = math.clamp((root and root.Size.X or 2) * 0.45, 0.7, 1.6) }
		s.Noodles[i] = noodle
		s:Later(slurp, function()
			s:Sound("HoleSlurp", o.Over, { Speed = 0.8 + 0.05 * i })
			o.Gulp = s.At
		end)
		local land = lands[i]
		local out = gone - s.A.Out
		s:Carry(m, gone, function(_, t, h)
			local mouth = o.Mouth or o.Over
			if t < slurp then
				local k = math.clamp((t - wait) / (slurp - wait), 0, 1)
				-- it holds out a while at the end of its noodle, and then it goes all at once
				local e = k ^ 3
				local a = a0 + 1.5 * k + 2 * e
				local r = r0 + (o.Size * 0.8 - r0) * e
				local lift = math.min(k * 3, 1)
				local p = V3(o.At.X + cos(a) * r, start.Y + 3.5 * lift + (o.Over.Y - o.Size * 0.4 - start.Y - 3.5) * e, o.At.Z + sin(a) * r) + V3(o.Over.X - o.At.X, 0, o.Over.Z - o.At.Z) * e
				if k > 0.85 then p = p:Lerp(mouth, ((k - 0.85) / 0.15) ^ 2) end
				noodle.At, noodle.K, noodle.A, noodle.R = p, k, a, r
				-- feet first, its head hangs back
				return CFrame.lookAt(p, mouth) * ANG(rad(-90) * math.min(k * 3, 1), rad(420) * e, 0)
			end
			noodle.At = nil
			local f = (t - out - 0.012 * i) / (s.A.Out - 0.012 * i)
			if f < 0 then return nil end
			f = math.min(f, 1)
			local b = land + UP * 0.6 * h.Size
			return CF(mouth:Lerp(b, f) + UP * (5 + 2 * (i % 3)) * 4 * f * (1 - f)) * ANG(rad(-540) * f, i * 2.4, rad(90) * f)
		end)
	end
end

function Show.On.Squeeze(s)
	local o = s.Trip
	if o then
		s:Ring(o.At, o.R * 0.8, 0.3, VIOLET, 1.2)
		o.Gulp = s.At
	end
end

local function belch(s, o, meal)
	local mouth = o.Mouth or o.Over
	o.Burp = s.At
	s:Sound("HoleBurp", o.Over, { Speed = 1.1 - 0.1 * meal })
	s:Shake(0.35 + 0.2 * meal, 0.35, o.At)
	s:Ring(o.At, o.R, 0.4, WHITE, 2.4)
	s:Ring(o.At, o.R * 0.7, 0.5, GREEN, 1.6)
	s:Burst(mouth, { GREEN, VIOLET, GOLD2 }, 8, { Speed = 30, Up = 0.8, Size = 0.9, Life = 0.8, Ground = o.At.Y })
	s:Dust(o.At + UP, 6, DUST, 3.6)
	return mouth
end

function Show.On.Burp(s, to, fall, meal)
	local o = s.Trip
	if not o then return end
	s.Fat = meal % 3
	local mouth = belch(s, o, meal)
	local star = { A = s:Actor("Star"), From = mouth, To = to, T0 = s.At, D = fall, Size = ({ 1.15, 1.4, 2.3 })[meal], Meal = meal }
	table.insert(s.Stars, star)
	s:Sound("HoleStar", mouth)
end

function Show.On.Star(s, at)
	local st = s.Stars[1]
	local meal = st and st.Meal or 1
	s:Sound("HoleStarHit", at, { Speed = 1.2 - 0.12 * meal })
	s:Shake(0.3 + 0.2 * meal, 0.3, at)
	s:Ring(at, s.A.Star[meal], 0.35, GOLD, 2.6)
	s:Ring(at, s.A.Star[meal] * 0.6, 0.45, WHITE, 1.6)
	s:Burst(at + UP * 2, { GOLD, GOLD2, WHITE }, 8 + 2 * meal, { Speed = 26 + 6 * meal, Up = 1.8, Size = 0.9 + 0.15 * meal, Life = 0.9, Ground = at.Y })
	s:Spark(at + UP * 2, 6, GOLD2, 3)
	if st then st.Hit = s.At end
end

---------------------------------------------------------------- piloted
-- (below it is sl, not g: tools/turrets/model_tests.luau takes g for the groups of the model)
-- s.Sling = { At, From, Moon, Up, Px, Pz = how far back the star is pulled, Kit = { its two Pegs, Star, Moon }, Mine = the pilot's own screen; then Dots, Gold, Way } ;
-- s.Comet = { Way, How, T0, A } the star on its way, Out = when it was over
local function unhook(s)
	local K = s.Kit
	if K then for _, a in pairs(K) do s:Free(a) end end
	s.Kit, s.Sling = nil, nil
	s:Rope("Band")
	if s.Dots then s:Free(s.Dots) end
	s.Dots = nil
end
local function comet(s)
	if s.Comet then s:Free(s.Comet.A) end
	s.Comet = nil
	s:Rope("Track")
end

function Show.On.Sling(s, hole, from, moon, no, wait, meals)
	local P, o = s.A.Pilot, s.Trip
	if o and not o.Stay then -- (it was out by itself)
		s:Free(s.Hole)
		s.Hole, s.Trip, o = nil, nil, nil
	end
	s.Noodles = {}
	local start = o and o.CF
	if not s.Hole then
		s.Hole = s:Actor("Big")
		s:Sound("HoleHop", s:Point("Hole", 0, 4.35, 0))
	elseif start and (o.At - hole).Magnitude > 1 then
		s:Sound("HoleHop", hole, { Speed = 1.2 })
	end
	s.Trip = { Stay = true, At = hole, Over = hole + UP * P.High, T0 = s.At, Go = wait, Meal = meals + 1, Size = P.Size[math.min(meals + 1, #P.Size)], R = P.Rest,
		Face = o and o.Face or CFrame.identity, Start = start, Was = o and o.Now }
	local K = s.Kit
	if not K then
		K = { Left = s:Actor("Peg"), Right = s:Actor("Peg"), Moon = s:Actor("Moon") }
		s.Kit = K
	end
	K.Star = K.Star or s:Actor("Star")
	local was = s.Sling
	s.Sling = { At = hole, From = from, Moon = moon, No = no, T0 = s.At, Up = s.At + wait, Px = 0, Pz = 0, Sx = 0, Sz = 0, Stays = was and (was.From - from).Magnitude < 1, MoonWas = was and was.Moon or s.MoonAt or moon + UP * 30 }
	s.Fat = meals
end

function Show.On.Pull(s, px, pz)
	local sl = s.Sling
	if sl then sl.Px, sl.Pz = px, pz end
end

-- how high it flies at each point of its way: over the roofs, and up to them in good time
local function heights(way, y)
	local up = {}
	for i, q in ipairs(way) do
		up[i] = math.max(Kit.FloorY(V3(q.X, y + 42, q.Z), 60) or y, y) + LIES
	end
	local out = {}
	for i = 1, #way do
		local h = up[i]
		for j = math.max(i - 6, 1), math.min(i + 6, #way) do h = math.max(h, up[j] - (up[j] - y - LIES) * math.max(math.abs(i - j) - 2, 0) / 5) end
		out[i] = h
	end
	return out
end

function Show.On.Fling(s, px, pz)
	local sl, K = s.Sling, s.Kit
	if not sl or not K then return end
	comet(s)
	local way, how = StarOrbit.Way({ Hole = sl.At, From = sl.From, Moon = sl.Moon }, px, pz, s.A.Pilot)
	s.Comet = { Way = way, Up = heights(way, sl.From.Y), How = how, T0 = s.At, A = K.Star, Hole = sl.At, From = sl.From + V3(px, LIES, pz) }
	K.Star = nil
	s.MoonAt = sl.Moon
	sl.Shot, sl.Px, sl.Pz = s.At, 0, 0
	s:Sound("RodSnap", sl.From, { Speed = 0.8 })
	s:Sound("HoleStar", sl.From, { Speed = 1.25 })
	s:Ring(sl.From, 7, 0.25, GOLD2, 1.4)
	s:Spark(sl.From + UP * LIES, 6, GOLD2, 2.4)
end

function Show.On.Pass(s, n)
	local c = s.Comet
	if c and c.At and n > 0 then s:Ring(c.At - UP * (LIES - 0.5), 5 + 0.3 * math.min(n, 10), 0.3, GOLD2, 1) end
end

function Show.On.Gulp(s, list, lands, gone, eat, meals, n, how, well)
	local o = s.Trip
	comet(s)
	if not o or not o.Stay then return end
	o.Meal = math.max(meals, 1)
	o.Burp = nil
	local good = well >= s.A.Pilot.Gold
	s:Ring(o.At, 12, 0.3, GOLD, 2)
	s:Burst(o.Over, { GOLD, GOLD2, WHITE }, how == "Eaten" and 5 or 9, { Speed = 24, Up = 1.4, Size = 0.9, Life = 0.7, Ground = o.At.Y })
	s:Shake(good and 0.5 or 0.25, 0.3, o.At)
	s:Sound("HoleGulp", o.Over)
	Show.On.Eat(s, list, lands, gone, eat)
	o.Gulp = s.At
end

function Show.On.Belch(s)
	local o = s.Trip
	if o and o.Stay and o.Eat then belch(s, o, math.min(o.Meal, 3)) end
end

function Show.On.Away(s, to, fall)
	local o, c = s.Trip, s.Comet
	if not o or not o.Stay then return end
	local from = c and V3(c.Way[#c.Way].X, c.Up[#c.Way], c.Way[#c.Way].Z) or o.Over
	comet(s)
	s:Spark(from, 8, GOLD2, 4)
	local high = to + UP * 150 + (from - to) * 0.8 -- (so far out that it is only a glint, and back it comes)
	table.insert(s.Stars, { A = s:Actor("Star"), From = high, To = to, T0 = s.At, D = fall, Size = 2.3, Meal = 3, Straight = true })
end

function Show.On.Swell(s, seconds)
	local o = s.Trip
	comet(s)
	if not o or not o.Stay then return end
	unhook(s)
	o.Eat, o.Till, o.Burp, o.Swell, o.Full, o.Watch = s.At, nil, nil, seconds, 0, nil
	s.Noodles = {}
	s:Sound("HoleSuck", o.At, { Speed = 1.1 })
	s:Sound("HoleGulp", o.Over, { Speed = 0.8 })
	s:Lens(seconds, { Grey = 0.85, Tint = hex("ebe3ff"), Contrast = 0.1 })
end

function Show.On.Bang(s)
	local o = s.Trip
	if not o or not o.Swell then return end
	local at, R = o.At, s.A.Pilot.Bang
	s:Free(s.Hole)
	s.Hole, s.Trip = nil, nil
	s:Spot("Dark")
	for i = 1, LINES do s:Rope("Line" .. i) end
	for i = 1, 2 do s:Rope("Round" .. i) end
	s.Nova = { A = s:Actor("Star"), At = o.Over, T0 = s.At }
	s:Sound("HoleBurp", at, { Speed = 0.8 })
	s:Sound("HoleStarHit", at, { Speed = 0.7 })
	s:Shake(1, 0.7, at)
	s:Ring(at, R, 0.5, WHITE, 4)
	s:Ring(at, R * 0.8, 0.65, GOLD, 3)
	s:Ring(at, R * 0.55, 0.8, VIOLET, 3)
	s:Burst(o.Over, { WHITE, GOLD, GOLD2, VIOLET, SKY }, 26, { Speed = 58, Up = 1.1, Size = 1.5, Life = 1.2, Ground = at.Y })
	s.Fat = 0
end

function Show.On.Pack(s)
	comet(s)
	unhook(s)
	local o = s.Trip
	if o and o.Stay then -- (home it goes)
		o.Stay, o.Eat, o.Till, o.Swell, o.Burp = nil, nil, nil, nil, s.At - 1
		o.Left = s.At
	end
	s.Fat = 0
end

---------------------------------------------------------------- every frame
-- the lines of the ground that run up into it (k: how far they are pulled)
local function grid(s, o, k, now)
	local r0 = o.Size * 0.95
	local top = o.Over.Y - o.Size * 0.5 - o.At.Y
	local lean = V3(o.Over.X - o.At.X, 0, o.Over.Z - o.At.Z) * k
	for i = 1, LINES do
		if k <= 0.02 then
			s:Rope("Line" .. i)
		else
			local a = i / LINES * math.pi * 2 + now * 0.9
			local pts = {}
			for j = 0, 4 do
				local q = j / 4
				local r = o.R + (r0 - o.R) * (1 - (1 - q) ^ 1.6)
				local b = a + 0.5 * q * k
				pts[j + 1] = V3(o.At.X + cos(b) * r, o.At.Y + 0.25 + top * k * q ^ 2.6, o.At.Z + sin(b) * r) + lean * q ^ 1.6
			end
			s:Rope("Line" .. i, pts, 0.34, 0.3, SKY, true)
		end
	end
	-- and the rounds that make a net of them: they slide up into it
	for i = 1, 2 do
		if k <= 0.02 then
			s:Rope("Round" .. i)
		else
			local q = (now * 0.9 + i / 2) % 1
			local r = o.R + (r0 - o.R) * (1 - (1 - q) ^ 1.6)
			local pts = {}
			for j = 0, 8 do
				local b = j / 8 * math.pi * 2 + now
				pts[j + 1] = V3(o.At.X + cos(b) * r, o.At.Y + 0.25 + top * k * q ^ 2.6, o.At.Z + sin(b) * r) + lean * q ^ 1.6
			end
			s:Rope("Round" .. i, pts, 0.34, 0.34, VIOLET, true)
		end
	end
end

local function away(s, o, now)
	s:Free(s.Hole)
	s.Hole, s.Trip = nil, nil
	grid(s, o, 0, now)
	s:Spot("Dark")
	for i = 1, 12 do s:Rope("Noodle" .. i) end
	s.Noodles = {}
	s.Back = now
end

local function trip(s, dt, now)
	local o, a = s.Trip, s.Hole
	if not o then return end
	local g = s.Groups
	local home, P = s:Home("Hole"), s.A.Pilot
	local small = 1.42 * s.Scale / BUILT * g.Hole.Size
	local cf, size
	local t = now - o.T0
	local leave = o.Left or not o.Stay and o.Burp and o.Burp + 0.75
	local start = o.Start or home
	local full = o.Size / BUILT
	if t < o.Go then -- out
		local k = ease(t / o.Go)
		local far = (start.Position - o.Over).Magnitude
		cf = CF(start.Position:Lerp(o.Over, k) + UP * math.min(far * 0.3, 9) * 4 * k * (1 - k)) * start.Rotation:Lerp(o.Face, k) * ANG(far > 1 and rad(-360) * k or 0, 0, 0)
		size = (o.Was or small) + (full - (o.Was or small)) * k
	elseif leave and now > leave then -- home, dizzy
		local k = ease(math.min((now - leave) / HOME, 1))
		cf = CF(o.Over:Lerp(home.Position, k) + UP * 7 * 4 * k * (1 - k)) * o.Face:Lerp(home.Rotation, k) * ANG(0, rad(360) * k, 0)
		size = full + (small - full) * k
		if k >= 1 then
			away(s, o, now)
			return
		end
	else
		local eating = o.Till and now < o.Till
		local quiet = o.Till and now >= o.Till and not o.Burp
		local bob = quiet and 0 or 0.35 * sin(now * 5)
		local tremble = quiet and 0.22 * sin(now * 60) * math.clamp((now - o.Till) / 0.36, 0, 1) or 0
		cf = CF(o.Over + V3(tremble, bob, 0)) * o.Face * ANG(rad(eating and -20 or 0), 0, rad(eating and 7 * sin(now * 9) or 0))
		local b = o.Burp and now - o.Burp or 9
		if o.Stay and b > 0.5 and b < 9 then o.Eat, o.Till, o.Burp = nil, nil, nil end -- (and it is hungry again)
		if o.Stay and o.CF then -- (it watches the star: over its shoulder, round and round)
			local d, to = (o.Watch or home.Position) - o.Over, home.Position - o.Over
			d, to = V3(d.X, 0, d.Z), V3(to.X, 0, to.Z)
			if not s.Comet and to.Magnitude > 0.5 and d.Magnitude > 0.5 then -- (nothing flies: you see its face)
				local off = math.atan2(to.X * d.Z - to.Z * d.X, to:Dot(d))
				d = ANG(0, -math.clamp(off, -rad(32), rad(32)), 0) * to
			end
			if d.Magnitude > 0.5 then o.Face = o.Face:Lerp(CFrame.lookAt(V3(), d) * ANG(rad(s.Comet and 16 or 28), 0, 0), 1 - math.exp(-14 * dt)) end
		end
		size = full * (quiet and 1 + 0.22 * ease(math.clamp((now - o.Till) / 0.3, 0, 1)) or 1)
		size *= o.Gulp and 1 + 0.07 * math.max(1 - (now - o.Gulp) / 0.12, 0) or 1
		if b < 0.4 then
			size *= 1.22 - 0.42 * sin(math.min(b / 0.4, 1) * math.pi * 0.75)
			cf *= ANG(rad(-16) * (1 - b / 0.4), 0, 0) * CF(0, 0, 1.6 * (1 - b / 0.4))
		end
	end
	if o.Swell then -- (too much: it shakes, and gets bigger and bigger)
		local k = math.clamp((now - o.Eat) / o.Swell, 0, 1)
		size = full * (1 - 0.25 * sin(math.min(k * 3, 1) * math.pi) + 1.1 * k * k * k)
		cf += V3(sin(now * 71), sin(now * 57), sin(now * 63)) * 0.7 * k
	end
	o.CF, o.Now = cf, size
	o.Mouth = cf * V3(0, -0.36 * BUILT * size, -1.1 * BUILT * size)
	local pull = o.Eat and math.clamp((now - o.Eat) / 0.25, 0, 1) * (o.Burp and math.clamp(1 - (now - o.Burp) / 0.12, 0, 1) or 1) or 0
	if o.Stay then pull = math.max(pull, 0.16 * math.clamp(t / o.Go, 0, 1)) end -- (the ground is bent all the time)
	grid(s, o, pull, now)
	if o.Eat and pull > 0 then s:Spot("Dark", o.At, o.R * (0.3 + 0.7 * pull), DEEP, 0.35) else s:Spot("Dark") end
	-- the noodles: from its mouth round to the monster, which hangs on the end
	for _, n in ipairs(s.Noodles) do
		if n.At and n.K > 0.02 then
			local pts = {}
			for j = 0, 3 do
				local q = j / 3
				local p = n.At:Lerp(o.Mouth, q)
				local swing = sin(q * math.pi)
				pts[j + 1] = p + V3(sin(n.A + 1.4), 0, -cos(n.A + 1.4)) * n.R * 0.22 * swing + UP * (0.9 * sin(q * 9 - now * 26) - 1.2) * swing
			end
			s:Rope(n.Name, pts, n.Big * (1.15 - 0.4 * n.K), n.Big * 0.7, n.Colour)
		else
			s:Rope(n.Name)
		end
	end
	if not a then return end
	a.CF, a.Size = cf, size
	local ga = a.Groups
	ga.Halo.CF = ANG(0, 0, now * 2.4)
	ga.Disc.CF = ANG(rad(-27), 0, rad(-9)) * ANG(0, now * (o.Eat and not o.Burp and 9 or 3), 0)
	-- its face: it chews, it holds its breath, it burps
	local b = o.Burp and now - o.Burp or 9
	local eating, quiet = o.Till and now < o.Till, o.Till and now >= o.Till and not o.Burp
	ga.Mouth.Size = b < 0.45 and 3.2 or eating and 1.7 + 0.6 * sin(now * 30) or quiet and 0.35 or 1
	ga.Eyes.Size = quiet and 1.25 or b < 0.45 and 0.8 or 1
	ga.Eyes.Long = (eating or b < 0.45) and 0.3 or nil
end

local function stars(s, now)
	for i = #s.Stars, 1, -1 do
		local st = s.Stars[i]
		local k = (now - st.T0) / st.D
		if st.Hit and now > st.Hit + 0.35 or k > 1.6 then
			s:Free(st.A)
			table.remove(s.Stars, i)
		elseif st.A then
			local f = math.clamp(k, 0, 1)
			local p = st.From:Lerp(st.To + UP * 1.6 * st.Size, st.Straight and f * f or f) + UP * (st.Straight and 0 or 13) * 4 * f * (1 - f)
			st.A.Size = st.Size * math.min(0.3 + k * 4, 1) * (st.Hit and 1 + 0.5 * sin(math.min((now - st.Hit) / 0.35, 1) * math.pi * 1.2) or 1)
			st.A.CF = CF(p) * (s.Trip and s.Trip.Face or CFrame.identity) * ANG(0, 0, st.Hit and 0 or now * 11)
			if not st.Hit and (st.Next or 0) <= now then
				st.Next = now + 0.07
				s:Cube(p, 0.8 * st.Size ^ 0.5, i % 2 == 0 and GOLD or GOLD2, 0.35, { Speed = 0 })
			end
		end
	end
end

-- a point of a star's way, x points along it (1 = the first)
local function along(way, x)
	local i = math.clamp(math.floor(x), 1, #way)
	local a, b = way[i], way[math.min(i + 1, #way)]
	local f = math.clamp(x - i, 0, 1)
	return a.X + (b.X - a.X) * f, a.Z + (b.Z - a.Z) * f
end

-- the elastic, the star in it, and the moon
local function sling(s, dt, now)
	local sl, K, P = s.Sling, s.Kit, s.A.Pilot
	if not sl or not K then return end
	local k = math.clamp((now - sl.T0) / math.max(sl.Up - sl.T0, 0.01), 0, 1)
	-- (somebody else's comes in steps)
	local f = sl.Mine and 1 or 1 - math.exp(-16 * dt)
	sl.Sx, sl.Sz = sl.Sx + (sl.Px - sl.Sx) * f, sl.Sz + (sl.Pz - sl.Sz) * f
	local out = sl.From - sl.At
	out = V3(out.X, 0, out.Z).Unit
	local side = V3(-out.Z, 0, out.X)
	local pulled = math.sqrt(sl.Sx * sl.Sx + sl.Sz * sl.Sz) / P.Pull
	local top, far = sl.From + UP * LIES, V3(sl.Sx, 0, sl.Sz)
	-- the pegs come up out of the ground, and lean over to where it is pulled
	local ends = {}
	for i, a in ipairs({ K.Left or false, K.Right or false }) do
		local q = i == 1 and -1 or 1
		local lean = far * 0.05 * pulled
		local cf = CF(sl.From + side * PEG * q + UP * ((sl.Stays and 1 or pop(k)) - 1) * 4.5) * ANG(rad(lean.Z * 14), 0, rad(-lean.X * 14))
		if a then a.CF, a.Size = cf, 1 end
		ends[i] = cf * V3(0, 4, 0)
	end
	local at = top + far
	local twang = sl.Shot and now - sl.Shot or 9
	if sl.Shot then at = top + out * 3 * sin(twang * 46) * math.exp(-6 * twang) end
	s:Rope("Band", (k > 0.7 or sl.Stays) and { ends[1], at - side * 1.3, at + side * 1.3, ends[2] } or nil, 0.95 - 0.35 * pulled, nil, GOLD, true)
	local star = K.Star
	if star then
		star.Size = 1.15 * pop(k) * (1 + 0.06 * sin(now * 7)) * (1 + 0.2 * pulled)
		star.CF = CF(at + UP * 14 * (1 - k) ^ 2) * ANG(0, now * 1.4, 0) * ANG(rad(-50), 0, now * (1 + 5 * pulled))
	end
	if K.Moon then
		local p = sl.MoonWas:Lerp(sl.Moon, k * k * (3 - 2 * k))
		K.Moon.CF = CF(p + UP * (6.5 + 0.5 * sin(now * 1.7))) * CFrame.lookAt(V3(), out).Rotation * ANG(rad(24), 0, rad(8) * sin(now))
		K.Moon.Size = 0.72 * s.Scale
		K.Moon.Groups.Hoop.CF = ANG(rad(20), now * 1.3, 0)
	end
	local o = s.Trip
	if o then o.Watch = at end
	-- the way it would go: only for whoever aims it
	if sl.Way and sl.Mine then
		s.Dots = s.Dots or s:Actor("Dots")
		local a = s.Dots
		if a then
			a.CF, a.Size = CF(sl.At), 1
			local n = #sl.Way
			for i = 1, DOTS do
				local d = a.Groups["D" .. i]
				local q = (i - 1 + (now * 3) % 1) / DOTS -- (they run along it)
				if q < 1 then
					local x, z = along(sl.Way, 1 + q * (n - 1))
					d.CF = CF(x - sl.At.X, LIES + sl.From.Y - sl.At.Y, z - sl.At.Z) * ANG(0, now * 2 + i, 0)
					d.Size = (sl.Gold and 1.5 or 1.15) * (1 - 0.6 * q)
				else d.Size = 0 end
			end
			if sl.WasGold ~= sl.Gold then
				sl.WasGold = sl.Gold
				s:Colour("Dot", sl.Gold and GOLD or WHITE, a)
			end
		end
	elseif s.Dots then
		s:Free(s.Dots)
		s.Dots = nil
		sl.WasGold = nil
	end
end

-- the star on its way, and the flower it draws
local function flies(s, now)
	local c = s.Comet
	if not c or not c.A then return end
	local x = 1 + (now - c.T0) / StarOrbit.Every
	local n = #c.Way
	local over = x - n
	local px, pz = along(c.Way, x)
	local i0 = math.clamp(math.floor(x), 1, n)
	local p = V3(px, c.Up[i0] + (c.Up[math.min(i0 + 1, n)] - c.Up[i0]) * math.clamp(x - i0, 0, 1), pz)
	local o = s.Trip
	if over > 0 then
		if c.How == "Off" then
			local a, b = c.Way[math.max(n - 2, 1)], c.Way[n]
			p += V3(b.X - a.X, 2, b.Z - a.Z) * over / 2
		elseif o then p = o.Over end
	end
	c.A.Size = (over > 0 and math.max(1 - over * 0.12, 0) or 1) * 1.35
	c.A.CF = CF(p) * ANG(0, now * 2, 0) * ANG(rad(-50), 0, now * 14)
	c.At = p
	if o then o.Watch = p end
	local pts, last = { c.From }, math.min(x, n)
	local gap = math.max(n / TRACK, 1)
	local i = 1
	while i < last do
		local j = math.floor(i)
		pts[#pts + 1] = V3(c.Way[j].X, c.Up[j], c.Way[j].Z)
		i += gap
	end
	pts[#pts + 1] = p
	s:Rope("Track", pts, 0.5, 1.3, HOT, true)
	if (c.Next or 0) <= now and over < 0 then
		c.Next = now + 0.05
		s:Cube(p, 0.9, c.Odd and GOLD or GOLD2, 0.4, { Speed = 3 })
		c.Odd = not c.Odd
	end
end

local function nova(s, now)
	local v = s.Nova
	if not v then return end
	local k = (now - v.T0) / 0.5
	if k >= 1 or not v.A then
		s:Free(v.A)
		s.Nova = nil
		return
	end
	v.A.Size = 7 * (k < 0.3 and k / 0.3 or 1 - ((k - 0.3) / 0.7) ^ 2)
	v.A.CF = CF(v.At) * ANG(rad(-50), 0, now * 5)
end

function Show.Step(s, dt, now)
	sling(s, dt, now)
	flies(s, now)
	trip(s, dt, now)
	stars(s, now)
	nova(s, now)
	-- at home
	local g, sc = s.Groups, s.Scale
	s.Belly += (s.Fat - s.Belly) * math.min(dt * 5, 1)
	local heavy = s.Belly
	local back = s.Back and now - s.Back or 9
	local land = back < 0.4 and sin(back / 0.4 * math.pi) * (1 - back) or 0
	g.Pocket.CF = CF(0, -0.05 * sc * heavy - 0.14 * sc * land, 0) * ANG(0, 0, s.Trip and 0 or rad(1.5) * sin(now * 2.2)) -- (nobody home: it hangs still)
	g.Pocket.Size = 1 + 0.035 * heavy + 0.05 * land
	g.Pocket.Long = g.Pocket.Size * (1 - 0.06 * heavy - 0.1 * land)
	local shown = s.Trip == nil and 1 or 0
	local size = (0.94 + 0.1 * heavy) * shown
	local up = 0.1 * sin(now * 2.6) - 0.05 * heavy - 0.4 * land
	g.Hole.Size, g.Halo.Size, g.Eyes.Size, g.Mouth.Size = size, size, size, size
	g.Hole.CF = CF(0.12 * sin(now * 1.7) * sc, up * sc, 0) * ANG(0, rad(16) * sin(now * 1.1), rad(4) * sin(now * 2.2))
	g.Halo.CF = ANG(0, 0, now * 1.6)
	if shown == 1 then
		g.Eyes.Long = now % 3.4 < 0.12 and 0.12 or back < 0.5 and 0.3 or nil
		g.Mouth.Size = size * (1 + 0.3 * sin(now * 3))
	end
	g.Orbit.CF = CF(0, 0.12 * sin(now * 1.9) * sc, 0) * ANG(rad(8), now * (0.9 + 0.3 * heavy), rad(5))
end

function Show.Cleanup(s)
	comet(s)
	unhook(s)
	if s.Nova then s:Free(s.Nova.A) end
	s.Nova = nil
	if s.Trip then away(s, s.Trip, 0) end
	for _, st in ipairs(s.Stars) do s:Free(st.A) end
	s.Stars = {}
end

return Show
