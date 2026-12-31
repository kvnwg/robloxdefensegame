-- Playtime (Infinite): a play table with a toy castle and three toy monsters on it, and a small hand in a striped sleeve that reaches
-- down out of a small cloud. Whatever the small hand does here, a giant one does out there.
-- Groups: Head (turns) > Cloud (bobs), Sleeve (the arm: its Y runs from the hand up to the cloud, so a show can stretch it: 2.2 long),
--   Hand (its fingertips are its pivot), Toy1 to Toy3 (the toy monsters, hop).
return function(k)
	local C = k.C
	local SKIN, SKIN2 = Color3.fromHex("ffcf9e"), Color3.fromHex("f7bd88")
	local MAT, MAT2 = Color3.fromHex("6cc65a"), Color3.fromHex("f3e3b0")
	local TOP = Color3.fromHex("ffd84d")
	local LEGS = { C.Red, C.Blue, C.Green, C.Purple }

	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, C.PaleWood)
	k:Trim(0.36, 3.7, 3.7)
	k:Round(4, 1.3, function(i, _, x, z) k:Disc(nil, "Leg", x, 1.1, z, 0.5, 0.8, LEGS[i]) end, 45)
	k:Disc(nil, "Table", 0, 1.62, 0, 3.7, 0.3, TOP)
	k:Disc(nil, "Mat", 0, 1.8, 0, 3.3, 0.12, MAT)

	k:Group("Head", nil, 0, 1.8, 0)
	k:Box("Head", "Road", 0, 1.86, -0.72, 0.62, 0.06, 1.5, MAT2)
	-- the toy castle
	k:Box("Head", "Keep", 0, 2.22, 0.5, 1.3, 0.72, 0.5, C.Stone)
	k:Box("Head", "Gate", 0, 2.12, 0.22, 0.44, 0.5, 0.1, C.DarkWood)
	k:Mirror(function(s)
		k:Disc("Head", "Tower", s * 0.78, 2.36, 0.42, 0.62, 1, C.Cut)
		k:Disc("Head", "Roof", s * 0.78, 2.98, 0.42, 0.78, 0.26, C.Blue)
		k:Disc("Head", "Roof", s * 0.78, 3.2, 0.42, 0.44, 0.24, C.Blue)
	end)
	-- toy monsters
	for i, p in ipairs({ { -0.86, -0.66 }, { 0.06, -1.16 }, { 0.96, -0.5 } }) do
		local g = "Toy" .. i
		k:Group(g, "Head", p[1], 1.9, p[2])
		k:Box(g, "Legs", p[1], 2, p[2], 0.34, 0.24, 0.26, C.DarkWood)
		k:Box(g, "Body", p[1], 2.3, p[2], 0.44, 0.38, 0.36, C.Green)
		k:Box(g, "Ears", p[1], 2.4, p[2] + 0.04, 0.72, 0.13, 0.14, C.Green)
	end
	-- the cloud, the arm (it comes down at a slant), the hand
	k:Group("Cloud", "Head", 0.3, 5, 1)
	k:Ball("Cloud", "Puff", 0.34, 5.14, 1, 1.5, C.White)
	k:Ball("Cloud", "Puff", -0.5, 4.94, 1.1, 1.14, C.White)
	k:Ball("Cloud", "Puff", 1.16, 4.98, 0.9, 1.2, C.White)
	k:Ball("Cloud", "Puff", 0.4, 4.9, 0.46, 1, C.White)
	k:Tilt(0, 3.3, -0.36, 36, 0, -8)
	k:Group("Sleeve", "Head", 0, 3.3, -0.36)
	k:Box("Sleeve", "Red", 0, 4.4, -0.36, 0.66, 2.2, 0.66, C.Red)
	k:Box("Sleeve", "Stripe", 0, 3.9, -0.36, 0.72, 0.36, 0.72, C.Cream)
	k:Box("Sleeve", "Stripe", 0, 4.7, -0.36, 0.72, 0.36, 0.72, C.Cream)
	k:Tilt()
	k:Group("Hand", "Head", 0, 2.4, -0.7)
	k:Box("Hand", "Cuff", 0, 3.36, -0.32, 0.92, 0.26, 0.86, C.Cream, { rx = 34 })
	k:Box("Hand", "Palm", 0, 3.06, -0.62, 1.04, 0.42, 0.9, SKIN, { rx = 10 })
	for i = 0, 3 do
		k:Box("Hand", "Finger", -0.39 + i * 0.26, 2.72, -1.16, 0.24, 0.76, 0.26, i % 2 == 0 and SKIN2 or SKIN, { rx = -8 })
	end
	k:Box("Hand", "Thumb", 0.6, 2.7, -0.62, 0.26, 0.66, 0.3, SKIN2, { rz = -12 })
	k:Muzzle(0, 3.4, -1.7)
end
