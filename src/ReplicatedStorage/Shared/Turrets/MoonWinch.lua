-- Moon Winch: a rabbit in a treadwheel winds the moon down out of the sky. It comes over the horizon on its chain, nearer with every
-- pull, and loses stones and dust on the way. When it hangs over the lane the rabbit can't hold it any longer: down it comes, on everybody.
-- Then it floats home and the winding starts again. By night the moon is bigger. Act: Services.Acts.MoonWinch.
return {
	Id = "MoonWinch", Name = "Moon Winch", Category = "Turret", Chance = 2e18, World = nil,
	Description = "Winds the moon down on a chain. It rains stones on the way, and then it lands. Bigger at night.",
	Color = Color3.fromRGB(242, 226, 178),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Moon Down", Blurb = "Winds the moon down on a chain: stones fall off it on the way, and then it lands on them",
		Every = 1, Range = 100, Full = 40, Bank = 15, Lob = true,
		Tags = {
			{ Key = "Blast", Label = "THE MOON LANDS", Color = "Yellow", Detail = "Every 14 seconds or so the moon comes down on the thickest crowd. By night it is a quarter wider" },
			{ Key = "Area", Label = "MOON STONES", Color = "Cyan", Detail = "With every pull at the chain stones come off it and fall on them" },
		},
		-- its own numbers
		Pulls = 12,           -- pulls at the chain, one every Act.Every seconds, until it hangs over the lane
		Radius = 17,          -- studs of the moon, and of what it hits
		Night = 1.25,         -- by night it is this much bigger
		Hang = 0.7,           -- seconds it hangs there and knows what is coming
		Fall = 0.55,          -- seconds it falls
		Lie = 0.75,           -- seconds it lies there, before it goes home (short: it hides who is behind it)
		LandShare = 0.54,     -- of its DPS since the last time is for the landing; the stones have the rest
		StoneShare = 0.64,    -- what one pull's stones spend (the purse sees to the sum)
		Stones = 4, StoneRadius = 5, StoneFly = 0.95, -- stones a pull; studs round each; seconds one falls
		After = 7,            -- so many stones, thrown up when it lands, come down round it
	},
}
