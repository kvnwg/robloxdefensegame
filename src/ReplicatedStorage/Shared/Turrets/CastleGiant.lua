-- Castle Giant: an arm of stone, as thick as a tree, that sticks out of your castle. It punches into the ground at the foot of the
-- wall, the blow runs down the lane under the grass, and giant fists of stone burst out of the ground under the monsters. Put a second one on
-- the same tower and the tower wakes up: it grows a face, and both hands clap together round the crowd. Act: Services.Acts.CastleGiant.
return {
	Id = "CastleGiant", Name = "Castle Giant", Category = "Turret", Chance = 2e12, World = nil,
	Description = "One stone arm punches from under the ground. Stick two on a tower and the tower wakes up.",
	Color = Color3.fromRGB(216, 200, 168),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Castle Giant", Blurb = "Punches into the ground: fists burst out under the monsters, all down the lane. Two of them wake the tower up",
		Every = 2.6, Range = 74, Full = 27, Bank = 13, Lob = true,
		Tags = {
			{ Key = "Blast", Label = "3 FISTS", Color = "Orange", Detail = "The punch runs down the lane under the ground and comes up as three giant fists, one after the other" },
			{ Key = "Move", Label = "UPPERCUT", Color = "Yellow", Detail = "Who stands on it flies up and back. Bosses and heavy ones only get the fist" },
			{ Key = "Pair", Label = "TWO WAKE THE TOWER", Color = "Gold", Detail = "Two arms on one tower: it grows a face, and two huge hands clap the crowd flat" },
		},
		-- its own numbers
		Wind = 0.6,            -- seconds: the arm goes up and comes down
		Quake = 72,            -- studs a second the blow runs under the ground
		Fists = 3,             -- one after the other
		Radius = 8.5,          -- studs round a fist
		Apart = 11,            -- studs between two fists at least
		TossBack = 6, TossHigh = 8, TossSeconds = 0.75, -- how far, how high and how long who is hit flies (as his Grit allows)
		-- two arms on one tower
		Shoulders = 36,        -- studs from one arm to the other at most
		Level = 9,             -- studs one may be higher than the other
		ClapAfter = 2,         -- punches of both, then they clap
		ClapWarn = 1,          -- seconds the hands stand there, left and right of the crowd, before they clap
		ClapRadius = 11,       -- studs between the hands
		ClapPull = 7,          -- studs they push who is between them together
		-- piloted: its two arms come up in the middle of them, one for each hand (docs/design-review/piloting/PLAN.md)
		Pilot = {
			Pointer = "Point", Keys = { Left = "LEFT", Right = "RIGHT", Two = "FISTS" }, Both = "BOTH: CLAP!",
			Crowd = 1.2,          -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.4, Y = 0, Z = 0.8 },
			Speed = 58, Soft = 9, Heavy = 0.25, -- studs a second the arms go under the ground, studs before the point where they slow down; so much of it while a fist comes down
			Near = 11,            -- studs from the turret's foot at least
			Out = 5, Behind = 8.5, -- studs from the middle to where a fist hits, left and right; and from there back to where the arm comes out of the ground
			Radius = 8,           -- studs round where a fist hits
			Wind = 0.17, Next = 0.44, -- seconds until it is down, and until the same fist can hit again
			Together = 0.07, Lag = 0.15, -- both within so many seconds: a clap (by its pilot's own clock; the messages come so much further apart at most)
			ClapWind = 0.3, ClapNext = 1, -- seconds until the hands meet, and until there are fists again
			Wait = 0.3,           -- a press a little too soon counts for so long
			-- left, right, left, right: every one charges them (the same one twice doesn't), after Charge of them the hands glow, and the clap gets what the fists have put aside
			Charge = 4, Good = 3, Keep = 0.35, Most = 5, -- fists in turn; so many hit at least; the share of each blow put aside; seconds of it at most
			Full = 16, FullClap = 24, Sharp = 1.2, -- as many as that is as good as it gets (or as many as the best place has); half as good is worth this power of it
			Same = 0.45, Early = 0.55, -- the same fist twice, a clap before they glow: worth so much
			Score = { Fist = 0.2, Clap = 0.5, Miss = 0.12 },
			Knock = 2.5, Toss = 3, Fly = 0.3, -- studs who is hit bounces away, how high, seconds (paid from their Grit)
			Tell = 0.12,          -- seconds between two words to the others where the arms are
			Glide = { 36, 48 },   -- studs the point goes for a radian of your hand: across, and away from you
			Word = { X = 0.5, Y = 0.26 },
			Camera = { Back = 26, Up = 22, Ahead = 1, Follow = 9, Turn = 1.2, Low = -89, High = 89, Fov = 56 },
		},
	},
}
