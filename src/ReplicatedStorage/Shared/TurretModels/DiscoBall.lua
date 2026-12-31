-- Disco Ball (Legendary): a mirror ball in star shades with a propeller on top, hanging from a gold arm over a small dance floor
-- between two speakers. When there is a crowd it flies out over it.
-- Groups: Head (the arm turns over the lane) > Flyer (leaves the arm, all of it) > Ball (spins), Shades (look ahead), Rotor (its
--   propeller); Cones (thump), Tile1 to Tile4 (the floor's lights, their colour is the show's).
return function(k)
	local C = k.C
	-- silver, light and dark, with patches of the party's colours: that is what makes a ball of blocks a mirror ball
	local MIRROR = { Color3.fromHex("9fb2e6"), Color3.fromHex("eef3ff"), Color3.fromHex("ff8fd0"), Color3.fromHex("c3d0f7"), Color3.fromHex("6fdcff"),
		Color3.fromHex("ffffff"), Color3.fromHex("7f8fcf"), Color3.fromHex("b48bff"), Color3.fromHex("dbe4ff") }
	local BLACK, FLOOR = Color3.fromHex("3a3350"), Color3.fromHex("5b4f86")
	local CASE = Color3.fromHex("6f50b8")
	local PINK = Color3.fromHex("ff5fb0")

	-- a round stage
	k:Disc(nil, "Stage", 0, 0.45, 0, 3.9, 0.9, BLACK, { solid = true })
	k:Trim(0.45, 3.9, 3.9, { round = true })
	k:Disc(nil, "Floor", 0, 0.95, 0, 3.5, 0.2, FLOOR)
	-- the dance floor
	local TILE = { Color3.fromHex("ff5fb0"), Color3.fromHex("4fd8ff"), Color3.fromHex("ffd23a"), Color3.fromHex("a06bff") }
	for i, at in ipairs({ { -0.55, -0.85 }, { 0.55, -0.85 }, { -0.55, 0.25 }, { 0.55, 0.25 } }) do
		k:Group("Tile" .. i, nil, at[1], 1.08, at[2])
		k:Box("Tile" .. i, "Tile", at[1], 1.08, at[2], 1, 0.14, 1, TILE[i], { glow = true })
	end

	k:Group("Head", nil, 0, 1.05, 0)
	-- the arm: a big cane that bends over the lane
	k:Box("Head", "MastFoot", 0, 1.35, 1.4, 1, 0.6, 1, PINK)
	k:Box("Head", "Mast", 0, 3.5, 1.4, 0.55, 4.2, 0.55, C.Gold)
	k:Box("Head", "Bend", 0, 6.12, 1.05, 0.61, 1.5, 0.55, C.Gold, { rx = -32 })
	k:Box("Head", "Bend", 0, 6.95, 0.1, 0.55, 1.6, 0.55, C.Gold, { rx = -68 })
	k:Box("Head", "Boom", 0, 7.2, -1.15, 0.61, 0.55, 1.7, C.Gold)
	k:Box("Head", "Star", 0, 7.2, -2.08, 0.92, 0.92, 0.24, PINK, { rz = 45 })
	k:Box("Head", "Star", 0, 7.2, -2.1, 0.92, 0.92, 0.24, PINK)

	-- the ball
	k:Box("Head", "Hook", 0, 6.66, -1.95, 0.24, 0.5, 0.24, BLACK)
	k:Group("Flyer", "Head", 0, 4.5, -1.95)
	k:Group("Rotor", "Flyer", 0, 6.36, -1.95)
	k:Box("Rotor", "Blade", 0, 6.36, -1.95, 2.3, 0.12, 0.42, PINK, { ry = 35 })
	k:Group("Ball", "Flyer", 0, 4.5, -1.95)
	k:Disc("Ball", "Cap", 0, 6.12, -1.95, 1, 0.3, C.Gold)
	k:Facets("Ball", "Mirror", 0, 4.5, -1.95, 3.1, 6, 10, MIRROR, BLACK, { refl = 0.2 })
	-- (the 5 blocks of a row cross in the middle: each a hair thinner than the one before, or their tops flicker)
	local n = 0
	for _, p in ipairs(k:Parent("Ball"):GetChildren()) do
		if p.Name == "Mirror" and p.Shape == Enum.PartType.Block then
			p.Size -= Vector3.new(0, n % 5 * 0.014, 0)
			n += 1
		end
	end
	-- its shades: two stars
	k:Group("Shades", "Flyer", 0, 4.75, -3.3)
	k:Mirror(function(s)
		k:Box("Shades", "Star", s * 0.62, 4.75, -3.45, 0.86, 0.86, 0.14, PINK, { rz = 45 })
		k:Box("Shades", "Star", s * 0.62, 4.75, -3.47, 0.86, 0.86, 0.14, PINK)
		k:Box("Shades", "Lens", s * 0.62, 4.75, -3.53, 0.6, 0.6, 0.14, C.Ink)
		k:Box("Shades", "Side", s * 1.2, 4.75, -2.95, 0.14, 0.18, 1, PINK, { ry = s * -14 })
	end)

	-- two speakers
	k:Mirror(function(s)
		k:Box(nil, "Speaker", s * 1.2, 1.98, 0.95, 0.95, 1.9, 0.9, CASE, { ry = s * 14 })
	end)
	k:Group("Cones", nil, 0, 2, 0.5)
	k:Mirror(function(s)
		k:Disc("Cones", "Cone", s * 1.09, 1.62, 0.5, 0.74, 0.14, C.Ink, { axis = "Z", ry = s * 14 })
		k:Disc("Cones", "Tweeter", s * 1.09, 2.4, 0.5, 0.42, 0.14, C.Yellow, { axis = "Z", ry = s * 14 })
	end)
	k:Muzzle(0, 4.55, -1.95)
end
