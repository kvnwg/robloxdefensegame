-- The Baby Volcano (Volcano only): somebody has planted a volcano in a flowerpot. It burps lava that stays on the ground, and it gets
-- angrier with every wave: more lava, wider pools, and every so often a tantrum.
-- Piloted: you pat its back till it burps (Act.Pilot).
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
		-- piloted (Data.Piloting; Util.PilotTricks): a baby that has to burp. Pat its back, fast: every pat puts air in, and air leaks out. Stop, or fill
		-- it up, and out it comes, where the ring is: the more air, the more lava over the wider ring.
		Pilot = {
			Pointer = "Point", Keys = { Move = "AIM", Button = "PAT" },
			Crowd = 1.24,         -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 1.5, Y = 0, Z = 3.6 }, -- behind its back
			Word = { X = 0.3, Y = 0.5 },
			Face = 88,            -- degrees it looks away from the ring: you see its face, and its back is to your hand
			Pat = 0.125, Leak = 0.15, -- air for a pat, and what leaks out in a second
			Quick = 6.7,          -- pats a second a hand can do
			Stop = 0.34, Late = 0.12, -- seconds without a pat: it burps (and what the server waits longer: a pat may be on its way)
			Pause = 0.4,          -- seconds after a burp in which pats do nothing
			Swell = 0.14,         -- seconds it swells before they come out
			Globs = 1, GlobsMore = 8, -- lumps for a hiccup, and how many more with a tummy full of air
			Around = 10.5,        -- studs round the ring's middle they come down in when it was full
			Most = 4,             -- seconds of DPS it can save up
			Least = 0.25,         -- of that: what the smallest burp uses; a full one all of it
			Burn = 1.6,           -- seconds in which its pools burn up what they have
			Good = 12,            -- so many hit by one burp: as good as it gets
			Hic = 0.25,           -- less air than this is only a hiccup: it doesn't count
			Score = 0.34,
			Glide = { 26, 40 },
			Camera = { Back = 9, Up = 11.5, Side = -8, Low = -89, High = 89, Fov = 52, Turn = 1.6, Loose = 12, See = 0.9 },
		},
	},
}
