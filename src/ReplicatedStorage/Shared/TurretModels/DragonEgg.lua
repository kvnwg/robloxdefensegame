-- The Dragon Egg (Celestial): a red egg with gold spots, taller than you, hot enough to glow at the seam, in a nest of burnt
-- branches on a heap of gold with a stolen crown in it. The dragon that comes out of it is a prop of its show (TurretShows.DragonEgg).
-- Groups: Egg (rocks; its lower half stays as the hatchling's bowl) > Peek (two eyes in the dark, under the lid), Lid (the upper half: lifts, and is
--   the hatchling's hat).
return function(k)
	local C = k.C
	local SHELL = { Color3.fromHex("e2402f"), Color3.fromHex("d63a2b") }
	local SPOT, HOT, DARK = Color3.fromHex("ffc83d"), Color3.fromHex("ff9d2e"), Color3.fromHex("4a1620")
	local BURNT = { Color3.fromHex("5b3a22"), Color3.fromHex("4b2f1c"), Color3.fromHex("6b4527") }
	local GOLD = { Color3.fromHex("f4c045"), Color3.fromHex("e5a92f") }

	k:Slab(nil, "Rock", 0, 0.36, 0, 3.7, 0.72, 3.7, C.DarkStone, { cap = Color3.fromHex("8f8a84") })
	k:Trim(0.36, 3.7, 3.7)
	k:Disc(nil, "Gold", 0, 0.95, 0, 3.5, 0.5, GOLD)
	k:Round(8, 1.45, function(i, a, x, z)
		k:Box(nil, "Branch", x, 1.22 + 0.14 * (i % 2), z, 2.1, 0.42, 0.42, BURNT, { ry = a + (i % 2 == 0 and 12 or -10), rz = i % 2 == 0 and 14 or -12 })
	end)
	-- the loot: coins sliding out of the nest, a crown hung on a branch
	k:Disc(nil, "Coin", -1.25, 1.02, -1.72, 0.8, 0.14, SPOT, { rx = 62, ry = 20 })
	k:Disc(nil, "Coin", -0.55, 0.86, -1.82, 0.72, 0.14, GOLD, { rx = 30, ry = -10 })
	k:Disc(nil, "Coin", 1.8, 0.95, 0.1, 0.8, 0.14, SPOT, { rz = -50 })
	k:Tilt(1.2, 1.45, -1.55, 12, 0, -22)
	k:Disc(nil, "Crown", 1.2, 1.4, -1.55, 0.95, 0.3, SPOT)
	for i = -1, 1 do k:Box(nil, "Crown", 1.2 + i * 0.3, 1.66, -1.85 + 0.12 * math.abs(i), 0.24, 0.34, 0.14, SPOT, { rz = 45 }) end
	k:Tilt()

	-- the shell in rings, so it is round from every side: { y, height, across }
	local function rings(g, list)
		for _, r in ipairs(list) do k:Disc(g, "Shell", 0, r[1], 0, r[3], r[2], SHELL[1]) end
	end
	-- a spot lies on the shell: a = degrees round it (0 = the front), r = how far out, lean = how far the shell leans in there
	local function spot(g, a, y, r, size, lean)
		local x, z = -math.sin(math.rad(a)) * r, -math.cos(math.rad(a)) * r
		k:Turn(x, y, z, a)
		k:Box(g, "Spot", x, y, z, size, size, 0.2, SPOT, { rx = lean })
		k:Tilt()
	end
	k:Group("Egg", nil, 0, 1.2, 0)
	rings("Egg", { { 1.4, 0.4, 2.2 }, { 1.78, 0.4, 2.75 }, { 2.16, 0.4, 3.1 }, { 2.62, 0.56, 3.32 }, { 3.18, 0.6, 3.38 } })
	k:Disc("Egg", "Seam", 0, 3.52, 0, 3.18, 0.14, HOT, { glow = true })
	for _, c in ipairs({ { 0.1, 3.28, 0.5, 24 }, { 0.08, 2.86, 0.52, -28 }, { -0.3, 3.02, 0.46, 58 }, { 0.42, 2.7, 0.4, -64 } }) do
		k:Box("Egg", "Crack", c[1], c[2], -1.68, 0.14, c[3], 0.1, HOT, { glow = true, rz = c[4] })
	end
	k:Group("Peek", "Egg", 0, 3.7, -0.9)
	k:Box("Peek", "Dark", 0, 3.75, -0.5, 2, 0.9, 1.3, DARK)
	k:Mirror(function(s) k:Box("Peek", "PeekEye", s * 0.42, 3.95, -1.16, 0.42, 0.42, 0.08, SPOT, { glow = true }) end)
	k:Group("Lid", "Egg", 0, 3.6, 1.1)
	rings("Lid", { { 3.84, 0.5, 3.3 }, { 4.3, 0.44, 3.06 }, { 4.72, 0.42, 2.68 }, { 5.1, 0.36, 2.14 }, { 5.42, 0.3, 1.4 } })
	spot("Egg", 34, 2.5, 1.66, 0.62, -6)
	spot("Egg", -40, 2.25, 1.58, 0.5, -10)
	spot("Egg", 100, 2.8, 1.68, 0.66, 0)
	spot("Egg", -112, 3, 1.68, 0.56, 0)
	spot("Lid", -18, 4.2, 1.56, 0.66, 10)
	spot("Lid", 42, 4.62, 1.38, 0.46, 24)
	spot("Lid", -92, 4.3, 1.54, 0.6, 10)
	spot("Lid", 118, 4.05, 1.62, 0.6, 6)
	k:Muzzle(0, 5.4, 0)
end
