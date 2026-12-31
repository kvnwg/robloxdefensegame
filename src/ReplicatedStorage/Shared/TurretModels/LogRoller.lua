-- Log Roller (Uncommon): a beaver in a red shirt and a yellow helmet on its pile of logs, the next log ready on the edge, its flat
-- tail raised behind it.
-- Groups: Head (turns) > Log (the log on the edge, about its middle: X runs along it), Beaver (about its feet) > Face (its head),
--   Tail (about its root: Y runs up along it), ArmL and ArmR (about the shoulders).
return function(k)
	local C = k.C
	local FUR, DARK, TAN = Color3.fromHex("9b5b2e"), Color3.fromHex("6b3c1c"), Color3.fromHex("e2b27c")
	local BARK, BARK2, CORE, RINGS = Color3.fromHex("7c5230"), Color3.fromHex("6a4427"), Color3.fromHex("e9c48b"), Color3.fromHex("c48f52")
	local TEAL = Color3.fromHex("2b8a8f")

	-- a log along X: stepped bark, pale ends with a ring
	local function log(group, y, z, r, w)
		local d = r * 2
		k:Box(group, "Bark", 0, y, z, w, d, d * 0.56, BARK)
		k:Box(group, "Bark", 0, y, z, w, d * 0.56, d, BARK)
		k:Box(group, "Bark", 0, y, z, w - 0.1, d * 0.84, d * 0.84, BARK2)
		k:Disc(group, "Core", 0, y, z, d * 0.74, w + 0.12, CORE, { axis = "X" })
		k:Disc(group, "Ring", 0, y, z, d * 0.34, w + 0.2, RINGS, { axis = "X" })
	end

	-- what it stands on: a plank floor with a chute to the front
	k:Slab(nil, "Base", 0, 0.35, 0, 3.7, 0.7, 3.6, C.DarkWood[1])
	k:Trim(0.32, 3.7, 3.6)

	k:Group("Head", nil, 0, 0.7, 0)
	k:Mirror(function(s)
		k:Wedge("Head", "Chock", s * 1.35, 0.9, -1.2, 0.4, 0.45, 1, C.PaleWood[1])
	end)
	log("Head", 1.2, 1.15, 0.52, 3.3)
	log("Head", 1.2, 0.05, 0.52, 3.3)

	-- the log it is about to kick
	k:Group("Log", "Head", 0, 1.35, -1.25)
	log("Log", 1.35, -1.25, 0.62, 3.6)
	k:Box("Log", "Twig", 1, 2.05, -1.25, 0.26, 0.5, 0.26, BARK2, { rz = -20 })
	k:Box("Log", "Leaf", 1.12, 2.35, -1.25, 0.5, 0.2, 0.4, C.Green, { rz = -20 })

	-- the beaver
	local y = 1.7
	k:Group("Beaver", "Head", 0, y, 0.55)
	k:Mirror(function(s) k:Box("Beaver", "Foot", s * 0.52, y + 0.16, 0.15, 0.7, 0.3, 1.1, C.Orange) end)
	k:Box("Beaver", "Shirt", 0, y + 1.05, 0.55, 1.75, 1.5, 1.35, C.Red)
	k:Box("Beaver", "Belly", 0, y + 0.85, -0.14, 1.15, 1, 0.14, TAN)
	k:Mirror(function(s) k:Box("Beaver", "Strap", s * 0.5, y + 1.2, 0.55, 0.26, 1.3, 1.44, TEAL) end)

	k:Group("Face", "Beaver", 0, y + 1.75, 0.5)
	k:Box("Face", "Head", 0, y + 2.35, 0.45, 1.75, 1.2, 1.4, FUR)
	k:Box("Face", "Cheeks", 0, y + 2.1, -0.4, 1.35, 0.62, 0.5, TAN)
	k:Box("Face", "Nose", 0, y + 2.42, -0.68, 0.42, 0.3, 0.3, C.Ink)
	k:Box("Face", "Teeth", 0, y + 1.6, -0.58, 0.56, 0.6, 0.16, C.White)
	k:Box("Face", "Gap", 0, y + 1.58, -0.67, 0.06, 0.56, 0.04, C.Ink)
	k:Mirror(function(s)
		k:Box("Face", "Eye", s * 0.5, y + 2.64, -0.29, 0.46, 0.5, 0.1, C.White)
		k:Box("Face", "Pupil", s * 0.42, y + 2.6, -0.36, 0.24, 0.32, 0.06, C.Ink)
		k:Box("Face", "Ear", s * 0.95, y + 2.75, 0.6, 0.3, 0.42, 0.34, DARK)
	end)
	-- its helmet
	k:Box("Face", "Helmet", 0, y + 3.24, 0.5, 1.86, 0.64, 1.62, C.Yellow)
	k:Box("Face", "Crown", 0, y + 3.62, 0.5, 1.4, 0.24, 1.2, C.Yellow)
	k:Box("Face", "Ridge", 0, y + 3.5, 0.5, 0.42, 0.66, 1.76, C.White)
	k:Box("Face", "Peak", 0, y + 3, -0.5, 1.6, 0.16, 0.5, C.Yellow)

	k:Mirror(function(s)
		local arm = s > 0 and "ArmR" or "ArmL"
		k:Group(arm, "Beaver", s * 0.95, y + 1.6, 0.5)
		k:Box(arm, "Sleeve", s * 1.12, y + 1.4, 0.4, 0.46, 0.7, 0.5, C.Red, { rx = 35 })
		k:Box(arm, "Paw", s * 1.12, y + 1, -0.05, 0.42, 0.42, 0.7, FUR, { rx = 10 })
	end)

	-- the tail: a flat paddle with a grid, up behind its back
	k:Group("Tail", "Beaver", 0.75, y + 0.45, 1.2)
	k:Box("Tail", "Root", 0.85, y + 0.75, 1.35, 0.5, 0.8, 0.34, DARK, { rz = -20 })
	k:Box("Tail", "Paddle", 1.45, y + 2, 1.45, 1.35, 2.2, 0.3, DARK, { rz = -20 })
	k:Box("Tail", "Grid", 1.45, y + 2, 1.45, 0.14, 2.24, 0.4, k.Tone(DARK, 0.3), { rz = 25 })
	k:Box("Tail", "Grid", 1.45, y + 2, 1.45, 0.14, 2.24, 0.4, k.Tone(DARK, 0.3), { rz = -65 })
	k:Muzzle(0, 2.6, -1.4)
end
