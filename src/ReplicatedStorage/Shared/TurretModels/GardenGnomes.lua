-- Garden Gnomes (Epic): a fat purple toadstool with a round door, the chief gnome on top with a golden spyglass, and three more on
-- the lawn who have certainly never done anything. (Two more live in the house: the show has them.)
-- Groups: Head (the chief, turns) > Barrel (his spyglass tips), Beard (wags); Gnome1 to Gnome3 (gone from the lawn while nobody looks);
--   Cap (the toadstool's hat breathes); Door (swings open when they are out).
return function(k)
	local C = k.C
	local CAP, CAP2, STEM = Color3.fromHex("9a5fe0"), Color3.fromHex("8450cc"), Color3.fromHex("fff0d6")
	local BEARD, NOSE = { Color3.fromHex("fdf8ec"), Color3.fromHex("f1ead8") }, Color3.fromHex("f0977a")
	local HAT, HAT2 = Color3.fromHex("ea4636"), Color3.fromHex("cf372a")

	k:Slab(nil, "Lawn", 0, 0.4, 0, 3.7, 0.8, 3.7, C.Wood, { cap = C.Green })
	k:Trim(0.36, 3.7, 3.7)
	-- the toadstool
	k:Box(nil, "Stem", 0, 2.1, 0.95, 1.6, 2.7, 1.4, STEM)
	k:Group("Door", nil, -0.45, 1.9, 0.2)
	k:Disc("Door", "Door", 0, 1.95, 0.2, 1.05, 0.16, C.Wood, { axis = "Z" })
	k:Box("Door", "Knob", 0.3, 1.95, 0.08, 0.17, 0.17, 0.12, C.Gold)
	-- at the back a round window with the light on
	k:Disc(nil, "Frame", 0, 2.2, 1.68, 1.15, 0.14, C.Wood[1], { axis = "Z" })
	k:Disc(nil, "Pane", 0, 2.2, 1.7, 0.86, 0.16, C.Yellow, { axis = "Z" })
	k:Box(nil, "Bar", 0, 2.2, 1.76, 0.12, 0.9, 0.1, C.Wood[1])
	k:Box(nil, "Bar", 0, 2.2, 1.76, 0.9, 0.12, 0.1, C.Wood[1])
	k:Group("Cap", nil, 0, 3.3, 0.85)
	k:Box("Cap", "Brim", 0, 3.65, 0.8, 3.4, 0.72, 2.7, CAP)
	k:Box("Cap", "Hat", 0, 4.28, 0.85, 2.4, 0.6, 2, CAP2)
	k:Box("Cap", "Dot", -0.95, 3.68, -0.58, 0.72, 0.5, 0.1, C.White)
	k:Box("Cap", "Dot", 0.85, 3.68, -0.58, 0.55, 0.42, 0.1, C.White)
	k:Box("Cap", "Dot", 1.72, 3.68, 0.7, 0.1, 0.48, 0.9, C.White)

	k:Box("Cap", "Dot", -0.75, 3.68, 2.17, 0.95, 0.48, 0.1, C.White)

	-- a gnome: boots, coat, a beard down to them, a nose, and a hat three times as high as his brain
	local function gnome(g, beard, x, y, z, coat)
		k:Box(g, "Boots", x, y + 0.2, z, 0.8, 0.4, 0.64, C.DarkWood)
		k:Box(g, "Coat", x, y + 0.85, z, 1, 0.95, 0.8, coat)
		k:Box(beard, "Beard", x, y + 0.98, z - 0.4, 0.78, 0.92, 0.26, BEARD)
		k:Box(g, "Nose", x, y + 1.42, z - 0.5, 0.3, 0.28, 0.3, NOSE)
		k:Box(g, "HatBrim", x, y + 1.62, z, 1.14, 0.42, 1, HAT)
		k:Box(g, "HatMid", x, y + 2.05, z + 0.05, 0.78, 0.56, 0.72, HAT2, { rx = 6 })
		k:Box(g, "HatTip", x, y + 2.52, z + 0.15, 0.42, 0.56, 0.42, HAT, { rx = 16 })
	end

	-- the chief and his spyglass
	k:Group("Head", nil, 0, 4.58, 0.85)
	k:Group("Beard", "Head", 0, 6.2, 0.35)
	k:Zoom(1.22, 0, 4.58, 0.85)
	gnome("Head", "Beard", 0, 4.58, 0.85, C.Green)
	k:Group("Barrel", "Head", 0.42, 6.1, 0.5)
	k:Box("Barrel", "Hand", 0.62, 5.95, 0.3, 0.32, 0.34, 0.5, C.Green)
	k:Disc("Barrel", "Spyglass", 0.45, 6.16, -0.1, 0.36, 0.7, C.Gold, { axis = "Z" })
	k:Disc("Barrel", "Lens", 0.45, 6.16, -0.6, 0.52, 0.4, C.Gold, { axis = "Z" })
	k:Zoom()

	-- the three on the lawn, each with something from the shed
	local coats, tools = { C.Blue, C.Orange, C.Sky }, { "Spade", "Rake", "Mallet" }
	for i, at in ipairs({ { -1.18, -0.62 }, { 1.1, -0.72 }, { -0.08, -1.32 } }) do
		local g, x, z = "Gnome" .. i, at[1], at[2]
		k:Group(g, nil, x, 0.8, z)
		gnome(g, g, x, 0.8, z, coats[i])
		k:Box(g, "Handle", x + 0.62, 1.72, z - 0.15, 0.14, 1.8, 0.14, C.PaleWood)
		if i == 1 then k:Box(g, tools[i], x + 0.62, 2.8, z - 0.15, 0.44, 0.6, 0.18, C.Steel)
		elseif i == 2 then k:Box(g, tools[i], x + 0.62, 2.68, z - 0.15, 0.85, 0.24, 0.3, C.Gold)
		else k:Box(g, tools[i], x + 0.62, 2.68, z - 0.15, 0.44, 0.46, 0.85, C.Yellow) end
	end
	k:Muzzle(0.55, 6.5, -0.4)
end
