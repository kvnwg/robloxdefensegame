-- Shrink Lamp (Mythic): a desk lamp for a giant, on two of his books, with his pencil and his ruler beside it: next to those a
-- player is tiny too. Mint enamel, gold joints, springs along both arms. In the jam jar: somebody it caught earlier.
-- Groups: Head (turns on the books) > Low (lower arm, about the base) > Up (upper arm, about the elbow) > Shade (about the neck;
--   its own -Z is where the light goes); Jam (the little one in the jar, hops).
return function(k)
	local C = k.C
	local MINT, DEEP = Color3.fromHex("4fdc86"), Color3.fromHex("2fb566")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local PAPER, STEEL = Color3.fromHex("fff6e0"), Color3.fromHex("dfe7f2")
	local LIME = Color3.fromHex("7fe84a")

	k:Slab(nil, "Desk", 0, 0.36, 0, 3.7, 0.72, 3.7, Color3.fromHex("b67a45"), { cap = Color3.fromHex("d79a5f") })
	k:Trim(0.36, 3.7, 3.7)
	-- his books: covers with the pages showing on three sides
	k:Box(nil, "Book", 0.15, 0.99, 0.45, 2.9, 0.54, 2.3, Color3.fromHex("3f6fd0"))
	k:Box(nil, "Pages", 0.24, 0.99, 0.42, 2.86, 0.32, 2.36, PAPER)
	k:Box(nil, "Book", 0.1, 1.5, 0.5, 2.5, 0.48, 2, Color3.fromHex("e2503f"), { ry = 13 })
	k:Box(nil, "Pages", 0.16, 1.5, 0.45, 2.48, 0.28, 2.04, PAPER, { ry = 13 })
	-- his ruler: how tall are you now?
	k:Box(nil, "Ruler", -1.42, 2.5, 0.9, 0.66, 3.6, 0.16, Color3.fromHex("ffd23a"), { rz = 4 })
	for i = 1, 4 do k:Box(nil, "Mark", -1.42 + 0.17 - (i - 2.5) * 0.05, 1.3 + i * 0.7, 0.8, i % 2 == 0 and 0.4 or 0.26, 0.09, 0.06, C.Ink, { rz = 4 }) end
	-- his pencil, rolled to the front edge
	k:Disc(nil, "Pencil", -0.25, 0.9, -1.45, 0.4, 2, Color3.fromHex("ff8a2b"), { axis = "X", ry = 8 })
	k:Disc(nil, "Ferrule", 0.88, 0.9, -1.6, 0.42, 0.24, STEEL, { axis = "X", ry = 8 })
	k:Disc(nil, "Rubber", 1.12, 0.9, -1.64, 0.4, 0.28, C.Pink, { axis = "X", ry = 8 })
	k:Disc(nil, "Point", -1.36, 0.9, -1.29, 0.26, 0.26, C.Ink, { axis = "X", ry = 8 })
	-- somebody in a jam jar
	k:Group("Jam", nil, 1.42, 0.74, -0.86)
	k:Box("Jam", "Small", 1.42, 1.16, -0.86, 0.34, 0.32, 0.34, C.Green)
	k:Box("Jam", "Small", 1.42, 0.89, -0.86, 0.26, 0.28, 0.24, Color3.fromHex("7a4a24"))
	k:Box("Jam", "Eyes", 1.42, 1.19, -1.04, 0.24, 0.09, 0.04, C.Yellow)
	k:Disc(nil, "Jar", 1.42, 1.3, -0.86, 0.86, 1.1, Color3.fromHex("cfeeff"), { transp = 0.62, solid = false })
	k:Disc(nil, "JarLid", 1.42, 1.9, -0.86, 0.92, 0.2, C.Red)

	-- the lamp
	local z = 0.55
	k:Group("Head", nil, 0.1, 1.74, z)
	k:Disc("Head", "Foot", 0.1, 1.82, z, 1.9, 0.18, GOLD)
	k:Disc("Head", "Foot", 0.1, 2, z, 1.66, 0.24, MINT)
	k:Group("Low", "Head", 0.1, 2.2, z)
	local function arm(group, y0, z0, y1, z1, springs)
		local dy, dz = y1 - y0, z1 - z0
		local long, lean = math.sqrt(dy * dy + dz * dz), math.deg(math.atan2(dz, dy))
		k:Mirror(function(s) k:Box(group, "Arm", 0.1 + s * 0.3, (y0 + y1) / 2, (z0 + z1) / 2, 0.22, long + 0.2, 0.3, STEEL, { rx = lean }) end)
		for i = 1, springs do
			local u = 0.3 + 0.17 * (i - 1)
			k:Disc(group, "Spring", 0.1, y0 + dy * u, z0 + dz * u, 0.4, 0.17, i % 2 == 1 and DEEP or MINT, { rx = lean })
		end
	end
	arm("Low", 2.2, z, 4.1, 1.75, 4)
	k:Group("Up", "Low", 0.1, 4.1, 1.75)
	k:Disc("Up", "Joint", 0.1, 4.1, 1.75, 0.78, 0.9, GOLD, { axis = "X" })
	arm("Up", 4.1, 1.75, 5.95, 0.05, 4)
	-- the shade, written pointing to the front and then tipped down
	local ny, nz = 5.95, 0.05
	k:Tilt(0.1, ny, nz, -38)
	k:Group("Shade", "Up", 0.1, ny, nz)
	k:Disc("Shade", "Joint", 0.1, ny, nz, 0.7, 0.9, GOLD, { axis = "X" })
	k:Disc("Shade", "Cap", 0.1, ny, nz - 0.42, 0.95, 0.5, GOLD, { axis = "Z" })
	for i, w in ipairs({ 1.5, 2.05, 2.55, 2.95 }) do
		k:Disc("Shade", "Shade", 0.1, ny, nz - 0.5 - i * 0.36, w, 0.4, i % 2 == 0 and DEEP or MINT, { axis = "Z" })
	end
	k:Disc("Shade", "Rim", 0.1, ny, nz - 2.18, 3.12, 0.2, GOLD, { axis = "Z" })
	-- (rings that run inwards: you can see what it does)
	for i, w in ipairs({ 2.76, 2.14, 1.52 }) do
		k:Disc("Shade", i == 2 and "RingB" or "RingA", 0.1, ny, nz - 2.2 - i * 0.07, w, 0.1, i == 2 and Color3.fromHex("f6ffe9") or LIME, { axis = "Z", glow = true })
	end
	k:Ball("Shade", "Bulb", 0.1, ny, nz - 2.28, 1.1, Color3.fromHex("fbfff0"), { glow = true })
	k:Muzzle(0.1, ny, nz - 2.6)
	k:Tilt()
end
