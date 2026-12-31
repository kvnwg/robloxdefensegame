-- Two Doors (Divine): the front door of a very fine house, only that it has eyes in its lintel, teeth in its frame and a throat where
-- the hall should be. A red carpet lies folded on its step. The same builder makes the blue one that stands in the lane (second =
-- true: a prop of its show and the ghost of BuildController; no foot, no carpet).
-- Groups: Head (the whole house front, it looks at the aim) > Door (its leaf, about the hinges: +ry opens it), EyeL, EyeR (their pupils), BrowL,
--   BrowR, Uvula (hangs from y 4.6 over the sill); Mat1, Mat2, Mat3 (the carpet in three pieces: their Y runs along it, 0.9 long).
return function(k, second)
	local C = k.C
	local LEAF = second and { Color3.fromHex("3f8fe8"), Color3.fromHex("3a86dc") } or { Color3.fromHex("e84848"), Color3.fromHex("dd4040") }
	local PANEL = second and Color3.fromHex("76bbff") or Color3.fromHex("ff8570")
	local BACK = second and Color3.fromHex("2f6fbb") or Color3.fromHex("b83434")
	local WALL = { Color3.fromHex("fbf1dc"), Color3.fromHex("f1e4c8") }
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local THROAT, MOUTH = Color3.fromHex("3a1238"), Color3.fromHex("ff7d9c")
	local b = second and 0.3 or 0.72 -- where the sill is
	if second then
		k:Box(nil, "Step", 0, 0.15, 0, 4.2, 0.3, 2.6, GOLD)
		k:Box(nil, "Step", 0, 0.2, 0, 3.8, 0.34, 2.2, WALL)
	else
		k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, WALL, { cap = Color3.fromHex("fff8ea") })
		k:Trim(0.36, 3.7, 3.7)
	end

	k:Group("Head", nil, 0, b, 0)
	k:Mirror(function(s)
		k:Box("Head", "Post", s * 1.45, b + 2.6, 0.1, 0.66, 5.2, 1.3, WALL)
		k:Box("Head", "PostFoot", s * 1.45, b + 0.35, 0.03, 0.86, 0.7, 1.46, GOLD)
		k:Box("Head", "Gable", s * 1.02, b + 6.75, 0.1, 2.35, 0.34, 1.6, GOLD, { rz = s * -24 })
	end)
	k:Box("Head", "Lintel", 0, b + 5.62, 0.1, 3.9, 1.1, 1.5, WALL)
	k:Box("Head", "Gable", 0, b + 6.4, 0.1, 2.3, 0.7, 1.2, LEAF)
	k:Ball("Head", "Finial", 0, b + 7.45, 0.1, 0.66, GOLD)
	-- the throat, and the back of the house that isn't there
	k:Box("Head", "Throat", 0, b + 2.6, 0.45, 2.3, 5.1, 0.2, THROAT)
	k:Box("Head", "Back", 0, b + 2.6, 0.68, 2.3, 5.1, 0.24, BACK)
	k:Box("Head", "BackPanel", 0, b + 3.6, 0.82, 1.5, 1.7, 0.1, PANEL)
	k:Box("Head", "BackPanel", 0, b + 1.4, 0.82, 1.5, 1.5, 0.1, PANEL)
	k:Group("Uvula", "Head", 0, b + 4.6, 0.1)
	k:Box("Uvula", "Uvula", 0, b + 4.2, 0.1, 0.24, 0.9, 0.24, MOUTH)
	k:Box("Uvula", "Uvula", 0, b + 3.65, 0.1, 0.52, 0.5, 0.46, MOUTH)
	-- its teeth
	for i = -1, 1 do k:Box("Head", "Tooth", i * 0.74, b + 5.02, -0.35, 0.52, 0.52, 0.34, C.White, { rz = 45 }) end
	k:Mirror(function(s) k:Box("Head", "Tooth", s * 0.4, b + 0.1, -0.35, 0.5, 0.5, 0.34, C.White, { rz = 45 }) end)
	-- its eyes
	k:Mirror(function(s)
		local e, w = s > 0 and "EyeR" or "EyeL", s > 0 and "BrowR" or "BrowL"
		k:Box("Head", "EyeWhite", s * 0.88, b + 5.62, -0.7, 1.05, 0.86, 0.14, C.White)
		k:Group(e, "Head", s * 0.88, b + 5.62, -0.8)
		k:Box(e, "Pupil", s * 0.88, b + 5.58, -0.8, 0.46, 0.56, 0.12, C.Ink)
		k:Group(w, "Head", s * 0.88, b + 6.05, -0.84)
		k:Box(w, "Brow", s * 0.88, b + 6.12, -0.84, 1.24, 0.3, 0.36, LEAF, { rz = s * 10 })
	end)
	-- the leaf
	k:Group("Door", "Head", -1.12, b + 2.6, -0.5)
	k:Box("Door", "Leaf", 0, b + 2.62, -0.6, 2.26, 5, 0.28, LEAF)
	k:Box("Door", "LeafPanel", 0, b + 3.75, -0.76, 1.56, 1.8, 0.1, PANEL)
	k:Box("Door", "LeafPanel", 0, b + 1.35, -0.76, 1.56, 1.6, 0.1, PANEL)
	k:Box("Door", "Knocker", 0, b + 3.75, -0.86, 0.66, 0.66, 0.12, GOLD, { rz = 45 })
	k:Ball("Door", "Knob", 0.86, b + 2.5, -0.88, 0.4, GOLD)

	if second then return end
	-- the carpet, folded on the step: laid out from end to end by its show
	for i = 1, 3 do
		local y = b + 0.05 + (i - 1) * 0.13
		k:Group("Mat" .. i, nil, 0, y, -0.95, { rx = -90 })
		k:Box("Mat" .. i, "Fringe", 0, y, -1.4, 2.3, 0.86, 0.08, GOLD, { rx = -90 })
		k:Box("Mat" .. i, "Mat", 0, y + 0.05, -1.4, 1.9, 0.9, 0.12, Color3.fromHex("d02846"), { rx = -90 })
	end
	k:Muzzle(0, 3.2, -1.3)
end
