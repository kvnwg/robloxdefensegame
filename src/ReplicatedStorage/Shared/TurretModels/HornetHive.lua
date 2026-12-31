-- Hornet Hive (Rare): a fat paper nest in ochre and cream bands, hanging from a crooked old stump. Somebody kicked it: the boot is
-- still in it, and it looks furious.
-- Groups: Head (turns) > Nest (swings from the branch, swells with the swarm) > Boot (wiggles); Leaf (the twig with leaves).
return function(k)
	local C = k.C
	local OCHRE, CREAM = { Color3.fromHex("e2a034"), Color3.fromHex("d6922a") }, { Color3.fromHex("f7dfa4"), Color3.fromHex("efd392") }
	local DARK = Color3.fromHex("4a2c18")
	local BARK, BARK2 = { Color3.fromHex("946640"), Color3.fromHex("865a36") }, Color3.fromHex("6c472a")

	k:Slab(nil, "Turf", 0, 0.4, 0, 3.7, 0.8, 3.7, BARK2, { cap = C.Green })
	k:Trim(0.3, 3.7, 3.7)
	-- the stump: thick roots, a trunk that leans back, a branch over the top
	k:Box(nil, "Root", -0.75, 1, 1.05, 1.7, 0.6, 0.8, BARK, { ry = 24 })
	k:Box(nil, "Root", 0.8, 0.97, 0.9, 1.6, 0.6, 0.8, BARK, { ry = -30 })
	k:Box(nil, "Trunk", 0, 2.4, 1.4, 1.35, 3.4, 1.2, BARK)
	k:Box(nil, "Trunk", 0.1, 4.9, 1.45, 1.1, 2.4, 1, BARK, { rz = -5 })
	k:Box(nil, "Knot", -0.72, 2.6, 1.2, 0.2, 0.7, 0.6, BARK2)
	k:Box(nil, "Broken", 0.72, 5.55, 1.45, 1, 0.55, 0.55, BARK, { rz = 38 })
	k:Box(nil, "Branch", 0.05, 6.35, 0.75, 0.85, 0.8, 2.1, BARK, { rx = 14 })
	k:Box(nil, "Branch", 0, 6.7, -0.5, 0.65, 0.6, 1.6, BARK, { rx = 4 })
	-- for whoever comes from behind: a sign on the trunk
	k:Box(nil, "Sign", 0.02, 3.62, 2.06, 1.42, 1.42, 0.12, C.Ink, { rz = 45 })
	k:Box(nil, "Sign", 0.02, 3.62, 2.12, 1.2, 1.2, 0.1, C.Yellow, { rz = 45 })
	k:Box(nil, "Mark", 0.02, 3.8, 2.18, 0.26, 0.74, 0.08, C.Ink)
	k:Box(nil, "Mark", 0.02, 3.18, 2.18, 0.26, 0.24, 0.08, C.Ink)
	k:Group("Leaf", nil, 0, 6.8, -1.2)
	k:Box("Leaf", "Leaf", -0.3, 7, -1.5, 0.95, 0.2, 0.7, C.Green, { ry = 30, rz = 14 })
	k:Box("Leaf", "Leaf", 0.4, 7.05, -1.45, 0.85, 0.2, 0.6, C.Moss, { ry = -34, rz = -18 })

	-- the nest: every layer two blocks across each other, so it comes out round
	k:Group("Head", nil, 0, 6.4, -0.35)
	k:Group("Nest", "Head", 0, 6.4, -0.35)
	k:Box("Nest", "Stalk", 0, 6.2, -0.35, 0.5, 0.6, 0.5, BARK2)
	local layers = { { 5.75, 1.5, CREAM }, { 5.15, 2.35, OCHRE }, { 4.5, 2.9, CREAM }, { 3.8, 3.15, OCHRE }, { 3.1, 2.8, CREAM }, { 2.5, 2.1, OCHRE }, { 2, 1.25, CREAM } }
	for i, l in ipairs(layers) do
		local y, w, c = l[1], l[2], l[3]
		k:Box("Nest", "Layer" .. i, 0, y, -0.35, w, 0.72, w * 0.62, c)
		k:Box("Nest", "Layer" .. i, 0, y + 0.01, -0.35, w * 0.62, 0.66, w, c)
	end
	-- its face: a hole for a mouth, wide open, and two eyes that have had enough
	k:Disc("Nest", "Rim", 0, 3.45, -1.92, 1.5, 0.3, CREAM, { axis = "Z" })
	k:Disc("Nest", "Mouth", 0, 3.42, -2.05, 1.12, 0.16, DARK, { axis = "Z" })
	k:Mirror(function(s)
		k:Box("Nest", "Eye", s * 0.5, 4.62, -1.84, 0.56, 0.5, 0.16, C.White)
		k:Box("Nest", "Pupil", s * 0.4, 4.57, -1.94, 0.22, 0.28, 0.08, C.Ink)
		k:Box("Nest", "Brow", s * 0.5, 4.95, -1.92, 0.86, 0.22, 0.24, DARK, { rz = s * 24 })
	end)
	-- the boot
	k:Group("Boot", "Nest", 1.35, 3.2, -0.5)
	k:Box("Boot", "Sole", 1.72, 2.88, -0.62, 1.1, 0.2, 0.72, C.Ink, { rz = 24 })
	k:Box("Boot", "Toe", 1.62, 3.14, -0.62, 1, 0.5, 0.66, C.Red, { rz = 24 })
	k:Box("Boot", "Shaft", 2.1, 3.72, -0.62, 0.66, 1, 0.64, C.Red, { rz = 24 })
	k:Box("Boot", "Cuff", 1.92, 4.18, -0.62, 0.78, 0.24, 0.74, C.White, { rz = 24 })
	k:Muzzle(0, 3.42, -2.1)
end
