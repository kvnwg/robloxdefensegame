-- The Junk Cannon (Epic): a fat iron cannon with a gold trumpet for a mouth and two odd plates for eyes, and your overfull bag tied on
-- its back: a boot, a pan and an alarm clock stick out of it.
-- Groups: Head (turns) > Barrel (tips to the aim, kicks back) > EyeL, EyeR (the pupils look about); Bag (squeezes) > Pile (hops).
return function(k)
	local C = k.C
	local LEATHER, LEATHER2, LEATHER3 = Color3.fromHex("a8683a"), Color3.fromHex("8c5330"), Color3.fromHex("c98a52")
	local BRASS, BRASS2, BRASS3 = Color3.fromHex("f0bd4a"), Color3.fromHex("d99b2e"), Color3.fromHex("ffd97a")
	local THROAT = Color3.fromHex("5b2626")

	k:Slab(nil, "Foot", 0, 0.42, 0, 3.7, 0.84, 3.7, C.Wood)
	k:Trim(0.36, 3.7, 3.7)

	k:Group("Head", nil, 0, 1, 0.1)
	k:Box("Head", "Axle", 0, 1.75, 0.35, 3.3, 0.5, 0.5, C.DarkWood)
	k:Mirror(function(s)
		k:Disc("Head", "Wheel", s * 1.62, 1.78, 0.35, 1.95, 0.42, C.Red, { axis = "X" })
		k:Disc("Head", "Hub", s * 1.7, 1.78, 0.35, 0.85, 0.42, BRASS, { axis = "X" })
		k:Box("Head", "Cheek", s * 1.12, 2.2, 0.25, 0.4, 1.5, 2.1, C.DarkWood)
	end)

	k:Group("Barrel", "Head", 0, 2.75, 0.3)
	k:Disc("Barrel", "Tube", 0, 2.85, 0.15, 1.95, 2.5, C.Iron, { axis = "Z" })
	k:Disc("Barrel", "Hoop", 0, 2.85, 0.75, 2.15, 0.34, BRASS2, { axis = "Z" })
	k:Disc("Barrel", "Hoop", 0, 2.85, -0.6, 2.15, 0.3, BRASS2, { axis = "Z" })
	k:Disc("Barrel", "Horn", 0, 2.85, -1.15, 2.3, 0.4, BRASS2, { axis = "Z" })
	k:Disc("Barrel", "Horn", 0, 2.85, -1.5, 2.8, 0.36, BRASS, { axis = "Z" })
	k:Disc("Barrel", "Horn", 0, 2.85, -1.82, 3.4, 0.32, BRASS3, { axis = "Z" })
	k:Disc("Barrel", "Throat", 0, 2.85, -2, 2.75, 0.06, THROAT, { axis = "Z" })
	k:Disc("Barrel", "Throat", 0, 2.85, -2.03, 1.9, 0.06, C.Ink, { axis = "Z" })
	-- two plates that don't match
	k:Disc("Barrel", "Plate", -0.78, 4.6, -1.3, 1.5, 0.26, C.White, { axis = "Z" })
	k:Disc("Barrel", "Plate", 0.82, 4.45, -1.3, 1.12, 0.26, C.Cream, { axis = "Z" })
	k:Group("EyeL", "Barrel", -0.78, 4.6, -1.3)
	k:Disc("EyeL", "Pupil", -0.66, 4.52, -1.45, 0.68, 0.1, C.Ink, { axis = "Z" })
	k:Group("EyeR", "Barrel", 0.82, 4.45, -1.3)
	k:Disc("EyeR", "Pupil", 0.74, 4.4, -1.45, 0.52, 0.1, C.Ink, { axis = "Z" })
	k:Box("Barrel", "Brow", -0.78, 5.38, -1.35, 1.35, 0.26, 0.36, C.DarkIron, { rz = -14 })
	k:Box("Barrel", "Brow", 0.86, 5.1, -1.35, 1.05, 0.24, 0.36, C.DarkIron, { rz = 8 })

	-- a sack that hangs over on both sides, open at the top, its cuff folded down
	k:Group("Bag", "Head", 0, 3.6, 0.9)
	k:Box("Bag", "Bag", 0, 4.05, 0.85, 3.5, 0.95, 2, LEATHER2)
	k:Box("Bag", "Bag", 0, 4.35, 0.8, 3.05, 1.6, 2.35, LEATHER)
	k:Box("Bag", "Neck", 0, 5.2, 0.8, 2.3, 0.7, 1.7, LEATHER2)
	k:Box("Bag", "Rope", 0, 5.12, 0.8, 2.5, 0.24, 1.9, BRASS)
	k:Box("Bag", "Cuff", 0, 5.62, 0.8, 2.75, 0.42, 2.1, LEATHER3)
	k:Box("Bag", "Cuff", 0, 5.66, 0.8, 2.2, 0.42, 2.4, LEATHER3)
	k:Mirror(function(s) k:Box("Bag", "Patch", s * 1.56, 4.55, 0.75, 0.1, 0.8, 0.9, s > 0 and C.Sky or C.Red, { rx = s * 12 }) end)

	k:Group("Pile", "Bag", 0, 5.6, 0.8)
	k:Box("Pile", "Boot", -0.7, 6.3, 0.5, 0.66, 1.2, 0.72, C.Red, { rz = 14 })
	k:Box("Pile", "BootToe", -1.32, 6.78, 0.48, 1, 0.56, 0.7, C.Red, { rz = 14 })
	k:Box("Pile", "BootSole", -1.24, 7.12, 0.48, 1.45, 0.2, 0.8, C.Ink, { rz = 14 })
	k:Disc("Pile", "Pan", 0.15, 6.5, 1.35, 1.7, 0.26, C.DarkIron, { axis = "Z" })
	k:Disc("Pile", "PanInside", 0.15, 6.5, 1.2, 1.3, 0.1, C.Iron, { axis = "Z" })
	k:Box("Pile", "PanGrip", 1.12, 7.5, 1.35, 0.3, 1.1, 0.26, C.PaleWood, { rz = -44 })
	k:Disc("Pile", "Clock", 0.72, 6.15, 0.3, 1.2, 0.45, C.Blue, { axis = "Z" })
	k:Disc("Pile", "Dial", 0.72, 6.15, 0.05, 0.9, 0.08, C.White, { axis = "Z" })
	k:Box("Pile", "Hand", 0.8, 6.26, 0, 0.12, 0.44, 0.06, C.Ink, { rz = -25 })
	k:Ball("Pile", "Bell", 0.38, 6.78, 0.3, 0.42, BRASS)
	k:Ball("Pile", "Bell", 1.06, 6.78, 0.3, 0.42, BRASS)
	k:Muzzle(0, 2.85, -2.1)
end
