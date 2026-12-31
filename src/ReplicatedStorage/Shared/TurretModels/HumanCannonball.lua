-- The Human Cannonball (Epic): a stunt show's cannon, blue with white bands and gold stars, on big red wheels, pointing at the sky. A
-- yellow crash-test dummy in a helmet and goggles sits in its mouth and holds on to the rim.
-- Groups: Head (turns) > Barrel (tips, kicks back) > Dummy (climbs up, ducks, is away while it flies) > ArmL, ArmR; Fuse (its spark).
return function(k)
	local C = k.C
	local BLUE, BLUE2, SKIN, SKIN2 = Color3.fromHex("3466d6"), Color3.fromHex("264fae"), Color3.fromHex("ffce3a"), Color3.fromHex("eeb520")
	local RED, WHITE, RIM = Color3.fromHex("e0453a"), Color3.fromHex("fbf6ea"), Color3.fromHex("ffd66b")
	local UP, LIE = 40, math.rad(40) -- degrees it points up
	-- a point on the barrel's middle line, t studs from its back end
	local function on(t, side) return side or 0, 2.35 + t * math.sin(LIE), 1.05 - t * math.cos(LIE) end
	local function ring(group, name, t, across, thick, colour)
		local x, y, z = on(t)
		return k:Disc(group, name, x, y, z, across, thick, colour, { axis = "Z", rx = UP })
	end

	-- a ring stage with bulbs, two steps
	k:Slab(nil, "Foot", 0, 0.42, 0, 3.7, 0.84, 3.7, C.DarkBlue)
	k:Trim(0.36, 3.7, 3.7)
	k:Disc(nil, "Stage", 0, 0.98, 0, 3.4, 0.3, RED)
	k:Disc(nil, "StageTop", 0, 1.14, 0, 3, 0.12, C.Cream)

	k:Group("Head", nil, 0, 1.2, 0.1)
	k:Box("Head", "Axle", 0, 2, 0.35, 3.5, 0.45, 0.45, C.Gold)
	k:Mirror(function(s)
		k:Disc("Head", "Tyre", s * 1.7, 2, 0.35, 2.4, 0.26, C.Gold, { axis = "X" })
		k:Disc("Head", "Wheel", s * 1.74, 2, 0.35, 2, 0.3, RED, { axis = "X" })
		k:Disc("Head", "Wheel", s * 1.78, 2, 0.35, 1.4, 0.34, WHITE, { axis = "X" })
		for i = 0, 1 do k:Box("Head", "Hub", s * 1.95, 2, 0.35, 0.14, 0.62, 0.62, BLUE, { rx = i * 45 }) end
		k:Box("Head", "Cheek", s * 1.25, 2.1, 0.2, 0.36, 1.4, 1.9, BLUE2)
	end)

	k:Group("Barrel", "Head", 0, 2.6, 0.5)
	ring("Barrel", "Breech", -0.1, 2, 0.6, C.Gold)
	ring("Barrel", "Tube", 1.1, 2.4, 2, BLUE)
	ring("Barrel", "Tube", 3.05, 2.2, 2.1, BLUE)
	ring("Barrel", "Band", 0.7, 2.5, 0.42, WHITE)
	ring("Barrel", "Band", 2.15, 2.5, 0.42, WHITE)
	ring("Barrel", "Band", 3.45, 2.32, 0.42, WHITE)
	ring("Barrel", "Rim", 4.2, 2.75, 0.5, RIM)
	ring("Barrel", "Hole", 4.47, 2.1, 0.06, C.Ink)
	-- a star on either side
	k:Mirror(function(s)
		local x, y, z = on(1.42, s * 1.2)
		for i = 0, 1 do k:Box("Barrel", "Star", x, y, z, 0.12, 0.8, 0.8, RIM, { rx = UP + i * 45 }) end
	end)
	k:Group("Fuse", "Barrel", on(-0.4))
	k:Box("Fuse", "Fuse", 0, 2.35, 1.75, 0.16, 0.7, 0.16, WHITE, { rx = 24 })
	k:Box("Fuse", "Spark", 0, 2.72, 1.92, 0.36, 0.36, 0.36, Color3.fromHex("ff8a2b"), { mat = Enum.Material.Neon, rx = 45, rz = 45 })

	-- the dummy: out to its armpits
	k:Group("Dummy", "Barrel", on(4))
	local function part(name, t, up, x, w, h, d, colour, o)
		-- (t along the barrel, `up` studs towards its upper side)
		local _, y, z = on(t)
		o = o or {}
		o.rx = UP - 90 + (o.rx or 0)
		return k:Box(o.group or "Dummy", name, x, y + up * math.cos(LIE), z + up * math.sin(LIE), w, h, d, colour, o)
	end
	part("Chest", 4.7, 0, 0, 1.25, 1, 0.95, SKIN)
	part("Mark", 4.85, -0.5, 0, 0.55, 0.55, 0.06, C.Ink)
	-- (its head up, to see where it is going)
	local hy, hz = 6.05, -2.95
	k:Box("Dummy", "Skull", 0, hy, hz, 1.35, 1.35, 1.25, SKIN)
	k:Box("Dummy", "Helmet", 0, hy + 0.62, hz + 0.08, 1.62, 0.62, 1.55, WHITE)
	k:Box("Dummy", "Helmet", 0, hy + 0.2, hz + 0.42, 1.64, 1.1, 0.9, WHITE)
	k:Box("Dummy", "Stripe", 0, hy + 0.66, hz + 0.08, 0.42, 0.66, 1.63, RED)
	k:Box("Dummy", "Goggles", 0, hy + 0.08, hz - 0.62, 1.45, 0.56, 0.16, C.Ink)
	k:Box("Dummy", "Grin", 0, hy - 0.42, hz - 0.62, 0.8, 0.26, 0.08, C.Ink)
	k:Box("Dummy", "Teeth", 0, hy - 0.38, hz - 0.66, 0.66, 0.12, 0.06, WHITE)
	k:Mirror(function(s)
		k:Box("Dummy", "Glass", s * 0.36, hy + 0.08, hz - 0.72, 0.54, 0.4, 0.08, C.Ice)
		local a = k:Group(s > 0 and "ArmR" or "ArmL", "Dummy", on(4.95, s * 0.7))
		part("Arm", 4.85, -0.25, s * 0.95, 0.4, 0.4, 1.1, SKIN2, { group = a, rx = 12 })
		part("Glove", 4.62, -0.85, s * 1.0, 0.56, 0.56, 0.5, RED, { group = a, rx = 12 })
	end)
	local _, y, z = on(5)
	k:Muzzle(0, y, z)
end
