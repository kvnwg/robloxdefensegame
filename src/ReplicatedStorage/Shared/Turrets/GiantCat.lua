-- The Giant Cat: an enormous ginger cat on a cushion. It swats the monsters with a paw as wide as the lane, gets bored, dozes off with one
-- paw still batting, wakes up, wiggles its behind and jumps down to lie on a crowd. Then it goes back to its cushion.
-- Act: Services.Acts.GiantCat.
return {
	Id = "GiantCat", Name = "Giant Cat", Category = "Turret", Chance = 12e6, World = nil,
	Description = "It isn't guarding anything. The monsters are just in its favourite spot.",
	Color = Color3.fromRGB(242, 155, 69),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Swats, naps, sits on them", Blurb = "Swats the lane, dozes with one paw batting, then jumps down and lies on a crowd",
		Every = 0.9, Range = 54, Full = 15, Bank = 9, Lob = true,
		Tags = {
			{ Key = "Swat", Label = "SWATS", Color = "Orange", Detail = "A paw as wide as the lane hits everything within 9 studs, five times, then it gets bored and naps" },
			{ Key = "Blast", Label = "LIES ON THEM", Color = "Yellow", Detail = "After its nap it jumps on the thickest crowd and lies there, purring, on everything within 13 studs" },
		},
		-- its own numbers
		Swats = 5,            -- wide awake, one every Every seconds
		Wind = 0.24,          -- seconds from lifting the paw to the hit
		Paw = 9,              -- studs hit
		Naps = 3, Nap = 1.1,  -- lazy ones in its sleep, seconds from one to the next
		Limp = 7,             -- studs those hit
		SwatFor = 0.7, NapFor = 0.55, -- seconds of DPS they get (awake, asleep); the rest is saved for the jump
		-- the jump: wiggles, flies, lies there, goes home (seconds); how far; studs hit where it lands
		Wiggle = 0.75, Air = 0.75, Lie = 2.1, Home = 0.8, Leap = 50,
		Land = 13, Slam = 0.55, -- of that damage right away...
		Purrs = 4,            -- ...and the rest in so many goes while it lies there
	},
}
