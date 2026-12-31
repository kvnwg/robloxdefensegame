-- Wobbly Tube Man: an inflatable tube man on a fan. He flops about and his arms, which stretch as far as they have to, come
-- down on the monsters round him: on the nearest, then on just anybody. Act: Services.Acts.TubeMan.
return {
	Id = "TubeMan", Name = "Wobbly Tube Man", Category = "Turret", Chance = 2, World = nil,
	Description = "Flops about and slaps everything round him. Mostly by accident.",
	Color = Color3.fromRGB(240, 92, 48),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Slaps", Blurb = "His arms stretch and slap whoever is under them",
		Every = 0.8, Range = 28, Full = 3,
		Tags = {
			{ Key = "Slap", Label = "SLAPS", Color = "Orange", Detail = "Each arm comes down flat and hits everything under it" },
		},
		-- its own numbers
		Swing = 0.24, -- seconds an arm takes to come down
		Arm = 8,      -- studs of arm that land flat on the ground, the hand at the monster
		Width = 3,    -- how wide an arm hits
		Wild = 3,     -- every so many slaps goes to anybody in reach, wherever that is
	},
}
