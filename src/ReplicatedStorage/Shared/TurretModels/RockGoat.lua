-- Rock Goat (Common): a chunky, grumpy goat on a rocky ledge with a boulder in front of its nose. Plain stone, moss, wool.
-- Groups: Head (the goat turns to its target) > Body (rears up about the hind hooves) > Neck (butts), Fore (front legs);
--   Head > Boulder (the next stone; the show hides it while it flies).
return function(k)
	local C = k.C
	local WOOL, SHADE, HORN, HORN2 = Color3.fromHex("fbf3e2"), Color3.fromHex("e3cfae"), Color3.fromHex("b98a4e"), Color3.fromHex("97683a")
	-- its boulders are warm sandstone, so they stand out from the grey ledge and the castle wall
	local SAND = { Color3.fromHex("cf9660"), Color3.fromHex("bd834e"), Color3.fromHex("dca873") }
	local HOOF, EYE = Color3.fromHex("4a3d38"), Color3.fromHex("ffcf3a")

	-- the ledge: rough slabs stacked askew, moss where nobody walks
	k:Slab(nil, "Ledge", 0, 0.4, 0, 3.7, 0.8, 3.7, C.DarkStone)
	k:Trim(0.28, 3.7, 3.7)
	k:Slab(nil, "Rock", 0.05, 1, 0.4, 3.1, 0.6, 2.6, C.Stone, { ry = 5 })
	k:Box(nil, "Rock", -1.35, 1, -1.2, 0.95, 0.8, 0.9, C.Stone, { ry = -18 })
	k:Box(nil, "Rock", 1.4, 0.9, -1.25, 0.8, 0.6, 0.8, C.Stone, { ry = 24, rz = 6 })
	k:Box(nil, "Moss", 1.1, 1.34, 1.3, 1, 0.18, 0.8, C.Moss, { ry = 5 })
	k:Box(nil, "Moss", -1.5, 0.88, 0.7, 0.6, 0.28, 1.6, C.Moss)

	k:Group("Head", nil, 0, 1.3, 0.3)
	-- its next stone
	k:Group("Boulder", "Head", 0, 1.45, -1.55)
	k:Lump("Boulder", "Boulder", 0, 1.45, -1.55, 1.35, SAND)

	-- the goat (written standing on y 1.73; bigger than life)
	k:Zoom(1.16, 0, 4.42, 0.7)
	k:Group("Body", "Head", 0, 1.75, 1.05)
	k:Box("Body", "Barrel_", 0, 3.1, 0.5, 1.4, 1.35, 2, WOOL)
	k:Box("Body", "Wool", 0, 3.05, 0.5, 1.65, 0.95, 1.7, WOOL)
	k:Box("Body", "Belly", 0, 2.52, 0.5, 1.3, 0.3, 1.7, SHADE)
	k:Box("Body", "Tail", 0, 3.75, 1.6, 0.42, 0.6, 0.36, WOOL, { rx = -35 })
	k:Mirror(function(s)
		k:Box("Body", "HindLeg", s * 0.45, 2.2, 1.1, 0.5, 0.6, 0.54, SHADE)
		k:Box("Body", "Hoof", s * 0.45, 1.87, 1.07, 0.56, 0.28, 0.62, HOOF)
	end)
	k:Group("Fore", "Body", 0, 2.6, -0.2)
	k:Mirror(function(s)
		k:Box("Fore", "Leg", s * 0.45, 2.25, -0.15, 0.48, 0.7, 0.5, SHADE)
		k:Box("Fore", "Hoof", s * 0.45, 1.87, -0.18, 0.54, 0.28, 0.58, HOOF)
	end)

	k:Group("Neck", "Body", 0, 3.4, -0.35)
	k:Box("Neck", "Chest", 0, 3.35, -0.45, 1.15, 1.2, 0.6, WOOL, { rx = -14 })
	k:Box("Neck", "Skull", 0, 4.25, -0.75, 1.25, 1.1, 1.1, WOOL)
	k:Box("Neck", "Tuft", 0, 4.85, -0.8, 0.55, 0.32, 0.8, WOOL, { rx = -8 })
	k:Box("Neck", "Snout", 0, 3.95, -1.5, 0.9, 0.6, 0.55, SHADE)
	k:Box("Neck", "Nose", 0, 4.12, -1.8, 0.5, 0.2, 0.1, C.Pink)
	k:Box("Neck", "Beard", 0, 3.45, -1.35, 0.34, 0.65, 0.3, WOOL, { rx = 12 })
	-- it never stops chewing
	k:Box("Neck", "Stalk", 0.45, 3.78, -1.85, 0.09, 0.09, 0.9, C.Green, { ry = -50 })
	k:Box("Neck", "Daisy", 0.84, 3.8, -2.16, 0.36, 0.36, 0.1, C.White, { ry = -50, rz = 20 })
	k:Box("Neck", "Daisy", 0.88, 3.8, -2.19, 0.16, 0.16, 0.12, C.Yellow, { ry = -50, rz = 20 })
	k:Mirror(function(s)
		k:Box("Neck", "Eye", s * 0.36, 4.47, -1.32, 0.4, 0.32, 0.06, EYE)
		k:Box("Neck", "Pupil", s * 0.34, 4.44, -1.36, 0.3, 0.11, 0.05, C.Ink)
		k:Box("Neck", "Brow", s * 0.38, 4.68, -1.35, 0.58, 0.16, 0.18, SHADE, { rz = s * 20 })
		k:Box("Neck", "Ear", s * 0.95, 4.3, -0.45, 0.55, 0.2, 0.34, SHADE, { rz = s * -14 })
		-- ram's horns: up from the brow, back, down and round again (a ring of five blocks, thinner to the tip)
		for i = 0, 4 do
			local a = -30 + i * 58
			local out = 0.6 + i * 0.09
			k:Box("Neck", "Horn", s * out, 4.5 + math.cos(math.rad(a)) * 0.62, -0.42 + math.sin(math.rad(a)) * 0.62,
				0.46 - i * 0.045, 0.44 - i * 0.045, 0.72 - i * 0.05, i % 2 == 0 and HORN or HORN2, { rx = a })
		end
	end)
	k:Zoom()
	k:Muzzle(0, 2.6, -2)
end
