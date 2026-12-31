-- The Giant Cat (Legendary): a ginger cat far too big for its red velvet cushion, with a cream bib, a gold collar with a bell and
-- the face of somebody who has seen you come in and doesn't care.
-- Groups: Head (all of it: turns, and jumps down) > Body (breathes), Skull (nods) > EarL, EarR, Lids (go down in its sleep), Pupils;
--   ArmL, ArmR (stretch to the lane; their own Y runs down to the paw), PawL, PawR; Tail > Tail2 (swishes).
return function(k)
	local C = k.C
	local FUR, FUR2 = { Color3.fromHex("f29b45"), Color3.fromHex("ec923c") }, Color3.fromHex("c9682a")
	local CREAM, PINK, EYE = Color3.fromHex("fff0d6"), Color3.fromHex("ff93a5"), Color3.fromHex("c5e84f")
	local VELVET = Color3.fromHex("c23a4e")

	k:Box(nil, "Foot", 0, 0.36, 0, 3.7, 0.72, 3.7, C.DarkWood)
	k:Trim(0.36, 3.7, 3.7)
	k:Box(nil, "Cushion", 0, 1.05, 0, 3.9, 0.66, 3.9, VELVET, { solid = true })
	k:Mirror(function(s) k:Box(nil, "Tassel", s * 1.95, 1.05, -1.95, 0.5, 0.5, 0.5, C.Gold, { ry = 45 }) end)

	k:Group("Head", nil, 0, 1.5, 0.2)
	k:Group("Body", "Head", 0, 1.5, 0.3)
	k:Box("Body", "Rump", 0, 2.75, 0.55, 3.7, 2.4, 2.7, FUR)
	k:Box("Body", "Rump", 0, 2.85, 0.5, 3.1, 3, 2.3, FUR)
	k:Box("Body", "Chest", 0, 3.3, -0.55, 2.5, 2.9, 1.3, FUR)
	k:Box("Body", "Bib", 0, 3.25, -1.12, 1.6, 2.3, 0.34, CREAM)
	k:Mirror(function(s)
		for i = 0, 1 do k:Box("Body", "Stripe", s * 1.84, 3.1 - 0.12 * i, 1.3 - i * 0.8, 0.1, 1.3 - 0.2 * i, 0.4, FUR2) end
		k:Box("Body", "Thigh", s * 1.72, 2.25, -0.35, 0.8, 1.35, 1.5, FUR)
		k:Box("Body", "Toes", s * 1.72, 1.75, -1.35, 0.9, 0.5, 0.9, CREAM)
	end)
	k:Box("Body", "Collar", 0, 4.66, -0.5, 2.4, 0.34, 1.9, C.Gold)

	-- front legs: the group's Y runs from the shoulder down to the paw
	k:Mirror(function(s)
		local a = k:Group(s > 0 and "ArmR" or "ArmL", "Head", s * 0.78, 3.9, -1.1, { rx = 180 })
		k:Box(a, "Arm", s * 0.78, 2.95, -1.2, 0.86, 1.9, 0.86, FUR)
		local p = k:Group(s > 0 and "PawR" or "PawL", "Head", s * 0.78, 1.95, -1.4)
		k:Box(p, "Paw", s * 0.78, 1.9, -1.5, 1.1, 0.72, 1.2, CREAM)
		k:Box(p, "Claws", s * 0.78, 1.78, -2.1, 0.8, 0.24, 0.12, PINK)
	end)

	k:Group("Skull", "Head", 0, 4.7, -0.5)
	k:Box("Skull", "Skull", 0, 6.05, -0.75, 3.2, 2.3, 2.2, FUR)
	k:Box("Skull", "Cheeks", 0, 5.6, -0.85, 3.7, 1.25, 1.8, FUR)
	k:Box("Skull", "Muzzle", 0, 5.4, -1.9, 1.7, 0.85, 0.6, CREAM)
	k:Box("Skull", "Nose", 0, 5.78, -2.22, 0.5, 0.3, 0.16, PINK)
	k:Box("Skull", "Mouth", 0, 5.34, -2.22, 0.12, 0.36, 0.06, C.Ink)
	for i = -1, 1 do k:Box("Skull", "Stripe", i * 0.5, 7.02 - math.abs(i) * 0.06, -1.65, 0.24, 0.62, 0.5, FUR2) end
	k:Ball("Skull", "Bell", 0, 4.62, -1.7, 0.8, C.Gold)
	k:Mirror(function(s)
		local e = k:Group(s > 0 and "EarR" or "EarL", "Skull", s * 1.05, 7, -0.6)
		k:Box(e, "Ear", s * 1.08, 7.2, -0.6, 1.15, 1.15, 0.6, FUR, { rz = 45 })
		k:Box(e, "EarInner", s * 1.08, 7.28, -0.88, 0.66, 0.66, 0.12, PINK, { rz = 45 })
		k:Box("Skull", "Eye", s * 0.85, 6.2, -1.86, 0.86, 0.86, 0.12, EYE)
		k:Box("Skull", "Whisker", s * 1.7, 5.5, -1.9, 1.5, 0.08, 0.08, C.White, { rz = s * 6 })
		k:Box("Skull", "Whisker", s * 1.7, 5.25, -1.9, 1.4, 0.08, 0.08, C.White, { rz = s * -8 })
	end)
	k:Group("Pupils", "Skull", 0, 6.2, -1.95)
	k:Mirror(function(s) k:Box("Pupils", "Pupil", s * 0.82, 6.2, -1.95, 0.26, 0.74, 0.08, C.Ink) end)
	-- half shut: it is not impressed
	k:Group("Lids", "Skull", 0, 6.7, -1.9)
	k:Mirror(function(s) k:Box("Lids", "Lid", s * 0.85, 6.55, -1.95, 0.98, 0.42, 0.2, FUR2) end)

	k:Group("Tail", "Head", 1.5, 2, 1.4)
	k:Box("Tail", "Tail", 2.1, 2, 1.45, 1.4, 0.62, 0.62, FUR)
	k:Group("Tail2", "Tail", 2.7, 2.1, 1.45)
	k:Box("Tail2", "Tail", 2.8, 2.9, 1.45, 0.6, 1.9, 0.6, FUR)
	k:Box("Tail2", "Stripe", 2.8, 3, 1.45, 0.66, 0.34, 0.66, FUR2)
	k:Box("Tail2", "TailTip", 2.8, 4.05, 1.45, 0.66, 0.7, 0.66, CREAM)
	k:Muzzle(0, 5, -2.2)
end
