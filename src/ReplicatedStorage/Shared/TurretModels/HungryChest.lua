-- The Hungry Chest (Legendary): a big old treasure chest on a heap of coins, its lid open: gold and gems... and teeth, a tongue and
-- two eyes in the dark behind them. A skull among the coins says the rest.
-- Groups: Head (all of the chest: turns) > Gold (what lies in it), TeethLow, Tongue, Lid (hinged at the back, built open: rx -OPEN
--   shuts it) > TeethUp, Eyes (in the dark under the lid).
local OPEN = 40 -- degrees the lid stands open at rest

return function(k)
	local C = k.C
	local WOOD, WOOD2, DARK = Color3.fromHex("a3622f"), Color3.fromHex("8a4f25"), Color3.fromHex("2a1620")
	local GOLD2, RED, RED2 = Color3.fromHex("f0b429"), Color3.fromHex("d63a4c"), Color3.fromHex("a82a3c")
	local neon = Enum.Material.Neon

	k:Box(nil, "Foot", 0, 0.36, 0, 3.7, 0.72, 3.7, C.DarkStone)
	k:Trim(0.36, 3.7, 3.7)
	-- the heap it sits on
	k:Box(nil, "Heap", 0, 0.92, 0, 3.7, 0.44, 3.6, C.Gold, { ry = 3, solid = true })
	k:Box(nil, "Heap", 0.1, 1.2, -0.05, 3.2, 0.4, 3.2, GOLD2, { ry = -8 })
	k:Disc(nil, "Coin", -1.35, 1.25, -1.6, 0.8, 0.16, C.Gold, { rx = 24, rz = 12 })
	k:Disc(nil, "Coin", 1.75, 1.24, -0.5, 0.75, 0.16, GOLD2, { rx = -15, rz = -28 })
	k:Box(nil, "Skull", 1.3, 1.5, -1.62, 0.78, 0.68, 0.62, C.Cream, { rz = 9 })
	k:Box(nil, "Jaw", 1.33, 1.12, -1.66, 0.5, 0.2, 0.5, C.Cream, { rz = 9 })
	k:Box(nil, "Socket", 1.13, 1.52, -1.95, 0.2, 0.22, 0.06, C.Ink, { rz = 9 })
	k:Box(nil, "Socket", 1.47, 1.57, -1.95, 0.2, 0.22, 0.06, C.Ink, { rz = 9 })

	k:Group("Head", nil, 0, 1.4, 0)
	k:Box("Head", "Side", 0, 1.95, 0, 3.7, 0.95, 2.7, WOOD2)
	k:Box("Head", "Side", 0, 2.95, 0, 3.84, 1.05, 2.8, WOOD)
	k:Box("Head", "Inside", 0, 3.5, 0, 3.4, 0.1, 2.4, DARK)
	k:Box("Head", "Band", 0, 3.36, 0, 4, 0.3, 2.94, C.Gold)
	k:Mirror(function(s)
		k:Box("Head", "Corner", s * 1.78, 2.4, -1.28, 0.46, 1.95, 0.46, C.Gold)
		k:Box("Head", "Corner", s * 1.78, 2.4, 1.28, 0.46, 1.95, 0.46, C.Gold)
	end)
	k:Group("Gold", "Head", 0, 3.5, 0)
	k:Box("Gold", "Gold", 0, 3.62, -0.1, 3.2, 0.36, 2.2, C.Gold, { ry = 3 })
	k:Box("Gold", "Gold", 0.3, 3.86, 0.1, 2, 0.34, 1.5, GOLD2, { ry = -12 })
	k:Box("Gold", "Gem", -1, 3.95, -0.85, 0.5, 0.5, 0.5, RED, { rx = 45, ry = 30 })
	k:Box("Gold", "Gem", 1.05, 3.92, -0.8, 0.46, 0.46, 0.46, C.Sky, { rx = 45, ry = 10 })
	k:Box("Gold", "Gem", 0.1, 3.9, -1, 0.4, 0.4, 0.4, C.Green, { rx = 45, ry = 50 })
	k:Group("TeethLow", "Head", 0, 3.45, -1.2)
	for i = -1.5, 1.5 do k:Box("TeethLow", "Tooth", i * 0.95, 3.52, -1.18, 0.78, 0.78, 0.3, C.White, { rz = 45 }) end
	k:Group("Tongue", "Head", 0, 3.7, -0.9)
	k:Box("Tongue", "Tongue", 0.25, 3.68, -1.25, 1.25, 0.24, 1.2, RED)
	k:Box("Tongue", "Tongue", 0.25, 3.05, -1.78, 1.25, 1.35, 0.24, RED)
	k:Box("Tongue", "Crease", 0.25, 3.1, -1.92, 0.16, 1, 0.06, RED2)

	-- The lid, built shut (y and z from its hinge) and turned open.
	local HY, HZ, open = 3.5, 1.35, math.rad(OPEN)
	k:Group("Lid", "Head", 0, HY, HZ, { rx = OPEN })
	local function lid(group, name, x, y, z, w, h, d, colour, o)
		o = o or {}
		o.rx = (o.rx or 0) + OPEN
		z -= HZ
		local cy, cz = HY + y * math.cos(open) - z * math.sin(open), HZ + y * math.sin(open) + z * math.cos(open)
		k:Box(group, name, x, cy, cz, w, h, d, colour, o)
	end
	lid("Lid", "Lid", 0, 0.45, 0, 3.84, 0.8, 2.8, WOOD)
	lid("Lid", "Lid", 0, 1.05, 0, 3.8, 0.5, 2.2, WOOD2)
	lid("Lid", "Lid", 0, 1.38, 0, 3.76, 0.3, 1.4, WOOD)
	lid("Lid", "Band", 0, 0.14, 0, 4, 0.3, 2.94, C.Gold)
	lid("Lid", "Palate", 0, -0.03, 0, 3.4, 0.1, 2.4, DARK)
	k:Mirror(function(s)
		lid("Lid", "Strap", s * 1.2, 0.55, 0, 0.46, 0.86, 2.96, C.Gold)
		lid("Lid", "Strap", s * 1.2, 1.1, 0, 0.46, 0.56, 2.34, C.Gold)
		lid("Lid", "Strap", s * 1.2, 1.44, 0, 0.46, 0.32, 1.5, C.Gold)
	end)
	lid("Lid", "Lock", 0, 0.3, -1.5, 0.95, 1, 0.3, C.Gold)
	lid("Lid", "Keyhole", 0, 0.34, -1.67, 0.26, 0.5, 0.06, C.Ink)
	k:Group("TeethUp", "Lid", 0, HY + 1.6, HZ - 1.7)
	for i = -1, 1, 2 do lid("TeethUp", "Tooth", i * 1.4, 0.02, -1.24, 0.9, 0.9, 0.3, C.White, { rz = 45 }) end
	k:Group("Eyes", "Lid", 0, 4.6, -0.1)
	k:Mirror(function(s)
		k:Box("Eyes", "Eye", s * 0.56, 4.66, -0.15, 0.86, 0.66, 0.3, C.Yellow, { mat = neon })
		k:Box("Eyes", "Pupil", s * 0.5, 4.58, -0.32, 0.32, 0.36, 0.06, C.Ink)
	end)
	k:Muzzle(0, 4.2, -1.4)
end
