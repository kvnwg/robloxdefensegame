-- Jack-in-the-Box (Rare): a purple toy box with gold edges and a crank, and Jack on his stack of rings: a white face with a far
-- too wide grin, a three-pointed hat with bells, two gloves.
-- Groups: Head (turns) > Lid (about its hinge), Crank (about its axle, X), C1 .. C5 (the pieces of his neck: Y runs along each),
--   N1 .. N6 (the rings on it), Jack (about his collar) > Mouth, HandL, HandR.
return function(k)
	local C = k.C
	local BOX, DEEP, TEAL = Color3.fromHex("8a45d6"), Color3.fromHex("5f2ba0"), Color3.fromHex("22c1b0")
	local FACE, GOLD, PINK = Color3.fromHex("fff4e4"), Color3.fromHex("ffc93a"), Color3.fromHex("ff6fa3")

	k:Box(nil, "Base", 0, 0.24, 0, 3.7, 0.48, 3.6, DEEP)
	k:Trim(0.24, 3.7, 3.6)
	k:Group("Head", nil, 0, 0.5, 0)
	-- the box
	k:Box("Head", "Box", 0, 1.32, 0.1, 2.9, 1.75, 2.7, BOX)
	k:Mirror(function(s)
		k:Box("Head", "Edge", s * 1.42, 1.32, -1.22, 0.34, 1.78, 0.34, GOLD)
		k:Box("Head", "Edge", s * 1.42, 1.32, 1.42, 0.34, 1.78, 0.34, GOLD)
	end)
	k:Box("Head", "Rim", 0, 2.2, 0.1, 3.2, 0.26, 3, GOLD)
	k:Box("Head", "Hole", 0, 2.31, 0.1, 2.5, 0.08, 2.3, C.Ink)
	-- (they go right through the box: the back has them too)
	k:Box("Head", "Diamond", 0, 1.3, 0.1, 1.1, 1.1, 2.86, TEAL, { rz = 45 })
	k:Box("Head", "Diamond", 0, 1.3, 0.1, 0.6, 0.6, 3, GOLD, { rz = 45 })
	-- its lid, open
	k:Group("Lid", "Head", 0, 2.35, 1.5)
	k:Box("Lid", "Lid", 0, 3.6, 1.56, 3.1, 2.6, 0.24, BOX)
	k:Box("Lid", "LidIn", 0, 3.6, 1.56, 2.5, 2, 0.38, TEAL) -- (on both sides of it)
	k:Box("Lid", "Diamond", 0, 3.6, 1.75, 1.15, 1.15, 0.12, GOLD, { rz = 45 })
	-- the crank
	k:Group("Crank", "Head", 1.5, 1.35, 0.1)
	k:Disc("Crank", "Axle", 1.58, 1.35, 0.1, 0.62, 0.3, GOLD, { axis = "X" })
	k:Box("Crank", "Arm", 1.78, 1.75, 0.1, 0.2, 1.05, 0.26, C.Steel)
	k:Ball("Crank", "Knob", 2.02, 2.25, 0.1, 0.52, C.Red)

	-- his neck
	for i = 0, 4 do
		k:Group("C" .. i + 1, "Head", 0, 2.35 + i * 0.1, 0.1)
		k:Box("C" .. i + 1, "Pole", 0, 2.4 + i * 0.1, 0.1, 0.56, 0.1, 0.56, DEEP)
	end
	for i = 1, 6 do
		k:Group("N" .. i, "Head", 0, 2.35 + i * 0.08, 0.1)
		k:Disc("N" .. i, "Ring", 0, 2.35 + i * 0.08, 0.1, i % 2 == 0 and 1.4 or 1.15, 0.26, i % 2 == 0 and GOLD or TEAL)
	end

	-- Jack
	local y, z = 2.85, 0.1
	k:Group("Jack", "Head", 0, y, z)
	k:Disc("Jack", "Collar", 0, y + 0.08, z, 2.3, 0.2, GOLD)
	k:Disc("Jack", "Collar", 0, y + 0.24, z, 1.8, 0.2, PINK)
	k:Box("Jack", "Face", 0, y + 0.95, z, 1.6, 1.3, 1.35, FACE)
	k:Ball("Jack", "Nose", 0, y + 1.02, z - 0.8, 0.46, C.Red)
	for _, s in ipairs({ -1, 1 }) do -- a diamond round each eye
		k:Box("Jack", "Paint", s * 0.42, y + 1.3, z - 0.68, 0.46, 0.46, 0.08, s < 0 and TEAL or PINK, { rz = 45 })
		k:Box("Jack", "Eye", s * 0.42, y + 1.3, z - 0.74, 0.26, 0.34, 0.08, C.Ink)
	end
	k:Group("Mouth", "Jack", 0, y + 0.72, z - 0.66)
	k:Box("Mouth", "Mouth", 0, y + 0.55, z - 0.68, 1.25, 0.42, 0.1, C.Ink)
	k:Box("Mouth", "Teeth", 0, y + 0.66, z - 0.73, 1.05, 0.15, 0.08, C.White)
	-- the hat: three points, each with a bell
	k:Box("Jack", "Band", 0, y + 1.68, z, 1.78, 0.3, 1.5, GOLD)
	k:Mirror(function(s)
		local colour = s < 0 and BOX or C.Red
		k:Box("Jack", "Point", s * 0.62, y + 2.1, z, 0.95, 0.75, 1, colour, { rz = s * -28 })
		k:Box("Jack", "Point", s * 1.25, y + 2.1, z, 0.75, 0.5, 0.65, colour, { rz = s * -62 })
		k:Ball("Jack", "Bell", s * 1.5, y + 1.68, z, 0.46, GOLD)
	end)
	k:Box("Jack", "Point", 0, y + 2.3, z, 0.75, 1.05, 0.85, TEAL)
	k:Ball("Jack", "Bell", 0, y + 3, z, 0.46, GOLD)
	-- his gloves
	for _, h in ipairs({ { "HandL", -1 }, { "HandR", 1 } }) do
		local g, s = h[1], h[2]
		k:Group(g, "Jack", s * 1.3, y + 0.35, z - 0.45)
		k:Box(g, "Cuff", s * 1.3, y + 0.12, z - 0.45, 0.55, 0.22, 0.5, PINK)
		k:Box(g, "Palm", s * 1.3, y + 0.5, z - 0.45, 0.66, 0.6, 0.36, C.White)
		for i = -1, 1 do k:Box(g, "Finger", s * 1.3 + i * 0.25, y + 0.95, z - 0.45, 0.18, 0.42, 0.26, C.White, { rz = i * -14 }) end
	end
	k:Muzzle(0, 3.8, -1)
end
