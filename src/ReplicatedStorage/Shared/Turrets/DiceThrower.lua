-- Dice Thrower: a giant cup on a board game shakes and throws a die as big as a monster, painted like the die its owner has
-- equipped. The number on top is how many explosions follow. A 1 is one sad puff; a 6 throws again at once.
-- Nothing is staked and nothing is lost: it is a die that is thrown, as in any board game. Act: Services.Acts.DiceThrower.
return {
	Id = "DiceThrower", Name = "Dice Thrower", Category = "Turret", Chance = 2e9, World = nil,
	Description = "Throws a giant die, painted like your own. The number on top is the number of explosions. A six throws again!",
	Color = Color3.fromRGB(122, 62, 190),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Giant Die", Blurb = "Throws a giant die: the number on top is the number of explosions, and a six throws again",
		Every = 2.8, Range = 62, Full = 16, Bank = 9, Lob = true,
		Tags = {
			{ Key = "Blast", Label = "1 TO 6 BANGS", Color = "Orange", Detail = "The number on top of the die is how many explosions go off round it" },
			{ Key = "Again", Label = "SIX: AGAIN", Color = "Gold", Detail = "A six throws the next die at once" },
		},
		-- its own numbers
		Shake = 0.5,          -- seconds the cup rattles before the die flies
		Again = 0.62,         -- after a six the next throw comes in this share of Every
		Pack = 11,            -- studs: the crowd it aims at
		FlySpeed = 60,        -- studs a second through the air...
		FlyMin = 0.6,         -- ...but at least so many seconds
		Skip = 9,             -- studs it tumbles on from where it lands
		Tumble = 0.75,        -- seconds that takes
		Size = 3.4,           -- the die, in studs of a Common (x its ModelScale: 5.6)
		Squash = 7,           -- studs round the landing die that are hit
		Apart = 0.13,         -- seconds between two explosions
		Reach = 13,           -- studs from the die the explosions go off in
		Boom = 6,             -- studs of one explosion
		-- what a throw spends, in parts of Every: Land when it comes down and Each for every explosion (3.5 on average: 1 in all)
		Land = 0.23, Each = 0.22,
	},
}
