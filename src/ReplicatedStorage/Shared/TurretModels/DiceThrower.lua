-- Dice Thrower (Mythic): a giant dice cup of purple leather with a gold rim, hung between two gold posts over a board game.
-- Its owner's own die sits in it; three pawns stand on the board's path.
-- Groups: Head (turns) > Cup (about its axle; its Y runs out of its mouth) > Die (sits in the mouth). P1 to P3 (the pawns, on the
--   foot). The die's parts are called DieSkin and DiePip: the show paints them like the owner's die.
return function(k)
	local C = k.C
	local HIDE = { Color3.fromHex("8d47e0"), Color3.fromHex("a765f2") }
	local DEEP, INSIDE = Color3.fromHex("5a2ba0"), Color3.fromHex("341866")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local TILE = { C.Red, C.Yellow, C.Blue, Color3.fromHex("63a83c") }

	-- the board: a path of coloured fields round it (the two behind the cup are left out)
	k:Slab(nil, "Board", 0, 0.36, 0, 3.7, 0.72, 3.7, C.DarkWood[1], { cap = C.Cream[1] })
	k:Trim(0.36, 3.7, 3.7)
	local n = 0
	for _, at in ipairs({ { -1.28, 1.28 }, { -1.28, 0.43 }, { -1.28, -0.43 }, { -1.28, -1.28 }, { -0.43, -1.28 }, { 0.43, -1.28 }, { 1.28, -1.28 },
		{ 1.28, -0.43 }, { 1.28, 0.43 }, { 1.28, 1.28 } }) do
		n += 1
		k:Box(nil, "Field", at[1], 0.74, at[2], 0.76, 0.1, 0.76, TILE[(n - 1) % 4 + 1])
	end
	for i, p in ipairs({ { -1.28, -1.28, C.Blue }, { 0.43, -1.28, C.Red }, { 1.28, -0.43, C.Yellow } }) do
		local g = "P" .. i
		k:Group(g, nil, p[1], 0.78, p[2])
		k:Disc(g, "Pawn", p[1], 1.02, p[2], 0.5, 0.5, p[3])
		k:Ball(g, "PawnHead", p[1], 1.42, p[2], 0.46, p[3])
	end

	-- the posts
	k:Group("Head", nil, 0, 0.75, 0.1)
	k:Disc("Head", "Turntable", 0, 0.84, 0.1, 1.9, 0.24, DEEP)
	k:Mirror(function(s)
		k:Box("Head", "Post", s * 1.62, 2.25, 0.1, 0.34, 2.9, 0.62, GOLD, { rz = s * -4 })
		k:Box("Head", "Yoke", s * 1.15, 0.9, 0.1, 1.2, 0.34, 0.62, GOLD)
		k:Disc("Head", "Axle", s * 1.66, 3.45, 0.1, 0.86, 0.5, GOLD, { axis = "X" })
	end)

	-- the cup, written standing upright and leaned to the front
	local X, Y, Z = 0, 3.45, 0.1
	k:Tilt(X, Y, Z, -38)
	k:Group("Cup", "Head", X, Y, Z)
	k:Disc("Cup", "Bottom", X, Y - 1.45, Z, 2, 0.34, GOLD)
	k:Disc("Cup", "Hole", X, Y + 0.95, Z, 2.35, 0.1, INSIDE)
	for i = 1, 8 do -- (a stave leans out a little: the cup is wider at its mouth)
		k:Tilt(X, Y, Z, -38)
		k:Turn(X, Y, Z, i * 45)
		k:Box("Cup", "Stave", X, Y - 0.1, Z + 1.18, 1.06, 2.6, 0.26, HIDE, { rx = 8 })
		k:Box("Cup", "Rim", X, Y + 1.2, Z + 1.36, 1.24, 0.42, 0.42, GOLD, { rx = 8 })
	end
	k:Tilt(X, Y, Z, -38)
	k:Disc("Cup", "Band", X, Y - 0.5, Z, 2.72, 0.3, GOLD)
	-- its owner's die, half out of the mouth
	k:Group("Die", "Cup", X, Y + 1.3, Z)
	k:Turn(X, Y, Z, 28)
	k:Box("Die", "DieSkin", X, Y + 1.25, Z, 1.36, 1.36, 1.36, C.Steel[1])
	for i = -1, 1 do k:Box("Die", "DiePip", X + i * 0.4, Y + 1.9, Z - i * 0.4, 0.28, 0.12, 0.28, C.Ink) end
	k:Box("Die", "DiePip", X, Y + 1.5, Z - 0.68, 0.36, 0.36, 0.1, C.Ink)
	k:Tilt(X, Y, Z, -38)
	k:Muzzle(0, Y + 1.6, Z)
	k:Tilt()
end
