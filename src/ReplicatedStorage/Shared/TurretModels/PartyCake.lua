-- The Party Cake (Legendary): three tiers of sponge as tall as two players, pink, turquoise and yellow, each under thick cream icing with
-- eight corners, and twenty candles in five colours: one in the middle of the top, four round it, seven and eight on the ledges below.
-- Groups: Cake (all of it) > Mid (the two upper tiers) > Top: they wobble one after the other. C1 to C20: the candles, in the order it
--   gets them, from the top down (the show hides those it hasn't earned and those that have flown).
return function(k)
	local C = k.C
	local NEON = Enum.Material.Neon
	local PINK, TURQ, YELLOW, CREAM = Color3.fromHex("ff86b0"), Color3.fromHex("4fc9c4"), Color3.fromHex("ffd257"), Color3.fromHex("fff6e6")
	local WAX = { Color3.fromHex("e8413f"), Color3.fromHex("3f8fe8"), Color3.fromHex("8a55d6"), Color3.fromHex("ff8a2b"), Color3.fromHex("3fb85a") }
	local FLAME = Color3.fromHex("ffb52e")

	k:Disc(nil, "Foot", 0, 0.36, 0, 3.9, 0.72, C.Gold)
	k:Trim(0.36, 3.7, 3.7)

	k:Group("Cake", nil, 0, 0.72, 0)
	k:Disc("Cake", "Sponge", 0, 1.5, 0, 3.95, 1.6, PINK)
	for i = 0, 1 do k:Box("Cake", "Icing", 0, 2.3 - i * 0.02, 0, 3.24, 0.42, 3.24, CREAM, { ry = i * 45 }) end
	k:Group("Mid", "Cake", 0, 2.5, 0)
	k:Disc("Mid", "Sponge", 0, 3.15, 0, 2.8, 1.4, TURQ)
	for i = 0, 1 do k:Box("Mid", "Icing", 0, 3.85 - i * 0.02, 0, 2.34, 0.4, 2.34, CREAM, { ry = i * 45 }) end
	k:Group("Top", "Mid", 0, 4.05, 0)
	k:Disc("Top", "Sponge", 0, 4.6, 0, 1.85, 1.2, YELLOW)
	for i = 0, 1 do k:Box("Top", "Icing", 0, 5.2 - i * 0.02, 0, 1.5, 0.36, 1.5, CREAM, { ry = i * 45 }) end

	local made = 0
	local function candle(tier, x, y, z, high)
		made += 1
		local g = k:Group("C" .. made, tier, x, y, z)
		k:Box(g, "Wax", x, y + high / 2, z, 0.3, high, 0.3, WAX[(made - 1) % 5 + 1], { ry = made * 31 })
		k:Box(g, "Flame", x, y + high + 0.2, z, 0.36, 0.36, 0.36, FLAME, { mat = NEON, rx = 45, rz = 35 })
	end
	candle("Top", 0, 5.35, 0, 1.25)
	k:Round(4, 0.62, function(_, _, x, z) candle("Top", x, 5.35, z, 0.95) end)
	k:Round(7, 1.18, function(_, _, x, z) candle("Mid", x, 4, z, 0.95) end)
	k:Round(8, 1.72, function(_, _, x, z) candle("Cake", x, 2.45, z, 0.95) end)
	k:Muzzle(0, 6.6, 0)
end
