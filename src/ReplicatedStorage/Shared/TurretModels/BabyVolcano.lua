-- The Baby Volcano (Legendary): a volcano with a cross baby face, planted in a terracotta flowerpot with a gold rim, beside a daisy.
-- Lava runs down its sides and stands in its crater.
-- Groups: Head (the volcano: turns) > Cone (swells and shakes) > BrowL, BrowR (knit), Eyes (blink), Mouth (opens), Lava (bobs in the
--   crater); Daisy (nods).
return function(k)
	local C = k.C
	local CLAY, CLAY2, SOIL = Color3.fromHex("c8693f"), Color3.fromHex("a9522e"), Color3.fromHex("5a3b28")
	local ROCK, ROCK2, ROCK3 = Color3.fromHex("5a5868"), Color3.fromHex("6a6879"), Color3.fromHex("464455")
	local LAVA, HOT = Color3.fromHex("ff7a2f"), Color3.fromHex("ffc83a")
	local neon = Enum.Material.Neon

	k:Box(nil, "Saucer", 0, 0.36, 0, 3.7, 0.72, 3.7, CLAY2)
	k:Trim(0.36, 3.7, 3.7)
	k:Disc(nil, "Pot", 0, 1.35, 0, 3.1, 1.3, CLAY, { solid = true })
	k:Disc(nil, "Pot", 0, 2.1, 0, 3.6, 0.7, CLAY)
	k:Disc(nil, "Rim", 0, 2.65, 0, 4.1, 0.62, CLAY2)
	k:Disc(nil, "RimGold", 0, 2.92, 0, 4.14, 0.16, C.Gold)
	k:Disc(nil, "Soil", 0, 2.96, 0, 3.6, 0.2, SOIL)

	k:Group("Head", nil, 0, 3, 0)
	k:Group("Cone", "Head", 0, 3, 0)
	-- the mountain: eight-sided steps, narrower and narrower
	for i, w in ipairs({ 3.5, 3, 2.55, 2.15, 1.8 }) do
		local y = 2.75 + i * 0.74
		k:Box("Cone", "Rock", 0, y, 0, w, 0.76, w, i % 2 == 0 and ROCK or ROCK2)
		k:Box("Cone", "Rock", 0, y - 0.05, 0, w * 0.83, 0.72, w * 0.83, i % 2 == 0 and ROCK3 or ROCK, { ry = 45 })
	end
	-- the crater: lava up to the brim, and over it
	k:Group("Lava", "Cone", 0, 6.7, 0)
	k:Box("Lava", "Lava", 0, 6.9, 0, 1.5, 0.5, 1.5, LAVA, { mat = neon })
	k:Box("Lava", "Lava", 0, 6.88, 0, 1.4, 0.44, 1.4, LAVA, { mat = neon, ry = 45 })
	k:Box("Lava", "Lava", 0.1, 7.15, 0.05, 0.85, 0.36, 0.85, HOT, { mat = neon, ry = 20 })
	-- x, y, z, how far down, how wide: down the steps, on the front left all the way over the rim of the pot
	for _, r in ipairs({ { -0.62, 6.35, -0.98, 1, 0.55 }, { -1.36, 5.25, -0.9, 1.1, 0.55 }, { -1.62, 4.1, -1.1, 1.5, 0.6 }, { -1.55, 2.95, -1.55, 1.1, 0.6 },
		{ 0.99, 6.35, -0.2, 1, 0.6 }, { 1.38, 5.35, 0.1, 1.2, 0.6 }, { 1.62, 4.2, 0.25, 1.3, 0.55 }, { -0.99, 6.4, 0.5, 0.9, 0.5 }, { 0.2, 6.2, 0.99, 1.3, 0.7 } }) do
		local side = math.abs(r[1]) > math.abs(r[3])
		k:Box("Cone", "Run", r[1], r[2], r[3], side and 0.3 or r[5], r[4], side and r[5] or 0.3, LAVA, { mat = neon })
	end

	-- the face
	k:Group("Eyes", "Cone", 0, 5.4, -1.3)
	k:Group("Mouth", "Cone", 0, 4.2, -1.6)
	k:Box("Mouth", "Mouth", 0, 4.18, -1.76, 1.3, 0.7, 0.16, C.Ink)
	k:Box("Mouth", "Glow", 0, 4, -1.81, 1, 0.26, 0.12, LAVA, { mat = neon })
	k:Box("Mouth", "Tooth", 0.28, 4.4, -1.85, 0.28, 0.24, 0.1, C.White)
	k:Mirror(function(s)
		k:Box("Eyes", "Eye", s * 0.6, 5.32, -1.45, 0.86, 0.86, 0.3, C.White)
		k:Box("Eyes", "Pupil", s * 0.46, 5.22, -1.63, 0.38, 0.46, 0.1, C.Ink)
		local b = k:Group(s > 0 and "BrowR" or "BrowL", "Cone", s * 0.6, 5.84, -1.6)
		k:Box(b, "Brow", s * 0.6, 5.82, -1.6, 1.12, 0.36, 0.5, ROCK3, { rz = s * 20 })
		k:Box("Cone", "Cheek", s * 1.08, 4.62, -1.56, 0.46, 0.3, 0.12, C.Pink)
	end)

	-- a daisy that has seen better days
	k:Group("Daisy", nil, 1.62, 3, -1.15)
	k:Box("Daisy", "Stem", 1.7, 3.55, -1.25, 0.18, 1.2, 0.18, C.Green, { rz = -8 })
	k:Box("Daisy", "Leaf", 1.45, 3.35, -1.3, 0.5, 0.12, 0.3, C.Green, { rz = -25 })
	k:Box("Daisy", "Petals", 1.8, 4.2, -1.32, 0.95, 0.32, 0.16, C.White)
	k:Box("Daisy", "Petals", 1.8, 4.2, -1.32, 0.32, 0.95, 0.16, C.White)
	k:Box("Daisy", "Heart", 1.8, 4.2, -1.42, 0.4, 0.4, 0.16, C.Yellow)
	k:Muzzle(0, 7.3, 0)
end
