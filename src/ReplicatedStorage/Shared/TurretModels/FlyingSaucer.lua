-- Flying Saucer (Cosmic): a landing pad with a gold rim, a small alien in a silver suit at a joystick much too big for it, and the
-- saucer, which floats over its head.
-- Groups: Head (turns) > Alien (bobs) > Skull (its head) > Feelers; Stick (the joystick) > Hands. Ship (floats over all of it) > Bulbs (the ring of
--   lights, turns).
return function(k)
	local C = k.C
	local SKIN, SUIT, SUIT2 = Color3.fromHex("b592ff"), Color3.fromHex("e4ebf5"), Color3.fromHex("8f9db8")
	local HULL, HULL2, RIM = Color3.fromHex("dfe8f2"), Color3.fromHex("b4c3d8"), Color3.fromHex("ff6f61")
	local MINT, GLASS = Color3.fromHex("6fe8c8"), Color3.fromHex("a8f4ff")
	local GOLD, BULB = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }, Color3.fromHex("ffe27a")
	local NIGHT = Color3.fromHex("33405c")

	k:Slab(nil, "Step", 0, 0.33, 0, 3.7, 0.66, 3.7, NIGHT)
	k:Trim(0.36, 3.7, 3.7)
	k:Disc(nil, "PadRim", 0, 0.74, 0, 3.5, 0.24, GOLD)
	k:Disc(nil, "Pad", 0, 0.82, 0, 3.1, 0.22, HULL2)
	k:Disc(nil, "PadMark", 0, 0.86, 0, 2.3, 0.2, MINT)
	k:Disc(nil, "PadMiddle", 0, 0.9, 0, 1.8, 0.18, HULL2)

	k:Group("Head", nil, 0, 0.9, 0)
	-- the desk, with a stick and a big red button
	k:Box("Head", "Desk", 0, 1.35, -0.95, 1.5, 0.9, 0.55, SUIT2)
	k:Box("Head", "DeskTop", 0, 1.86, -0.93, 1.78, 0.2, 0.8, GOLD, { rx = 10 })
	k:Disc("Head", "Button", 0.6, 2.0, -0.95, 0.42, 0.22, C.Red, { rx = 10 })
	k:Box("Head", "Screen", -0.58, 2.02, -0.98, 0.5, 0.14, 0.42, MINT, { rx = 10, glow = true })
	k:Group("Stick", "Head", 0, 1.9, -0.8)
	k:Box("Stick", "Rod", 0, 2.22, -0.8, 0.17, 0.75, 0.17, C.Ink)
	k:Ball("Stick", "Knob", 0, 2.68, -0.8, 0.48, C.Red)
	-- the alien
	k:Group("Alien", "Head", 0, 0.98, 0.25)
	k:Box("Alien", "Boots", 0, 1.12, 0.22, 0.94, 0.36, 0.6, C.Ink)
	k:Box("Alien", "Suit", 0, 1.78, 0.25, 0.98, 1.02, 0.72, SUIT)
	k:Box("Alien", "Belt", 0, 1.5, 0.25, 1.04, 0.18, 0.78, RIM)
	k:Group("Hands", "Alien", 0, 2.05, 0.2)
	k:Mirror(function(s)
		k:Box("Hands", "Arm", s * 0.46, 2.22, -0.26, 0.24, 0.24, 1.02, SUIT, { rx = 10, ry = s * 28 })
		k:Box("Hands", "Glove", s * 0.2, 2.36, -0.72, 0.28, 0.3, 0.3, SKIN)
	end)
	k:Group("Skull", "Alien", 0, 2.3, 0.25)
	k:Box("Skull", "Face", 0, 2.66, 0.22, 0.94, 0.6, 0.82, SKIN)
	k:Box("Skull", "Brow", 0, 3.24, 0.24, 1.7, 0.86, 1.22, SKIN)
	k:Mirror(function(s)
		k:Box("Skull", "Eye", s * 0.4, 3.1, -0.38, 0.52, 0.66, 0.14, C.Ink, { rz = s * 14 })
		k:Box("Skull", "Glint", s * 0.3, 3.26, -0.46, 0.15, 0.17, 0.06, C.White)
	end)
	k:Group("Feelers", "Skull", 0, 3.66, 0.26)
	k:Mirror(function(s)
		k:Box("Feelers", "Feeler", s * 0.42, 3.94, 0.26, 0.1, 0.6, 0.1, SKIN, { rz = s * -22 })
		k:Ball("Feelers", "FeelerTip", s * 0.54, 4.26, 0.26, 0.28, MINT, { glow = true })
	end)

	-- the saucer
	k:Group("Ship", nil, 0, 5.4, 0.25)
	k:Disc("Ship", "Lens", 0, 4.92, 0.25, 0.9, 0.16, BULB, { glow = true })
	k:Disc("Ship", "Belly", 0, 5.08, 0.25, 2.1, 0.3, HULL2)
	k:Disc("Ship", "Hull", 0, 5.32, 0.25, 3.5, 0.3, HULL)
	k:Disc("Ship", "Rim", 0, 5.36, 0.25, 3.72, 0.16, RIM)
	k:Disc("Ship", "Deck", 0, 5.58, 0.25, 2.3, 0.3, HULL)
	k:Ball("Ship", "Glass", 0, 5.86, 0.25, 1.5, GLASS, { transp = 0.45 })
	k:Ball("Ship", "Pilot", 0, 6, 0.25, 0.8, SKIN)
	k:Group("Bulbs", "Ship", 0, 5.5, 0.25)
	k:Round(6, 1.45, function(_, _, x, z) k:Ball("Bulbs", "Bulb", x, 5.52, z + 0.25, 0.32, BULB, { glow = true }) end)
	k:Muzzle(0, 3.1, -1)
end
