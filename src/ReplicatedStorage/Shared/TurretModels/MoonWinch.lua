-- Moon Winch (Cosmic): a treadwheel crane on a piece of moon rock, as they built castles with, and a white rabbit from up there who runs
-- in it. The jib on top turns to where the moon is; the chain goes out over its gold wheel.
-- Groups: Wheel (turns about its middle), Rabbit (the same middle: he can go round with it) > Hop (his body bobs) > Ears, Scarf, LegsF, LegsB;
--   Head (the jib) > Pulley.
return function(k)
	local C = k.C
	local ROCK, PIT = { Color3.fromHex("d9d3c1"), Color3.fromHex("cbc4b1") }, Color3.fromHex("aaa28f")
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local FUR, EAR = { Color3.fromHex("ffffff"), Color3.fromHex("f3f0ea") }, Color3.fromHex("ff9fb4")
	local OVERALL = Color3.fromHex("3f78c4")

	-- the foot: a slab of moon with craters
	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, PIT, { cap = ROCK[1] })
	k:Trim(0.36, 3.7, 3.7)
	k:Disc(nil, "Crater", 1.1, 0.74, -1.1, 0.95, 0.1, PIT)
	k:Disc(nil, "Crater", -1.25, 0.74, 1.05, 0.7, 0.1, PIT)

	-- the wheel: planks to run on, nothing in the way of who runs
	local Y, R = 2.86, 1.95
	k:Group("Wheel", nil, 0, Y, 0.2)
	for i = 0, 7 do
		local a = math.rad(i * 45)
		k:Box("Wheel", "Plank", math.sin(a) * R, Y - math.cos(a) * R, 0.2, 1.72, 0.22, i % 2 == 0 and 1.5 or 1.4, C.Wood, { rz = i * 45 })
		if i % 2 == 1 then k:Box("Wheel", "Cleat", math.sin(a) * (R + 0.15), Y - math.cos(a) * (R + 0.15), 0.2, 0.34, 0.2, 1.66, GOLD, { rz = i * 45 }) end
	end

	-- what it runs on, and what the jib stands on: open behind, so you see him from the wall too
	k:Mirror(function(s)
		k:Disc(nil, "Roller", s * 1.34, 0.95, 0.2, 0.62, 1.3, C.Steel, { axis = "Z" })
		k:Box(nil, "Post", s * 1.66, 2.9, 1.34, 0.4, 4.4, 0.42, C.DarkWood)
	end)
	k:Box(nil, "Beam", 0, 5.2, 1.34, 4.1, 0.44, 0.5, C.Wood)
	k:Box(nil, "Arm", 0, 5.18, 0.45, 0.8, 0.36, 1.7, C.Wood)
	k:Disc(nil, "Ring", 0, 5.42, 0, 1.3, 0.2, GOLD)

	-- the rabbit, running
	k:Group("Rabbit", nil, 0, Y, 0.2)
	k:Group("Hop", "Rabbit", 0, 1.85, 0.2)
	k:Box("Hop", "Body", -0.08, 1.98, 0.2, 1.25, 0.8, 0.8, FUR)
	k:Box("Hop", "Overall", -0.3, 1.9, 0.2, 0.72, 0.74, 0.88, OVERALL)
	k:Ball("Hop", "Tail", -0.82, 2.12, 0.2, 0.46, FUR)
	k:Box("Hop", "Head", 0.72, 2.6, 0.2, 1, 0.9, 0.94, FUR)
	k:Box("Hop", "Muzzle", 1.24, 2.4, 0.2, 0.26, 0.42, 0.62, FUR)
	k:Box("Hop", "Nose", 1.39, 2.54, 0.2, 0.1, 0.18, 0.24, EAR)
	k:Mirror(function(s) k:Box("Hop", "Eye", 0.92, 2.72, 0.2 + s * 0.48, 0.26, 0.4, 0.06, C.Ink) end)
	k:Group("Ears", "Hop", 0.5, 2.9, 0.2)
	k:Mirror(function(s)
		k:Box("Ears", "Ear", 0.34, 3.54, 0.2 + s * 0.22, 0.24, 1.15, 0.3, FUR, { rz = 16 })
		k:Box("Ears", "EarIn", 0.45, 3.52, 0.2 + s * 0.22, 0.08, 0.8, 0.16, EAR, { rz = 16 })
	end)
	k:Box("Hop", "Scarf", 0.42, 2.3, 0.2, 0.34, 0.3, 0.92, C.Red)
	k:Group("Scarf", "Hop", 0.3, 2.36, 0.2)
	k:Box("Scarf", "Scarf", -0.22, 2.44, 0.2, 0.9, 0.24, 0.3, C.Red)
	k:Group("LegsF", "Hop", 0.42, 1.7, 0.2)
	k:Mirror(function(s) k:Box("LegsF", "Paw", 0.42, 1.38, 0.2 + s * 0.22, 0.28, 0.7, 0.26, FUR) end)
	k:Group("LegsB", "Hop", -0.42, 1.8, 0.2)
	k:Mirror(function(s) k:Box("LegsB", "Paw", -0.42, 1.42, 0.2 + s * 0.24, 0.42, 0.78, 0.3, FUR) end)

	-- the jib
	k:Group("Head", nil, 0, 5.5, 0)
	k:Box("Head", "Jib", 0, 5.78, -0.75, 0.46, 0.46, 3.9, C.Wood)
	k:Box("Head", "Strap", 0, 5.78, 0, 0.62, 0.62, 0.5, GOLD)
	k:Ball("Head", "Weight", 0, 5.82, 1.3, 1.25, ROCK) -- (a small moon to balance it)
	k:Disc("Head", "Pit", 0.3, 6.16, 1.66, 0.42, 0.1, PIT, { rx = 48, rz = -34 })
	k:Box("Head", "Fork", 0, 5.86, -2.75, 0.84, 0.6, 0.7, GOLD)
	k:Group("Pulley", "Head", 0, 6.1, -2.85)
	k:Disc("Pulley", "Pulley", 0, 6.1, -2.85, 1.15, 0.36, C.Steel, { axis = "X" })
	k:Box("Pulley", "Pin", 0, 6.1, -2.85, 0.5, 0.24, 0.86, C.DarkIron)
	k:Muzzle(0, 6.1, -2.9)
end
