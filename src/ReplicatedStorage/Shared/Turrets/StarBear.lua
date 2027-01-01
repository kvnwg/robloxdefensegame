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
		Paws = 7, Over = 6,    -- studs its paws come down in front of its middle, and as many beside that at most, where they are
		Turn = 60,             -- degrees a step at most
		Long = 25, Wide = 10,  -- studs from its middle to its nose, and to its side
		PoundEvery = 5, Rounds = 3, -- beats; so many rounds of them, then it goes back up
		Rear = 0.8, PoundTime = 1.45, PoundRadius = 18, PoundShare = 0.5, -- seconds until it comes down, seconds in all
		Leave = 0.6,           -- seconds until the next one is begun
		Stay = 3,              -- seconds without anybody until it goes back up
		-- piloted: you turn the night sky until its stars sit on the old drawing of a bear (Util.StarTurn). The better they sit, the bigger the bear
		Pilot = {
			Pointer = "Point", Keys = { Move = "TURN THE SKY", Button = "BEAR!" },
			Crowd = 1,             -- it is paid for hitting many at most so much (Data.Piloting; bench -pAll)
			Seat = { X = 4.4, Y = 0, Z = 1.6 },
			Word = { X = 0.5, Y = 0.56 },
			Fit = 3.2, Lost = 17,  -- degrees: that near, every star sits and the bear is as good as it gets; that far off it is no bear at all
			Hard = 1.5,            -- (and in between: the higher, the sooner it gets worse)
			Gold = 0.85,           -- so good is good: three of them in a row and the Great Bear comes
			Row = 3,
			Far = { 34, 58 },      -- degrees the next sky is turned away from where your hand is...
			Most = 62, Hand = 74,  -- ...never farther from the middle than that; and how far your hand turns it
			Glide = { 12, 16 },    -- studs of the pointer for a radian of your hand, across and up (Util.StarTurn: 0.4 of them are a degree)
			Beside = 40,           -- degrees right of the crowd the sky hangs (and not where the rolls come up, top middle)
			First = 0.5, Next = 1.15, -- seconds until the first sky is there, and until the next one after a bear
			Small = 0.5, Large = 1.2, Great = 1.7, -- how big a poor bear is, a good one, and the Great Bear (1 = as by itself)
			Come = 0.72, Radius = 13, -- seconds until it lands; studs round it then, at size 1
			Land = 0.6,            -- of what it has: the landing; the rest is for its steps
			Steps = 3, GreatSteps = 4,
			Star = 0.1,            -- seconds of its DPS in a shooting star: one for every star that finds its place...
			Falls = 0.3,           -- ...as many as did in so many seconds together
			Keep = 6,              -- seconds of its DPS in one bear at most
			Full = 20,             -- so many under it are a crowd (for the kick of the camera)
			Score = 0.5,           -- how much a bear counts
			Tell = 0.16,           -- seconds between two messages how it is turned, for everybody else
			Jokes = 3,             -- how many ways there are for a bear to go wrong
			-- Left = degrees it looks left of the sky; Back and Up = studs from its foot; Tip = degrees it looks down (up: below 0); Dip = how much lower while the bear comes down
			Camera = { Left = 24, Back = 38, Up = 50, Tip = 26, Dip = 5, Turn = 3, Low = -89, High = 89, Fov = 70, Small = { Tip = 27, Back = 64 } },
		},
	},
}
