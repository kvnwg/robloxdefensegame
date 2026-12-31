-- Genie Lamp (Desert): a genie rises out of his lamp and grants one wish a wave. The three take turns: a giant fist out of the sky,
-- a rain of anvils, three of you. Act: Services.Acts.GenieLamp.
return {
	Id = "GenieLamp", Name = "Genie Lamp", Category = "Turret", Chance = 2.5e10, World = 2,
	Description = "One wish a wave. A giant fist from the sky! A rain of anvils! Three of you!",
	Color = Color3.fromRGB(226, 84, 150),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Three Wishes", Blurb = "Grants a wish a wave: a giant fist, a rain of anvils, or three of you",
		Every = 1.5, Range = 62, Full = 18, Bank = 6, Lob = true,
		Tags = {
			{ Key = "Wish", Label = "3 WISHES", Color = "Pink", Detail = "Another wish every wave: a giant fist, a rain of anvils, three golden copies of you" },
			{ Key = "Blast", Label = "SMASHES", Color = "Orange", Detail = "Fists and anvils hit everyone under them" },
		},
		-- its own numbers
		Wishes = { "Fist", "Anvils", "You" }, -- in this order, one a wave
		Fist = { Radius = 9.5, Warn = 0.55, Pack = 10 }, -- studs it squashes; seconds its shadow grows first
		Anvils = { Count = 5, Radius = 4.2, Fall = 0.7, Spread = 16 }, -- each time; seconds one falls; studs round the crowd
		You = { Count = 3, Speed = 21, Life = 60, Reach = 1.5, Swing = 0.55, Radius = 6, Share = 0.27, -- (Share: of its DPS, each)
			Clap = 5 }, -- studs: the genie himself claps his hands over somebody meanwhile
	},
}
