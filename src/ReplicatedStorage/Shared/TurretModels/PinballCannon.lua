-- The Pinball Cannon (Legendary): a pinball table on your wall. A fat red cannon with a chrome spring and a plunger stands on its
-- playfield, two white flippers in front, bumpers like toadstools at its sides, and behind it the tall painted back board with
-- a gold star and five bulbs on top that light up with every few bounces.
-- Groups: Head (all of it turns) > Barrel (tips, kicks back) > Plunger (with the spring; is pulled back);
--   FlipL, FlipR (slap up); Ball (rolls about on the table while it is home); CapL, CapR (the little bumpers' caps); Star.
return function(k)
	local C = k.C
	local RED, RED2, NIGHT, NIGHT2 = Color3.fromHex("e63a3a"), Color3.fromHex("bb2530"), Color3.fromHex("2f3a8f"), Color3.fromHex("222b6e")
	local GOLD, CREAM, TEAL, STEEL = Color3.fromHex("ffc93a"), Color3.fromHex("fff3df"), Color3.fromHex("2fb8a8"), Color3.fromHex("dfe7f2")

	k:Box(nil, "Foot", 0, 0.36, 0, 3.7, 0.72, 3.7, C.DarkWood)
	k:Trim(0.36, 3.7, 3.7)

	k:Group("Head", nil, 0, 0.8, 0)
	-- the table, higher at the back
	k:Box("Head", "Cabinet", 0, 1.25, 0, 4.3, 1.1, 4, NIGHT)
	k:Box("Head", "Stripe", 0, 1.25, -2.02, 4.32, 0.36, 0.06, GOLD)
	k:Mirror(function(s) k:Box("Head", "Stripe", s * 2.16, 1.25, 0, 0.06, 0.36, 4, GOLD) end)
	k:Box("Head", "Field", 0, 1.98, -0.05, 3.9, 0.36, 3.9, TEAL, { rx = -7 })
	k:Mirror(function(s)
		k:Box("Head", "Rail", s * 2.05, 2.15, -0.05, 0.36, 0.62, 4.1, C.Wood, { rx = -7 })
		-- its toadstools
		k:Disc("Head", "Stem", s * 1.42, 2.4, 0.1, 0.66, 0.5, CREAM)
		local c = k:Group(s > 0 and "CapR" or "CapL", "Head", s * 1.42, 2.6, 0.1)
		k:Disc(c, "Cap", s * 1.42, 2.78, 0.1, 1.1, 0.34, s > 0 and RED or C.Blue)
		k:Disc(c, "Knob", s * 1.42, 3, 0.1, 0.62, 0.16, GOLD)
		-- its flippers, hinged at the sides
		local f = k:Group(s > 0 and "FlipR" or "FlipL", "Head", s * 1.6, 2.2, -1.2)
		k:Disc(f, "Hinge", s * 1.6, 2.2, -1.2, 0.84, 0.66, RED)
		k:Box(f, "Rubber", s * 0.98, 2.2, -1.5, 1.62, 0.34, 0.62, RED, { ry = s * -26 })
		k:Box(f, "Flipper", s * 0.98, 2.24, -1.5, 1.66, 0.4, 0.42, CREAM, { ry = s * -26 })
	end)
	k:Group("Ball", "Head", 0, 2.5, -1.2)
	k:Ball("Ball", "Steel", 0, 2.5, -1.2, 0.95, STEEL, { refl = 0.35 })

	-- the back board
	k:Box("Head", "Board", 0, 4.4, 1.85, 4.5, 4.6, 0.5, NIGHT2)
	k:Box("Head", "Frame", 0, 6.8, 1.85, 4.9, 0.44, 0.8, GOLD)
	k:Mirror(function(s)
		k:Box("Head", "Frame", s * 2.25, 4.5, 1.85, 0.4, 4.7, 0.76, GOLD)
		k:Box("Head", "Frame", s * 1.3, 7.2, 1.85, 1.9, 0.42, 0.6, RED, { rz = s * -16 })
	end)
	k:Box("Head", "Frame", 0, 7.45, 1.8, 0.95, 0.95, 0.66, GOLD, { rz = 45 })
	k:Group("Star", "Head", 0, 5.3, 1.5)
	for i = 0, 1 do k:Box("Star", "Rays", 0, 5.3, 1.56 - i * 0.05, 2.1, 2.1, 0.14, GOLD, { rz = i * 45 }) end
	k:Disc("Star", "Middle", 0, 5.3, 1.42, 1.3, 0.12, RED, { axis = "Z" })
	-- (your side of it: you mostly see it from behind)
	for i = 0, 1 do k:Box("Head", "Rays", 0, 4.7, 2.1 + i * 0.04, 2.3, 2.3, 0.14, i == 0 and GOLD or RED, { rz = i * 45 }) end
	for i = 1, 5 do
		local x = i - 3
		k:Ball("Head", "Bulb" .. i, x * 0.98, x == 0 and 8.3 or 7.75 - 0.27 * math.abs(x), 1.85, 0.66, CREAM)
	end

	-- the cannon, its nose a little up
	k:Mirror(function(s) k:Box("Head", "Cheek", s * 0.98, 3.2, 0, 0.34, 2, 1.4, GOLD) end)
	k:Group("Barrel", "Head", 0, 4.1, 0)
	local UP = 8
	local function ring(group, name, t, across, long, colour) -- (t studs forward along it)
		return k:Disc(group, name, 0, 4.1 + t * 0.139, -t * 0.99, across, long, colour, { axis = "Z", rx = UP })
	end
	ring("Barrel", "Tube", 1.05, 1.8, 2.5, RED)
	ring("Barrel", "Band", 0.05, 2, 0.42, GOLD)
	ring("Barrel", "Band", 1.2, 1.94, 0.34, CREAM)
	ring("Barrel", "Rim", 2.45, 2.3, 0.6, GOLD)
	ring("Barrel", "Hole", 2.76, 1.6, 0.06, C.Ink)
	-- its spring and the plunger that is pulled
	k:Group("Plunger", "Barrel", 0, 4.05, 0.3)
	for i = 0, 2 do ring("Plunger", "Coil", -0.36 - i * 0.28, 1.3, 0.13, STEEL) end
	ring("Plunger", "Rod", -0.65, 0.55, 0.9, C.DarkIron)
	ring("Plunger", "Knob", -1.2, 1, 0.3, RED2)
	k:Muzzle(0, 4.5, -2.8)
end
