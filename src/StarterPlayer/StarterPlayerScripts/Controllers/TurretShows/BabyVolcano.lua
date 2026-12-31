-- The Baby Volcano: puffs up, burps, and lumps of lava fly over the lane. Each splashes and stays: a glowing pool with a dark crust that
-- bubbles, then cools and shrinks. With every wave its brows sink lower, it glows hotter and shakes more; every so often it goes
-- red, thumps up and down and erupts: a fountain, and lava everywhere.
-- From the act (Services.Acts.BabyVolcano): Burp(where each lump lands, seconds till they come out, seconds in the air, how wide the
--   pools are, is it a tantrum). State Angry = 0 to 1.
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local LAVA, HOT, RED, CRUST, SMOKE = hex("ff7a2f"), hex("ffc83a"), hex("e8431f"), hex("4a3540"), hex("6f6b78")
local FIRE = { LAVA, HOT, RED }
local NEON = Enum.Material.Neon

local Show = { On = {}, Props = {} }

function Show.Props.Lump(k)
	k:Box(nil, "Lump", 0, 0, 0, 1.4, 1.4, 1.4, LAVA, { mat = NEON })
	k:Box(nil, "Lump", 0.1, 0.1, 0, 1.9, 0.8, 0.8, HOT, { mat = NEON })
	k:Box(nil, "Lump", -0.1, 0, 0.1, 0.8, 1.9, 0.8, LAVA, { mat = NEON })
	k:Box(nil, "Crust", 0.5, 0.55, -0.4, 0.7, 0.6, 0.7, CRUST, { ry = 20 })
	k:Box(nil, "Crust", -0.55, -0.3, 0.5, 0.7, 0.7, 0.6, CRUST, { ry = -15 })
end

-- 1 in radius; three steps, like everything here
function Show.Props.Pool(k)
	k:Box(nil, "Crust", 0, 0.05, 0, 1.76, 0.07, 0.95, CRUST, { ry = 10 })
	k:Box(nil, "Crust", 0, 0.05, 0, 1.0, 0.07, 1.78, CRUST, { ry = 4 })
	k:Box(nil, "Crust", 0, 0.05, 0, 1.42, 0.07, 1.42, CRUST, { ry = 38 })
	k:Box(nil, "Lava", 0, 0.07, 0, 1.5, 0.09, 0.8, LAVA, { mat = NEON, ry = 10 })
	k:Box(nil, "Lava", 0, 0.07, 0, 0.86, 0.09, 1.5, LAVA, { mat = NEON, ry = 4 })
	k:Box(nil, "Lava", 0, 0.07, 0, 1.18, 0.09, 1.18, LAVA, { mat = NEON, ry = 38 })
	k:Box(nil, "Hot", 0.1, 0.09, -0.12, 0.72, 0.1, 0.4, HOT, { mat = NEON, ry = 24 })
	k:Box(nil, "Hot", 0.02, 0.09, -0.02, 0.4, 0.1, 0.72, HOT, { mat = NEON, ry = 12 })
	k:Box(nil, "Skin", -0.42, 0.1, 0.36, 0.34, 0.1, 0.24, CRUST, { ry = 30 })
	k:Box(nil, "Skin", 0.5, 0.1, 0.3, 0.26, 0.1, 0.3, CRUST, { ry = -20 })
	k:Box(nil, "Skin", 0.1, 0.1, -0.56, 0.36, 0.1, 0.2, CRUST, { ry = 8 })
end

function Show.Setup(s) s.Pools, s.Angry, s.Puff, s.Rage, s.NextSmoke = {}, 0, 0, 0, 0 end

local function crater(s) return s:Point("Cone", 0, 7.2, 0) end

local function pool(s, at, wide)
	if s.Gone then return end -- (lands after the volcano was sold: only a splash)
	local a = s:Actor("Pool", 0.01)
	if a then table.insert(s.Pools, { A = a, At = at, R = wide, T0 = s.At, Turn = at.X * 1.7 + at.Z, Next = s.At + 0.4 }) end
	if #s.Pools > s.A.Pools then s:Free(table.remove(s.Pools, 1).A) end
end

function Show.On.Burp(s, points, swell, fly, wide, big)
	if big then s:Sound("LavaTantrum") end
	s:Play("Burp", swell + (big and 0.8 or 0.4), function(k)
		local t = k * (swell + (big and 0.8 or 0.4))
		if t < swell then
			s.Puff = sin(t / swell * math.pi / 2)
			s.Rage = big and s.Puff or 0
		else
			local e = (t - swell) / (big and 0.8 or 0.4)
			s.Puff = -(1 - e) * math.cos(e * 9)
			s.Rage = big and 1 - e or 0
		end
	end, function() s.Puff, s.Rage = 0, 0 end)
	s:Later(swell, function()
		local from = crater(s)
		s:Sound(big and "LavaErupt" or "LavaBurp", nil, { Speed = 1.1 - 0.25 * s.Angry })
		s:Burst(from, FIRE, big and 34 or 10, { Speed = big and 26 or 13, Up = big and 2.6 or 1.8, Size = big and 0.95 or 0.6 })
		s:Dust(from + V3(0, 1, 0), big and 8 or 3, SMOKE, big and 3 or 1.8)
		if big then
			-- a column of lava, thick and wobbling, that falls back in
			s:Play("Fountain", 0.75, function(k)
				local up, high = crater(s) - V3(0, 0.6 * s.Scale, 0), 12 * s.Scale * sin(math.min(k * 1.15 + 0.12, 1) * math.pi)
				local pts = {}
				for i = 0, 5 do pts[i + 1] = up + V3(sin(k * 30 + i * 1.7) * 0.12 * i, high * i / 5, math.cos(k * 26 + i * 2.1) * 0.12 * i) * s.Scale / 1.5 end
				s:Rope("Fountain", pts, 1.35 * s.Scale, 2 * s.Scale * (1 - 0.6 * k), LAVA)
				s:Rope("Core", { pts[1], pts[4], pts[6] + V3(0, 0.8, 0) }, 1 * s.Scale, 1.4 * s.Scale * (1 - 0.6 * k), HOT)
			end, function()
				s:Rope("Fountain")
				s:Rope("Core")
			end)
		end
		for i, at in ipairs(points) do
			local air = fly + (i - 1) * 0.05
			s:Throw("Lump", { from, at }, { 0, air }, { 0, (big and 15 or 10) + 0.12 * (at - from).Magnitude }, {
				Radius = 0.9, Studs = (big and 1.35 or 1.55) * s.Scale,
				OnEnd = function(p)
					s:Sound("LavaPlop", p)
					s:Burst(p + V3(0, 0.5, 0), FIRE, big and 5 or 9, { Speed = 15, Size = 0.65, Up = 1.4, Ground = p.Y })
					s:Ring(p, s.A.Splash, 0.28, HOT, 0.9)
					pool(s, p, wide)
				end,
			})
		end
	end)
end

function Show.Step(s, dt, now)
	local g, sc = s.Groups, s.Scale
	s.Angry += ((s.State.Angry or 0) - s.Angry) * math.min(dt * 2, 1)
	local cross, puff = s.Angry, s.Puff
	-- it swells and shrinks as it breathes, and shakes with rage
	local breath = sin(now * (2 + 2 * cross))
	local shake = (0.02 + 0.05 * cross + 0.16 * s.Rage) * sc
	g.Cone.Size = 1 + 0.05 * cross + 0.012 * breath + 0.1 * math.max(puff, 0)
	g.Cone.Long = 1 + 0.05 * cross - 0.02 * breath - 0.1 * puff
	g.Cone.CF = CF(shake * sin(now * 47), 0, 0) * ANG(0, 0, rad(1.5) * sin(now * 1.3) + rad(5) * s.Rage * sin(now * 31))
	local f, l = g.Cone.Size, g.Cone.Long
	-- what hangs on the cone goes with its size
	for _, name in ipairs({ "Eyes", "Mouth", "BrowL", "BrowR", "Lava" }) do
		local at = g[name].Rel.Position
		g[name].CF = CF(at.X * (f - 1), at.Y * (l - 1), at.Z * (f - 1))
	end
	local knit = rad(-5 + 16 * cross + 14 * s.Rage)
	g.BrowL.CF *= CF(0, (0.12 - 0.3 * cross) * sc, 0) * ANG(0, 0, -knit)
	g.BrowR.CF *= CF(0, (0.12 - 0.3 * cross) * sc, 0) * ANG(0, 0, knit)
	local blink = now % 3.7 < 0.13
	g.Eyes.Long = blink and 0.12 or 1 + 0.15 * s.Rage
	g.Mouth.Long = 0.75 + 0.35 * cross + 1.1 * math.max(-puff, 0) + 0.5 * s.Rage - 0.35 * math.max(puff, 0) * (1 - s.Rage)
	g.Lava.CF *= CF(0, (0.08 * sin(now * 3.1) + 0.45 * math.max(puff, 0) - 0.5 * math.max(-puff, 0)) * sc, 0) * ANG(0, now * 0.4, 0)
	g.Daisy.CF = ANG(rad(6) * sin(now * 1.7) + rad(24) * s.Rage, 0, rad(8) * sin(now * 1.1))
	if now >= s.NextSmoke then
		s.NextSmoke = now + 1.3 - 0.8 * cross
		local at = crater(s)
		s:Dust(at + V3(0, 0.8, 0), 1, SMOKE, 1.4 + cross)
		if cross > 0.4 then s:Cube(at, 0.4 * sc, HOT, 0.8, { Glow = true, V = V3(sin(now * 9) * 4, 9, math.cos(now * 7) * 4), G = 14 }) end
	end
	-- the pools
	for i = #s.Pools, 1, -1 do
		local p = s.Pools[i]
		local t = now - p.T0
		local left = s.A.Stay - t
		if left <= 0 then
			s:Free(p.A)
			table.remove(s.Pools, i)
		else
			local k = math.min(t / 0.22, 1)
			k = 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2 -- (splashes out a little too far)
			local size = p.R * k * (left < 0.9 and 0.25 + 0.75 * (left / 0.9) or 1) * (1 + 0.025 * sin(now * 5 + p.Turn))
			p.A.CF = CF(p.At + V3(0, left < 0.9 and -0.35 * (1 - left / 0.9) or 0.02 * (i % 4), 0)) * ANG(0, p.Turn, 0)
			p.A.Size = size
			if now >= p.Next and left > 1 then -- blub
				p.Next = now + 0.55 + (p.Turn * 7 % 1) * 0.5
				local a = now * 3.3 + p.Turn
				s:Cube(p.At + V3(math.cos(a), 0.2, sin(a)) * p.R * 0.5, 0.75, HOT, 0.55, { Glow = true, V = V3(0, 7, 0), G = 22 })
			end
		end
	end
end

function Show.Cleanup(s)
	s:Rope("Fountain")
	s:Rope("Core")
end

return Show
