-- Snowball Roller (Rare): a blue toboggan chute with a snowball held by a gate at the top and a snowman in a top hat who
-- lets it go. Painted wood on cut stone.
-- Groups: Head (chute, ball and snowman turn to the target) > Ball (the next ball; grows back after a throw), Gate (lifts),
--   Man (leans) > Arms (pull and shove).
return function(k)
	local C = k.C
	local BLUE, BLUE2 = C.Blue, C.DarkBlue
	local CARROT, HAT, SCARF = Color3.fromHex("ff8a2b"), Color3.fromHex("33323d"), C.Red
	local SLOPE = 24 -- degrees

	k:Slab(nil, "Foot", 0, 0.5, 0, 3.7, 1, 3.7, C.Stone)
	k:Trim(0.42, 3.7, 3.7)
	k:Disc(nil, "Turntable", 0, 1.1, 0, 3.1, 0.24, C.Wood)

	k:Group("Head", nil, 0, 1.2, 0)
	-- the frame
	k:Mirror(function(s)
		k:Box("Head", "Post", s * 1, 2.2, 1.35, 0.4, 2.1, 0.4, C.Wood)
		k:Box("Head", "Post", s * 1, 1.6, -0.7, 0.36, 0.9, 0.36, C.Wood)
	end)
	-- the chute: slopes down to the front
	k:Box("Head", "Chute", 0, 2.35, -0.55, 1.9, 0.3, 4.3, BLUE, { rx = -SLOPE })
	k:Box("Head", "Slide", 0, 2.53, -0.55, 1.45, 0.1, 4.3, C.Snow, { rx = -SLOPE })
	k:Mirror(function(s)
		k:Box("Head", "Rail", s * 1.02, 2.65, -0.55, 0.3, 0.8, 4.4, BLUE2, { rx = -SLOPE })
		k:Box("Head", "RailSnow", s * 1.02, 3.1, -0.4, 0.4, 0.2, 3.9, C.Snow, { rx = -SLOPE })
		k:Box("Head", "Icicle", s * 1.02, 1.05, -2.35, 0.18, 0.5, 0.18, C.Ice)
	end)

	k:Group("Ball", "Head", 0, 3.35, -0.55)
	k:Lump("Ball", "Snowball", 0, 3.35, -0.55, 1.75, C.Snow)
	k:Group("Gate", "Head", 1.2, 2.5, -1.6)
	k:Box("Gate", "Bar", 0, 2.5, -1.6, 2.6, 0.34, 0.28, C.Red)

	-- the snowman, on a step behind the ball
	k:Slab("Head", "Step", 0, 3, 1.4, 2.56, 0.4, 1.2, C.Wood)
	k:Group("Man", "Head", 0, 3.2, 1.4)
	k:Box("Man", "Belly", 0, 3.8, 1.4, 1.5, 0.95, 1.1, C.Snow)
	k:Box("Man", "Belly", 0, 3.8, 1.4, 1.2, 1.2, 1.3, C.Snow)
	k:Box("Man", "Face", 0, 4.95, 1.35, 1.2, 1, 1.05, C.Snow)
	k:Box("Man", "Scarf", 0, 4.45, 1.35, 1.32, 0.3, 1.25, SCARF)
	k:Box("Man", "ScarfEnd", 0.42, 4.1, 0.7, 0.34, 0.66, 0.16, SCARF, { rz = 8 })
	k:Box("Man", "Carrot", 0, 4.92, 0.5, 0.24, 0.24, 0.85, CARROT)
	k:Mirror(function(s)
		k:Box("Man", "Eye", s * 0.3, 5.18, 0.8, 0.22, 0.26, 0.08, C.Ink)
	end)
	k:Box("Man", "Grin", 0, 4.68, 0.8, 0.5, 0.1, 0.06, C.Ink)
	k:Box("Man", "Brim", 0, 5.52, 1.35, 1.6, 0.16, 1.45, HAT, { rz = -5 })
	k:Box("Man", "HatBand", 0.02, 5.7, 1.35, 1.1, 0.26, 1.1, SCARF, { rz = -5 })
	k:Box("Man", "Hat", 0.05, 6.15, 1.35, 1.02, 0.75, 1.02, HAT, { rz = -5 })
	k:Group("Arms", "Man", 0, 4.1, 1.3)
	k:Mirror(function(s)
		k:Box("Arms", "Arm", s * 0.95, 4.15, 0.75, 0.2, 0.2, 1.3, C.DarkWood, { ry = s * 12, rx = 4 })
		k:Box("Arms", "Mitten", s * 0.8, 4.18, 0.1, 0.4, 0.4, 0.4, SCARF)
	end)
	k:Muzzle(0, 1.9, -2.6)
end
