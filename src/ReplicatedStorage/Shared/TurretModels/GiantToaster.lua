-- Giant Toaster (Common): a chrome toaster with red sides and a very bad mood, two slices sticking out of it, a lever on its
-- side.
-- Groups: Head (turns) > Body (hops and squashes) > Lever, T1 and T2 (the slices in the slots).
return function(k)
	local C = k.C
	local CHROME, SHADE = Color3.fromHex("d3dbe6"), Color3.fromHex("a9b4c4")
	local CRUST, BREAD = Color3.fromHex("9a5a26"), Color3.fromHex("f0c878")

	-- what it stands on: a wooden tray
	k:Box(nil, "Tray", 0, 0.3, 0, 3.7, 0.6, 3, C.DarkWood[1])
	k:Trim(0.3, 3.7, 3)
	k:Box(nil, "Board", 0, 0.66, 0, 3.4, 0.14, 2.7, C.PaleWood[1])

	k:Zoom(1.12, 0, 0.75, 0)
	k:Group("Head", nil, 0, 0.75, 0)
	k:Group("Body", "Head", 0, 0.75, 0)
	k:Mirror(function(s) k:Box("Body", "Foot", s * 1.15, 0.86, 0, 0.5, 0.3, 1.9, C.Ink) end)
	k:Box("Body", "Case", 0, 2.25, 0, 3, 2.5, 2.1, CHROME)
	k:Box("Body", "Belt", 0, 1.32, 0, 3.12, 0.6, 2.22, C.Red)
	k:Mirror(function(s) k:Box("Body", "Side", s * 1.6, 2.2, 0, 0.36, 2.2, 1.9, C.Red) end)
	k:Box("Body", "Top", 0, 3.56, 0, 2.7, 0.2, 1.8, SHADE)
	k:Mirror(function(s)
		k:Box("Body", "Slot", 0, 3.65, s * 0.42, 2.1, 0.08, 0.5, C.Ink)
		k:Box("Body", "Glow", 0, 3.67, s * 0.64, 2, 0.08, 0.12, C.Orange, { glow = true })
	end)

	-- the face: not amused
	k:Mirror(function(s)
		k:Box("Body", "Eye", s * 0.62, 2.7, -1.08, 0.72, 0.72, 0.14, C.White)
		k:Box("Body", "Pupil", s * 0.52, 2.62, -1.17, 0.3, 0.34, 0.08, C.Ink)
		k:Box("Body", "Brow", s * 0.66, 3.12, -1.16, 1, 0.24, 0.2, C.Ink, { rz = s * 18 })
	end)
	k:Box("Body", "Mouth", 0, 1.96, -1.1, 0.95, 0.2, 0.12, C.Ink)
	k:Mirror(function(s) k:Box("Body", "Corner", s * 0.52, 1.88, -1.1, 0.2, 0.3, 0.12, C.Ink) end)

	-- its back: slits for the heat, a red dial, and the flex that hangs down
	for i = 0, 2 do k:Box("Body", "Vent", -0.35, 3.05 - i * 0.34, 1.06, 1.7, 0.16, 0.08, C.DarkIron) end
	k:Disc("Body", "Dial", 1.02, 2.72, 1.08, 0.62, 0.16, C.Red, { axis = "Z" })
	k:Box("Body", "Mark", 1.02, 2.84, 1.17, 0.1, 0.3, 0.06, C.White)
	k:Box("Body", "Socket", 0.95, 1.95, 1.1, 0.44, 0.34, 0.2, C.Ink)
	k:Box("Body", "Flex", 0.95, 1.5, 1.2, 0.15, 0.95, 0.15, C.Ink)
	k:Group("Lever", "Body", 1.9, 2.9, 0)
	k:Box("Lever", "Knob", 2, 2.9, 0, 0.5, 0.36, 0.8, C.Ink)

	for i, z in ipairs({ -0.42, 0.42 }) do
		local t = "T" .. i
		k:Group(t, "Body", 0, 3.3, z)
		k:Box(t, "Crust", 0, 3.75, z, 1.8, 1.7, 0.34, CRUST)
		k:Box(t, "Ear", 0, 4.4, z, 2.06, 0.6, 0.34, CRUST)
		k:Box(t, "Crumb", 0, 3.95, z, 1.44, 1.2, 0.42, BREAD)
	end
	k:Muzzle(0, 4.4, 0)
	k:Zoom()
end
