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
	},
}
