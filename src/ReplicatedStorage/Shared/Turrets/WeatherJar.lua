-- The Weather Jar: four jars of weather on a tray under a big umbrella. You say which one is opened (its card: Act.Ask), and a cloud
-- with a face of its own climbs out and hangs over the lane. All four hurt the same; they differ in what else they do.
-- Until you say something it opens another one every wave. Act: Services.Acts.WeatherJar.
return {
	Id = "WeatherJar", Name = "Weather Jar", Category = "Turret", Chance = 2e17, World = nil,
	Description = "Today: hail, with a chance of whatever you like. Click it and choose the weather.",
	Color = Color3.fromRGB(94, 176, 240),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Weather Jar", Blurb = "You pick the weather: hail, snow, wind or thunder. All of it hurts",
		Every = 2.4, Range = 80, Full = 38, Bank = 14, Lob = true,
		Ask = {
			Kind = "Pick", State = "Weather",
			Options = {
				{ Id = "Hail", Text = "HAIL", Color = Color3.fromHex("4fb3e8"), Tip = "Ice as big as heads, wherever they stand closest" },
				{ Id = "Snow", Text = "SNOW", Color = Color3.fromHex("7f9cf0"), Tip = "Snows them in: they walk slower, and some freeze for a moment" },
				{ Id = "Wind", Text = "WIND", Color = Color3.fromHex("36b58c"), Tip = "Blows them back down the lane" },
				{ Id = "Thunder", Text = "THUNDER", Color = Color3.fromHex("8a55e0"), Tip = "Lightning strikes the biggest crowds. Soaked monsters take twice as much" },
			},
		},
		Tags = {
			{ Key = "Weather", Label = "YOU PICK IT", Color = "Cyan", Detail = "Click it to choose hail, snow, wind or thunder, as often as you like. All four hurt the same" },
			{ Key = "Hold", Label = "SNOW FREEZES", Color = "Blue", Detail = "Snow slows them down and freezes some for a second" },
			{ Key = "Gust", Label = "WIND PUSHES", Color = "Green", Detail = "The gust blows them back down the lane" },
		},
		-- its own numbers
		Lead = 0.45,           -- seconds the cloud needs to get there
		Worth = { Snow = 0.9, Wind = 0.9 }, -- of a shot (1): these two reach nearly everybody and hold or push them as well
		Stones = 12, StoneGap = 0.13, Fall = 0.42, StoneSplash = 8.5, Around = 22, -- hail: so many, seconds between two and in the air, studs hit, spread over
		SnowRadius = 18, SnowFor = 1.9, Snows = 5,  -- snow: studs round the middle, seconds, so many bites
		SnowSlow = 0.55, SnowSlowFor = 0.7,         -- ...they walk this fast, so long after each
		Freeze = 1, Freezes = 5,                    -- ...seconds the last one freezes, how many of them
		WindLong = 44, WindWide = 23, WindFor = 1.2, Winds = 4, -- wind: studs down the lane and across, seconds, bites
		Push = 13, PushSpeed = 20,                  -- ...studs they are blown back, studs a second
		Bolts = 7, BoltGap = 0.22, BoltSplash = 10,  -- thunder: so many, seconds between two, studs round one
	},
}
