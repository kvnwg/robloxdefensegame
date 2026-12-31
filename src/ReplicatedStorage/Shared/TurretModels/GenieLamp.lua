-- Genie Lamp (Mythic): a golden oil lamp on a flying carpet, and out of its spout comes the genie: rose-red, a moustache like a
-- buffalo's horns, a turban with a jewel, gold on both wrists. He never stands still.
-- Groups: Head (lamp and genie turn together) > Lid; Tail (his smoke); Genie (bobs) > Face; ArmL, ArmR (about the shoulder; its
--   Fore about the elbow: ForeL, ForeR. At rest they are crossed on his chest).
return function(k)
	local C = k.C
	local ROSE, BLUSH = { Color3.fromHex("f0569c"), Color3.fromHex("f56aa9") }, Color3.fromHex("ff8dc0")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local TEAL, NIGHT = Color3.fromHex("1fa6a0"), Color3.fromHex("4a2270")
	local VEST = Color3.fromHex("7a35c8")

	k:Slab(nil, "Sandstone", 0, 0.36, 0, 3.7, 0.72, 3.7, Color3.fromHex("d9b27a"), { cap = Color3.fromHex("eecb93") })
	k:Trim(0.36, 3.7, 3.7)
	-- the carpet: its front end curls up, it would rather fly
	k:Box(nil, "CarpetHem", 0, 0.78, 0.1, 2.9, 0.12, 3, GOLD)
	k:Box(nil, "Carpet", 0, 0.84, 0.1, 2.5, 0.12, 2.7, TEAL)
	k:Box(nil, "Carpet", 0, 0.98, -1.6, 2.7, 0.14, 0.75, TEAL, { rx = 24 })
	k:Box(nil, "Tassels", 0, 1.17, -2, 2.7, 0.22, 0.16, GOLD, { rx = 24 })

	-- the lamp
	k:Group("Head", nil, 0, 0.9, 0.3)
	local z = 0.5
	k:Disc("Head", "LampFoot", 0, 1.02, z, 1.3, 0.26, GOLD)
	k:Disc("Head", "LampBelly", 0, 1.3, z, 2.1, 0.36, GOLD)
	k:Disc("Head", "LampBelly", 0, 1.66, z, 2.6, 0.44, GOLD)
	k:Disc("Head", "LampBand", 0, 1.66, z, 2.68, 0.16, VEST)
	k:Disc("Head", "LampBelly", 0, 2, z, 2, 0.36, GOLD)
	k:Box("Head", "Spout", 0, 1.78, z - 1.5, 0.74, 0.6, 1.1, GOLD, { rx = 28 })
	k:Box("Head", "Spout", 0, 2.32, z - 2, 0.6, 0.8, 0.5, GOLD, { rx = -16 })
	k:Box("Head", "LampHandle", 0, 2.3, z + 1.1, 0.34, 0.3, 1, GOLD, { rx = -24 })
	k:Box("Head", "LampHandle", 0, 1.82, z + 1.5, 0.34, 1.1, 0.3, GOLD)
	k:Group("Lid", "Head", 0, 2.16, z)
	k:Disc("Lid", "LampLid", 0, 2.24, z, 1.2, 0.26, GOLD)
	k:Box("Lid", "LampKnob", 0, 2.52, z, 0.36, 0.36, 0.36, C.Red, { ry = 45 })

	-- his smoke, out of the spout and round over the lamp
	k:Group("Tail", "Head", 0, 2.6, z - 2.05)
	k:Box("Tail", "Smoke", 0, 2.8, z - 2.02, 0.52, 0.5, 0.52, BLUSH, { ry = 20 })
	k:Box("Tail", "Smoke", 0.12, 3.16, z - 1.68, 0.98, 0.6, 0.9, ROSE, { ry = 35 })
	k:Box("Tail", "Smoke", -0.05, 3.56, z - 1.2, 1.45, 0.62, 1.2, BLUSH, { ry = 15 })

	-- the genie
	z = -0.35
	k:Zoom(1.12, 0, 2.9, z) -- (his numbers were written for a smaller lamp)
	k:Group("Genie", "Head", 0, 3.4, z)
	k:Box("Genie", "Sash", 0, 3.5, z, 1.5, 0.44, 1.12, GOLD)
	k:Box("Genie", "Chest", 0, 4.25, z, 2.5, 1.2, 1.2, ROSE)
	k:Mirror(function(s) k:Box("Genie", "Vest", s * 1, 4.28, z, 0.62, 1.24, 1.34, VEST) end)
	k:Group("Face", "Genie", 0, 4.85, z)
	k:Box("Face", "Skull", 0, 5.4, z - 0.05, 1.3, 1.1, 1.12, ROSE)
	k:Mirror(function(s)
		k:Box("Face", "Eye", s * 0.3, 5.56, z - 0.63, 0.2, 0.32, 0.08, C.Ink)
		k:Box("Face", "Moustache", s * 0.42, 5.2, z - 0.72, 0.84, 0.24, 0.26, NIGHT, { rz = s * 20 })
		k:Box("Face", "EarRing", s * 0.72, 5.16, z, 0.16, 0.34, 0.34, GOLD)
	end)
	k:Box("Face", "Beard", 0, 4.78, z - 0.6, 0.46, 0.62, 0.34, NIGHT)
	k:Box("Face", "Turban", 0, 6.05, z, 1.72, 0.52, 1.5, C.Cream[1])
	k:Box("Face", "Turban", 0, 6.46, z, 1.16, 0.4, 1.04, C.Cream[2])
	k:Box("Face", "Jewel", 0, 6.1, z - 0.78, 0.44, 0.44, 0.16, C.Red, { rz = 45 })
	k:Box("Face", "Feather", 0, 6.7, z - 0.55, 0.42, 0.8, 0.16, TEAL, { rx = -14 })
	for _, h in ipairs({ { "ArmL", "ForeL", -1 }, { "ArmR", "ForeR", 1 } }) do
		local arm, fore, s = h[1], h[2], h[3]
		local low = s * 0.14 -- (one lies over the other)
		k:Group(arm, "Genie", s * 1.5, 4.62, z)
		k:Box(arm, "Arm", s * 1.62, 4.36, z - 0.05, 0.8, 1.15, 0.82, ROSE)
		k:Group(fore, arm, s * 1.6, 3.95, z - 0.1)
		k:Box(fore, "Forearm", s * 1.15, 4 + low, z - 0.76, 1.3, 0.54, 0.54, ROSE, { ry = s * -14 })
		k:Box(fore, "Cuff", s * 0.7, 4 + low, z - 0.87, 0.34, 0.66, 0.66, GOLD, { ry = s * -14 })
		k:Box(fore, "Hand", s * 0.22, 4 + low, z - 0.98, 0.62, 0.58, 0.58, BLUSH, { ry = s * -14 })
	end
	k:Muzzle(0, 4.4, z - 1.4)
	k:Zoom()
end
