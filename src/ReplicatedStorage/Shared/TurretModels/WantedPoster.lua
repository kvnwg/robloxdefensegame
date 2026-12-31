-- Wanted Poster (Mythic): a gold-framed poster as tall as a house, WANTED over a monster's mugshot, and beside it the sheriff: big
-- hat, bigger moustache, a golden revolver in each hand.
-- Groups: Board (the poster; whoever plays the sheriff looks from where it stands and doesn't see it) > Mug (the face on it) > Look (its eyes). Head (the sheriff turns on his heels) > Hat, ArmL, ArmR (about the
--   shoulder; each with its gun: at rest they point ahead).
return function(k)
	local C = k.C
	local PAPER, INK = Color3.fromHex("f3dcae"), Color3.fromHex("3c2417")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local VEST, HAT, SHIRT, JEANS = Color3.fromHex("7a3f1d"), Color3.fromHex("5a2d16"), Color3.fromHex("d9483b"), Color3.fromHex("35548f")
	local GOB = Color3.fromHex("69b83d")

	k:Box(nil, "Boardwalk", 0, 0.36, 0, 3.7, 0.72, 3.7, C.PaleWood[1])
	k:Trim(0.36, 3.7, 3.7)

	-- the poster, nailed up a little askew
	local X, Z = -0.15, 1.3
	k:Group("Board", nil, -0.15, 0.72, 1.3)
	k:Mirror(function(s) k:Box("Board", "Post", s * 0.1, 3.35, 1.62 + s * 0.12, 0.42, 6.1, 0.3, C.Wood, { rz = s * 29 }) end) -- (two crossed beams behind it)
	k:Tilt(X, 4.3, Z, 0, 0, 3)
	k:Box("Board", "Frame", X, 4.35, Z, 3.5, 4.5, 0.24, GOLD)
	k:Box("Board", "Paper", X, 4.35, Z - 0.01, 3.14, 4.14, 0.32, PAPER) -- (through the frame: from behind it is paper too)
	-- WANTED: one dark bar, the paper shows between the letters and through them
	local y, z = 5.9, Z - 0.19
	k:Box("Board", "Letters", X, y, z, 2.84, 0.74, 0.06, INK)
	local function gap(x, up, w, h) k:Box("Board", "Gap", X + x, y + up, z - 0.02, w, h, 0.06, PAPER) end
	local cell = 0.48
	for i = 1, 5 do gap((i - 3) * cell, 0, 0.09, 0.78) end
	local function at(i) return -((i - 3.5) * cell) end -- (seen from the front, +X is on the left)
	for _, s in ipairs({ 1, -1 }) do gap(at(1) + s * 0.085, 0.13, 0.06, 0.52) end     -- W
	gap(at(2), -0.26, 0.13, 0.24) gap(at(2), 0.13, 0.13, 0.17)                         -- A
	gap(at(3) - 0.07, 0.17, 0.08, 0.44) gap(at(3) + 0.07, -0.17, 0.08, 0.44)           -- N
	for _, s in ipairs({ 1, -1 }) do gap(at(4) + s * 0.14, -0.11, 0.12, 0.56) end      -- T
	for _, s in ipairs({ 1, -1 }) do gap(at(5) - 0.09, s * 0.14, 0.23, 0.12) end       -- E
	gap(at(6) + 0.02, 0, 0.14, 0.4)                                                    -- D
	-- the mugshot
	k:Group("Mug", "Board", X + 0.6, 4.25, z)
	k:Box("Mug", "Ears", X + 0.6, 4.5, z + 0.02, 2.2, 0.34, 0.1, GOB)
	k:Box("Mug", "Face", X + 0.6, 4.25, z - 0.03, 1.5, 1.4, 0.16, GOB)
	k:Box("Mug", "Teeth", X + 0.6, 3.85, z - 0.12, 0.8, 0.2, 0.06, C.White)
	k:Group("Look", "Mug", X + 0.6, 4.45, z)
	k:Mirror(function(s) k:Box("Look", "Eye", X + 0.6 + s * 0.34, 4.47, z - 0.12, 0.34, 0.34, 0.06, C.Ink) end)
	k:Tilt()

	-- the sheriff
	local x = -0.8
	z = -0.62
	k:Zoom(1.18, x, 0.72, z)
	k:Group("Head", nil, x, 0.72, z)
	k:Box("Head", "Boots", x, 0.94, z - 0.05, 1.05, 0.44, 0.7, HAT)
	k:Box("Head", "Jeans", x, 1.36, z, 0.96, 0.5, 0.5, JEANS)
	k:Box("Head", "Belt", x, 1.66, z, 1.12, 0.2, 0.66, GOLD)
	k:Box("Head", "Vest", x, 2.2, z, 1.16, 0.96, 0.62, VEST)
	k:Box("Head", "Shirt", x, 2.3, z - 0.05, 0.54, 1, 0.64, SHIRT)
	k:Box("Head", "Star", x + 0.38, 2.36, z - 0.34, 0.32, 0.32, 0.1, GOLD, { rz = 45 })
	k:Box("Head", "Skull", x, 3.2, z, 1.02, 0.8, 0.86, C.Skin)
	k:Mirror(function(s) k:Box("Head", "Eye", x + s * 0.22, 3.34, z - 0.44, 0.15, 0.24, 0.06, C.Ink) end)
	k:Box("Head", "Moustache", x, 3.04, z - 0.5, 1.12, 0.26, 0.22, Color3.fromHex("fff3df"))
	k:Group("Hat", "Head", x, 3.6, z)
	k:Box("Hat", "Brim", x, 3.64, z, 1.95, 0.16, 1.6, HAT)
	k:Box("Hat", "HatBand", x, 3.8, z, 1.12, 0.2, 0.96, GOLD)
	k:Box("Hat", "Crown", x, 4.12, z, 1.02, 0.56, 0.86, HAT)
	for _, h in ipairs({ { "ArmL", -1 }, { "ArmR", 1 } }) do
		local g, s = h[1], h[2]
		k:Group(g, "Head", x + s * 0.76, 2.5, z)
		k:Box(g, "Arm", x + s * 0.76, 2.42, z - 0.45, 0.36, 0.36, 1.2, SHIRT)
		k:Box(g, "Grip", x + s * 0.76, 2.4, z - 1.14, 0.24, 0.5, 0.3, C.Cream[1])
		k:Box(g, "Gun", x + s * 0.76, 2.72, z - 1.62, 0.22, 0.24, 1.35, GOLD)
		k:Box(g, "Drum", x + s * 0.76, 2.66, z - 1.3, 0.4, 0.4, 0.44, GOLD)
	end
	k:Muzzle(x, 2.7, z - 2.3)
	k:Zoom()
	-- the reward
	k:Ball(nil, "Sack", 1.05, 1.08, -1.05, 0.95, Color3.fromHex("c9995a"))
	k:Box(nil, "SackTie", 1.05, 1.52, -1.05, 0.42, 0.26, 0.42, GOLD, { ry = 20 })
end
