-- Castle Giant (Divine): the arm of a giant of white stone breaks out of a piece of castle wall and shows its muscles: a golden shoulder
-- plate, a gold bracer with a red cloth, a fist as big as you are. A robin has lived on its shoulder for a hundred years.
-- Groups: Head (turns to the aim) > Swivel (about the upright through the shoulder: at rest the arm bends out to the side, -70 degrees bring it to
--   the front) > Upper (its own Y runs along it, so it can stretch) > Elbow > Fore (stretches too) > Hand (about the wrist, at rest it looks to the front) >
--   Fingers > Tips (closed at rest; +85 degrees each opens them), Thumb; Bird (on the shoulder plate).
return function(k)
	local C = k.C
	local STONE = { Color3.fromHex("e6dcc8"), Color3.fromHex("d9cdb6"), Color3.fromHex("eee6d6") }
	local PALE, DARK = { Color3.fromHex("fbf6ea"), Color3.fromHex("f5efe0") }, { Color3.fromHex("a69a85"), Color3.fromHex("978b76") }
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local RED = Color3.fromHex("d23a2e")
	local SX, SY, SZ = -0.85, 2, 0.3 -- the shoulder

	k:Slab(nil, "Court", 0, 0.36, 0, 3.7, 0.72, 3.7, DARK, { cap = Color3.fromHex("cfc4ac") })
	k:Trim(0.36, 3.7, 3.7)
	-- the piece of wall it broke out of
	for i, b in ipairs({ { -1.4, 1.15, -1.1, 0.9, 0.9, 0.9, 12 }, { 1.35, 1.05, -0.9, 0.95, 0.7, 1.1, -16 }, { -0.3, 1, -1.35, 0.8, 0.6, 0.7, 30 }, { 1.4, 1.35, 0.7, 0.85, 1.3, 1.1, 9 },
		{ 0.45, 1.6, 1.2, 1.1, 1.8, 0.9, -4 } }) do
		k:Box(nil, "Broken", b[1], b[2], b[3], b[4], b[5], b[6], i % 2 == 0 and STONE or DARK, { ry = b[7], rz = b[7] * 0.4 })
	end

	k:Group("Head", nil, 0, 0.72, 0.2)
	-- the shoulder and its armour
	k:Box("Head", "Shoulder", SX, 1.6, SZ, 1.9, 1.9, 2.2, STONE)
	k:Box("Head", "PlateRim", SX - 0.12, 2.42, SZ, 2.5, 0.3, 2.75, RED, { rz = 12 })
	k:Box("Head", "Plate", SX - 0.14, 2.74, SZ, 2.3, 0.5, 2.5, GOLD, { rz = 12 })
	k:Box("Head", "Plate", SX - 0.2, 3.14, SZ, 1.6, 0.4, 1.8, GOLD, { rz = 12 })
	k:Box("Head", "Moss", SX - 0.73, 1.35, SZ - 1.12, 0.5, 0.8, 0.14, C.Moss)

	k:Group("Swivel", "Head", SX, SY, SZ)
	k:Tilt(SX, SY, SZ, 0, 70, 0) -- (from here on: written as if it bent straight back, to +Z)
	k:Group("Upper", "Swivel", SX, SY, SZ, { rx = 58 })
	k:Box("Upper", "UpperArm", SX, SY + 0.58, SZ + 0.93, 1.5, 2.5, 1.5, STONE, { rx = 58 })
	k:Box("Upper", "Muscle", SX, SY + 1.05, SZ + 0.85, 1.3, 1.5, 1, PALE, { rx = 58 })
	k:Group("Elbow", "Upper", SX, SY + 1.17, SZ + 1.87, { rx = -14 })
	k:Box("Elbow", "Elbow", SX, SY + 1.15, SZ + 1.9, 1.75, 1.3, 1.3, DARK, { rx = 22 })
	k:Disc("Elbow", "ElbowStud", SX, SY + 1.17, SZ + 1.87, 0.9, 1.95, GOLD, { axis = "X" })
	k:Group("Fore", "Elbow", SX, SY + 1.17, SZ + 1.87, { rx = -14 }) -- (stretches, the elbow doesn't)
	k:Box("Fore", "Forearm", SX, SY + 2, SZ + 1.66, 1.65, 1.6, 1.55, STONE, { rx = -14 })
	k:Box("Fore", "Bracer", SX, SY + 2.65, SZ + 1.5, 2.15, 1, 2.05, GOLD, { rx = -14 })
	k:Box("Fore", "Cloth", SX, SY + 2.65, SZ + 1.5, 2.27, 0.4, 2.17, RED, { rx = -14 })
	k:Tilt()

	-- the fist, turned to the front
	local x, y, z = SX + 1.24, SY + 3.38, SZ + 0.45
	k:Group("Hand", "Fore", x, y, z)
	k:Box("Hand", "Wrist", x, y - 0.05, z, 1.6, 0.6, 1.5, DARK)
	k:Box("Hand", "Palm", x, y + 1.05, z + 0.15, 2.8, 1.8, 1.5, STONE)
	k:Box("Hand", "Back", x, y + 1.1, z + 0.95, 2.2, 1.2, 0.2, PALE)
	k:Group("Fingers", "Hand", x, y + 1.6, z - 0.55)
	k:Group("Tips", "Fingers", x, y + 1.45, z - 1.4)
	for i = 0, 3 do
		local at, shade = x - 1.08 + i * 0.72, i % 2 == 0 and PALE or STONE
		k:Box("Fingers", "Finger", at, y + 1.6, z - 1.02, 0.65, 0.9, 1.05, shade)
		k:Box("Tips", "Tip", at, y + 0.78, z - 1.3, 0.63, 1.2, 0.64, shade)
	end
	k:Box("Fingers", "Knuckles", x, y + 2.09, z - 0.95, 2.7, 0.18, 0.5, GOLD)
	k:Box("Tips", "Ring", x + 0.36, y + 0.98, z - 1.3, 0.72, 0.26, 0.74, GOLD)
	k:Box("Tips", "RingStone", x + 0.36, y + 0.98, z - 1.7, 0.34, 0.34, 0.14, RED, { rz = 45 })
	k:Group("Thumb", "Hand", x + 1.3, y + 0.35, z - 0.3)
	k:Box("Thumb", "Thumb", x + 0.55, y + 0.22, z - 1.48, 1.7, 0.62, 0.6, PALE, { rz = 7 })
	k:Box("Thumb", "Thumb", x + 1.35, y + 0.36, z - 0.75, 0.62, 0.72, 1.4, STONE)

	-- the robin
	x, y, z = SX - 0.3, 3.38, SZ - 0.35
	k:Group("Bird", "Head", x, y, z)
	k:Box("Bird", "Robin", x, y + 0.2, z + 0.1, 0.5, 0.44, 0.68, C.DarkWood)
	k:Box("Bird", "RobinBreast", x, y + 0.18, z - 0.16, 0.44, 0.38, 0.32, C.Orange)
	k:Box("Bird", "RobinHead", x, y + 0.55, z - 0.06, 0.42, 0.36, 0.42, C.DarkWood)
	k:Box("Bird", "RobinBeak", x, y + 0.53, z - 0.34, 0.13, 0.11, 0.22, C.Yellow)
	k:Muzzle(0.4, 6.4, -1.1)
end
