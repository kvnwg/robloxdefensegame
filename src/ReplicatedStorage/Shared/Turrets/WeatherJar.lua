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
		-- played by hand (Data.Piloting; docs/design-review/piloting): the cloud follows your hand. Hold: hail, and its ice melts into puddles; a tap: lightning, all
		-- through the puddles it strikes; a swipe: wind, and the cloud has breathed in again
		Pilot = {
			Pointer = "Point", Keys = { Move = "SWIPE: WIND", Button = "HAIL", Hold = true },
			Crowd = 1.02,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 3.4, Y = 0, Z = 1.6 },
			Word = { X = 0.78, Y = 0.3 },
			Fly = 75, Soft = 7,   -- the cloud: studs a second, softly over the last few studs
			Wide = 10, Beats = 4, -- studs round it that get wet, and so many hits a second (it always drizzles a little)
			Tap = 0.2,            -- let go sooner than that: lightning; held longer: hail
			Pours = 2.4, Fills = 7, -- seconds of hail in a full cloud, and until it is full again by itself
			Puddle = { R = 8.5, Gap = 6.5, Most = 6, Lasts = 7 }, -- studs; a new one so many studs on; so many at once; seconds
			Save = 0.5, SaveMost = 5, -- so much of what hail and drizzle earn waits for the lightning; seconds of its DPS at most
			Strikes = 9, Again = 0.35, -- studs round a bolt, seconds between two
			Swipe = { Far = 24, In = 0.2, Sure = 1.12 }, -- a swipe: so many studs in so many seconds (Sure: your own screen wants a little more, so that the server agrees)
			Gust = { Under = 0.7, Long = 14, Wide = 24, Push = 12, Speed = 22, Again = 0.9 }, -- no fuller than that; studs on past your hand, across, pushed (Grit), a second; seconds
			Share = 0.7, Most = 45, Strict = 1.5, -- as good as it gets: so much of everybody in reach in one strike, or so many; to that power...
			Quick = 2.4, Slow = 5.5, -- ...and so many seconds after the last one; so many: that is worth half
			Score = { Zap = 0.36, Gust = 0.1, Pour = 0.03 },
			Glide = { 40, 54 },   -- studs the cloud goes for a radian of your hand: across, and away from you
			-- (studs: beside the jar, whose umbrella is as big as the picture; Near, Off, Lift = it looks so much before the middle of them, to the left, and over the ground)
			Camera = { Back = 12, Up = 29, Side = 18, Near = 4, Off = 1, Lift = 2, Low = -89, High = 89, Fov = 46, Turn = 1.1, Loose = 14, Small = { Near = 9, Fov = 47 } },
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
