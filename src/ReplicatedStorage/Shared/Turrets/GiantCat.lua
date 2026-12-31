-- The Giant Cat: an enormous ginger cat on a cushion. It swats the monsters with a paw as wide as the lane, gets bored, dozes off with one
-- paw still batting, wakes up, wiggles its behind and jumps down to lie on a crowd. Then it goes back to its cushion.
-- Piloted: you hold the laser pointer (Act.Pilot).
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
		-- piloted (Data.Piloting; Util.PilotTricks): you hold a laser pointer. She is down in the lane and runs after the dot, claws first; the more it
		-- teases her the wilder she gets, and when it stands still she jumps on it with all she has.
		Pilot = {
			Pointer = "Point", Keys = { Move = "TEASE HER" },
			Crowd = 1.15,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.1, Y = 0, Z = 0.2 },
			Word = { X = 0.3, Y = 0.58 },
			Down = 0.45, Home = 0.7, -- seconds she takes down from her cushion, and back
			Body = 4.6, Room = 2.5, -- studs she keeps off walls; so many more when she lies down next to one
			Run = 48, Brake = 5.5, Grip = 130, Turn = 13, -- studs a second; how soon she brakes; what her paws hold (studs a second, a second); radians a second
			Teasing = 85, TeaseIn = 1.8, -- the dot has run so many studs, in so many seconds at the least: she can't stand it any more
			Still = 1.3, Hold = 0.24, Least = 0.2, -- it stood still: within so many studs for so many seconds, and she was teased this much at least
			Wiggle = 0.4, Leap = 70, AirLeast = 0.34, AirMost = 0.62, -- seconds she wiggles; studs a second she flies, seconds in the air
			Flat = 0.42, Wake = 3, -- seconds she lies there at the least; the dot this far from her nose gets her up again
			Land = 7.5, LandMore = 6, -- studs hit where she lands; so many more when she was teased all the way
			Purr = 0.45,          -- seconds between two hits of the purring while she stays
			Reach = 6.5, Ahead = 3, Paws = 0.3, -- running she swats: studs hit, so far in front of her, seconds between two
			Swats = 0.4,          -- this share of the DPS goes into that, the rest into the jump...
			Most = 4,             -- ...which can save up so many seconds of it
			Good = 11,            -- so many under her: as good as it gets
			Score = 0.34, SwatScore = 0.02, -- how much a jump and a swat count
			Tell = 0.13,          -- seconds between two words to the others of where she is
			Glide = { 26, 40 },
			Camera = { Back = 4, Up = 17, Side = -3, Low = -89, High = 89, Fov = 62, Turn = 1.4, Loose = 24, See = 0.8 },
		},
	},
}
