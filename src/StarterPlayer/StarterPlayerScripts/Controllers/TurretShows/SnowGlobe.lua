-- Snow Globe: little clouds with a bad temper puff out of it, park over the crowd and blow. Then the globe turns over in its cradle,
-- and one like it, but as big as a house, tumbles down over the lane and lands on its head: in there up is down. The snow falls
-- up, the monsters fall up (TurretFx.Held, "Upside"), and when the globe flies home everything comes down again.
-- From the act (Services.Acts.SnowGlobe): Snow, Flurry, Shake, Bump, Fall (listed there).
local ANG, CF, V3, rad, sin, cos = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin, math.cos
local UP = Vector3.yAxis

local SNOW, ICE, SHADE = Color3.fromHex("ffffff"), Color3.fromHex("cfeeff"), Color3.fromHex("a9cdea")
local GOLD, ROYAL = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }, Color3.fromHex("3f6be0")

local WIDE, OVER = 36, 6     -- the big globe: studs across, and how far its middle is over the ground (17 studs round on the ground, room for heads at 15)
local HOME = 0.55            -- seconds it takes to fly off again
local SMALL = 0.16           -- how big it leaves the turret
local ABOVE = 10             -- studs a cloud parks over the crowd
local PARKS = 0.72           -- it is there after this share of its time
local STAYS = 0.55           -- seconds it stays after it blew
local PATCHES, MELT = 5, 3.2 -- patches of snow left on the ground; seconds until they are gone

local Show = { On = {}, Props = {} }

function Show.Props.Big(k) -- (in studs, about its middle, right side up)
	k:Ball(nil, "BigGlass", 0, 0, 0, WIDE, ICE, { transp = 0.87 })
	for _, z in ipairs({ 1, -1 }) do -- (glints where they are up when it lies on its head, one for each side)
		k:Tilt(0, 0, 0, z * 28, z > 0 and 215 or 35, 0)
		k:Box(nil, "BigShine", 0, 0, -17.9, 1.5, 4.6, 0.3, SNOW, { rz = 24, transp = 0.5 })
		k:Tilt()
	end
	k:Disc(nil, "BigRim", 0, -15.2, 0, 22, 2.4, GOLD, { axis = "Y" })
	k:Disc(nil, "BigFoot", 0, -17.4, 0, 19, 3, ROYAL, { axis = "Y" })
	k:Disc(nil, "BigRim", 0, -19.6, 0, 23, 2, GOLD, { axis = "Y" })
	for i = 0, 2 do k:Box(nil, "BigFlake", 0, -20.8, 0, 15, 0.5, 2.2, SNOW, { ry = i * 60 }) end -- (a snowflake under its foot: on top when it lies on its head)
end
function Show.Props.Cloud(k) -- (in studs) it looks to -Z, and down
	k:Ball(nil, "Puff", 0, 0.3, 0, 5.2, SNOW)
	k:Mirror(function(s)
		k:Ball(nil, "Puff", s * 2.9, -0.3, 0.2, 3.9, ICE)
		k:Ball(nil, "Puff", s * 1.4, 1.6, 0.9, 3.2, SNOW)
		k:Box(nil, "Eye", s * 1.05, 0.55, -2.5, 0.7, 0.95, 0.5, k.C.Ink)
		k:Box(nil, "Brow", s * 1.1, 1.3, -2.55, 1.5, 0.38, 0.5, Color3.fromHex("5a7fb0"), { rz = s * 22 })
	end)
	k:Box(nil, "Belly", 0, -1.75, 0.2, 5.6, 0.9, 3.2, SHADE)
	k:Disc(nil, "Mouth", 0, -0.75, -2.5, 1.35, 0.6, k.C.Ink, { axis = "Z" })
end

function Show.Setup(s)
	s.Clouds, s.Patches = {}, {}
end

local function patch(s, at, radius)
	s.NextPatch = (s.NextPatch or 0) % PATCHES + 1
	s.Patches[s.NextPatch] = { At = at, R = radius, T = s.At }
end

---------------------------------------------------------------- the little clouds
function Show.On.Snow(s, from, to, seconds)
	s:Sound("SnowPuff")
	s:Play("Puff", 0.45, function() end)
	local a = s:Actor("Cloud", 0.95 / s.Scale)
	s:Dust(from + UP * 3, 3, SNOW, 2.4)
	table.insert(s.Clouds, { A = a, From = from + UP * 2, To = to + UP * ABOVE, T0 = s.At, D = seconds, Next = 0, No = #s.Clouds })
end
function Show.On.Flurry(s, at, n)
	s:Sound("SnowFlurry", at)
	local r = s.A.SnowRadius
	s:Ring(at, r * 1.1, 0.35, SNOW, 2)
	for i = 1, 5 do
		local a = i * 1.257
		local p = at + V3(cos(a), 0, sin(a)) * r * 0.55
		s:Burst(p + UP * 0.6, { SNOW, ICE }, 4, { Speed = 11, Up = 2.2, Size = 0.75, Life = 0.6 })
		s:Dust(p + UP, 1, SNOW, 3)
	end
	patch(s, at, r)
end

local function clouds(s, now)
	for i = #s.Clouds, 1, -1 do
		local c = s.Clouds[i]
		local a = c.A
		local t = now - c.T0
		if not a or t > c.D + STAYS then
			if a then
				if a.CF then s:Dust(a.CF.Position, 4, SNOW, 2.6) end
				s:Free(a)
			end
			table.remove(s.Clouds, i)
		else
			local k = math.min(t / (c.D * PARKS), 1)
			local e = 1 - (1 - k) ^ 2
			local d = c.To - c.From
			local p = c.From + d * e + UP * 5 * sin(e * math.pi)
			local blow = math.clamp((t - c.D * PARKS) / 0.12, 0, 1)
			local out = math.clamp((c.D + STAYS - t) / 0.2, 0, 1)
			-- it takes a breath, then blows itself flat
			local size = 0.95 * (0.25 + 0.75 * e) * out * (1 + 0.22 * sin(math.min(k * 1.2, 1) * math.pi) - 0.12 * blow)
			local flat = V3(d.X, 0, d.Z)
			flat = flat.Magnitude > 0.5 and flat.Unit or V3(0, 0, -1)
			a.Size = size
			a.CF = CFrame.lookAt(p, p + flat) * ANG(rad(-42) * blow - rad(8) * (1 - blow), 0, rad(7) * sin(now * 9 + i))
				* CF(blow * 0.25 * sin(now * 50), 0, 0)
			if blow > 0 and now > c.Next and t < c.D + STAYS * 0.6 then
				c.Next = now + 0.05
				local n = math.floor(now * 20)
				local ang, r = n * 2.4, s.A.SnowRadius * 0.8 * ((n * 0.618) % 1) ^ 0.5
				local from = p - UP * 1.6
				local to = c.To - UP * ABOVE + V3(cos(ang), 0, sin(ang)) * r
				s:Cube(from, 0.5 + 0.35 * ((n * 0.37) % 1), n % 3 == 0 and ICE or SNOW, 0.3, { V = (to - from) / 0.3, Spin = 2, Shrink = false })
			end
		end
	end
end

---------------------------------------------------------------- the big one
local function gone(s)
	local b = s.Big
	if not b then return end
	s:Free(b.A)
	s:Spot("Shade")
	s.Big = nil
end

function Show.On.Shake(s, at, warn, up)
	gone(s)
	s:Sound("GlobeFly")
	s:Shake(0.3, 0.3)
	s.Big = { A = s:Actor("Big", SMALL / s.Scale), At = at, From = s:Point("Globe", 0, 4.25, 0), T0 = s.At, Warn = warn, Up = up, Next = 0 }
	s:Later(warn, function()
		s:Sound("GlobeLand", at)
		s:Sound("GlobeUp", at)
		s:Shake(1, 0.4, at)
		s:Ring(at, 27, 0.45, SNOW, 3)
		for i = 1, 8 do
			local a = i * math.pi / 4
			local p = at + V3(cos(a), 0, sin(a)) * 17
			s:Burst(p + UP * 0.6, { SNOW, ICE }, 3, { Speed = 13, Up = 2, Size = 0.8, Life = 0.6 })
			s:Dust(p + UP, 1, SNOW, 3.6)
		end
	end)
end
function Show.On.Bump(s, at, n)
	if n > 0 then
		s:Sound("GlobeBump", at)
		s:Shake(0.45, 0.16, at)
		for i = 1, 5 do
			local a = i * 1.257 + 0.5
			s:Spark(at + V3(cos(a) * 9, 15, sin(a) * 9), 3, SNOW, 2.6)
		end
	end
	if s.Big then s.Big.Bump = s.At end
end
function Show.On.Fall(s, at, n)
	s:Sound("GlobeFall", at)
	s:Shake(n > 0 and 1 or 0.4, 0.4, at)
	s:Ring(at, s.A.Radius * 1.2, 0.4, SNOW, 3)
	for i = 1, 9 do
		local a, r = i * 2.4, s.A.Radius * 0.85 * (i / 9) ^ 0.5
		local p = at + V3(cos(a), 0, sin(a)) * r
		p = s:Ground(p.X, p.Z)
		s:Burst(p + UP * 0.6, { SNOW, ICE }, 5, { Speed = 13, Up = 2.7, Size = 0.85, Life = 0.7 })
		s:Dust(p + UP, 1, SNOW, 3.6)
	end
	patch(s, at, s.A.Radius)
	if s.Big then s.Big.Off = s.At end
end

local function big(s, b, now)
	local a, t = b.A, now - b.T0
	local on = b.At + UP * OVER
	if b.Off and now - b.Off > HOME or t > b.Warn + b.Up + 1.5 then gone(s) return end
	if not a then return end
	if b.Off then
		-- up and home, turning over again
		local k = (now - b.Off) / HOME
		local p = on + (b.From + UP * 4 - on) * k * k + UP * 60 * k * (1 - k)
		a.Size = 1 + (SMALL - 1) * k ^ 1.4
		a.CF = CF(p) * b.Face * ANG(math.pi * (1 + k * k), 0, 0)
		s:Spot("Shade")
	elseif t < b.Warn then
		-- out of the turret, growing, over on its head
		local k = t / b.Warn
		local e = k * k * (3 - 2 * k)
		local d = on - b.From
		b.Face = CFrame.lookAt(Vector3.zero, V3(d.X, 0, d.Z).Magnitude > 0.1 and V3(d.X, 0, d.Z) or V3(0, 0, -1))
		a.Size = SMALL + (1 - SMALL) * k ^ 1.6
		a.CF = CF(b.From + d * e + UP * 88 * k * (1 - k) * (1 - 0.35 * k)) * b.Face * ANG(math.pi * e, 0, rad(10) * sin(k * math.pi))
		s:Spot("Shade", b.At, 17 * (0.3 + 0.7 * k), SHADE, 0.75 - 0.3 * k)
	else
		local u = t - b.Warn
		local bump = b.Bump and math.max(1 - (now - b.Bump) / 0.4, 0) or 0
		local rock = rad(5) * math.exp(-u * 5) * sin(u * 26) + rad(2.5) * bump * sin(now * 50)
		a.Size = 1
		a.CF = CF(on + UP * (0.9 * bump * bump)) * (b.Face or CFrame.identity) * ANG(math.pi + rock, rad(6) * u, rock * 0.6)
		s:Spot("Shade", b.At, 17, SNOW, 0.45)
		-- the snow falls up
		if now > b.Next then
			b.Next = now + 0.035
			b.No = (b.No or 0) + 1
			local ang, r = b.No * 2.4, 14 * ((b.No * 0.618) % 1) ^ 0.5
			local p = b.At + V3(cos(ang), 0, sin(ang)) * r
			s:Cube(s:Ground(p.X, p.Z), 0.45 + 0.5 * ((b.No * 0.37) % 1), b.No % 3 == 0 and ICE or SNOW, 0.85, { V = UP * 5, G = -32, Spin = 1 })
		end
	end
end

---------------------------------------------------------------- every frame
function Show.Step(s, dt, now)
	local g, f = s.Groups, s.Scale
	clouds(s, now)
	if s.Big then big(s, s.Big, now) end

	-- the globe in its cradle: rocks, leans back, turns over, and on round home
	local b = s.Big
	local turn, wild = rad(5) * sin(now * 1.1), 1
	if b then
		local t = now - b.T0
		wild = 7
		if b.Off then
			local k = math.min((now - b.Off) / HOME, 1)
			turn = math.pi * (1 + k * k * (3 - 2 * k))
		else
			local k = math.min(t / (b.Warn * 0.9), 1)
			turn = k < 0.3 and rad(-24) * sin(k / 0.3 * math.pi / 2) or rad(-24) + (math.pi + rad(24)) * (1 - (1 - (k - 0.3) / 0.7) ^ 3)
			if k >= 1 then turn += rad(3) * sin(now * 40) end
		end
	end
	local puff = s.Plays.Puff and sin((now - s.Plays.Puff.T0) / s.Plays.Puff.D * math.pi) or 0
	g.Globe.CF = CF(0, 0.22 * f * puff, 0) * ANG(turn, 0, rad(3) * sin(now * 0.8))
	s.Wild = (s.Wild or 1) + (wild - (s.Wild or 1)) * math.min(dt * 5, 1)
	s.Spin = (s.Spin or 0) + dt * s.Wild
	g.FlakesA.CF = CF(0, 0.12 * f * sin(now * 1.9), 0) * ANG(0, s.Spin * 0.9, rad(12) * sin(s.Spin * 0.7))
	g.FlakesB.CF = CF(0, 0.12 * f * cos(now * 1.6), 0) * ANG(rad(14) * sin(s.Spin * 0.6), -s.Spin * 0.7, 0)
	if now > (s.Glint or 0) then
		s.Glint = now + 0.7
		s:Spark(s:Point("Globe", 1.4 * sin(now * 3), 5.6 + 0.7 * cos(now * 5), -1.2), 1, SNOW, 1.2)
	end

	for i, e in pairs(s.Patches) do
		local k = (now - e.T) / MELT
		if k >= 1 then
			s:Spot("Patch" .. i)
			s.Patches[i] = nil
		else
			s:Spot("Patch" .. i, e.At, e.R * math.min((now - e.T) * 6 + 0.3, 1), SNOW, 0.4 + 0.6 * k * k)
		end
	end
end

function Show.Cleanup(s)
	gone(s)
	for _, c in ipairs(s.Clouds) do s:Free(c.A) end
	table.clear(s.Clouds)
end

return Show
