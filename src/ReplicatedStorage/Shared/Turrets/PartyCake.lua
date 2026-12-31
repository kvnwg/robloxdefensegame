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
		-- piloted: everybody gets a party hat, and every hat gets a candle (Services.Acts.PartyCake .Pilot, Controllers.TurretPilots.PartyCake)
		Pilot = {
			Pointer = "Point", Keys = { Move = "SWEEP", Button = "HATS", Hold = true },
			Crowd = 1.1,          -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.2, Y = 0, Z = 1.8 },
			Word = { X = 0.5, Y = 0.3 },
			Hats = { 8, 20 },     -- so many in a stack in its first wave, and with all its candles
			Wears = { Boss = 6, Elite = 2 }, -- so many fit on one of those
			Touch = 2.6,          -- studs round your hand
			Every = 0.085,        -- seconds between two hats that drop (a note of the tune each)
			Hand = 90, Soft = 5,  -- your hand on the server: studs a second, softly over the last few studs
			Burn = 3.4,           -- seconds from the first hat until the candles go by themselves
			Lead = 0.12, Gap = 0.075, Fly = 0.75, -- let go: seconds to the first rocket, between two of them, in the air
			Again = 0.3,          -- seconds until the next stack is there
			Most = 5, Fill = 1.6, -- seconds of DPS it can save up for one go, and how many a second
			Strict = 1.5, Score = 0.4, -- how good: the share of the hats that you gave away, to that power; how much a go counts
			Glide = { 34, 46 },
			Camera = { Back = 9, Up = 12.5, Side = -6, Low = -89, High = 89, Fov = 56, Turn = 1.4, Loose = 14, See = 0.9 },
		},
	},
}
