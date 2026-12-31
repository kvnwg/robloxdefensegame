-- Wobbly Tube Man: an inflatable tube man on a fan. He flops about and his arms, which stretch as far as they have to, come
-- down on the monsters round him: on the nearest, then on just anybody. Act: Services.Acts.TubeMan.
return {
	Id = "TubeMan", Name = "Wobbly Tube Man", Category = "Turret", Chance = 2, World = nil,
	Description = "Flops about and slaps everything round him. Mostly by accident.",
	Color = Color3.fromRGB(240, 92, 48),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Slaps", Blurb = "His arms stretch and slap whoever is under them",
		Every = 0.8, Range = 28, Full = 3,
		Tags = {
			{ Key = "Slap", Label = "SLAPS", Color = "Orange", Detail = "Each arm comes down flat and hits everything under it" },
		},
		-- its own numbers
		Swing = 0.24, -- seconds an arm takes to come down
		Arm = 8,      -- studs of arm that land flat on the ground, the hand at the monster
		Width = 3,    -- how wide an arm hits
		Wild = 3,     -- every so many slaps goes to anybody in reach, wherever that is
		-- piloted (Data.Piloting): he is swung left and right like a swing you pump; an arm slaps whoever is on that side
		Pilot = {
			Pointer = "Lever", Keys = { Move = "LEFT - RIGHT" },
			Crowd = 1.07,           -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 8.5, Y = 0.7, Z = 0.4 }, -- well out of the way: he leans over there and throws his arms about
			Word = { X = 0.27, Y = 0.56 }, -- beside him, on the free side
			Over = 0.3,           -- the lever this far over: he goes to that side
			Swing = 0.3, SwingQuick = 0.22, -- seconds until the arm is down; with the best swing
			Early = 0.07,         -- turned round more than this before the arm is down: a knot
			InTime = 0.34,        -- turned round within this after it: in time
			Knot = 0.55,          -- seconds he is tied up
			Arm = 8, ArmMost = 13, Width = 3.4, WidthMost = 6, -- the arm that lies flat: at first, and with the best swing
			Side = 100, Middle = 8, -- degrees each side reaches round, and over the middle
			Turn = 1.1,           -- radians a second he turns to the crowd by himself
			Nobody = 17,          -- studs out he slaps when nobody is on that side
			Score = { InTime = 0.17, Slow = 0.14, SlowIs = 0.35, Knot = 0.45 }, -- how much each counts; how good a slow one is
			Camera = { Back = 11.5, Up = 13.5, Ahead = 15, Low = -2, Lean = 5, Sway = 1.6 },
		},
	},
}
