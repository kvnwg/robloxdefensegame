-- Grave Digger (Mythic): a hunched giant in a long coat and a crooked top hat, with a shovel as tall as he is. Round his boots his
-- graveyard: a railing with golden tips, two crooked stones, and an open grave with green light in it and a hand that wants out.
-- Groups: Head (he turns) > Bust (leans from the hips) > Face (hat and all); ArmL, ArmR (Y runs along the arm: s:Reach); Shovel (Y runs
--   up the shaft to the blade, about where his right hand holds it); Bone (the hand in the grave); Crow.
return function(k)
	local C = k.C
	local COAT, COAT2 = Color3.fromHex("6a5cc0"), Color3.fromHex("8071d6")
	local HAT, BONE = Color3.fromHex("57507c"), Color3.fromHex("f4f0dc")
	local GHOST = Color3.fromHex("6dffa6")
	local STONE = { Color3.fromHex("aab3c0"), Color3.fromHex("bcc4d0") }
	local GOLD = { Color3.fromHex("f0bd4a"), Color3.fromHex("ffd35f") }
	local SKIN = Color3.fromHex("dfe3b4")

	k:Slab(nil, "Soil", 0, 0.36, 0, 3.7, 0.72, 3.7, Color3.fromHex("7a5134"), { cap = Color3.fromHex("6fa548") })
	k:Trim(0.36, 3.7, 3.7)
	-- the railing at the back
	k:Mirror(function(s)
		k:Box(nil, "Rail", s * 1.55, 1.75, 1.62, 0.24, 2.1, 0.24, C.Iron)
		k:Box(nil, "RailTip", s * 1.55, 2.95, 1.62, 0.36, 0.36, 0.36, GOLD, { rz = 45, ry = 45 })
	end)
	k:Box(nil, "Rail", 0, 2.3, 1.62, 3.1, 0.2, 0.18, C.Iron)
	-- his crow
	k:Group("Crow", nil, -1.55, 3.12, 1.62)
	k:Box("Crow", "CrowBody", -1.55, 3.42, 1.62, 0.44, 0.5, 0.8, C.Ink, { rx = 18 })
	k:Box("Crow", "CrowHead", -1.55, 3.84, 1.32, 0.38, 0.38, 0.42, C.Ink)
	k:Box("Crow", "CrowBeak", -1.55, 3.8, 1, 0.16, 0.16, 0.34, C.Yellow)
	-- the stones
	k:Box(nil, "Stone", 1.3, 1.45, 0.75, 1.05, 1.5, 0.4, STONE, { rz = -9, ry = -12 })
	k:Disc(nil, "Stone", 1.41, 2.2, 0.75, 1.05, 0.4, STONE, { axis = "Z", rz = -9, ry = -12 })
	k:Box(nil, "StoneFace", 1.37, 2.02, 0.5, 0.62, 0.17, 0.08, C.Ink, { rz = -9, ry = -12 })
	k:Box(nil, "StoneFace", 1.34, 1.84, 0.5, 0.17, 0.92, 0.08, C.Ink, { rz = -9, ry = -12 })
	k:Box(nil, "Stone", -1.5, 1.15, 0.7, 0.8, 0.95, 0.36, STONE, { rz = 14, ry = 16 })
	-- the open grave, and who lies in it
	k:Box(nil, "Grave", 0.95, 0.76, -1.15, 1.5, 0.12, 1.1, Color3.fromHex("2f2130"))
	k:Box(nil, "GraveLight", 0.95, 0.8, -1.15, 1.12, 0.12, 0.74, GHOST, { glow = true })
	k:Group("Bone", nil, 0.98, 0.82, -1.15)
	k:Box("Bone", "BoneArm", 0.98, 1.08, -1.15, 0.24, 0.6, 0.24, BONE)
	k:Box("Bone", "BoneHand", 0.98, 1.5, -1.15, 0.5, 0.34, 0.24, BONE)
	for i = -1, 1 do k:Box("Bone", "BoneHand", 0.98 + i * 0.2, 1.8 - 0.05 * math.abs(i), -1.15 - 0.05, 0.14, 0.42, 0.18, BONE, { rz = -i * 12 }) end

	-- him
	local x, z = -0.35, 0.05
	k:Group("Head", nil, x, 0.72, z)
	k:Mirror(function(s) k:Box("Head", "Boot", x + s * 0.48, 0.98, z - 0.14, 0.7, 0.52, 1.1, C.DarkWood) end)
	k:Box("Head", "Coat", x, 1.95, z + 0.1, 1.95, 1.6, 1.3, COAT)
	k:Group("Bust", "Head", x, 2.5, z + 0.1)
	k:Box("Bust", "Coat", x, 3.2, z - 0.05, 2.35, 1.35, 1.6, COAT2, { rx = -14 })
	for i = 0, 1 do k:Box("Head", "Button", x, 1.75 + i * 0.6, z - 0.58, 0.24, 0.24, 0.1, GOLD) end
	k:Group("Face", "Bust", x, 3.8, z - 0.5)
	k:Box("Face", "Skull", x, 4.2, z - 0.75, 1.25, 1.1, 1.15, SKIN)
	k:Box("Face", "Nose", x, 4.02, z - 1.5, 0.4, 0.42, 0.62, Color3.fromHex("ff9f8a"), { rx = -10 })
	k:Box("Face", "Beard", x, 3.6, z - 1.05, 1.36, 0.6, 0.9, C.White)
	k:Mirror(function(s) k:Box("Face", "Eye", x + s * 0.34, 4.36, z - 1.34, 0.26, 0.26, 0.08, GHOST, { glow = true }) end)
	k:Box("Face", "Brow", x, 4.6, z - 1.36, 1.1, 0.17, 0.18, C.White)
	k:Disc("Face", "Brim", x, 4.8, z - 0.7, 2.2, 0.18, HAT, { rz = 5 })
	k:Disc("Face", "Hat", x + 0.03, 5.6, z - 0.66, 1.3, 1.5, HAT, { rz = 5 })
	k:Disc("Face", "HatBand", x, 5.05, z - 0.69, 1.38, 0.34, GOLD, { rz = 5 })

	-- something long from a to b: its middle, its length, and how it is turned (Y along it)
	local function along(a, b)
		local d = Vector3.new(b[1] - a[1], b[2] - a[2], b[3] - a[3])
		local u = d.Unit
		return d.Magnitude, { rx = math.deg(math.atan2(u.Z, u.Y)), rz = -math.deg(math.asin(u.X)) }, function(t) return a[1] + d.X * t, a[2] + d.Y * t, a[3] + d.Z * t end
	end
	-- the shovel, held across him, the blade beside his hat
	local low, top = { x - 0.75, 1.75, z - 1.45 }, { x + 1.85, 4.55, z - 1.15 }
	local long, turn, at = along(low, top)
	local gx, gy, gz = at(0.62)
	k:Group("Shovel", "Head", gx, gy, gz, turn)
	local function part(name, t, w, h, d, c, more)
		local px, py, pz = at(t)
		local o = { rx = turn.rx, rz = turn.rz + (more or 0) }
		k:Box("Shovel", name, px, py, pz, w, h, d, c, o)
	end
	part("Shaft", 0.5, 0.26, long, 0.26, C.PaleWood)
	part("Grip", 0, 0.95, 0.26, 0.3, C.Red)
	part("Collar", 1.02, 0.44, 0.6, 0.44, GOLD)
	part("Blade", 1.3, 1.6, 1.5, 0.2, C.Steel)
	part("BladeTip", 1.49, 1.12, 1.12, 0.18, C.Steel, 45)
	part("BladeRib", 1.26, 0.26, 1.5, 0.32, C.Iron)
	-- his arms, to where they hold it
	for _, h in ipairs({ { "ArmR", 1, 0.62 }, { "ArmL", -1, 0.14 } }) do
		local from = { x + h[2] * 1.2, 3.35, z - 0.3 }
		local hx, hy, hz = at(h[3])
		local l, turned, p = along(from, { hx, hy, hz })
		k:Group(h[1], "Head", from[1], from[2], from[3], turned)
		local ax, ay, az = p(0.42)
		k:Box(h[1], "Sleeve", ax, ay, az, 0.66, l * 0.9, 0.66, COAT, turned)
		k:Box(h[1], "Hand", hx, hy, hz, 0.56, 0.5, 0.56, SKIN, turned)
	end
	k:Muzzle(x, 3.2, z - 2)
end
