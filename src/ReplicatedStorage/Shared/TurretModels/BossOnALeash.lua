-- Boss on a Leash (Infinite): a palace of a doghouse, and still far too small for who lives in it. Two eyes glow in its door until the boss
-- itself is there (the client puts the real one on the cushion on the roof: TurretFx.Pets). Its bowl, a bone, and the ring of the chain.
-- Groups: Head (the cushion, turns to the aim), Eyes, Bowl, House (the house itself: it is pulled along when the chain is out).
local hex = Color3.fromHex
local CREAM, SHADE, ROOF, ROOF2, GOLD = hex("fff0d2"), hex("e9cfa2"), hex("3f63d9"), hex("3451b8"), hex("f0b545")
local RED, INK, GRASS, BONE, FOOD = hex("d8344a"), hex("1c1726"), hex("5fae4c"), hex("fff8e6"), hex("8a5230")

return function(k)
	k:Slab(nil, "Foot", 0, 0.4, 0, 3.7, 0.8, 3.7, hex("3d3a63"), { cap = GRASS })
	k:Trim(0.34, 3.7, 3.7)

	k:Group("House", nil, 0, 0.8, 0.2)
	k:Box("House", "Walls", 0, 1.62, 0.25, 2.7, 1.64, 2.5, CREAM)
	k:Box("House", "Sill", 0, 0.95, 0.25, 2.9, 0.3, 2.7, SHADE)
	-- the door, a round arch, framed in gold
	k:Box("House", "Frame", 0, 1.5, -1.02, 1.72, 1.42, 0.2, GOLD)
	k:Disc("House", "Frame", 0, 2.12, -1.02, 1.72, 0.22, GOLD, { axis = "Z" })
	k:Box("House", "Door", 0, 1.46, -1.1, 1.36, 1.3, 0.14, INK)
	k:Disc("House", "Door", 0, 2.1, -1.1, 1.36, 0.15, INK, { axis = "Z" })
	-- the roof, stepped, and the gold edge the boss's cushion lies on
	k:Mirror(function(s)
		k:Box("House", "Roof", s * 1.05, 2.72, 0.22, 1.36, 0.36, 3.2, ROOF, { rz = s * -34 })
		k:Box("House", "Eave", s * 1.58, 2.3, 0.22, 0.42, 0.34, 3.36, ROOF2, { rz = s * -34 })
		k:Box("House", "Post", s * 1.3, 1.62, -1.02, 0.34, 1.7, 0.34, GOLD)
	end)
	k:Box("House", "Ridge", 0, 3.06, 0.22, 1.7, 0.5, 3.1, ROOF2)
	k:Box("House", "Ledge", 0, 3.4, 0.22, 2.3, 0.2, 2.7, GOLD)
	-- over the door, a bone; on the back, which is what you see from your wall, its paw in gold
	k:Box("House", "Bone", 0, 3.02, -1.44, 0.9, 0.24, 0.2, BONE)
	k:Mirror(function(s) k:Box("House", "Bone", s * 0.5, 3.02, -1.45, 0.28, 0.46, 0.22, BONE) end)
	k:Disc("House", "Paw", 0, 1.5, 1.56, 0.9, 0.14, GOLD, { axis = "Z" })
	for i = -1, 1 do k:Disc("House", "Paw", i * 0.44, 2.12 - 0.12 * math.abs(i), 1.56, 0.38, 0.14, GOLD, { axis = "Z" }) end

	k:Group("Eyes", "House", 0, 1.75, -1.2)
	k:Mirror(function(s) k:Box("Eyes", "Eye", s * 0.32, 1.8, -1.2, 0.34, 0.2, 0.1, hex("ff4a3d"), { rz = s * 14, glow = true, shadow = false }) end)

	k:Group("Head", nil, 0, 3.5, 0.22)
	k:Box("Head", "Cushion", 0, 3.68, 0.22, 2.04, 0.36, 2.4, RED)
	k:Round(4, 1.5, function(_, _, x, z) k:Box("Head", "Tassel", x * 0.94, 3.6, 0.22 + z * 1.08, 0.24, 0.3, 0.24, GOLD) end, 45)

	-- the ring the chain hangs on, its bowl
	k:Box(nil, "Bolt", -1.42, 1.02, -1.4, 0.5, 0.46, 0.5, hex("4d5564"))
	k:Disc(nil, "Ring", -1.42, 1.42, -1.4, 0.72, 0.22, GOLD, { axis = "Z" })
	k:Group("Bowl", nil, 1.28, 0.8, -1.42)
	k:Disc("Bowl", "Bowl", 1.28, 0.98, -1.42, 0.98, 0.36, RED)
	k:Disc("Bowl", "Food", 1.28, 1.16, -1.42, 0.76, 0.2, FOOD)
	k:Box("Bowl", "Food", 1.2, 1.32, -1.4, 0.34, 0.24, 0.34, hex("a8683c"), { ry = 30 })
	k:Muzzle(0, 4, -1)
end
