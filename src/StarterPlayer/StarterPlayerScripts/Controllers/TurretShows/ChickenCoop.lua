-- Chicken Coop: the hatch bangs open, a furious chicken hops out in a cloud of feathers, runs at a monster and pecks it. Trodden
-- down it goes up in feathers and leaves an egg with a fuse, which swells and bursts: yolk everywhere. The hen on the roof bosses them on.
-- From the act (Services.Acts.ChickenCoop): Hop(no, from, to, seconds); Run(no, from, a monster or its home, speed, seconds);
--   Egg(no, where, seconds till it goes off); Bang(where, how wide, monsters hit).
-- Piloted (Act.Pilot): Rush(points, seconds to the first, seconds along them): four hens tear along the corn, an egg plops out at every point, and at the
--   end they throw themselves flat; Crack(how many, seconds from bang to bang): it goes off egg by egg, and the hens go flying.
local Walkers = require(script.Parent.Parent.TurretFx.Walkers)
local FEATHER = { Color3.fromHex("fdf8ec"), Color3.fromHex("e6dcc8"), Color3.fromHex("ffffff") }
local YOLK = { Color3.fromHex("ffc62e"), Color3.fromHex("fff3df"), Color3.fromHex("ff9a1f") }
local HAY = Color3.fromHex("e9d79a")
local ANG, CF, rad, sin = CFrame.Angles, CFrame.new, math.rad, math.sin
local SIZE = 1.15 -- of a chicken
local EGG = 1.6

local Show = { On = {}, Props = {} }

function Show.Props.Hen(k)
	local WHITE, SHADE, BEAK, COMB = FEATHER[1], FEATHER[2], Color3.fromHex("ffb02e"), Color3.fromHex("e8392f")
	k:Box(nil, "HenBody", 0, 1, 0.1, 0.95, 0.85, 1.15, WHITE)
	k:Box(nil, "HenTail", 0, 1.5, 0.72, 0.6, 0.65, 0.28, SHADE, { rx = 28 })
	k:Mirror(function(s)
		local w = k:Group(s > 0 and "WingR" or "WingL", nil, s * 0.48, 1.25, 0.1)
		k:Box(w, "HenWing", s * 0.56, 1, 0.15, 0.16, 0.55, 0.8, SHADE)
		local l = k:Group(s > 0 and "LegR" or "LegL", nil, s * 0.24, 0.65, 0.1)
		k:Box(l, "HenLeg", s * 0.24, 0.35, 0.1, 0.15, 0.6, 0.15, BEAK)
		k:Box(l, "HenFoot", s * 0.24, 0.07, -0.08, 0.34, 0.14, 0.5, BEAK)
	end)
	k:Group("Neck", nil, 0, 1.3, -0.35)
	k:Box("Neck", "HenHead", 0, 1.75, -0.45, 0.7, 0.85, 0.66, WHITE)
	k:Box("Neck", "HenBeak", 0, 1.75, -0.92, 0.32, 0.26, 0.36, BEAK)
	k:Box("Neck", "HenComb", 0, 2.28, -0.45, 0.2, 0.36, 0.56, COMB)
	k:Mirror(function(s)
		k:Box("Neck", "HenEye", s * 0.2, 1.95, -0.8, 0.16, 0.16, 0.04, k.C.Ink)
		k:Box("Neck", "HenBrow", s * 0.2, 2.08, -0.81, 0.32, 0.09, 0.08, k.C.Ink, { rz = s * 26 })
	end)
end

function Show.Props.Egg(k)
	k:Lump(nil, "BombEgg", 0, 0, 0, 1.1, FEATHER)
	k:Box(nil, "BombBand", 0, 0, 0, 1.16, 0.22, 1.16, Color3.fromHex("ff8a2b"))
	k:Box(nil, "BombFuse", 0.05, 0.7, 0, 0.12, 0.4, 0.12, k.C.Ink, { rz = -14 })
end

function Show.Props.Corn(k)
	local Y, D = Color3.fromHex("ffc62e"), Color3.fromHex("ff9a1f")
	for i, e in ipairs({ { -0.4, 0.22, 0.2, 0.5 }, { 0.38, 0.24, 0.1, 0.55 }, { 0, 0.22, -0.4, 0.5 }, { 0.02, 0.6, 0.02, 0.5 } }) do
		k:Box(nil, "Grain", e[1], e[2], e[3], e[4], e[4] * 0.85, e[4], i % 2 == 0 and D or Y, { ry = i * 34 })
	end
end

local function hop(t, hz, high) return math.abs(sin(t * hz * math.pi)) * high end

-- a chicken: runs like mad with its wings out, or pecks
local function pose(s, w, a, now)
	local g = a.Groups
	if w.Moving then
		local step = w.Way * 1.5
		g.LegL.CF, g.LegR.CF = ANG(rad(55) * sin(step), 0, 0), ANG(rad(-55) * sin(step), 0, 0)
		local flap = rad(62 + 24 * sin(now * 34))
		g.WingL.CF, g.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
		g.Neck.CF = ANG(rad(-16 + 9 * sin(step * 2)), 0, 0)
		return CF(0, 0.22 * math.abs(sin(step)) * a.Size, 0) * ANG(rad(-13), 0, rad(7) * sin(step))
	end
	g.LegL.CF, g.LegR.CF = CFrame.identity, CFrame.identity
	if not w.There then -- (its monster died: it looks for the next)
		g.Neck.CF = ANG(0, rad(35) * sin(now * 9), 0)
		return nil
	end
	-- one peck every PeckEvery seconds, from when it got there
	local k = (now - w.Since) / s.A.PeckEvery % 1
	local down = k < 0.3 and sin(k / 0.3 * math.pi) or 0
	if down > 0.7 and not w.Pecking then
		w.Pecking = true
		local at = w.At + w.Dir * 1.2 * a.Size + Vector3.new(0, 1.7 * a.Size, 0)
		s:Burst(at, FEATHER, 1, { Speed = 5, Size = 0.22, Life = 0.5 })
		s:Sound("HenPeck", at)
	elseif down == 0 then
		w.Pecking = false
	end
	g.Neck.CF = ANG(rad(-58) * down, 0, 0) * CF(0, 0.12 * down, 0)
	local flap = rad(14 + 60 * down)
	g.WingL.CF, g.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
	return CF(0, hop(k, 1, 0.5) * a.Size, -0.35 * down * a.Size) * ANG(rad(-20) * down, 0, 0)
end

function Show.Setup(s)
	s.Hens = Walkers.New(s, "Hen", { Size = SIZE, Reach = s.A.Reach, Pose = function(w, a, now) return pose(s, w, a, now) end,
		OnHome = function(w) s:Dust(w.At, 3, HAY, 0.8) end })
	s.Hops = {}
end

-- the hatch bangs open, the hen on the roof crows
local function crow(s)
	local g = s.Groups
	s:Play("Door", 0.7, function(k) g.Door.CF = ANG(rad(-115) * math.min(k / 0.1, 1) * (1 - math.clamp((k - 0.6) / 0.4, 0, 1)), 0, 0) end)
	s:Play("Crow", 0.6, function(k)
		local up = sin(k * math.pi)
		g.Neck.CF = CF(0, 0.12 * up * s.Scale, 0) * ANG(rad(24) * up, 0, 0)
		local flap = rad(70) * up * (0.75 + 0.25 * sin(k * 40))
		g.WingL.CF, g.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
	end)
end

function Show.On.Hop(s, no, from, to, seconds)
	s:Sound("HenAngry", from, { Speed = 0.95 + no % 4 * 0.06 })
	crow(s)
	s:Burst(from, FEATHER, 3, { Speed = 6, Size = 0.3 })
	-- it flutters down
	local a = s:Actor("Hen", SIZE)
	if not a then return end
	s.Hops[a] = true
	local high = 2.2 + 0.1 * (from - to).Magnitude
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local look = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	s:Play("Hop" .. no, seconds, function(k)
		local p = from:Lerp(to, k)
		p = Vector3.new(p.X, from.Y + (to.Y - from.Y) * k * k + 4 * high * k * (1 - k) * (1 - k), p.Z)
		local t = k * seconds
		a.CF = CFrame.lookAt(p, p + look) * ANG(rad(20) * sin(t * 9), 0, rad(10) * sin(t * 13))
		a.Size = SIZE * s.Scale * math.min(0.55 + k * 2, 1)
		local flap = rad(60 + 45 * sin(t * 42))
		a.Groups.WingL.CF, a.Groups.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
		a.Groups.LegL.CF, a.Groups.LegR.CF = ANG(rad(40) * sin(t * 30), 0, 0), ANG(rad(-40) * sin(t * 30), 0, 0)
	end, function()
		s.Hops[a] = nil
		s:Free(a)
		s:Dust(to, 3, HAY, 0.9)
	end)
end

function Show.On.Run(s, no, from, to, speed, seconds)
	s.Hens:Go(no, from, to, speed, seconds)
end

function Show.On.Egg(s, no, at, fuse)
	s.Hens:Drop(no)
	local up = Vector3.new(0, 0.55 * EGG * s.Scale, 0)
	s:Burst(at + up * 2, FEATHER, 7, { Speed = 8, Size = 0.34, Ground = at.Y })
	s:Dust(at, 3, FEATHER[1], 1)
	s:Sound("HenDown", at)
	local a = s:Actor("Egg", EGG)
	if not a then return end
	s:Play("Egg" .. no, fuse, function(k)
		local t = k * fuse
		local wild = 0.35 + k * 0.65
		a.CF = CF(at + up) * ANG(rad(16) * wild * sin(t * 34), 0, rad(20) * wild * sin(t * 27))
		a.Size = EGG * s.Scale * (1 + 0.42 * k * k + 0.08 * sin(t * 40) * k)
	end, function() s:Free(a) end)
	for i = 0, 2 do
		s:Later(i * fuse / 3, function() s:Spark(at + up * 2.4, 2, YOLK[3], 0.6) end)
	end
end

function Show.On.Bang(s, at, wide, _)
	s:Burst(at + Vector3.new(0, 0.8, 0), YOLK, 13, { Speed = 15, Size = 0.72, Ground = at.Y })
	s:Dust(at + Vector3.new(0, 1, 0), 8, YOLK[1], 2.2)
	s:Dust(at, 5, YOLK[2], 1.4)
	s:Ring(at, wide, 0.3, YOLK[1], 1)
	s:Sound("EggBang", at)
end

---------------------------------------------------------------- piloted: a line of eggs (Act.Pilot)
-- s.Line = { Eggs (points), T0 (they set off), Out, Along (seconds), Hens, Shells, Went (it goes off since), Gap }
local CORN = Color3.fromHex("ffc62e")
local FLAT = 0.32 -- a hen that has thrown herself flat is so high

local function clear(s, L)
	for _, h in pairs(L.Hens) do s:Free(h) end
	for _, e in pairs(L.Shells) do s:Free(e) end
	if s.Line == L then
		s.Line = nil
		if not s.Drawing then Show.Corn(s) end
	end
end

function Show.On.Rush(s, eggs, out, along)
	if s.Line then clear(s, s.Line) end
	local L = { Eggs = eggs, T0 = os.clock(), Out = out, Along = along, Hens = {}, Shells = {}, Popped = {}, From = s:Point("Head", 0, 2.4, -2.4) }
	s.Line = L
	crow(s)
	s:Sound("HenAngry", L.From, { Speed = 1.15, Volume = 1.2 })
	s:Burst(L.From, FEATHER, 6, { Speed = 8, Size = 0.3 })
	for i = 1, s.A.Pilot.Hens do L.Hens[i] = s:Actor("Hen", SIZE * s.A.Pilot.Big) end
end

function Show.On.Crack(s, _, gap)
	local L = s.Line
	if L and not L.Went then L.Went, L.Gap = os.clock(), gap end
end

-- a line of corn over the ground, a little heap at every point (its pilot's client draws the one they are drawing with this too): points; from = the
-- first heap that is still there (nil: no line)
function Show.Corn(s, points, from: number?, wide: number?)
	local heaps = s.Heaps or {}
	s.Heaps = heaps
	for i = 1, math.max(#heaps, points and s.A.Pilot.Most or 0) do
		local at = points and i >= (from or 1) and points[i]
		local h = heaps[i]
		if at then
			h = h or s:Actor("Corn", 1)
			heaps[i] = h or false
			if h then
				h.Born = h.CF and h.Born or os.clock()
				h.Size = 1.5 * s.Scale * (1 + 0.6 * math.max(1 - (os.clock() - h.Born) / 0.15, 0))
				h.CF = CF(at) * ANG(0, i * 1.7, 0)
			end
		elseif h then
			s:Free(h)
			heaps[i] = false
		end
	end
	local list = {}
	for i = from or 1, points and #points or 0 do table.insert(list, points[i] + Vector3.new(0, 0.12, 0)) end
	s:Rope("Corn", #list > 1 and list or nil, wide or 0.4, wide or 0.4, CORN, true)
end

-- the place `far` points along the line, and the way it looks there
local function on(eggs, far)
	local i = math.clamp(math.floor(far), 0, #eggs - 2)
	local a, b = eggs[i + 1], eggs[i + 2]
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	return a:Lerp(b, math.clamp(far - i, 0, 1)), d.Magnitude > 0.01 and d.Unit or Vector3.zAxis
end

local function hen(s, L, h, i, now)
	local P, eggs, g = s.A.Pilot, L.Eggs, h.Groups
	local k = SIZE * P.Big * s.Scale
	local t = now - L.T0 - (i - 1) * P.Apart
	h.Size = k
	if L.Went then
		-- the last egg goes off under them
		local last = now - L.Went - (#eggs - 1) * L.Gap
		if last > 0 then
			h.Boom = h.Boom or now
			local e = (now - h.Boom) / 0.7
			if e >= 1 or not h.CF then
				if h.CF then s:Burst(h.CF.Position, FEATHER, 4, { Speed = 7, Size = 0.32 }) end
				s:Free(h)
				L.Hens[i] = nil
				return
			end
			local a = i * 2.3
			local at = L.Lie[i] + Vector3.new(math.cos(a) * 7 * e, 15 * e * (1 - e) * 1.5 + e, math.sin(a) * 7 * e)
			h.CF = CF(at) * ANG(e * 11, a, e * 8)
			local flap = rad(80 + 40 * sin(now * 50))
			g.WingL.CF, g.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
			return
		end
	end
	if t < 0 then
		h.CF = nil
		return
	end
	local a, dir = on(eggs, 0)
	if t < L.Out then
		-- out of the hatch, wings going, straight onto the line
		local e = t / L.Out
		local p = L.From:Lerp(a, e) + Vector3.new(0, 4 * (3 + 0.1 * (L.From - a).Magnitude) * e * (1 - e), 0)
		local to = Vector3.new(a.X - L.From.X, 0, a.Z - L.From.Z)
		h.CF = CFrame.lookAt(p, p + (to.Magnitude > 0.1 and to.Unit or dir)) * ANG(rad(22) * sin(t * 30), 0, 0)
		local flap = rad(60 + 45 * sin(t * 42))
		g.WingL.CF, g.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
		return
	end
	-- along it like mad; those at the end lie down behind each other
	local ends = #eggs - 1
	local far = (t - L.Out) / math.max(L.Along, 0.05) * ends
	local stop = ends + (P.Hens - i) * 0.42
	if far < stop then
		local p
		p, dir = on(eggs, far)
		local w = far * P.Gap * 1.5
		h.CF = CFrame.lookAt(p, p + dir) * CF(0, 0.3 * math.abs(sin(w)) * k, 0) * ANG(rad(-14), 0, rad(9) * sin(w))
		if far > ends then h.CF += dir * (far - ends) * P.Gap end
		g.LegL.CF, g.LegR.CF = ANG(rad(60) * sin(w), 0, 0), ANG(rad(-60) * sin(w), 0, 0)
		local flap = rad(62 + 24 * sin(now * 34))
		g.WingL.CF, g.WingR.CF = ANG(0, 0, -flap), ANG(0, 0, flap)
		g.Neck.CF = ANG(rad(-14 + 10 * sin(w * 2)), 0, 0)
		return
	end
	L.Lie = L.Lie or {}
	if not L.Lie[i] then
		local p
		p, dir = on(eggs, ends)
		L.Lie[i] = p + dir * (stop - ends) * P.Gap + Vector3.new(-dir.Z, 0, dir.X) * (i % 2 == 0 and 0.8 or -0.8)
		h.Down, h.Way = now, dir
		s:Dust(L.Lie[i], 2, HAY, 0.8)
	end
	-- flat on her belly, wings over her head, peeping
	local e = math.min((now - h.Down) / 0.12, 1)
	h.CF = CFrame.lookAt(L.Lie[i], L.Lie[i] + h.Way) * CF(0, -FLAT * k * e + 0.05 * sin(now * 40 + i), 0)
	g.LegL.CF, g.LegR.CF = ANG(rad(80) * e, 0, 0), ANG(rad(80) * e, 0, 0)
	g.WingL.CF, g.WingR.CF = ANG(rad(-70) * e, 0, rad(-40) * e), ANG(rad(-70) * e, 0, rad(40) * e)
	g.Neck.CF = ANG(rad(-48) * e + rad(16) * math.max(sin(now * 5 + i * 1.7), 0), 0, 0)
end

local function line(s, L, now)
	local P, eggs = s.A.Pilot, L.Eggs
	for i = 1, P.Hens do if L.Hens[i] then hen(s, L, L.Hens[i], i, now) end end
	-- the corn that is still there
	local first = (now - L.T0 - L.Out) / math.max(L.Along, 0.05) * (#eggs - 1)
	if not s.Drawing then Show.Corn(s, first < #eggs - 1 and eggs or nil, math.max(math.floor(first) + 2, 1)) end
	-- the eggs: out of the last hen, wobbling, gone
	local behind = first - (P.Hens - 1) * P.Apart * P.Run / P.Gap
	local big = EGG * P.Big * s.Scale
	local up = 0.55 * big
	local left = false
	for i, at in ipairs(eggs) do
		local gone = L.Went and now >= L.Went + (i - 1) * L.Gap
		if gone and not L.Popped[i] then
			L.Popped[i] = true
			s:Free(L.Shells[i])
			L.Shells[i] = nil
			s:Burst(at + Vector3.new(0, 0.8, 0), YOLK, 6, { Speed = 14, Size = 0.66, Ground = at.Y })
			s:Dust(at + Vector3.new(0, 1, 0), 3, YOLK[1], 2)
			s:Sound("EggBang", at, { Speed = 0.9 + 0.04 * i })
			if i % 3 == 1 or i == #eggs then s:Ring(at, P.Radius, 0.28, YOLK[1], 1) end
		elseif not gone then
			left = true
			if behind >= i - 1 and not L.Shells[i] and L.Shells[i] ~= false then
				L.Shells[i] = s:Actor("Egg", EGG * P.Big) or false
				if L.Shells[i] then L.Shells[i].Born = now end
				s:Sound("HenPeck", at, { Speed = 0.8 + 0.05 * i })
			end
			local a = L.Shells[i]
			if a then
				local age = now - a.Born
				local pop = math.min(age / 0.16, 1)
				local wild = math.clamp((now - L.T0 - L.Out - L.Along) / P.Wait, 0, 1)
				a.CF = CF(at + Vector3.new(0, up + 1.6 * pop * (1 - pop) * 4 * s.Scale, 0)) * ANG(rad(6 + 18 * wild) * sin(now * (9 + 26 * wild) + i), 0, rad(6 + 18 * wild) * sin(now * (8 + 21 * wild) + i * 2))
				a.Size = big * (0.4 + 0.6 * pop) * (1 + 0.3 * wild * wild)
			end
		end
	end
	if not left and next(L.Hens) == nil then clear(s, L) end
	if not L.Went and now > L.T0 + L.Out + L.Along + P.Wait + 1.5 then clear(s, L) end -- (nobody said that it went off)
end

function Show.Cleanup(s)
	if s.Line then clear(s, s.Line) end
	Show.Corn(s)
end

function Show.Step(s, dt, now)
	s.Hens:Step(dt, now)
	if s.Line then line(s, s.Line, now) end
	if s.Plays.Crow then return end
	-- she glares left and right, in jerks, and shifts from foot to foot
	local g = s.Groups
	local n = math.floor(now * 1.4)
	local k = math.min((now * 1.4 - n) * 7, 1)
	local function look(i) return rad(({ 0, 32, 14, -30, -8, 24, -26 })[i % 7 + 1]) end
	g.Neck.CF = ANG(0, look(n) + (look(n + 1) - look(n)) * k, 0)
	g.Head.CF = ANG(0, 0, rad(2.5) * sin(now * 3))
	g.WingL.CF, g.WingR.CF = ANG(0, 0, rad(-4 - 3 * sin(now * 5))), ANG(0, 0, rad(4 + 3 * sin(now * 5)))
end

return Show
