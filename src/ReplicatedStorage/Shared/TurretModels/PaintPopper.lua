-- Paint Popper (Rare): a chameleon on a branch over three pots of paint, its big eyes looking two ways at once. Its skin (every
-- part named Skin, and the lighter Band) is the colour it spits: red as built.
-- Groups: Head (turns) > Body (about the branch) > Face (about its neck) > EyeL, EyeR (about their middles), Cheeks; Tail (about
--   its root).
return function(k)
	local C = k.C
	local SKIN, BAND = Color3.fromHex("f0402f"), Color3.fromHex("ff9a8c")
	local PAINT = { Color3.fromHex("f0402f"), Color3.fromHex("2f86f0"), Color3.fromHex("ffcf2e") }

	-- a table for the pots
	k:Slab(nil, "Base", 0, 0.32, 0, 3.7, 0.64, 3.6, C.PaleWood)
	k:Trim(0.3, 3.7, 3.6)
	for i = 1, 3 do
		local x = (i - 2) * 1.12
		k:Disc(nil, "Pot", x, 1.02, -1.05, 1, 0.76, C.White)
		k:Disc(nil, "Paint", x, 1.42, -1.05, 0.82, 0.1, PAINT[i])
		k:Box(nil, "Drip", x + 0.18, 1.14, -1.54, 0.26, 0.6, 0.1, PAINT[i])
	end
	-- the branch
	k:Box(nil, "Trunk", 0, 1.4, 1, 0.75, 1.7, 0.75, C.DarkWood[1])
	k:Box(nil, "Branch", 0, 2.2, 0.75, 3.3, 0.5, 0.56, C.Wood[1])
	k:Box(nil, "Twig", -1.65, 2.55, 0.75, 0.3, 0.75, 0.3, C.Wood[1], { rz = 25 })
	k:Box(nil, "Leaf", -1.95, 3, 0.75, 0.75, 0.18, 0.55, Color3.fromHex("58b84a"), { rz = 25 })

	k:Group("Head", nil, 0, 2.4, 0.5)
	k:Group("Body", "Head", 0, 2.5, 0.5)
	k:Mirror(function(s) -- it holds on with two fists
		k:Box("Body", "Skin", s * 0.72, 2.45, 0.3, 0.5, 0.8, 0.5, SKIN)
		k:Box("Body", "Band", s * 0.72, 2.12, 0.38, 0.6, 0.42, 0.72, BAND)
	end)
	k:Box("Body", "Skin", 0, 3.2, 0.55, 1.5, 1.35, 1.7, SKIN)
	k:Box("Body", "Belly", 0, 2.85, -0.32, 1, 0.6, 0.14, C.Cream[1])
	k:Box("Body", "Band", 0, 3.25, 0.75, 1.62, 1.1, 0.36, BAND)
	for i = 0, 2 do k:Box("Body", "Band", 0, 3.95 - i * 0.12, 0.2 + i * 0.5, 0.34, 0.4, 0.34, BAND, { rx = 45 }) end

	for i = 0, 1 do k:Box("Body", "Band", 0, 3.58 - i * 0.52, 1.38, 0.36, 0.36, 0.3, BAND, { rz = 45 }) end -- (and on down its back)
	k:Mirror(function(s) k:Box("Body", "Band", s * 0.5, 3.32, 1.4, 0.26, 0.62, 0.08, BAND, { rz = s * 12 }) end)

	-- the face: a wide mouth, a crest that leans back
	k:Group("Face", "Body", 0, 3.55, -0.1)
	k:Box("Face", "Skin", 0, 3.95, -0.6, 1.7, 1.2, 1.35, SKIN)
	k:Box("Face", "Skin", 0, 3.7, -1.35, 1.35, 0.7, 0.45, SKIN)
	k:Box("Face", "Lip", 0, 3.55, -1.6, 1.4, 0.14, 0.06, C.Ink)
	k:Box("Face", "Skin", 0, 4.75, -0.25, 0.7, 1, 0.9, SKIN, { rx = -30 })
	k:Box("Face", "Band", 0, 5.05, -0.02, 0.36, 0.8, 0.8, BAND, { rx = -30 })
	k:Group("Cheeks", "Face", 0, 3.6, -1.1)
	k:Mirror(function(s) k:Box("Cheeks", "Band", s * 0.75, 3.6, -1.12, 0.5, 0.6, 0.6, BAND) end)
	-- the eyes: turrets of their own
	for _, e in ipairs({ { "EyeL", -1 }, { "EyeR", 1 } }) do
		local g, s = e[1], e[2]
		k:Group(g, "Face", s * 0.98, 4.35, -0.75)
		k:Ball(g, "Skin", s * 0.98, 4.35, -0.75, 1.15, SKIN)
		k:Disc(g, "White", s * 0.98, 4.35, -1.22, 0.78, 0.26, C.White, { axis = "Z" })
		k:Disc(g, "Pupil", s * 0.98, 4.35, -1.36, 0.36, 0.1, C.Ink, { axis = "Z" })
	end

	-- the tail, a curl beside it
	k:Group("Tail", "Body", 0.55, 3.1, 1.1)
	local curl = { { 1, 2.95, 1.1, 0.5, 0 }, { 1.75, 3.15, 0.95, 0.46, 35 }, { 2.15, 3.75, 0.8, 0.42, 90 }, { 1.85, 4.25, 0.75, 0.38, 150 }, { 1.4, 4.05, 0.55, 0.34, 240 } }
	for i, p in ipairs(curl) do k:Box("Tail", i % 2 == 0 and "Band" or "Skin", p[1], p[2], 1.1, p[3], p[4], p[4], i % 2 == 0 and BAND or SKIN, { rz = p[5] }) end
	k:Muzzle(0, 3.6, -1.7)
end
