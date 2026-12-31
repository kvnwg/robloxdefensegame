-- Banana Monkey (Uncommon): a monkey in sunglasses on a crate of bananas under its own little palm tree, one banana always in hand.
-- Groups: Head (turns) > Monkey (about its seat) > Face (about its neck), ArmR (the throwing arm, about the shoulder: Y runs along
--   it to the hand) > Banana (in that hand); ArmL, Tail (about its root). Palm (the leaves, about the top of the trunk).
return function(k)
	local C = k.C
	local FUR, FUR2, SKIN = Color3.fromHex("6b4632"), Color3.fromHex("533425"), Color3.fromHex("f2c79a")
	local BANANA, TIP, LEAF, LEAF2 = Color3.fromHex("ffd83d"), Color3.fromHex("7a5a1e"), Color3.fromHex("3f9e4d"), Color3.fromHex("5cc04f")

	-- a sandy crate
	k:Slab(nil, "Base", 0, 0.35, 0, 3.7, 0.7, 3.6, Color3.fromHex("d8b77a"))
	k:Trim(0.32, 3.7, 3.6)

	-- the palm tree
	for i, p in ipairs({ { 1.1, 1.5, 1.2, 1.7 }, { 1.2, 2.9, 1.25, 1.4 }, { 1.05, 4.2, 1.2, 1.5 } }) do
		k:Box(nil, "Trunk", p[1], p[2], p[3], 0.62 - i * 0.05, p[4], 0.62 - i * 0.05, C.PaleWood, { rz = i == 2 and -4 or 6 })
	end
	k:Group("Palm", nil, 1, 4.95, 1.15)
	for i = 0, 4 do
		local a = i * 72 + 36
		local col = i % 2 == 0 and LEAF or LEAF2
		k:Tilt(0.6, 5.15, 0.4, 0, a, 0) -- (each hangs down from the trunk its own way)
		k:Box("Palm", "Leaf", 0.6, 5.15, 1.2, 0.75, 0.16, 1.5, col, { rx = 10 })
		k:Box("Palm", "LeafTip", 0.6, 4.75, 2, 0.6, 0.14, 1, col, { rx = 42 })
	end
	k:Tilt()
	k:Mirror(function(s) k:Box("Palm", "Coconut", 0.75 + s * 0.36, 4.75, 0.55, 0.52, 0.52, 0.52, C.DarkWood[1]) end)

	k:Group("Head", nil, 0, 0.7, 0)
	-- a heap of bananas to sit on
	for i, b in ipairs({ { -0.85, 0.95, -0.95, 25 }, { 0, 0.92, -1.15, -8 }, { 0.85, 0.95, -0.85, -30 }, { 0.55, 1.25, -0.2, -65 } }) do
		k:Box("Head", "Bananas", b[1], b[2], b[3], 0.42, 0.42, 1.25, i % 2 == 0 and BANANA or C.Yellow, { ry = b[4] })
		k:Box("Head", "BananaEnd", b[1] + math.sin(math.rad(b[4])) * -0.72, b[2] + 0.08, b[3] - math.cos(math.rad(b[4])) * 0.72, 0.2, 0.2, 0.26, TIP, { ry = b[4] })
	end

	k:Group("Monkey", "Head", -0.25, 1.4, -0.1)
	k:Mirror(function(s)
		k:Box("Monkey", "Leg", -0.25 + s * 0.6, 1.6, -0.65, 0.5, 0.5, 1.15, FUR, { ry = s * -14 })
		k:Box("Monkey", "Foot", -0.25 + s * 0.74, 1.72, -1.35, 0.56, 0.62, 0.34, SKIN, { ry = s * -14 })
	end)
	k:Box("Monkey", "Body", -0.25, 2.25, -0.05, 1.35, 1.5, 1.05, FUR)
	k:Box("Monkey", "Belly", -0.25, 2.2, -0.6, 0.95, 1.05, 0.12, SKIN)

	k:Group("Face", "Monkey", -0.25, 3, -0.05)
	k:Box("Face", "Head", -0.25, 3.7, -0.05, 1.6, 1.4, 1.35, FUR)
	k:Box("Face", "Tuft", -0.25, 4.5, -0.15, 0.5, 0.4, 0.5, FUR2, { ry = 45 })
	k:Box("Face", "Mask", -0.25, 3.82, -0.76, 1.3, 0.7, 0.12, SKIN)
	k:Box("Face", "Muzzle", -0.25, 3.3, -0.86, 1.15, 0.62, 0.42, SKIN)
	k:Box("Face", "Grin", -0.25, 3.2, -1.09, 0.8, 0.2, 0.06, C.White)
	k:Mirror(function(s)
		k:Disc("Face", "Ear", -0.25 + s * 0.98, 3.75, 0, 0.85, 0.24, FUR, { axis = "Z" })
		k:Disc("Face", "EarIn", -0.25 + s * 1, 3.75, -0.14, 0.52, 0.1, SKIN, { axis = "Z" })
		k:Box("Face", "Glass", -0.25 + s * 0.36, 3.88, -0.88, 0.6, 0.44, 0.14, C.Ink)
		k:Box("Face", "Shine", -0.25 + s * 0.36 + 0.14, 3.97, -0.96, 0.18, 0.12, 0.04, C.Sky, { rz = -30 })
	end)
	k:Box("Face", "Bridge", -0.25, 3.98, -0.88, 1.5, 0.12, 0.1, C.Ink)

	-- the arm that throws, up beside its head with the banana
	k:Group("ArmR", "Monkey", -1, 2.75, -0.05, { rz = 25, rx = -10 })
	k:Box("ArmR", "Arm", -1.36, 3.5, -0.18, 0.42, 1.5, 0.42, FUR, { rz = 25, rx = -10 })
	k:Box("ArmR", "Hand", -1.72, 4.3, -0.32, 0.5, 0.45, 0.5, SKIN, { rz = 25 })
	k:Group("Banana", "ArmR", -1.72, 4.4, -0.35)
	k:Box("Banana", "Mid", -1.72, 4.55, -0.45, 0.48, 0.95, 0.48, BANANA)
	k:Box("Banana", "Top", -1.55, 5.15, -0.45, 0.4, 0.7, 0.42, BANANA, { rz = -28 })
	k:Box("Banana", "Low", -1.58, 3.95, -0.45, 0.4, 0.5, 0.42, BANANA, { rz = 28 })
	k:Box("Banana", "Tip", -1.35, 5.52, -0.45, 0.22, 0.24, 0.24, TIP, { rz = -28 })
	k:Group("ArmL", "Monkey", 0.5, 2.75, -0.05)
	k:Box("ArmL", "Arm", 0.72, 2.25, -0.3, 0.42, 1.35, 0.42, FUR, { rx = 30, rz = 10 })
	k:Box("ArmL", "Hand", 0.78, 1.68, -0.68, 0.48, 0.42, 0.5, SKIN)

	-- its tail, a question mark behind it
	k:Group("Tail", "Monkey", -0.7, 1.8, 0.5)
	k:Box("Tail", "Tail", -0.95, 1.72, 0.8, 0.95, 0.3, 0.3, FUR2, { ry = 20, rz = -14 })
	k:Box("Tail", "Tail", -1.5, 2.42, 0.95, 0.3, 1.45, 0.3, FUR2, { rz = 14 })
	k:Box("Tail", "Tail", -1.98, 3.1, 0.95, 0.72, 0.36, 0.36, FUR, { rz = -10 })
	k:Muzzle(-1.3, 4.6, -0.9)
end
