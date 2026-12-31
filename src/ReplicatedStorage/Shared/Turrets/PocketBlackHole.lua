-- Pocket Black Hole: it lives in the pocket of a pair of jeans and it is always hungry. It hops out over the crowd, space itself bends
-- up to it, and it slurps monsters up like spaghetti; then it is very quiet for a moment, and then it burps: out they fly, and
-- after them a star. It gets heavier with every meal, until the pocket hangs down to the ground, and after the third one the star is a big one.
-- Act: Services.Acts.PocketBlackHole.
return {
	Id = "PocketBlackHole", Name = "Pocket Black Hole", Category = "Turret", Chance = 1e22, World = nil,
	Description = "Please don't put your hands in there.",
	Color = Color3.fromRGB(142, 84, 255),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Pocket Black Hole", Blurb = "Hops out over the crowd, slurps monsters up like spaghetti, gets heavier and burps out a star",
		Every = 4, Range = 115, Full = 36, Bank = 16, Lob = true,
		Tags = {
			{ Key = "Squeeze", Label = "SPAGHETTI", Color = "Purple", Detail = "Squeezes everybody round it, and slurps up to 12 of them up" },
			{ Key = "Move", Label = "BURP", Color = "Green", Detail = "Who still lives is thrown out again, back down the lane" },
			{ Key = "Star", Label = "STARS", Color = "Gold", Detail = "Every burp brings up a star that falls on the next crowd. It gets heavier: every third one is a big one" },
		},
		Go = 0.55,                      -- seconds from the pocket till it is over them
		-- by how much it has eaten: 1, 2, 3 meals
		Radius = { 19, 22, 26 },        -- studs round it that are squeezed
		Files = { 8, 10, 12 },          -- so many are slurped up at most
		Size = { 4.4, 5.3, 6.4 },        -- studs of radius it has itself
		Big = 3.2,                      -- studs of radius it can swallow
		Squeezes = 4, Squeeze = 0.35,   -- how often it squeezes while it eats, and how much of its damage that is
		Eat = 1.0, Quiet = 0.36,        -- seconds it eats, and is quiet then
		Out = 0.4,                      -- seconds through the air till they lie on the ground
		Throw = 17,                     -- studs they fly
		Burp = 0.25,                    -- of its damage: the burp, on those that come out and those round it
		Star = { 11, 13, 20 },          -- studs round the star that feel it
		Fall = 0.7,                     -- seconds the star flies
	},
}
