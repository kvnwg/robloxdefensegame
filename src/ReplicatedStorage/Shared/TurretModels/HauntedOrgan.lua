-- Haunted Organ (Divine): an organ with a grin: seven ivory keys for teeth, two stops for eyes, seven brass pipes for a head of hair,
-- and behind the pipes a red bellows that never stops breathing. A pair of white gloves plays it. Nobody is in them.
-- (Tube1 to Tube7 = the brass of the pipes: a show lights them.)
-- Groups: Head (the whole organ) > Key1 to Key7 (they tip down about their back edge), Pipe1 to Pipe7 (each about its foot, its Y runs up:
--   it can be stretched), Pupils, Bellows (its Y runs up), Wheel (behind, about Z), GloveL, GloveR.
return function(k)
	local C = k.C
	local WOOD = { Color3.fromHex("5d2338"), Color3.fromHex("6b2a42") }
	local DARK, BRASS = Color3.fromHex("371322"), { Color3.fromHex("f2c14e"), Color3.fromHex("ffd873") }
	local IVORY = { Color3.fromHex("fff8e6"), Color3.fromHex("f7ecd2") }

	local GLOVE = { Color3.fromHex("8fe9ff"), Color3.fromHex("b4f3ff") }

	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, Color3.fromHex("4b4353"), { cap = Color3.fromHex("8f8499") })
	k:Trim(0.36, 3.7, 3.7)

	k:Group("Head", nil, 0, 0.72, 0)
	k:Box("Head", "Case", 0, 2.36, 0.55, 3.3, 3.3, 2.2, WOOD)
	k:Mirror(function(s) k:Box("Head", "Cheek", s * 1.7, 2.3, -0.5, 0.36, 3.1, 2.1, WOOD) end)
	k:Box("Head", "Cornice", 0, 4.12, 0.4, 3.75, 0.28, 2.7, BRASS)
	-- the grin
	k:Box("Head", "Throat", 0, 2.35, -0.5, 3, 1.5, 0.3, C.Ink)
	k:Box("Head", "Lip", 0, 1.35, -1.08, 3.62, 1, 1.4, WOOD)
	k:Box("Head", "Lip", 0, 3.02, -0.86, 3.3, 0.3, 0.62, BRASS)
	for i = 1, 7 do
		local x, g = (i - 4) * 0.43, "Key" .. i
		k:Group(g, "Head", x, 2.05, -0.55)
		k:Box(g, "Tooth", x, 2.12, -1.16, 0.37, 0.56, 1.24, IVORY)
	end
	-- it looks
	k:Mirror(function(s) k:Disc("Head", "Eye", s * 0.84, 3.6, -0.6, 0.76, 0.16, Color3.fromHex("d4ff6b"), { axis = "Z", glow = true }) end)
	k:Group("Pupils", "Head", 0, 3.6, -0.7)
	k:Mirror(function(s) k:Disc("Pupils", "Pupil", s * 0.84, 3.6, -0.72, 0.32, 0.1, C.Ink, { axis = "Z" }) end)
	-- the pipes
	for i = 1, 7 do
		local n = math.abs(i - 4)
		local x, h, g = (i - 4) * 0.5, 4.1 - n * 0.72, "Pipe" .. i
		local z = 0.3 - n * n * 0.05
		k:Group(g, "Head", x, 4.2, z)
		k:Disc(g, "Tube" .. i, x, 4.2 + h / 2, z, 0.47, h, BRASS, { axis = "Y" })
		k:Box(g, "PipeMouth", x, 4.95, z - 0.2, 0.27, 0.5, 0.12, C.Ink)
	end
	k:Box("Head", "Rail", 0, 5.52, -0.02, 3.5, 0.2, 0.3, WOOD)
	-- it breathes
	k:Group("Bellows", "Head", 0, 4.26, 1.05)
	k:Box("Bellows", "Leather", 0, 4.86, 1.05, 2.5, 1.2, 0.86, C.Red)
	k:Box("Bellows", "BellowsTop", 0, 5.52, 1.05, 2.8, 0.22, 1.06, BRASS)
	-- who stands behind it sees what works them: a brass wheel, turned by nobody either
	k:Box("Head", "Panel", 0, 2.45, 1.68, 2.7, 2.7, 0.14, Color3.fromHex("8a3a52"))
	k:Group("Wheel", "Head", 0, 2.45, 1.86)
	k:Disc("Wheel", "Rim", 0, 2.45, 1.82, 2.3, 0.2, BRASS, { axis = "Z" })
	k:Disc("Wheel", "RimIn", 0, 2.45, 1.87, 1.8, 0.2, DARK, { axis = "Z" })
	for i = 0, 1 do k:Box("Wheel", "Spoke", 0, 2.45, 1.94, 2, 0.2, 0.16 - i * 0.03, BRASS, { rz = 45 + i * 90 }) end
	k:Disc("Wheel", "Crank", 0.62, 3.07, 2.06, 0.34, 0.36, C.Red, { axis = "Z" })
	-- nobody plays it
	for _, h in ipairs({ { "GloveL", -1 }, { "GloveR", 1 } }) do
		local x = h[2] * 0.86
		k:Group(h[1], "Head", x, 2.86, -1.35)
		k:Box(h[1], "Glove", x, 2.98, -1.3, 0.74, 0.34, 0.6, GLOVE, { rx = 12 })
		k:Box(h[1], "Fingers", x, 2.76, -1.78, 0.68, 0.26, 0.56, GLOVE, { rx = 48 })
	end
	k:Muzzle(0, 6.4, 0.2)
end
