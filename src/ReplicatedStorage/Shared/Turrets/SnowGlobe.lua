-- Snow Globe (Snow): a giant globe with a little castle in it. It snows on the crowd, and every few seconds the globe is shaken upside
-- down, and so is a round piece of the lane: the monsters fall up, and then they fall down. Act: Services.Acts.SnowGlobe.
return {
	Id = "SnowGlobe", Name = "Snow Globe", Category = "Turret", Chance = 2.5e13, World = 3,
	Description = "Shakes a round piece of the lane upside down. Monsters fall up. Then they fall down.",
	Color = Color3.fromRGB(170, 220, 245),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Upside Down", Blurb = "Turns a round piece of the lane upside down: monsters fall up, then down again",
		Every = 1.1, Range = 66, Full = 28, Bank = 11, Lob = true,
		Tags = {
			{ Key = "Hold", Label = "UPSIDE DOWN", Color = "Cyan", Detail = "Monsters fall up into the sky and land on their heads. Bosses and heavy ones stay down and get the snow" },
			{ Key = "Blast", Label = "BLIZZARD", Color = "Blue", Detail = "Between two shakes it snows hard on the crowd; snow puts fires out" },
		},
		-- its own numbers
		ShakeEvery = 7,       -- seconds
		Warn = 0.8,           -- seconds the globe tips and the dome of glass comes down over the lane
		Radius = 15,          -- studs of the lane
		Up = 1.7,             -- seconds from falling up to being down again (as their Grit allows); how high: TurretShow Held.Upside
		ShakeShare = 0.66,    -- of its DPS is for the shakes...
		TopShare = 0.22,      -- ...and this much of a shake for the bump at the top
		SnowShare = 0.5,      -- what the snow between them spends (the purse sees to the sum)
		SnowRadius = 7.5,
		SnowFly = 0.6,        -- seconds a snow cloud is on its way
	},
}
