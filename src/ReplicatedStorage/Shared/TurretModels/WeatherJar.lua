-- The Weather Jar (Celestial): four jars of weather on a brass tray (hail, snow, wind, thunder), under a blue and white umbrella as
-- big as a tent, because somebody has to stay dry. The chosen jar turns to the front and its cork flies up.
-- Groups: Tray (turns: Hail in front at rest, then every quarter turn to the left the next one) > Cork1 to Cork4, Stuff1 to Stuff4
--   (what is in them); Umbrella (about its pole). The cloud is a prop of its show.
return function(k)
	local C = k.C
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local BLUE, WHITE, NAVY = Color3.fromHex("2f86e0"), Color3.fromHex("ffffff"), Color3.fromHex("27407c")
	local CORK, ICE = Color3.fromHex("c48a52"), Color3.fromHex("a8ecff")
	local GLASS = { Color3.fromHex("8fe0ff"), Color3.fromHex("a9b8ff"), Color3.fromHex("8af0c4"), Color3.fromHex("c49bff") }

	local KIND = { Color3.fromHex("2fa6f0"), Color3.fromHex("7f9cff"), Color3.fromHex("22c08a"), Color3.fromHex("8a4df0") } -- (the colours of its card)

	k:Slab(nil, "Step", 0, 0.36, 0, 3.7, 0.72, 3.7, NAVY, { cap = Color3.fromHex("5f8fe0") })
	k:Trim(0.36, 3.7, 3.7)

	k:Group("Tray", nil, 0, 0.72, 0)
	k:Disc("Tray", "Tray", 0, 0.9, 0, 3.64, 0.36, GOLD)
	for i = 1, 4 do
		local a = math.rad((i - 1) * 90)
		local x, z = math.sin(a) * 1.02, -math.cos(a) * 1.02 -- (1 = the front, 2 = its right)
		k:Disc("Tray", "Glass", x, 1.96, z, 1.44, 1.76, GLASS[i], { transp = 0.7 })
		k:Disc("Tray", "Band", x, 1.24, z, 1.52, 0.3, KIND[i])
		k:Disc("Tray", "Rim", x, 2.92, z, 1.06, 0.26, KIND[i])
		local c = k:Group("Cork" .. i, "Tray", x, 2.95, z)
		k:Disc(c, "Cork", x, 3.2, z, 0.8, 0.5, CORK)
		local g = k:Group("Stuff" .. i, "Tray", x, 1.9, z)
		if i == 1 then
			k:Ball(g, "Ice", x - 0.2, 1.42, z - 0.18, 0.66, WHITE)
			k:Ball(g, "Ice", x + 0.26, 1.6, z + 0.1, 0.6, ICE)
			k:Ball(g, "Ice", x - 0.04, 2.1, z - 0.05, 0.54, WHITE)
		elseif i == 2 then
			k:Disc(g, "Snow", x, 1.3, z, 1.16, 0.44, WHITE)
			for r = 0, 2 do k:Box(g, "Flake", x, 2.05, z, 0.16, 0.92, 0.92 * 0.18, WHITE, { rx = r * 60 }) end
		elseif i == 3 then
			for r = 0, 2 do k:Disc(g, "Swirl", x + 0.08 * (r - 1), 1.4 + r * 0.46, z, 0.55 + r * 0.24, 0.2, r == 1 and WHITE or Color3.fromHex("3fc996")) end
		else
			k:Box(g, "Dark", x, 2.32, z, 0.96, 0.5, 0.8, Color3.fromHex("463a7c"))
			k:Box(g, "Bolt", x - 0.02, 1.86, z + 0.08, 0.2, 0.62, 0.2, C.Yellow, { glow = true, rx = 26 })
			k:Box(g, "Bolt", x - 0.02, 1.42, z - 0.08, 0.2, 0.62, 0.2, C.Yellow, { glow = true, rx = 26 })
		end
	end

	k:Box(nil, "Pole", 0, 2.95, 0, 0.3, 4.2, 0.3, GOLD)
	k:Group("Umbrella", nil, 0, 4.9, 0)
	for i, w in ipairs({ 4.3, 3.4, 2.4, 1.3 }) do k:Disc("Umbrella", "Shade", 0, 4.76 + i * 0.27, 0, w, 0.32, i % 2 == 0 and WHITE or BLUE) end
	k:Round(8, 1.98, function(i, a, x, z) k:Box("Umbrella", "Frill", x, 4.76, z, 1.3, 0.46, 0.16, i % 2 == 0 and WHITE or BLUE, { ry = a }) end)
	k:Ball("Umbrella", "Knob", 0, 6.18, 0, 0.56, GOLD)
	k:Muzzle(0, 3.4, -1)
end
