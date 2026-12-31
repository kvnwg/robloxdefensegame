-- Banana Monkey: throws bananas from its crate; every third one it eats first and throws the peel. Both splat where they land, and
-- the peel stays there: the first monster to step on it slips, slides into the next one and knocks into everybody there. Slipping
-- and sliding pay from a monster's Grit (Data.Grit). Act: Services.Acts.BananaMonkey.
return {
	Id = "BananaMonkey", Name = "Banana Monkey", Category = "Turret", Chance = 45, World = nil,
	Description = "Throws bananas and eats some; every one hurts. Monsters slip on the peels and slide into each other.",
	Color = Color3.fromRGB(255, 214, 64),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Bananas", Blurb = "Bananas splat; monsters slip on the peels and slide into each other",
		Every = 1.2, Range = 44, Full = 3, Lob = true,
		Tags = {
			{ Key = "Hold", Label = "SLIPPERY", Color = "Yellow", Detail = "The first monster to step on a peel slips and slides into the next one" },
		},
		-- its own numbers
		FlySpeed = 55, FlyMin = 0.45, -- studs a second in the air, and the shortest flight
		Splat = 2.6,          -- studs round where it lands
		Grab = 6,             -- studs round where a gunner points: a monster in there gets it
		Part = 0.6,           -- the share of a banana that hits at once; the rest waits in the peel
		EatEvery = 3, EatPart = 0.35, -- every third it eats first: the peel alone splats less and slips more
		Munch = 0.45,         -- seconds it chews
		Peels = 5,            -- on the ground at most: the oldest goes
		Lie = 5,              -- seconds a peel lies there
		Step = 1.3,           -- how near a monster's edge has to come
		Slip = 1.1,           -- seconds it is down (paid from its Grit)
		Slide = 6, SlideSpeed = 15, -- studs it slides at most, and how fast
		Bump = 2.4,           -- studs round where it ends that it knocks into
	},
}
