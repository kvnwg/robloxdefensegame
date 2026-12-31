-- Giant Mousetrap (Common): a mousetrap as big as a door stands behind a mouse, its wedge of cheese and the lever it works.
-- Groups: Head (turns) > Mouse (hops) > Lever (its red-knobbed stick, about its foot); Trap (the board, about its middle: Y runs up
--   along it, its face looks to -Z) > Bar (about its hinge near the board's lower end; shut as built).
return function(k)
	local C = k.C
	local FUR, SHADE = Color3.fromHex("8f97a8"), Color3.fromHex("747c8f")
	local CHEESE, HOLE = Color3.fromHex("ffc62e"), Color3.fromHex("dd9717")

	-- what it stands on: a box of planks
	k:Box(nil, "Crate", 0, 0.35, 0, 3.7, 0.7, 3.2, C.DarkWood[1])
	k:Trim(0.35, 3.7, 3.2)
	k:Box(nil, "Planks", 0, 0.76, 0, 3.4, 0.14, 2.9, C.PaleWood[2])

	k:Group("Head", nil, 0, 0.8, 0)
	-- the cheese
	k:Box("Head", "Cheese", 0.95, 1.4, -0.25, 1.35, 1.15, 1.9, CHEESE)
	k:Wedge("Head", "CheeseTop", 0.95, 2.2, -0.25, 1.35, 0.5, 1.9, CHEESE)
	k:Disc("Head", "Hole", 0.7, 1.5, -1.2, 0.45, 0.1, HOLE, { axis = "Z" })
	k:Disc("Head", "Hole", 1.3, 1.15, -1.2, 0.3, 0.1, HOLE, { axis = "Z" })
	k:Disc("Head", "Hole", 1.63, 1.5, -0.1, 0.5, 0.1, HOLE, { axis = "X" })

	-- the mouse
	k:Zoom(1.12, -0.75, 0.85, -0.5)
	k:Group("Mouse", "Head", -0.75, 0.85, -0.5)
	k:Box("Mouse", "Body", -0.75, 1.45, -0.45, 1.05, 1.2, 0.95, FUR)
	k:Box("Mouse", "Belly", -0.75, 1.35, -0.95, 0.7, 0.85, 0.1, C.Cream[1])
	k:Box("Mouse", "Head", -0.75, 2.5, -0.55, 1.35, 1.05, 1.15, FUR)
	k:Box("Mouse", "Snout", -0.75, 2.25, -1.25, 0.7, 0.5, 0.4, C.Cream[1])
	k:Box("Mouse", "Nose", -0.75, 2.45, -1.5, 0.3, 0.26, 0.2, C.Pink)
	k:Box("Mouse", "Teeth", -0.75, 1.98, -1.38, 0.28, 0.26, 0.1, C.White)
	k:Mirror(function(s)
		k:Box("Mouse", "Eye", -0.75 + s * 0.37, 2.72, -1.14, 0.34, 0.44, 0.08, C.White)
		k:Box("Mouse", "Pupil", -0.75 + s * 0.31, 2.68, -1.2, 0.18, 0.28, 0.06, C.Ink)
		k:Box("Mouse", "Brow", -0.75 + s * 0.38, 3, -1.18, 0.46, 0.13, 0.12, C.Ink, { rz = s * 22 })
		k:Disc("Mouse", "Ear", -0.75 + s * 0.72, 3.3, -0.4, 1.05, 0.22, SHADE, { axis = "Z" })
		k:Disc("Mouse", "EarIn", -0.75 + s * 0.72, 3.3, -0.53, 0.68, 0.08, C.Pink, { axis = "Z" })
		k:Box("Mouse", "Foot", -0.75 + s * 0.32, 0.95, -0.95, 0.46, 0.22, 0.6, C.Pink)
	end)
	-- its tail: out behind it over the planks and up in a hook
	k:Box("Mouse", "Tail", -0.95, 0.98, 0.26, 0.22, 0.22, 0.7, C.Pink, { ry = -24 })
	k:Box("Mouse", "Tail", -1.3, 1.02, 0.42, 0.66, 0.21, 0.21, C.Pink, { rz = -8 })
	k:Box("Mouse", "Tail", -1.62, 1.42, 0.42, 0.2, 0.95, 0.2, C.Pink)
	k:Group("Lever", "Mouse", -1.5, 0.9, -0.9)
	k:Box("Lever", "Stick", -1.5, 1.6, -0.9, 0.16, 1.5, 0.16, C.DarkIron)
	k:Ball("Lever", "Knob", -1.5, 2.4, -0.9, 0.5, C.Red)

	k:Zoom()

	-- the trap: a red cross on the board says where it hurts
	local y, z = 3.45, 1.15
	k:Group("Trap", "Head", 0, y, z)
	k:Box("Trap", "Board", 0, y, z, 3.6, 5.2, 0.34, C.PaleWood[1])
	k:Box("Trap", "End", 0, y + 2.45, z, 3.7, 0.4, 0.42, C.DarkWood[1])
	k:Box("Trap", "End", 0, y - 2.45, z, 3.7, 0.4, 0.42, C.DarkWood[1])
	k:Box("Trap", "Cross", 0, y + 0.55, z - 0.16, 0.42, 2.6, 0.1, C.Red, { rz = 45 })
	k:Box("Trap", "Cross", 0, y + 0.55, z - 0.17, 0.42, 2.6, 0.1, C.Red, { rz = -45 })
	-- its back, which its owner looks at: two battens, and a painted wedge of cheese between them
	for i = -1, 1, 2 do k:Box("Trap", "Batten", 0, y + i * 1.6, z + 0.2, 3.3, 0.42, 0.2, C.Wood[2]) end
	k:Wedge("Trap", "Paint", 0, y, z + 0.17, 0.12, 1.7, 2.9, CHEESE, { ry = 90 })
	k:Disc("Trap", "PaintHole", 0.86, y + 0.02, z + 0.2, 0.62, 0.12, HOLE, { axis = "Z" })
	k:Disc("Trap", "PaintHole", 0.12, y - 0.44, z + 0.2, 0.42, 0.12, HOLE, { axis = "Z" })
	k:Disc("Trap", "PaintHole", -0.55, y - 0.6, z + 0.2, 0.26, 0.12, HOLE, { axis = "Z" })
	k:Mirror(function(s)
		k:Disc("Trap", "Spring", s * 1.05, y - 1.75, z - 0.35, 0.72, 0.8, C.Iron[1], { axis = "X" })
	end)
	k:Group("Bar", "Trap", 0, y - 1.75, z - 0.35)
	k:Box("Bar", "Axle", 0, y - 1.75, z - 0.35, 3.4, 0.3, 0.3, C.Steel[1])
	k:Mirror(function(s)
		k:Box("Bar", "Arm", s * 1.5, y - 0.05, z - 0.38, 0.32, 3.6, 0.32, C.Steel[1])
	end)
	k:Box("Bar", "Jaw", 0, y + 1.75, z - 0.38, 3.36, 0.46, 0.46, C.Red)
	k:Muzzle(0, 3.4, 0.6)
end
