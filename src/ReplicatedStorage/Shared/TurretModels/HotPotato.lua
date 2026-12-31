-- The Hot Potato (Epic): a big baked potato with a worried face in a torn foil jacket, a pat of butter melting on its head, on a
-- glowing grill. It throws a red-hot little potato from one oven mitt to the other: hot, hot, hot.
-- Groups: Head (turns) > Body (squeezes) > Butter (slides about), Lids; ArmL, ArmR (the mitts); Spud (the little one in its hands).
return function(k)
	local C = k.C
	local PEEL, PEEL2 = { Color3.fromHex("d69c56"), Color3.fromHex("cd924c"), Color3.fromHex("dda562") }, Color3.fromHex("9c6431")
	local INSIDE, BUTTER, BUTTER2 = Color3.fromHex("ffeeb4"), Color3.fromHex("ffd83d"), Color3.fromHex("ffe884")
	local FOIL, FOIL2, FOIL3 = Color3.fromHex("e4eefc"), Color3.fromHex("c3d6f0"), Color3.fromHex("ffffff")
	local MITT, MITT2, HOT, HOT2 = Color3.fromHex("e0453a"), Color3.fromHex("fbf6ea"), Color3.fromHex("ff5a1f"), Color3.fromHex("ffd23a")

	-- a grill with coals
	k:Box(nil, "Grill", 0, 0.42, 0, 3.7, 0.84, 3.7, C.DarkStone)
	k:Trim(0.36, 3.7, 3.7)
	k:Box(nil, "Coals", 0, 0.86, 0, 3.1, 0.14, 3.1, HOT, { mat = Enum.Material.Neon })
	for i = -2, 2 do k:Box(nil, "Bar", i * 0.72, 1, 0, 0.3, 0.2, 3.4, C.DarkIron) end

	k:Group("Head", nil, 0, 1.1, 0)
	k:Group("Body", "Head", 0, 1.1, 0.15)
	k:Box("Body", "Peel", 0, 2.9, 0.2, 3.15, 2.2, 2.5, PEEL)
	k:Box("Body", "Peel", 0.05, 3.7, 0.2, 2.85, 2.2, 2.3, PEEL)
	k:Box("Body", "Peel", 0.1, 4.55, 0.2, 2.35, 1.3, 1.95, PEEL)
	k:Box("Body", "Peel", 0.1, 5.1, 0.2, 1.75, 0.7, 1.5, PEEL)
	-- the jacket: a cup of foil, torn into points
	k:Box("Body", "Foil", 0, 1.75, 0.2, 3.3, 1.3, 2.7, FOIL)
	k:Box("Body", "Foil", 0, 1.45, 0.2, 2.9, 0.9, 2.95, FOIL2)
	for i = -1, 1 do k:Box("Body", "FoilPoint", i * 1.02, 2.38, -1.16, 0.78, 0.78, 0.12, i == 0 and FOIL or FOIL3, { rz = 45, rx = 10 }) end
	k:Mirror(function(s)
		k:Box("Body", "FoilPoint", s * 1.66, 2.38, -0.4, 0.12, 0.78, 0.78, FOIL3, { rx = 45 })
		k:Box("Body", "FoilPoint", s * 1.66, 2.38, 0.65, 0.12, 0.78, 0.78, FOIL, { rx = 45 })
	end)
	-- cut open on top, soft inside
	k:Box("Body", "Soft", 0.1, 5.46, 0.2, 1.45, 0.26, 1.2, INSIDE)
	k:Group("Butter", "Body", 0.1, 5.6, 0.2)
	k:Box("Butter", "Butter", 0.1, 5.84, 0.15, 1, 0.48, 0.95, BUTTER, { ry = 14 })
	k:Box("Butter", "Butter", 0.1, 5.62, 0.15, 1.35, 0.14, 1.2, BUTTER2, { ry = 14 })
	k:Box("Body", "Drip", -0.4, 5.12, -0.62, 0.32, 0.85, 0.2, BUTTER2)
	-- the face: big round worried eyes and a mouth that says ooh
	k:Mirror(function(s)
		k:Disc("Body", "Eye", s * 0.62, 4.12, -1.02, 0.98, 0.2, C.White, { axis = "Z" })
		k:Disc("Body", "Pupil", s * 0.5, 4, -1.14, 0.46, 0.1, C.Ink, { axis = "Z" })
		k:Box("Body", "Brow", s * 0.66, 4.8, -0.92, 0.8, 0.2, 0.24, PEEL2, { rz = s * -20 })
	end)
	-- (a potato has eyes all over)
	k:Box("Body", "Spot", 1.1, 3.05, -1.08, 0.34, 0.2, 0.08, PEEL2)
	k:Box("Body", "Spot", -1.05, 3.35, -1.08, 0.26, 0.18, 0.08, PEEL2)
	k:Box("Body", "Spot", -1.42, 4.1, 0.1, 0.08, 0.24, 0.4, PEEL2)
	k:Box("Body", "Spot", 1.5, 3.8, 0.4, 0.08, 0.22, 0.42, PEEL2)
	k:Disc("Body", "Mouth", 0, 3.22, -1.02, 0.66, 0.2, C.DarkRed, { axis = "Z" })

	-- the mitts
	k:Mirror(function(s)
		local a = k:Group(s > 0 and "ArmR" or "ArmL", "Head", s * 1.35, 3.1, 0)
		k:Box(a, "Sleeve", s * 1.62, 2.75, -0.5, 0.55, 0.55, 1.3, PEEL2, { rx = 26, ry = s * -8 })
		k:Box(a, "Cuff", s * 1.62, 2.5, -1.12, 0.95, 0.85, 0.34, MITT2, { rx = 26 })
		k:Box(a, "Mitt", s * 1.6, 2.42, -1.78, 1, 0.62, 1.2, MITT)
		k:Box(a, "MittRim", s * 1.6, 2.72, -2.3, 0.84, 0.5, 0.3, MITT)
		k:Box(a, "Thumb", s * 0.98, 2.68, -1.6, 0.36, 0.55, 0.62, MITT, { rz = s * 14 })
	end)
	k:Group("Spud", "Head", 1.6, 3.35, -1.85)
	local HOTTEST = { mat = Enum.Material.Neon } -- (seen across the map: the one glowing thing on it)
	k:Box("Spud", "Hot", 1.6, 3.4, -1.85, 1.35, 0.92, 0.88, HOT, HOTTEST)
	k:Box("Spud", "Hot", 1.55, 3.45, -1.85, 0.92, 1.22, 1, HOT, HOTTEST)
	k:Box("Spud", "Glow", 1.78, 3.43, -1.85, 0.18, 1.12, 1.08, HOT2, { mat = Enum.Material.Neon, rz = -16 })
	k:Muzzle(0, 3.4, -2)
end
