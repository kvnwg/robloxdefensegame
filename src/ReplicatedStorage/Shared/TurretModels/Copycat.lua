-- The Copycat (Cosmic): a black and white cat in a red beret and a striped jumper, on a flying palette that a squeezed tube of paint
-- holds up. In its paw a brush as long as itself; beside it an easel with its favourite model: the cat.
-- Every part named Wet gets the colour that is on the brush.
-- Groups: Head (the palette and all of the cat: hovers, flies out over the lane) > Cat (leans) > Skull (nods), Arm (its shoulder) > Brush (about
--   its fist: the bristles far out along its own Y), Tail; Easel (sinks away when its picture gets up) > Canvas.
return function(k)
	local C = k.C
	local hex = Color3.fromHex
	local FUR, WHITE, WOOD, RED = hex("3d3278"), hex("fff6ea"), hex("f0c98c"), hex("e8303a")
	local PINK, YELLOW, CYAN, GREEN, VIOLET = hex("ff3f9b"), hex("ffd02e"), hex("22b8f0"), hex("5fd13f"), hex("8a4cf0")

	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, hex("f7efe2"), { cap = hex("ffffff") })
	k:Trim(0.36, 3.7, 3.7)
	-- it isn't tidy
	k:Disc(nil, "Drop", 1.15, 0.75, -1.2, 0.9, 0.1, CYAN)

	-- the easel, turned to whoever comes up the lane
	k:Group("Easel", nil, -1.05, 0.72, -0.95, { ry = -24 })
	k:Turn(-1.05, 0, -0.95, -24)
	k:Mirror(function(s) k:Box("Easel", "Leg", -1.05 + s * 0.62, 2, -0.62, 0.2, 2.9, 0.2, C.Wood[1], { rz = s * -9 }) end)
	k:Group("Canvas", "Easel", -1.05, 2.75, -0.85)
	k:Box("Easel", "Ledge", -1.05, 1.55, -1.05, 1.9, 0.2, 0.42, C.Wood[1])
	k:Box("Canvas", "Frame", -1.05, 2.8, -0.85, 2.1, 2.4, 0.22, C.Gold[1])
	k:Box("Canvas", "Linen", -1.05, 2.8, -0.95, 1.7, 2, 0.14, PINK)
	k:Box("Canvas", "Portrait", -1.05, 2.55, -1.04, 1.2, 0.95, 0.12, YELLOW)
	k:Mirror(function(s)
		k:Box("Canvas", "Portrait", -1.05 + s * 0.42, 3.12, -1.04, 0.34, 0.4, 0.12, YELLOW)
		k:Box("Canvas", "PortraitEye", -1.05 + s * 0.28, 2.68, -1.12, 0.22, 0.3, 0.08, FUR)
	end)
	k:Tilt()

	-- the palette
	k:Group("Head", nil, 0.55, 3.1, 0.55)
	k:Disc("Head", "PaletteRim", 0.55, 2.96, 0.55, 3.1, 0.18, C.Gold[1])
	k:Disc("Head", "Palette", 0.55, 3.1, 0.55, 2.9, 0.24, WOOD)
	for i, c in ipairs({ YELLOW, CYAN, GREEN, VIOLET }) do
		local a = math.rad(-34 + (i - 1) * 36)
		k:Disc("Head", "Blob", 0.55 + math.sin(a) * 1.12, 3.29, 0.55 - math.cos(a) * 1.12, 0.6, 0.24, c)
	end
	-- what holds it up
	k:Disc("Head", "Tube", 0.55, 2.5, 0.75, 1.15, 0.86, WHITE)
	k:Disc("Head", "Nozzle", 0.55, 1.98, 0.75, 0.62, 0.3, CYAN)

	-- the cat sits on it
	k:Group("Cat", "Head", 0.55, 3.2, 0.75)
	k:Box("Cat", "Haunch", 0.55, 3.62, 0.85, 1.5, 0.85, 1.3, FUR)
	k:Box("Cat", "Jumper", 0.55, 4.45, 0.78, 1.25, 1.2, 1, hex("ffffff"))
	k:Box("Cat", "Stripe", 0.55, 4.2, 0.78, 1.3, 0.22, 1.05, hex("2d6be0"))
	k:Box("Cat", "Stripe", 0.55, 4.66, 0.78, 1.3, 0.22, 1.05, hex("2d6be0"))
	k:Box("Cat", "Paw", 0.55, 3.4, 0.05, 1.3, 0.36, 0.6, WHITE)
	k:Box("Cat", "OtherArm", -0.22, 4.3, 0.5, 0.44, 1.1, 0.5, hex("ffffff"), { rx = 30 })

	k:Group("Skull", "Cat", 0.55, 5.05, 0.7)
	k:Box("Skull", "Head", 0.55, 5.7, 0.62, 1.8, 1.35, 1.45, FUR)
	k:Mirror(function(s)
		k:Box("Skull", "Ear", 0.55 + s * 0.66, 6.55, 0.7, 0.46, 0.56, 0.34, FUR)
		k:Box("Skull", "Eye", 0.55 + s * 0.44, 5.86, -0.14, 0.42, 0.5, 0.12, hex("d9f04a"))
		k:Box("Skull", "Pupil", 0.55 + s * 0.4, 5.86, -0.21, 0.16, 0.42, 0.08, FUR)
		-- a moustache that took longer than the painting
		k:Box("Skull", "Moustache", 0.55 + s * 0.52, 5.3, -0.4, 0.72, 0.18, 0.14, FUR, { rz = s * -8 })
		k:Box("Skull", "Moustache", 0.55 + s * 0.92, 5.45, -0.4, 0.17, 0.44, 0.14, FUR, { rz = s * -14 })
	end)
	k:Box("Skull", "Muzzle", 0.55, 5.32, -0.18, 0.95, 0.56, 0.36, WHITE)
	k:Box("Skull", "Nose", 0.55, 5.55, -0.4, 0.26, 0.18, 0.14, hex("ff8fb0"))
	k:Disc("Skull", "Beret", 0.72, 6.5, 0.66, 2, 0.4, RED, { rz = -12 })
	k:Box("Skull", "BeretStalk", 0.8, 6.82, 0.66, 0.2, 0.32, 0.2, RED)

	k:Group("Tail", "Cat", 0.55, 3.5, 1.45)
	k:Box("Tail", "Tail", 0.55, 4, 1.62, 0.34, 1.2, 0.34, FUR, { rx = -8 })
	k:Box("Tail", "Tail", 0.55, 4.75, 1.62, 0.32, 0.6, 0.32, WHITE, { rx = 14 })

	k:Group("Arm", "Cat", 1.28, 4.85, 0.7)
	k:Box("Arm", "Sleeve", 1.5, 4.5, 0.4, 0.44, 1, 0.5, hex("ffffff"), { rx = 35, rz = 20 })
	k:Group("Brush", "Arm", 1.72, 4.1, 0, { rz = -14 })
	k:Tilt(1.72, 4.1, 0, 0, 0, -14)
	k:Box("Brush", "Paw", 1.72, 4.1, 0, 0.52, 0.48, 0.52, WHITE)
	k:Box("Brush", "Handle", 1.72, 4.5, 0, 0.24, 3.7, 0.24, C.Wood[1])
	k:Box("Brush", "Ferrule", 1.72, 6.45, 0, 0.6, 0.5, 0.5, C.Gold[1])
	k:Box("Brush", "Bristles", 1.72, 7.05, 0, 0.9, 0.7, 0.66, WHITE)
	k:Box("Brush", "Wet", 1.72, 7.65, 0, 0.74, 0.8, 0.54, PINK)
	k:Tilt()
	k:Muzzle(2.3, 7, -0.3)
end
