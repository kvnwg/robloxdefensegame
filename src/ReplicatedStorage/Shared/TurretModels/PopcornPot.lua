-- Popcorn Pot (Uncommon): a red and white striped pot with a manic grin and a head of popcorn, boiling over a camp fire.
-- Groups: Head (turns) > Pot (about its bottom: it rattles and hops) > Hair (the popcorn on top, about the rim); Fire (about the
--   middle of the wood).
return function(k)
	local C = k.C
	local CREAM, BUTTER, CARAMEL = Color3.fromHex("fff6dc"), Color3.fromHex("ffe28a"), Color3.fromHex("e9a23b")

	-- what it stands on: a ring of stones round the fire
	k:Slab(nil, "Base", 0, 0.34, 0, 3.7, 0.68, 3.6, C.DarkStone[1])
	k:Trim(0.3, 3.7, 3.6)
	k:Mirror(function(s)
		k:Box(nil, "Stone", s * 1.35, 0.95, -1.15, 0.75, 0.62, 0.7, C.Stone, { ry = s * 20 })
		k:Box(nil, "Stone", s * 1.35, 0.95, 1.15, 0.75, 0.62, 0.7, C.Stone, { ry = s * -20 })
	end)
	k:Group("Fire", nil, 0, 0.9, 0)
	k:Box("Fire", "Wood", 0, 0.88, 0, 0.44, 0.44, 2.8, C.Wood[2], { ry = 40 })
	k:Box("Fire", "Wood", 0, 0.91, 0, 0.44, 0.44, 2.8, C.Wood[1], { ry = -40 })
	k:Mirror(function(s)
		k:Box("Fire", "Flame", s * 0.75, 1.15, -0.85, 0.7, 0.7, 0.6, C.Orange, { glow = true, rz = 45 })
		k:Box("Fire", "Flame", s * 0.95, 1.1, 0.5, 0.6, 0.6, 0.7, C.Yellow, { glow = true, rz = 45 })
	end)
	k:Box("Fire", "Flame", 0, 1.2, -1.08, 0.85, 0.85, 0.5, C.Yellow, { glow = true, rz = 45 })

	-- the pot
	local y = 1.55
	k:Group("Head", nil, 0, 0.9, 0)
	k:Group("Pot", "Head", 0, y, 0)
	k:Box("Pot", "Pot", 0, y + 1.15, 0, 2.7, 2.3, 2.5, C.White)
	for i = -1, 1 do
		k:Box("Pot", "Stripe", i * 0.98, y + 1.15, 0, 0.56, 2.36, 2.62, C.Red)
		k:Box("Pot", "Stripe", 0, y + 1.15, i * 0.9, 2.82, 2.36, 0.5, C.Red)
	end
	k:Box("Pot", "Foot", 0, y + 0.02, 0, 2.3, 0.3, 2.1, C.DarkIron)
	k:Box("Pot", "Rim", 0, y + 2.35, 0, 3.05, 0.36, 2.85, C.Gold[1])
	k:Mirror(function(s) k:Box("Pot", "Handle", s * 1.7, y + 1.7, 0, 0.5, 0.36, 1.1, C.DarkIron) end)
	-- its face: one eye bigger than the other, a wide open grin
	k:Box("Pot", "Eye", -0.6, y + 1.6, -1.36, 0.95, 0.95, 0.14, C.White)
	k:Box("Pot", "Pupil", -0.5, y + 1.55, -1.45, 0.34, 0.4, 0.08, C.Ink)
	k:Box("Pot", "Eye", 0.62, y + 1.55, -1.36, 0.72, 0.72, 0.14, C.White)
	k:Box("Pot", "Pupil", 0.55, y + 1.6, -1.45, 0.24, 0.28, 0.08, C.Ink)
	k:Box("Pot", "Mouth", 0, y + 0.65, -1.36, 1.7, 0.75, 0.14, C.Ink)
	k:Box("Pot", "Teeth", 0, y + 0.88, -1.43, 1.4, 0.24, 0.08, C.White)
	k:Box("Pot", "Tongue", 0.1, y + 0.42, -1.43, 0.8, 0.24, 0.08, C.Pink)

	-- popcorn hair: each a cream lump with butter on it
	k:Group("Hair", "Pot", 0, y + 2.5, 0)
	local function puff(x, py, z, w, turn)
		k:Box("Hair", "Puff", x, py, z, w, w * 0.62, w * 0.62, CREAM, { ry = turn })
		k:Box("Hair", "Puff", x, py, z, w * 0.62, w * 0.62, w, CREAM, { ry = turn })
		k:Box("Hair", "Puff", x, py + w * 0.14, z, w * 0.66, w * 0.9, w * 0.66, CREAM, { ry = turn })
		k:Box("Hair", "Butter", x + w * 0.1, py + w * 0.56, z - w * 0.12, w * 0.46, w * 0.24, w * 0.46, BUTTER, { ry = turn + 20 })
	end
	puff(-0.85, y + 2.8, -0.75, 1.15, 10)
	puff(0.35, y + 2.75, -0.95, 1.05, -20)
	puff(1.05, y + 2.8, 0.1, 1.15, 15)
	puff(-0.9, y + 2.8, 0.6, 1.1, 30)
	puff(-0.05, y + 3.35, -0.05, 1.3, 40)
	k:Muzzle(0, 4.6, -0.4)
end
