-- Giant Bathtub (Mythic): a claw-foot tub with a gold rim on bathroom tiles, running over with foam, a shower above it, and in it
-- the biggest rubber duck there is, in a shower cap.
-- Groups: Head (turns) > Tub (tips over its front claws) > Foam, Duck (bobs) > Face; Shower (stays behind when the tub tips).
return function(k)
	local C = k.C
	local TUB, INNER = { Color3.fromHex("ffffff"), Color3.fromHex("eef4fa") }, Color3.fromHex("49b4ea")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local FOAM = { Color3.fromHex("ffffff"), Color3.fromHex("e6f6ff"), Color3.fromHex("d3eefc") }
	local DUCK, DUCK2, BEAK = Color3.fromHex("ffd21f"), Color3.fromHex("ffc107"), Color3.fromHex("ff7f1f")
	local AQUA, CAP = Color3.fromHex("5cc3d6"), Color3.fromHex("ff6fae")

	-- tiles
	k:Slab(nil, "Tiles", 0, 0.36, 0, 3.7, 0.72, 3.7, C.Cut[1], { cap = AQUA })
	k:Trim(0.36, 3.7, 3.7)
	for _, at in ipairs({ { -1.25, -1.25 }, { 1.25, -1.25 }, { 0, 0 }, { 0, -1.65 } }) do
		k:Box(nil, "Tile", at[1], 0.74, at[2], at[2] < -1.5 and 1.2 or 1.25, 0.08, at[2] < -1.5 and 0.5 or 1.25, C.White)
	end

	k:Group("Head", nil, 0, 0.8, 0.1)
	-- the shower
	k:Group("Shower", "Head", 0, 0.8, 1.45)
	k:Disc("Shower", "Pipe", 0, 3.85, 1.5, 0.32, 6.3, GOLD)
	k:Box("Shower", "PipeArm", 0, 6.95, 0.8, 0.36, 0.36, 1.75, GOLD)
	k:Box("Shower", "PipeArm", 0, 6.8, 0.02, 0.36, 0.5, 0.36, GOLD)
	k:Disc("Shower", "Rose", 0, 6.48, 0.02, 1.5, 0.3, GOLD)
	k:Box("Shower", "Hot", 0.5, 4.4, 1.42, 0.62, 0.62, 0.42, C.Red)
	k:Box("Shower", "Cold", -0.5, 4.4, 1.42, 0.62, 0.62, 0.42, C.Blue)

	-- the tub, its long side to the front
	k:Group("Tub", "Head", 0, 1.1, -1.05)
	k:Mirror(function(s)
		k:Box("Tub", "Claw", s * 1.15, 1, -0.75, 0.5, 0.62, 0.62, GOLD)
		k:Box("Tub", "Claw", s * 1.15, 1, 0.95, 0.5, 0.62, 0.62, GOLD)
		k:Disc("Tub", "TubEnd", s * 0.85, 1.55, 0.1, 1.75, 0.7, TUB)
		k:Disc("Tub", "TubEnd", s * 0.95, 2.3, 0.1, 2.2, 1, TUB)
		k:Disc("Tub", "RimEnd", s * 0.98, 2.88, 0.1, 2.46, 0.24, GOLD)
	end)
	k:Box("Tub", "Tub", 0, 1.55, 0.1, 1.7, 0.7, 1.75, TUB)
	k:Box("Tub", "Tub", 0, 2.3, 0.1, 1.9, 1, 2.2, TUB)
	k:Box("Tub", "Rim", 0, 2.88, 0.1, 1.96, 0.24, 2.46, GOLD)
	-- the foam: over the rim and down the front
	k:Group("Foam", "Tub", 0, 2.9, 0.1)
	k:Box("Foam", "Foam", 0, 3.04, 0.1, 3.2, 0.4, 1.7, FOAM)
	k:Ball("Foam", "Foam", -1.25, 3.2, -0.45, 1.2, FOAM)
	k:Ball("Foam", "Foam", 1.35, 3.2, 0.4, 1.3, FOAM)
	k:Ball("Foam", "Foam", 0.95, 2.95, -0.95, 1.05, FOAM)
	k:Ball("Foam", "Foam", 0.72, 2.3, -1.1, 0.7, FOAM)
	k:Ball("Foam", "Foam", -1.55, 3.05, 0.55, 0.9, FOAM)
	k:Ball("Foam", "Foam", -0.35, 3.02, -1.05, 0.74, FOAM)

	-- the duck
	local x, y, z = -0.05, 3.2, 0.1
	k:Group("Duck", "Tub", x, y, z)
	k:Box("Duck", "DuckBody", x, y + 0.5, z + 0.05, 1.7, 1.05, 1.9, DUCK)
	k:Box("Duck", "DuckTail", x, y + 1.15, z + 0.95, 0.8, 0.5, 0.55, DUCK2, { rx = 24 })
	k:Mirror(function(s) k:Box("Duck", "DuckWing", x + s * 0.95, y + 0.65, z + 0.15, 0.3, 0.7, 1.1, DUCK2, { rx = 12 }) end)
	k:Group("Face", "Duck", x, y + 1, z - 0.45)
	k:Box("Face", "DuckHead", x, y + 1.6, z - 0.5, 1.25, 1.15, 1.15, DUCK)
	k:Box("Face", "Beak", x, y + 1.4, z - 1.25, 0.95, 0.24, 0.6, BEAK, { rx = 8 })
	k:Box("Face", "Beak", x, y + 1.18, z - 1.2, 0.72, 0.2, 0.5, C.Red)
	k:Mirror(function(s) k:Box("Face", "Eye", x + s * 0.36, y + 1.78, z - 1.08, 0.22, 0.34, 0.08, C.Ink) end)
	k:Box("Face", "CapFrill", x, y + 2.1, z - 0.46, 1.6, 0.24, 1.5, C.White)
	k:Box("Face", "Cap", x, y + 2.38, z - 0.42, 1.36, 0.42, 1.26, CAP)
	k:Muzzle(0, 3.4, -1.6)
end
