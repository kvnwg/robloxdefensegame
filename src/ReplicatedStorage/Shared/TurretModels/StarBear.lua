-- Star Bear (Cosmic): a bear cub in a nightcap on a pile of books, looking at the stars through a golden telescope. A little globe of
-- the night sky stands beside it, and a few stars hang over it with lines between them.
-- Groups: Head (turns) > Cub (bobs, jumps) > Skull (its head) > Cap (the tip of the nightcap), ArmL, ArmR; Scope (the telescope, tips up
--   and down). Globe (turns). Sign (the stars over it, sway).
return function(k)
	local C = k.C
	local FUR, FUR2, SNOUT = Color3.fromHex("9b6a43"), Color3.fromHex("83573a"), Color3.fromHex("f0d3a8")
	local NIGHT, NIGHT2 = Color3.fromHex("2b3a86"), Color3.fromHex("4558b8")
	local PYJAMA, PYJAMA2 = Color3.fromHex("9cc4f7"), Color3.fromHex("c4defc")
	local STAR = Color3.fromHex("fff0a8")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }

	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, NIGHT, { cap = NIGHT2 })
	k:Trim(0.36, 3.7, 3.7)
	k:Disc(nil, "RugRim", 0, 0.74, 0, 3.2, 0.1, GOLD)
	k:Disc(nil, "Rug", 0, 0.77, 0, 2.9, 0.1, NIGHT)

	k:Group("Head", nil, 0, 0.8, 0)
	-- books
	k:Box("Head", "Book", 0.1, 1.04, 0.95, 1.8, 0.58, 1.36, C.Red, { ry = 6 })
	k:Box("Head", "Book", -0.04, 1.59, 0.98, 1.6, 0.52, 1.26, C.Green, { ry = -8 })
	k:Box("Head", "Book", 0.05, 2.02, 0.96, 1.46, 0.34, 1.16, C.Orange, { ry = 5 })
	-- the telescope on its stand
	k:Box("Head", "Post", 0, 2, -0.75, 0.26, 2.6, 0.26, GOLD)
	k:Mirror(function(s) k:Box("Head", "Foot", s * 0.36, 1.06, -0.75, 0.2, 0.9, 0.2, GOLD, { rz = s * 40 }) end)
	k:Group("Scope", "Head", 0, 3.4, -0.75)
	k:Tilt(0, 3.4, -0.75, 34, 0, 0)
	k:Disc("Scope", "Tube", 0, 3.4, -0.1, 0.5, 1.1, GOLD, { axis = "Z" })
	k:Disc("Scope", "Tube2", 0, 3.4, -1.15, 0.78, 1.5, NIGHT2, { axis = "Z" })
	k:Disc("Scope", "Ring", 0, 3.4, -0.5, 0.92, 0.22, GOLD, { axis = "Z" })
	k:Disc("Scope", "Ring", 0, 3.4, -1.9, 1, 0.3, GOLD, { axis = "Z" })
	k:Disc("Scope", "Lens", 0, 3.4, -2.04, 0.74, 0.1, C.Ice, { axis = "Z" })
	k:Tilt()
	-- the cub
	k:Group("Cub", "Head", 0, 2.2, 1)
	k:Mirror(function(s) k:Box("Cub", "Paw", s * 0.36, 2.38, 0.86, 0.5, 0.4, 0.72, FUR2) end)
	k:Box("Cub", "Pyjamas", 0, 3, 1.02, 1.24, 1.14, 1, PYJAMA)
	k:Box("Cub", "Collar", 0, 3.52, 1.02, 1.3, 0.16, 1.06, C.Cream)
	k:Box("Cub", "Flap", 0, 2.8, 1.54, 0.9, 0.62, 0.1, PYJAMA2) -- (what you see of it from the wall)
	k:Mirror(function(s) k:Box("Cub", "Button", s * 0.32, 3, 1.6, 0.14, 0.14, 0.08, GOLD) end)
	k:Box("Cub", "Tail", 0, 2.74, 1.68, 0.34, 0.34, 0.24, FUR2)
	k:Mirror(function(s)
		local g = s > 0 and "ArmR" or "ArmL"
		k:Group(g, "Cub", s * 0.62, 3.36, 0.95)
		k:Box(g, "Arm", s * 0.72, 3.22, 0.6, 0.36, 0.38, 0.94, PYJAMA)
	end)
	k:Group("Skull", "Cub", 0, 3.55, 1)
	k:Box("Skull", "Face", 0, 4.1, 0.95, 1.5, 1.16, 1.2, FUR)
	k:Box("Skull", "Snout", 0, 3.88, 0.28, 0.72, 0.48, 0.32, SNOUT)
	k:Box("Skull", "Nose", 0, 4.04, 0.1, 0.3, 0.2, 0.12, C.Ink)
	k:Mirror(function(s)
		k:Box("Skull", "Eye", s * 0.44, 4.3, 0.33, 0.22, 0.3, 0.08, C.Ink)
		k:Box("Skull", "Ear", s * 0.68, 4.72, 1, 0.46, 0.46, 0.34, FUR2)
	end)
	-- the nightcap
	k:Box("Skull", "CapRim", 0, 4.72, 1, 1.16, 0.26, 1.04, C.Cream)
	k:Box("Skull", "CapA", 0, 5, 1.04, 0.94, 0.4, 0.84, NIGHT2)
	k:Group("Cap", "Skull", 0.1, 5.16, 1.06)
	k:Box("Cap", "CapB", 0.22, 5.3, 1.12, 0.66, 0.46, 0.64, NIGHT2, { rz = -24 })
	k:Box("Cap", "CapC", 0.7, 5.22, 1.2, 0.62, 0.36, 0.42, NIGHT2, { rz = -52 })
	k:Ball("Cap", "CapStar", 1.0, 4.82, 1.24, 0.52, STAR, { glow = true })

	-- what it sees up there: stars, and the lines somebody draws between them
	k:Group("Sign", nil, 0, 6.5, -0.4)
	local sky = { { -1.7, 5.7, 0.5 }, { -0.8, 6.7, 0.4 }, { 0.45, 6.35, 0.46 }, { 1.5, 7.2, 0.62 } }
	for i, p in ipairs(sky) do
		k:Ball("Sign", "Star" .. i, p[1], p[2], -0.4, p[3], STAR, { glow = true })
		local q = sky[i + 1]
		if q then
			local dx, dy = q[1] - p[1], q[2] - p[2]
			k:Box("Sign", "Line" .. i, (p[1] + q[1]) / 2, (p[2] + q[2]) / 2, -0.4, math.sqrt(dx * dx + dy * dy) - 0.5, 0.09, 0.09, C.Ice, { rz = math.deg(math.atan2(dy, dx)), glow = true })
		end
	end

	-- a globe of the sky
	k:Disc(nil, "GlobeFoot", 1.36, 0.84, 1.3, 0.66, 0.2, GOLD)
	k:Box(nil, "GlobePost", 1.36, 1.08, 1.3, 0.14, 0.4, 0.14, GOLD)
	k:Group("Globe", nil, 1.36, 1.62, 1.3)
	k:Ball("Globe", "Sky", 1.36, 1.62, 1.3, 0.84, NIGHT)
	k:Disc("Globe", "Hoop", 1.36, 1.62, 1.3, 1.06, 0.1, GOLD, { rz = 20 })
	k:Mirror(function(s) k:Ball("Globe", "Dot", 1.36 + s * 0.24, 1.86, 1.3 - s * 0.24, 0.16, STAR, { glow = true }) end)
	k:Muzzle(0, 4.5, -2.4)
end
