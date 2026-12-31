-- Land Whale (Cosmic): a whale in a captain's cap, bent double in a stone tub with a gold rim: its face looks out in front, its tail
-- sticks out beside it.
-- Groups: Head (turns) > Up (the front of it: it dives and comes up again) > FlipL, FlipR (on the rim), Cap, Spout; Fluke (the tail, about where
--   it comes out of the water) > Fin (the two lobes). Foam (the water, up and down).
return function(k)
	local C = k.C
	local BLUE, BACK = Color3.fromHex("3f74bd"), Color3.fromHex("5b93d8")
	local BELLY, GROOVE = Color3.fromHex("f6ecd8"), Color3.fromHex("d3c4a6")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local NAVY, WATER, FOAM = Color3.fromHex("24365e"), Color3.fromHex("4db4e6"), Color3.fromHex("d8f3ff")

	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, C.Stone)
	k:Trim(0.36, 3.7, 3.7)
	k:Disc(nil, "Tub", 0, 1.2, 0, 3.4, 1, C.Cut)
	k:Disc(nil, "TubBand", 0, 1.02, 0, 3.54, 0.26, GOLD)
	k:Disc(nil, "TubRim", 0, 1.76, 0, 3.72, 0.24, GOLD)
	k:Group("Foam", nil, 0, 1.86, 0)
	k:Disc("Foam", "Water", 0, 1.83, 0, 3.3, 0.16, WATER)

	k:Group("Head", nil, 0, 1.8, 0)
	-- the front of it, standing up in the water
	k:Group("Up", "Head", -0.32, 1.8, -0.15)
	k:Box("Up", "Body", -0.32, 2.9, -0.1, 2.5, 2.5, 1.9, BLUE)
	k:Box("Up", "Back", -0.32, 4.28, -0.08, 2.06, 0.34, 1.56, BACK)
	k:Box("Up", "Belly", -0.32, 2.35, -1.12, 2.1, 1.44, 0.3, BELLY)
	for i = -1, 1 do k:Box("Up", "Groove", -0.32 + i * 0.6, 2.2, -1.28, 0.13, 1.1, 0.06, GROOVE) end
	k:Box("Up", "Lips", -0.32, 3.16, -1.14, 1.7, 0.17, 0.26, NAVY)
	k:Mirror(function(s)
		k:Box("Up", "Lips", -0.32 + s * 1.02, 3.32, -1.12, 0.5, 0.17, 0.24, NAVY, { rz = s * 42 })
		k:Ball("Up", "EyeBall", -0.32 + s * 0.86, 3.72, -0.9, 0.7, C.White)
		k:Ball("Up", "Pupil", -0.32 + s * 0.82, 3.7, -1.12, 0.36, C.Ink)
		k:Disc("Up", "Cheek", -0.32 + s * 0.98, 2.98, -1.08, 0.36, 0.12, C.Pink, { axis = "Z" })
		local g = s > 0 and "FlipR" or "FlipL"
		k:Group(g, "Up", -0.32 + s * 1.2, 2.5, -0.5)
		k:Box(g, "Flipper", -0.32 + s * 1.62, 2.12, -0.72, 1.25, 0.24, 0.66, BACK, { rz = s * -32 })
	end)
	-- the cap, a little to one side
	k:Group("Cap", "Up", -0.32, 4.4, -0.2)
	k:Tilt(-0.32, 4.4, -0.3, 0, 0, 9)
	k:Box("Cap", "CapBand", -0.32, 4.56, -0.38, 1.3, 0.3, 1.2, NAVY)
	k:Box("Cap", "CapTop", -0.32, 4.88, -0.36, 1.62, 0.44, 1.46, C.White)
	k:Box("Cap", "CapPeak", -0.32, 4.47, -1.12, 1.2, 0.14, 0.5, C.Ink, { rx = 8 })
	k:Box("Cap", "CapBadge", -0.32, 4.72, -1.06, 0.36, 0.42, 0.24, GOLD)
	k:Tilt()
	-- what it blows
	k:Group("Spout", "Up", -0.32, 4.4, 0.55)
	k:Box("Spout", "Jet", -0.32, 4.92, 0.55, 0.3, 1.1, 0.3, WATER)
	k:Mirror(function(s) k:Box("Spout", "Drops", -0.32 + s * 0.42, 5.42, 0.55, 0.72, 0.26, 0.34, FOAM, { rz = s * -24 }) end)
	-- the tail
	k:Group("Fluke", "Head", 1.05, 1.8, 0.75)
	k:Tilt(1.05, 1.8, 0.75, 6, 0, -16)
	k:Box("Fluke", "Tail", 1.05, 2.5, 0.75, 1.05, 1.5, 0.9, BLUE)
	k:Box("Fluke", "Tail", 1.05, 3.6, 0.75, 0.66, 0.9, 0.62, BLUE)
	k:Group("Fin", "Fluke", 1.05, 3.95, 0.75)
	k:Mirror(function(s)
		k:Box("Fin", "Lobe", 1.05 + s * 0.68, 4.3, 0.75, 1.5, 0.62, 0.36, BACK, { rz = s * 24 })
		k:Box("Fin", "LobeTip", 1.05 + s * 1.42, 4.76, 0.75, 0.66, 0.46, 0.3, BLUE, { rz = s * 40 })
	end)
	k:Tilt()
	k:Muzzle(-0.32, 3.2, -1.3)
end
