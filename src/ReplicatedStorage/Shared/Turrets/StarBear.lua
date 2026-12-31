-- Star Bear: a bear cub in a nightcap, at a golden telescope. When monsters come a round piece of night rises over the horizon, line by line
-- somebody draws a bear between its stars, and stars fall on the lane meanwhile. Then the bear steps down out of the picture and
-- walks up and down in front of the castle, on everybody who is there. After a while it goes back up. Act: Services.Acts.StarBear.
return {
	Id = "StarBear", Name = "Star Bear", Category = "Turret", Chance = 7e20, World = nil,
	Description = "Draws lines between the stars until it is a bear. The bear steps down and walks the lane.",
	Color = Color3.fromRGB(92, 104, 214),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Constellation", Blurb = "Stars fall while it is drawn; then a bear made of stars steps down and walks over them",
		Every = 1, Range = 100, Full = 40, Bank = 13, Lob = true,
		Tags = {
			{ Key = "Area", Label = "WALKS OVER THEM", Color = "Blue", Detail = "The bear is 48 studs long: every step hits everybody within 11 studs of its paws" },
			{ Key = "Blast", Label = "POUNDS", Color = "Violet", Detail = "Every fifth beat it stands up and comes down with both paws, 18 studs round" },
			{ Key = "Splash", Label = "SHOOTING STARS", Color = "Yellow", Detail = "Five at a time while the bear is being drawn" },
		},
		-- its own numbers
		Volleys = 3, Volley = 0.85, -- the drawing: so many times five stars, seconds apart
		Stars = 5, StarFly = 0.7, StarRadius = 6, StarShare = 0.95, -- (shares are of the DPS since the last thing it did)
		ComeTime = 1, ComeRadius = 17, -- it steps down: seconds, studs round where it lands
		Stride = 9, StepTime = 0.55, StepRadius = 11, StepShare = 0.62,
		Paws = 7,              -- studs its paws come down in front of its middle
		Turn = 60,             -- degrees a step at most
		Long = 25, Wide = 10,  -- studs from its middle to its nose, and to its side
		PoundEvery = 5, Rounds = 3, -- beats; so many rounds of them, then it goes back up
		Rear = 0.8, PoundTime = 1.45, PoundRadius = 18, PoundShare = 0.5, -- seconds until it comes down, seconds in all
		Leave = 0.6,           -- seconds until the next one is begun
		Stay = 3,              -- seconds without anybody until it goes back up
	},
}
