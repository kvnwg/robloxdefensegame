-- Chicken Coop (Uncommon): a little red barn with white trim, a hatch and a ramp, a nest of eggs with fuses at its side, and the
-- boss on the roof: a big white hen that hates everybody.
-- Groups: Head (the hen, turns) > Neck (pecks, crows), WingL, WingR (flap); Door (the hatch swings up for every chicken).
return function(k)
	local C = k.C
	local HAY, HAY2 = Color3.fromHex("e9c45c"), Color3.fromHex("d6ab44")
	local WHITE, SHADE = Color3.fromHex("fdf8ec"), Color3.fromHex("e6dcc8")
	local ROOF = { Color3.fromHex("4a5568"), Color3.fromHex("566279") }
	local BEAK, COMB = Color3.fromHex("ffb02e"), Color3.fromHex("e8392f")

	k:Slab(nil, "Yard", 0, 0.4, 0, 3.7, 0.8, 3.7, C.Wood)
	k:Trim(0.3, 3.7, 3.7)
	k:Box(nil, "Hay", 0, 0.84, 0.15, 3.3, 0.16, 3, HAY, { ry = 4 })

	-- the barn: red planks, white corners, a dark doorway
	k:Box(nil, "Barn", 0, 1.75, 0.45, 2.7, 1.8, 2.3, C.Red)
	k:Box(nil, "Gable", 0, 2.82, 0.45, 1.5, 0.5, 2.24, C.Red)
	k:Box(nil, "Doorway", 0, 1.65, -0.72, 1.15, 1.3, 0.08, C.Ink)
	k:Box(nil, "Lintel", 0, 2.4, -0.76, 1.5, 0.22, 0.16, WHITE)
	k:Mirror(function(s)
		k:Box(nil, "Corner", s * 1.32, 1.75, -0.68, 0.24, 1.84, 0.24, WHITE)
		k:Box(nil, "Jamb", s * 0.66, 1.65, -0.76, 0.18, 1.32, 0.16, WHITE)
		k:Box(nil, "Roof", s * 0.86, 3, 0.4, 2.05, 0.3, 2.9, ROOF, { rz = s * -36 })
		k:Box(nil, "Eave", s * 0.86, 2.98, -1.08, 2.1, 0.4, 0.16, WHITE, { rz = s * -36 })
	end)
	-- the back: a white window, and behind it somebody sits on straw and an egg
	k:Box(nil, "Window", 0, 1.98, 1.62, 1.5, 1.05, 0.12, WHITE)
	k:Box(nil, "Dark", 0, 2, 1.65, 1.2, 0.74, 0.14, C.Ink)
	k:Box(nil, "Straw", 0, 1.7, 1.72, 1.34, 0.26, 0.24, HAY)
	k:Ball(nil, "Egg", 0.3, 1.93, 1.68, 0.44, WHITE)
	-- the ramp the chickens storm down
	k:Box(nil, "Ramp", 0, 0.84, -1.42, 1.1, 0.16, 1.5, C.PaleWood, { rx = 10 })
	for i = 0, 2 do k:Box(nil, "Rung", 0, 0.83 + i * 0.075, -1.95 + i * 0.43, 1.14, 0.12, 0.13, C.DarkWood, { rx = 10 }) end
	k:Group("Door", nil, 0, 2.32, -0.86)
	k:Box("Door", "Hatch", 0, 1.68, -0.86, 1.1, 1.24, 0.12, WHITE)
	k:Box("Door", "Cross", 0, 1.68, -0.94, 0.16, 1.5, 0.08, C.Red, { rz = 42 })
	k:Box("Door", "Cross", 0, 1.68, -0.94, 0.16, 1.5, 0.08, C.Red, { rz = -42 })

	-- eggs that aren't for breakfast
	k:Box(nil, "Nest", -1.35, 1, -1.35, 0.95, 0.34, 0.9, HAY2, { ry = 14 })
	k:Ball(nil, "Egg", -1.5, 1.3, -1.3, 0.55, WHITE)
	k:Ball(nil, "Egg", -1.1, 1.28, -1.45, 0.5, WHITE)
	k:Box(nil, "Fuse", -1.5, 1.66, -1.3, 0.09, 0.3, 0.09, C.Ink, { rz = 16 })
	k:Box(nil, "Spark", -1.55, 1.84, -1.3, 0.17, 0.17, 0.17, C.Orange, { rz = 45 })

	-- the hen
	k:Zoom(1.12, 0, 3.6, 0.35)
	k:Group("Head", nil, 0, 3.6, 0.35)
	k:Box("Head", "Breast", 0, 4.35, 0.25, 1.35, 1.1, 1.5, WHITE)
	k:Box("Head", "Belly", 0, 3.85, 0.3, 1.1, 0.4, 1.2, SHADE)
	k:Box("Head", "Tail", 0, 4.95, 1.1, 0.9, 0.95, 0.4, WHITE, { rx = 28 })
	k:Box("Head", "TailTip", 0, 5.3, 1.3, 0.5, 0.6, 0.3, SHADE, { rx = 28 })
	k:Mirror(function(s)
		local g = k:Group(s > 0 and "WingR" or "WingL", "Head", s * 0.68, 4.7, 0.2)
		k:Box(g, "Wing", s * 0.78, 4.35, 0.3, 0.22, 0.8, 1.15, SHADE)
		k:Box(g, "Feather", s * 0.8, 4.05, 0.75, 0.24, 0.4, 0.6, WHITE)
		k:Box("Head", "Claw", s * 0.35, 3.62, -0.2, 0.36, 0.14, 0.6, BEAK)
	end)
	k:Group("Neck", "Head", 0, 4.7, -0.3)
	k:Box("Neck", "Throat", 0, 5, -0.4, 0.85, 0.8, 0.75, WHITE)
	k:Box("Neck", "Skull", 0, 5.6, -0.5, 1.02, 0.86, 0.95, WHITE)
	k:Box("Neck", "Beak", 0, 5.5, -1.15, 0.5, 0.26, 0.5, BEAK)
	k:Box("Neck", "BeakLow", 0, 5.28, -1.05, 0.36, 0.16, 0.34, C.Orange)
	k:Box("Neck", "Wattle", 0, 5.02, -0.95, 0.3, 0.42, 0.18, COMB)
	k:Box("Neck", "Comb", 0, 6.15, -0.72, 0.24, 0.42, 0.34, COMB)
	k:Box("Neck", "Comb", 0, 6.22, -0.4, 0.24, 0.56, 0.34, COMB)
	k:Box("Neck", "Comb", 0, 6.1, -0.1, 0.24, 0.36, 0.3, COMB)
	k:Mirror(function(s)
		k:Box("Neck", "Eye", s * 0.3, 5.7, -0.98, 0.34, 0.3, 0.06, C.Yellow)
		k:Box("Neck", "Pupil", s * 0.24, 5.68, -1.02, 0.14, 0.18, 0.05, C.Ink)
		k:Box("Neck", "Brow", s * 0.3, 5.9, -1, 0.5, 0.14, 0.14, C.Ink, { rz = s * 24 })
	end)
	k:Zoom()
	k:Muzzle(0, 1.6, -0.9)
end
