-- The Fisherman: hooks the biggest monster it sees, reels it up through the air and drops it on the others. The higher he sits, the
-- harder it lands. Act: Services.Acts.TheFisherman.
return {
	Id = "TheFisherman", Name = "The Fisherman", Category = "Turret", Chance = 450, World = nil,
	Description = "Hooks the biggest monster, reels it up over the wall and drops it. Not a kill, just a very hard landing.",
	Color = Color3.fromRGB(255, 205, 58),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Monster fishing", Blurb = "Hooks the biggest monster, hoists it up and drops it on the others. Higher = harder",
		Every = 2.8, Range = 62, Full = 6, Bank = 4, Lob = true, Height = true,
		Tags = {
			{ Key = "Move", Label = "HOOKS ONE", Color = "Blue", Detail = "Lifts the biggest monster off the lane and drops it on the others. Bosses only get a tug on the line" },
			{ Key = "Height", Label = "HIGH = HARD", Color = "Gold", Detail = "Up to 1.5x as strong from 24 studs up as from the ground" },
		},
		-- its own numbers
		Cast = 0.6,           -- seconds from the swing till the hook is there
		Reel = 1.7,           -- seconds a monster is in the air
		High = 14,            -- studs over the ground it is hoisted at least
		Own = 1.4,            -- seconds of DPS for the one that falls; the rest is for those it falls on
		Blast = 6.5,          -- studs round where it lands
		Again = 7,            -- seconds until the same monster is hooked again
		BossEvery = 3,        -- with a boss in reach every third cast is for it
		Tugs = 3,             -- jerks on the line of one that is too heavy...
		TugFor = 1.5,         -- ...in so many seconds
		-- piloted (Data.Piloting): press where the hook goes, hold on and swing your catch over the others, let go
		Pilot = {
			Pointer = "Point", Keys = { Move = "SWING", Button = "HOOK", Hold = true },
			Crowd = 1.07,           -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.4, Y = 0.7, Z = 1.2 }, -- beside his jetty
			Word = { X = 0.27, Y = 0.56 }, -- on the free side, not on who it lands on
			Cast = 0.28,          -- seconds from the press till the hook is there
			Snap = 6,             -- it takes the biggest one within so many studs of the ring
			Again = 4,            -- seconds until he would sooner have somebody else than the same one again
			Hold = 1.6,           -- seconds the line holds; then it slips off by itself
			Least = 0.3,          -- let go sooner than this after the bite: it only plops down
			Rise = 0.75,          -- seconds until it hangs all the way up...
			High = 13, Low = 2.5, -- ...so many studs over the ground; and right after the bite
			Fall = 0.3,           -- seconds it falls from all the way up
			Carry = 42, Soft = 4, -- studs a second it follows the ring; softly over the last few
			Reach = 26,           -- studs from where it was hooked: as far as the line swings
			BlastLow = 4.5, BlastHigh = 8, -- studs round where it lands, from low and from all the way up
			Good = 6,             -- it lands on so many, or on as many as stand anywhere: as good as it gets
			Tug = 0.4, Tugs = 4,  -- one that is too heavy: a jerk every so often, so many while you hold on
			Boot = 0.75,          -- seconds an old boot flies (nobody was at the ring)
			Score = { Drop = 0.34, Boot = 0.3, Tug = 0.12, TugIs = 0.8, Sharp = 2 }, -- how much each counts; how good a tug at a boss is; Sharp: higher = only the thick of it counts
			Camera = { Back = 9, Up = 12, Side = -4.6, Fov = 58, Low = -70, High = 6, Lift = 5 },
		},
	},
}
