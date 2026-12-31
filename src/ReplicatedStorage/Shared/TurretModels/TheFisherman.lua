-- The Fisherman (Rare): an old man in a yellow raincoat and a huge straw hat on the end of a jetty, with a long bent rod, a red and
-- white float, and a bucket with the last catch still kicking in it.
-- Groups: Head (he turns, on his crate) > Body (leans) > Face (nods), Arms (both hands on the rod) > Rod > Rod2 > Rod3 (bends) > Hook (the
--   float hangs from the tip; the show hides it while the line is out), Reel (turns); Catch (the legs in the bucket).
return function(k)
	local C = k.C
	local COAT, COAT2 = Color3.fromHex("ffd034"), Color3.fromHex("f0b21c")
	local STRAW = Color3.fromHex("f0d58a")
	local BEARD, BAND = Color3.fromHex("f7f3ea"), Color3.fromHex("d9483b")
	local CANE, CANE2 = Color3.fromHex("9a5a2a"), Color3.fromHex("7a4420")

	-- the jetty: planks on two beams, a post with a rope, a crate to sit on
	k:Slab(nil, "Beams", 0, 0.32, 0, 3.7, 0.64, 3.7, C.DarkWood)
	k:Trim(0.28, 3.7, 3.7)
	for i = 0, 3 do k:Box(nil, "Plank", (i - 1.5) * 0.94, 0.78, -0.05, 0.86, 0.28, 3.9 - i % 2 * 0.18, C.PaleWood) end
	k:Box(nil, "Post", -1.6, 1.35, 1.5, 0.5, 1.4, 0.5, C.DarkWood)
	k:Box(nil, "PostRope", -1.6, 1.5, 1.5, 0.62, 0.34, 0.62, C.Cream)

	-- the bucket, and what he caught last
	k:Disc(nil, "Bucket", 1.35, 1.35, 1.2, 1.15, 0.95, C.Sky)
	k:Disc(nil, "BucketRim", 1.35, 1.84, 1.2, 1.3, 0.16, C.Steel)
	k:Group("Catch", nil, 1.35, 1.7, 1.2)
	k:Mirror(function(s)
		k:Box("Catch", "Shin", 1.35 + s * 0.22, 2.2, 1.2, 0.26, 0.8, 0.28, Color3.fromHex("6fae3c"), { rz = s * -12 })
		k:Box("Catch", "Boot", 1.35 + s * 0.32, 2.66, 1.1, 0.34, 0.26, 0.56, C.DarkWood, { rz = s * -12 })
	end)

	k:Group("Head", nil, 0, 0.92, 0.35)
	k:Slab("Head", "Crate", 0, 1.35, 0.55, 1.5, 0.86, 1.3, C.Wood)
	k:Group("Body", "Head", 0, 1.8, 0.5)
	-- legs over the edge in green wellies
	k:Mirror(function(s)
		k:Box("Head", "Thigh", s * 0.42, 1.95, -0.2, 0.6, 0.5, 0.9, C.DarkBlue)
		k:Box("Head", "Welly", s * 0.42, 1.45, -0.62, 0.56, 1, 0.5, C.Green)
		k:Box("Head", "Toe", s * 0.42, 1.08, -0.9, 0.6, 0.34, 0.6, C.Green)
	end)
	k:Box("Body", "Skirt", 0, 2.05, 0.45, 1.75, 0.6, 1.4, COAT2)
	k:Box("Body", "Coat", 0, 2.9, 0.45, 1.6, 1.4, 1.2, COAT)
	k:Box("Body", "Flap", 0, 2.85, -0.17, 0.22, 1.4, 0.1, COAT2)
	for i = 0, 1 do k:Box("Body", "Button", 0.24, 2.6 + i * 0.55, -0.18, 0.16, 0.16, 0.1, C.DarkWood) end
	k:Box("Body", "Collar", 0, 3.68, 0.35, 1.3, 0.26, 1.2, COAT2)

	k:Group("Face", "Body", 0, 3.75, 0.4)
	k:Box("Face", "Skull", 0, 4.3, 0.3, 1.15, 1.05, 1.05, C.Skin)
	k:Box("Face", "Beard", 0, 3.88, -0.12, 1.25, 0.75, 0.62, BEARD)
	k:Box("Face", "BeardTip", 0, 3.42, -0.22, 0.8, 0.4, 0.42, BEARD)
	k:Box("Face", "Nose", 0, 4.32, -0.38, 0.34, 0.36, 0.4, Color3.fromHex("e58f6e"))
	k:Mirror(function(s)
		k:Box("Face", "Eye", s * 0.3, 4.5, -0.25, 0.2, 0.26, 0.06, C.Ink)
		k:Box("Face", "Brow", s * 0.32, 4.7, -0.28, 0.42, 0.14, 0.14, BEARD, { rz = s * -8 })
	end)
	k:Disc("Face", "Brim", 0, 5, 0.35, 2.5, 0.2, STRAW)
	k:Disc("Face", "HatBand", 0, 5.2, 0.35, 1.42, 0.24, BAND)
	k:Disc("Face", "Crown", 0, 5.5, 0.35, 1.3, 0.5, STRAW)

	-- the rod: three pieces, each bending a little more
	k:Group("Arms", "Body", 0, 3.3, 0.35)
	k:Box("Arms", "Sleeve", 1, 2.98, -0.25, 0.52, 0.54, 1.35, COAT2, { rx = 12, ry = 0 })
	k:Box("Arms", "Sleeve", -0.5, 2.92, -0.45, 0.52, 0.54, 1.5, COAT2, { rx = 10, ry = -58 })
	k:Box("Arms", "Hand", 1.05, 2.95, -1, 0.42, 0.42, 0.42, C.Skin)
	k:Box("Arms", "Hand", 0.45, 2.72, -0.88, 0.42, 0.42, 0.42, C.Skin)
	k:Group("Rod", "Arms", 1.05, 2.95, -1)
	k:Box("Rod", "Butt", 1.05, 2.6, -0.76, 0.3, 1, 0.3, C.DarkWood, { rx = -35 })
	k:Box("Rod", "Cane", 1.05, 3.9, -1.65, 0.25, 2.3, 0.25, CANE, { rx = -35 })
	k:Group("Reel", "Rod", 1.32, 3.1, -1.12)
	k:Disc("Reel", "Drum", 1.36, 3.1, -1.12, 0.66, 0.36, C.Red, { axis = "X" })
	k:Box("Reel", "Crank", 1.6, 3.3, -1.12, 0.14, 0.5, 0.14, C.Steel)
	k:Group("Rod2", "Rod", 1.05, 4.8, -2.3)
	k:Box("Rod2", "Ring", 1.05, 4.82, -2.32, 0.34, 0.22, 0.34, C.Steel, { rx = -40 })
	k:Box("Rod2", "Cane", 1.05, 5.5, -3.05, 0.2, 2.1, 0.2, CANE2, { rx = -47 })
	k:Group("Rod3", "Rod2", 1.05, 6.18, -3.78)
	k:Box("Rod3", "Ring", 1.05, 6.18, -3.8, 0.28, 0.2, 0.28, C.Steel, { rx = -55 })
	k:Box("Rod3", "Cane", 1.05, 6.55, -4.58, 0.15, 1.8, 0.15, CANE, { rx = -65 })
	-- the float
	k:Group("Hook", "Rod3", 1.05, 6.92, -5.38)
	k:Box("Hook", "Line", 1.05, 6, -5.38, 0.08, 1.8, 0.08, C.White)
	k:Ball("Hook", "Float", 1.05, 4.95, -5.38, 0.72, C.Red)
	k:Disc("Hook", "FloatTop", 1.05, 5.22, -5.38, 0.52, 0.26, C.White)
	k:Box("Hook", "Barb", 1.05, 4.42, -5.38, 0.1, 0.5, 0.1, C.Steel)
	k:Box("Hook", "Barb", 1.05, 4.2, -5.5, 0.1, 0.1, 0.34, C.Steel)
	k:Muzzle(1.05, 6.92, -5.38)
end
