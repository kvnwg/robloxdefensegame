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
	},
}
