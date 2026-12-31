-- Popcorn Pot: a pot of hot oil that spits a handful of corn into the crowd. The kernels lie there, tremble and pop one after
-- another: slowly when nobody is near, like mad with a crowd round them. One that nobody comes to waits a while.
-- Act: Services.Acts.PopcornPot.
return {
	Id = "PopcornPot", Name = "Popcorn Pot", Category = "Turret", Chance = 22, World = nil,
	Description = "Throws kernels into the crowd. They pop one after another, faster the more monsters stand round them.",
	Color = Color3.fromRGB(255, 232, 170),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Popcorn", Blurb = "Kernels pop one after another, faster the more monsters stand round them",
		Every = 1.9, Range = 46, Full = 6, Lob = true,
		Tags = {
			{ Key = "Pops", Label = "POPS", Color = "Yellow", Detail = "The bigger the crowd round its kernels, the faster they pop" },
		},
		-- its own numbers
		Kernels = 6,          -- in a handful
		Fly = 0.7,            -- seconds they are in the air
		Spread = 3.5,         -- studs round the crowd's middle those land that find no monster of their own
		Pop = 2.4,            -- studs round a kernel that a pop hits
		Slow = 0.34, Fast = 0.09, -- seconds between two pops: with nobody near, and with Crowd monsters round them
		Crowd = 8,
		Lie = 2.6,            -- seconds a handful lies there at most
		-- piloted (Data.Piloting): the fire is yours. Hold: hotter, let go: cooler. A meter where it rains says how hot it is: keep it in the gold and it pours
		-- golden popcorn. Too cold: a kernel now and then. Too hot: the whole pot goes up, black and all over the place
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "FIRE", Hold = true },
			Crowd = 1.08,          -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.2, Y = 0.7, Z = -0.4 },
			Heat = { Flame = 9, Heat = 0.95 }, -- how quick the flame follows the button, and the heat the flame (a second)
			Good = { 0.56, 0.78 }, -- the gold of it
			Burns = 0.92,          -- so hot: it goes up
			After = 0.3,           -- and is so hot then
			Ring = { 1.6, 7.6 },   -- studs of the ring: stone cold, and as hot as it gets
			Rain = 0.42,           -- seconds between two handfuls
			Fly = 0.55,            -- seconds they are in the air
			Drops = { 1, 5, 9 },   -- kernels in one: cold, golden, when it goes up
			Pop = 2.8,             -- studs round a kernel that a pop hits
			Full = 9,              -- monsters in the ring to be as good as it gets
			Score = { Good = 0.13, Bad = 0.05, Burnt = 0.12 },
			Camera = { Back = 10.5, Up = 18, Side = -4.2, Low = -62, High = -22, Fov = 66 },
		},
	},
}
