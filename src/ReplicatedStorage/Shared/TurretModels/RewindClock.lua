-- Rewind Clock (Celestial): a grandfather clock of dark red wood with a face: two eyes on the dial, a gold nose the hands turn about, a
-- pendulum behind the open door, a cuckoo under the roof, and at the back the key that winds it.
-- Groups: Head (rocks and hops) > HandM, HandH (about the nose), Bob (the pendulum), Cuckoo (comes out), DoorL, DoorR (its doors),
--   Pupils, Brows, Key, CogA, CogB (turn).
return function(k)
	local C = k.C
	local WOOD, DEEP = Color3.fromHex("a34a2c"), Color3.fromHex("6e2a1c")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local DIAL, TEAL, INK = { Color3.fromHex("fff6df"), Color3.fromHex("f7ebcd") }, Color3.fromHex("1d5a63"), Color3.fromHex("1c2340")

	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, DEEP)
	k:Trim(0.36, 3.7, 3.7)
	k:Group("Head", nil, 0, 0.72, 0.2)
	-- the case
	k:Box("Head", "Plinth", 0, 1.2, 0.2, 2.9, 0.96, 2.3, WOOD)
	k:Box("Head", "Trunk", 0, 2.75, 0.45, 2.3, 2.2, 1.5, DEEP)
	k:Box("Head", "Velvet", 0, 2.75, -0.32, 1.6, 2.1, 0.1, TEAL)
	k:Mirror(function(s) k:Box("Head", "Post", s * 1.05, 2.75, -0.35, 0.42, 2.28, 0.5, WOOD) end)
	k:Box("Head", "Shelf", 0, 3.95, 0.2, 3.2, 0.3, 2.3, GOLD)
	-- the pendulum
	k:Group("Bob", "Head", 0, 3.8, -0.52)
	k:Box("Bob", "Rod", 0, 3.1, -0.52, 0.16, 1.4, 0.12, GOLD)
	k:Disc("Bob", "BobDisc", 0, 2.4, -0.56, 0.95, 0.2, GOLD, { axis = "Z" })
	-- the face
	k:Box("Head", "Hood", 0, 5.4, 0.25, 3.1, 2.7, 1.9, WOOD)
	k:Disc("Head", "Rim", 0, 5.4, -0.78, 2.86, 0.24, GOLD, { axis = "Z" })
	k:Disc("Head", "Dial", 0, 5.4, -0.9, 2.5, 0.12, DIAL, { axis = "Z" })
	for i = 0, 3 do
		local a = i * math.pi / 2
		k:Box("Head", "Hour", math.sin(a) * 1.04, 5.4 + math.cos(a) * 1.04, -0.98, i % 2 == 0 and 0.18 or 0.34, i % 2 == 0 and 0.34 or 0.18, 0.08, INK)
	end
	k:Mirror(function(s) k:Ball("Head", "EyeBall", s * 0.45, 5.78, -0.92, 0.66, C.White) end)
	k:Group("Pupils", "Head", 0, 5.78, -1.2)
	k:Mirror(function(s) k:Box("Pupils", "Pupil", s * 0.4, 5.76, -1.22, 0.22, 0.28, 0.12, C.Ink) end)
	k:Group("Brows", "Head", 0, 6.2, -1.1)
	k:Mirror(function(s) k:Box("Brows", "Brow", s * 0.46, 6.2, -1.12, 0.62, 0.16, 0.18, DEEP, { rz = s * 8 }) end)
	k:Group("HandH", "Head", 0, 5.4, -1.02)
	k:Box("HandH", "Hand", 0, 5.72, -1.04, 0.22, 0.7, 0.1, INK)
	k:Group("HandM", "Head", 0, 5.4, -1.1)
	k:Box("HandM", "Hand", 0, 5.86, -1.12, 0.16, 1, 0.1, INK)
	k:Ball("Head", "Nose", 0, 5.4, -1.14, 0.44, GOLD)
	-- the roof, and who lives under it
	k:Box("Head", "Cornice", 0, 6.88, 0.25, 3.5, 0.3, 2.3, GOLD)
	k:Mirror(function(s) k:Box("Head", "Roof", s * 0.92, 7.62, 0.3, 2.2, 0.34, 2.46, DEEP, { rz = s * -33 }) end)
	k:Box("Head", "Loft", 0, 7.4, 0.4, 1.3, 0.9, 1.7, TEAL)
	k:Group("DoorL", "Head", -0.5, 7.4, -0.5)
	k:Box("DoorL", "Door", -0.26, 7.4, -0.52, 0.5, 0.8, 0.12, WOOD)
	k:Group("DoorR", "Head", 0.5, 7.4, -0.5)
	k:Box("DoorR", "Door", 0.26, 7.4, -0.52, 0.5, 0.8, 0.12, WOOD)
	k:Group("Cuckoo", "Head", 0, 7.4, 0.3)
	k:Box("Cuckoo", "Bird", 0, 7.36, 0.2, 0.62, 0.62, 0.8, Color3.fromHex("ffd23f"))
	k:Box("Cuckoo", "Beak", 0, 7.34, -0.3, 0.26, 0.2, 0.3, C.Orange or Color3.fromHex("ff8a2b"))
	k:Mirror(function(s) k:Box("Cuckoo", "BirdEye", s * 0.3, 7.52, -0.02, 0.08, 0.2, 0.2, C.Ink) end)
	-- at the back it is open: two cogs, and the key
	k:Box("Head", "Works", 0, 5.4, 1.2, 2.5, 2.1, 0.12, TEAL)
	for i, c in ipairs({ { "CogA", -0.42, 5.62, 1.05 }, { "CogB", 0.62, 4.92, 0.72 } }) do
		k:Group(c[1], "Head", c[2], c[3], 1.4)
		k:Disc(c[1], "Cog", c[2], c[3], 1.36, c[4] * 1.2, 0.2, GOLD, { axis = "Z" })
		for n = 0, 2 do k:Box(c[1], "Teeth", c[2], c[3], 1.34, c[4] * 1.55, 0.24, 0.13 + n * 0.02, GOLD, { rz = n * 60 + i * 15 }) end
	end
	k:Group("Key", "Head", 0, 2.9, 1.3)
	k:Disc("Key", "KeyRod", 0, 2.9, 1.4, 0.3, 0.6, GOLD, { axis = "Z" })
	k:Mirror(function(s) k:Disc("Key", "KeyWing", s * 0.5, 2.9, 1.78, 0.95, 0.24, GOLD, { axis = "Z" }) end)
	k:Muzzle(0, 5.4, -1.2)
end
