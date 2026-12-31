-- Pop-Up Book (Celestial): a bookworm in a nightcap and round glasses on a pile of books he has eaten his way through, reading in the
-- one on top. His tail looks out of the pile at the back.
-- Groups: Head (turns) > PageL, PageR (the open book, about its spine), Leaf (the page he turns), Mini (what pops up of it),
--   Neck (sways) > Face > Pupils, Cap; Tail (wags).
return function(k)
	local C = k.C
	local PINK, PALE = { Color3.fromHex("ff8fae"), Color3.fromHex("ff9dba") }, Color3.fromHex("ffd9e2")
	local PAPER, GOLD = Color3.fromHex("fff6df"), Color3.fromHex("ffd35f")
	local RED, BLUE, PLUM = Color3.fromHex("d63a46"), Color3.fromHex("2f6fd0"), Color3.fromHex("7a3fa8")

	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, PLUM)
	k:Trim(0.36, 3.7, 3.7)
	-- the pile
	local function book(y, h, w, d, turn, colour)
		k:Box(nil, "Cover", 0, y, 0.1, w, h, d, colour, { ry = turn })
		k:Box(nil, "Pages", 0, y, -0.04, w + 0.06, h - 0.3, d - 0.1, PAPER, { ry = turn })
	end
	book(1.12, 0.8, 3.3, 3, 4, BLUE)
	book(1.86, 0.66, 2.9, 2.7, -7, RED)
	book(2.46, 0.54, 3.1, 2.6, 3, C.Orange or Color3.fromHex("ff9a2e"))

	k:Group("Head", nil, 0, 2.75, 0)
	-- the book he reads, open, tipped towards him
	k:Group("PageL", "Head", 0, 3, -0.75)
	k:Box("PageL", "Cover", -0.86, 3.06, -0.75, 1.76, 0.14, 1.9, RED, { rz = -8 })
	k:Box("PageL", "Pages", -0.82, 3.2, -0.75, 1.6, 0.18, 1.7, PAPER, { rz = -8 })
	k:Group("PageR", "Head", 0, 3, -0.75)
	k:Box("PageR", "Cover", 0.86, 3.06, -0.75, 1.76, 0.14, 1.9, RED, { rz = 8 })
	k:Box("PageR", "Pages", 0.82, 3.2, -0.75, 1.6, 0.18, 1.7, PAPER, { rz = 8 })
	k:Group("Leaf", "Head", 0, 3.2, -0.75)
	k:Box("Leaf", "Pages", 0.78, 3.34, -0.75, 1.5, 0.05, 1.6, C.White, { rz = 8 })
	k:Group("Mini", "Head", 0, 3.3, -0.85)
	k:Disc("Mini", "MiniSun", 0, 4.1, -0.78, 1, 0.12, GOLD, { axis = "Z" })
	k:Box("Mini", "MiniCard", -0.36, 3.5, -0.9, 0.84, 0.84, 0.12, BLUE, { rz = 45 })
	k:Box("Mini", "MiniCard", 0.42, 3.4, -1, 0.66, 0.66, 0.12, BLUE, { rz = 45 })

	-- the worm
	k:Ball("Head", "Belly", 0, 3.1, 0.75, 1.7, PINK)
	k:Group("Neck", "Head", 0, 3.2, 0.8)
	k:Ball("Neck", "Ring", 0, 4.05, 0.95, 1.5, PINK)
	k:Box("Neck", "Chest", 0, 3.9, 0.32, 0.8, 1, 0.4, PALE)
	k:Mirror(function(s) k:Box("Neck", "Bow", s * 0.34, 4.42, 0.12, 0.5, 0.4, 0.24, BLUE, { rz = s * 22 }) end)
	k:Group("Face", "Neck", 0, 4.8, 0.7)
	k:Ball("Face", "FaceBall", 0, 5.35, 0.55, 2, PINK)
	k:Mirror(function(s)
		k:Disc("Face", "Frame", s * 0.52, 5.5, -0.46, 1.04, 0.16, GOLD, { axis = "Z" })
		k:Disc("Face", "Lens", s * 0.52, 5.5, -0.54, 0.8, 0.12, C.White, { axis = "Z" })
	end)
	k:Box("Face", "Bridge", 0, 5.5, -0.5, 0.3, 0.14, 0.14, GOLD)
	k:Box("Face", "Smile", 0, 4.78, -0.3, 0.6, 0.14, 0.14, C.Ink)
	k:Mirror(function(s) k:Box("Face", "Smile", s * 0.38, 4.87, -0.27, 0.3, 0.14, 0.14, C.Ink, { rz = s * 42 }) end)
	k:Group("Pupils", "Face", 0, 5.5, -0.62)
	k:Mirror(function(s) k:Box("Pupils", "Pupil", s * 0.48, 5.44, -0.62, 0.28, 0.34, 0.1, C.Ink) end)
	-- his nightcap: it hangs down over one ear
	k:Group("Cap", "Face", 0, 6.1, 0.6)
	k:Disc("Cap", "CapRim", 0, 6.14, 0.6, 1.8, 0.34, C.White)
	k:Box("Cap", "CapCloth", 0.05, 6.55, 0.6, 1.3, 0.7, 1.2, BLUE, { rz = -10 })
	k:Box("Cap", "CapCloth", 0.72, 6.72, 0.6, 1, 0.62, 0.95, BLUE, { rz = -38 })
	k:Box("Cap", "CapCloth", 1.24, 6.16, 0.6, 0.95, 0.46, 0.7, BLUE, { rz = -76 })
	k:Ball("Cap", "Pompom", 1.34, 5.62, 0.6, 0.62, GOLD)
	-- the other end of him
	k:Group("Tail", nil, 0.7, 1.86, 1.4)
	k:Ball("Tail", "TailEnd", 0.7, 1.9, 1.6, 0.8, PINK)
	k:Ball("Tail", "TailEnd", 0.8, 2.3, 1.92, 0.6, PINK)
	k:Muzzle(0, 3.6, -0.8)
end
