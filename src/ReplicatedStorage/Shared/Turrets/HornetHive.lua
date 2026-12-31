-- Hornet Hive: a swarm darts out, stings and comes home, again and again. Every monster it kills adds a hornet, until the wave ends.
-- Act: Services.Acts.HornetHive.
return {
	Id = "HornetHive", Name = "Hornet Hive", Category = "Turret", Chance = 8e3, World = nil,
	Description = "Somebody kicked it. Hornets sting and come home, and every kill adds one until the wave ends.",
	Color = Color3.fromRGB(240, 178, 48),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Growing swarm", Blurb = "Hornets sting and come home; every kill adds one until the wave ends",
		Every = 1.4, Range = 52, Full = 6, Grow = true, Lob = true,
		Tags = {
			{ Key = "Grow", Label = "GROWS", Color = "Gold", Detail = "Every kill adds a hornet, up to 12: 1.5x as strong. A new wave starts small again" },
			{ Key = "Swarm", Label = "SWARM", Color = "Orange", Detail = "Hornets fly over walls and each stings another monster, fliers too" },
		},
		-- its own numbers
		Hornets = 4,          -- at the start of a wave
		Most = 12,
		Speed = 46,           -- studs a second
		Quick = 0.35,         -- seconds a flight takes at least...
		Slow = 0.85,          -- ...and at most
		Apart = 0.05,         -- seconds between two stings
		Pack = 13,            -- studs round the first monster the others look for theirs
	},
}
