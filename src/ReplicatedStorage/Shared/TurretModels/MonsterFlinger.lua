-- The Monster Flinger (Epic): a circus elephant sitting up on its red and white tub, ears wide, a ringmaster's hat over one eye.
-- Groups: Head (all of it: turns and sways) > Skull (nods) > EarL, EarR (flap), Hat (hops), Trunk > Trunk2 (at rest; put away
--   while the long one is out); ArmL, ArmR (its front legs, in the air), Tail.
return function(k)
	local C = k.C
	local HIDE, HIDE2, HIDE3 = Color3.fromHex("8ea6cf"), Color3.fromHex("7389b6"), Color3.fromHex("a9bde0")
	local EAR = Color3.fromHex("f4a3b4")

	-- the tub
	k:Trim(0.36, 3.7, 3.7)
	k:Disc(nil, "Tub", 0, 1.05, 0, 3.3, 1.1, C.Red)
	k:Disc(nil, "TubTop", 0, 1.68, 0, 3.6, 0.24, C.Gold)
	for i = 0, 7 do
		local a = i * math.pi / 4
		k:Box(nil, "Stripe", 1.62 * math.sin(a), 1.06, -1.62 * math.cos(a), 0.5, 1, 0.16, C.White, { ry = -i * 45 })
	end

	k:Group("Head", nil, 0, 1.8, 0.1)
	k:Box("Head", "Rump", 0, 3, 0.4, 2.5, 2.4, 2.1, HIDE)
	k:Box("Head", "Belly", 0, 2.85, -0.68, 1.9, 1.9, 0.3, HIDE3)
	k:Box("Head", "Blanket", 0, 3.35, 0.55, 2.7, 1.5, 2, C.Red)
	k:Box("Head", "BlanketHem", 0, 2.55, 0.55, 2.8, 0.22, 2.1, C.Gold)
	k:Mirror(function(s)
		k:Box("Head", "Leg", s * 0.95, 2.2, -0.85, 0.95, 0.85, 1.5, HIDE2)
		k:Box("Head", "Sole", s * 0.95, 2.2, -1.64, 0.7, 0.6, 0.1, HIDE3)
		local a = k:Group(s > 0 and "ArmR" or "ArmL", "Head", s * 1.05, 3.7, -0.5)
		k:Box(a, "Arm", s * 1.3, 3.75, -1.1, 0.72, 0.72, 1.4, HIDE2, { rx = 18 })
		k:Box(a, "Toes", s * 1.3, 3.98, -1.84, 0.56, 0.3, 0.12, C.White, { rx = 18 })
	end)
	k:Group("Tail", "Head", 0, 2.6, 1.4)
	k:Box("Tail", "Tail", 0, 2.4, 1.72, 0.2, 0.2, 0.8, HIDE2, { rx = -30 })
	k:Box("Tail", "Tuft", 0, 2.12, 2.05, 0.36, 0.36, 0.36, C.Ink)

	k:Group("Skull", "Head", 0, 4.3, 0)
	k:Box("Skull", "Skull", 0, 5.05, -0.35, 2.3, 1.9, 1.9, HIDE)
	k:Box("Skull", "Forehead", 0, 5.55, -1.32, 1.4, 0.8, 0.24, HIDE3)
	k:Mirror(function(s)
		k:Box("Skull", "Eye", s * 0.78, 5.1, -1.33, 0.56, 0.62, 0.1, C.White)
		k:Box("Skull", "Pupil", s * 0.72, 5.05, -1.4, 0.3, 0.38, 0.08, C.Ink)
		k:Box("Skull", "Brow", s * 0.8, 5.52, -1.4, 0.72, 0.18, 0.2, HIDE2, { rz = s * 14 })
		k:Box("Skull", "Tusk", s * 0.68, 4.25, -1.55, 0.3, 0.3, 0.9, C.Cream, { rx = 16 })
		local e = k:Group(s > 0 and "EarR" or "EarL", "Skull", s * 1.1, 5.1, 0)
		k:Box(e, "Ear", s * 2.1, 5.05, 0, 2, 2.3, 0.34, HIDE2, { ry = s * 14 })
		k:Box(e, "EarInner", s * 2.12, 5, -0.2, 1.5, 1.75, 0.12, EAR, { ry = s * 14 })
		k:Box(e, "EarTip", s * 1.85, 3.85, 0.05, 1.1, 0.5, 0.32, HIDE2, { ry = s * 14 })
	end)
	k:Group("Hat", "Skull", 0.35, 6, -0.2)
	k:Disc("Hat", "Brim", 0.35, 6.08, -0.2, 1.7, 0.16, C.Ink, { rz = -10 })
	k:Disc("Hat", "Crown", 0.45, 6.62, -0.2, 1.1, 1, C.Ink, { rz = -10 })
	k:Disc("Hat", "Band", 0.39, 6.3, -0.2, 1.18, 0.28, C.Gold, { rz = -10 })

	k:Group("Trunk", "Skull", 0, 4.75, -1.3)
	k:Box("Trunk", "Trunk", 0, 4.6, -1.6, 0.86, 0.95, 0.75, HIDE)
	k:Box("Trunk", "Trunk", 0, 3.85, -1.86, 0.76, 0.9, 0.7, HIDE2)
	k:Group("Trunk2", "Trunk", 0, 3.5, -1.95)
	k:Box("Trunk2", "Trunk", 0, 3.25, -2.12, 0.68, 0.62, 0.85, HIDE)
	k:Box("Trunk2", "Trunk", 0, 3.45, -2.72, 0.6, 0.6, 0.62, HIDE2, { rx = 25 })
	k:Box("Trunk2", "Snout", 0, 3.95, -2.86, 0.62, 0.56, 0.56, EAR)
	k:Muzzle(0, 4.6, -1.7)
end
