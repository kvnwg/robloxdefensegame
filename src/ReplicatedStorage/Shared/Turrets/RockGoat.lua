-- Rock Goat: butts boulders off the wall. They land in the crowd, bounce and roll on; the higher the goat stands, the harder
-- they hit and the further they roll. Act: Services.Acts.RockGoat.
return {
	Id = "RockGoat", Name = "Rock Goat", Category = "Turret", Chance = 3, World = nil,
	Description = "A goat on a rock. It headbutts boulders at monsters, and it hits harder from high up.",
	Color = Color3.fromRGB(214, 206, 190),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Boulders", Blurb = "Butts boulders into the crowd: they bounce and roll on. Higher = harder",
		Every = 1.6, Range = 46, Full = 3, Lob = true, Height = true,
		Tags = {
			{ Key = "Roll", Label = "ROLLS ON", Color = "Orange", Detail = "Its boulders land, bounce and roll through a few more monsters" },
			{ Key = "Height", Label = "HIGH = HARD", Color = "Blue", Detail = "Up to 1.5x as strong from 24 studs up as from the ground" },
		},
		-- its own numbers
		Windup = 0.35,        -- seconds it lowers its head before a boulder flies
		FlySpeed = 55,        -- studs a second through the air (at least FlyMin seconds)
		FlyMin = 0.35,
		Radius = 1.4,         -- the boulder
		Blast = 3.5,          -- studs around where it lands
		Roll = 14, RollHigh = 14, -- studs it rolls on, and more from 24 studs up
		RollSpeed = 26,       -- studs a second as it starts to roll; it slows down to a stop
		Bounces = 2,          -- off walls
		Keep = 0.5,           -- every monster it hits takes this share of what the boulder still has
		-- piloted (Data.Piloting): hold to back up, let go to butt. The ring runs out over the lane meanwhile, and the longer the run-up the bigger
		Pilot = {
			Pointer = "Yaw", Keys = { Move = "AIM", Button = "RUN-UP", Hold = true },
			Crowd = 1.18,           -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 5, Y = 0.7, Z = -0.6 },
			Word = { X = 0.31, Y = 0.6 },
			RunUp = 1.5,          -- seconds until he is as far back as he gets
			Wait = 1,             -- then he stands there shaking, and goes by himself
			Charge = 0.12,        -- seconds from letting go to the butt
			Next = 0.55,          -- and from there until he can back up again: the next boulder has to come up first
			Near = 7,             -- studs out it lands without a run-up; with all of it: at the end of its range
			Pebble = 0.14,        -- less of a run-up than this: a pebble
			Radius = 0.9, RadiusMost = 3, Blast = 3, BlastMost = 6.5, Roll = 8, RollMost = 24, -- the boulder: without, and with all of it
			Keep = 0.3,           -- every monster takes this share of what it still has: it has to last for more of them
			Full = 8,             -- monsters one boulder has to hit to be as good as it gets
			Score = { Hit = 0.4, Miss = 0.25 },
			Camera = { Back = 9.5, Up = 14, Side = -5, Ahead = 21, Low = -45, High = 0, Pull = 3, Fov = 68, FovRun = 8 },
		},
	},
}
