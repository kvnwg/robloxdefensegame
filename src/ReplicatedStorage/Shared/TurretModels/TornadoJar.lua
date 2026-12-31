-- Tornado Jar (Divine): a preserving jar with a tornado in it, and the farmhouse it took along. The gold lid is on a hinge and held by
-- a wire. A weather vane beside it that can't make up its mind.
-- Groups: Head (the jar) > Lid (on its hinge at the back), Clasp, Twist1 to Twist5 (the tornado in it from the bottom up, each about its
--   middle), House (goes round the middle of the jar); Vane (about its pole).
return function(k)
	local C = k.C
	local GLASS, RIM = Color3.fromHex("bfeaf2"), Color3.fromHex("8fc9d8")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local WIND = { Color3.fromHex("4a6f8c"), Color3.fromHex("2c4a66") } -- (darker than the big one: the glass makes it paler)

	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, Color3.fromHex("8a5a3a"), { cap = Color3.fromHex("d9a86a") })
	k:Trim(0.36, 3.7, 3.7)

	k:Group("Head", nil, 0, 0.72, 0)
	k:Disc("Head", "JarFoot", 0, 0.9, 0, 3.3, 0.36, RIM)
	k:Disc("Head", "Glass", 0, 3.25, 0, 3.2, 4.4, GLASS, { transp = 0.76 })
	k:Disc("Head", "Shoulder", 0, 5.6, 0, 2.8, 0.34, RIM, { transp = 0.25 })
	k:Disc("Head", "Neck", 0, 5.95, 0, 2.4, 0.5, GLASS, { transp = 0.4 })
	k:Disc("Head", "Seal", 0, 6.2, 0, 2.62, 0.16, C.Red)
	-- a glint, so it is glass
	k:Box("Head", "Glint", -0.98, 3.7, -1.2, 0.3, 2.5, 0.06, C.White, { ry = 39 })
	-- the label: a storm, and who opens it is a fool
	k:Box("Head", "Label", 0.3, 1.72, -1.6, 1.5, 0.94, 0.1, C.Cream)
	for i = 0, 2 do k:Box("Head", "LabelStorm", 0.3 + (i % 2) * 0.08, 1.98 - i * 0.25, -1.66, 1.06 - i * 0.34, 0.15, 0.06, C.Red) end
	k:Box("Head", "Label", 0, 2.5, 1.62, 1.66, 1.3, 0.1, C.Cream)
	k:Box("Head", "LabelStorm", 0, 2.66, 1.69, 0.24, 0.66, 0.06, C.Red)
	k:Box("Head", "LabelStorm", 0, 2.12, 1.69, 0.24, 0.24, 0.06, C.Red)
	-- the lid
	k:Group("Lid", "Head", 0, 6.3, 1.25)
	k:Disc("Lid", "LidRim", 0, 6.5, 0, 2.9, 0.44, GOLD)
	k:Disc("Lid", "LidTop", 0, 6.8, 0, 2.3, 0.22, GOLD)
	k:Ball("Lid", "LidKnob", 0, 7.05, 0, 0.7, C.DarkWood)
	k:Box("Head", "Hinge", 0, 6.05, 1.36, 0.6, 0.7, 0.34, C.Iron)
	k:Group("Clasp", "Head", 0, 5.9, -1.3)
	k:Box("Clasp", "Wire", 0, 6.3, -1.52, 0.5, 0.95, 0.14, C.Steel)

	-- what is in it
	for i = 1, 5 do
		local g, w = "Twist" .. i, 0.55 + i * 0.36
		local y = 1.2 + (i - 0.5) * 0.76
		k:Group(g, "Head", 0, y, 0)
		local a = i * 62 -- (every ring leans and sits off the middle a little farther round than the one below: it wobbles as it turns)
		k:Disc(g, "Twist", 0.13 * math.cos(math.rad(a)), y, -0.13 * math.sin(math.rad(a)), w, 0.56, WIND, { rx = 9 * math.sin(math.rad(a)), rz = 9 * math.cos(math.rad(a)) })
		k:Box(g, "Streak", (w * 0.44 + 0.13) * math.cos(math.rad(a)), y, -(w * 0.44 + 0.13) * math.sin(math.rad(a)), w * 0.2, 0.26, w * 0.62, C.White, { ry = a })
	end
	k:Group("House", "Head", 0, 2.72, 0)
	k:Box("House", "HouseWall", 1.18, 2.72, 0, 0.5, 0.44, 0.5, C.White)
	k:Box("House", "HouseRoof", 1.18, 3.04, 0, 0.46, 0.46, 0.6, C.Red, { rz = 45 })

	-- the weather vane
	k:Box(nil, "VanePole", 1.68, 2.3, 1.62, 0.14, 3.2, 0.14, C.Iron)
	k:Group("Vane", nil, 1.68, 3.9, 1.62)
	k:Box("Vane", "VaneArm", 1.68, 3.95, 1.52, 0.12, 0.14, 1.3, GOLD)
	k:Box("Vane", "VaneTail", 1.68, 4.05, 1.98, 0.1, 0.5, 0.36, C.Red)
	k:Box("Vane", "VaneTip", 1.68, 3.95, 0.9, 0.1, 0.36, 0.36, GOLD, { rx = 45 })
	k:Muzzle(0, 6.2, 0)
end
