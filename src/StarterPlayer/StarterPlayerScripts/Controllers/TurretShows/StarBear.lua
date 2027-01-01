-- Star Bear: a round piece of night rises over the horizon, whatever the time of day. Between its stars somebody draws lines, one by one,
-- while other stars come loose and fall on the lane. When the last line is there it is a bear, and it jumps down: a bear of night sky
-- with stars at its joints, as long as a house. You see the monsters through it. It walks over them, stands up and comes down on them,
-- and when it has had enough it falls apart into stars that go back up. The cub at the telescope is beside itself.
-- From the act (Services.Acts.StarBear): Draw, Stars, Come, Walk, Pound, Gone, Home (listed there).
-- Piloted: another, nearer piece of night with an old drawing of a bear in it, and twelve big stars that hang in front of it, some near, some far. Its
-- pilot turns them like a globe until each of them sits on its place in the drawing: then the bear that jumps down is as big as a hill. Pressed too soon, it is a
-- bear all the same, but something about it is wrong. Sky, Turn, Bear, Landed, Dawn.
local StarTurn = require(game:GetService("ReplicatedStorage").Shared.Util.StarTurn)
local ANG, CF, V3, rad, deg, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.deg, math.sin, math.cos
local UP = Vector3.yAxis

local function hex(h) return Color3.fromHex(h) end
local NIGHT, NIGHT2, NIGHT3, MUZZLE = hex("1d2a6b"), hex("2c3f98"), hex("131b4a"), hex("5f7be0")
local LINE, STAR, PINK = hex("bcd4ff"), hex("fff0a8"), hex("ffb8e6")
local GLOW = { STAR, LINE, PINK }
local THROUGH = 0.16            -- how much you see through it

local FAR, TALL, ROUND, PICTURE = 225, 36, 96, 1.6 -- the piece of night: studs from the turret, its middle over the ground, how wide; how big the picture is in it
local RISES = 1.1               -- seconds
local STANCE = 24               -- degrees a leg swings to the front and to the back
-- piloted: studs from the turret to the drawing, its middle over the turret's foot, how big it is (1 = as above), how deep the heap of stars is (studs at size 1)
local NEAR, HIGH, BIGGER, DEEP = 100, 27, 1.1, 24
local GOLD = hex("ffcf33")

local Show = { On = {}, Props = {} }

---------------------------------------------------------------- the bear in the sky (as you see it from the side: studs from its middle)
local POINTS = {
	Nose = { -25, 2 }, Ear = { -16, 13 }, Cheek = { -15, 4 }, Hump = { -5, 9 }, Shoulder = { -8, 2 }, Rump = { 9, 7 }, Hip = { 10, 0 }, Tail = { 17, 4 },
	PawA = { -12, -14 }, PawB = { -4, -14 }, PawC = { 7, -14 }, PawD = { 14, -14 },
}
local DRAWN = { -- in this order
	{ "Nose", "Cheek" }, { "Nose", "Ear" }, { "Ear", "Hump" }, { "Hump", "Rump" }, { "Rump", "Tail" }, { "Tail", "Hip" }, { "Hip", "PawD" },
	{ "Hip", "PawC" }, { "Hip", "Shoulder" }, { "Shoulder", "PawB" }, { "Shoulder", "PawA" }, { "Shoulder", "Cheek" }, { "Shoulder", "Hump" },
}

-- piloted: the same twelve stand a bit differently there, round a bear that is drawn in too
local BEAR = {
	Nose = { -27, 0 }, Ear = { -19, 14 }, Cheek = { -17, -3 }, Hump = { -5, 12 }, Shoulder = { -8, 0 }, Rump = { 11, 10 }, Hip = { 10, -1 }, Tail = { 19, 4 },
	PawA = { -14, -14 }, PawB = { -4, -14 }, PawC = { 7, -14 }, PawD = { 16, -14 },
}
local STARS = { "Nose", "Ear", "Cheek", "Hump", "Shoulder", "Rump", "Hip", "Tail", "PawA", "PawB", "PawC", "PawD" } -- (as Util.StarTurn counts them)

---------------------------------------------------------------- the props (in studs)
function Show.Props.Night(k) -- it looks to -Z
	k:Disc(nil, "Dusk", 0, 0, 1.2, ROUND + 10, 0.6, NIGHT2, { axis = "Z", transp = 0.55 })
	k:Disc(nil, "Sky", 0, 0, 0, ROUND, 0.8, NIGHT3, { axis = "Z", transp = 0.06 })
	for _, p in pairs(POINTS) do k:Ball(nil, "Star", p[1] * PICTURE, p[2] * PICTURE, -0.8, 3, STAR, { glow = true }) end
	for i = 1, 14 do -- (some more, small)
		local a, r = i * 2.4, 17 + (i * 7 % 5) * 6.4
		k:Ball(nil, "Star", cos(a) * r, sin(a) * r, -0.5, i % 3 == 0 and 1.6 or 1.1, i % 4 == 0 and PINK or LINE, { glow = true })
	end
end

function Show.Props.Atlas(k) -- the same with the drawing in it, for who turns the stars themselves
	k:Disc(nil, "Dusk", 0, 0, 1.2, ROUND + 12, 0.6, NIGHT2, { axis = "Z", transp = 0.55 })
	k:Disc(nil, "Sky", 0, 0, 0, ROUND + 2, 0.8, NIGHT3, { axis = "Z" })
	-- (as in an old atlas: the bear itself, pale, behind its lines)
	local f = PICTURE
	local function pale(x, y, w, h, c) k:Box(nil, "Pale", x * f, y * f, -0.15, w * f, h * f, c and 0.5 or 0.6, c or NIGHT2) end
	local function round(x, y, d, c, over) k:Disc(nil, "Pale", x * f, y * f, -0.15, d * f, over or 0.66, c or NIGHT2, { axis = "Z" }) end
	round(18.6, 4.4, 5.6)
	round(-5, 2, 21) round(9.4, 0.5, 20.4) pale(2, 1.5, 15, 19.6)
	for _, x in ipairs({ -13, 7.4 }) do pale(x, -9, 6.6, 13, NIGHT) end
	for _, x in ipairs({ -4.6, 15.4 }) do pale(x, -9.5, 7.4, 13.4) end
	round(-22.4, 12.6, 6.4) round(-13.4, 13, 6.4) round(-22.4, 12.6, 3.4, MUZZLE, 0.7) round(-13.4, 13, 3.4, MUZZLE, 0.7)
	round(-18, 5, 17.4, hex("35499f"), 0.72) round(-23.6, 1.4, 9, MUZZLE, 0.78) round(-26.6, 2.6, 3, NIGHT3, 0.84)
	round(-19.4, 7.6, 2, NIGHT3, 0.8)
	for _, l in ipairs(DRAWN) do
		local a, b = BEAR[l[1]], BEAR[l[2]]
		local x, y = (b[1] - a[1]) * PICTURE, (b[2] - a[2]) * PICTURE
		local n = math.sqrt(x * x + y * y)
		k:Box(nil, "Drawn", (a[1] + b[1]) / 2 * PICTURE, (a[2] + b[2]) / 2 * PICTURE, -0.5, n - 3.4, 0.45, 0.2, LINE, { rz = deg(math.atan2(y, x)) })
	end
	for _, p in pairs(BEAR) do
		k:Disc(nil, "Place", p[1] * PICTURE, p[2] * PICTURE, -0.45, 4.6, 0.2, LINE, { axis = "Z" })
		k:Disc(nil, "Sky", p[1] * PICTURE, p[2] * PICTURE, -0.5, 3.5, 0.3, NIGHT3, { axis = "Z" })
	end
	for i = 1, 14 do
		local a, r = i * 2.4, 30 + (i * 7 % 5) * 4
		k:Ball(nil, "Star", cos(a) * r, sin(a) * r, -0.5, i % 3 == 0 and 1.4 or 1, i % 4 == 0 and PINK or LINE, { glow = true })
	end
end
function Show.Props.Heap(k) -- the twelve, each in a group of its own
	for _, name in ipairs(STARS) do
		k:Group(name, nil, 0, 0, 0)
		k:Ball(name, "Big", 0, 0, 0, 3.6, STAR, { glow = true })
	end
end

function Show.Props.Star(k) -- five points
	k:Disc(nil, "Star", 0, 0, 0, 1.15, 0.5, STAR, { glow = true, axis = "Z" })
	for i = 0, 4 do k:Box(nil, "Star", sin(i * 1.2566) * 0.62, cos(i * 1.2566) * 0.62, 0, 0.46, 0.86, 0.44, STAR, { glow = true, rz = -i * 72 }) end
end

-- a line of light from a to b, a star at b
local function link(k, group, a, b)
	local d = b - a
	local n = d.Magnitude
	k:Box(group, "Line", (a.X + b.X) / 2, (a.Y + b.Y) / 2, (a.Z + b.Z) / 2, 0.5, 0.5, n, LINE, { glow = true, rx = deg(math.atan2(-d.Y, d.Z)), ry = deg(math.asin(d.X / n)) })
end
function Show.Props.Bear(k) -- it looks to -Z, its paws at 0
	local function sky(group, x, y, z, w, h, d, c) k:Box(group, "Sky", x, y, z, w, h, d, c or NIGHT, { transp = THROUGH, shadow = false }) end
	local function star(group, p, size) k:Ball(group, "Star", p.X, p.Y, p.Z, size or 1.8, STAR, { glow = true }) end
	k:Group("Rear", nil, 0, 8, 12)          -- (stands up about its hips)
	k:Group("Skull", "Rear", 0, 16, -9)
	k:Group("Mouth", "Skull", 0, 10.4, -18.6)
	-- (they only touch: one in the other would show through)
	sky("Rear", 0, 13, 10.5, 14, 12, 13)
	sky("Rear", 0, 13.75, -2.5, 15, 14.5, 13)
	sky("Rear", 0, 22.1, -3, 10, 2.2, 9)
	sky("Rear", 0, 16, 18.6, 3.4, 3.4, 3.2, NIGHT2)
	sky("Skull", 0, 15.5, -13.9, 12.6, 10.5, 9.8)
	sky("Skull", 0, 13.4, -21.3, 6.8, 4.8, 5, MUZZLE)
	sky("Mouth", 0, 10.2, -21, 5.8, 1.4, 4.4, MUZZLE)
	k:Box("Skull", "Tip", 0, 15.2, -24, 3, 1.8, 1, STAR, { glow = true })
	local HUMP, RUMP, TAIL = V3(0, 23.5, -3), V3(0, 19.3, 11), V3(0, 18, 19.6)
	star("Rear", HUMP) star("Rear", RUMP) star("Rear", TAIL)
	link(k, "Rear", HUMP, RUMP) link(k, "Rear", RUMP, TAIL)
	k:Mirror(function(s)
		k:Ball("Skull", "Sky", s * 5.7, 21, -13, 5.2, NIGHT, { transp = THROUGH, shadow = false })
		k:Ball("Skull", "Look", s * 3.4, 17.4, -18.7, 2.4, STAR, { glow = true })
		local shoulder, hip, cheek, ear = V3(s * 7.7, 16.5, -4), V3(s * 7.2, 14, 11), V3(s * 6.5, 13.6, -14), V3(s * 5.9, 21.4, -15.4)
		for _, p in ipairs({ shoulder, hip }) do star("Rear", p, 2.2) end
		star("Skull", cheek) star("Skull", ear, 1.4)
		link(k, "Rear", shoulder, hip) link(k, "Rear", shoulder, HUMP) link(k, "Rear", hip, RUMP) link(k, "Rear", shoulder, cheek)
		link(k, "Skull", cheek, ear) link(k, "Skull", cheek, V3(s * 1.4, 15.2, -24))
		-- small ones all over it
		for i, p in ipairs({ V3(7.05, 16.8, 14.5), V3(7.05, 9.4, 7.2), V3(7.55, 10.4, -6.4), V3(7.55, 19, 1.6), V3(4.6, 19.05, 14.6) }) do
			k:Ball("Rear", "Dot", s * p.X, p.Y, p.Z, i % 2 == 0 and 0.8 or 1.1, i % 3 == 0 and PINK or LINE, { glow = true })
		end
		-- front leg, back leg
		local f, b = s > 0 and "FootFR" or "FootFL", s > 0 and "FootBR" or "FootBL"
		k:Group(f, "Rear", s * 4.9, 9.5, -4.5)
		sky(f, s * 4.95, 5.6, -4.5, 5.4, 6, 6)
		sky(f, s * 4.95, 1.3, -5.4, 6.2, 2.6, 8, NIGHT2)
		star(f, V3(s * 8.1, 1.8, -5.4))
		link(k, f, V3(s * 7.7, 9.5, -4.5), V3(s * 8.1, 1.8, -5.4))
		k:Group(b, nil, s * 4.7, 9, 11)
		sky(b, s * 4.55, 5.6, 11, 5.2, 6, 6.6)
		sky(b, s * 4.55, 1.3, 10, 6, 2.6, 8, NIGHT2)
		star(b, V3(s * 7.7, 1.8, 10))
		link(k, b, V3(s * 7.3, 9, 11), V3(s * 7.7, 1.8, 10))
	end)
end

---------------------------------------------------------------- the piece of night
function Show.Setup(s)
	s.Joy, s.Up, s.Trails, s.No = 0, 0, {}, 0
end

local function night(s, dir)
	local n = s.Night
	if not n then
		n = { A = s:Actor("Night", 1 / s.Scale), Dir = dir or s.Hitbox.CFrame.LookVector, T0 = s.At }
		n.Dir = s:Horizon(V3(n.Dir.X, 0, n.Dir.Z).Unit, 14)
		s.Night = n
	end
	return n
end
-- where a point of the picture is
local function sky(n, x, y) return n.CF * V3(x * PICTURE, y * PICTURE, -1.6) end

function Show.On.Draw(s, dir, seconds)
	local n = night(s, dir)
	n.Pen = { T0 = s.At + (n.CF and 0.15 or RISES * 0.55), D = seconds - (n.CF and 0.4 or RISES * 0.55 + 0.25), N = 0 }
end

function Show.On.Stars(s, points, seconds)
	local n = s.Atlas or night(s)
	for i, p in ipairs(points) do
		s:Later((i - 1) * 0.07, function()
			local a = i * 2.2 + s.At
			local from = (n.CF or CF(s.Hitbox.Position + n.Dir * FAR + UP * TALL)) * V3(cos(a) * 34, sin(a) * 28, -2)
			s.No = s.No % 24 + 1
			table.insert(s.Trails, { A = s:Actor("Star", 1 / s.Scale), From = from, To = p, T0 = s.At, D = seconds, N = s.No, First = i == 1 })
		end)
	end
end

---------------------------------------------------------------- piloted: the sky that is turned
-- s.Atlas = { A, Heap (actors), Dir, T0, No, U, V (the right side), X, Y (how it is turned: the pointer, studs), New = since when this sky, Old = where the stars were, Shut = since when
-- they are the bear's, Eye = its pilot's, it looks at them }. The pilot's own hand writes X and Y every frame (TurretPilots.StarBear).
local function atlas(s, dir)
	local n = s.Atlas
	if not n then
		n = { A = s:Actor("Atlas", BIGGER / s.Scale), Heap = s:Actor("Heap", BIGGER / s.Scale), T0 = s.At, X = 0, Y = 0, Tx = 0, Ty = 0, At = {}, Lit = 0 }
		n.Dir = dir or s.Hitbox.CFrame.LookVector
		s.Atlas = n
	end
	return n
end

function Show.On.Sky(s, dir, no, u, v)
	local n = atlas(s, dir)
	n.To = V3(dir.X, 0, dir.Z).Unit
	n.No, n.U, n.V, n.New, n.Shut, n.Lit = no, u, v, s.At, nil, 0
	n.Old = table.clone(n.At)
	s:Sound("BearGone", n.CF and n.CF.Position or nil, { Volume = 0.5, Speed = 1.3 })
end
function Show.On.Turn(s, x, y)
	local n = s.Atlas
	if n then n.Tx, n.Ty = x, y end
end
function Show.On.Dawn(s) if s.Atlas then s.Atlas.Sets = s.At end end

---------------------------------------------------------------- the bear
local function bear(s, at, dir)
	local b = s.Bear
	if not b then
		b = { A = s:Actor("Bear", 1 / s.Scale), P = at, Dir = dir, Pitch = 0, Lift = 0 }
		if b.A then b.A.Clear = { At = UP * 12, R = 30 } end -- (it walks over whoever stands in the lane)
		s.Bear = b
	end
	return b
end

local function dirt(s, at, n, size)
	s:Burst(at + UP * 0.6, GLOW, n, { Speed = 9 + size * 7, Up = 1.8, Size = size, Life = 0.6, Ground = at.Y, Spread = 3 })
end

local function land(s, to, size, radius)
	s.Joy = s.At
	s:Sound("BearLand", to, size ~= 1 and { Speed = math.clamp(1.25 - 0.25 * size, 0.7, 1.15) } or nil)
	s:Shake(math.min(0.9 * size, 1), 0.5, to)
	s:Ring(to, radius * 1.3, 0.5, LINE, 3.4 * size)
	s:Ring(to, radius, 0.6, STAR, 1.6 * size)
	for i = 1, 4 do
		local a = i * 1.571 + 0.8
		dirt(s, to + V3(cos(a), 0, sin(a)) * 8 * size, 6, 1.3 * size)
		s:Dust(to + V3(cos(a), 0.2, sin(a)) * 9 * size, 1, LINE, 6 * size)
	end
end

function Show.On.Come(s, to, dir, seconds)
	local n = night(s)
	local b = bear(s, to, dir)
	b.Dir, b.Grow, b.Joke = dir, 1, 0
	b.Come = { From = (n.CF or CF(to - dir * 60 + UP * TALL)).Position, To = to, T0 = s.At, D = seconds }
	b.Walk, b.Pound = nil, nil
	n.Pen, n.Left = nil, true -- (the lines went with it)
	s:Sound("BearCome", b.Come.From)
	s:Later(seconds, function() land(s, to, 1, s.A.ComeRadius) end)
end

-- piloted: out of the drawing, as big as it is good (joke: 1 its head is on upside down, 2 it lies on its back, 3 it walks backwards)
function Show.On.Bear(s, to, dir, size, well, great, joke)
	local n = atlas(s)
	local P = s.A.Pilot
	if s.Bear then Show.On.Gone(s, s.Bear.P) end
	n.Shut, n.Done = s.At, well >= P.Gold
	local b = bear(s, to, dir)
	b.Dir, b.Grow, b.Joke = dir, size, joke
	if b.A then b.A.Clear.R = 30 * size end
	b.Come = { From = (n.CF or CF(to - dir * 60 + UP * HIGH)).Position, To = to, T0 = s.At, D = P.Come }
	b.Walk, b.Pound = nil, nil
	s:Sound("BearCome", b.Come.From, { Speed = math.clamp(1.3 - 0.25 * size, 0.75, 1.2) })
	if great then s:Sound("BearRoar", b.Come.From) end
	s:Later(P.Come, function() land(s, b.Come and b.Come.To or to, size, P.Radius * size) end)
end
function Show.On.Landed() end -- (its pilot reads how many that were)

function Show.On.Walk(s, from, to, dir, paw, seconds)
	local b = bear(s, from, dir)
	b.Walk = { From = b.P, To = to, D0 = b.Dir, D1 = dir, Paw = paw, T0 = s.At, D = seconds }
	b.Come, b.Pound = nil, nil
	local side, f = V3(-dir.Z, 0, dir.X), b.Grow or 1
	local at = to + (dir * 9 + side * paw * 5) * f
	s:Later(seconds * 0.85, function()
		at = s:Ground(at.X, at.Z)
		s:Sound("BearStep", at)
		s:Shake(0.4, 0.2, at)
		s:Ring(at, s.A.StepRadius * f, 0.4, LINE, 2 * f)
		dirt(s, at, 6, 0.9 * f)
		s:Spot("Paw" .. paw, at, 4.2 * f, NIGHT, 0.45)
	end)
end

function Show.On.Pound(s, at, dir, up, wide)
	local b = bear(s, at, dir)
	b.Pound = { T0 = s.At, Up = up }
	b.Walk, b.Come = nil, nil
	s:Sound("BearRoar", at)
	s:Later(up, function()
		local p = at + dir * s.A.Paws * 1.3
		p = s:Ground(p.X, p.Z)
		s.Joy = s.At
		s:Sound("BearPound", p)
		s:Shake(1, 0.5, p)
		s:Ring(p, wide, 0.5, STAR, 4)
		s:Ring(p, wide * 0.7, 0.6, LINE, 2.4)
		for i = 1, 6 do
			local a = i * 1.047
			dirt(s, p + V3(cos(a), 0, sin(a)) * 6, 5, 1.4)
			s:Dust(p + V3(cos(a), 0.2, sin(a)) * wide * 0.6, 1, i % 2 == 0 and LINE or STAR, 5.5)
		end
	end)
end

function Show.On.Gone(s, at)
	local b = s.Bear
	if not b then return end
	s:Sound("BearGone", at)
	s:Spot("Paw1") s:Spot("Paw-1")
	local n, f = s.Atlas or night(s), b.Grow or 1
	local home = n.CF and n.CF.Position or at + UP * TALL
	s:Ring(at, 16 * f, 0.6, STAR, 2)
	s:Burst(at + UP * 14 * f, { STAR, LINE, NIGHT2 }, 18, { Speed = 22, Up = 1, Size = 1.4 * f, Life = 0.9, Spread = 12 * f })
	-- its stars go back up
	local i = 0
	for _, p in ipairs({ V3(0, 15, -24), V3(6, 21, -14), V3(-6, 21, -14), V3(0, 23, -3), V3(7, 16, 10), V3(-7, 16, 10), V3(0, 19, 17) }) do
		i += 1
		table.insert(s.Trails, { A = s:Actor("Star", 1 / s.Scale), From = (b.CF or CF(at)) * (p * f), To = home, T0 = s.At + i * 0.05, D = 0.9, N = i, Back = true })
	end
	s:Free(b.A)
	s.Bear = nil
	n.Left = false
end
function Show.On.Home(s) if s.Night then s.Night.Sets = s.At end end

---------------------------------------------------------------- every frame
local function smooth(u) return u * u * (3 - 2 * u) end

local function sets(s, now)
	local n = s.Night
	if not n then return end
	local u = n.Sets and 1 - (now - n.Sets) / RISES or math.min((now - n.T0) / RISES, 1)
	if u <= 0 then
		s:Free(n.A)
		s:Horizon()
		for i = 1, #DRAWN do s:Rope("Line" .. i) end
		s.Night = nil
		return
	end
	local e = smooth(math.clamp(u, 0, 1))
	local base = s:Floor(0, 0) + n.Dir * FAR
	local at = V3(base.X, base.Y - ROUND * 0.5 + (TALL + ROUND * 0.5) * e, base.Z)
	n.CF = CFrame.lookAt(at, at - n.Dir)
	if n.A then n.A.CF = n.CF end
	-- the lines
	local pen = n.Pen
	for i, l in ipairs(DRAWN) do
		local k = pen and math.clamp((now - pen.T0) / pen.D * #DRAWN - i + 1, 0, 1) or 0
		if k > 0 then
			local a, b = POINTS[l[1]], POINTS[l[2]]
			local from, to = sky(n, a[1], a[2]), sky(n, b[1], b[2])
			s:Rope("Line" .. i, { from, from:Lerp(to, k) }, 1.4, 1.4, LINE, true)
			if pen.N < i then
				pen.N = i
				s:Sound("BearNote", from, { Speed = 0.8 + i * 0.07 })
				s:Spark(to, 1, STAR, 8)
			end
		else
			s:Rope("Line" .. i)
		end
	end
end

-- the heap, turned: degrees off the right side to the right and up; `eye` = who looks: for them the stars sit on the drawing when nothing is off
local function turned(n, i, eye)
	local p = BEAR[STARS[i]]
	local f = BIGGER * PICTURE
	local at = V3(p[1] * f, p[2] * f, -1.5)
	local deep = StarTurn.Deep(i, n.No)
	local way = eye - at
	local q = at + way.Unit * deep * DEEP * BIGGER
	local du, dv, off = StarTurn.Off(n.X, n.Y, n)
	return ANG(rad(dv), rad(du), 0) * q, StarTurn.Sits(deep, off, n.P), at
end

local function skies(s, dt, now)
	local n = s.Atlas
	if not n then return end
	n.P = s.A.Pilot
	local u = n.Sets and 1 - (now - n.Sets) / RISES or math.min((now - n.T0) / (RISES * 0.5), 1)
	if u <= 0 then
		s:Free(n.A)
		s:Free(n.Heap)
		for i = 1, #DRAWN do s:Rope("Join" .. i) end
		s.Atlas = nil
		return
	end
	if n.To then n.Dir = n.Dir:Lerp(n.To, 1 - math.exp(-4 * dt)).Unit end
	local foot = s.Hitbox.Position - UP * s.Hitbox.Size.Y / 2
	local base = foot + n.Dir * NEAR
	local high = HIGH - (1 - smooth(math.clamp(u, 0, 1))) * (ROUND * BIGGER + 40)
	n.CF = CFrame.lookAt(base + UP * high, n.Mine and n.Eye or foot + UP * high)
	if n.A then n.A.CF = n.CF end
	if not n.Mine then -- (somebody else's hand: a few times a second)
		local k = 1 - math.exp(-9 * dt)
		n.X, n.Y = n.X + (n.Tx - n.X) * k, n.Y + (n.Ty - n.Y) * k
	end
	local heap = n.Heap
	if not heap then return end
	heap.CF = n.CF
	local since = n.Shut and now - n.Shut or 0
	local fresh = smooth(math.clamp((now - (n.New or now)) / 0.55, 0, 1))
	local eye = n.CF:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)
	local lit, sits = 0, {}
	for i, name in ipairs(STARS) do
		local p, sit, home = turned(n, i, eye)
		if n.Old and n.Old[i] and fresh < 1 then p = n.Old[i]:Lerp(p, fresh) + V3(0, 0, -20 * sin(fresh * math.pi)) end
		sit = sit and fresh >= 1
		if sit then lit += 1 end
		sits[name] = sit
		if not n.Shut then n.At[i] = p end
		local g = heap.Groups[name]
		-- (when it is pressed they go with the bear, and come back out of the middle)
		local q = n.Shut and n.At[i] or sit and home or p
		g.CF = CF(since > 0.22 and V3(0, 0, 60) or q)
		n.At[i] = n.Shut and since > 0.22 and V3() or n.At[i]
		if sit and not n.Shut and not (n.Was or {})[name] then
			s:Spark(n.CF * home, 3, STAR, 9)
			s:Sound("BearNote", n.CF * home, { Speed = 0.8 + lit * 0.07 })
		end
	end
	if not n.Shut then n.Was, n.Lit = sits, lit end
	local done = n.Done and n.Shut
	for i, l in ipairs(DRAWN) do
		local a, b = BEAR[l[1]], BEAR[l[2]]
		local on = (n.Was or {})[l[1]] and (n.Was or {})[l[2]] and since <= 0.22
		if on then
			local f = BIGGER * PICTURE
			s:Rope("Join" .. i, { n.CF * V3(a[1] * f, a[2] * f, -1.6), n.CF * V3(b[1] * f, b[2] * f, -1.6) }, done and 3.2 or 1.9, done and 3.2 or 1.9, n.Lit == #STARS and GOLD or LINE, true)
		else
			s:Rope("Join" .. i)
		end
	end
end

local function falls(s, now)
	for i = #s.Trails, 1, -1 do
		local e = s.Trails[i]
		local u = (now - e.T0) / e.D
		local name = "Tail" .. e.N .. (e.Back and "b" or "")
		if u >= 1 or not e.A then
			s:Free(e.A)
			s:Rope(name)
			if not e.Back then
				s:Sound("BearStar", e.To)
				s:Ring(e.To, s.A.StarRadius, 0.35, STAR, 1.4)
				dirt(s, e.To, 5, 0.9)
				if e.First then s:Shake(0.25, 0.2, e.To) end
			end
			table.remove(s.Trails, i)
		elseif u >= 0 then
			local k = e.Back and u * u or u ^ 1.3
			local p = e.From:Lerp(e.To, k) + (e.Back and UP * 14 * sin(u * math.pi) or Vector3.zero)
			local q = e.From:Lerp(e.To, math.max(0, k - 0.14)) + (e.Back and UP * 14 * sin(math.max(0, u - 0.12) * math.pi) or Vector3.zero)
			e.A.CF = CFrame.lookAt(p, p + (s.Night and s.Night.Dir or s.Atlas and s.Atlas.Dir or V3(0, 0, -1))) * ANG(0, 0, now * 9 + e.N)
			e.A.Size = 2.6
			s:Rope(name, { q, p }, 0.1, 1.5, e.N % 2 == 0 and LINE or STAR, true)
		end
	end
end

local function walks(s, b, dt, now)
	local G = b.A.Groups
	local swing = { FootFR = 0, FootFL = 0, FootBR = 0, FootBL = 0 }
	local lift = { FootFR = 0, FootFL = 0, FootBR = 0, FootBL = 0 }
	local size, pitch, y, roar, roll, nod = 1, 0, 0, 0, 0, 0
	local turn
	local grow = b.Grow or 1
	if b.Come then
		local c = b.Come
		local u = math.min((now - c.T0) / c.D, 1)
		b.P = c.From:Lerp(c.To, u ^ 1.2) + UP * 26 * sin(u * math.pi) * (1 - u * 0.4)
		size = 0.6 + 0.4 * math.min(u * 1.5, 1)
		pitch = -30 * sin(u * math.pi) + 24 * (1 - u) * u
		for n in pairs(swing) do swing[n] = (n == "FootFR" or n == "FootFL") and 48 * (1 - u) or -48 * (1 - u) end
		local v = now - c.T0 - c.D
		if v > 0 then
			y = -2.2 * math.exp(-v * 8) * math.abs(cos(v * 14)) -- (it goes through its knees)
			roar = math.max(0, 1 - v / 0.7)
		end
	elseif b.Walk then
		local w = b.Walk
		local u = math.clamp((now - w.T0) / w.D, 0, 1)
		b.P = w.From:Lerp(w.To, u)
		local ang = math.atan2(w.D0:Cross(w.D1).Y, w.D0:Dot(w.D1))
		turn = CFrame.Angles(0, ang * smooth(u), 0) * w.D0
		-- one front leg and the back leg across from it go to the front, the others push
		local e = smooth(u)
		local up = sin(u * math.pi)
		for n in pairs(swing) do
			local right, front = string.sub(n, 6, 6) == "R", string.sub(n, 5, 5) == "F"
			local goes = (right == (w.Paw > 0)) == front
			swing[n] = (goes and -1 or 1) * STANCE * (1 - 2 * e)
			lift[n] = goes and 3 * up or 0
		end
		y = 0.9 * up - 0.5
		roll = 3.5 * w.Paw * cos(u * math.pi)
		nod = 5 * sin(u * math.pi * 2)
	elseif b.Pound then
		local t = now - b.Pound.T0
		local Up = b.Pound.Up
		local k = t < Up * 0.62 and smooth(t / (Up * 0.62)) or math.max(0, 1 - ((t - Up * 0.62) / (Up * 0.38)) ^ 2.4)
		pitch = 58 * k
		swing.FootFR, swing.FootFL = 34 * k + 14 * sin(now * 16) * k, 34 * k - 14 * sin(now * 16) * k
		roar = k
		if t > Up then
			local v = t - Up
			y = -2 * math.exp(-v * 7) * math.abs(cos(v * 13))
			nod = 12 * math.exp(-v * 5)
		end
	end
	if turn then b.Dir = turn end
	b.Pitch += (pitch - b.Pitch) * math.min(dt * 30, 1)
	b.CF = CFrame.lookAt(b.P + UP * y * grow, b.P + UP * y * grow + b.Dir) * ANG(0, 0, rad(roll))
	local skull = 0
	if b.Joke == 1 then -- (its head is on upside down)
		skull = 180
	elseif b.Joke == 2 then -- (on its back, and it goes on walking)
		b.CF *= CF(0, 24 * grow * size, 0) * ANG(0, 0, math.pi)
	elseif b.Joke == 3 then -- (the wrong way round)
		b.CF *= ANG(0, math.pi, 0)
	end
	size *= grow
	b.A.CF, b.A.Size = b.CF, size
	G.Rear.CF = ANG(rad(b.Pitch), 0, 0)
	for n in pairs(swing) do G[n].CF = CF(0, lift[n], 0) * ANG(rad(swing[n]), 0, 0) end
	G.Skull.CF = ANG(rad(-0.45 * b.Pitch + 12 * roar - nod), rad(9) * sin(now * 1.3), rad(skull + 3 * sin(now * 1.7)))
	G.Mouth.CF = ANG(rad(-26) * roar, 0, 0)
	s.Big = { At = b.P + UP * 12 * grow, R = 30 * grow }
end

function Show.Step(s, dt, now)
	sets(s, now)
	skies(s, dt, now)
	falls(s, now)
	local b = s.Bear
	if b and b.A then walks(s, b, dt, now)
	elseif s.Night then s.Big = { At = s.Night.CF.Position, R = ROUND / 2 }
	elseif s.Atlas then s.Big = { At = s.Atlas.CF.Position, R = ROUND * BIGGER / 2 }
	else s.Big = nil end

	-- the cub: looks and looks, and then it can't stand still
	local G, f = s.Groups, s.Scale
	local joy = math.max(0, 1 - (now - s.Joy) / 1.6)
	local hop = b and math.abs(sin(now * 7)) * (0.35 + 0.65 * joy) or 0
	local look = (s.Night or s.Atlas) and not b and 1 or 0
	s.Look1 = (s.Look1 or 0) + (look - (s.Look1 or 0)) * math.min(dt * 6, 1)
	local breath = sin(now * 1.8)
	G.Cub.CF = CF(0, (0.42 * hop + 0.02 * breath) * f, 0) * ANG(rad(-7) * s.Look1, 0, rad(5) * sin(now * 7) * (b and 1 or 0))
	G.ArmR.CF = ANG(rad(b and 95 + 22 * sin(now * 15) or 8 + 4 * breath), 0, 0)
	G.ArmL.CF = ANG(rad(b and 95 - 22 * sin(now * 15) or 8 - 4 * breath), 0, 0)
	G.Skull.CF = ANG(rad(-6) * s.Look1 + rad(b and 12 or 0) + rad(2) * breath, rad(b and 9 * sin(now * 2) or 0), rad(5) * sin(now * 0.8))
	G.Cap.CF = ANG(0, 0, rad(7) * sin(now * 2.1) + rad(26) * hop)
	G.Scope.CF = ANG(rad(5) * sin(now * 0.7) + rad(6) * s.Look1, rad(7) * sin(now * 0.43), 0)
	G.Globe.CF = ANG(0, now * 0.9, 0)
	G.Sign.CF = CF(0, 0.12 * sin(now * 1.1) * f, 0) * ANG(0, rad(9) * sin(now * 0.5), rad(4) * sin(now * 0.7) + rad(7) * joy * sin(now * 9))
end

function Show.Cleanup(s)
	if s.Bear then s:Free(s.Bear.A) end
	if s.Night then s:Free(s.Night.A) end
	if s.Atlas then
		s:Free(s.Atlas.A)
		s:Free(s.Atlas.Heap)
	end
	for _, e in ipairs(s.Trails) do s:Free(e.A) end
	s.Bear, s.Night, s.Atlas = nil, nil, nil
	table.clear(s.Trails)
end

return Show
