-- Snow Globe (Divine): a globe of glass as big as a house in a golden cradle, a castle and two pines snowed in inside it. It never stops
-- snowing in there.
-- Groups: Head (cradle and globe turn to the lane) > Globe (turns over in the cradle, about its middle) > FlakesA, FlakesB (the snow
--   inside, about the globe's middle).
return function(k)
	local C = k.C
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local ROYAL, SKY = Color3.fromHex("3f6be0"), Color3.fromHex("bfe9ff")
	local SNOW, STONE, ROOF = Color3.fromHex("ffffff"), { Color3.fromHex("a79ff0"), Color3.fromHex("958ce6") }, Color3.fromHex("ff3d2e")
	local PINE = { Color3.fromHex("0f9a50"), Color3.fromHex("17b05f") }

	k:Slab(nil, "Base", 0, 0.36, 0, 3.7, 0.72, 3.7, ROYAL, { cap = SNOW })
	k:Trim(0.36, 3.7, 3.7)

	k:Group("Head", nil, 0, 0.72, 0)
	k:Disc("Head", "Foot", 0, 0.96, 0, 3.3, 0.5, GOLD, { axis = "Y" })
	k:Disc("Head", "Foot", 0, 1.34, 0, 2.5, 0.4, ROYAL, { axis = "Y" })
	-- the cradle: two arms that hold it by its ears
	local y = 4.25
	k:Mirror(function(s)
		k:Box("Head", "Arm", s * 1.95, 1.85, 0, 1, 0.5, 0.9, GOLD, { rz = s * 38 })
		k:Box("Head", "Arm", s * 2.42, 3.1, 0, 0.46, 2.3, 0.8, GOLD)
		k:Disc("Head", "Ear", s * 2.42, y, 0, 1.15, 0.6, GOLD, { axis = "X" })
		k:Disc("Head", "EarStone", s * 2.76, y, 0, 0.7, 0.14, ROOF, { axis = "X" })
	end)
	-- a snowflake on its front
	k:Disc("Head", "Seal", 0, 1.3, -1.58, 1.5, 0.3, ROYAL, { axis = "Z" })
	for i = 0, 2 do k:Box("Head", "SealFlake", 0, 1.3, -1.74 - i * 0.02, 1.26, 0.2, 0.08, SNOW, { rz = i * 60 }) end

	-- the globe
	k:Group("Globe", "Head", 0, y, 0)
	k:Ball("Globe", "Glass", 0, y, 0, 4.5, SKY, { transp = 0.84 })
	k:Box("Globe", "Shine", 1.05, y + 1.35, -1.32, 0.34, 0.9, 0.12, SNOW, { rx = 36, ry = 30, rz = 40, transp = 0.2 })
	k:Box("Globe", "Shine", 1.52, y + 0.62, -1.4, 0.24, 0.34, 0.12, SNOW, { rx = 14, ry = 42, rz = 24, transp = 0.2 })
	k:Disc("Globe", "GlobeRim", 0, y - 1.95, 0, 2.7, 0.5, GOLD, { axis = "Y" })
	k:Disc("Globe", "SnowGround", 0, y - 1.32, 0, 3.4, 0.5, SNOW, { axis = "Y" })
	-- the castle in it
	k:Box("Globe", "Keep", 0, y - 0.35, 0.2, 1.3, 1.5, 0.9, STONE)
	k:Box("Globe", "Gate", 0, y - 0.72, -0.28, 0.5, 0.74, 0.1, C.Ink)
	k:Box("Globe", "Window", 0, y + 0.08, -0.28, 0.32, 0.34, 0.1, Color3.fromHex("ffd35f"), { glow = true })
	k:Box("Globe", "KeepSnow", 0, y + 0.46, 0.2, 1.46, 0.22, 1.05, SNOW)
	k:Mirror(function(s)
		k:Box("Globe", "Tower", s * 0.86, y - 0.05, 0, 0.62, 2.1, 0.66, STONE)
		k:Box("Globe", "Roof", s * 0.86, y + 1.14, 0, 0.84, 0.36, 0.86, ROOF)
		k:Box("Globe", "Roof", s * 0.86, y + 1.42, 0, 0.5, 0.34, 0.5, ROOF)
		k:Box("Globe", "Flag", s * 0.86, y + 1.72, 0, 0.16, 0.4, 0.16, GOLD)
		k:Box("Globe", "Pine", s * 1.3, y - 0.78, -0.62, 0.78, 0.5, 0.78, PINE, { ry = 45 })
		k:Box("Globe", "Pine", s * 1.3, y - 0.36, -0.62, 0.54, 0.44, 0.54, PINE, { ry = 45 })
		k:Box("Globe", "Pine", s * 1.3, y - 0.04, -0.62, 0.32, 0.36, 0.32, SNOW, { ry = 45 })
	end)
	-- the snow in it
	for g, name in ipairs({ "FlakesA", "FlakesB" }) do
		k:Group(name, "Globe", 0, y, 0)
		for i = 1, 3 do
			local a = i * 2.09 + g
			k:Box(name, "Flake", math.cos(a) * 1.55, y + (i - 2) * 0.7 + 0.35 * g, math.sin(a) * 1.55, 0.24, 0.24, 0.24, SNOW, { rx = 30 * i, ry = 40 })
		end
	end
	k:Muzzle(0, y + 1, -2)
end
