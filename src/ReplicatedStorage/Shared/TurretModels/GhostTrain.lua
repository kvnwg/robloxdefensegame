-- Ghost Train (Divine): the mouth of a tunnel that is a station that is a face: two lit windows for eyes, a golden keystone for a
-- nose, the arch for a mouth, and something turns down its throat. On top a station clock; beside it a signal and a forgotten suitcase.
-- Groups: Head (the whole station, it looks where the train will go) > Swirl (turns about Z), BrowL, BrowR, HandH, HandM (the clock's, about
--   its middle), Clock; Signal (its arm, about its bolt).
return function(k)
	local C = k.C
	local WALL = { Color3.fromHex("7d74b8"), Color3.fromHex("8b82c6"), Color3.fromHex("736aac") }
	local PALE, DARK = { Color3.fromHex("b9b2e6"), Color3.fromHex("a9a1da") }, Color3.fromHex("241c46")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local TEAL, GLOW = Color3.fromHex("5fe8cf"), Color3.fromHex("a8fff0")

	k:Slab(nil, "Platform", 0, 0.36, 0, 3.7, 0.72, 3.7, Color3.fromHex("5b5488"), { cap = Color3.fromHex("9a92cc") })
	k:Trim(0.36, 3.7, 3.7)

	k:Group("Head", nil, 0, 0.72, 0)
	-- the throat
	k:Disc("Head", "Throat", 0, 2.95, 0.75, 3, 0.2, DARK, { axis = "Z" })
	k:Box("Head", "Throat", 0, 1.8, 0.75, 2.6, 2.1, 0.18, DARK)
	k:Box("Head", "Back", 0, 2.5, 1.05, 2.7, 3.5, 0.5, PALE) -- (who stands behind it sees the ticket window)
	k:Disc("Head", "BackWindow", 0, 2.9, 1.32, 1.3, 0.12, GLOW, { axis = "Z", glow = true })
	k:Group("Swirl", "Head", 0, 2.6, 0.6)
	for i = 0, 2 do k:Box("Swirl", "Swirl", 0, 2.6, 0.62 - i * 0.03, 2.3 - i * 0.55, 0.24, 0.1, i == 1 and GLOW or TEAL, { rz = i * 60, glow = true }) end
	-- its cheeks and the arch
	k:Mirror(function(s)
		k:Box("Head", "Cheek", s * 1.62, 2.05, 0.25, 0.86, 2.66, 2.5, WALL)
		k:Box("Head", "Sill", s * 1.62, 3.42, 0.2, 1.04, 0.24, 2.66, GOLD)
	end)
	k:Round(6, 1.62, function(i, _, _, _)
		local a = -78 + (i - 1) * 31.2
		k:Box("Head", "Arch", math.sin(math.rad(a)) * 1.56, 3 + math.cos(math.rad(a)) * 1.56, -0.42, 0.88, 0.76, 1.24 + i % 2 * 0.06, PALE, { rz = -a })
	end)
	k:Box("Head", "Nose", 0, 4.7, -0.72, 0.62, 0.96, 1, GOLD)
	-- the brow of the station
	k:Box("Head", "Front", 0, 5.05, 0.45, 3.9, 1.7, 2, WALL)
	k:Mirror(function(s) k:Box("Head", "Eye", s * 1.12, 5.1, -0.58, 0.95, 0.72, 0.14, GLOW, { glow = true, rz = s * 10 }) end)
	for _, h in ipairs({ { "BrowL", -1 }, { "BrowR", 1 } }) do
		k:Group(h[1], "Head", h[2] * 1.1, 5.5, -0.7)
		k:Box(h[1], "Brow", h[2] * 1.1, 5.56, -0.72, 1.3, 0.28, 0.4, DARK, { rz = h[2] * 14 })
	end
	k:Box("Head", "Roof", 0, 6.02, 0.4, 4.3, 0.26, 2.5, GOLD)
	k:Box("Head", "Roof", 0, 6.28, 0.45, 3.2, 0.34, 2, WALL)
	k:Mirror(function(s)
		k:Box("Head", "Column", s * 1.86, 2.02, -1.16, 0.44, 2.5, 0.44, PALE)
		k:Box("Head", "Finial", s * 1.86, 6.45, -0.6, 0.42, 0.62, 0.42, GOLD)
		k:Box("Head", "SideWindow", s * 1.93, 5.05, 0.6, 0.12, 0.8, 0.7, GLOW, { glow = true })
	end)
	-- the clock
	k:Group("Clock", "Head", 0, 6.4, 0.2)
	k:Disc("Clock", "ClockRim", 0, 7.3, 0.2, 2.1, 0.62, GOLD, { axis = "Z" })
	k:Disc("Clock", "ClockFace", 0, 7.3, -0.14, 1.66, 0.1, C.White, { axis = "Z" })
	k:Disc("Clock", "ClockFace", 0, 7.3, 0.54, 1.66, 0.1, C.White, { axis = "Z" })
	k:Group("HandH", "Clock", 0, 7.3, -0.22)
	k:Box("HandH", "Hand", 0, 7.5, -0.22, 0.17, 0.5, 0.06, C.Ink)
	k:Group("HandM", "Clock", 0, 7.3, -0.27)
	k:Box("HandM", "Hand", 0, 7.6, -0.27, 0.11, 0.72, 0.06, C.Red)
	k:Box("HandH", "Hand", 0, 7.5, 0.62, 0.17, 0.5, 0.06, C.Ink) -- (from behind it runs backwards)
	k:Box("HandM", "Hand", 0, 7.6, 0.67, 0.11, 0.72, 0.06, C.Red)
	-- the rails run out of its mouth over a tongue of sleepers
	for i = 0, 1 do k:Box("Head", "Sleeper", 0, 0.82, -0.75 - i * 0.75, 2.1, 0.14, 0.34, C.DarkWood) end
	k:Mirror(function(s) k:Box("Head", "Rail", s * 0.62, 0.96, -0.6, 0.16, 0.16, 2.6, GLOW, { glow = true }) end)

	-- the signal, the suitcase
	k:Box(nil, "SignalPost", -1.72, 2.1, -1.5, 0.2, 2.8, 0.2, C.Iron)
	k:Group("Signal", nil, -1.72, 3.25, -1.62)
	k:Box("Signal", "SignalArm", -1.24, 3.25, -1.64, 1.15, 0.34, 0.1, C.Red)
	k:Disc("Signal", "SignalLamp", -1.72, 3.25, -1.68, 0.46, 0.16, Color3.fromHex("ff5a48"), { axis = "Z", glow = true })
	k:Box(nil, "Suitcase", 1.45, 1, -1.55, 0.85, 0.56, 0.36, C.Orange, { ry = -14 })
	k:Box(nil, "SuitcaseGrip", 1.45, 1.33, -1.55, 0.34, 0.14, 0.12, C.DarkWood, { ry = -14 })
	k:Muzzle(0, 2.4, -1.4)
end
