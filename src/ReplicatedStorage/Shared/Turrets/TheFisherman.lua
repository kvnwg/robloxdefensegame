-- The Fisherman: hooks the biggest monster it sees, reels it up through the air and drops it on the others. The higher he sits, the
-- harder it lands. Act: Services.Acts.TheFisherman.
return {
	Id = "TheFisherman", Name = "The Fisherman", Category = "Turret", Chance = 450, World = nil,
	Description = "Hooks the biggest monster, reels it up over the wall and drops it. Not a kill, just a very hard landing.",
	Color = Color3.fromRGB(255, 205, 58),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Monster fishing", Blurb = "Hooks the biggest monster, hoists it up and drops it on the others. Higher = harder",
		Every = 2.8, Range = 62, Full = 6, Bank = 4, Lob = true, Height = true,
		Tags = {
			{ Key = "Move", Label = "HOOKS ONE", Color = "Blue", Detail = "Lifts the biggest monster off the lane and drops it on the others. Bosses only get a tug on the line" },
			{ Key = "Height", Label = "HIGH = HARD", Color = "Gold", Detail = "Up to 1.5x as strong from 24 studs up as from the ground" },
		},
		-- its own numbers
		Cast = 0.6,           -- seconds from the swing till the hook is there
		Reel = 1.7,           -- seconds a monster is in the air
		High = 14,            -- studs over the ground it is hoisted at least
		Own = 1.4,            -- seconds of DPS for the one that falls; the rest is for those it falls on
		Blast = 6.5,          -- studs round where it lands
		Again = 7,            -- seconds until the same monster is hooked again
		BossEvery = 3,        -- with a boss in reach every third cast is for it
		Tugs = 3,             -- jerks on the line of one that is too heavy...
		TugFor = 1.5,         -- ...in so many seconds
	},
}
