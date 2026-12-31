-- Disco Ball (Legendary): a mirror ball in star shades hanging from a gold arm over the lane, on a small dance floor between
-- two speakers.
-- Groups: Head (the arm turns over the lane) > Cord (swings) > Ball (spins) and Shades (hang still); Cones (thump), Tile1 to
--   Tile4 (the floor's lights, their colour is the show's).
return function(k)
	local C = k.C
	local MIRROR = { Color3.fromHex("f4f7ff"), Color3.fromHex("b9c6f5"), Color3.fromHex("ffb3e0"), Color3.fromHex("a6ecff"), Color3.fromHex("c9adff"),
		Color3.fromHex("ffffff"), Color3.fromHex("dfe6fb") }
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
	k:Box("Head", "Bend", 0, 6.12, 1.05, 0.55, 1.5, 0.55, C.Gold, { rx = -32 })
	k:Box("Head", "Bend", 0, 6.95, 0.1, 0.55, 1.6, 0.55, C.Gold, { rx = -68 })
	k:Box("Head", "Boom", 0, 7.2, -1.15, 0.55, 0.55, 1.7, C.Gold)
	k:Box("Head", "Winch", 0, 7.2, -1.95, 0.85, 0.8, 0.7, PINK)

	-- the ball
	k:Group("Cord", "Head", 0, 6.9, -1.95)
	k:Box("Cord", "Chain", 0, 6.75, -1.95, 0.2, 1.6, 0.2, BLACK) -- (long enough for the drop)
	k:Group("Ball", "Cord", 0, 4.55, -1.95)
	k:Disc("Ball", "Cap", 0, 6.12, -1.95, 1, 0.3, C.Gold)
	k:Facets("Ball", "Mirror", 0, 4.5, -1.95, 3.1, 6, 10, MIRROR, BLACK, { refl = 0.2 })
	-- its shades: two stars
	k:Group("Shades", "Cord", 0, 4.75, -3.3)
	k:Mirror(function(s)
		k:Box("Shades", "Star", s * 0.62, 4.75, -3.42, 0.86, 0.86, 0.14, PINK, { rz = 45 })
		k:Box("Shades", "Star", s * 0.62, 4.75, -3.44, 0.86, 0.86, 0.14, PINK)
		k:Box("Shades", "Lens", s * 0.62, 4.75, -3.5, 0.6, 0.6, 0.14, C.Ink)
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
