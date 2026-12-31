-- Giant Yo-Yo (Uncommon): a big white glove on a blue sleeve comes out of a striped drum, a yo-yo hanging from its finger.
-- Groups: Head (turns) > Arm (about the drum's top: it swings) > Hand (about the wrist); String1, String2, String3 (the string from the
--   finger over the edge, down the wall and out along the ground: Y runs along each); YoYo (about its middle, its axle along X).
return function(k)
	local C = k.C
	local BLUE, PALE = Color3.fromHex("2f7fd6"), Color3.fromHex("ffffff")

	-- what it stands on: a circus drum
	k:Disc(nil, "Drum", 0, 0.6, 0.15, 3.5, 1.2, C.Red)
	k:Trim(0.62, 3.5, 3.5, { round = true })
	k:Disc(nil, "DrumTop", 0, 1.26, 0.15, 3.2, 0.16, C.Yellow)
	k:Disc(nil, "Hole", 0, 1.36, 0.6, 1.9, 0.08, C.Ink)

	k:Group("Head", nil, 0, 1.2, 0)
	k:Group("Arm", "Head", 0, 1.3, 0.6)
	k:Box("Arm", "Sleeve", 0, 2.1, 0.6, 1.2, 1.7, 1.2, BLUE)
	k:Box("Arm", "Sleeve", 0, 2.1, 0.6, 1.36, 1.6, 0.8, BLUE)
	for i = 0, 1 do k:Box("Arm", "Stripe", 0, 1.75 + i * 0.7, 0.6, 1.42, 0.24, 1.3, C.Yellow) end
	k:Box("Arm", "Cuff", 0, 3.15, 0.6, 1.8, 0.62, 1.6, PALE)

	-- the glove: an open cartoon hand, three seams on its back, one finger forward with the string on it
	k:Group("Hand", "Arm", 0, 3.4, 0.6)
	k:Box("Hand", "Palm", 0, 4.3, 0.6, 2.1, 1.5, 1.05, PALE)
	k:Box("Hand", "Palm", 0, 4.3, 0.6, 1.7, 1.7, 1.25, PALE)
	for i = -1, 1 do
		k:Box("Hand", "Seam", i * 0.5, 4.62, -0.04, 0.13, 0.75, 0.06, C.Ink)
		k:Box("Hand", "Finger", i * 0.78, 5.5 - math.abs(i) * 0.12, 0.6, 0.68, 1.5, 0.8, PALE, { rz = i * -16 })
		k:Box("Hand", "Tip", i * 0.95, 6.1 - math.abs(i) * 0.12, 0.6, 0.52, 0.56, 0.62, PALE, { rz = i * -16 })
	end
	k:Box("Hand", "Thumb", 1.35, 4.2, 0.55, 1.1, 0.68, 0.8, PALE, { rz = 32 })
	k:Box("Hand", "Pointer", 0, 3.98, -0.85, 0.66, 0.62, 2, PALE)
	k:Box("Hand", "Ring", 0, 3.98, -1.62, 0.76, 0.72, 0.26, C.Red)

	-- the string and the yo-yo below the finger
	for i = 1, 3 do
		k:Group("String" .. i, "Head", 0, 3.9, -1.62, { rx = 180 })
		k:Box("String" .. i, "String", 0, 3.4, -1.62, 0.16, 1, 0.16, C.Cream[1])
	end
	k:Group("YoYo", "Head", 0, 2.3, -1.62)
	k:Mirror(function(s)
		k:Disc("YoYo", "Half", s * 0.42, 2.3, -1.62, 1.9, 0.5, C.Red, { axis = "X" })
		k:Disc("YoYo", "Rim", s * 0.52, 2.3, -1.62, 1.6, 0.5, C.Yellow, { axis = "X" })
		k:Disc("YoYo", "Face", s * 0.62, 2.3, -1.62, 1.15, 0.5, BLUE, { axis = "X" })
		-- a white star of two blocks: you see it spin
		k:Box("YoYo", "Star", s * 0.66, 2.3, -1.62, 0.5, 0.6, 0.6, PALE)
		k:Box("YoYo", "Star", s * 0.67, 2.3, -1.62, 0.5, 0.6, 0.6, PALE, { rx = 45 })
	end)
	k:Disc("YoYo", "Axle", 0, 2.3, -1.62, 0.7, 0.4, C.Gold[1], { axis = "X" })
	k:Muzzle(0, 3.9, -1.62)
end
