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
	},
}
