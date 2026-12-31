-- The Baby Volcano (Volcano only): somebody has planted a volcano in a flowerpot. It burps lava that stays on the ground, and it gets
-- angrier with every wave: more lava, wider pools, and every so often a tantrum.
-- Act: Services.Acts.BabyVolcano.
return {
	Id = "BabyVolcano", Name = "Baby Volcano", Category = "Turret", Chance = 40e6, World = 5,
	Description = "Water it daily. Don't make it angry. It is already angry.",
	Color = Color3.fromRGB(255, 122, 47),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Lava that stays", Blurb = "Burps lava that stays on the lane, and gets angrier with every wave",
		Every = 1.3, Range = 56, Full = 14, Bank = 7, Grow = true, Lob = true,
		Tags = {
			{ Key = "Grow", Label = "GETS ANGRY", Color = "Gold", Detail = "Every wave it stands makes it stronger, up to 1.5x after 8 waves: more lava, wider pools" },
			{ Key = "Pool", Label = "LAVA POOLS", Color = "Orange", Detail = "Its lava stays on the ground for 5 seconds and burns everything that walks through" },
			{ Key = "Blast", Label = "TANTRUM", Color = "Yellow", Detail = "Every 6th time it erupts: lava comes down all over the lane" },
		},
		-- its own numbers
		AngryAfter = 8,       -- waves till it can't get angrier
		Globs = 2, GlobsMore = 2, -- lumps of lava a burp, and how many more when it is at its angriest
		Tantrum = 6,          -- every so many burps...
		TantrumGlobs = 7,     -- ...so many lumps
		Swell = 0.3,          -- seconds it swells before they come out
		Fly = 0.95,           -- seconds in the air
		Around = 15,          -- studs round the middle of the crowd they come down in
		Splash = 5,           -- studs hit where one lands
		Direct = 0.35,        -- share of its damage in the landings; the rest is in the pools
		Pool = 4.6, PoolMore = 1.6, -- how wide a pool is (radius, studs), and how much more at its angriest
		Stay = 5,             -- seconds a pool stays
		Pools = 14,           -- at most so many
		Tick = 0.5,           -- a pool burns this often
	},
}
