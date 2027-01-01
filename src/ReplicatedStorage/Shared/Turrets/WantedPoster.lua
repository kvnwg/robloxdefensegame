-- Wanted Poster: a sheriff who never stops shooting, beside his poster. His bullets bounce from monster to monster, and at high
-- noon he empties both guns. One monster a wave is WANTED: his shots and everybody else's count double on it, it pays ten times
-- its Coins, and it knows, so it runs. Act: Services.Acts.WantedPoster.
return {
	Id = "WantedPoster", Name = "Wanted Poster", Category = "Turret", Chance = 9e9, World = nil,
	Description = "The sheriff never stops shooting. One monster a wave is WANTED: hits on it count double and it pays 10x. It runs!",
	Color = Color3.fromRGB(232, 196, 130),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Wanted!", Blurb = "Two guns and bouncing bullets. One monster a wave is WANTED: double damage from everybody, 10x the Coins",
		Every = 0.4, Range = 60, Full = 15, Bank = 5,
		Tags = {
			{ Key = "Wanted", Label = "WANTED: x2", Color = "Red", Detail = "One monster a wave: everybody's hits on it count double (never a boss)" },
			{ Key = "Coins", Label = "10x COINS", Color = "Gold", Detail = "The WANTED one pays ten times its Coins, whoever gets it" },
			{ Key = "Bounce", Label = "RICOCHET", Color = "Yellow", Detail = "His bullets bounce on to more monsters" },
		},
		-- its own numbers
		Bounces = 3,          -- monsters a bullet bounces on to
		BounceBy = 15,        -- studs, at most, each time
		Share = 0.72,         -- of what it has goes into plain shots; the rest is for high noon
		NoonEvery = 9,        -- seconds
		NoonWarn = 0.7,       -- seconds he stands still, hands at his guns
		NoonShots = 12,       -- bullets, one every NoonApart seconds, each at another monster
		NoonApart = 0.08,
		NoonSpend = 2.6,      -- seconds of its DPS they share
		Double = 1,           -- every hit on the WANTED one counts this much again
		Pays = 9,             -- and it pays so many monsters' worth on top of its own Coins
		Runs = 1.35,          -- it walks so much faster
		Tell = 2.5,           -- seconds between two reminders who it is (somebody may have just come)
		-- piloted (Data.Piloting): find the bandit. Again and again one in the crowd puts on a black hat and a mask. Shoot that one before it shoots first
		Pilot = {
			Pointer = "Point", Keys = { Move = "LOOK", Button = "SHOOT" },
			Crowd = 1,            -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 6.4, Y = 0, Z = 1.6 },
			Word = { X = 0.69, Y = 0.6 },
			Every = 0.2,          -- seconds between two shots
			Grab = 3,             -- studs from the pointer a bullet still finds somebody...
			Late = 1.5,           -- ...and this much more for the bandit (the message takes a moment)
			Save = 0.55,          -- of what it has is kept back for when you find the bandit...
			Most = 4,             -- ...at most so many seconds of it
			Quick = 0.9,          -- found this soon (seconds) it can't be done better
			Draws = 4,            -- seconds until the bandit shoots first (the sheriff's hat)
			Again = 0.7,          -- seconds until somebody else puts a mask on
			Arc = 38,             -- degrees to each side of where you look: that is where it hides
			Least = 14,           -- studs away at least, when there are such
			Crowded = 7,          -- out of a few it takes the one with the most others round it, so many studs
			Bullets = 10,         -- found: both guns, one bullet each Apart seconds, the first two for the bandit, the others for who is within Round studs
			Apart = 0.07, Round = 13,
			Hint = { 1.3, 2.7 },  -- seconds until it can't keep still any more (its hat jumps), and until it reaches for its gun (a red ring)
			Score = { Found = 0.5, Late = 0.35, Shot = 0.04 },
			Camera = { Back = 7.5, Up = 11, Rise = 6, Side = 6.4, Low = -76, High = -14, Fov = 46, Small = { Side = 6.2, Fov = 54 } }, -- (from the sheriff, not from the middle)
		},
	},
}
