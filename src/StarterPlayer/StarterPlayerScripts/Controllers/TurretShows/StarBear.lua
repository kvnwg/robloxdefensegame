-- Star Bear: a round piece of night rises over the horizon, whatever the time of day. Between its stars somebody draws lines, one by one,
-- while other stars come loose and fall on the lane. When the last line is there it is a bear, and it jumps down: a bear of night sky
-- with stars at its joints, as long as a house. You see the monsters through it. It walks over them, stands up and comes down on them,
-- and when it has had enough it falls apart into stars that go back up. The cub at the telescope is beside itself.
-- From the act (Services.Acts.StarBear): Draw, Stars, Come, Walk, Pound, Gone, Home (listed there).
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
	local n = night(s)
	for i, p in ipairs(points) do
		s:Later((i - 1) * 0.07, function()
			local a = i * 2.2 + s.At
			local from = (n.CF or CF(s.Hitbox.Position + n.Dir * FAR + UP * TALL)) * V3(cos(a) * 34, sin(a) * 28, -2)
			table.insert(s.Trails, { A = s:Actor("Star", 1 / s.Scale), From = from, To = p, T0 = s.At, D = seconds, N = i })
		end)
	end
end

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

function Show.On.Come(s, to, dir, seconds)
	local n = night(s)
	local b = bear(s, to, dir)
	b.Dir = dir
	b.Come = { From = (n.CF or CF(to - dir * 60 + UP * TALL)).Position, To = to, T0 = s.At, D = seconds }
	b.Walk, b.Pound = nil, nil
	n.Pen, n.Left = nil, true -- (the lines went with it)
	s:Sound("BearCome", b.Come.From)
	s:Later(seconds, function()
		s.Joy = s.At
		s:Sound("BearLand", to)
		s:Shake(0.9, 0.5, to)
		s:Ring(to, s.A.ComeRadius * 1.3, 0.5, LINE, 3.4)
		s:Ring(to, s.A.ComeRadius, 0.6, STAR, 1.6)
		for i = 1, 4 do
			local a = i * 1.571 + 0.8
			dirt(s, to + V3(cos(a), 0, sin(a)) * 8, 6, 1.3)
			s:Dust(to + V3(cos(a), 0.2, sin(a)) * 9, 1, LINE, 6)
		end
	end)
end

function Show.On.Walk(s, from, to, dir, paw, seconds)
	local b = bear(s, from, dir)
	b.Walk = { From = b.P, To = to, D0 = b.Dir, D1 = dir, Paw = paw, T0 = s.At, D = seconds }
	b.Come, b.Pound = nil, nil
	local side = V3(-dir.Z, 0, dir.X)
	local at = to + dir * 9 + side * paw * 5
	s:Later(seconds * 0.85, function()
		at = s:Ground(at.X, at.Z)
		s:Sound("BearStep", at)
		s:Shake(0.4, 0.2, at)
		s:Ring(at, s.A.StepRadius, 0.4, LINE, 2)
		dirt(s, at, 6, 0.9)
		s:Spot("Paw" .. paw, at, 4.2, NIGHT, 0.45)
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
	local n = night(s)
	local home = n.CF and n.CF.Position or at + UP * TALL
	s:Ring(at, 16, 0.6, STAR, 2)
	s:Burst(at + UP * 14, { STAR, LINE, NIGHT2 }, 18, { Speed = 22, Up = 1, Size = 1.4, Life = 0.9, Spread = 12 })
	-- its stars go back up
	local i = 0
	for _, p in ipairs({ V3(0, 15, -24), V3(6, 21, -14), V3(-6, 21, -14), V3(0, 23, -3), V3(7, 16, 10), V3(-7, 16, 10), V3(0, 19, 17) }) do
		i += 1
		table.insert(s.Trails, { A = s:Actor("Star", 1 / s.Scale), From = (b.CF or CF(at)) * p, To = home, T0 = s.At + i * 0.05, D = 0.9, N = i, Back = true })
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
				if e.N == 1 then s:Shake(0.25, 0.2, e.To) end
			end
			table.remove(s.Trails, i)
		elseif u >= 0 then
			local k = e.Back and u * u or u ^ 1.3
			local p = e.From:Lerp(e.To, k) + (e.Back and UP * 14 * sin(u * math.pi) or Vector3.zero)
			local q = e.From:Lerp(e.To, math.max(0, k - 0.14)) + (e.Back and UP * 14 * sin(math.max(0, u - 0.12) * math.pi) or Vector3.zero)
			e.A.CF = CFrame.lookAt(p, p + (s.Night and s.Night.Dir or V3(0, 0, -1))) * ANG(0, 0, now * 9 + e.N)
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
	b.CF = CFrame.lookAt(b.P + UP * y, b.P + UP * y + b.Dir) * ANG(0, 0, rad(roll))
	b.A.CF, b.A.Size = b.CF, size
	G.Rear.CF = ANG(rad(b.Pitch), 0, 0)
	for n in pairs(swing) do G[n].CF = CF(0, lift[n], 0) * ANG(rad(swing[n]), 0, 0) end
	G.Skull.CF = ANG(rad(-0.45 * b.Pitch + 12 * roar - nod), rad(9) * sin(now * 1.3), rad(3) * sin(now * 1.7))
	G.Mouth.CF = ANG(rad(-26) * roar, 0, 0)
	s.Big = { At = b.P + UP * 12, R = 30 }
end

function Show.Step(s, dt, now)
	sets(s, now)
	falls(s, now)
	local b = s.Bear
	if b and b.A then walks(s, b, dt, now)
	elseif s.Night then s.Big = { At = s.Night.CF.Position, R = ROUND / 2 }
	else s.Big = nil end

	-- the cub: looks and looks, and then it can't stand still
	local G, f = s.Groups, s.Scale
	local joy = math.max(0, 1 - (now - s.Joy) / 1.6)
	local hop = b and math.abs(sin(now * 7)) * (0.35 + 0.65 * joy) or 0
	local look = s.Night and not b and 1 or 0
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
	for _, e in ipairs(s.Trails) do s:Free(e.A) end
	s.Bear, s.Night = nil, nil
	table.clear(s.Trails)
end

return Show
