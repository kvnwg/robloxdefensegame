-- Genie Lamp (Desert): a genie rises out of his lamp and grants one wish a wave. The three take turns: a giant fist out of the sky,
-- a rain of anvils, three of you. Act: Services.Acts.GenieLamp.
return {
	Id = "GenieLamp", Name = "Genie Lamp", Category = "Turret", Chance = 2.5e10, World = 2,
	Description = "One wish a wave. A giant fist from the sky! A rain of anvils! Three of you!",
	Color = Color3.fromRGB(226, 84, 150),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Three Wishes", Blurb = "Grants a wish a wave: a giant fist, a rain of anvils, or three of you",
		Every = 1.5, Range = 62, Full = 18, Bank = 6, Lob = true,
		Tags = {
			{ Key = "Wish", Label = "3 WISHES", Color = "Pink", Detail = "Another wish every wave: a giant fist, a rain of anvils, three golden copies of you" },
			{ Key = "Blast", Label = "SMASHES", Color = "Orange", Detail = "Fists and anvils hit everyone under them" },
		},
		-- its own numbers
		Wishes = { "Fist", "Anvils", "You" }, -- in this order, one a wave
		Fist = { Radius = 9.5, Warn = 0.55, Pack = 10 }, -- studs it squashes; seconds its shadow grows first
		Anvils = { Count = 5, Radius = 4.2, Fall = 0.7, Spread = 16 }, -- each time; seconds one falls; studs round the crowd
		You = { Count = 3, Speed = 21, Life = 60, Reach = 1.5, Swing = 0.55, Radius = 6, Share = 0.27, -- (Share: of its DPS, each)
			Clap = 5 }, -- studs: the genie himself claps his hands over somebody meanwhile
		-- piloted (Data.Piloting): rub the lamp (left, right, left, right) and he grows out of it with three wishes. Pick the one that suits the crowd
		Pilot = {
			Pointer = "Lever", Keys = { Move = "RUB", Button = "WISH" },
			Crowd = 1.23,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = -5.6, Y = 0, Z = 1.4 },
			Word = { X = 0.7, Y = 0.5 },
			Rubs = 5, Stroke = 0.45, -- strokes until he is out; how far one goes at least (the lever: -1 to 1)
			Least = 0.55,         -- seconds between two wishes at least, whoever says they rubbed
			Sides = 0.34,         -- left of -Sides is the left wish, right of Sides the right one
			Patience = 3.2,       -- seconds he waits for your wish, then he picks one himself
			-- left, middle, right: Count rounds, Radius studs each, where they catch the most (Reach: no further from the lamp than that). The one you had
			-- last sleeps
			Wishes = {
				{ Key = "Fist", Name = "FIST", Count = 1, Radius = 10 },
				{ Key = "Anvils", Name = "ANVILS", Count = 5, Radius = 4.6 },
				{ Key = "You", Name = "GENIES", Count = 3, Radius = 6.5, Reach = 34 },
			},
			Fits = 0.9, Poor = 0.45, -- of what the best one that is awake would catch: as good as the best; the worst there is
			Warn = 0.5,           -- seconds the fist takes to come down
			Fall = 0.55, Apart = 0.09, -- anvils: seconds each falls, seconds between two
			Leap = 0.45, Whirls = 3, Whirl = 0.42, -- the golden ones: seconds they fly there; how often they whirl round, seconds each
			Quick = 0.8, Slow = 2.4, -- seconds of rubbing: as quick as can be; so slow it doesn't count
			Score = { Wish = 0.42, Rub = 0.1, Waited = 0.3 },
			Camera = { Back = 12, Up = 13, Side = 8, Fov = 58 },
		},
	},
}
