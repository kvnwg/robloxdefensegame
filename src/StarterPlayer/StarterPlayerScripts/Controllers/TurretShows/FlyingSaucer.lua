-- Flying Saucer: the little saucer over the alien's head sets off, and by the time it is over the lane it is forty-two studs wide. Beam on,
-- and up go the monsters, paddling, to hang in a ring under it. Out of its belly comes a rubber hammer, two prongs or a camera. Then
-- it lets go of them. Now and then a cow falls out too, chews a while where it landed, and is fetched again.
-- From the act (Services.Acts.FlyingSaucer): Fly, Beam, Cow, Home, and the state Away (listed there). Somebody flies it: TurretFx.SaucerRide.
local SaucerRide = require(script.Parent.Parent.TurretFx.SaucerRide)
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local UP = Vector3.yAxis

local function hex(h) return Color3.fromHex(h) end
local SKIN, HULL, HULL2, RIM = hex("b592ff"), hex("dfe8f2"), hex("b4c3d8"), hex("ff6f61")
local MINT, GLASS, BULB, INK = hex("6fe8c8"), hex("a8f4ff"), hex("ffe27a"), hex("2b2a33")
local VOLT, WHITE = hex("8ff6ff"), hex("ffffff")
local DUST = hex("e2d6b8")

local WIDE, SMALL = 42, 0.2     -- studs it is wide out there, and how small it is over the turret
local HIGH = 27                 -- studs its middle hangs over the lane
local HANGS = 9.5               -- studs under it they hang
local TOOLS = { "Hammer", "Prongs", "Camera" }
local FALLS, GRAZES, FETCH = 0.6, 2.3, 0.7 -- the cow, seconds each

local CROP, CROPS = hex("e6d27a"), 6 -- the circle it leaves in the grass, and for how many seconds

local Show = { On = {}, Props = {} }

---------------------------------------------------------------- the props (in studs)
function Show.Props.Saucer(k)
	k:Disc(nil, "Lens", 0, -4.3, 0, 9.5, 0.8, BULB, { glow = true })
	k:Disc(nil, "Belly2", 0, -3.7, 0, 15, 1.2, INK)
	k:Disc(nil, "Belly", 0, -2.3, 0, 26, 2.2, HULL2)
	k:Disc(nil, "Hull", 0, -0.2, 0, WIDE - 2, 2.4, HULL)
	k:Disc(nil, "Rim", 0, 0, 0, WIDE, 1.2, RIM)
	k:Disc(nil, "Deck", 0, 1.9, 0, 27, 2.2, HULL)
	k:Disc(nil, "DeckRim", 0, 3.3, 0, 19, 1, HULL2)
	k:Ball(nil, "Glass", 0, 4.9, 0, 17, GLASS, { transp = 0.72 })
	k:Group("Pilot", nil, 0, 3.6, 0)
	k:Box("Pilot", "PFace", 0, 6, 0, 4.4, 3.2, 3.8, SKIN)
	k:Box("Pilot", "PBrow", 0, 8.7, 0, 7.6, 3.8, 5.4, SKIN)
	k:Mirror(function(s) k:Box("Pilot", "PEye", s * 1.85, 8.2, -2.7, 2.5, 3, 0.6, INK, { rz = s * 14 }) end)
	k:Group("Bulbs", nil, 0, 0, 0)
	k:Round(10, 20, function(_, _, x, z) k:Ball("Bulbs", "Bulb", x, -0.9, z, 2.8, BULB, { glow = true }) end)
end
function Show.Props.Hoop(k) k:Disc(nil, "Hoop", 0, 0, 0, 2, 0.3, MINT, { transp = 0.6, glow = true }) end
-- the tools hang down from 0
function Show.Props.Hammer(k)
	k:Box(nil, "Rod", 0, -4.6, 0, 0.8, 9.2, 0.8, k.C.Steel)
	k:Box(nil, "Head", 0, -9.6, 0, 2.6, 2.6, 5.4, k.C.Orange)
	k:Box(nil, "HeadBand", 0, -9.6, 0, 2.9, 2.9, 1.2, k.C.Steel)
end
function Show.Props.Prongs(k)
	k:Box(nil, "Rod", 0, -3.6, 0, 0.8, 7.2, 0.8, k.C.Steel)
	k:Box(nil, "Fork", 0, -7.4, 0, 4.4, 0.8, 0.9, k.C.Gold)
	k:Mirror(function(s)
		k:Box(nil, "Fork", s * 1.9, -8.8, 0, 0.8, 2.4, 0.8, k.C.Gold)
		k:Ball(nil, "Volt", s * 1.9, -10.3, 0, 1.4, VOLT, { glow = true })
	end)
end
function Show.Props.Camera(k)
	k:Box(nil, "Rod", 0, -3.4, 0, 0.8, 6.8, 0.8, k.C.Steel)
	k:Box(nil, "Box", 0, -8.2, 0, 5, 3.4, 2.6, INK)
	k:Disc(nil, "Eye", 0, -8.3, -1.6, 2.4, 1, HULL2, { axis = "Z" })
	k:Disc(nil, "Eye2", 0, -8.3, -2, 1.5, 0.6, VOLT, { axis = "Z" })
	k:Box(nil, "Flash", 1.7, -6.1, 0, 1.3, 1, 1.4, WHITE)
end
function Show.Props.Cow(k) -- it looks to -Z, its feet at 0
	local C = k.C
	local COAT, PATCH, NOSE = hex("fbf6ea"), hex("35323a"), hex("ffb3bd")
	k:Box(nil, "Cow", 0, 4.4, 0.4, 4.6, 3.8, 7.4, COAT)
	k:Box(nil, "Patch", 1.3, 5, 1.9, 2.2, 3, 2.8, PATCH)
	k:Box(nil, "Patch", -1.6, 4.4, -1.2, 1.6, 2.4, 2.6, PATCH)
	k:Box(nil, "Udder", 0, 2.4, 2, 1.8, 0.9, 1.8, NOSE)
	k:Group("LegsF", nil, 0, 2.8, -2.2)
	k:Group("LegsB", nil, 0, 2.8, 3)
	k:Mirror(function(s)
		k:Box("LegsF", "Leg", s * 1.5, 1.4, -2.2, 1.2, 2.8, 1.2, COAT)
		k:Box("LegsB", "Leg", s * 1.5, 1.4, 3, 1.2, 2.8, 1.2, COAT)
	end)
	k:Group("CowHead", nil, 0, 5.6, -3.2)
	k:Box("CowHead", "Cow", 0, 6.4, -4.8, 3, 3, 3.2, COAT)
	k:Box("CowHead", "Patch", 0.95, 7, -4.6, 1.3, 2, 2.6, PATCH)
	k:Box("CowHead", "Muzzle", 0, 5.4, -6.4, 2.6, 1.5, 1.4, NOSE)
	k:Mirror(function(s)
		k:Box("CowHead", "CowEye", s * 0.85, 6.9, -6.45, 0.6, 0.8, 0.14, s > 0 and COAT or INK)
		k:Box("CowHead", "Horn", s * 1.5, 8.3, -4.8, 0.6, 1.4, 0.6, C.PaleWood, { rz = s * -24 })
	end)
	k:Group("CowTail", nil, 0, 5.8, 4.1)
	k:Box("CowTail", "Leg", 0, 4.4, 4.5, 0.5, 3, 0.5, PATCH)
end

---------------------------------------------------------------- where it is
function Show.Setup(s)
	s.V, s.Out, s.Hoops, s.Joy = Vector3.zero, s.State.Away == true, {}, 0
end

local function dock(s) return s:Point("Ship", 0, 5.4, 0.25) end
local function smooth(u) return u * u * (3 - 2 * u) end

local function ship(s)
	if not s.Ship then
		s.Ship = { A = s:Actor("Saucer", 1 / s.Scale), P = dock(s), Size = SMALL }
	end
	return s.Ship
end

local function fly(s, from, to, seconds, size)
	local w = ship(s)
	w.Leg = { From = from, To = to, T0 = s.At, D = seconds, S0 = w.Size, S1 = size }
	w.Ray = nil
end

-- where the i-th of n hangs under it
local function slot(s, i, n, t)
	local low = i % 2 == 0 and n > 5
	local a = i / n * 2 * math.pi + t * 1.1
	return s.Ship.P + V3(cos(a) * (low and 4.4 or 6.4), -HANGS - (low and 3.6 or 0), sin(a) * (low and 4.4 or 6.4))
end

---------------------------------------------------------------- from the act
function Show.On.Fly(s, from, to, seconds)
	s:Sound("SaucerFly", from)
	local w = ship(s)
	fly(s, w.P, to + UP * HIGH, seconds, 1)
end

local function hit(s, tool, r, n)
	local at = r.At:Lerp(r.To, (n - 0.5) / r.Tests)
	at = s:Ground(at.X, at.Z)
	s.Joy, r.Jolt = s.At, s.At
	s:Ring(at, s.A.Radius, 0.35, tool == "Prongs" and VOLT or tool == "Camera" and WHITE or MINT, 1.6)
	local low = s.Ship.P - UP * (HANGS + 1)
	if tool == "Hammer" then
		s:Sound("SaucerBonk", at)
		s:Shake(0.35, 0.2, at)
		s:Burst(low, { BULB, WHITE, RIM }, 8, { Speed = 17, Up = 0.6, Size = 0.8, Life = 0.4 })
	elseif tool == "Prongs" then
		s:Sound("SaucerZap", at)
		r.Zap = s.At
		s:Spark(low, 3, VOLT, 3)
	else
		s:Sound("SaucerPhoto", at)
		s:Spark(low, 1, WHITE, 12)
		s:Spark(low, 3, WHITE, 4)
	end
	if #r.List == 0 then -- (nobody hangs there: it does it to those on the ground)
		s:Burst(at + UP * 5, { BULB, WHITE, VOLT }, 8, { Speed = 16, Up = 1.4, Size = 0.9, Life = 0.5, Ground = at.Y })
	end
end
local Ride = SaucerRide(Show, { Ship = ship, Hit = hit, Tools = TOOLS, High = HIGH })

function Show.On.Beam(s, at, to, list, lands, times, tests, trip)
	local A = s.A
	local w = ship(s)
	local r = { At = at, To = to, T0 = s.At, Tests = tests, Trip = trip, List = list, Till = A.Up + tests * A.Each }
	w.Leg, w.Ray, w.Size = nil, r, 1
	s.Crop = { At = at, T0 = s.At, Turn = trip * 0.7 }
	s:Sound("SaucerBeam", at)
	s:Ring(at, A.Radius * 1.1, 0.4, MINT, 2)
	for n = 1, tests do
		s:Later(A.Up + (n - 0.5) * A.Each, function() if s.Ship and s.Ship.Ray == r then hit(s, TOOLS[(trip + n) % 3 + 1], r, n) end end)
	end
	local count, down = #list, 0
	for i, m in ipairs(list) do
		local land, seconds = lands[i], times[i]
		local start = m and m.Parent and m.PrimaryPart and m.PrimaryPart.Position
		if start and land then
			local fall = math.min(A.Fall, seconds * 0.4)
			local last = start
			s:Carry(m, seconds, function(_, t, h)
				if t < seconds - fall and s.Ship then
					local e = smooth(math.min(t / A.Up, 1))
					local there = slot(s, i, count, t)
					local shook = r.Jolt and math.max(0, 1 - (s.At - r.Jolt) / 0.25) or 0
					last = start:Lerp(there, e) + V3(sin(t * 60 + i), cos(t * 53 + i), 0) * 0.6 * shook
					return CF(last) * ANG(rad(28) * sin(t * 4 + i) * e + rad(50) * shook, i * 2 + t * 1.6, rad(35) * sin(t * 3.1 + i * 2) * e)
				end
				local u = math.clamp((t - seconds + fall) / fall, 0, 1)
				local p = last:Lerp(land + UP * h.Mid, u)
				return CF(p.X, last.Y + (land.Y + h.Mid - last.Y) * u * u, p.Z) * ANG(rad(170) * u, i * 2, rad(80) * u)
			end)
			s:Later(seconds, function()
				down += 1
				if down == 1 then
					s:Sound("SaucerDrop", land)
					s:Shake(0.45, 0.25, land)
					s:Ring(to, A.Radius, 0.4, DUST, 2)
				end
				if down <= 5 then s:Dust(land + UP * 0.6, 1, DUST, 4) end
				s:Burst(land + UP, { DUST, MINT }, 3, { Speed = 13, Up = 1.6, Size = 0.7, Life = 0.5, Ground = land.Y })
			end)
		end
	end
end

function Show.On.Cow(s, at, seconds)
	if s.Cow then s:Free(s.Cow.A) end
	s.Cow = { A = s:Actor("Cow", 1 / s.Scale), At = at, Lands = s.At + seconds, Turn = (at.X * 7 + at.Z) % 6 }
end

function Show.On.Home(s, from, seconds)
	s:Sound("SaucerFly", from)
	local w = ship(s)
	fly(s, w.P, dock(s), seconds, SMALL)
	w.Leg.Home = true
end

---------------------------------------------------------------- every frame
local function cow(s, now)
	local c = s.Cow
	if not c then return end
	local a, t = c.A, now - c.Lands
	if not a or t > GRAZES + FETCH then
		s:Free(a)
		s.Cow = nil
		s:Beam("Fetch")
		return
	end
	local G = a.Groups
	local ground, kick = CF(c.At) * ANG(0, c.Turn, 0), 0
	if t < -FALLS then
		a.CF = nil
		return
	elseif t < 0 then
		-- down it comes, legs out
		local u = 1 + t / FALLS
		if not c.From then c.From = s.Ship and s.Ship.P - UP * 6 or c.At + UP * HIGH end
		local p = c.From:Lerp(c.At, u)
		a.CF = CF(p.X, c.From.Y + (c.At.Y - c.From.Y) * u * u, p.Z) * ANG(0, c.Turn + 5 * (1 - u), 0) * ANG(rad(24) * sin(u * 9), 0, rad(30) * (1 - u))
		a.Size, kick = 0.5 + 0.5 * math.min(u * 2, 1), 1
	elseif t < GRAZES then
		if not c.Down then
			c.Down = true
			s:Sound("SaucerCow", c.At)
			s:Shake(0.6, 0.3, c.At)
			s:Ring(c.At, s.A.CowRadius, 0.45, DUST, 3)
			s:Burst(c.At + UP, { DUST, hex("6fae3e"), WHITE }, 12, { Speed = 20, Up = 1.8, Size = 1, Life = 0.7, Ground = c.At.Y, Spread = 5 })
			for i = 1, 4 do s:Dust(c.At + V3(cos(i * 1.6) * 5, 1, sin(i * 1.6) * 5), 1, DUST, 5) end
		end
		local hop = math.exp(-t * 7)
		a.Size = 1
		a.CF = ground * CF(0, math.abs(sin(t * 11)) * 1.4 * hop, 0) * ANG(0, 0, rad(7) * sin(t * 20) * hop)
	else
		-- it wants that one back
		if not c.Up then
			c.Up = true
			s:Sound("SaucerLift", c.At)
		end
		local u = (t - GRAZES) / FETCH
		local to = s.Ship and s.Ship.P - UP * 4 or c.At + UP * HIGH
		local p = c.At:Lerp(to, u * u)
		s:Beam("Fetch", to, c.At, 2, 11 * (1 - 0.5 * u), MINT, 0.4)
		a.CF = CF(p) * ANG(0, c.Turn + u * 9, 0) * ANG(rad(-25) * u, 0, rad(18) * sin(u * 12))
		a.Size, kick = 1 - 0.7 * u * u, 1
	end
	G.LegsF.CF, G.LegsB.CF = ANG(rad(50) * kick + rad(16) * sin(now * 17) * kick, 0, 0), ANG(rad(-50) * kick - rad(16) * sin(now * 15) * kick, 0, 0)
	-- it eats: head down, and it chews
	local eats = kick == 0 and smooth(math.clamp((t - 0.5) * 2.5, 0, 1)) or 0
	G.CowHead.CF = ANG(rad(-46) * eats + rad(4) * sin(now * 11) * (1 - kick), rad(14) * sin(now * 2.2) * eats, 0)
	G.CowTail.CF = ANG(rad(18) + rad(70) * kick, 0, rad(34) * sin(now * 5))
end

-- the beam, its hoops and the tool that is out
local function ray(s, w, now)
	local r = w.Ray
	local t = r and now - r.T0
	if not r or t > r.Till + 0.12 then
		if s.Lit then
			s.Lit = false
			s:Beam("Ray") s:Beam("Core") s:Spot("Under") s:Spot("Edge")
			for i, a in ipairs(s.Hoops) do s:Free(a) s.Hoops[i] = nil end
		end
		if w.Tool then s:Free(w.Tool) w.Tool = nil end
		for i = 1, 5 do s:Rope("Volt" .. i) end
		return
	end
	s.Lit = true
	local g = s:Ground(w.P.X, w.P.Z)
	local on = math.clamp(math.min(t / 0.14, (r.Till + 0.12 - t) / 0.12), 0, 1)
	local R = s.A.Radius
	local low, top = w.P - UP * 4.4 * w.Size, math.max(w.Size, 0.6)
	s:Beam("Ray", low, g, 8.5 * top * on, 2.05 * R * on, MINT, 0.55)
	s:Beam("Core", low, g, 5 * top * on, R * on, WHITE, 0.75)
	s:Spot("Under", g, R * on, MINT, 0.6)
	s:Spot("Edge", g, R * on + 0.5, WHITE, 0.35, math.max(R * on - 0.3, 0.1))
	for i = 1, s.Low and 1 or 3 do
		local a = s.Hoops[i]
		if not a then
			a = s:Actor("Hoop", 1 / s.Scale)
			s.Hoops[i] = a
		end
		if a then
			local u = (t * 1.5 + i / 3) % 1
			a.CF = CF(g:Lerp(w.P - UP * 4, u))
			a.Size = (R * (1 - u) + 4 * u) * on
		end
	end
	-- the test
	local n = math.floor((t - s.A.Up) / s.A.Each) + 1
	if n >= 1 and n <= r.Tests then
		local tool = TOOLS[(r.Trip + n) % 3 + 1]
		if w.ToolIs ~= n .. tool then
			s:Free(w.Tool)
			w.Tool, w.ToolIs = s:Actor(tool, 1 / s.Scale), n .. tool
		end
		local u = (t - s.A.Up) / s.A.Each % 1
		local out = math.clamp(math.min(u / 0.22, (1 - u) / 0.18), 0, 1)
		if w.Tool then
			w.Tool.Size = (0.2 + 0.8 * smooth(out) + (#r.List == 0 and 0.35 * out or 0)) * w.Size
			local swing = smooth(math.clamp((u - 0.25) / 0.45, 0, 1))
			w.Tool.CF = CF(w.P - UP * 3 * w.Size) * (tool == "Hammer" and ANG(0, 1 + swing * 2 * math.pi, 0) * ANG(rad(33) * math.min(out, 1), 0, 0)
				or tool == "Camera" and ANG(0, now * 1.2, 0) or ANG(0, now * 5, 0) * ANG(0, 0, rad(6) * sin(now * 40)))
		end
	elseif w.Tool then
		s:Free(w.Tool)
		w.Tool, w.ToolIs = nil, nil
	end
	-- the shock
	local z = r.Zap and now - r.Zap
	for i = 1, 5 do
		if z and z < 0.22 then
			local from = w.P - UP * 13 * w.Size
			local to
			if #r.List > 0 then
				if i <= #r.List then to = (r.Hang or slot)(r.Hang and i or s, r.Hang and t or i, #r.List, t) end
			else
				to = g + V3(cos(i * 1.257), 0.3, sin(i * 1.257)) * 6
			end
			if to then
				local q = math.floor(now * 30)
				local function off(j) return V3(sin(q * 7 + i * 3 + j), sin(q * 5 + i + j * 2), cos(q * 3 + i * 2 + j)) * 1.3 end
				s:Rope("Volt" .. i, { from, from:Lerp(to, 0.35) + off(1), from:Lerp(to, 0.7) + off(4), to }, 0.7, 0.4, VOLT, true)
			end
		else
			s:Rope("Volt" .. i)
		end
	end
end

-- the circle in the grass: two rings round a dot, and three small ones outside
local function crop(s, now)
	local c = s.Crop
	if not c then return end
	local u = (now - c.T0) / CROPS
	if u >= 1 then
		for i = 1, 6 do s:Spot("Crop" .. i) end
		s.Crop = nil
		return
	end
	local R, k = s.A.Radius, smooth(math.min(u * CROPS / s.A.Up, 1))
	local pale = 0.15 + 0.85 * math.max(0, (u - 0.6) / 0.4)
	s:Spot("Crop1", c.At, R * k, CROP, pale, R * 0.86 * k)
	s:Spot("Crop2", c.At, R * 0.62 * k, CROP, pale, R * 0.48 * k)
	s:Spot("Crop3", c.At, R * 0.24 * k, CROP, pale)
	for i = 1, 3 do
		local a = c.Turn + i * 2.094
		s:Spot("Crop" .. i + 3, c.At + V3(cos(a), 0, sin(a)) * R * 1.32 * k, R * 0.24 * k, CROP, pale, R * 0.1 * k)
	end
end

function Show.Step(s, dt, now)
	local G, f = s.Groups, s.Scale
	local w = s.Ship
	if w and w.A then
		local was = w.P
		local l, r = w.Leg, w.Ray
		if Ride.Ship(s, w, dt, now) then
			r = w.Ray
		elseif l then
			local u = math.clamp((now - l.T0) / l.D, 0, 1)
			local e = smooth(u)
			w.P = l.From:Lerp(l.Home and dock(s) or l.To, e) + UP * 6 * sin(u * math.pi) * (l.S0 ~= l.S1 and 1 or 0)
			w.Size = l.S0 + (l.S1 - l.S0) * e
			if l.Home and u >= 1 then
				s:Free(w.A)
				s.Ship, s.Big, w = nil, nil, nil
				s:Ring(s:Point(nil, 0, 0.95, 0), 4, 0.3, MINT, 0.6)
			end
		elseif r and not r.Hang then
			local u = math.clamp((now - r.T0 - s.A.Up) / (r.Tests * s.A.Each), 0, 1)
			w.P = r.At:Lerp(r.To, u) + UP * HIGH
		end
		if w then
			s.V = s.V:Lerp((w.P - was) / math.max(dt, 1e-3), math.min(dt * 7, 1))
			local bob = UP * (sin(now * 2.3) * 0.7 + (r and r.Jolt and math.max(0, 1 - (now - r.Jolt) / 0.3) * 0.8 or 0)) * w.Size
			w.A.Size = w.Size
			w.A.CF = CF(w.P + bob) * ANG(rad(math.clamp(s.V.Z * 0.5, -24, 24)) + rad(2.5) * sin(now * 1.9), 0, rad(math.clamp(-s.V.X * 0.5, -24, 24)) + rad(2.5) * cos(now * 1.6))
			w.A.Groups.Bulbs.CF = ANG(0, now * 1.8, 0)
			w.A.Groups.Pilot.CF = CF(0, 0.3 * math.abs(sin(now * 6)), 0) * ANG(rad(-14), rad(50) * sin(now * 0.9), 0)
			s.Big = { At = w.P - UP * 10, R = 26 }
			ray(s, w, now)
		end
	end
	cow(s, now)
	Ride.Cow(s, dt, now)
	crop(s, now)

	-- at home
	local docked = s.Ship == nil
	G.Ship.Size = docked and 1 or 0
	G.Bulbs.Size = G.Ship.Size
	G.Ship.CF = CF(0, 0.12 * f * sin(now * 2.1), 0) * ANG(rad(3) * sin(now * 1.7), 0, rad(3) * cos(now * 1.4))
	G.Bulbs.CF = ANG(0, now * 1.2, 0)
	-- the alien steers with the whole of itself, and hops when a test works out
	local joy = math.max(0, 1 - (now - s.Joy) / 0.4)
	local x, z = 0, 0
	if not docked and G.Head.World then
		local v = G.Head.World:VectorToObjectSpace(s.V)
		x, z = math.clamp(v.X / 30, -1, 1), math.clamp(v.Z / 30, -1, 1)
	end
	s.X = (s.X or 0) + (x - (s.X or 0)) * math.min(dt * 9, 1)
	s.Z = (s.Z or 0) + (z - (s.Z or 0)) * math.min(dt * 9, 1)
	G.Stick.CF = ANG(rad(26) * s.Z + rad(2) * sin(now * 13), 0, rad(-26) * s.X)
	G.Alien.CF = CF(0, (0.05 * math.abs(sin(now * 3)) + 0.4 * sin(joy * math.pi)) * f, 0) * ANG(rad(7) * s.Z, 0, rad(-11) * s.X)
	G.Hands.CF = ANG(rad(10) * s.Z, rad(-10) * s.X, 0)
	G.Skull.CF = ANG(rad(docked and 0 or 9) + rad(4) * sin(now * 1.9), rad(9) * sin(now * 0.8), rad(-7) * s.X)
	G.Feelers.CF = ANG(rad(12) * sin(now * 5) + rad(24) * joy, 0, rad(9) * sin(now * 3.7))
end

function Show.Cleanup(s)
	if s.Ship then
		s:Free(s.Ship.Tool)
		s:Free(s.Ship.A)
	end
	for _, a in ipairs(s.Hoops) do s:Free(a) end
	if s.Cow then s:Free(s.Cow.A) end
	Ride.Free(s)
	s.Ship, s.Cow = nil, nil
	table.clear(s.Hoops)
end

return Show
