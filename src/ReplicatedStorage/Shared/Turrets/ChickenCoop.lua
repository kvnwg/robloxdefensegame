-- Chicken Coop: angry chickens hop out, run at the monsters and peck. Trodden down, a chicken leaves an egg, and the egg goes off.
-- Act: Services.Acts.ChickenCoop; the chickens are helpers (Services.TurretHelpers).
return {
	Id = "ChickenCoop", Name = "Chicken Coop", Category = "Turret", Chance = 85, World = nil,
	Description = "Angry chickens run out and peck. One that gets trodden on leaves an egg. The egg is angry too.",
	Color = Color3.fromRGB(217, 72, 59),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Angry chickens", Blurb = "Chickens run at monsters and peck; one that falls leaves an egg that explodes",
		Every = 2, Range = 46, Full = 4,
		Tags = {
			{ Key = "Helpers", Label = "CHICKENS", Color = "Gold", Detail = "Up to 4 chickens at once run out to the monsters and peck them" },
			{ Key = "Blast", Label = "EGG BOMBS", Color = "Orange", Detail = "A chicken the monsters trample leaves an egg that explodes" },
		},
		-- its own numbers
		Hens = 4,             -- chickens out at once
		Speed = 17,           -- studs a second
		Out = 0.55,           -- seconds from the hatch to the ground (more from a wall: Fall studs a second)
		Fall = 26,
		Life = 9,             -- seconds a chicken stays out
		Hearts = 2.2,         -- it falls after monsters trod on it for so long (every monster counts)
		Reach = 0.7,          -- studs from a monster it pecks from
		PeckEvery = 0.4,
		Pecks = 0.6,          -- this share of what it has is for pecks...
		PeckTimes = 9,        -- ...so many of them; the egg gets all that is left
		Fuse = 0.8,           -- seconds till the egg goes off
		Blast = 4.5,          -- studs
	},
}
