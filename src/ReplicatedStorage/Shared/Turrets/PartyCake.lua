-- The Party Cake: one candle for every wave it has stood, at most twenty, and every candle is a rocket. They go up one after the other to
-- the notes of a birthday tune: the longer it stands, the longer the tune and the bigger the fireworks. Act: Services.Acts.PartyCake.
return {
	Id = "PartyCake", Name = "Party Cake", Category = "Turret", Chance = 700e6, World = nil,
	Description = "Make a wish. Stand back. No, further.",
	Color = Color3.fromRGB(255, 143, 181),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Candle rockets", Blurb = "Gets a candle for every wave it stands, and every candle is a rocket",
		Every = 1.7, Range = 60, Full = 16, Bank = 8, Grow = true, Lob = true,
		Tags = {
			{ Key = "Grow", Label = "CANDLES", Color = "Gold", Detail = "One more candle for every wave it has stood, up to 20: from 0.8x to 1.25x its DPS" },
			{ Key = "Blast", Label = "FIREWORKS", Color = "Pink", Detail = "Every candle is a rocket that looks for its own monster and hits everything around it" },
		},
		-- its own numbers
		Candles = 20,         -- never more than these
		EveryMore = 0.1,      -- seconds longer until the next volley for each candle after the first
		Lead = 0.35,          -- seconds from the lighting to the first rocket
		Handful = 4,          -- so many at a time look for somebody to go to
		Gap = 0.13,           -- seconds between two of them (a note of the tune each)
		Fly = 1.05,           -- seconds up and down again
		Blast = { 8.5, 5.5 }, -- studs a rocket's bang reaches: with one candle (a big one), and with all of them
		Around = 11,          -- studs round the aim they come down in when a gunner aims it
	},
}
