-- The Hungry Chest: throws its lid open and spits gold and gems onto the lane, where they glitter. Monsters come running. Then teeth
-- grow out of the ground round them: they are standing in a mouth. A lid as big as a house swings over and slams shut, chews and
-- sinks away, while the chest on the wall munches with full cheeks. It spits the living out one after the other, burps, and
-- bones and gold clatter down.
-- From the act (Services.Acts.HungryChest): Bait(where, seconds in the air, seconds it lies there, how wide the jaws are);
--   Snap(where, how wide, those it swallowed, where each comes out, seconds till then, monsters bitten); Burp(how many died, how many
--   Coins they left).
-- Piloted its mouth lies open in the lane all the time (Controllers.TurretFx.ChestMaw): Maw(where, the way it looks), Maw() = gone; Coin(where, seconds in
--   the air); Snap and Burp come out of that one then.
local ChestMaw = require(script.Parent.Parent.TurretFx.ChestMaw)
local ANG, CF, V3, rad, sin = CFrame.Angles, CFrame.new, Vector3.new, math.rad, math.sin
local hex = Color3.fromHex
local WOOD, WOOD2, DARK, GOLD, GOLD2 = hex("a3622f"), hex("8a4f25"), hex("2a1620"), hex("f7ca45"), hex("f0b429")
local WHITE, RED, BLUE, GREEN, BONE = hex("fbf7ea"), hex("d63a4c"), hex("56b8ec"), hex("58b947"), hex("fff3df")
local EARTH, DUST = { hex("8f6236"), hex("7fae4a"), hex("6e4b26") }, hex("d8cfae")
local LOOT = { GOLD, GOLD2, RED, BLUE }
local OPEN = 40    -- degrees its lid stands open at rest (as in the model)
local RISE = 0.42  -- seconds before the snap the teeth start to grow
local SWING = 0.13 -- seconds the big lid takes to come down
local GONE = 0.75  -- seconds after the snap until the jaws are back in the ground
local SPIT = 0.5   -- seconds a monster flies out again

local Show = { On = {}, Props = {} }
ChestMaw.Props(Show.Props)

function Show.Props.Loot(k) -- 1.2 high, its middle at 0
	k:Box(nil, "Gold", 0, -0.44, 0, 1.7, 0.36, 1.5, GOLD, { ry = 12 })
	k:Disc(nil, "Coin", 0.95, -0.48, 0.5, 0.7, 0.12, GOLD2, { rx = 10 })
	k:Disc(nil, "Coin", -0.9, -0.46, 0.6, 0.65, 0.12, GOLD, { rz = 14 })
	k:Disc(nil, "Coin", -0.3, -0.48, -1, 0.7, 0.12, GOLD2)
	k:Box(nil, "Gold", 0.05, -0.14, 0, 1.2, 0.34, 1.1, GOLD2, { ry = 40 })
	k:Box(nil, "Gold", 0, 0.14, 0, 0.7, 0.3, 0.7, GOLD, { ry = 15 })
	k:Box(nil, "Gem", 0.6, -0.1, -0.6, 0.45, 0.45, 0.45, RED, { rx = 45, ry = 30 })
	k:Box(nil, "Gem", -0.6, -0.1, -0.5, 0.42, 0.42, 0.42, BLUE, { rx = 45, ry = 10 })
	k:Box(nil, "Gem", 0.1, 0.42, 0, 0.42, 0.42, 0.42, GREEN, { rx = 45, ry = 50 })
end
function Show.Props.Bone(k)
	k:Box(nil, "Bone", 0, 0, 0, 1.5, 0.3, 0.3, BONE)
	for x = -1, 1, 2 do for z = -1, 1, 2 do k:Box(nil, "Bone", x * 0.75, 0, z * 0.18, 0.36, 0.36, 0.34, BONE) end end
end
function Show.Props.Skull(k)
	k:Box(nil, "Skull", 0, 0.1, 0, 1.1, 0.95, 1, BONE)
	k:Box(nil, "Jaw", 0, -0.5, -0.1, 0.7, 0.3, 0.7, BONE)
	for x = -1, 1, 2 do k:Box(nil, "Socket", x * 0.26, 0.08, -0.5, 0.28, 0.32, 0.08, DARK) end
end

-- the jaws in the ground: 1 unit = from the middle to the side; the lid hinges at the back
function Show.Props.Jaws(k)
	k:Group("Low", nil, 0, 0, 0)
	k:Box("Low", "Floor", 0, 0.05, 0, 1.84, 0.08, 1.6, DARK)
	k:Box("Low", "Throat", 0, 0.08, 0.1, 1, 0.05, 0.9, RED)
	for s = -1, 1, 2 do
		k:Box("Low", "Rim", s * 0.95, 0.02, 0, 0.16, 0.24, 1.8, GOLD)
		k:Box("Low", "Rim", 0, 0.02, s * 0.85, 1.8, 0.24, 0.16, GOLD)
		k:Box("Low", "Tooth", s * 0.945, 0.16, 0.32, 0.36, 0.36, 0.12, WHITE, { ry = 90, rz = 45 })
		k:Box("Low", "Tooth", s * 0.945, 0.16, -0.3, 0.36, 0.36, 0.12, WHITE, { ry = 90, rz = 45 })
	end
	for i = -1.5, 1.5 do k:Box("Low", "Tooth", i * 0.5, 0.16, -0.84, 0.36, 0.36, 0.12, WHITE, { rz = 45 }) end
	k:Group("Up", nil, 0, 0.12, 0.85)
	k:Box("Up", "Lid", 0, 0.36, 0, 1.92, 0.44, 1.76, WOOD)
	k:Box("Up", "Lid", 0, 0.66, 0, 1.88, 0.2, 1.36, WOOD2)
	k:Box("Up", "Lid", 0, 0.8, 0, 1.84, 0.12, 0.8, WOOD)
	k:Box("Up", "Band", 0, 0.18, 0, 2.04, 0.14, 1.86, GOLD)
	k:Box("Up", "Palate", 0, 0.1, 0, 1.7, 0.03, 1.5, DARK)
	for s = -1, 1, 2 do
		k:Box("Up", "Strap", s * 0.58, 0.38, 0, 0.24, 0.46, 1.84, GOLD)
		k:Box("Up", "Strap", s * 0.58, 0.68, 0, 0.24, 0.22, 1.42, GOLD)
		k:Box("Up", "Eye", s * 0.3, 0.42, -0.9, 0.3, 0.2, 0.06, hex("ffe14a"), { mat = Enum.Material.Neon })
		k:Box("Up", "Pupil", s * 0.26, 0.42, -0.94, 0.09, 0.2, 0.04, DARK)
	end
	k:Box("Up", "Lock", 0, 0.22, -0.95, 0.36, 0.36, 0.1, GOLD2)
	for i = -1, 1 do k:Box("Up", "Tooth", i * 0.5, 0.08, -0.8, 0.36, 0.36, 0.12, WHITE, { rz = 45 }) end
end

function Show.Setup(s) s.Lid, s.Want, s.Bulge, s.Quick = 0, 0, 0, 9 end

local function mouth(s) return s.Maw and ChestMaw.Mouth(s) or s:Point("Head", 0, 5.4, -1.2) end

function Show.On.Maw(s, at, yaw) ChestMaw.Lie(s, at, yaw) end
function Show.On.Coin(s, to, toss) if s.Maw then ChestMaw.Coin(s, to, toss) end end
function Show.On.Lick(s) if s.Maw then ChestMaw.Lick(s) end end
function Show.On.Ripe(s, on) if s.Maw then ChestMaw.Ripe(s, on) end end
function Show.On.Bite(s) if s.Maw then ChestMaw.Bite(s) end end -- (its pilot's own client: before the server knows)

function Show.On.Bait(s, at, toss, wait, wide)
	s.Want, s.Quick = 26, 26
	s:Sound("ChestBait")
	s:Later(toss * 0.8, function() s.Want = 0 end)
	local from = mouth(s)
	s:Burst(from, LOOT, 8, { Speed = 12, Up = 1.6, Size = 0.4 })
	s.Loot = s:Throw("Loot", { from, at, at }, { 0, toss, toss + wait }, { 0, 6 + 0.12 * (at - from).Magnitude, 0 }, {
		Radius = 0.6, Studs = 1.2 * s.Scale, Upright = true,
		OnLeg = function(_, p)
			s:Sound("ChestBait", p, { Speed = 1.25 })
			s:Burst(p + V3(0, 0.6, 0), LOOT, 8, { Speed = 11, Size = 0.4, Ground = p.Y })
			s:Ring(p, s.A.Lure, 0.5, GOLD, 0.9)
			s:Spot("Glow", p, 3.4 * s.Scale, GOLD, 0.55)
			for i = 1, 3 do s:Later(i * wait / 4, function() s:Spark(p + V3(sin(i * 2.4) * 1.6, 1.8, math.cos(i * 2.4) * 1.6), 2, GOLD, 1) end) end
		end,
	})
	-- the ground opens under it
	s:Later(toss + wait - RISE, function()
		if s.Gone then return end
		local a = s:Actor("Jaws", 1)
		if not a then return end
		s:Sound("ChestOpen", at)
		s:Burst(at + V3(0, 0.4, 0), EARTH, 16, { Speed = 17, Size = 0.8, Ground = at.Y })
		local d = V3(s.Hitbox.Position.X - at.X, 0, s.Hitbox.Position.Z - at.Z)
		local turn = CFrame.lookAt(Vector3.zero, d.Magnitude > 1 and d or V3(0, 0, -1)) -- (it opens towards the chest: you look into it from your wall)
		s.Jaws = s.Jaws or {}
		table.insert(s.Jaws, { A = a, At = at, Turn = turn, T0 = s.At, R = wide })
	end)
end

function Show.On.Snap(s, at, wide, list, lands, seconds, n)
	s:Spot("Glow")
	if s.Maw and (at - s.Maw.At).Magnitude < 1 then -- (not the one it was at by itself when somebody got on)
		if not s.Mine then ChestMaw.Bite(s) end
		ChestMaw.Snap(s, list, lands, seconds)
		s.Want, s.Quick, s.ChewTill = -OPEN, 60, s.At + s.A.Pilot.Chew * 0.8 -- (the chest on the wall chews with it)
		s:Later(s.A.Pilot.Chew * 0.8, function() s.Want, s.Quick = 0, 14 end)
		return
	end
	s:Sound("ChestSnap", at)
	s:Ring(at, wide * 1.35, 0.35, DUST, 2)
	s:Burst(at + V3(0, 1, 0), { GOLD, GOLD2, EARTH[1], WHITE }, 26, { Speed = 26, Size = 0.85, Ground = at.Y })
	for i = 1, 6 do s:Dust(at + V3(math.cos(i * 1.047), 0.05, sin(i * 1.047)) * wide, 2, DUST, 2.6) end
	-- the chest on the wall has its mouth full
	local count = #list
	if n == 0 then return end
	s.Want, s.Quick = -OPEN, 60
	s.ChewTill = s.At + math.max(seconds - SPIT - (count - 1) * 0.06, 0.4)
	s:Later(s.ChewTill - s.At, function() s.Want, s.Quick = count > 0 and 18 or 0, 30 end)
	s:Later(seconds + 0.1, function() s.Want, s.Quick = 0, 9 end)
	for i, m in ipairs(list) do
		local land, late, turn = lands[i], (count - i) * 0.06, i * 2.1
		s:Carry(m, seconds, function(_, t, h)
			local left = seconds - t - late
			if left > SPIT then return nil end -- (in there)
			local f = math.clamp(1 - left / SPIT, 0, 1)
			local from, to = mouth(s), land + V3(0, 0.6 * h.Size, 0)
			local p = from:Lerp(to, f) + V3(0, (5 + 0.14 * (to - from).Magnitude) * 4 * f * (1 - f), 0)
			return CF(p) * ANG(f * 11 + turn, turn, 0) * ANG(rad(-90) * f, 0, 0)
		end)
		s:Later(math.max(seconds - late - SPIT, 0), function()
			s:Sound("ChestSpit", nil, { Speed = 0.9 + i * 0.05 })
			s:Burst(mouth(s), { WHITE, BLUE }, 2, { Speed = 9, Size = 0.34 })
		end)
		s:Later(seconds - late, function() s:Dust(land, 2, DUST, 1.2) end)
	end
end

function Show.On.Burp(s, dead, coins)
	s:Later(0.12, function()
		s:Sound("ChestBurp")
		s.Want, s.Quick = 30, 40
		s:Later(0.35, function() s.Want, s.Quick = 0, 9 end)
		local from = mouth(s)
		s:Dust(from, 3, hex("b9d98a"), 1.8)
		if coins > 0 then s:Burst(from, { GOLD, GOLD2 }, 6 + 2 * dead, { Speed = 14, Up = 2, Size = 0.45 }) end
		for i = 1, math.min(dead, 4) do
			local a = i * 1.9 + s.At
			local out = s:Point("Head", sin(a) * 3.5, 0, -6 - 2.2 * i % 5)
			local to = s:Ground(out.X, out.Z)
			s:Throw(i == 1 and "Skull" or "Bone", { from, to, to }, { 0, 0.7 + 0.05 * i, 2.2 }, { 0, 5 + i, 0 }, {
				Radius = 0.35, Studs = 0.75 * s.Scale, OnLeg = function(_, p) s:Dust(p, 1, DUST, 0.9) end,
			})
		end
	end)
end

function Show.Step(s, dt, now)
	ChestMaw.Step(s, dt, now)
	local g, sc = s.Groups, s.Scale
	-- the lid: where it wants to be, munching while its mouth is full
	local want = s.Want
	local chewing = now < (s.ChewTill or 0)
	if chewing then
		local c = sin(now * 15)
		want = -OPEN + 11 * math.max(c, 0)
		if c > 0 ~= s.Was then
			s.Was = c > 0
			if not s.Was then s:Sound("ChestMunch") end
		end
	elseif want == 0 then want = 3 * sin(now * 1.9) end
	s.Lid += (want - s.Lid) * math.min(dt * s.Quick, 1)
	g.Lid.CF = ANG(rad(s.Lid), 0, 0)
	s.Bulge += ((chewing and 0.09 or 0) - s.Bulge) * math.min(dt * 14, 1)
	-- (all of it leans into every bite)
	local hop = chewing and math.abs(sin(now * 15)) or 0
	g.Head.CF = CF(0, 0.12 * hop * sc, 0) * ANG(rad(-5) * math.max(s.Lid, 0) / 26, 0, rad(3.5) * (chewing and sin(now * 7.5) or 0.25 * sin(now * 1.1)))
	g.Gold.CF = CF(0, (0.05 * sin(now * 1.9) + 0.25 * math.max(s.Lid, 0) / 26) * sc, 0)
	g.Gold.Size = 1 + s.Bulge
	g.Tongue.Long = 1 + 0.12 * sin(now * 2.3) + 0.25 * math.max(s.Lid, 0) / 26
	g.Tongue.CF = ANG(0, 0, rad(4) * sin(now * 2.9))
	local blink = now % 3.1 < 0.12
	g.Eyes.Long = blink and 0.12 or 1
	g.Eyes.CF = CF(0.12 * sin(now * 0.8) * sc, 0, 0)
	if now >= (s.NextGlint or 0) and s.Lid > -10 then
		s.NextGlint = now + 0.7
		s:Spark(s:Point("Gold", sin(now * 5) * 1.3, 5.3, -0.6), 1, GOLD, 0.8)
	end
	-- the jaws in the ground
	for i = #(s.Jaws or {}), 1, -1 do
		local j = s.Jaws[i]
		local t = now - j.T0 - RISE -- (0 = the snap)
		if t > GONE then
			s:Free(j.A)
			table.remove(s.Jaws, i)
		else
			local up = math.clamp((t + RISE) / (RISE * 0.4), 0, 1)
			up = 1 - (1 - up) ^ 3
			local lid, y, tilt = 0, -0.62 * (1 - up), 0
			if t < -SWING then lid = 108 * math.clamp((t + RISE) / (RISE * 0.55), 0, 1) elseif t < 0 then lid = 108 * (1 - ((t + SWING) / SWING) ^ 2) elseif t < 0.42 then
				lid = 13 * math.abs(sin(t * 15)) * (1 - t / 0.42) -- chews
				tilt = rad(3) * sin(t * 30) * (1 - t / 0.42)
			else y = -1.15 * ((t - 0.42) / (GONE - 0.42)) ^ 2 end
			j.A.CF = CF(j.At + V3(0, y * j.R, 0)) * j.Turn * ANG(0, 0, tilt)
			j.A.Size = j.R
			j.A.Groups.Up.CF = ANG(rad(lid), 0, 0)
			if t > 0.42 and not j.Down then
				j.Down = true
				s:Burst(j.At + V3(0, 0.4, 0), EARTH, 8, { Speed = 12, Size = 0.7, Ground = j.At.Y })
			end
		end
	end
end

function Show.Cleanup(s)
	ChestMaw.Cleanup(s)
	s:Spot("Glow")
end

return Show
