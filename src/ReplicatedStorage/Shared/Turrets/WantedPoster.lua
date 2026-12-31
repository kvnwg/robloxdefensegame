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
	},
}
