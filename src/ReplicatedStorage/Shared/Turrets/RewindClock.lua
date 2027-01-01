-- Rewind Clock: a grandfather clock that lays a second dial over the lane, as wide as a field, with hands like bridges. With every tick
-- they jump on and knock over whoever is in their way. When the hour is full the cuckoo comes out and time runs backwards: the hands
-- turn back, everybody on the dial walks backwards the way they came, past what just hit them, and it hits them again.
-- Act: Services.Acts.RewindClock.
return {
	Id = "RewindClock", Name = "Rewind Clock", Category = "Turret", Chance = 5e16, World = nil,
	Description = "Lays a clock face over the whole lane; every tick its hands hit whoever stands in their way. On the hour everybody walks backwards and gets it all again.",
	Color = Color3.fromRGB(72, 224, 208),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Rewind Clock", Blurb = "Every tick the hands of a clock as wide as the lane hit whoever is in their way. On the hour time runs backwards, and they get it again",
		Every = 0.7, Range = 88, Full = 15, Bank = 14, Lob = true,
		Tags = {
			{ Key = "Area", Label = "SWEEPS THE LANE", Color = "Gold", Detail = "Two hands on a dial 56 studs across: all of it is swept every three ticks" },
			{ Key = "Move", Label = "TURNS BACK TIME", Color = "Teal", Detail = "Every 12 ticks those who were on the dial walk back the way they came, up to 24 studs. Bosses don't" },
			{ Key = "Again", Label = "HITS TWICE", Color = "Purple", Detail = "Turning back, the hands hit them again, and so does everything else they have to walk past" },
		},
		-- its own numbers
		Dial = 28,             -- studs from the middle to the rim
		Short = 0.7,           -- how far out the short hand reaches, opposite the long one (share of the dial)
		Hub = 5,               -- who stands this near to the middle is hit by every tick
		BossWide = 25,         -- degrees a hand meets a boss sooner, and leaves it later
		Lead = 14,             -- it is laid this much nearer to the castle than the crowd is: they walk onto it
		Lay = 0.6,             -- seconds until the dial lies there
		Again = 3,             -- it isn't laid somewhere else sooner
		Stay = 5,              -- seconds without anybody until it is gone
		Ticks = 12, Turn = 60, -- ticks in an hour, degrees the hands jump with each
		-- on the hour
		Back = 2.4, Studs = 24, Most = 30, -- seconds it runs backwards, how far they walk back at most, and how many of them
		BackTicks = 6, BackShare = 0.8,    -- how often the hands hit meanwhile, each time worth so many seconds of its DPS
		-- piloted: time is a slider. Slide right and the long hand mows round the dial, and every numeral it passes lights up: time saved. Slide left and
		-- time runs back as far as you like: the numerals go out, everybody it struck walks back the way they came, and it hits them again
		Pilot = {
			Pointer = "Yaw", Keys = { Move = "TURN TIME" }, -- (minus the degrees the long hand should be at, clockwise from 12)
			Crowd = 1.2,           -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.2, Y = 0, Z = 1.6 },
			Word = { X = 0.78, Y = 0.36 }, -- where the words come up
			Turn = 2,              -- radians the hand turns for a radian of yours
			Hand = { Ahead = 80, Speed = 125, Back = 190, Sharp = 5, Soft = 9, Strain = 14 }, -- how heavy it is (Util.PilotMoves Clock)
			Slice = 12,            -- it hits whenever it has come so many degrees on
			Save = 0.35,           -- so much of what it earns goes into the way back
			Studs = 18, Step = 0.4, -- a whole round takes them back so far at most, a step every so many seconds
			Shift = 1.6,           -- seconds the dial stays at least before it goes after them
			Few = 3,               -- a turn: so many numerals at least
			Score = { On = 0.16, Back = 0.12, Round = 0.25 }, -- how much each counts: half a round on (how quickly), 60 degrees back and all of it (how many go back with it)
			-- (studs: it stands beside the clock, whose face you can't see from there anyway, and looks down on the dial)
			Camera = { Back = 11, Up = 40, Side = 21, Out = 40, Near = 13, Off = 3, Low = -89, High = 89, Fov = 60, Turn = 2.6, Small = { Near = 17, Fov = 63 } },
		},
	},
}
