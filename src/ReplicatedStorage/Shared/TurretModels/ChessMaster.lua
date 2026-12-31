-- Chess Master (Celestial): a chess king with a monocle, a moustache and a red cape behind his table: a little board with three men on
-- it, and a chess clock that he hits after every move.
-- Groups: Head (the king) > Crown, Brows, HandR (plays), HandL (at his chin; hits the clock); MiniP, MiniN, MiniQ (the men on the table);
--   BtnL, BtnR (the clock's).
return function(k)
	local C = k.C
	local IVORY, SHADE = { Color3.fromHex("fff6df"), Color3.fromHex("f3e6c6") }, Color3.fromHex("d9c69c")
	local RED, NAVY = Color3.fromHex("c2293c"), Color3.fromHex("28305c")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }

	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, NAVY, { cap = Color3.fromHex("5a66a8") })
	k:Trim(0.36, 3.7, 3.7)

	-- the table
	k:Disc(nil, "TableLeg", 0, 1.4, -0.95, 0.9, 1.4, C.DarkWood)
	k:Box(nil, "Table", 0, 2.2, -0.95, 3.7, 0.3, 1.9, C.Wood)
	k:Box(nil, "MiniBoard", -0.42, 2.41, -1, 2.3, 0.14, 1.5, IVORY)
	for i = 0, 5 do k:Box(nil, "MiniDark", -1.18 + (i % 3) * 0.76, 2.5, -1.37 + math.floor(i / 3) * 0.74 + (i % 2) * 0.02, 0.38, 0.06, 0.37, NAVY) end
	local function mini(name, x, z, h, w)
		k:Group(name, nil, x, 2.52, z)
		k:Disc(name, "MiniFoot", x, 2.62, z, w * 1.5, 0.2, RED)
		k:Box(name, "MiniMan", x, 2.72 + h / 2, z, w, h, w, RED)
	end
	mini("MiniP", -1.1, -1.35, 0.42, 0.3)
	mini("MiniN", -0.4, -0.95, 0.56, 0.34)
	mini("MiniQ", 0.3, -1.3, 0.74, 0.34)
	-- the clock
	k:Box(nil, "Clock", 1.33, 2.72, -0.95, 0.74, 0.74, 1.2, C.DarkWood)
	for i = 0, 1 do
		local z = -1.24 + i * 0.58
		local g = i == 0 and "BtnL" or "BtnR"
		k:Disc(nil, "ClockFace", 0.94, 2.74, z, 0.48, 0.1, C.White, { axis = "X" })
		k:Group(g, nil, 1.33, 3.1, z)
		k:Disc(g, "ClockButton", 1.33, 3.2, z, 0.3, 0.26, GOLD)
	end

	-- the king
	k:Group("Head", nil, 0, 0.72, 0.85)
	k:Disc("Head", "Robe", 0, 1.3, 0.85, 2.5, 1.2, IVORY)
	k:Disc("Head", "Robe", 0, 2.6, 0.85, 1.9, 1.7, IVORY)
	k:Box("Head", "Cape", 0, 2.35, 2.05, 2.5, 2.9, 0.36, RED)
	k:Box("Head", "CapeHem", 0, 1, 2.05, 2.52, 0.36, 0.44, GOLD)
	-- (its sides come round him, or it stands behind him like a board)
	k:Mirror(function(s)
		k:Box("Head", "CapeSide", s * 1.34, 2.3, 1.42, 0.3, 2.76, 1.5, RED, { ry = s * 14 })
		k:Box("Head", "CapeHem", s * 1.36, 1, 1.42, 0.38, 0.42, 1.58, GOLD, { ry = s * 14 })
	end)
	k:Disc("Head", "Collar", 0, 3.6, 0.85, 2.3, 0.34, GOLD)
	k:Box("Head", "Face", 0, 4.6, 0.85, 1.7, 1.75, 1.6, IVORY)
	k:Group("Crown", "Head", 0, 5.45, 0.85)
	k:Disc("Crown", "CrownRim", 0, 5.68, 0.85, 2.3, 0.5, GOLD)
	k:Disc("Crown", "CrownTop", 0, 6.05, 0.85, 1.7, 0.36, RED)
	k:Box("Crown", "Cross", 0, 6.75, 0.85, 0.34, 1.2, 0.34, GOLD)
	k:Box("Crown", "Cross", 0, 6.85, 0.85, 0.95, 0.34, 0.28, GOLD)
	k:Mirror(function(s)
		k:Box("Head", "Eye", s * 0.42, 4.8, 0.02, 0.26, 0.36, 0.1, C.Ink)
		k:Box("Head", "Moustache", s * 0.42, 4.2, -0.06, 0.8, 0.26, 0.22, C.DarkWood, { rz = s * -16 })
	end)
	k:Disc("Head", "Monocle", 0.42, 4.8, 0.06, 0.74, 0.1, GOLD, { axis = "Z" })
	k:Group("Brows", "Head", 0, 5.15, 0)
	k:Mirror(function(s) k:Box("Brows", "Brow", s * 0.42, 5.16, 0, 0.6, 0.16, 0.16, C.DarkWood, { rz = s * 10 }) end)
	k:Group("HandR", "Head", -0.75, 3.1, -0.5)
	k:Box("HandR", "Sleeve", -1, 3.05, -0.1, 0.5, 0.5, 1.1, RED, { ry = -20 })
	k:Box("HandR", "Hand", -0.75, 3.08, -0.76, 0.5, 0.42, 0.5, IVORY)
	k:Group("HandL", "Head", 0.95, 3.5, -0.1)
	k:Box("HandL", "Sleeve", 1.1, 3.2, 0.05, 0.5, 1, 0.5, RED, { rz = 14 })
	k:Box("HandL", "Hand", 0.92, 3.82, -0.12, 0.5, 0.5, 0.5, IVORY)
	k:Muzzle(0, 4.6, -0.2)
end
