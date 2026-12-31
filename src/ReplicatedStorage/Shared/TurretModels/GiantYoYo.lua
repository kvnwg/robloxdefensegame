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
	k:Box("Arm", "Sleeve", 0, 2.4, 0.6, 1.2, 2.3, 1.2, BLUE)
	k:Box("Arm", "Sleeve", 0, 2.4, 0.6, 1.36, 2.2, 0.8, BLUE)
	for i = 0, 1 do k:Box("Arm", "Stripe", 0, 1.95 + i * 0.8, 0.6, 1.42, 0.26, 1.3, C.Yellow) end
	k:Box("Arm", "Cuff", 0, 3.65, 0.6, 1.75, 0.6, 1.75, PALE)
	k:Ball("Arm", "Button", 0.45, 3.65, -0.3, 0.34, C.Gold[1])

	-- the glove, palm down, fingers to the front
	k:Group("Hand", "Arm", 0, 3.95, 0.6)
	k:Box("Hand", "Palm", 0, 4.6, 0.35, 1.9, 1.15, 1.9, PALE)
	k:Box("Hand", "Back", 0, 5.1, 0.45, 1.5, 0.4, 1.5, PALE)
	for i = -1, 1 do -- three seams on the back
		k:Box("Hand", "Seam", i * 0.45, 5.32, 0.4, 0.12, 0.06, 1, C.Ink)
	end
	k:Box("Hand", "Finger", 0, 4.7, -0.95, 0.58, 0.6, 1.1, PALE) -- the one with the string
	k:Box("Hand", "Tip", 0, 4.5, -1.6, 0.5, 0.5, 0.46, PALE)
	k:Mirror(function(s) -- the others stick out and up
		k:Box("Hand", "Finger", s * 0.92, 4.85, -0.8, 0.58, 0.58, 1.15, PALE, { ry = s * -24 })
		k:Box("Hand", "Tip", s * 1.2, 5.25, -1.32, 0.54, 0.9, 0.54, PALE, { rz = s * -14 })
	end)
	k:Box("Hand", "Thumb", 1.3, 4.35, 0.15, 0.95, 0.62, 0.7, PALE)
	k:Box("Hand", "ThumbTip", 1.72, 4.7, 0.05, 0.58, 0.95, 0.62, PALE, { rz = -18 })
	k:Box("Hand", "Ring", 0, 4.5, -1.62, 0.62, 0.22, 0.58, C.Red)

	-- the string and the yo-yo below the finger
	for i = 1, 3 do
		k:Group("String" .. i, "Head", 0, 4.4, -1.62, { rx = 180 })
		k:Box("String" .. i, "String", 0, 3.9, -1.62, 0.16, 1, 0.16, C.Cream[1])
	end
	k:Group("YoYo", "Head", 0, 2.6, -1.62)
	k:Mirror(function(s)
		k:Disc("YoYo", "Half", s * 0.42, 2.6, -1.62, 1.9, 0.5, C.Red, { axis = "X" })
		k:Disc("YoYo", "Rim", s * 0.52, 2.6, -1.62, 1.6, 0.5, C.Yellow, { axis = "X" })
		k:Disc("YoYo", "Face", s * 0.62, 2.6, -1.62, 1.15, 0.5, BLUE, { axis = "X" })
		-- a white star of two blocks: you see it spin
		k:Box("YoYo", "Star", s * 0.66, 2.6, -1.62, 0.5, 0.6, 0.6, PALE)
		k:Box("YoYo", "Star", s * 0.67, 2.6, -1.62, 0.5, 0.6, 0.6, PALE, { rx = 45 })
	end)
	k:Disc("YoYo", "Axle", 0, 2.6, -1.62, 0.7, 0.4, C.Gold[1], { axis = "X" })
	k:Muzzle(0, 4.4, -1.62)
end
